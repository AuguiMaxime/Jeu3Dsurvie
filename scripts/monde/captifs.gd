class_name Captifs
extends Node
## Ceux qu'on a assommés puis emportés : les attacher à un poteau, les enfermer, demander une rançon ou les rallier.
## Un humain devient un Survivant captif, un zombie reste un Zombie ; tous deux portent captif, noue et place (voir Entite). L'hôte décide.

const PORTEE := 3.2
const PLACES := {"poteau": [Vector3(0, 0.02, 0.30)], "cellule": [Vector3(-0.8, 0.12, -0.65), Vector3(0.8, 0.12, -0.65), Vector3(0, 0.12, 0.5)]}
const CRAQUE := 72.0             # heures de jeu pour qu'un prisonnier cède de lui-même
const NOURRI := 24.0             # heures pendant lesquelles un repas compte
const CADEAU := 30               # éclats pour le soudoyer
const PATIENCE := 6.0            # heures entre deux cadeaux
const REPONSE := 8.0             # heures avant la réponse à une demande de rançon
const REFUS := 24.0              # heures avant de pouvoir redemander
const RANCONS := {"maire": 380, "chef": 260, "acheteur": 240, "marchand": 220, "aubergiste": 200, "garde": 160, "pillard": 80}
const APPEL := {"humain": 45.0, "zombie": 30.0}      # d'où viennent les zombies que l'attaché attire
const REPU := 120.0              # secondes pendant lesquelles un zombie qui a mangé ne chasse plus

var monde: Monde
var _t_appel := 0.0


func _heure() -> float:
	return monde.elevage.heure()


# ============================================================ Recherche (chez tout le monde)

func piece(e: Entite) -> Dictionary:
	return monde.structures.pieces.get(e.place, {}) if e.place >= 0 else {}


func au_poteau(e: Entite) -> bool:
	return e.captif and e.porteur == 0 and piece(e).get("type", "") == "poteau"


func en_cellule(e: Entite) -> bool:
	return e.captif and e.porteur == 0 and piece(e).get("type", "") == "cellule"


func occupants(sid: int) -> Array:
	return monde.entites.liste.values().filter(func(e): return e.place == sid and e.captif and e.porteur == 0 and not e.mort)


## Où mettre celui qu'on porte : le poteau ou la cellule la plus proche. Tourne chez le joueur.
func usage(j: Joueur) -> Dictionary:
	var e: Entite = monde.entites.liste[j.porte]
	if not e.captif:
		return {}
	for type: String in PLACES:
		var sid := monde.structures.plus_proche(j.global_position, PORTEE, type)
		if sid < 0:
			continue
		if occupants(sid).size() >= PLACES[type].size():
			return {"genre": "poser", "id": e.eid, "texte": "Poser %s (%s)" % [e.nom, "poteau déjà pris" if type == "poteau" else "cellule pleine"]}
		return {"genre": "installer", "id": sid, "texte": ("Attacher %s au poteau" if type == "poteau" else "Enfermer %s") % e.nom}
	return {}


# ============================================================ Emporter

## Charger un assommé sur ses épaules. Avec une corde dans le sac, il est ligoté du même coup.
func emporter(j: Joueur, e: Entite) -> void:
	if e.mort or e.assomme <= 0.0 or j.porte != 0 or j.en_cage or e.global_position.distance_to(j.global_position) > 4.5:
		return
	if e is Citoyen and (e.enfant() or not e.ville.societe.gens.has(e.id)):
		return
	if e is Citoyen and e.ville.societe.proprietaire == j.ident:
		monde.actions.prevenir(j, "%s vit déjà dans ta ville." % e.nom)
		return
	var noue := Inventaire.compter(j.fiche["inv"], "corde") > 0
	if noue:
		Inventaire.retirer(j.fiche["inv"], "corde", 1)
		monde.actions.maj_main(j)
		monde.actions.salir(j)
	var c := capturer(j, e, noue)
	porter(j, c)
	monde.actions.prevenir(j, "%s est ligoté%s. Attache-%s à un poteau ou enferme-%s dans une cellule (Construction, Défense)." % [c.nom, _e(c), _le(c), _le(c)] if noue
		else "Tu n'as pas de corde : %s se débattra à son réveil, dans %d secondes." % [c.nom, ceili(c.eveil)])


static func _e(e: Entite) -> String:
	return "e" if e is Survivant and e.fiche["femme"] else ""


static func _le(e: Entite) -> String:
	return "la" if e is Survivant and e.fiche["femme"] else "le"


## Remplace l'assommé par un captif : plus rien ne le relie à son camp, sa ville ou son groupe.
func capturer(j: Joueur, e: Entite, noue: bool) -> Entite:
	var p := e.global_position
	var rot := e.rotation.y
	var etat := {"captif": true, "noue": noue, "eveil": 0.0 if noue else maxf(e.assomme, 1.0)}
	monde.entites._butin(e)                  # ce qui restait dans ses poches tombe là
	if e is Zombie:
		if e.camp != Vector3.INF:
			monde.mort_resident(e)
		etat.merge({"type": e.type, "pv": e.pv, "allure": e.donnees.get("allure", e.eid)})
		monde.entites.retirer(e.eid)
		return monde.entites.creer("zombie", etat, p, rot)
	var fiche := {}
	if e is Citoyen:
		fiche = monde.recrues.enlever(j, e)
	else:
		fiche = _fiche(e)
		if e is Bandit:
			monde.mort_resident(e)
		elif e is Voyageur:
			for k in Voyageur.PATIENCE:
				monde.convois.facher(e, j)
		elif e is Soldat:
			monde.factions.pertes(e.faction, 1)
		monde.entites.retirer(e.eid)
	etat.merge({"fiche": fiche, "maitre": j.ident})
	return monde.entites.creer("survivant", etat, p, rot)


## Une fiche d'habitant pour quelqu'un qui n'en avait pas : même visage, un nom, un métier.
func _fiche(e: Entite) -> Dictionary:
	if e is Survivant or e is Voyageur or e is Acheteur:
		var f: Dictionary = e.donnees["fiche"].duplicate(true)
		if e is Acheteur:
			f["metier"] = "acheteur"
			f["origine"] = e.donnees["origine"]["faction"]
		elif not f.has("origine"):
			f["origine"] = monde.recrues.faction_de(e.global_position)
		return f
	var visage: Dictionary = e.donnees["apparence"].duplicate()
	visage.merge(e._uniforme()["tenue"], true)
	var f := Societe.fiche_neuve()
	for essai in 30:
		if f["femme"] == (visage.get("visage", 0) == 1):
			break
		f = Societe.fiche_neuve()
	f["apparence"] = visage
	f["taille"] = e.taille
	f["origine"] = "pillards" if e is Bandit else e.faction
	f["metier"] = ("chef" if e.chef else "pillard") if e is Bandit else "garde"
	return f


func porter(j: Joueur, e: Entite) -> void:
	if not e.captif or e.mort or e.porteur != 0 or j.porte != 0 or j.mort or j.en_cage or e.global_position.distance_to(j.global_position) > 6.0:
		return
	e.place = -1
	synchro(e)
	monde.entites.montrer_action(j, "ramasser")
	monde.elevage._porter.rpc(e.eid, j.eid)


func synchro(e: Entite) -> void:
	if e is Survivant:
		monde.recrues.synchro(e)
	else:
		_zombie.rpc(e.eid, e.captif, e.noue, e.place)


@rpc("authority", "call_local", "reliable")
func _zombie(id: int, captif: bool, noue: bool, place: int) -> void:
	if monde.entites.liste.get(id) is Zombie:
		var z: Zombie = monde.entites.liste[id]
		z.captif = captif
		z.noue = noue
		z.place = place


# ============================================================ Attacher, enfermer

func installer(j: Joueur, sid: int) -> void:
	var e = monde.entites.liste.get(j.porte)
	if not e is Entite or not e.captif or not monde.structures.pieces.has(sid):
		return
	var s: Dictionary = monde.structures.pieces[sid]
	if not PLACES.has(s["type"]) or s["t"].origin.distance_to(j.global_position) > PORTEE + 1.5:
		return
	var pris := occupants(sid)
	if pris.size() >= PLACES[s["type"]].size():
		return
	if s["type"] == "poteau" and not e.noue:
		if Inventaire.compter(j.fiche["inv"], "corde") == 0:
			monde.actions.prevenir(j, "Il te faut une corde pour l'attacher.")
			return
		Inventaire.retirer(j.fiche["inv"], "corde", 1)
		monde.actions.maj_main(j)
		monde.actions.salir(j)
		e.noue = true
	var p := Vector3.INF
	for q: Vector3 in PLACES[s["type"]]:
		var ici: Vector3 = s["t"] * q
		if p == Vector3.INF and not pris.any(func(x): return x.global_position.distance_to(ici) < 0.5):
			p = ici
	if p == Vector3.INF:
		p = s["t"] * (PLACES[s["type"]][0] as Vector3)
	monde.entites.montrer_action(j, "utiliser")
	monde.elevage._poser.rpc(e.eid, p, s["t"].basis.get_euler().y)
	e.eveil = 0.0
	e.place = sid
	if e is Survivant and e.captivite.is_empty():
		e.captivite = _dossier(e)
	synchro(e)
	if s["type"] == "poteau":
		monde.actions.prevenir(j, "%s est attaché%s. Les zombies des environs vont l'entendre." % [e.nom, _e(e)])
	elif e is Survivant:
		monde.actions.prevenir(j, "%s est sous clé. {interagir} devant la cellule : nourrir, soudoyer ou demander une rançon." % e.nom)
	else:
		monde.actions.prevenir(j, "%s est sous clé." % e.nom)


func _dossier(s: Survivant) -> Dictionary:
	var h := _heure()
	return {"volonte": 100.0, "maj": h, "repas": -1.0, "cadeau": -1.0, "rancon": -1.0, "refus": -1.0, "par": "",
		"prix": int(RANCONS.get(s.fiche.get("metier", ""), 120) * randf_range(0.85, 1.15))}


## La pièce disparaît : la cellule s'ouvre, l'attaché tombe au sol toujours ligoté.
func perdre_piece(sid: int) -> void:
	var enferme: bool = monde.structures.pieces[sid]["type"] == "cellule"
	for e: Entite in occupants(sid):
		e.place = -1
		if enferme:
			reveiller(e)
		else:
			synchro(e)
			if e is Survivant:
				monde.recrues.abandonner(e)


# ============================================================ Réveil et évasion

## Il n'est pas ligoté et reprend connaissance, ou sa cellule est détruite.
func reveiller(e: Entite) -> void:
	var j = monde.entites.liste.get(e.porteur)
	if j is Joueur:
		var p: Vector3 = j.global_position + j.avant() * 0.9 + Vector3.UP * 0.2
		monde.elevage._poser.rpc(e.eid, p if not j.test_move(j.global_transform, j.avant() * 0.9) else j.global_position + Vector3.UP * 0.2, j.rotation.y + PI)
		monde.actions.prevenir(j, "%s se réveille et se débat !" % e.nom)
	e.captif = false
	e.noue = false
	e.eveil = 0.0
	e.place = -1
	if e is Zombie:
		if j is Joueur:
			e._cible = j
		synchro(e)
	else:
		renvoyer(e)


## Il rentre chez lui à pied. Un pillard, lui, disparaît dans la nature.
func renvoyer(s: Survivant) -> void:
	s.captif = false
	s.noue = false
	s.place = -1
	s.maitre = ""
	s.captivite = {}
	s.ordre = "partir"
	var v := _chez_lui(s)
	if v:
		s.rentre = true
		v.societe.en_route.append([v.societe.fait + Societe.ACCUEIL, s.fiche])
	synchro(s)


func _chez_lui(s: Survivant) -> Ville:
	var f: String = s.fiche.get("origine", "")
	return monde.recrues.foyer(s.global_position, f) if Factions.FACTIONS.has(f) else null


# ============================================================ Le temps passe

## Appelé toutes les deux secondes.
func battement() -> void:
	var h := _heure()
	_t_appel -= 2.0
	var appel := _t_appel <= 0.0
	if appel:
		_t_appel = 10.0
	for e: Entite in monde.entites.liste.values():
		if not e.captif or e.mort or e.porteur != 0 or e.place < 0:
			continue
		if not monde.structures.pieces.has(e.place):
			reveiller(e)
			continue
		if appel and au_poteau(e) and monde.joueur_proche(e.global_position, 120.0):
			monde.entites.crier(e, "captif_appel" if e is Survivant else "zombie_repere")
			monde.bruit(e.global_position, APPEL["humain" if e is Survivant else "zombie"])
		if e is Survivant:
			_user(e, h)


func _user(s: Survivant, h: float) -> void:
	if s.captivite.is_empty():
		s.captivite = _dossier(s)
	var c := s.captivite
	var avant := ceili(c["volonte"])
	c["volonte"] = maxf(c["volonte"] - maxf(h - c["maj"], 0.0) * 100.0 / CRAQUE * (1.5 if c["repas"] > h else 1.0), 0.0)
	c["maj"] = h
	if c["volonte"] <= 0.0 and avant > 0:
		monde.entites.prevenir(s.maitre, "%s a craqué : %s accepte de rejoindre ton équipe." % [s.nom, "elle" if _e(s) else "il"])
	if c["rancon"] > 0.0 and h >= c["rancon"]:
		_repondre_rancon(s, h)
		return
	if ceili(c["volonte"]) != avant:
		synchro(s)


## Ceux qui paient : sa faction, ou sa bande.
static func payeurs(s: Survivant) -> String:
	var f: String = s.fiche.get("origine", "")
	return Factions._apres_envers(f) if Factions.FACTIONS.has(f) else "sa bande"


func _repondre_rancon(s: Survivant, h: float) -> void:
	var c := s.captivite
	var j := monde.entites.joueur_par_id(c["par"])
	if j == null:
		return                       # la réponse attend le retour de celui qui a demandé
	c["rancon"] = -1.0
	var qui := payeurs(s)
	if randf() < (0.75 if Factions.FACTIONS.has(s.fiche.get("origine", "")) else 0.55):
		monde.commerce._payer(j, c["prix"])
		monde.actions.prevenir(j, "Rançon payée par %s : %d %s. %s est libre." % [qui, c["prix"], DB.MONNAIE, s.nom])
		_sortir(s)
		renvoyer(s)
	else:
		c["refus"] = h + REFUS
		monde.actions.prevenir(j, "Pas de rançon pour %s : %s refuse%s de payer. Tu pourras redemander demain." % [s.nom, qui, "" if qui == "sa bande" else "nt"])
		synchro(s)


## Hors de la cellule, devant la porte.
func _sortir(s: Entite) -> void:
	var x := piece(s)
	if x.is_empty():
		return
	var p: Vector3 = x["t"] * Vector3(0, 0, 2.2)
	p.y = maxf(p.y, monde.gen.hauteur(p.x, p.z)) + 0.1
	monde.elevage._poser.rpc(s.eid, p, x["t"].basis.get_euler().y)


# ============================================================ Panneau de la cellule et du poteau

@rpc("any_peer", "call_local", "reliable")
func agir(eid: int, quoi: String) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	var e = monde.entites.liste.get(eid)
	if j == null or j.mort or j.en_cage or not e is Entite or not e.captif or e.mort or e.porteur != 0 or e.place < 0 or e.global_position.distance_to(j.global_position) > 7.0:
		return
	if quoi == "porter":
		if j.porte != 0:
			return
		porter(j, e)
		return
	if quoi == "relacher":
		_sortir(e)
		reveiller(e)
		if e is Survivant:
			monde.actions.prevenir(j, "%s s'en va sans demander son reste." % e.nom)
		return
	if not e is Survivant or e.captivite.is_empty():
		return
	var c: Dictionary = e.captivite
	var h := _heure()
	match quoi:
		"nourrir":
			var o := Recrues.de_quoi_manger(j.fiche["inv"])
			if c["repas"] > h:
				return
			if o == "":
				monde.actions.prevenir(j, "Il te faut de quoi manger dans ton sac.")
				return
			Inventaire.retirer(j.fiche["inv"], o, 1)
			monde.actions.maj_main(j)
			monde.actions.salir(j)
			c["repas"] = h + NOURRI
			e.pv = e.pv_max
			monde.entites.montrer_action(j, "utiliser")
			monde.actions.prevenir(j, "%s mange. Bien traité%s, on cède plus vite." % [e.nom, _e(e)])
		"soudoyer":
			if c["cadeau"] > h or c["volonte"] <= 0.0:
				return
			if j.fiche["argent"] < CADEAU:
				monde.actions.prevenir(j, "Il te faut %d %s." % [CADEAU, DB.MONNAIE])
				return
			monde.commerce._payer(j, -CADEAU)
			c["cadeau"] = h + PATIENCE
			c["volonte"] = maxf(c["volonte"] - randf_range(12.0, 20.0), 0.0)
			e.maitre = j.ident
			monde.actions.prevenir(j, "%s empoche l'argent. Sa volonté baisse : %d %%." % [e.nom, ceili(c["volonte"])])
		"rancon":
			if c["rancon"] > 0.0 or c["refus"] > h:
				return
			c["rancon"] = h + REPONSE
			c["par"] = j.ident
			if Factions.FACTIONS.has(e.fiche.get("origine", "")):
				monde.factions.changer(j.ident, e.fiche["origine"], -8)
			monde.actions.prevenir(j, "Demande envoyée : %d %s contre %s. Réponse dans %d heures de jeu." % [c["prix"], DB.MONNAIE, e.nom, int(REPONSE)])
		"recruter":
			if c["volonte"] > 0.0:
				return
			_sortir(e)
			e.captif = false
			e.noue = false
			e.place = -1
			e.captivite = {}
			e.fiche.erase("metier")
			monde.recrues._adopter(j, e)
			return
	synchro(e)


# ============================================================ Au poteau

## Il vient d'être dévoré : ceux qui l'entouraient sont repus et laissent les joueurs tranquilles un moment.
func devore(e: Entite) -> void:
	for z: Zombie in monde.entites.de_genre("zombie"):
		if z != e and not z.mort and not z.captif and z.global_position.distance_to(e.global_position) < 7.0:
			z.repu = REPU
			z.pv = z.pv_max
			z.oublier()


# ============================================================ Sauvegarde (les humains sont dans Recrues)

func exporter() -> Array:
	var r := []
	for z: Zombie in monde.entites.de_genre("zombie"):
		if z.captif and not z.mort:
			r.append({"type": z.type, "pv": z.pv, "allure": z.donnees.get("allure", z.eid), "captif": true, "noue": z.noue, "eveil": z.eveil, "place": z.place, "pos": z.global_position, "rot": z.rotation.y})
	return r


func importer(l: Array) -> void:
	for x: Dictionary in l:
		var d := x.duplicate()
		d.erase("pos")
		d.erase("rot")
		monde.entites.creer("zombie", d, x["pos"] + Vector3.UP * 0.05, x["rot"])
