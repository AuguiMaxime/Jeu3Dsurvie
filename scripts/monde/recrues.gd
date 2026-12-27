class_name Recrues
extends Node
## Les humains qu'on fait venir dans sa ville : rescapés à aider dans les ruines, prisonniers des camps, habitants enlevés.
## L'hôte décide. Sans ville à soi, celui qu'on a aidé rentre dans la sienne et s'en souvient ; sinon il peut suivre, ou venir travailler (voir Societe).

const BESOINS := {
	"faim": {"etat": "affamé", "geste": "Donner à manger à %s", "demande": ["Je n'ai rien avalé depuis des jours...", "Tu aurais quelque chose à manger ? N'importe quoi."], "manque": "Il te faut de quoi manger dans ton sac."},
	"blessure": {"etat": "blessé", "geste": "Soigner %s (bandage)", "demande": ["Ma jambe... je ne peux plus marcher.", "Avec un bandage, je pourrais me relever."], "manque": "Il te faut un bandage."},
	"infection": {"etat": "infecté", "geste": "Soigner %s (antidote)", "demande": ["Ne t'approche pas trop. J'ai été mordu.", "On dit qu'un antidote suffit, si on le prend à temps."], "manque": "Il te faut un antidote."},
	"aide": {"etat": "", "geste": "Aider %s", "demande": [], "manque": ""},       # il appelle au secours, voir Annexes
	"lien": {"etat": "ligoté", "geste": "Détacher %s", "demande": [], "manque": ""},
}
const GRATITUDE := 6              # relation gagnée auprès de la faction de celui qu'on a sauvé
const MERCI := ["Merci. Je croyais que plus personne ne s'arrêtait.", "Encore un jour comme ça, et c'était fini.", "Tu m'as sauvé la vie. Dis-moi où je peux être utile."]
const PRES := 95.0
const EVASION := 24.0            # heures avant qu'un captif abandonné ne se libère

var monde: Monde
var _prochain := {}              # lieu -> heure où l'on peut de nouveau y trouver quelqu'un
var _abandon := {}               # eid d'un captif laissé par terre -> heure de son évasion


func _heure() -> float:
	return monde.elevage.heure()


# ============================================================ Apparitions

## Appelé toutes les deux secondes.
func battement() -> void:
	var h := _heure()
	for j in monde.entites.joueurs():
		for l: Dictionary in monde.gen.lieux:
			if not l["type"] in ["ruine", "camp", "metropole", "infeste", "repaire"] or l["pos"].distance_to(j.global_position) > PRES + l["rayon"]:
				continue
			var cle: String = l.get("id", l["nom"])
			if h < _prochain.get(cle, -1.0) or monde.entites.de_genre("survivant").any(func(s): return s.donnees.get("lieu", "") == cle and s.maitre == ""):
				continue
			var premier := not _prochain.has(cle)
			_prochain[cle] = h + randf_range(4.0, 7.0) * 24.0
			if premier or randf() < 0.6:
				var p := _coin(l)
				if p != Vector3.INF:
					apparaitre(p, "lien" if l["type"] in ["camp", "repaire"] else ["faim", "faim", "blessure", "infection"].pick_random(), cle)
	for id: int in _abandon.keys():
		var s = monde.entites.liste.get(id)
		if not s is Survivant or s.porteur != 0 or not s.captif or s.place >= 0:
			_abandon.erase(id)
		elif h > _abandon[id]:
			_abandon.erase(id)
			monde.entites.prevenir(s.maitre, "%s a défait ses liens et s'est enfui." % s.nom)
			monde.entites.retirer(id)


## Un endroit plat et dégagé de ce lieu.
func _coin(l: Dictionary) -> Vector3:
	var espace := monde.get_world_3d().direct_space_state
	var forme := PhysicsShapeQueryParameters3D.new()
	forme.shape = SphereShape3D.new()
	forme.shape.radius = 0.55
	forme.collision_mask = 1 | 2
	for essai in 20:
		var a := randf() * TAU
		var p: Vector3 = l["pos"] + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 12.0)
		p.y = monde.gen.hauteur(p.x, p.z)
		if p.y < 0.5 or absf(p.y - monde.gen.hauteur(p.x + 1.0, p.z + 1.0)) > 0.5:
			continue
		forme.transform = Transform3D(Basis(), p + Vector3.UP * 1.0)
		if espace.intersect_shape(forme, 1).is_empty():
			return p + Vector3.UP * 0.1
	return Vector3.INF


func apparaitre(p: Vector3, besoin: String, lieu := "") -> Survivant:
	return monde.entites.creer("survivant", {"fiche": Societe.fiche_neuve(), "besoin": besoin, "lieu": lieu}, p, randf() * TAU) as Survivant


func synchro(s: Survivant) -> void:
	_infos.rpc(s.eid, s.infos())


@rpc("authority", "call_local", "reliable")
func _infos(id: int, d: Dictionary) -> void:
	if monde.entites.liste.get(id) is Survivant:
		monde.entites.liste[id].recevoir_infos(d)


# ============================================================ Aider, faire suivre, installer

## Ce que propose un survivant tout proche. Tourne chez le joueur.
func usage(j: Joueur, s: Survivant) -> Dictionary:
	if s.mort or s.porteur != 0 or s.rentre:
		return {}
	if s.captif and s.place >= 0:
		return {}                    # voir le panneau de sa cellule
	if s.captif:
		return {"genre": "captif", "id": s.eid, "texte": "Porter %s (%s%s)" % [s.nom, "ligoté" if s.noue else "inconscient", "e" if s.fiche["femme"] else ""]}
	if s.besoin != "":
		return {"genre": "survivant", "id": s.eid, "texte": BESOINS[s.besoin]["geste"] % s.nom, "maintenir": 1.6}
	if s.maitre != j.ident:
		return {"genre": "survivant", "id": s.eid, "texte": ("Rappeler " if s.ordre == "partir" else "Parler à ") + s.nom}
	return {"genre": "ordres", "id": s.eid, "texte": "Donner un ordre à " + s.nom}


func aborder(j: Joueur, s: Survivant) -> void:
	if s.mort or s.captif or s.rentre or s.porteur != 0 or s.global_position.distance_to(j.global_position) > 5.0:
		return
	if monde.annexes.aborder(j, s):
		return
	if s.besoin != "":
		_aider(j, s)
	elif s.maitre == j.ident:
		_installer(j, s)
	elif s.maitre == "":
		remercier(j, s)
	else:
		monde.actions.montrer_dialogue(j, s.nom, ["Je suis déjà avec quelqu'un. Mais merci."])


## Ce qui nourrit le moins, mais nourrit : on garde le bon ragoût pour soi. "" = rien.
static func de_quoi_manger(sac: Array) -> String:
	var r := ""
	for c in sac:
		if c != null and DB.OBJETS[c["id"]].get("faim", 0) >= 6 and DB.OBJETS[c["id"]].get("infection", 0) <= 3:
			if r == "" or DB.OBJETS[c["id"]]["faim"] < DB.OBJETS[r]["faim"]:
				r = c["id"]
	return r


func _aider(j: Joueur, s: Survivant) -> void:
	var a := monde.actions
	var sac: Array = j.fiche["inv"]
	var donne := ""
	match s.besoin:
		"faim":
			donne = de_quoi_manger(sac)
		"blessure":
			donne = "bandage" if Inventaire.compter(sac, "bandage") > 0 else ""
		"infection":
			donne = "antidote" if Inventaire.compter(sac, "antidote") > 0 else ""
	if donne == "" and s.besoin != "lien":
		a.montrer_dialogue(j, s.nom, BESOINS[s.besoin]["demande"] + [BESOINS[s.besoin]["manque"]])
		return
	if donne != "":
		Inventaire.retirer(sac, donne, 1)
		a.maj_main(j)
		a.salir(j)
	monde.entites.montrer_action(j, "utiliser")
	s.besoin = ""
	s.pv = s.pv_max
	remercier(j, s)
	a.gagner(j, "resistance", 8.0)
	a.evenement(j, "aider", "", 1)


# --- Sauvé : il rentre chez lui, ou vient vivre dans la ville de celui qui l'a aidé ---

## La faction de ceux qui vivent par ici.
func faction_de(p: Vector3) -> String:
	var f := monde.gen.faction_en(p)
	if f != "":
		return f
	var v := _plus_proche(p, func(_x): return true)
	return v.societe.faction if v else "libres"


func _plus_proche(p: Vector3, accepte: Callable) -> Ville:
	var r: Ville = null
	for v: Ville in monde.villes.values():
		if v.societe and accepte.call(v) and (r == null or v.plan.centre.distance_squared_to(p) < r.plan.centre.distance_squared_to(p)):
			r = v
	return r


## Une ville libre où ce rescapé peut rentrer : de sa faction si possible.
func foyer(p: Vector3, f: String) -> Ville:
	var v := _plus_proche(p, func(x): return x.societe.proprietaire == "" and x.societe.faction == f)
	return v if v else _plus_proche(p, func(x): return x.societe.proprietaire == "")


## On vient de le tirer d'affaire. Sa faction l'apprend, et lui ne l'oubliera pas.
func remercier(j: Joueur, s: Survivant, textes := []) -> void:
	var f: String = s.fiche.get("origine", faction_de(s.global_position))
	var dit: Array = textes if not textes.is_empty() else [MERCI.pick_random()]
	if s.fiche.get("sauve_par", "") == "":
		s.fiche["sauve_par"] = j.ident
		s.fiche["origine"] = f
		monde.factions.changer(j.ident, f, GRATITUDE)
		monde.actions.prevenir(j, "Tu as sauvé quelqu'un : relation +%d avec %s." % [GRATITUDE, Factions._apres_envers(f)])
	var v := ville_de(j.ident, s.global_position)
	if v == null:
		rentrer(j, s, dit)
		return
	_adopter(j, s)
	monde.annexes._attente[j.ident] = {"genre": "rescape", "eid": s.eid}
	monde.actions.montrer_dialogue(j, s.nom, dit + ["Qu'est-ce que je peux faire pour toi ?"], ["Viens travailler " + Negoce.vers(v.societe.nom), "Accompagne-moi", "Rentre chez toi"])


func repondre(j: Joueur, a: Dictionary, i: int) -> void:
	if a["genre"] == "embaucher":
		if i == 0:
			embaucher(j, monde.villes.get(a["ville"]), a["id"])
		return
	var s = monde.entites.liste.get(a["eid"])
	if not s is Survivant or s.mort or s.maitre != j.ident:
		return
	if i == 0:
		diriger(j, s, "ville")
	elif i == 2:
		rentrer(j, s, [])


## Il s'en va à pied et vivra dans sa ville, où on pourra le retrouver.
func rentrer(j: Joueur, s: Survivant, dit: Array) -> void:
	var v := foyer(s.global_position, s.fiche.get("origine", "libres"))
	s.maitre = ""
	s.ordre = "partir"
	s.rentre = true
	if v:
		v.societe.en_route.append([v.societe.fait + Societe.ACCUEIL, s.fiche])
		dit = dit + ["Je rentre %s. Passe me voir, là-bas on saura qui tu es." % Negoce.vers(v.societe.nom)]
	else:
		dit = dit + ["Je vais retrouver les miens. Bonne route à toi."]
	synchro(s)
	monde.entites.montrer_action(s, "salut")
	monde.actions.montrer_dialogue(j, s.nom, dit)


## Un rescapé retrouvé dans sa ville. Vrai si l'on s'en occupe ici.
func retrouver(j: Joueur, c: Citoyen) -> bool:
	var v := c.ville
	var g: Dictionary = v.societe.gens[c.id]
	if g.get("sauve_par", "") != j.ident or v.societe.proprietaire != "":
		return false
	var premiere: bool = not g.get("retrouve", false)
	if not premiere and (v.a_son_etal(c) or c.metier == "maire"):
		return false                 # il a du travail : on commerce comme avec les autres
	var t := []
	if premiere:
		g["retrouve"] = true
		var don := randi_range(30, 70)
		monde.commerce._payer(j, don)
		monde.factions.changer(j.ident, v.societe.faction, 4)
		t = ["C'est toi ! Sans toi, je serais encore là-bas. J'ai tout raconté ici.", "On s'est cotisés, avec les voisins. Prends ces %d %s, ne discute pas." % [don, DB.MONNAIE]]
	else:
		t = [["Content de te revoir. Ici, tu auras toujours une place à table.", "Je pense souvent à ce jour-là. Merci encore."].pick_random() if not g["femme"] else ["Contente de te revoir. Ici, tu auras toujours une place à table.", "Je pense souvent à ce jour-là. Merci encore."].pick_random()]
	var chez := ville_de(j.ident, v.plan.centre)
	if chez == null:
		monde.actions.montrer_dialogue(j, c.nom, t)
		return true
	monde.annexes._attente[j.ident] = {"genre": "embaucher", "ville": v.plan.id, "id": c.id}
	monde.actions.montrer_dialogue(j, c.nom, t + ["On dit que %s est à toi, maintenant ?" % chez.societe.nom], ["Viens y travailler", "Prends soin de toi"])
	return true


## Le rescapé quitte sa ville pour celle du joueur.
func embaucher(j: Joueur, v: Ville, id: int) -> void:
	var chez := ville_de(j.ident, v.plan.centre) if v else null
	if chez == null or not v.societe.gens.has(id) or v.societe.proprietaire != "" or v.societe.gens[id].get("sauve_par", "") != j.ident:
		return
	var g: Dictionary = v.societe.gens[id]
	v.societe.gens.erase(id)
	v.societe.partants.append([id, "depart"])
	v.societe.noter(monde.ciel.jour, "%s part vivre %s." % [g["nom"], Negoce.vers(chez.societe.nom)])
	v.societe._embaucher()
	chez.societe.en_route.append([chez.societe.fait + Societe.ACCUEIL, g])
	monde.actions.prevenir(j, "%s fait son sac et sera %s dans %d heures." % [g["nom"], Negoce.vers(chez.societe.nom), int(Societe.ACCUEIL)])


func _adopter(j: Joueur, s: Survivant) -> void:
	s.maitre = j.ident
	s.ordre = "suivre"
	synchro(s)
	monde.entites.montrer_action(s, "salut")
	var suite := "Il te suit. Amène-le dans une ville à toi, ou fonde la tienne." if ville_de(j.ident) == null else "Il te suit. {interagir} devant lui pour l'envoyer dans ta ville, ou lui dire de s'en aller."
	monde.actions.prevenir(j, suite if not s.fiche["femme"] else suite.replace("Il te", "Elle te").replace("-le ", "-la ").replace("devant lui", "devant elle"))


## La ville de ce joueur la plus proche, ou null.
func ville_de(ident: String, p := Vector3.INF) -> Ville:
	var r: Ville = null
	for v: Ville in monde.villes.values():
		if v.societe.proprietaire == ident and (r == null or (p != Vector3.INF and v.plan.centre.distance_squared_to(p) < r.plan.centre.distance_squared_to(p))):
			r = v
	return r


## Ordre donné depuis le panneau : suivre, rester, rejoindre la ville de son maître ou s'en aller pour de bon.
@rpc("any_peer", "call_local", "reliable")
func ordonner(eid: int, ordre: String) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	var s = monde.entites.liste.get(eid)
	if j and not j.mort and s is Survivant and s.maitre == j.ident:
		diriger(j, s, ordre)


func diriger(j: Joueur, s: Survivant, ordre: String) -> void:
	if s.mort or s.a_terre() or s.porteur != 0:
		return
	if ordre == "ville" and s.donnees.has("escorte"):
		monde.actions.montrer_dialogue(j, s.nom, ["Tu m'as promis de m'emmener ailleurs. On y va ?"])
	elif ordre == "ville":
		if ville_de(j.ident) == null:
			monde.actions.prevenir(j, "Tu n'as pas encore de ville où l'envoyer.")
		else:
			_installer(j, s)
	elif ordre == "partir":
		s.maitre = ""
		s.ordre = "partir"
		s.donnees.erase("escorte")
		synchro(s)
		monde.entites.montrer_action(s, "salut")
		monde.actions.prevenir(j, "%s s'en va. Tu peux encore changer d'avis tant qu'%s est en vue." % [s.nom, "elle" if s.fiche["femme"] else "il"])
	elif ordre in ["suivre", "rester"]:
		s.ordre = ordre
		synchro(s)
		monde.actions.prevenir(j, "%s %s" % [s.nom, "t'attend ici." if ordre == "rester" else "te suit."])


func _installer(j: Joueur, s: Survivant) -> void:
	var a := monde.actions
	var v := ville_de(j.ident, j.global_position)
	if v == null:
		s.ordre = "rester" if s.ordre == "suivre" else "suivre"
		synchro(s)
		a.prevenir(j, "%s %s" % [s.nom, "t'attend ici." if s.ordre == "rester" else "te suit."])
		return
	if v.contient(s.global_position, 10.0):
		var p := s.global_position
		var rot := s.rotation.y
		monde.entites.retirer(s.eid)
		_loger(v, s.fiche, false, p, rot)
		a.prevenir(j, "%s s'installe à %s. Donne-lui une tâche dans Royaume, Habitants." % [s.nom, v.plan.nom])
		return
	v.societe.en_route.append([v.societe.fait + Societe.ACCUEIL, s.fiche])
	monde.entites.montrer_action(s, "salut")
	monde.entites.retirer(s.eid)
	a.prevenir(j, "%s part pour %s et y sera dans %d heures." % [s.nom, v.plan.nom, int(Societe.ACCUEIL)])


## Le nouvel habitant apparaît là où il se trouvait, pas à la porte de la ville.
func _loger(v: Ville, fiche: Dictionary, captif: bool, p: Vector3, rot: float) -> void:
	var id := v.societe.accueillir(fiche, monde.ciel.jour, captif)
	if v._presente:
		v.societe.arrives.erase(id)
		var c := v._incarner(id)
		c.placer(Vector3(p.x, v.sol(p), p.z), rot)
		c.lieu = v.batiment_a(p)
	v._appliquer()


func mort(s: Survivant) -> void:
	if s.rentre:                     # il n'arrivera jamais chez lui
		for v: Ville in monde.villes.values():
			v.societe.en_route = v.societe.en_route.filter(func(e): return e[1]["nom"] != s.nom)
	monde.annexes.perdu(s)
	monde.entites._mourir.rpc(s.eid)
	monde.entites.prevenir(s.maitre, "%s est mort%s. Personne ne prendra sa place." % [s.nom, "e" if s.fiche["femme"] else ""])
	monde.entites._enlever_plus_tard(s.eid, 60.0)


# ============================================================ Enlever

## Ligoter un habitant et l'emporter. Vu par quelqu'un, c'est un crime ; et lui n'oubliera pas tout de suite.
func ligoter(j: Joueur, c: Citoyen) -> void:
	if c.enfant():
		return
	var a := monde.actions
	var v := c.ville
	if c.mort or not v.societe.gens.has(c.id) or j.porte != 0 or j.objet_main != "corde" or c.global_position.distance_to(j.global_position) > 4.0:
		return
	if v.societe.proprietaire == j.ident:
		a.prevenir(j, "%s vit déjà dans ta ville." % c.nom)
		return
	if c.metier == "garde" or c.sort == "combat":
		a.prevenir(j, "Un garde ne se laisse pas faire.")
		return
	Inventaire.retirer(j.fiche["inv"], "corde", 1)
	var p := c.global_position
	p.y = v.sol(p)
	var rot := c.rotation.y
	var fiche := enlever(j, c)
	var s := monde.entites.creer("survivant", {"fiche": fiche, "captif": true, "noue": true, "maitre": j.ident}, p, rot) as Survivant
	monde.captifs.porter(j, s)
	a.maj_main(j)
	a.salir(j)


## Arrache un habitant à sa ville et renvoie sa fiche. Les témoins éventuels crient.
func enlever(j: Joueur, c: Citoyen) -> Dictionary:
	var a := monde.actions
	var v := c.ville
	var temoin: Citoyen = null
	for x: Citoyen in v._corps.values():
		if x != c and not x.mort and x.assomme <= 0.0 and x.etat != "dort" and x.global_position.distance_to(j.global_position) < 20.0 and x.voit(j):
			temoin = x
	var fiche: Dictionary = v.societe.gens[c.id].duplicate(true)
	fiche["origine"] = v.societe.faction
	var p := c.global_position
	p.y = v.sol(p)
	v.societe.gens.erase(c.id)
	v.societe.peur = minf(v.societe.peur + 0.05, 1.0)
	v.societe.noter(monde.ciel.jour, "%s a disparu." % c.nom if temoin == null else "%s a été enlevé%s sous nos yeux." % [c.nom, "e" if fiche["femme"] else ""])
	v.societe._embaucher()
	v._corps.erase(c.id)
	v._liberer(c)
	monde.entites.retirer(c.eid)
	if temoin:
		a.prevenir(j, "%s t'a vu !" % temoin.nom)
		v._declarer_ennemi(j)
		if v.societe.proprietaire == "":
			monde.factions.crime(j, v.societe.faction, "enlevement")
		v._alerter(p, j)
	else:
		a.prevenir(j, "Personne n'a rien vu. Emmène %s dans une ville à toi et pose-%s, ou enferme-%s dans une cellule." % [c.nom, "la" if fiche["femme"] else "le", "la" if fiche["femme"] else "le"])
	return fiche


## Après l'avoir posé : dans une ville à soi, il devient habitant malgré lui.
func depose(j: Joueur, s: Survivant) -> void:
	var v := monde.ville_en(s.global_position)
	if v and v.societe.proprietaire == j.ident:
		var p := s.global_position
		monde.entites.retirer(s.eid)
		_loger(v, s.fiche, true, p, s.rotation.y)
		monde.actions.prevenir(j, "%s vit maintenant à %s, contre son gré. Des gardes et une ville heureuse l'empêcheront de fuir." % [s.nom, v.plan.nom])
		return
	abandonner(s)


## Laissé par terre, il finira par défaire ses liens.
func abandonner(s: Survivant) -> void:
	if s.noue:
		_abandon[s.eid] = _heure() + EVASION


# ============================================================ Sauvegarde

func exporter() -> Dictionary:
	var l := []
	for s: Survivant in monde.entites.de_genre("survivant"):
		if not s.mort and not s.rentre and not (s.donnees.has("rencontre") and s.maitre == ""):
			l.append(s.exporter())
	return {"prochain": _prochain.duplicate(), "gens": l}


func importer(d: Dictionary) -> void:
	_prochain = d.get("prochain", {}).duplicate()
	for x: Dictionary in d.get("gens", []):
		var s := monde.entites.creer("survivant", x.duplicate(true), x["pos"] + Vector3.UP * 0.1, randf() * TAU) as Survivant
		if s.captif and s.place < 0:
			abandonner(s)
