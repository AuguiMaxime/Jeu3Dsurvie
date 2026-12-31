class_name Actions
extends Node
## Règles du jeu côté hôte : combat, récolte, craft, survie, quêtes.
## Les joueurs demandent, l'hôte vérifie et applique.

var monde: Monde
var _sales := {}          # joueurs dont la fiche doit être renvoyée
var _t_envoi := 0.0
var _t_survie := 0.0
const MAINTENIR := "   (maintenir : détruire)"
var _ouverts := {}        # pair -> clé du conteneur ouvert
var _recharge := {}       # pair -> instant de la prochaine attaque permise
var _dormeurs := {}

const ILLIMITE := 9999       # ce que montre le mode « ressources illimitées »
const SOIF := 0.050          # par seconde : une barre pleine tient une demi-heure
const GUERISON := 0.015      # l'infection recule seule : près de deux heures pour tout effacer
const INFECTION_GRAVE := 85.0


# ============================================================ Fiche du joueur

static func fiche_neuve(id: String, nom: String) -> Dictionary:
	var f := {"id": id, "nom": nom, "inv": Inventaire.vide(DB.TAILLE_INVENTAIRE), "main": 0,
		"pv": 100.0, "pv_max": 100.0, "faim": 85.0, "soif": 85.0, "chaleur": 100.0, "infection": 0.0,
		"niv": {}, "xp": {}, "quete": 0, "quete_n": 0, "prison": -1, "geole": "", "bagne": "", "pos": null, "argent": DB.ARGENT_DEPART}
	for e: String in DB.EMPLACEMENTS:
		f[e] = ""
	for c in DB.COMPETENCES:
		f["niv"][c] = 0
		f["xp"][c] = 0.0
	Inventaire.ajouter(f["inv"], "torche", 1)
	Inventaire.ajouter(f["inv"], "gourde_vide", 1)
	Inventaire.ajouter(f["inv"], "bandage", 2)
	Inventaire.ajouter(f["inv"], "baies", 4)
	return f


func salir(j: Joueur) -> void:
	# Les éclats sortis d'un coffre vont droit dans la bourse
	var n := Inventaire.compter(j.fiche["inv"], "eclats")
	if n > 0:
		Inventaire.retirer(j.fiche["inv"], "eclats", n)
		j.fiche["argent"] += n
		prevenir(j, "+%d %s" % [n, DB.MONNAIE])
	# Un plan s'apprend dès qu'il est dans le sac, et pour toujours
	for i in j.fiche["inv"].size():
		var c = j.fiche["inv"][i]
		if c != null and c["id"] == Rarete.PLAN and Rarete.apprendre(j.fiche, c):
			j.fiche["inv"][i] = null
			prevenir(j, "Plan débloqué pour toujours : %s (%s). Atelier : %s." % [DB.nom_objet(c["p"]), Rarete.NOMS[c["r"]].to_lower(), DB.CONSTRUCTIONS[Rarete.station(c["p"], c["r"])]["nom"]])
	_sales[j.pair] = true


func _physics_process(delta: float) -> void:
	if not monde.charge or not multiplayer.is_server():
		return
	_t_survie += delta
	if _t_survie >= 0.5:
		for j in monde.entites.joueurs():
			_survie(j, _t_survie)
		_t_survie = 0.0
	_t_envoi -= delta
	if _t_envoi <= 0.0:
		_t_envoi = 0.2
		for j in monde.entites.joueurs():
			if _sales.has(j.pair):
				_maj_base(j)
				if j.local:
					monde.interface.fiche_changee()
				else:
					_fiche.rpc_id(j.pair, j.fiche)
		_sales.clear()


## Ce que la base apporte au craft : contenu des coffres et stations proches.
func _maj_base(j: Joueur) -> void:
	var stock := {}
	for sid: int in monde.structures.coffres_autour(j.global_position, DB.RAYON_BASE, j.ident):
		for c in monde.structures.pieces[sid]["contenu"]:
			if c != null:
				stock[c["id"]] = stock.get(c["id"], 0) + c["n"]
	var v := _ma_ville(j)
	if v:                      # chez soi, les réserves de la ville servent aussi
		for cases in v.societe.coffres:
			for c in cases:
				if c != null:
					stock[c["id"]] = stock.get(c["id"], 0) + c["n"]
	var stations := []
	for s: String in DB.STATIONS:
		if monde.structures.station_proche(j.global_position, s):
			stations.append(s)
	if monde.illimite:
		for o: String in DB.OBJETS:
			stock[o] = ILLIMITE
		stations = DB.STATIONS.duplicate()
	j.fiche["illimite"] = monde.illimite
	j.fiche["stock"] = stock
	j.fiche["stations"] = stations
	j.fiche["pos"] = j.global_position


## Bouton du menu pause, chez l'hôte seulement.
func basculer_illimite() -> void:
	if not multiplayer.is_server():
		return
	monde.illimite = not monde.illimite
	for j in monde.entites.joueurs():
		_maj_base(j)
		salir(j)
	annoncer("Ressources illimitées : fabriquer et construire ne coûte plus rien." if monde.illimite else "Ressources illimitées coupées.")


## La ville où se tient ce joueur, si ses réserves lui sont ouvertes.
func _ma_ville(j: Joueur) -> Ville:
	var v := monde.ville_en(j.global_position, 12.0)
	return v if v and v.est_chez_lui(j) else null


@rpc("authority", "call_remote", "reliable")
func _fiche(f: Dictionary) -> void:
	if monde.local:
		monde.local.fiche = f
		monde.local.pv = f["pv"]
		monde.interface.fiche_changee()


func prevenir(j: Joueur, texte: String) -> void:
	if j.local:
		monde.interface.message(texte)
	elif j.pair in multiplayer.get_peers():
		_message.rpc_id(j.pair, texte)


@rpc("authority", "call_remote", "reliable")
func _message(texte: String) -> void:
	monde.interface.message(texte)


func annoncer(texte: String) -> void:
	for j in monde.entites.joueurs():
		prevenir(j, texte)


func _joueur() -> Joueur:
	return monde.entites.joueur_de(Reseau.expediteur())


## Donne des objets ; ce qui ne rentre pas tombe au sol.
func donner(j: Joueur, id: String, n: int, trouve := true) -> void:
	var reste := Inventaire.ajouter(j.fiche["inv"], id, n)
	if n - reste > 0:
		_gain(j, id, n - reste)
	if reste > 0:
		var cases := Inventaire.vide(4)
		Inventaire.ajouter(cases, id, reste)
		monde.entites.creer_sac(j.global_position + j.avant(), cases, "Objets au sol")
		prevenir(j, "Sac plein !")
	if trouve:
		evenement(j, "obtenir", id, n)
	maj_main(j)
	salir(j)


## Donne une case entière (objet rare, plan) ; au sol si le sac est plein.
func _donner_case(j: Joueur, c: Dictionary) -> void:
	var id: String = c["id"]
	var libre: int = j.fiche["inv"].find(null)
	if libre >= 0:
		j.fiche["inv"][libre] = c
		_gain(j, id, 1)
	else:
		monde.entites.creer_sac(j.global_position + j.avant(), [c, null, null, null], "Objets au sol")
		prevenir(j, "Sac plein !")
	evenement(j, "obtenir", id, 1)
	maj_main(j)
	salir(j)


func _gain(j: Joueur, id: String, n: int) -> void:
	if j.local:
		monde.interface.gain(id, n)
	else:
		_gain_distant.rpc_id(j.pair, id, n)


@rpc("authority", "call_remote", "reliable")
func _gain_distant(id: String, n: int) -> void:
	monde.interface.gain(id, n)


# ============================================================ Survie

func _survie(j: Joueur, dt: float) -> void:
	var f := j.fiche
	if j.mort:
		return
	var effort := 1.5 if j.etat == "course" else 1.0
	f["faim"] = maxf(f["faim"] - dt * 0.060 * effort, 0.0)
	f["soif"] = maxf(f["soif"] - dt * SOIF * effort, 0.0)
	# Froid
	var ressenti: float = monde.ciel.temperature(j.global_position.y, monde.gen.milieux(j.global_position.x, j.global_position.z))
	for e: String in DB.EMPLACEMENTS:
		if f[e] != "":
			ressenti += Rarete.portee(f, e).get("chaleur", 0)
	if j.objet_main == "torche":
		ressenti += 3.0
	var eau := j.global_position.y < -0.5
	if eau:
		ressenti -= 14.0
	var feu := monde.structures.chaleur(j.global_position)
	for l in monde.gen.lieux:       # feux du village et du camp
		if l["type"] in ["village", "camp"] and l["pos"].distance_to(j.global_position) < 6.0:
			feu = 1.0
	var v := monde.ville_en(j.global_position)
	if v and v.abri(j.global_position):
		feu = maxf(feu, 0.7)
	feu = maxf(feu, monde.paysage.abri(j.global_position))
	if j.vehicule and j.vehicule.ferme():
		feu = maxf(feu, 0.8 if j.vehicule.marche() else 0.45)
	ressenti = maxf(ressenti, lerpf(ressenti, 24.0, feu))
	if ressenti > 30.0:        # la chaleur du désert donne soif
		f["soif"] = maxf(f["soif"] - dt * SOIF * (ressenti - 30.0) * 0.1, 0.0)
	f["ressenti"] = ressenti
	if ressenti < 9.0:
		f["chaleur"] = maxf(f["chaleur"] - (9.0 - ressenti) * 0.03 * dt, 0.0)
	else:
		f["chaleur"] = minf(f["chaleur"] + (1.0 + feu * 4.0) * dt, 100.0)
	f["infection"] = maxf(f["infection"] - GUERISON * dt, 0.0)
	# Vie
	f["pv_max"] = 100.0 + f["niv"]["resistance"] * 2.0
	var perte := 0.0
	if f["faim"] <= 0.0:
		perte += 0.6
	if f["soif"] <= 0.0:
		perte += 0.8
	if f["chaleur"] <= 0.0:
		perte += 1.0
	if f["infection"] >= INFECTION_GRAVE:
		perte += remap(f["infection"], INFECTION_GRAVE, 100.0, 0.3, 1.2)
	if perte > 0.0:
		f["pv"] -= perte * dt
		if f["pv"] <= 0.0:
			_mourir(j)
	elif f["faim"] > 35.0 and f["soif"] > 35.0:
		f["pv"] = minf(f["pv"] + 0.45 * dt, f["pv_max"])
	j.pv = f["pv"]
	# Compétences qui montent à l'usage
	if j.etat == "course":
		gagner(j, "endurance", dt * 0.55)
	elif j.etat == "accroupi":
		for z in monde.entites.de_genre("zombie"):
			if not z.mort and z._cible == null and z.global_position.distance_to(j.global_position) < 22.0:
				gagner(j, "discretion", dt * 1.2)
				break
	if j.etat == "course":
		monde.bruit(j.global_position, 11.0)
	if _dormeurs.has(j.pair) and (not monde.ciel.nuit() or j.etat != "repos"):
		_dormeurs.erase(j.pair)
	salir(j)


func gagner(j: Joueur, comp: String, n: float) -> void:
	var f := j.fiche
	if f["niv"][comp] >= DB.NIVEAU_MAX:
		return
	f["xp"][comp] += n
	var besoin := DB.xp_pour_niveau(f["niv"][comp])
	while f["xp"][comp] >= besoin and f["niv"][comp] < DB.NIVEAU_MAX:
		f["xp"][comp] -= besoin
		f["niv"][comp] += 1
		prevenir(j, "%s niveau %d !" % [DB.COMPETENCES[comp]["nom"], f["niv"][comp]])
		besoin = DB.xp_pour_niveau(f["niv"][comp])
	salir(j)


## Part des coups arrêtée par la tenue et l'habitude d'encaisser.
static func protection(f: Dictionary) -> float:
	var r := minf(f["niv"]["resistance"] * 0.01, 0.4)
	for e: String in DB.EMPLACEMENTS:
		if f[e] != "":
			r += Rarete.portee(f, e).get("armure", 0.0)
	return minf(r, 0.75)


func blesser_joueur(j: Joueur, degats: float, source: Entite, infos: Dictionary) -> void:
	if j.mort or j.en_cage or (j.etat == "roulade" and source) or (j.protege() and source):
		return
	if j.vehicule and source and monde.garage.frapper(j.vehicule, degats, source):
		return          # la carrosserie a pris le coup
	if source:
		accuser(j, source)
		frappe_par(j, source.ville if source is Citoyen else null)
		monde.bagnes.frappe_par(j, source)
	var f := j.fiche
	var brut := degats
	degats *= 1.0 - protection(f)
	_user_tenue(j, minf(brut, f["pv_max"]))          # un coup démesuré n'use pas plus qu'une vie entière
	f["pv"] -= degats
	f["infection"] = minf(f["infection"] + infos.get("infection", 0.0), 100.0)
	f["chaleur"] = maxf(f["chaleur"] - infos.get("froid", 0.0), 0.0)
	j.pv = f["pv"]
	_dormeurs.erase(j.pair)
	gagner(j, "resistance", degats * 0.6)
	var pousse := monde.entites.pousser(j, degats * 1.5, source)
	monde.effets.sang.rpc(j.global_position + Vector3.UP * 1.2, Color(0.5, 0.05, 0.05), pousse if pousse != Vector3.ZERO else Vector3.UP)
	if j.local:
		_coup_recu(degats)
	else:
		_coup_recu.rpc_id(j.pair, degats)
	if source:                 # tous ceux qui sont là volent à son secours
		for a: Animal in monde.entites.de_genre("animal"):
			if a.maitre == j.ident and a.global_position.distance_to(j.global_position) < 30.0:
				a.aider(source)
	salir(j)
	if f["pv"] <= 0.0:
		_mourir(j)


const FATIGUE := 0.1           # état à partir duquel on prévient que l'objet va lâcher

## L'arme vient de toucher un ennemi. À bout, elle disparaît ; rien ne la répare.
func user_arme(j: Joueur, id: String) -> void:
	if monde.arenes.combats.has(j.ident):             # celle de l'arène est prêtée
		return
	var inv: Array = j.fiche["inv"]
	var i: int = j.fiche["main"]
	if inv[i] == null or inv[i]["id"] != id:          # une flèche arrive parfois après qu'il a rangé son arc
		i = inv.find_custom(func(c): return c != null and c["id"] == id)
	if i < 0 or DB.solidite(id) == 0:
		return
	var avant := Inventaire.etat(inv[i])
	inv[i]["u"] = inv[i].get("u", 0) + 1
	var reste := Inventaire.etat(inv[i])
	if reste <= 0.0:
		inv[i] = null
		prevenir(j, "%s : trop d'usure, l'arme s'est brisée." % DB.nom_objet(id))
		maj_main(j)
	elif avant > FATIGUE and reste <= FATIGUE:
		prevenir(j, "%s : bientôt hors d'usage." % DB.nom_objet(id))
	salir(j)


## Tout ce qu'il porte encaisse le coup. Une pièce à bout tombe en morceaux.
func _user_tenue(j: Joueur, degats: float) -> void:
	var f := j.fiche
	var perdue := false
	for e: String in Tenue.portee(f):
		var c: Dictionary = piece_portee(f, e)
		var avant := Inventaire.etat(c)
		c["u"] = c.get("u", 0.0) + degats
		var reste := Inventaire.etat(c)
		if reste <= 0.0:
			_porter(f, e, null)
			perdue = true
			prevenir(j, "%s : trop d'usure, la pièce tombe en morceaux." % DB.nom_objet(c["id"]))
			continue
		_porter(f, e, c)
		if avant > FATIGUE and reste <= FATIGUE:
			prevenir(j, "%s : bientôt hors d'usage." % DB.nom_objet(c["id"]))
	if perdue:
		maj_tenue(j)


## La pièce portée à cet emplacement, comme une case de sac. La fiche garde à part son usure ("usure") et sa rareté ("raretes").
static func piece_portee(f: Dictionary, e: String) -> Variant:
	if f.get(e, "") == "":
		return null
	var c := {"id": f[e], "n": 1}
	var u: float = f.get("usure", {}).get(e, 0.0)
	if u > 0.0:
		c["u"] = u
	var r: int = f.get("raretes", {}).get(e, 0)
	if r > 0:
		c["r"] = r
	return c


static func _porter(f: Dictionary, e: String, c) -> void:
	f[e] = c["id"] if c != null else ""
	if not f.has("usure"):
		f["usure"] = {}
	f["usure"].erase(e)
	if c != null and c.has("u"):
		f["usure"][e] = c["u"]
	if not f.has("raretes"):
		f["raretes"] = {}
	f["raretes"].erase(e)
	if c != null and Rarete.rang(c) > 0:
		f["raretes"][e] = c["r"]


@rpc("authority", "call_remote", "reliable")
func _coup_recu(degats: float) -> void:
	monde.interface.blessure(degats)
	if monde.local:
		monde.local.secouer(0.03)
	Sons.jouer("joueur_blesse")


var _bourreaux := {}           # joueur -> [l'autre joueur qui l'a blessé en dernier, quand]
const RANCUNE := 20.0          # secondes pendant lesquelles sa mort lui est encore due

## Retient quel joueur l'a blessé, lui-même ou par sa bête.
func accuser(j: Joueur, source: Entite) -> void:
	var qui: String = source.ident if source is Joueur else source.maitre if source is Animal else ""
	if monde.adversaires(qui, j.ident):
		_bourreaux[j.ident] = [qui, monde.temps_jeu]


## Le joueur à qui l'on doit cette mort, ou null.
func _bourreau(j: Joueur) -> Joueur:
	var b: Array = _bourreaux.get(j.ident, ["", 0.0])
	_bourreaux.erase(j.ident)
	return monde.entites.joueur_par_id(b[0]) if monde.pvp and monde.temps_jeu - b[1] < RANCUNE else null


## Tué par un autre joueur : son sac reste où il tombe, il se relève au point de départ.
func _mourir_en_duel(j: Joueur, tueur: Joueur) -> void:
	var f := j.fiche
	var chute := j.global_position
	annoncer("%s a tué %s." % [tueur.nom, j.nom])
	_agresseurs.erase(j.ident)
	if not Inventaire.est_vide(f["inv"]):
		monde.entites.creer_sac(chute, f["inv"], "Sac de " + j.nom, true)
	f["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	maj_main(j)
	salir(j)
	_ecran_capture(j, "%s t'a eu..." % tueur.nom)
	await get_tree().create_timer(4.5).timeout
	if not is_instance_valid(j) or not j.is_inside_tree():
		return
	_ranimer(j)
	var ou: Vector3 = monde.gen.depart
	ou.y = maxf(ou.y, monde.gen.hauteur(ou.x, ou.z))
	monde.entites._relever.rpc(j.eid)
	teleporter(j, ou + Vector3.UP * 0.2)
	monde.degager(j, ou)
	j.repit = monde.temps_jeu + REPIT
	maj_main(j)
	salir(j)
	prevenir(j, "Ton sac est resté là où tu es tombé. Personne ne peut te blesser pendant %d secondes, sauf si tu frappes." % REPIT)


func _ranimer(j: Joueur) -> void:
	var f := j.fiche
	f["pv"] = 1.0             # à deux doigts de la mort : à lui de se soigner
	f["faim"] = maxf(f["faim"], 40.0)
	f["soif"] = maxf(f["soif"], 40.0)
	f["chaleur"] = maxf(f["chaleur"], 70.0)
	f["infection"] = minf(f["infection"], 45.0)
	j.pv = 1.0


var _agresseurs := {}          # joueur -> [ville dont les gardes l'ont frappé en dernier, quand]

func frappe_par(j: Joueur, v: Ville) -> void:
	_agresseurs[j.ident] = [v, monde.temps_jeu]


## La ville dont les gardes viennent de l'abattre, ou celle où il est déjà enfermé.
func _geoliers(j: Joueur) -> Ville:
	var v: Ville = monde.villes.get(j.fiche.get("geole", ""))
	var a: Array = _agresseurs.get(j.ident, [null, 0.0])
	if v == null and a[0] != null and monde.temps_jeu - a[1] < 30.0:
		v = a[0]
	_agresseurs.erase(j.ident)
	return v if v and v.prison.existe() else null


const REPIT := 40.0            # secondes où personne ne s'en prend à celui qui vient de se relever, sauf s'il attaque

## À zéro, on ne meurt pas : une ville proche le recueille, sinon les zombies le ramènent dans leur camp.
func _mourir(j: Joueur) -> void:
	if j.mort or monde.arenes.perdre(j):
		return
	monde.garage.liberer(j)
	if j.porte != 0:
		monde.elevage.poser(j)
	var f := j.fiche
	f["pv"] = 0.0
	monde.entites._mourir.rpc(j.eid)
	var tueur := _bourreau(j)
	if tueur and f.get("bagne", "") == "":
		_mourir_en_duel(j, tueur)
		return
	var bagne := monde.bagnes.preneur(j)
	var geole := _geoliers(j)
	if not bagne.is_empty():         # des hommes l'ont eu : le camp d'esclaves plutôt que la prison
		geole = null
	var refuge := monde.refuge_de(j)
	_ecran_capture(j, "Une corde aux poignets, on te pousse dans une carriole..." if not bagne.is_empty() else "Les gardes te traînent par les pieds..." if geole else "Des mains glacées te traînent dans la nuit..." if refuge.is_empty() else ("On te jette hors des murs..." if refuge["hostile"] else "Des voix, des bras qui te portent..."))
	await get_tree().create_timer(4.5).timeout
	if not is_instance_valid(j) or not j.is_inside_tree():
		return
	_ranimer(j)
	var ou: Vector3
	var texte: String
	if not bagne.is_empty():
		ou = monde.bagnes.capturer(j, bagne)
	elif geole:
		ou = geole.prison.enfermer(j)
		texte = "Tu es dans la prison de %s. Tes affaires sont dans le coffre, devant la grille." % geole.plan.nom
	elif refuge.is_empty():
		var camp := monde.camp_de(monde.sous_sols.surface(j))
		if not Inventaire.est_vide(f["inv"]):
			# Près des cages, du côté de la sortie : on peut le reprendre en passant
			var p: Vector3 = camp["pos"] + Vector3(6.0 + randf_range(-0.6, 0.6), 0, -8.0 + randf_range(-0.6, 0.6))
			p.y = monde.gen.hauteur(p.x, p.z)
			monde.entites.creer_sac(p, f["inv"], "Sac de " + j.nom, true)
		f["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
		ou = monde.gen.cages[monde.enfermer(j, camp)]
		texte = "Tu es dans la cage des zombies. Maintiens {interagir} pour crocheter la serrure. Ton sac est tout près, à côté des cages."
	else:
		ou = refuge["pos"]
		texte = "On t'a jeté hors de %s. Tu as gardé ton sac." % refuge["nom"] if refuge["hostile"] else "On t'a ramassé à %s, tout juste vivant. Tu as gardé ton sac." % refuge["nom"]
	monde.entites._relever.rpc(j.eid)
	j.collision_layer = 4
	teleporter(j, ou + Vector3.UP * 0.2)
	if bagne.is_empty():
		monde.degager(j, ou)
	if not j.en_cage and bagne.is_empty():
		j.repit = monde.temps_jeu + REPIT
	maj_main(j)
	salir(j)
	if not bagne.is_empty():
		monde.bagnes.accueil(j, bagne)
		return
	prevenir(j, texte)
	if geole:
		prevenir(j, "Près de la grille, maintiens {interagir} pour crocheter la serrure, quand aucun garde ne regarde.")
		prevenir(j, "Au fond de la cellule, {interagir} pour payer ou attendre la nuit.")
	if j.protege():
		prevenir(j, "Personne ne t'attaquera pendant %d secondes, sauf si tu frappes." % REPIT)


## Tout ce qu'il a, sur le dos compris, sauf sa bourse. saisies : joueur -> {cases, tenue}.
func confisquer(j: Joueur, saisies: Dictionary) -> void:
	var f := j.fiche
	var tenue := Tenue.portee(f)
	if Inventaire.est_vide(f["inv"]) and tenue.is_empty():
		return
	var s: Dictionary = saisies.get_or_add(j.ident, {"cases": [], "tenue": {}})
	s["cases"].append_array(f["inv"].filter(func(c): return c != null))
	for e: String in tenue:
		if s["tenue"].has(e):
			s["cases"].append(piece_portee(f, e))
		else:
			s["tenue"][e] = piece_portee(f, e)
		_porter(f, e, null)
	f["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	maj_tenue(j)


## Il remet ce qu'il portait ; ce qui ne tient plus dans son sac est posé « ou ».
func restituer(j: Joueur, saisies: Dictionary, ou: Vector3) -> void:
	var s: Dictionary = saisies[j.ident]
	saisies.erase(j.ident)
	var f := j.fiche
	var cases: Array = s["cases"]
	for e: String in s["tenue"]:
		var c = s["tenue"][e]
		if c is String:              # saisie d'avant l'usure des tenues
			c = {"id": c, "n": 1}
		if f[e] == "":
			_porter(f, e, c)
		else:
			cases.append(c)
	var trop := []
	for c: Dictionary in cases:
		var libre: int = f["inv"].find(null)
		if libre >= 0:
			f["inv"][libre] = c
		else:
			trop.append(c)
	if not trop.is_empty():
		monde.entites.creer_sac(ou, trop, "Sac de " + j.nom, true)
	maj_tenue(j)
	maj_main(j)
	salir(j)
	prevenir(j, "Tu as repris tes affaires." if trop.is_empty() else "Tu as repris tes affaires. Ce qui ne tenait plus est dans un sac, à tes pieds.")


func _ecran_capture(j: Joueur, texte: String) -> void:
	if j.local:
		_capture_locale(texte)
	else:
		_capture_locale.rpc_id(j.pair, texte)


@rpc("authority", "call_remote", "reliable")
func _capture_locale(texte: String) -> void:
	monde.interface.ecran_capture(texte)


func teleporter(j: Joueur, p: Vector3) -> void:
	monde.garage.liberer(j)
	_teleporter.rpc(j.eid, p, j.sauts + 1)


@rpc("authority", "call_local", "reliable")
func _teleporter(eid: int, p: Vector3, saut: int) -> void:
	if monde.entites.liste.has(eid):
		var j: Joueur = monde.entites.liste[eid]
		if j.local or multiplayer.is_server():
			monde.preparer(p)
		j.sauts = saut
		j.placer(p, j.rotation.y)
		j.velocity = Vector3.ZERO
		j.mort = false
		j.collision_layer = 4


# ============================================================ Combat et récolte

@rpc("any_peer", "call_local", "reliable")
func choisir(i: int) -> void:
	var j := _joueur()
	if j and i >= 0 and i < DB.TAILLE_BARRE:
		j.fiche["main"] = i
		maj_main(j)
		salir(j)


func maj_main(j: Joueur) -> void:
	var c = j.fiche["inv"][j.fiche["main"]]
	var id: String = monde.arenes.arme_imposee(j, c["id"] if c != null else "")
	if id != j.objet_main:
		monde.entites.tenir.rpc(j.eid, id)


@rpc("any_peer", "call_local", "reliable")
func attaquer(dir: Vector3, regard: Vector3) -> void:
	var j := _joueur()
	if j == null or j.mort or j.porte != 0 or j.vehicule or not dir.is_finite() or not regard.is_finite():
		return
	var t := Time.get_ticks_msec() / 1000.0
	if _recharge.get(j.pair, 0.0) > t:
		return
	var arme := Rarete.fiche(j.objet_main, Rarete.en_main(j))
	var cadence: float = arme.get("cadence", 0.6)
	_recharge[j.pair] = t + cadence * 0.85
	j.repit = 0.0
	var objet := j.objet_main
	if arme.get("type", "") == "tir":
		monde.combat.tirer(j, objet, dir.normalized())
		return
	if arme.has("moteur"):
		if monde.combat.recharge_en_cours(j) or Combat.prets(j.fiche, objet) <= 0:
			return
		Combat.user(j.fiche, objet)
		salir(j)
		monde.bruit(j.global_position, arme["bruit"])
		monde.entites.montrer_action(j, "moteur")
		_frapper(j, arme, regard)
		return
	monde.entites.montrer_action(j, "poing" if arme.is_empty() else "attaque", 1.25 / maxf(cadence, 0.4) * 0.75)
	await get_tree().create_timer(Gestes.PORTE / arme.get("rythme", 1.0)).timeout
	if not is_instance_valid(j) or j.mort or j.objet_main != objet:
		return
	if arme.get("type", "") == "jet":
		monde.combat.lancer(j, objet, dir.normalized())
		return
	_frapper(j, arme, regard)


func _frapper(j: Joueur, arme: Dictionary, regard: Vector3) -> void:
	var portee: float = arme.get("portee", 2.0)
	if monde.bagnes.coup_de_pioche(j, regard, arme):
		return
	var plat := Vector3(regard.x, 0, regard.z).normalized()
	var cibles := []
	for e: Entite in monde.entites.liste.values():
		if monde.combat.intouchable(e, j) or ((e is Joueur or (e is Animal and not e.sauvage())) and not j.atteint(e)):
			continue
		var v := e.global_position - j.global_position
		if absf(v.y) > 2.5:
			continue
		v.y = 0
		var d := v.length()
		# Un blob au travail ne prend un coup que si on le vise vraiment
		if e is Blob and not e.sauvage() and (d > 1.8 or plat.angle_to(v) > 0.35):
			continue
		if d < portee and (d < 0.9 or plat.angle_to(v) < 0.75):
			cibles.append([d, e])
	cibles.sort_custom(func(a, b): return a[0] < b[0])
	if not cibles.is_empty():
		var comp := "force" if arme.has("degats") else "mains"      # selon ce qu'il a en main
		var degats: float = arme.get("degats", 7.0) * (1.0 + j.niveau(comp) * (0.02 if comp == "force" else 0.04))
		var effort: float = clampf(arme.get("cadence", 0.6) / 0.6, 0.15, 1.3)
		var use := false
		for k in mini(arme.get("cibles", 2), cibles.size()):
			var e: Entite = cibles[k][1]
			use = use or not e is Blob
			var n := degats * (1.0 if k == 0 else (0.75 if arme.has("cibles") else 0.5))
			if arme.has("surprise") and e is Zombie and e._cible == null and e.avant().dot(e.global_position - j.global_position) > 0.0:
				n *= arme["surprise"]
				monde.effets.chiffre.rpc(e.global_position + Vector3.UP * (e.taille + 0.35), "Par surprise !", Color(1.0, 0.45, 0.2))
			e.blesser(n * Combat.adouci(e), j)
			monde.combat.infliger(e, arme, j)
			_soutien(j, e)
		if use:
			user_arme(j, j.objet_main)
		gagner(j, comp, (2.0 if not cibles[0][1] is Blob else 0.3) * effort)
		_touche_porte(j, 0.2 if arme.has("moteur") else clampf(arme.get("degats", 7.0) / 34.0, 0.6, 1.5))
		monde.bruit(j.global_position, 10.0)
		return
	var i := monde.nature.visee(j.global_position, regard, portee + 0.3, false)
	if i < 0:
		return
	var def: Dictionary = DB.NATURE[monde.gen.nat_type[i]]
	var puissance: float = arme.get(def["outil"], 2.0 if def["outil"] == "bois" else 1.0)
	puissance *= 1.0 + j.niveau("recolte") * 0.02
	monde.bruit(monde.gen.nat_pos[i], 26.0)
	if arme.get(def["outil"], 0.0) < 10.0:
		_conseil(j, "Il te faut une hache." if def["outil"] == "bois" else "Il te faut une pioche.")
	var butin := monde.nature.frapper(i, puissance, j.global_position)
	gagner(j, "recolte", 0.3 if arme.has("moteur") else 1.2)
	_touche_porte(j, 0.1 if arme.has("moteur") else 0.6)
	for o: String in butin:
		donner(j, o, butin[o])


## Le coup a porté : celui qui frappe le sent dans son bras et sa caméra.
func _touche_porte(j: Joueur, force: float) -> void:
	if j.local:
		j.impact(force)
	else:
		_impact_recu.rpc_id(j.pair, force)


@rpc("authority", "call_remote", "unreliable")
func _impact_recu(force: float) -> void:
	if monde.local:
		monde.local.impact(force)


var _conseils := {}
func _conseil(j: Joueur, texte: String) -> void:
	var t := Time.get_ticks_msec()
	if _conseils.get([j.pair, texte], -100000) < t - 12000:
		_conseils[[j.pair, texte]] = t
		prevenir(j, texte)


func _soutien(j: Joueur, e: Entite) -> void:
	if e is Blob:
		return
	var a := monde.entites.compagnon(j.ident)
	if a and a.ordre == "suivre":
		a.aider(e)


func _rayon(de: Vector3, a: Vector3, j: Joueur) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(de, a, (1 | 2 | 8 | Blob.COUCHE) | (4 if monde.pvp else 0), [j.get_rid()] if is_instance_valid(j) else [])
	return j.get_world_3d().direct_space_state.intersect_ray(q)


# ============================================================ Interactions

## Cherche ce que le joueur peut utiliser. Tourne chez le joueur, juste pour l'affichage.
func trouver_cible(j: Joueur) -> Dictionary:
	var p := j.global_position
	var dir := j.avant_camera()
	if j.porte != 0:
		var v := _vehicule_proche(p, dir, 2.0)
		if v and v.ferme() and v.occupants.has(0):
			return {"genre": "conduire", "id": v.eid, "texte": "Monter avec %s" % monde.entites.liste[j.porte].nom}
	if j.porte != 0 and monde.entites.liste.has(j.porte):
		var nom: String = monde.entites.liste[j.porte].nom
		var id := monde.elevage.soigneur_proche(p)
		if id == "":
			id = monde.elevage.infirmerie_ici(p)
		if id != "" and monde.entites.liste[j.porte] is Animal:
			return {"genre": "infirmerie", "id": id, "texte": "Faire soigner " + nom}
		if monde.entites.liste[j.porte] is Animal and monde.elevage.lit_libre(p) >= 0:
			return {"genre": "coucher", "id": j.porte, "texte": "Coucher %s dans le lit" % nom}
		var prison := monde.captifs.usage(j)
		return prison if not prison.is_empty() else {"genre": "poser", "id": j.porte, "texte": "Poser " + nom}
	if j.fiche.get("prison", -1) >= 0 and monde.cages_fermees[j.fiche["prison"]]:
		return monde.crochetage.usage(j, "cage", j.fiche["prison"], "la cage", "cage")
	if j.fiche.get("geole", "") != "":
		return monde.villes[j.fiche["geole"]].prison.cible(p, dir, j)
	if j.objet_main == "collier":
		var a := monde.entites.animal_vise(j, dir)
		if a:
			return {"genre": "dresser", "id": a.eid, "texte": "Apprivoiser : " + a.nom}
	# Ce qu'on regarde directement : constructions
	var q := PhysicsRayQueryParameters3D.create(j.camera.global_position, j.camera.global_position - j.camera.global_basis.z * 8.0, 1 | 2, [j.get_rid()])
	var r := j.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and r["collider"].has_meta("porte_ville") and r["position"].distance_to(p + Vector3.UP) < 2.6:
		var cle: String = r["collider"].get_meta("porte_ville")
		return {"genre": "porte_ville", "id": cle, "texte": "Porte fermée à clé" if porte_ville(cle)[0].verrous.has(porte_ville(cle)[1]) else "Fermer la porte" if porte_ville(cle)[0].portes[porte_ville(cle)[1]]["ouverte"] else "Ouvrir la porte"}
	if not r.is_empty() and r["collider"].has_meta("sid") and r["position"].distance_to(p + Vector3.UP) < 3.6:
		var sid: int = r["collider"].get_meta("sid")
		var s: Dictionary = monde.structures.pieces.get(sid, {})
		match s.get("type", ""):
			"mur_porte":
				return {"genre": "porte", "id": sid, "texte": ("Fermer la porte" if s["ouverte"] else "Ouvrir la porte") + MAINTENIR, "detruire": sid}
			"": pass
			_:
				# Dans un garage, on regarde toujours un mur : seul son établi compte
				if DB.CONSTRUCTIONS[s["type"]]["cat"] != "Structure" and (s["type"] != "garage" or r["position"].distance_to(s["t"] * Vector3(Structures.GARAGE_X - 0.4, 1.0, 0.3)) < 1.7):
					return _usage_piece(sid)
	var surpris := monde.assommades.viser(j, dir)
	if not surpris.is_empty():
		return surpris
	# Personnages, animaux et sacs
	var meilleur := {}
	var note := 3.2
	for e: Entite in monde.entites.liste.values():
		if e == j or not e.visible or (e is Zombie and (not e.captif or e.mort or e.place >= 0 or e.porteur != 0)) or (e is Soldat and not e is Voyageur) or e is Joueur or e is Vehicule or (e is Animal and (e.sauvage() or e.a_bord or e.porteur != 0 or (e.maitre != j.ident and not e.a_vendre() and e.soin != "inconscient"))):
			continue
		var v := e.global_position - p
		v.y = 0
		var d := v.length()
		if d < note and (d < 0.9 or dir.angle_to(v) < 0.8) and absf(e.global_position.y - p.y) < 2.5:
			var choix := {}
			if e is Pnj:
				if e.mort:
					continue
				choix = {"genre": "pnj", "id": e.eid, "texte": ("Commercer avec " if e.donnees.has("rayon") else ("Négocier avec " if e.donnees.has("diplomate") else "Parler à ")) + e.nom}
			elif e is Zombie:
				choix = {"genre": "captif", "id": e.eid, "texte": "Porter %s (%s)" % [e.nom, "ligoté" if e.noue else "inconscient"]}
			elif e is Survivant:
				var u := monde.recrues.usage(j, e)
				if not u.is_empty():
					choix = u
			elif e is Voyageur:
				if not e.mort:
					choix = {"genre": "voyageur", "id": e.eid, "texte": "Parler à " + e.nom}
			elif e is Acheteur:
				if not e.mort:
					choix = {"genre": "acheteur", "id": e.eid, "texte": "Parler à " + e.nom}
			elif e is Citoyen:
				if not e.mort and j.objet_main == "corde" and e.metier != "garde":
					choix = {"genre": "ligoter", "id": e.eid, "texte": "Ligoter et enlever " + e.nom, "maintenir": 2.5}
				elif not e.mort:
					choix = {"genre": "citoyen", "id": e.eid, "texte": ("Commercer avec " if e.ville.a_son_etal(e) else ("Négocier avec " if e.metier == "maire" else ("Se faire soigner par " if _soignant(e) and monde.elevage.a_soigner(j) else "Parler à "))) + e.nom}
			elif e is Sac:
				choix = {"genre": "conteneur", "id": "e:%d" % e.eid, "texte": "Fouiller : " + e.nom}
			elif e is Blob:
				var texte := "Dire bonjour au blob"
				var genre_blob := "blob"
				if e.a_vendre():
					texte = "Voir les blobs à vendre"
				elif e.tache == "marchand" and monde.villes.has(e.cite) and monde.villes[e.cite].commerce_du_blob(e) != "":
					texte = "Commercer avec " + e.nom
				elif e.maitre == j.ident:
					texte = "Donner un ordre à " + e.nom
					genre_blob = "ordres"
				elif not e.sauvage():
					texte = ("Aller blober avec " if e.ordre == "blober" else "Dire bonjour à ") + e.nom
				choix = {"genre": genre_blob, "id": e.eid, "texte": texte}
			elif e is Animal and e.a_vendre():
				choix = {"genre": "bete", "id": e.eid, "texte": "Voir les animaux à vendre"}
			elif e is Animal and e.soin == "inconscient":
				choix = {"genre": "porter", "id": e.eid, "texte": "Porter %s (inconscient)" % e.nom}
			elif e is Animal and e.soin == "convalescence":
				choix = {"genre": "repos", "id": e.eid, "texte": "%s se remet : encore %d h" % [e.nom, ceili(maxf(e.echeance - monde.elevage.heure(), 0.0))]}
			elif e is Animal and e.soin == "alite":
				choix = {"genre": "repos", "id": e.eid, "texte": "%s se réveille dans %d s" % [e.nom, ceili(maxf(e.echeance - monde.elevage.heure(), 0.0) * 60.0)]}
			elif e is Animal and not e.mort:
				var usage := monde.elevage.usage(e, j.objet_main)
				if usage != "":
					choix = {"genre": "soin", "id": e.eid, "texte": "%s %s (%s)" % [usage, e.nom, DB.nom_objet(j.objet_main).to_lower()]}
				else:
					choix = {"genre": "ordres", "id": e.eid, "texte": "Donner un ordre à " + e.nom}
			# Un mort ou quelqu'un à qui on n'a rien à dire ne cache pas le butin tombé à ses pieds
			if not choix.is_empty():
				note = d
				meilleur = choix
	var engin := _vehicule_proche(p, dir, minf(note, Garage.PORTEE))
	if engin:
		note = engin.distance(p)
		meilleur = _usage_vehicule(j, engin)
	for i in monde.gen.caisses.size():
		var v: Vector3 = monde.gen.caisses[i]["pos"] - p
		if absf(v.y) > 2.5:
			continue
		v.y = 0
		var d := v.length()
		if d < note and (d < 1.0 or dir.angle_to(v) < 0.8):
			note = d
			meilleur = {"genre": "conteneur", "id": "c:%d" % i, "texte": "Prendre la carte d'accès" if monde.gen.caisses[i]["table"].begins_with("carte_") else "Fouiller la caisse" + (" du chef" if monde.gen.caisses[i]["table"] in ["chef", "nid"] else "") if monde.gen.caisses[i]["table"] != "boss" else "Ouvrir le trésor"}
	if meilleur.is_empty():
		meilleur = monde.sous_sols.cible(p, dir, j)
		if not meilleur.is_empty():
			return meilleur
	var piece := monde.structures.a_portee(p, dir, minf(note, 2.6))
	if piece < 0 and meilleur.get("genre", "") == "ordres" and monde.entites.liste[meilleur["id"]].get("ordre") == "elevage":
		# Une bête qui se presse autour de la mangeoire ne la cache pas
		piece = monde.structures.a_portee(p, dir, 2.6)
		if piece >= 0 and not monde.structures.pieces[piece]["type"] in Structures.MANGEOIRES:
			piece = -1
	if piece >= 0:
		meilleur = _usage_piece(piece)
	elif meilleur.is_empty():
		var q2 := monde.structures.feu_public(p, 2.8)
		if q2 != Vector3.INF and dir.angle_to((q2 - p) * Vector3(1, 0, 1)) < 0.9:
			meilleur = {"genre": "panneau", "id": q2, "texte": "Utiliser le feu de camp"}
	if meilleur.is_empty():
		var i := monde.garage.epave_proche(p, dir)
		if i >= 0:
			meilleur = {"genre": "", "id": i, "texte": "Épave déjà fouillée"} if monde.garage.vide(i) else monde.fouille.epave(monde.gen.decors[i])
	if meilleur.is_empty() and monde.structures.garage_en(p) >= 0:
		meilleur = _usage_piece(monde.structures.garage_en(p))
	if meilleur.is_empty():
		meilleur = monde.casino.cible(p, dir, j)
	if meilleur.is_empty():
		var v := monde.ville_en(p, 30.0)
		if v:
			meilleur = v.prison.cible(p, dir, j)
			if meilleur.is_empty():
				meilleur = v.cible(p, dir)
			if meilleur.is_empty() and monde.elevage.infirmerie_ici(p) != "" and monde.elevage.a_soigner(j):
				meilleur = {"genre": "infirmerie", "id": v.plan.id, "texte": "Se faire soigner"}
	if meilleur.is_empty():
		meilleur = monde.jeux.cible(p, dir, j)
	if meilleur.is_empty():
		meilleur = monde.bagnes.cible(p, dir, j)
	if meilleur.is_empty():
		meilleur = monde.auberges.cible(p, dir, j)
	if meilleur.is_empty():
		meilleur = monde.fouille.cible(p, dir, j)
	if not meilleur.is_empty():
		return meilleur
	var n := monde.nature.visee(p, dir, 2.4, true)
	if n >= 0:
		return {"genre": "nature", "id": n, "texte": "Ramasser : " + DB.NATURE[monde.gen.nat_type[n]]["nom"]}
	if pres_eau(p, dir):
		var tenu := _gourde_a_remplir(j.fiche.get("inv", [])) >= 0
		return {"genre": "eau", "id": 0, "texte": "Remplir la gourde" if tenu else "Boire (risque d'infection)"}
	return destructible(j, 3.6)


## Ce qu'on peut détruire en regardant droit dessus : une pièce posée, ou un bâtiment de sa propre ville.
## « detruire » vaut le numéro de la pièce, ou [ville, genre, numéro].
func destructible(j: Joueur, portee: float) -> Dictionary:
	var cam := j.camera
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * (portee + 6.0), 1 | 2 | Pieges.COUCHE, [j.get_rid()])
	var r := j.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or r["position"].distance_to(j.global_position + Vector3.UP) > portee:
		return {}
	var nom := ""
	var quoi: Variant = -1
	if r["collider"].has_meta("sid"):
		quoi = r["collider"].get_meta("sid")
		if monde.structures.pieces.has(quoi):
			nom = DB.CONSTRUCTIONS[monde.structures.pieces[quoi]["type"]]["nom"]
	else:
		var v := monde.ville_en(r["position"])
		if v and v.appartient(j) and v.batiment_a(j.global_position) < 0:
			var x := v.chantiers.vise(r["position"])
			if not x.is_empty() and (x["genre"] == "parcelle" or (r["normal"].y < 0.5 and v.plan.terrains[x["id"]]["type"] != "mairie")):
				quoi = [v.plan.id, x["genre"], x["id"]]
				nom = x["nom"]
	return {"genre": "", "id": 0, "texte": "Maintenir pour détruire : " + nom.to_lower(), "detruire": quoi, "nom": nom} if nom != "" else {}


## Coffres et mangeoires s'ouvrent, tout le reste a son panneau d'actions.
func _usage_piece(sid: int) -> Dictionary:
	var c := _action_piece(sid)
	c["texte"] += MAINTENIR
	c["detruire"] = sid
	return c


func _action_piece(sid: int) -> Dictionary:
	var type: String = monde.structures.pieces[sid]["type"]
	match type:
		"coffre":
			return {"genre": "conteneur", "id": "s:%d" % sid, "texte": "Ouvrir le coffre"}
		"mangeoire":
			return {"genre": "conteneur", "id": "s:%d" % sid, "texte": "Remplir la mangeoire"}
		"potager":
			var c: Dictionary = monde.structures.pieces[sid]["culture"]
			if c["plante"] == "":
				return {"genre": "panneau", "id": sid, "texte": "Semer dans le potager"}
			var nom: String = DB.CULTURES[c["plante"]]["nom"]
			if Cultures.mure(monde.structures.pieces[sid]):
				return {"genre": "recolter", "id": sid, "texte": "Récolter : " + nom}
			return {"genre": "panneau", "id": sid, "texte": "%s : %d %%%s" % [nom, floori(c["pousse"] * 100.0), "" if c["eau"] > 0.0 else ", à arroser"]}
		"recuperateur":
			return {"genre": "panneau", "id": sid, "texte": "Récupérateur d'eau : %d / %d" % [floori(monde.structures.pieces[sid]["eau"]), Cultures.CUVE]}
		"machoires", "balancier" when Pieges.a_retendre(monde.structures.pieces[sid]):
			return {"genre": "retendre", "id": sid, "texte": "Retendre : " + DB.CONSTRUCTIONS[type]["nom"].to_lower()}
		"palissade", "pieux", "cloture", "barbeles", "pointes", "machoires", "balancier", "alarme", "fougasse", "mine_sol":
			return {"genre": "panneau", "id": sid, "texte": "Réparer ou démolir : " + DB.CONSTRUCTIONS[type]["nom"].to_lower()}
		"poteau", "cellule":
			var n := monde.captifs.occupants(sid)
			if n.is_empty():
				return {"genre": "panneau", "id": sid, "texte": "%s : personne" % DB.CONSTRUCTIONS[type]["nom"]}
			return {"genre": "panneau", "id": sid, "texte": "S'occuper de " + (n[0].nom if n.size() == 1 else "%d prisonniers" % n.size())}
	return {"genre": "panneau", "id": sid, "texte": "Utiliser : " + DB.CONSTRUCTIONS[type]["nom"]}


## Case de la gourde à remplir : une vide, sinon une d'eau sale entamée. -1 = aucune.
func _gourde_a_remplir(inv: Array) -> int:
	var r := -1
	for i in inv.size():
		if inv[i] != null and inv[i]["id"] == "gourde_vide":
			return i
		if inv[i] != null and inv[i]["id"] == "eau_sale" and inv[i].has("g"):
			r = i
	return r


## Infirmier de service : sa ville a une infirmerie debout, et il ne dort pas.
func _soignant(c: Citoyen) -> bool:
	return c.metier == "soignant" and c.etat != "dort" and c.sort == "routine" and monde.elevage.soigneurs.has(c.ville.plan.id)


func _vehicule_proche(p: Vector3, dir: Vector3, portee: float) -> Vehicule:
	var r: Vehicule = null
	for e: Entite in monde.entites.liste.values():
		if not e is Vehicule or absf(e.global_position.x - p.x) > 12.0 or absf(e.global_position.z - p.z) > 12.0 or absf(e.global_position.y - p.y) > 2.5:
			continue
		var d: float = e.distance(p)
		var v := e.global_position - p
		v.y = 0
		if d < portee and (d < 0.7 or dir.angle_to(v) < 1.2):
			portee = d
			r = e
	return r


func _usage_vehicule(j: Joueur, v: Vehicule) -> Dictionary:
	var soin := monde.garage.soin(v, j.objet_main)
	if not soin.is_empty():
		return soin
	if v.cote_coffre(j.global_position):
		return {"genre": "conteneur", "id": "e:%d" % v.eid, "texte": "Ouvrir le panier" if v.def.get("coffre_devant", false) else "Ouvrir le coffre"}
	var etat := "état %d %%" % roundi(v.pv / v.pv_max * 100.0)
	if v.def["reservoir"] > 0.0:
		etat += ", essence %d / %d L" % [roundi(v.carburant), v.def["reservoir"]]
	return {"genre": "conduire", "id": v.eid, "texte": "%s : %s (%s)" % ["Conduire" if v.occupants[0] == 0 else "Monter", v.nom, etat]}


## « ville:numéro » -> [Ville, numéro de terrain], ou rien si cette porte n'existe pas.
func porte_ville(cle: Variant) -> Array:
	if not cle is String or not monde.villes.has(cle.get_slice(":", 0)):
		return []
	var v: Ville = monde.villes[cle.get_slice(":", 0)]
	var i := int(cle.get_slice(":", 1))
	return [v, i] if i >= 0 and i < v.portes.size() and v.portes[i] else []


## La ville d'une clé de réserve « v:ville:numéro ».
func ville_de(cle: String) -> Ville:
	return monde.villes.get(cle.get_slice(":", 1))


func pres_eau(p: Vector3, dir: Vector3) -> bool:
	return p.y < 0.6 and monde.gen.hauteur(p.x + dir.x * 1.6, p.z + dir.z * 1.6) < -0.05


@rpc("any_peer", "call_local", "reliable")
func interagir(genre: String, id: Variant) -> void:
	var j := _joueur()
	if j == null or j.mort:
		return
	var p := j.global_position
	if j.vehicule:
		if genre == "descendre":
			monde.garage.descendre(j)
		return
	if genre in ["citoyen", "discuter", "survivant", "acheteur"] and id is int and monde.entites.liste.has(id) and monde.entites.liste[id].assomme > 0.0:
		return
	match genre:
		"assommer":
			if id is int and monde.entites.liste.has(id):
				monde.assommades.tenter(j, monde.entites.liste[id])
		"conduire", "plein", "reparer":
			if id is int and monde.entites.liste.get(id) is Vehicule:
				var v: Vehicule = monde.entites.liste[id]
				match genre:
					"conduire": monde.garage.monter(j, v)
					"plein": monde.garage.remplir(j, v)
					"reparer": monde.garage.reparer(j, v)
		"entree_grotte":
			monde.sous_sols.utiliser(j, id)
		"sortie_grotte":
			monde.sous_sols.sortir(j)
		"nature":
			if id is int and id >= 0 and id < monde.gen.nat_type.size() and monde.gen.nat_pos[id].distance_to(p) < 5.0 and DB.NATURE[monde.gen.nat_type[id]]["outil"] == "main":
				var butin := monde.nature.recolter(id, p)
				if not butin.is_empty():
					monde.entites.montrer_action(j, "ramasser")
					Sons.jouer("ramasser", p)
					gagner(j, "recolte", 0.8)
				for o: String in butin:
					donner(j, o, butin[o])
		"retendre":
			if _structure_proche(id, p):
				monde.pieges.retendre(id)
				monde.entites.montrer_action(j, "utiliser")
		"porte":
			if _structure_proche(id, p) and monde.structures.a_autrui(id, j.ident):
				prevenir(j, "Porte verrouillée : elle est à un autre joueur. Un explosif en viendrait à bout.")
			elif _structure_proche(id, p):
				monde.structures.basculer_porte(id, p)
		"porte_ville":
			var q := porte_ville(id)
			if not q.is_empty() and q[0].portes[q[1]]["centre"].distance_to(p) < 6.0:
				if q[0].verrous.has(q[1]):
					prevenir(j, "C'est fermé à clé. Derrière, on entend : « %s »" % Textes.hasard("Blober : bruits derrière la porte"))
				else:
					q[0].basculer_porte(q[1], p)
		"citoyen", "discuter":
			if id is int and monde.entites.liste.get(id) is Citoyen and monde.entites.liste[id].global_position.distance_to(p) < 5.0:
				var c: Citoyen = monde.entites.liste[id]
				if genre == "citoyen" and _soignant(c) and monde.elevage.proposer(j, c.ville.plan.id, c):
					c.ecouter(j)
				elif genre == "citoyen" and c.ville.societe.proprietaire == j.ident:
					aborder_habitant(id)          # chez soi, on donne des ordres à tout le monde
				else:
					c.ville.parler(j, c)
		"survivant":
			if id is int and monde.entites.liste.get(id) is Survivant:
				monde.recrues.aborder(j, monde.entites.liste[id])
		"acheteur":
			if id is int and monde.entites.liste.get(id) is Acheteur and monde.entites.liste[id].global_position.distance_to(p) < 5.0:
				monde.negoce.parler(j, monde.entites.liste[id])
		"voyageur":
			if id is int and monde.entites.liste.get(id) is Voyageur and monde.entites.liste[id].global_position.distance_to(p) < 5.0:
				monde.convois.parler(j, monde.entites.liste[id])
		"captif":
			if id is int and monde.entites.liste.has(id):
				monde.captifs.porter(j, monde.entites.liste[id])
		"emporter":
			if id is int and monde.entites.liste.has(id):
				monde.captifs.emporter(j, monde.entites.liste[id])
		"installer":
			if id is int:
				monde.captifs.installer(j, id)
		"ligoter":
			if id is int and monde.entites.liste.get(id) is Citoyen:
				monde.recrues.ligoter(j, monde.entites.liste[id])
		"chantier":
			if id is String and monde.villes.has(id.get_slice(":", 0)):
				monde.villes[id.get_slice(":", 0)].chantiers.aider(j, int(id.get_slice(":", 1)))
		"maison":
			if id is String and monde.villes.has(id.get_slice(":", 0)):
				monde.villes[id.get_slice(":", 0)].acheter_maison(j, int(id.get_slice(":", 1)))
		"ecriteau":
			if id is String and monde.villes.has(id.get_slice(":", 0)):
				monde.villes[id.get_slice(":", 0)].ouvrir_panneau(j, int(id.get_slice(":", 1)))
		"coffre_ville":
			if id is String and monde.villes.has(id):
				monde.villes[id].ouvrir_coffre(j)
		"registre":
			if id is String and monde.villes.has(id):
				monde.villes[id].lire_registre(j)
		"panneau":
			if _structure_proche(id, p) or (id is Vector3 and monde.structures.feu_public(id, 0.5) != Vector3.INF and id.distance_to(p) < 6.0):
				_maj_base(j)
				salir(j)
				if j.local:
					_panneau(id)
				else:
					_panneau.rpc_id(j.pair, id)
		"recolter":
			if id is int:
				monde.cultures.recolter(id)
		"autour":
			monde.ramassage.ouvrir(j)
		"lit":
			if _structure_proche(id, p):
				_dormir(j)
		"conteneur":
			if id is String:
				_ouvrir(j, id)
		"pnj":
			if id is int and monde.entites.liste.get(id) is Pnj and monde.entites.liste[id].global_position.distance_to(p) < 5.0:
				var s: Pnj = monde.entites.liste[id]
				if not s.donnees.has("soigneur") or not monde.elevage.proposer(j, s.donnees["soigneur"], s):
					_parler(j, s)
		"blob":
			if id is int and monde.entites.liste.get(id) is Blob and monde.entites.liste[id].global_position.distance_to(p) < 6.0:
				_aborder_blob(j, monde.entites.liste[id])
		"bete":
			if id is int and monde.entites.liste.get(id) is Animal and monde.entites.liste[id].a_vendre() and monde.entites.liste[id].global_position.distance_to(p) < 6.0:
				monde.commerce.ouvrir(j, monde.entites.liste[id].maitre.substr(1), "", "animaux")
		"casino":
			if id is Vector3:
				monde.casino.utiliser(j, id)
		"lit_auberge":
			monde.auberges.dormir(j, id is String and id == "comptoir")
		"dresser":
			if id is int:
				_dresser(j, id)
		"porter":
			if id is int and monde.entites.liste.get(id) is Animal and monde.entites.liste[id].global_position.distance_to(p) < 6.0:
				monde.elevage.porter(j, monde.entites.liste[id])
		"poser":
			if j.porte != 0:
				monde.elevage.poser(j)
		"coucher":
			monde.elevage.coucher(j)
		"infirmerie":
			if id is String and id != "" and (monde.elevage.soigneur_proche(p) == id or monde.elevage.infirmerie_ici(p) == id) and not monde.elevage.proposer(j, id):
				prevenir(j, "Personne ne te soignera ici." if monde.elevage.a_soigner(j) else "Tout le monde est en pleine forme.")
		"soin":
			if id is int and monde.entites.liste.get(id) is Animal:
				monde.elevage.donner(j, monde.entites.liste[id], j.objet_main)
		"eau":
			if p.y < 1.0:
				var k := _gourde_a_remplir(j.fiche["inv"])
				if k >= 0 and j.fiche["inv"][k]["id"] == "gourde_vide":
					Inventaire.retirer(j.fiche["inv"], "gourde_vide", 1)
					donner(j, "eau_sale", 1)
				elif k >= 0:
					j.fiche["inv"][k].erase("g")
					salir(j)
				else:
					j.fiche["soif"] = minf(j.fiche["soif"] + 25.0, 100.0)
					j.fiche["infection"] = minf(j.fiche["infection"] + 4.0, 100.0)
					salir(j)
				monde.entites.montrer_action(j, "ramasser")
				Sons.jouer("eau", p)
		"crocheter":
			if id is String:
				monde.fouille.crocheter(j, id)
		"serrure", "geole", "saisie", "offrande":
			if id is String and monde.villes.has(id):
				monde.villes[id].prison.utiliser(j, genre)
		"jeux":
			if id is String:
				monde.jeux.utiliser(j, id)
		"bagne":
			if id is String:
				monde.bagnes.utiliser(j, id)
		"cage":
			if id is int and id == j.fiche["prison"] and monde.crochetage.tenter(j, "cage", p):
				monde.ouvrir_cage(id, false)
				prevenir(j, "La cage est ouverte. Accroupis-toi ({accroupi}) : dans leur dos, les zombies ne te voient pas. La sortie est droit devant, dos au feu.")


@rpc("authority", "call_remote", "reliable")
func _panneau(id: Variant) -> void:
	monde.interface.montrer_panneau(id)


func _structure_proche(sid: Variant, p: Vector3) -> bool:
	return sid is int and monde.structures.pieces.has(sid) and monde.structures.pieces[sid]["t"].origin.distance_to(p) < (6.0 if monde.structures.pieces[sid]["type"] != "garage" else 9.0)


func _ouvrir_menu(j: Joueur, onglet: String) -> void:
	if j.local:
		_menu(onglet)
	else:
		_menu.rpc_id(j.pair, onglet)


@rpc("authority", "call_remote", "reliable")
func _menu(onglet: String) -> void:
	monde.interface.ouvrir_menu(onglet)


## prix : ce que coûte ce lit, à payer au réveil ; -1 = son propre lit. Renvoie faux si ce n'est pas possible.
func _dormir(j: Joueur, prix := -1) -> bool:
	if not monde.ciel.nuit():
		prevenir(j, "Tu ne peux dormir que la nuit.")
		return false
	for z in monde.entites.de_genre("zombie"):
		if not z.mort and not z.captif and z.global_position.distance_to(j.global_position) < 25.0:
			prevenir(j, "Impossible de dormir : des zombies rôdent.")
			return false
	_dormeurs[j.pair] = prix
	var js := monde.entites.joueurs()
	if _dormeurs.size() < js.size():
		annoncer("%s veut dormir (%d/%d)." % [j.nom, _dormeurs.size(), js.size()])
		return true
	var lits := _dormeurs.duplicate()
	_dormeurs.clear()
	if monde.ciel.heure > 12.0:
		monde.ciel.jour += 1
	monde.ciel.heure = 6.5
	monde.ciel.regler.rpc(monde.ciel.jour, monde.ciel.heure)
	for k in js:
		k.fiche["faim"] = maxf(k.fiche["faim"] - 15.0, 5.0)
		k.fiche["soif"] = maxf(k.fiche["soif"] - 18.0, 5.0)
		var a_l_auberge: bool = lits.get(k.pair, -1) >= 0
		k.fiche["pv"] = minf(k.fiche["pv"] + (100.0 if a_l_auberge else 40.0), k.fiche["pv_max"])
		if a_l_auberge:
			k.fiche["chaleur"] = 100.0
			monde.auberges.regler(k, lits[k.pair])
		salir(k)
	for a: Animal in monde.entites.de_genre("animal"):
		if not a.sauvage() and not a.mort:
			a.pv = minf(a.pv + a.pv_max * 0.4, a.pv_max)
			monde.entites.synchro_pv(a)
	_reveil.rpc()
	monde.enregistrer()
	return true


@rpc("authority", "call_local", "reliable")
func _reveil() -> void:
	monde.interface.fondu("Un nouveau jour se lève...")


# --- Animaux ---

@rpc("any_peer", "call_local", "reliable")
func dresser(eid: int) -> void:
	var j := _joueur()
	if j:
		_dresser(j, eid)


func _dresser(j: Joueur, eid: int) -> void:
	var a = monde.entites.liste.get(eid)
	if j.mort or j.en_cage or j.porte != 0 or j.objet_main != "collier" or not a is Animal or a.mort or not a.sauvage() or a.global_position.distance_to(j.global_position) > 7.0:
		return
	a.canaliser(j)


## Avancement du dressage à l'écran de ce joueur ; négatif = fini ou interrompu.
func progres(j: Joueur, v: float) -> void:
	if j.local:
		_progres(v)
	elif j.pair in multiplayer.get_peers():
		_progres.rpc_id(j.pair, v)


@rpc("authority", "call_remote", "reliable")
func _progres(v: float) -> void:
	monde.interface.jauge(v, "Apprivoisement, reste près de lui")


func _ordre(j: Joueur, a: Animal, ordre: String) -> void:
	if a.mort:
		prevenir(j, "%s n'est pas en état de t'écouter." % a.nom)
		return
	if ordre == "travailler" and not a.adulte():
		prevenir(j, "%s est encore trop petit pour récolter." % a.nom)
		return
	var poste := a.global_position if ordre == "rester" else j.global_position
	if ordre == "elevage":
		var sid := monde.structures.mangeoire_proche(j.global_position, Elevage.RAYON)
		if sid < 0:
			prevenir(j, "Il faut un élevage ou une mangeoire à moins de %d m. Construction, Élevage." % Elevage.RAYON)
			return
		poste = monde.structures.pieces[sid]["t"].origin
	var ancien: Animal = null
	match ordre:
		"suivre":
			ancien = monde.elevage.prendre_avec(a)
		"base":
			monde.elevage.envoyer_a_la_base(a)
			poste = a.poste
		_:
			a.compagnon = a.compagnon and ordre == "rester"
			a.ordre = ordre
	a.poste = poste
	a._cible = null
	a._but = Vector3.INF
	a.sac = {}
	a._tache = -1
	monde.entites.synchro_animal(a)
	if ordre == "travailler" and monde.structures.coffres_autour(a.poste, 40.0, a.maitre).is_empty():
		prevenir(j, "%s va récolter, mais il lui faut un coffre à moins de 40 m." % a.nom)
	elif ordre == "base" and not monde.elevage.a_une_base(a):
		prevenir(j, "Tu n'as pas encore de base : %s attend ici et la rejoindra dès que tu auras construit." % a.nom)
	elif ancien:
		prevenir(j, "%s te suit. %s rejoint la base." % [a.nom, ancien.nom])
	else:
		prevenir(j, "%s : %s" % [a.nom, {"suivre": "te suit", "rester": "reste ici", "base": "part garder la base", "travailler": "récolte et remplit le coffre", "elevage": "vit maintenant dans l'enclos"}[ordre]])


# --- Blobs ---

func _aborder_blob(j: Joueur, b: Blob) -> void:
	if b.a_vendre():
		monde.commerce.ouvrir(j, b.maitre.substr(1), "Blobs", "blobs" if monde.villes.has(b.maitre.substr(1)) else "")
	elif monde.villes.has(b.cite) and monde.villes[b.cite].commerce_du_blob(b) != "":
		b.saluer(j)
		monde.commerce.ouvrir(j, b.cite, "", monde.villes[b.cite].commerce_du_blob(b), b.nom)
	elif b.ordre == "blober":
		monde.blobage.aborder(j, b)
	else:
		b.saluer(j)


@rpc("any_peer", "call_local", "reliable")
func ordonner_blob(eid: int, ordre: String) -> void:
	var j := _joueur()
	var b = monde.entites.liste.get(eid)
	if j == null or not b is Blob or b.maitre != j.ident:
		return
	if ordre.begins_with("cite:"):
		var v: Ville = monde.villes.get(ordre.get_slice(":", 1))
		if v and v.societe.proprietaire == j.ident and ordre.get_slice(":", 2) in Societe.CORVEES:
			b.employer(v.plan.id, ordre.get_slice(":", 2))
			b.crier("travail")
			evenement(j, "employer", "", 1)
			prevenir(j, "%s travaille maintenant pour %s." % [b.nom, v.plan.nom])
			monde.factions.envoyer(j)
		return
	if not (ordre in ["suivre", "rester"] or DB.METIERS.has(ordre)):
		return
	if ordre == "blober":
		var v := monde.blobage.embaucher(b, j)
		if v == null:
			prevenir(j, "Blober, ça ne se fait qu'en ville. Emmène %s dans une ville ou un village." % b.nom)
			return
		b.crier("fier")
		evenement(j, "employer", "", 1)
		prevenir(j, "%s se maquille et part blober à %s." % [b.nom, v.plan.nom] + ("" if monde.blobage._coffre(b, v) >= 0 else " Sans coffre à toi tout près, il gardera ses éclats dans son baluchon."))
		return
	# Changer de métier un blob resté loin ne déplace pas son lieu de travail
	var loin: bool = b.global_position.distance_to(j.global_position) > 50.0
	b.changer_ordre(ordre, b.poste if loin else (b.global_position if ordre == "rester" else j.global_position))
	if not DB.METIERS.has(ordre):
		prevenir(j, "%s %s." % [b.nom, "te suit" if ordre == "suivre" else "reste ici"])
		return
	b.crier("travail")
	evenement(j, "employer", "", 1)
	if monde.structures.coffres_autour(b.poste, Blob.PORTEE_TRAVAIL, b.maitre).is_empty():
		prevenir(j, "%s part blober, mais il lui faut un coffre à moins de %d m." % [b.nom, Blob.PORTEE_TRAVAIL])
	else:
		prevenir(j, "%s part blober : il %s." % [b.nom, DB.METIERS[ordre]["desc"]])


@rpc("any_peer", "call_local", "reliable")
func baluchon(eid: int) -> void:
	var j := _joueur()
	if j:
		_ouvrir(j, "b:%d" % eid)


## Appui bref : attaquer l'ennemi visé, sinon faire attendre ou suivre celui qu'on regarde, ou son compagnon.
@rpc("any_peer", "call_local", "reliable")
func ordre_rapide(ennemi := 0, vise := 0) -> void:
	var j := _joueur()
	if j == null or j.mort or j.en_cage:
		return
	var e = monde.entites.liste.get(vise)
	if e == null and ennemi != 0:
		_lacher_sur(j, ennemi)
		return
	if e == null:
		e = monde.entites.compagnon(j.ident)
	if e == null:
		for b: Blob in monde.entites.blobs_de(j.ident):
			var d := b.global_position.distance_to(j.global_position)
			if d < 25.0 and (e == null or d < e.global_position.distance_to(j.global_position)):
				e = b
	if e == null:
		prevenir(j, "Aucun animal ni blob à toi n'est à portée de voix.")
	elif e.get("maitre") == j.ident:
		var suite := "rester" if e.ordre == "suivre" else "suivre"
		if e is Blob:
			ordonner_blob(e.eid, suite)
		elif e is Animal:
			_ordre(j, e, suite)
		elif e is Survivant:
			monde.recrues.diriger(j, e, suite)


## « Attaque ! » : le compagnon fonce sur ce que le joueur vise.
func _lacher_sur(j: Joueur, ennemi: int) -> void:
	var e = monde.entites.liste.get(ennemi)
	var a := monde.entites.compagnon(j.ident)
	if not is_instance_valid(e) or e.mort or not (Animal.hostile(e) or monde.combat.rival(e, j.ident)) or e.global_position.distance_to(j.global_position) > 45.0:
		return
	if a == null or a.mort or a.global_position.distance_to(j.global_position) > 40.0:
		prevenir(j, "Aucun animal ne t'accompagne pour attaquer.")
		return
	if a.affaibli():
		prevenir(j, "%s est %s pour se battre." % [a.nom, "trop blessé" if a.adulte() else "encore trop petit"])
		return
	a.aider(e, true)
	monde.entites.montrer_action(j, "utiliser")
	prevenir(j, "%s, attaque !" % a.nom)


## Depuis le panneau d'ordres, sans viser : le compagnon part sur l'ennemi le plus proche du joueur.
@rpc("any_peer", "call_local", "reliable")
func attaquer_proche() -> void:
	var j := _joueur()
	if j == null or j.mort or j.en_cage:
		return
	var proche: Entite = null
	var note := 35.0
	for e: Entite in monde.entites.liste.values():
		var d := e.global_position.distance_to(j.global_position)
		if d < note and not e.mort and not e.captif and (e is Zombie or (e is Soldat and Animal._proie_de(e) == j) or (e is Animal and e.sauvage() and e.def["caractere"] == "agressif")):
			note = d
			proche = e
	if proche:
		_lacher_sur(j, proche.eid)
	else:
		prevenir(j, "Aucun ennemi dans les parages.")


@rpc("any_peer", "call_local", "reliable")
func changer_attitude(eid: int, attitude: String) -> void:
	var j := _joueur()
	var a = monde.entites.liste.get(eid)
	if j == null or not a is Animal or a.maitre != j.ident or not DB.ATTITUDES.has(attitude):
		return
	a.attitude = attitude
	if attitude == "passif":
		a._cible = null
	monde.entites.synchro_animal(a)


## Un habitant ne reçoit d'ordres que du maître de sa ville ; lui seul connaît sa fiche.
@rpc("any_peer", "call_local", "reliable")
func aborder_habitant(eid: int) -> void:
	var j := _joueur()
	var c = monde.entites.liste.get(eid)
	if j == null or not c is Citoyen or c.mort:
		return
	var s: Societe = c.ville.societe
	if s.proprietaire != j.ident or not s.gens.has(c.id):
		prevenir(j, "%s ne reçoit pas d'ordres de toi." % c.nom)
		return
	var g: Dictionary = s.gens[c.id]
	var infos := {"ville": c.ville.plan.id, "id": c.id, "titre": s.metier_de(g), "tache": g.get("tache", ""), "aime": Societe.aime(g), "deteste": Societe.deteste(g), "possibles": Societe.TACHES.filter(s.praticable), "manque": s.metiers_fermes(),
		"marche": c.ville.a_son_etal(c), "lit": g["logis"] >= 0}
	if j.local:
		_panneau_habitant(eid, infos)
	else:
		_panneau_habitant.rpc_id(j.pair, eid, infos)


## La ville de ce joueur où ce blob peut travailler : la sienne, sinon la plus proche.
@rpc("any_peer", "call_local", "reliable")
func ville_du_blob(eid: int) -> void:
	var j := _joueur()
	var b = monde.entites.liste.get(eid)
	if j == null or not b is Blob or b.maitre != j.ident:
		return
	var v: Ville = monde.villes.get(b.cite)
	for x: Ville in monde.villes.values():
		if x.societe and x.societe.proprietaire == j.ident and b.cite == "" and (v == null or x.plan.centre.distance_to(b.global_position) < v.plan.centre.distance_to(b.global_position)):
			v = x
	if v == null or v.societe.proprietaire != j.ident:
		return
	var d := {"ville": v.plan.id, "nom": v.plan.nom, "possibles": Societe.CORVEES.filter(v.societe.praticable)}
	if j.local:
		_ville_du_blob(eid, d)
	else:
		_ville_du_blob.rpc_id(j.pair, eid, d)


@rpc("authority", "call_remote", "reliable")
func _ville_du_blob(eid: int, d: Dictionary) -> void:
	monde.interface.ordres.recevoir_ville(eid, d)


@rpc("authority", "call_remote", "reliable")
func _panneau_habitant(eid: int, infos: Dictionary) -> void:
	if monde.entites.liste.has(eid) and not monde.interface.occupe():
		monde.interface.ordres.ouvrir(monde.entites.liste[eid], infos)


@rpc("any_peer", "call_local", "reliable")
func ordonner(eid: int, ordre: String) -> void:
	var j := _joueur()
	var a = monde.entites.liste.get(eid)
	if j and a is Animal and a.maitre == j.ident and DB.ORDRES_ANIMAL.has(ordre):
		_ordre(j, a, ordre)


# ============================================================ Inventaire et conteneurs

## Renvoie les cases d'un conteneur si le joueur y a accès, sinon null.
func cases(j: Joueur, cle: String) -> Variant:
	if cle == "inv":
		return j.fiche["inv"]
	var id := int(cle.substr(2))
	match cle.left(2):
		"s:":
			if _structure_proche(id, j.global_position) and monde.structures.pieces[id].has("contenu"):
				return monde.structures.pieces[id]["contenu"]
		"c:":
			if id >= 0 and id < monde.gen.caisses.size() and monde.gen.caisses[id]["pos"].distance_to(j.global_position) < 6.0:
				var gardien := monde.gardien(id)
				if gardien != "":
					_conseil(j, "Le coffre est scellé tant que %s est debout." % gardien)
					return null
				return monde.contenu_caisse(id)
		"e:":
			var e = monde.entites.liste.get(id)
			if e is Sac and e.global_position.distance_to(j.global_position) < 6.0:
				return e.contenu
			if e is Entite and e.assomme > 0.0 and e.global_position.distance_to(j.global_position) < 5.0:
				return e.poches
			if e is Vehicule and e.def["coffre"] > 0 and e.distance(j.global_position) < Garage.PORTEE + 1.0:
				return e.contenu
		"v:":
			var v := ville_de(cle)
			return v.reserve(int(cle.get_slice(":", 2)), j.global_position) if v else null
		"f:":
			return monde.fouille.cases(j, cle.substr(2))
		"b:":
			var b = monde.entites.liste.get(id)
			if b is Blob and b.maitre == j.ident and b.global_position.distance_to(j.global_position) < 8.0:
				return b.contenu
	return null


func _titre(cle: String) -> String:
	match cle.left(2):
		"s:": return DB.CONSTRUCTIONS[monde.structures.pieces[int(cle.substr(2))]["type"]]["nom"]
		"c:": return "Caisse"
		"f:": return monde.fouille.titre(cle.substr(2))
		"v:": return "Réserve de " + ville_de(cle).plan.nom
		"b:": return "Baluchon de " + monde.entites.liste[int(cle.substr(2))].nom
		"e:":
			var e: Entite = monde.entites.liste[int(cle.substr(2))]
			return ("Panier : " if e.def.get("coffre_devant", false) else "Coffre : ") + e.nom if e is Vehicule else (("Poches : " if e.assomme > 0.0 else "") + e.nom)
	return ""


func _ouvrir(j: Joueur, cle: String) -> void:
	var c = cases(j, cle)
	if c == null:
		return
	_ouverts[j.pair] = cle
	_envoyer_conteneur(j, cle, c)
	Sons.jouer("coffre", j.global_position)


func _envoyer_conteneur(j: Joueur, cle: String, c: Array) -> void:
	if j.local:
		_conteneur(cle, _titre(cle), c)
	else:
		_conteneur.rpc_id(j.pair, cle, _titre(cle), c)


@rpc("authority", "call_remote", "reliable")
func _conteneur(cle: String, titre: String, c: Array) -> void:
	monde.interface.montrer_conteneur(cle, titre, c)


@rpc("any_peer", "call_local", "reliable")
func fermer_conteneur() -> void:
	var pair := Reseau.expediteur()
	var cle: String = _ouverts.get(pair, "")
	_ouverts.erase(pair)
	# Un sac vidé disparaît
	if cle.begins_with("e:"):
		var e = monde.entites.liste.get(int(cle.substr(2)))
		if e is Sac and Inventaire.est_vide(e.contenu) and not _ouverts.values().has(cle):
			monde.entites.retirer(e.eid)


func conteneur_change(cle: String) -> void:
	if cle.begins_with("b:"):
		monde.entites.liste[int(cle.substr(2))]._maj_charge()
	for pair: int in _ouverts:
		if _ouverts[pair] == cle:
			var j := monde.entites.joueur_de(pair)
			var c = cases(j, cle) if j else null
			if c != null:
				_envoyer_conteneur(j, cle, c)


@rpc("any_peer", "call_local", "reliable")
func deplacer(de: String, i: int, vers: String, k: int, moitie: bool) -> void:
	var j := _joueur()
	if j == null:
		return
	var a = cases(j, de)
	var b = cases(j, vers)
	if a == null or b == null:
		return
	if k < 0:
		Inventaire.transferer(a, i, b)
	else:
		Inventaire.deplacer(a, i, b, k, moitie)
	_apres_mouvement(j, [de, vers])


@rpc("any_peer", "call_local", "reliable")
func tout_prendre(cle: String) -> void:
	var j := _joueur()
	if j == null or cle == "inv":
		return
	var c = cases(j, cle)
	if c == null:
		return
	for i in c.size():
		if c[i] != null:
			var id: String = c[i]["id"]
			var avant: int = c[i]["n"]
			Inventaire.transferer(c, i, j.fiche["inv"])
			var pris: int = avant - (c[i]["n"] if c[i] != null else 0)
			if pris > 0:
				evenement(j, "obtenir", id, pris)
				_gain(j, id, pris)
	_apres_mouvement(j, [cle])


## Range le sac dans un conteneur, sans toucher à la barre rapide.
## tout = faux : seulement ce que le conteneur contient déjà.
@rpc("any_peer", "call_local", "reliable")
func ranger(cle: String, tout: bool) -> void:
	var j := _joueur()
	if j == null or cle == "inv":
		return
	var c = cases(j, cle)
	if c == null:
		return
	var deja := {}
	for x in c:
		if x != null:
			deja[x["id"]] = true
	var mangeoire: bool = cle.begins_with("s:") and monde.structures.pieces[int(cle.substr(2))]["type"] in Structures.MANGEOIRES
	var inv: Array = j.fiche["inv"]
	for i in range(DB.TAILLE_BARRE, inv.size()):
		if inv[i] == null or not (tout or deja.has(inv[i]["id"])):
			continue
		if mangeoire and not DB.REGIMES.values().any(func(l): return inv[i]["id"] in l):
			continue
		Inventaire.transferer(inv, i, c)
	_apres_mouvement(j, [cle])


func _apres_mouvement(j: Joueur, cles: Array) -> void:
	for c: String in cles:
		if c.begins_with("v:"):
			ville_de(c).reserve_changee(j)
		elif c.begins_with("f:"):
			monde.fouille.change(j, c.substr(2))
		elif c.begins_with("e:") and monde.entites.liste.has(int(c.substr(2))) and monde.entites.liste[int(c.substr(2))].assomme > 0.0:
			monde.assommades.change(j, monde.entites.liste[int(c.substr(2))])
		if c != "inv":
			conteneur_change(c)
	maj_main(j)
	salir(j)


@rpc("any_peer", "call_local", "reliable")
func jeter(cle: String, i: int, moitie := false) -> void:
	var j := _joueur()
	if j == null:
		return
	var c = cases(j, cle)
	if c == null or i < 0 or i >= c.size() or c[i] == null:
		return
	var s := Inventaire.vide(8)
	Inventaire.deplacer(c, i, s, 0, moitie)
	_au_sol(j, s)
	_apres_mouvement(j, [cle])


func _au_sol(j: Joueur, s: Array) -> void:
	monde.entites.creer_sac(j.global_position + j.avant() * 1.0, s, DB.nom_objet(s[0]["id"]))


@rpc("any_peer", "call_local", "reliable")
func utiliser(i: int) -> void:
	var j := _joueur()
	if j == null or j.mort or i < 0 or i >= DB.TAILLE_INVENTAIRE or j.fiche["inv"][i] == null:
		return
	var f := j.fiche
	var id: String = f["inv"][i]["id"]
	var o: Dictionary = DB.OBJETS[id]
	match o["type"]:
		"conso":
			if o.has("gorgees"):
				_boire(j, i)
				return
			f["inv"][i]["n"] -= 1
			if f["inv"][i]["n"] <= 0:
				f["inv"][i] = null
			f["faim"] = clampf(f["faim"] + o.get("faim", 0), 0, 100)
			f["soif"] = clampf(f["soif"] + o.get("soif", 0), 0, 100)
			f["chaleur"] = clampf(f["chaleur"] + o.get("chaleur", 0), 0, 100)
			f["infection"] = clampf(f["infection"] + o.get("infection", 0), 0, 100)
			f["pv"] = minf(f["pv"] + o.get("pv", 0), f["pv_max"])
			if o.has("rend"):
				donner(j, o["rend"], 1, false)
			if o.has("gaz"):
				monde.prouts.manger(j, o["gaz"])
			if o.has("alcool"):
				monde.ivresse.boire(j, o["alcool"])
			monde.entites.montrer_action(j, "manger")
			Sons.jouer("boire" if o.has("soif") else "manger", j.global_position)
		"equip":
			_enfiler(j, f["inv"], i)
	if id == Rarete.PLAN:
		prevenir(j, "Tu connais déjà ce plan. Il peut servir à un autre joueur.")
	maj_main(j)
	salir(j)


## Une gorgée à la fois ; la gourde se vide quand il n'en reste plus.
func _boire(j: Joueur, i: int) -> void:
	var f := j.fiche
	var c: Dictionary = f["inv"][i]
	var o: Dictionary = DB.OBJETS[c["id"]]
	if f["soif"] >= 97.0:
		prevenir(j, "Tu n'as pas soif.")
		return
	f["soif"] = minf(f["soif"] + o["soif"], 100.0)
	f["infection"] = minf(f["infection"] + o.get("infection", 0), 100.0)
	vider_gorgee(j, i)
	monde.entites.montrer_action(j, "manger")
	Sons.jouer("boire", j.global_position)
	maj_main(j)
	salir(j)


## Retire une utilisation à la gourde de cette case ; vide, elle redevient une gourde vide.
func vider_gorgee(j: Joueur, i: int) -> void:
	var f := j.fiche
	var c: Dictionary = f["inv"][i]
	var g := Inventaire.gorgees(c) - 1
	if g > 0:
		c["g"] = g
	else:
		c.erase("g")
		c["n"] -= 1
		if c["n"] <= 0:
			f["inv"][i] = null
		donner(j, DB.OBJETS[c["id"]]["rend"], 1, false)


## Enfile la pièce de cette case. Celle qu'on portait prend sa place.
func _enfiler(j: Joueur, c: Array, i: int) -> void:
	var e: String = DB.OBJETS[c[i]["id"]]["emplacement"]
	var ancien = piece_portee(j.fiche, e)
	_porter(j.fiche, e, c[i])
	c[i] = ancien
	maj_tenue(j)


## Montre à tous la tenue de ce joueur.
func maj_tenue(j: Joueur) -> void:
	monde.entites.vetir.rpc(j.eid, Tenue.portee(j.fiche))
	Sons.jouer("ramasser", j.global_position)


## Équipe une pièce prise dans le sac ou dans le conteneur ouvert.
@rpc("any_peer", "call_local", "reliable")
func equiper(cle: String, i: int) -> void:
	var j := _joueur()
	if j == null or j.mort:
		return
	var c = cases(j, cle)
	if c == null or i < 0 or i >= c.size() or c[i] == null or DB.OBJETS[c[i]["id"]]["type"] != "equip":
		return
	_enfiler(j, c, i)
	_apres_mouvement(j, [cle])


## Enlève une pièce : dans la case choisie si elle est libre, sinon où il y a de la place dans le sac.
@rpc("any_peer", "call_local", "reliable")
func retirer_equipement(emplacement: String, cle := "inv", i := -1) -> void:
	var j := _joueur()
	if j == null or not DB.EMPLACEMENTS.has(emplacement) or j.fiche[emplacement] == "":
		return
	var piece = piece_portee(j.fiche, emplacement)
	var c = cases(j, cle)
	if c == null:
		return
	if i >= 0 and i < c.size() and c[i] == null:
		c[i] = piece
	elif i >= 0 and i < c.size() and DB.OBJETS[c[i]["id"]].get("emplacement", "") == emplacement:
		_enfiler(j, c, i)          # deux pièces du même emplacement : on échange
		_apres_mouvement(j, [cle])
		return
	else:
		var libre: int = j.fiche["inv"].find(null)
		if libre < 0:
			prevenir(j, "Sac plein !")
			return
		j.fiche["inv"][libre] = piece
	_porter(j.fiche, emplacement, null)
	maj_tenue(j)
	_apres_mouvement(j, [cle])


@rpc("any_peer", "call_local", "reliable")
func jeter_equipement(emplacement: String) -> void:
	var j := _joueur()
	if j == null or not DB.EMPLACEMENTS.has(emplacement) or j.fiche[emplacement] == "":
		return
	var s := Inventaire.vide(8)
	s[0] = piece_portee(j.fiche, emplacement)
	_porter(j.fiche, emplacement, null)
	_au_sol(j, s)
	maj_tenue(j)
	salir(j)


# ============================================================ Fabrication et construction

## Peut-on payer ce coût avec le sac et les coffres de la base ?
static func payable(f: Dictionary, cout: Dictionary, fois := 1) -> bool:
	for o: String in cout:
		if Inventaire.compter(f["inv"], o) + f.get("stock", {}).get(o, 0) < cout[o] * fois:
			return false
	return true


func _payer(j: Joueur, cout: Dictionary, fois := 1) -> void:
	if monde.illimite:
		return
	var coffres := monde.structures.coffres_autour(j.global_position, DB.RAYON_BASE, j.ident)
	var v := _ma_ville(j)
	for o: String in cout:
		var reste := Inventaire.retirer(j.fiche["inv"], o, cout[o] * fois)
		for sid: int in coffres:
			if reste <= 0:
				break
			reste = Inventaire.retirer(monde.structures.pieces[sid]["contenu"], o, reste)
			conteneur_change("s:%d" % sid)
		if v and reste > 0:
			v.prelever(o, reste)
	if v:
		for i: int in v.coffres:
			conteneur_change("v:%s:%d" % [v.plan.id, i])


@rpc("any_peer", "call_local", "reliable")
func fabriquer(id: String, fois: int, rarete := 0) -> void:
	var j := _joueur()
	if j == null or j.mort or not DB.RECETTES.has(id) or fois < 1 or fois > 50:
		return
	var r: Dictionary = DB.RECETTES[id]
	_maj_base(j)
	if rarete < 0 or rarete > Rarete.connue(j.fiche, id):
		prevenir(j, "Il te manque le plan.")
		return
	var station := Rarete.station(id, rarete)
	var cout := Rarete.cout(id, rarete)
	if station != "" and not station in j.fiche["stations"]:
		prevenir(j, "Il faut être près de : %s." % DB.CONSTRUCTIONS[station]["nom"])
		return
	if not payable(j.fiche, cout, fois):
		prevenir(j, "Il manque des ressources.")
		return
	_payer(j, cout, fois)
	# L'artisanat fait parfois économiser
	if randf() < j.niveau("artisanat") * 0.01:
		var eco: String = cout.keys().pick_random()
		donner(j, eco, 1, false)
	for o: String in r.get("rend", {}):
		donner(j, o, r["rend"][o] * fois, false)
	if rarete > 0:
		for k in fois:
			_donner_case(j, {"id": id, "n": 1, "r": rarete})
	else:
		donner(j, id, r.get("nb", 1) * fois)
	gagner(j, "artisanat", 3.0 * fois)
	evenement(j, "fabriquer", id, fois)
	if DB.OBJETS[id]["type"] in ["arme", "tir"]:
		evenement(j, "fabriquer_type", "arme", 1)
	monde.bruit(j.global_position, 8.0)
	Sons.jouer("fabriquer", j.global_position)


## Pourquoi on ne bâtit pas là, ou "" : les villes ont leurs règles. Sert aussi à l'aperçu chez le joueur.
func refus_piece(type: String, t: Transform3D, j: Joueur) -> String:
	if monde.arenes.en(t.origin) or monde.colisees.proche(t.origin, 3.0) != "":
		return "On ne bâtit pas dans l'arène."
	var points := [t.origin]
	if type == "garage":
		for c: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
			points.append(t * (c * Structures.GARAGE_X))
	for q: Vector3 in points:
		var v := monde.ville_en(q, 2.0)
		var non := v.empeche_piece(type, t, q, j) if v else ""
		if non != "":
			return non
		var refuge := monde.gen.lieux.filter(func(l): return l.get("id", "") == "refuge")
		if not refuge.is_empty() and Vector2(q.x - refuge[0]["pos"].x, q.z - refuge[0]["pos"].z).length() < refuge[0]["rayon"]:
			return "On ne bâtit pas dans %s : installe-toi un peu plus loin." % refuge[0]["nom"]
	return ""


@rpc("any_peer", "call_local", "reliable")
func construire(type: String, t: Transform3D) -> void:
	var j := _joueur()
	if j == null or j.mort or not DB.CONSTRUCTIONS.has(type) or not t.is_finite():
		return
	if t.origin.distance_to(j.global_position) > 16.0 or not monde.structures.placement_valide(type, t):
		return
	var non := refus_piece(type, t, j)
	if non != "":
		prevenir(j, non)
		return
	var cout: Dictionary = DB.CONSTRUCTIONS[type]["cout"]
	_maj_base(j)
	if not payable(j.fiche, cout):
		prevenir(j, "Il manque des ressources.")
		return
	_payer(j, cout)
	monde.structures.poser(type, t, j.ident)
	gagner(j, "artisanat", 4.0)
	evenement(j, "construire", type, 1)
	monde.bruit(t.origin, 18.0)
	maj_main(j)
	salir(j)


@rpc("any_peer", "call_local", "reliable")
func demolir(sid: int) -> void:
	var j := _joueur()
	if j == null or j.mort or not monde.structures.pieces.has(sid) or monde.structures.pieces[sid]["t"].origin.distance_to(j.global_position) > 14.0:
		return
	if monde.structures.a_autrui(sid, j.ident):
		prevenir(j, "C'est à un autre joueur : tu ne peux pas le démonter, seulement le faire sauter.")
		return
	var ou: Vector3 = monde.structures.pieces[sid]["t"].origin
	var v := monde.ville_en(ou)
	var ici := v.batiment_a(ou) if v else -1
	if ici >= 0 and v.maitres.has(ici) and v.maitres[ici][0] != j.ident:
		prevenir(j, "Cette maison est à %s." % v.maitres[ici][1])
		return
	var cout: Dictionary = DB.CONSTRUCTIONS[monde.structures.pieces[sid]["type"]]["cout"]
	monde.structures.detruire(sid)
	for o: String in cout:
		if cout[o] / 2 > 0:
			donner(j, o, cout[o] / 2, false)


@rpc("any_peer", "call_local", "reliable")
func reparer_piece(sid: int) -> void:
	var j := _joueur()
	if j == null or j.mort or not _structure_proche(sid, j.global_position):
		return
	var cout := monde.structures.cout_reparation(sid)
	if cout.is_empty():
		return
	_maj_base(j)
	if not payable(j.fiche, cout):
		prevenir(j, "Il manque des ressources.")
		return
	_payer(j, cout)
	monde.structures.reparer(sid, INF)
	monde.entites.montrer_action(j, "utiliser")
	maj_main(j)
	salir(j)


@rpc("any_peer", "call_local", "reliable")
func basculer_flamme(sid: int) -> void:
	var j := _joueur()
	if j and not j.mort and _structure_proche(sid, j.global_position):
		monde.structures.basculer_flamme(sid)
		_maj_base(j)
		salir(j)


# ============================================================ Quêtes et dialogues

func evenement(j: Joueur, evt: String, id: String, n: int) -> void:
	var f := j.fiche
	if f["quete"] >= DB.QUETES.size():
		return
	var q: Dictionary = DB.QUETES[f["quete"]]
	if q["evt"] != evt or (q["cible"] != "" and q["cible"] != id):
		return
	f["quete_n"] += n
	if f["quete_n"] >= q["nb"]:
		_quete_suivante(j)
	salir(j)


func _quete_suivante(j: Joueur) -> void:
	var f := j.fiche
	prevenir(j, "Objectif atteint : " + DB.QUETES[f["quete"]]["titre"])
	Sons.jouer("objectif")
	f["quete"] += 1
	f["quete_n"] = 0
	# Saute ce qui est déjà accompli
	while f["quete"] < DB.QUETES.size():
		var q: Dictionary = DB.QUETES[f["quete"]]
		var fait := 0
		match q["evt"]:
			"obtenir", "fabriquer":
				fait = Inventaire.compter(f["inv"], q["cible"])
			"construire":
				for s in monde.structures.pieces.values():
					fait += int(s["type"] == q["cible"])
			"apprivoiser":
				for a in monde.entites.de_genre("animal"):
					fait += int(a.maitre == j.ident and q["cible"] in ["", a.type])
			"acheter_blob":
				fait = monde.entites.blobs_de(j.ident).size()
			"employer":
				for b: Blob in monde.entites.blobs_de(j.ident):
					fait += int(b.travaille())
			"fabriquer_type":
				for c in f["inv"]:
					fait += int(c != null and DB.OBJETS[c["id"]]["type"] in ["arme", "tir"])
		if fait < q["nb"]:
			f["quete_n"] = fait
			break
		f["quete"] += 1


func _parler(j: Joueur, p: Pnj) -> void:
	if p.mort:
		return
	if p.en_colere():
		montrer_dialogue(j, p.nom, [Textes.hasard("Événement : il est en colère")])
		return
	monde.entites.montrer_action(p, "salut")
	if p.donnees.has("rayon"):
		monde.commerce.ouvrir(j, p.donnees["marche"], p.donnees["rayon"], p.donnees.get("genre", ""), p.nom)
		return
	if p.donnees.has("annexe"):
		monde.annexes.parler(j, p)
		return
	if p.donnees.has("diplomate"):
		monde.factions.envoyer(j, "factions")
		return
	var textes := Histoire.dialogue(p.donnees["role"], j.fiche)
	montrer_dialogue(j, p.nom, textes)
	evenement(j, "parler", p.donnees["role"], 1)


## choix : réponses proposées à la dernière page ; celle du joueur arrive à Annexes.repondre.
func montrer_dialogue(j: Joueur, nom: String, textes: Array, choix := []) -> void:
	if j.local:
		_dialogue(nom, textes, choix)
	else:
		_dialogue.rpc_id(j.pair, nom, textes, choix)


@rpc("authority", "call_remote", "reliable")
func _dialogue(nom: String, textes: Array, choix: Array) -> void:
	monde.interface.dialogue(nom, textes, choix)
