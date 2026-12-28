class_name Evenements
extends Node
## Ce qui arrive par hasard : ivrognes, mendiants, crieurs, tournées à l'auberge, insultes, brigands et assaillants qui se font payer.
## Un seul événement à la fois par joueur, jamais deux fois le même de suite, avec un long temps mort entre deux. L'hôte décide.

const EN_VILLE := [160.0, 420.0]       # secondes réelles entre deux événements en ville
const PREMIER := [35.0, 130.0]         # après être entré en ville
const EN_ROUTE := [540.0, 1080.0]      # entre deux inconnus qui hèlent le joueur sur la route
const INSULTES := [150.0, 480.0]
const RETOUR := {"ivrogne": 1100.0, "defi": 1100.0, "sdf": 700.0, "tournee": 900.0, "crieur": 700.0}     # au moins, avant de revoir le même genre
const ATTEND := 200.0                  # secondes à patienter avant de laisser tomber
const REPONSE := 25.0                  # secondes pour répondre à une menace
const RANCONNE := 0.65                 # part des brigands qui parlent avant de frapper
const RAID_PARLE := 0.75
const FACHE := 0.35                    # hors d'une ville, celui qu'on envoie promener peut le prendre mal

const TITRES := {"ivrogne": ["ivrogne", "ivrogne"], "sdf": ["sans-abri", "sans-abri"], "defi": ["crieur de l'arène", "crieuse de l'arène"], "tournee": ["a le vin joyeux", "a le vin joyeux"], "crieur": ["cherche de l'aide", "cherche de l'aide"]}
const CRIS := {
	"ivrogne": ["Hé ! Toi, là ! Oui, vous deux !", "J'prends n'importe qui ! Hic !", "Qui veut se battre ?", "J'suis pas bourré, c'est la rue qui penche !"],
	"sdf": ["Une petite pièce ?", "Trois éclats cinquante, c'est tout ce que je demande.", "T'aurais pas un peu de monnaie ?"],
	"defi": ["Approchez ! Des vrais zombies, des vrais morceaux !", "Qui ose entrer dans l'arène ?", "Des éclats pour les braves, des bandages pour les autres !"],
	"tournee": ["C'est ma tournée !", "Aubergiste, la même chose !", "Viens boire, on n'est pas encore morts !"],
	"crieur": ["S'il vous plaît ! Quelqu'un !", "J'ai du travail, et je paie !", "Hé ! J'ai besoin d'un coup de main !"],
}
const PIQUES := ["Regardez-moi cette dégaine.", "T'as une tête de flageolet.", "Même les zombies n'en voudraient pas.", "Tu sens le blob mouillé.", "Change de trottoir, tu fais peur aux blobs.", "T'as perdu un pari, pour t'habiller comme ça ?",
	"Avance, tu gâches la vue.", "J'ai vu des cadavres avec plus de charisme.", "Va te faire blober.", "Encore un qui se prend pour un héros.", "Ta mère, c'était la Brute ?", "On t'a mordu, ou c'est ta vraie tête ?",
	"Dégage, face de navet.", "Alors, on a raté sa sieste ?", "Je parie dix éclats que tu tiens pas l'hiver.", "Même un blob ferait mieux la conversation.", "C'est ça, regarde ailleurs.", "Tu cours comme une citrouille.", "Qui a laissé sortir ça ?", "Prends un bain, l'apocalypse n'excuse pas tout."]
const DEMANDES := [["bandage", 2], ["eau_propre", 1], ["viande_cuite", 3], ["pain", 3], ["bois", 10], ["corde", 2], ["antidote", 1], ["tissu", 3], ["legumes", 6], ["ferraille", 4], ["biere", 2]]

var monde: Monde
var actifs := true                     # les essais automatiques l'éteignent pour ne pas être dérangés
var scenes: Array[Dictionary] = []     # {genre, eid, j, ville, t, cri, etat, ...}
var _suite := {}                       # joueur -> {ville, route, insulte} : instants des prochains événements
var _revoir := {}                      # "joueur|genre" -> instant où ce genre peut revenir
var _dites := []                       # dernières insultes
var _rackets := {}                     # joueur -> {ids, etat, t, prix, convoi}
var _raids := {}                       # joueur -> {faction, ville, n, prix, t}
var _t := 0.0


func _physics_process(delta: float) -> void:
	if not monde.charge or monde.edition or not multiplayer.is_server():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	for s in scenes.duplicate():
		_suivre(s, 0.5)
	for ident: String in _rackets.keys():
		_suivre_racket(ident, 0.5)
	for ident: String in _raids.keys():
		_raids[ident]["t"] += 0.5
		if _raids[ident]["t"] > REPONSE:
			_lancer_raid(ident)
	if not actifs:
		return
	for j: Joueur in monde.entites.joueurs():
		if not _suite.has(j.ident):
			_suite[j.ident] = {"ville": -1.0, "route": monde.temps_jeu + randf_range(EN_ROUTE[0], EN_ROUTE[1]) * 0.6, "insulte": monde.temps_jeu + randf_range(40.0, 200.0)}
		if _disponible(j):
			_guetter_brigands(j)
			_insulter(j)
			_en_ville(j)
			_en_route(j)


func _disponible(j: Joueur) -> bool:
	return not j.mort and not j.en_cage and j.vehicule == null and j.fiche.get("geole", "") == "" and j.fiche.get("bagne", "") == "" and not monde.arenes.en(j.global_position) and not monde.arenes.combats.has(j.ident) and not monde.paysage.sous_roche(j.global_position)


## Quelques mots au-dessus de sa tête, chez tous les joueurs.
func dire(e: Entite, texte: String) -> void:
	_bulle.rpc(e.eid, texte)


@rpc("authority", "call_local", "reliable")
func _bulle(eid: int, texte: String) -> void:
	var e = monde.entites.liste.get(eid)
	if e is Entite and not monde.headless:
		Blobage.bulle(e, texte, e.taille + 0.7, 4.0, 30.0)


# ============================================================ Le hasard

## Parmi ces genres : ni l'un des deux derniers vus, ni un genre revu trop tôt. "" s'il n'y en a pas.
func tirer(j: Joueur, genres: Array) -> String:
	var vus: Array = j.fiche.get("evts", [])
	var choix := genres.filter(func(g): return not g in vus and monde.temps_jeu >= _revoir.get(j.ident + "|" + g, 0.0))
	return choix.pick_random() if not choix.is_empty() else ""


func _retenir(j: Joueur, genre: String) -> void:
	j.fiche["evts"] = (j.fiche.get("evts", []) + [genre]).slice(-2)
	_revoir[j.ident + "|" + genre] = monde.temps_jeu + RETOUR[genre] * randf_range(1.0, 1.7)


func _entre(h: float, de: float, a: float) -> bool:
	return h >= de and h < a if de < a else h >= de or h < a


func _en_ville(j: Joueur) -> void:
	var v := monde.ville_en(j.global_position)
	if v == null or not v._presente or v.dressee != 2 or v.ennemi_public(j) or not v.mairie._assaut.is_empty() or v.societe.gens.size() < 6:
		_suite[j.ident]["ville"] = -1.0
		return
	if _suite[j.ident]["ville"] < 0.0:
		_suite[j.ident]["ville"] = monde.temps_jeu + randf_range(PREMIER[0], PREMIER[1])
	if monde.temps_jeu < _suite[j.ident]["ville"] or scenes.any(func(s): return s["j"] == j.ident):
		return
	var h := monde.ciel.heure
	var genres := []
	for g: Array in [["ivrogne", 14.0, 3.0], ["sdf", 7.0, 23.0], ["defi", 9.0, 22.0], ["tournee", 16.0, 2.0], ["crieur", 7.0, 21.0]]:
		if _entre(h, g[1], g[2]):
			genres.append(g[0])
	var genre := tirer(j, genres)
	if genre == "" or not provoquer(j, v, genre):
		_suite[j.ident]["ville"] = monde.temps_jeu + 30.0
		return
	_suite[j.ident]["ville"] = monde.temps_jeu + randf_range(EN_VILLE[0], EN_VILLE[1])


## Installe quelqu'un dans cette ville, pas trop loin du joueur. Faux s'il n'y a pas la place.
func provoquer(j: Joueur, v: Ville, genre: String) -> bool:
	var ou := {}
	if genre == "tournee":
		ou = v._dans("taverne", ["debout"], j)
		if ou.is_empty():
			ou = _serre(v)
	else:
		ou = _place(v, j)
	if ou.is_empty():
		return false
	var e := _creer(genre, ou["pos"], ou.get("rot", randf() * TAU), "")
	if ou.get("cle", "") != "":
		v._reserver(e, ou)
	_scene(j, genre, e, v)
	_retenir(j, genre)
	if genre == "tournee":
		monde.actions.prevenir(j, "Ça chante fort du côté de l'auberge.")
	return true


## Auberge pleine : une place à côté de quelqu'un.
func _serre(v: Ville) -> Dictionary:
	for i in v.plan.terrains.size():
		if v.plan.terrains[i]["type"] != "taverne" or v.etats[i][0] != "habitee" or v.verrous.has(i):
			continue
		var debout: Array = range(v._plans[i].places.size()).filter(func(k): return v._plans[i].places[k]["genre"] == "debout" and v._plans[i].places[k]["pos"].y < 1.0)
		debout.shuffle()
		for k: int in debout:
			var b := v._but(i, k)
			var p: Vector3 = b["pos"] + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 0.9
			if v.batiment_a(p) == i:
				return {"pos": p, "rot": b["rot"]}
	return {}


func _place(v: Ville, j: Joueur) -> Dictionary:
	var points: Array = v.plan.groupes + v.plan.rondes
	points.shuffle()
	for q: Vector2 in points:
		var b := v._point(q + Vector2.from_angle(randf() * TAU) * 2.0, 0.0, "repos")
		var p: Vector3 = b["pos"]
		var d := p.distance_to(j.global_position)
		if d > 8.0 and d < 45.0 and v.contient(p) and v.batiment_a(p) < 0 and not monde.entites.liste.values().any(func(e): return e.global_position.distance_to(p) < 1.2):
			return b
	return {}


func _creer(role: String, p: Vector3, rot: float, arme: String) -> Passant:
	var f := Societe.fiche_neuve()
	return monde.entites.creer("passant", {"faction": "voyageurs", "fiche": f, "apparence": f["apparence"], "taille": f["taille"], "allure": 1.5, "garde": p, "role": role, "arme": arme,
		"titre": TITRES[role][1 if f["femme"] else 0], "ivre": role in ["ivrogne", "tournee"]}, p, rot) as Passant


func _scene(j: Joueur, genre: String, e: Passant, v: Ville) -> Dictionary:
	var s := {"genre": genre, "eid": e.eid, "j": j.ident, "ville": v, "t": 0.0, "cri": randf_range(0.5, 3.0), "etat": "attend", "verres": 0, "patience": ATTEND}
	scenes.append(s)
	return s


## Loin des villes : un inconnu arrive vers le joueur et lui demande quelque chose.
func _en_route(j: Joueur) -> void:
	if not monde.grand or monde.temps_jeu < _suite[j.ident]["route"]:
		return
	if j.protege() or monde.zone_sure(j.global_position) or monde.ville_en(j.global_position, 60.0) or scenes.any(func(s): return s["j"] == j.ident) or _rackets.has(j.ident) or monde.temps_jeu < _revoir.get(j.ident + "|crieur", 0.0) \
			or monde.annexes._rencontres.any(func(r): return r["pos"].distance_to(j.global_position) < 200.0) \
			or monde.entites.de_genre("zombie").any(func(z): return z._cible == j):
		_suite[j.ident]["route"] = monde.temps_jeu + 30.0
		return
	_suite[j.ident]["route"] = monde.temps_jeu + (randf_range(EN_ROUTE[0], EN_ROUTE[1]) if heler(j) else 30.0)


func heler(j: Joueur) -> bool:
	var p := monde._point_autour(j.global_position, 26.0, 36.0)
	if p == Vector3.INF or not monde.gen._libre(p.x, p.z, 3.0) or absf(p.y - j.global_position.y) > 6.0:
		return false
	var e := _creer("crieur", p, 0.0, Soldat.ARMES.pick_random())
	_scene(j, "crieur", e, null)["vient"] = true
	_retenir(j, "crieur")
	monde.actions.prevenir(j, "Quelqu'un t'appelle, tout près.")
	return true


# ============================================================ Déroulement

func _suivre(s: Dictionary, dt: float) -> void:
	var e = monde.entites.liste.get(s["eid"])
	if not e is Passant or e.mort:
		_oublier(s, e)
		return
	s["t"] += dt
	var j := monde.entites.joueur_par_id(s["j"])
	var d := e.global_position.distance_to(j.global_position) as float if j else INF
	match s["etat"]:
		"attend":
			if d > 110.0 or monde.arenes.en(e.global_position):
				if not monde.arenes.combats.has(s["j"]):
					_retirer(s, e)
				return
			if not e.paisible():                  # on l'a frappé
				s["etat"] = "colere"
				return
			if s["t"] > s["patience"] or (s["ville"] and j and s["ville"].ennemi_public(j)):
				_partir(s, e)
				return
			if e.ecoute() or e._ennemi != null:
				return
			if s.get("vient", false):
				if d > 4.5:
					e.suivre(j.global_position)
				else:
					s["vient"] = false
					e.suivre(e.global_position)
			elif d < 9.0:
				e.tourner_vers(j.global_position - e.global_position, dt, 6.0)
			s["cri"] -= dt
			if s["cri"] <= 0.0 and d < 30.0:
				s["cri"] = randf_range(8.0, 15.0)
				dire(e, CRIS[s["genre"]].pick_random())
				if not s.get("vient", false):
					monde.entites.montrer_action(e, "salut")
		"part":
			if (s["t"] > 12.0 and not monde.joueur_proche(e.global_position, 22.0)) or s["t"] > 90.0:
				_retirer(s, e)
		"colere":
			if not monde.joueur_proche(e.global_position, 70.0) or s["t"] > 600.0:
				_retirer(s, e)
			elif e.paisible():
				_partir(s, e)


func _oublier(s: Dictionary, e: Variant) -> void:
	scenes.erase(s)
	if s["ville"] and e is Entite:
		s["ville"]._liberer(e)


func _retirer(s: Dictionary, e: Passant) -> void:
	_oublier(s, e)
	monde.entites.retirer(e.eid)


## Il s'en va : par la porte de la ville, ou droit devant lui.
func _partir(s: Dictionary, e: Passant) -> void:
	s["etat"] = "part"
	s["t"] = 0.0
	var v: Ville = s["ville"]
	if v:
		v._liberer(e)
		e.suivre(v.plan.monde(v.plan.portes.pick_random()["pos"] * 1.12))
	else:
		var p: Vector3 = e.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 70.0
		p.y = monde.gen.hauteur(p.x, p.z)
		e.suivre(p)


func _par_eid(eid: int) -> Dictionary:
	for s in scenes:
		if s["eid"] == eid:
			return s
	return {}


func _demander(j: Joueur, e: Passant, textes: Array, choix: Array) -> void:
	monde.annexes._attente[j.ident] = {"genre": "evenement", "quoi": "passant", "eid": e.eid}
	monde.actions.montrer_dialogue(j, e.nom, textes, choix)


## On parle à un passant (voir Convois.parler).
func parler(j: Joueur, e: Passant) -> void:
	var s := _par_eid(e.eid)
	if s.is_empty() or e.mort or e._ennemi != null or monde.arenes.en(e.global_position):
		return
	if not e.paisible():
		monde.actions.montrer_dialogue(j, e.nom, ["Tire-toi avant que je m'énerve encore plus."])
		return
	e.ecouter(j)
	if s["etat"] != "attend":
		monde.actions.montrer_dialogue(j, e.nom, [{"ivrogne": "Hic.", "sdf": "Que les éclats te le rendent.", "defi": "Reviens un autre jour. Il y aura d'autres zombies.", "tournee": "J'crois que j'vais m'asseoir par terre.", "crieur": "J'ai plus besoin de rien."}[s["genre"]]])
		return
	s["vient"] = false
	s["t"] = minf(s["t"], s["patience"] - 40.0)
	match s["genre"]:
		"ivrogne":
			if not s.has("gain"):
				s["gain"] = randi_range(5, 11) * 5
			_demander(j, e, [["Toi... t'as une tête à claques. Hic.", "Tu m'as regardé, là ? Tu m'as regardé !", "J'ai battu un ours, une fois. Enfin, il dormait."].pick_random(), "Viens dans l'arène, derrière. À mains nues, comme des gens bien. %d éclats si tu me couches !" % s["gain"]], ["Allez, on y va", "Va dormir"])
		"defi":
			if not s.has("arme"):
				s["arme"] = Arenes.ARMES.pick_random()
				s["nb"] = clampi(randi_range(2, 4) + monde.ciel.jour / 5, 2, 8)
				s["gain"] = int((30 + s["nb"] * 22) * (1.6 if s["arme"] == "" else 1.0) / 5.0) * 5
			_demander(j, e, ["Le grand défi du jour : %d zombies, une arène, et toi au milieu !" % s["nb"],
				("Ton arme, tirée au sort : %s." % DB.nom_objet(s["arme"]).to_lower() if s["arme"] != "" else "Ton arme, tirée au sort... rien du tout ! À mains nues !") + " Si tu restes debout, %d éclats. Sinon, on te ramasse." % s["gain"]], ["J'entre", "Très peu pour moi"])
		"tournee":
			_demander(j, e, [["Assieds-toi pas, on boit debout ! C'est moi qui paie !", "On a survécu jusqu'à ce soir. Ça se fête, non ?"].pick_random() if s["verres"] == 0 else ["Encore un ! Pour les blobs !", "Un petit dernier. Le vrai. Promis.", "Tu tiens bien, toi. Hic. Une autre ?"].pick_random()], ["Santé !", "Non merci" if s["verres"] == 0 else "J'arrête là"])
		"sdf":
			_demander(j, e, [["Avant, j'avais une maison, un chien et un crédit. Il me reste le crédit.", "Je dors sous l'étal du primeur. Il ronfle, le primeur.", "J'étais comptable. Tu vois à quoi ça sert, maintenant."].pick_random(), "T'aurais pas un peu de monnaie ? Trois cinquante au plus, je ne suis pas un voleur."], ["1 éclat", "2 éclats", "3,50 éclats", "Non"])
		"crieur":
			_quete(j, e, s)


func repondre(j: Joueur, a: Dictionary, i: int) -> void:
	match a["quoi"]:
		"racket":
			_repondre_racket(j, i)
			return
		"raid":
			_repondre_raid(j, i)
			return
	var e = monde.entites.liste.get(a["eid"])
	var s := _par_eid(a["eid"])
	if s.is_empty() or not e is Passant or e.mort or not e.paisible() or s["etat"] != "attend" or e.global_position.distance_to(j.global_position) > 9.0:
		return
	match s["genre"]:
		"ivrogne":
			if i == 0 and monde.arenes.lancer(j, "ivrogne", s["gain"], "", 0, e):
				_oublier(s, e)               # l'arène s'occupe de lui
			elif i == 0:
				monde.actions.prevenir(j, "Pas maintenant : pose d'abord ce que tu portes.")
			else:
				dire(e, ["Poule mouillée !", "C'est ça, va... hic... va blober !", "J't'aurais eu !"].pick_random())
				_partir(s, e)
		"defi":
			if i == 0 and monde.arenes.lancer(j, "zombies", s["gain"], s["arme"], s["nb"]):
				_partir(s, e)
			elif i == 0:
				monde.actions.prevenir(j, "Pas maintenant : pose d'abord ce que tu portes.")
			else:
				dire(e, "Pas de héros aujourd'hui, messieurs dames !")
				_partir(s, e)
		"tournee":
			_trinquer(j, e, s, i == 0)
		"sdf":
			_donner(j, e, s, i)
		"crieur":
			_repondre_quete(j, e, s, i)


func _trinquer(j: Joueur, e: Passant, s: Dictionary, oui: bool) -> void:
	if not oui:
		dire(e, "Petite nature !" if s["verres"] == 0 else "À la prochaine, l'ami !")
		_partir(s, e)
		return
	s["verres"] += 1
	monde.entites.montrer_action(j, "manger")
	monde.entites.montrer_action(e, "manger")
	Sons.jouer("boire", j.global_position)
	if monde.ivresse.boire(j, 0.28):              # le verre de trop, pour tous les deux
		monde.ivresse.vomir(e, 2.2)
		await get_tree().create_timer(4.0).timeout
		if is_instance_valid(e) and not e.mort and s in scenes:
			dire(e, "On est quittes... beurk.")
			_partir(s, e)
		return
	await get_tree().create_timer(1.6).timeout
	if is_instance_valid(e) and is_instance_valid(j) and not j.mort and not e.mort and s in scenes and s["etat"] == "attend" and e.global_position.distance_to(j.global_position) < 5.0:
		parler(j, e)


## 1, 2 ou 3,50 éclats. Le demi-éclat manquant est rendu, et compté la fois d'après.
func _donner(j: Joueur, e: Passant, s: Dictionary, i: int) -> void:
	if i > 2:
		dire(e, ["Radin.", "Bonne journée quand même.", "Je m'en souviendrai. Enfin, non."].pick_random())
		_partir(s, e)
		return
	var demi: bool = j.fiche.get("demi", false)
	var n: int = [1, 2, 3 if demi else 4][i]
	if j.fiche["argent"] < n:
		monde.actions.montrer_dialogue(j, e.nom, ["T'es encore plus fauché que moi ! Garde tout, va."])
		_partir(s, e)
		return
	j.fiche["argent"] -= n
	if i == 2:
		j.fiche["demi"] = not demi
	monde.actions.salir(j)
	if s["ville"] and s["ville"].societe.proprietaire == "":
		monde.factions.changer(j.ident, s["ville"].societe.faction, 1)
	if i == 2 and randf() < 0.4:                  # il sait des choses
		monde.annexes._reveler(j, e.nom)
	else:
		monde.actions.montrer_dialogue(j, e.nom, [["Un éclat. Je vais le mettre avec l'autre.", "Deux éclats ! Ce soir, c'est soupe.", "Trois cinquante, tout rond ! Tu es quelqu'un de bien."][i] + (" Tiens, ton demi-éclat." if i == 2 and not demi else "")])
	_partir(s, e)


# ============================================================ Quêtes criées

func _quete(j: Joueur, e: Passant, s: Dictionary) -> void:
	if not s.has("service") and not s.has("objet"):
		var q := {}
		if monde.grand and randf() < 0.5 and monde.annexes._services(j).size() < Annexes.MAX_SERVICES:
			for essai in 6:
				q = monde.annexes._proposer(j, {"id": "crieur_%d" % (randi() % 1000000), "pos": e.global_position, "gens": [{"nom": e.nom}]})
				if q.is_empty() or q["genre"] in ["nettoyer", "chef", "colis"]:
					break
				q = {}
		if q.is_empty():
			var d: Array = DEMANDES.pick_random()
			s["objet"] = d[0]
			s["nb"] = d[1]
			s["gain"] = int((DB.VALEURS[d[0]] * d[1] * 1.6 + 12.0) / 5.0) * 5
		else:
			q["direct"] = true
			if q["genre"] == "nettoyer":
				q["texte"] = ["Les morts de %s viennent rôder jusqu'ici. J'y ai perdu mon frère." % q["court"], "Abats-en %d là-bas. La prime t'attendra sur place." % q["nb"]]
			elif q["genre"] == "chef":
				q["texte"] = ["Des pillards m'ont tout pris. Ils se terrent ici : %s." % q["court"], "Fais tomber leur chef. J'ai mis tout ce qui me reste sur sa tête."]
			else:
				q["texte"] = ["J'ai promis un colis aux gens de %s, et je n'ose plus prendre la route." % q["court"], "Porte-le pour moi. Ils te paieront à l'arrivée."]
			s["service"] = q
	if s.has("service"):
		_demander(j, e, s["service"]["texte"] + ["%d %s pour toi. Alors, oui ou non ?" % [s["service"]["gain"], DB.MONNAIE]], ["Oui", "Non"])
	else:
		_demander(j, e, ["Il me faut %d × %s, et vite. Je paie %d %s." % [s["nb"], DB.nom_objet(s["objet"]).to_lower(), s["gain"], DB.MONNAIE], "Tu en as %d sur toi. Tu m'aides, oui ou non ?" % Inventaire.compter(j.fiche["inv"], s["objet"])], ["Oui", "Non"])


func _repondre_quete(j: Joueur, e: Passant, s: Dictionary, i: int) -> void:
	if i != 0:
		if s["ville"] == null and randf() < FACHE:
			dire(e, ["Non ? NON ?! Tu vas voir !", "Alors je vais me servir sur ton cadavre !"].pick_random())
			monde.actions.prevenir(j, "%s le prend très mal !" % e.nom)
			s["etat"] = "colere"
			s["t"] = 0.0
			await get_tree().create_timer(1.2).timeout
			if is_instance_valid(e) and is_instance_valid(j) and not e.mort:
				e._ecoute = 0.0
				e.garde = Vector3.INF
				e.coleres[j.ident] = Voyageur.PATIENCE
			return
		dire(e, ["Tant pis. Merci quand même.", "Personne n'aide plus personne.", "Tu le regretteras, un jour."].pick_random())
		_partir(s, e)
		return
	if s.has("service"):
		var avant := monde.annexes._services(j).size()
		monde.annexes._accepter(j, s["service"])
		if monde.annexes._services(j).size() > avant:
			_partir(s, e)
		else:
			monde.annexes._attente.erase(j.ident)
		return
	if Inventaire.compter(j.fiche["inv"], s["objet"]) < s["nb"]:
		s["patience"] = s["t"] + 420.0
		monde.actions.montrer_dialogue(j, e.nom, ["Il t'en manque. Trouve-les, je ne bouge pas d'ici. Enfin, pas tout de suite."])
		return
	Inventaire.retirer(j.fiche["inv"], s["objet"], s["nb"])
	j.fiche["argent"] += s["gain"]
	monde.actions.maj_main(j)
	monde.actions.gagner(j, "resistance", 4.0)
	monde.actions.montrer_dialogue(j, e.nom, ["Tu me sauves ! Voilà tes %d %s." % [s["gain"], DB.MONNAIE]])
	_partir(s, e)


# ============================================================ Insultes

func _insulter(j: Joueur) -> void:
	if monde.temps_jeu < _suite[j.ident]["insulte"] or randf() > 0.25 or monde.interface.occupe() and j.local:
		return
	for e: Entite in monde.entites.liste.values():
		if e.mort or e.assomme > 0.0 or e.captif or e is Passant or e.global_position.distance_to(j.global_position) > 7.0:
			continue
		if (e is Citoyen and not e.enfant() and e.sort == "routine" and e.etat in ["repos", "marche"] and e.ville.societe.proprietaire != j.ident and not e.ville.a_son_etal(e)) or (e is Voyageur and e.paisible() and e._ennemi == null):
			if e.voit(j):
				insulter(e, j)
				return


func insulter(e: Entite, j: Joueur) -> void:
	_suite.get(j.ident, {})["insulte"] = monde.temps_jeu + randf_range(INSULTES[0], INSULTES[1])
	var pique: String = PIQUES.filter(func(t): return not t in _dites).pick_random()
	_dites = (_dites + [pique]).slice(-10)
	dire(e, pique)
	monde.actions.prevenir(j, "%s : « %s »" % [e.nom, pique])


# ============================================================ Brigands : la bourse ou la vie

## Ce brigand laisse-t-il ce joueur tranquille ? Pendant qu'on parle, et une fois payé.
func epargne(b: Bandit, ident: String) -> bool:
	return _rackets.has(ident) and _rackets[ident]["etat"] != "refus" and b.eid in _rackets[ident]["ids"]


## Ce groupe est arrêté pour rançonner quelqu'un (voir Convois).
func occupe(c: Dictionary) -> bool:
	for r: Dictionary in _rackets.values():
		if r["etat"] in ["approche", "offre"] and is_same(r["convoi"], c):
			return true
	return false


func _guetter_brigands(j: Joueur) -> void:
	if _rackets.has(j.ident) or j.protege():
		return
	for c in monde.convois.liste:
		if c["genre"] != "brigands" or c["ids"].is_empty() or j.ident in c.get("vus", []) or c["pos"].distance_to(j.global_position) > 60.0:
			continue
		var gens := monde.convois._gens(c)
		if gens.any(func(e): return e._ennemi != null):
			continue
		if gens.any(func(e): return e.global_position.distance_to(j.global_position) < 31.0 * maxf(j.visibilite(), 0.2) and e.voit(j)):
			c["vus"] = c.get("vus", []) + [j.ident]      # un même groupe ne tente le coup qu'une fois
			if randf() < RANCONNE:
				racketter(j, c["ids"], c)
			return


## Le piège d'un faux appel à l'aide vient de se refermer (voir Annexes).
func embuscade(j: Joueur, ids: Array) -> void:
	if actifs and randf() < 0.5:
		racketter(j, ids, {})


func racketter(j: Joueur, ids: Array, convoi: Dictionary) -> bool:
	var prix := clampi(int(j.fiche["argent"] * randf_range(0.15, 0.35) / 5.0) * 5, 15, 300)
	if _rackets.has(j.ident) or j.fiche["argent"] < prix or ids.is_empty():
		return false                               # rien à prendre : ils frappent
	_rackets[j.ident] = {"ids": ids.duplicate(), "etat": "approche", "t": 0.0, "prix": prix, "convoi": convoi}
	var chef: Bandit = monde.entites.liste[ids[0]]
	for i: int in ids:
		monde.entites.liste[i].oublier(null if convoi.is_empty() else j)
	dire(chef, "Hé, toi ! Plus un geste !")
	monde.actions.prevenir(j, "Des brigands t'encerclent : « Plus un geste ! »")
	return true


func _suivre_racket(ident: String, dt: float) -> void:
	var r: Dictionary = _rackets[ident]
	var j := monde.entites.joueur_par_id(ident)
	var gens := []
	for i: int in r["ids"]:
		var e = monde.entites.liste.get(i)
		if e is Bandit and not e.mort:
			gens.append(e)
	if j == null or j.mort or j.en_cage or gens.is_empty():
		_rackets.erase(ident)
		return
	r["t"] += dt
	var d := INF
	for e: Bandit in gens:
		d = minf(d, e.global_position.distance_to(j.global_position))
	match r["etat"]:
		"approche", "offre":
			for k in gens.size():                 # ils se placent autour de lui
				var a := k * TAU / gens.size() + 0.4
				var p := j.global_position + Vector3(sin(a), 0, cos(a)) * 3.2
				p.y = monde.gen.hauteur(p.x, p.z)
				if gens[k]._a_plat(p) > 3.5:
					gens[k].suivre(p)
				else:
					gens[k].suivre(gens[k].global_position)
					gens[k].tourner_vers(j.global_position - gens[k].global_position, dt, 6.0)
			if d > 48.0 or j.vehicule:
				_refuser(ident, "« Il se tire ! Attrapez-le ! »")
			elif r["etat"] == "approche" and (d < 5.0 or (r["t"] > 9.0 and d < 14.0)):
				r["etat"] = "offre"
				r["t"] = 0.0
				monde.annexes._attente[ident] = {"genre": "evenement", "quoi": "racket", "eid": 0}
				monde.actions.montrer_dialogue(j, "Brigand", [["Belle journée pour une promenade. Dommage que ce soit une route à péage.", "On est %d, tu es tout seul. Fais le calcul." % gens.size() if gens.size() > 1 else "Tu m'as l'air raisonnable.", "Ta bourse, ou tes dents. On n'est pas difficiles."].pick_random(), "%d %s, et on ne s'est jamais vus." % [r["prix"], DB.MONNAIE]], ["Payer %d %s" % [r["prix"], DB.MONNAIE], "Jamais"])
			elif r["t"] > (REPONSE if r["etat"] == "offre" else 18.0):
				_refuser(ident, "« Trop long. Tapez ! »")
		_:
			if r["t"] > (240.0 if r["etat"] == "paye" else 5.0):
				_rackets.erase(ident)


func _repondre_racket(j: Joueur, i: int) -> void:
	var r: Dictionary = _rackets.get(j.ident, {})
	if r.is_empty() or r["etat"] != "offre":
		return
	if i != 0 or j.fiche["argent"] < r["prix"]:
		_refuser(j.ident, "« Mauvaise réponse. »")
		return
	j.fiche["argent"] -= r["prix"]
	monde.actions.salir(j)
	r["etat"] = "paye"
	r["t"] = 0.0
	monde.actions.prevenir(j, "Tu paies %d %s. « Un plaisir de faire affaire. »" % [r["prix"], DB.MONNAIE])
	if r["convoi"].is_empty():                   # les embusqués s'en vont ; les autres reprennent leur route
		var loin := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 80.0
		for b: int in r["ids"]:
			var e = monde.entites.liste.get(b)
			if e is Bandit and not e.mort:
				var p: Vector3 = e.global_position + loin
				p.y = monde.gen.hauteur(p.x, p.z)
				e.suivre(p)


func _refuser(ident: String, dit: String) -> void:
	var r: Dictionary = _rackets[ident]
	r["etat"] = "refus"
	r["t"] = 0.0
	monde.entites.prevenir(ident, dit)
	var j := monde.entites.joueur_par_id(ident)
	for i: int in r["ids"]:
		var e = monde.entites.liste.get(i)
		if e is Bandit and not e.mort and j:
			e._ennemi = j
			if r["convoi"].is_empty():
				e.proie = ident
				e.garde = Vector3.INF
				e._poste = Vector3.INF


## Le joueur ou l'une de ses bêtes a frappé l'un d'eux : fini de discuter.
func rompre(b: Bandit, source: Entite) -> void:
	var ident := ""
	if source is Joueur:
		ident = source.ident
	elif source is Animal:
		ident = source.maitre
	if ident != "" and epargne(b, ident):
		_refuser(ident, "« Tu l'auras voulu ! »")


# ============================================================ Raids : payer pour qu'ils repartent

## Une troupe arrive devant la ville d'un joueur. Vrai si elle attend sa réponse avant d'attaquer.
func negocier_raid(ident: String, f: String, v: Ville, n: int) -> bool:
	var j := monde.entites.joueur_par_id(ident)
	var prix := int((60 + n * 45) * randf_range(0.8, 1.3) / 10.0) * 10
	if not actifs or j == null or not _disponible(j) or _raids.has(ident) or v.societe.tresor + j.fiche["argent"] < prix or randf() > RAID_PARLE:
		return false
	_raids[ident] = {"faction": f, "ville": v, "n": n, "prix": prix, "t": 0.0}
	monde.annexes._attente[ident] = {"genre": "evenement", "quoi": "raid", "eid": 0}
	monde.actions.montrer_dialogue(j, "Messager : " + Factions.FACTIONS[f]["nom"], ["%d des nôtres attendent devant %s, et ils ont apporté des torches." % [n, v.societe.nom], "%d %s, pris dans le trésor puis dans ta poche, et ils rentrent chez eux. Sinon, ils entrent chez toi." % [prix, DB.MONNAIE]], ["Payer %d %s" % [prix, DB.MONNAIE], "Qu'ils viennent !"])
	return true


func _repondre_raid(j: Joueur, i: int) -> void:
	if not _raids.has(j.ident):
		return
	var r: Dictionary = _raids[j.ident]
	var v: Ville = r["ville"]
	if i != 0 or v.societe.proprietaire != j.ident or v.societe.tresor + j.fiche["argent"] < r["prix"]:
		_lancer_raid(j.ident)
		return
	_raids.erase(j.ident)
	var tresor: int = mini(v.societe.tresor, r["prix"])
	v.societe.tresor -= tresor
	j.fiche["argent"] -= r["prix"] - tresor
	v.societe.noter(monde.ciel.jour, "Une troupe est repartie contre %d %s." % [r["prix"], DB.MONNAIE])
	monde.actions.salir(j)
	monde.actions.prevenir(j, "La troupe fait demi-tour avec tes %d %s. Jusqu'à la prochaine fois." % [r["prix"], DB.MONNAIE])


func _lancer_raid(ident: String) -> void:
	var r: Dictionary = _raids[ident]
	_raids.erase(ident)
	if r["ville"].societe.proprietaire == ident:
		r["ville"].mairie.assaut(r["faction"], r["n"])
