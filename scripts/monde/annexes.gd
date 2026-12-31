class_name Annexes
extends Node
## Quêtes annexes et rencontres sur la route. L'hôte décide.
## - Bivouacs : des voyageurs y proposent un service contre des éclats (voir _proposer). Les services pris sont dans la fiche du joueur.
## - Rencontres : de temps en temps, quelqu'un appelle à l'aide près d'un joueur à pied. Vrai appel ou piège de pillards.

const PRESENCE := 160.0           # on n'installe les gens d'un bivouac que si un joueur approche
const MAX_SERVICES := 3
const REPOS := 24.0               # heures de jeu avant qu'un voyageur ait autre chose à demander
const ATTENTE := [420.0, 780.0]   # secondes réelles entre deux rencontres
const PREMIERE := [150.0, 300.0]
const ABANDON := 170.0            # au-delà, la rencontre est terminée
const REGION := {"foret": "libres", "neige": "givre", "desert": "sables", "marais": "vase"}
const CADEAUX := [["antidote", 2], ["bandage", 4], ["balle_pistolet", 20], ["cartouche", 8], ["balle_fusil", 12], ["mecanisme", 2], ["lingot_fer", 4], ["grenade", 2], ["trousse_outils", 1]]

const PLACE := {"infeste": "le village mort", "nid": "le nid", "repaire": "le repaire"}

var monde: Monde
var _presents := {}               # bivouac -> eid de ses gens
var _pret := {}                   # "joueur|bivouac" -> heure où il aura de nouveau quelque chose à dire
var _attente := {}                # joueur -> ce à quoi il doit répondre
var _objets := {}                 # joueur -> eid du sac où se trouve le souvenir
var _prochaine := {}              # joueur -> instant de la prochaine rencontre
var _rencontres: Array[Dictionary] = []


func _heure() -> float:
	return monde.elevage.heure()


## Appelé toutes les deux secondes.
func battement() -> void:
	if not monde.grand:
		return
	_tenir_bivouacs()
	for j in monde.entites.joueurs():
		_suivre_services(j)
		_provoquer(j)
	for r in _rencontres.duplicate():
		_suivre_rencontre(r)
	_renvoyer_pillards()
	for j in monde.entites.joueurs():
		var appel = null
		for r in _rencontres:
			if r["genre"] != "voyageur" and not r["fini"] and r["pos"].distance_to(j.global_position) < ABANDON:
				appel = r["pos"]
		if j.fiche.get("appel") != appel:
			j.fiche["appel"] = appel
			monde.actions.salir(j)


# ============================================================ Les bivouacs

func _tenir_bivouacs() -> void:
	for l: Dictionary in monde.gen.lieux:
		if l["type"] != "bivouac":
			continue
		var id: String = l["id"]
		if not _presents.has(id):
			if monde.joueur_proche(l["pos"], PRESENCE):
				_presents[id] = []
				for g: Dictionary in l["gens"]:
					var d := {"nom": g["nom"], "modele": g["modele"], "annexe": id}
					var p: Vector3 = g["pos"]
					p.y = monde.gen.hauteur(p.x, p.z)
					_presents[id].append(monde.entites.creer("pnj", d, p, g["rot"]).eid)
		elif not monde.joueur_proche(l["pos"], PRESENCE + 60.0):
			for eid: int in _presents[id]:
				monde.entites.retirer(eid)
			_presents.erase(id)


func _services(j: Joueur) -> Array:
	if not j.fiche.has("annexes"):
		j.fiche["annexes"] = []
	return j.fiche["annexes"]


## On parle à quelqu'un d'un bivouac.
func parler(j: Joueur, p: Pnj) -> void:
	var id: String = p.donnees["annexe"]
	var l := monde.lieu_par_id(id)
	if l.is_empty():
		return
	if p.nom != l["gens"][0]["nom"]:
		_rumeur(j, p.nom, id)
		return
	for q: Dictionary in _services(j):
		if q["donneur"] == id:
			if q["fini"]:
				_payer(j, q)
			else:
				_attente[j.ident] = {"genre": "rappel", "donneur": id}
				monde.actions.montrer_dialogue(j, p.nom, ["Alors ? " + q["rappel"]], ["J'y retourne", "J'abandonne"])
			return
	if _services(j).size() >= MAX_SERVICES:
		monde.actions.montrer_dialogue(j, p.nom, ["Tu as déjà promis trop de choses à trop de monde. Reviens quand tu en auras fini."])
		return
	if _heure() < _pret.get(j.ident + "|" + id, -1.0):
		monde.actions.montrer_dialogue(j, p.nom, ["Rien pour l'instant. Repose-toi près du feu et repasse demain."])
		return
	var att: Dictionary = _attente.get(j.ident, {})
	var q: Dictionary = att["service"] if att.get("genre", "") == "offre" and att["service"]["donneur"] == id else _proposer(j, l)
	if q.is_empty():
		monde.actions.montrer_dialogue(j, p.nom, ["La région est calme, pour une fois. Profites-en."])
		return
	_attente[j.ident] = {"genre": "offre", "service": q}
	monde.actions.montrer_dialogue(j, p.nom, q["texte"] + ["Je te donnerai %d %s, et un petit quelque chose en plus." % [q["gain"], DB.MONNAIE]], ["J'accepte", "Pas maintenant"])


## L'autre voyageur : il indique un endroit de temps en temps.
func _rumeur(j: Joueur, nom: String, bivouac: String) -> void:
	var cle := j.ident + "|" + bivouac + "|rumeur"
	if _heure() < _pret.get(cle, -1.0):
		monde.actions.montrer_dialogue(j, nom, ["Je t'ai dit tout ce que je savais. Fais attention à ceux qui appellent à l'aide au bord des routes : ils ne sont pas tous seuls."])
		return
	_pret[cle] = _heure() + REPOS
	_reveler(j, nom)


func _reveler(j: Joueur, nom: String) -> void:
	var reperes: Array = j.fiche.get("reperes", [])
	var l := _proche(j.global_position, ["infeste", "nid", "repaire", "isole", "village", "bivouac"], 200.0, func(x): return not x["id"] in reperes, 6)
	if l.is_empty():
		monde.actions.montrer_dialogue(j, nom, ["Je n'ai croisé personne depuis des jours."])
		return
	reperes.append(l["id"])
	j.fiche["reperes"] = reperes
	monde.actions.salir(j)
	var dit: String = {"infeste": "%s ? N'y va pas sans armes. Tous les habitants y sont encore, mais ils ne sont plus vivants.", "nid": "Il y a un trou qu'on appelle %s. Ça grouille, là-dessous. Et ce qu'ils ont amassé au fond n'a jamais été repris.",
		"repaire": "Des pillards se sont installés : %s. Leur chef garde un beau coffre.", "isole": "J'ai vu une maison vide en venant : %s. Je n'ai pas osé fouiller.",
		"village": "%s tient encore debout. Des gens bien, on peut y dormir.", "bivouac": "D'autres campent plus loin : %s. Ils cherchent toujours de l'aide."}[l["type"]]
	monde.actions.montrer_dialogue(j, nom, [dit % l["nom"], "Je te le note sur ta carte ({carte})." ])


## Un lieu au hasard parmi les plus proches qui conviennent.
func _proche(p: Vector3, types: Array, loin: float, accepte: Callable, parmi := 3) -> Dictionary:
	var l: Array = monde.gen.lieux.filter(func(x): return x["type"] in types and x["pos"].distance_to(p) > loin and accepte.call(x))
	if l.is_empty():
		return {}
	l.sort_custom(func(a, b): return a["pos"].distance_squared_to(p) < b["pos"].distance_squared_to(p))
	return l[randi() % mini(parmi, l.size())]


func _vivants(id: String) -> Dictionary:
	if not monde._camps.has(id):
		return {}
	return monde._camps[id]["vivants"]


func _combien(id: String) -> int:
	var n := 0
	for t: String in _vivants(id):
		n += _vivants(id)[t]
	return n


## Un service que ce voyageur peut demander maintenant. Vide s'il n'y a rien à faire autour.
func _proposer(j: Joueur, l: Dictionary) -> Dictionary:
	var pris := _services(j).map(func(x): return x["genre"])
	var cibles := _services(j).map(func(x): return x["cible"])
	var genres := ["nettoyer", "chef", "souvenir", "colis", "escorte"].filter(func(g): return g == "nettoyer" or not g in pris)
	genres.shuffle()
	var p: Vector3 = l["pos"]
	for genre: String in genres:
		var q := {"genre": genre, "donneur": l["id"], "nom": l["gens"][0]["nom"], "retour": p, "n": 0, "nb": 1, "fini": false}
		var c := {}
		match genre:
			"nettoyer":
				c = _proche(p, ["infeste", "nid"], 0.0, func(x): return not x["id"] in cibles and (not monde._camps.has(x["id"]) or _combien(x["id"]) >= 4))
				if not c.is_empty():
					q["nb"] = mini(8, _combien(c["id"])) if monde._camps.has(c["id"]) else 8
					q["titre"] = "Tuer les zombies : %s" % c["nom"]
					q["texte"] = ["Les morts de %s sortent la nuit et tournent autour de nos tentes." % c["nom"], "Va en abattre %d là-bas. Ça nous laissera respirer." % q["nb"]]
					q["rappel"] = "Il en reste trop du côté de %s." % c["nom"]
			"chef":
				c = _proche(p, ["repaire"], 0.0, func(x): return not monde._camps.has(x["id"]) or _vivants(x["id"]).get("chef_pillard", 0) > 0)
				if not c.is_empty():
					q["titre"] = "Abattre le chef : %s" % c["nom"]
					q["texte"] = ["Des pillards nous ont tout pris sur la route. Ils se terrent ici : %s." % c["nom"], "Sans leur chef, ils se disperseront. Fais-le tomber."]
					q["rappel"] = "Leur chef respire toujours, là-bas : %s." % c["nom"]
			"souvenir":
				c = _proche(p, ["isole", "infeste"], 120.0, func(x): return not x["id"] in cibles and _coin_souvenir(x) != Vector3.INF, 5)
				if not c.is_empty():
					q["titre"] = "Retrouver le souvenir : %s" % c["nom"]
					q["texte"] = ["On vivait ici, avant : %s. On est partis en courant." % c["nom"], "J'ai laissé un cadre, une photo de ma famille. Il doit traîner près d'une caisse. Tu me le rapporterais ?"]
					q["rappel"] = "Le cadre est resté là-bas : %s." % c["nom"]
			"colis":
				c = _proche(p, ["village", "ville"], 150.0, func(x): return _accueillant(j, x))
				if not c.is_empty():
					q["titre"] = "Livrer le colis : %s" % c["nom"]
					q["texte"] = ["J'ai promis ce colis aux gens de %s, mais ma cheville ne tiendra pas jusque-là." % c["nom"], "Porte-le pour moi. Ils te paieront à l'arrivée."]
					q["rappel"] = "On attend toujours ce colis à %s." % c["nom"]
			"escorte":
				c = _proche(p, ["village", "ville"], 150.0, func(x): return _accueillant(j, x))
				if not c.is_empty():
					q["titre"] = "Escorter jusqu'à %s" % c["nom"]
					q["texte"] = ["Quelqu'un ici doit rejoindre %s. Seul, c'est une condamnation à mort." % c["nom"], "Accompagne-le jusque là-bas, vivant. Il te paiera en arrivant."]
					q["rappel"] = "La route de %s n'est pas si longue." % c["nom"]
		if c.is_empty():
			continue
		q["cible"] = c["id"]
		q["court"] = c["nom"]
		q["ou"] = c["pos"]
		q["gain"] = int((70.0 + minf(c["pos"].distance_to(p), 1500.0) * 0.07 + {"nettoyer": 40, "chef": 110, "souvenir": 20, "colis": 0, "escorte": 60}[genre]) * randf_range(0.9, 1.2) / 5.0) * 5
		return q
	return {}


func _accueillant(j: Joueur, l: Dictionary) -> bool:
	var v: Ville = monde.villes.get(l["id"])
	return v != null and v.societe.proprietaire == "" and not monde.factions.hostile(j.ident, v.societe.faction)


## Réponse du joueur au bas d'un dialogue.
@rpc("any_peer", "call_local", "reliable")
func repondre(i: int) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	if j == null or not _attente.has(j.ident):
		return
	var a: Dictionary = _attente[j.ident]
	_attente.erase(j.ident)
	if a["genre"] == "geole" and not j.mort:
		monde.villes[a["ville"]].prison.repondre(j, a, i)
		return
	if j.mort or j.en_cage:
		return
	match a["genre"]:
		"bagne":
			monde.bagnes.repondre(j, a, i)
		"offre":
			if i == 0:
				_accepter(j, a["service"])
			else:
				_attente[j.ident] = a          # la même offre tient toujours
		"rappel":
			if i == 1:
				_abandonner(j, a["donneur"])
		"boite":
			monde.villes[a["ville"]].prison.repondre_boite(j, a["offres"], i)
		"infirmerie":
			monde.elevage.repondre(j, a, i)
		"blober":
			monde.blobage.repondre(j, a, i)
		"evenement":
			monde.evenements.repondre(j, a, i)
		"rescape", "embaucher":
			monde.recrues.repondre(j, a, i)


func _accepter(j: Joueur, q: Dictionary) -> void:
	if _services(j).size() >= MAX_SERVICES:
		return
	if q["genre"] == "colis" and Inventaire.place(j.fiche["inv"], "colis") < 1:
		monde.actions.prevenir(j, "Ton sac est plein : fais de la place pour le colis.")
		_attente[j.ident] = {"genre": "offre", "service": q}
		return
	q.erase("texte")
	_services(j).append(q)
	if q["genre"] == "colis":
		monde.actions.donner(j, "colis", 1)
	elif q["genre"] == "escorte":
		var s := monde.entites.creer("survivant", {"fiche": Societe.fiche_neuve(), "maitre": j.ident, "escorte": q["cible"]}, j.global_position + j.global_basis.x * 1.5 + Vector3.UP * 0.2, j.rotation.y) as Survivant
		monde.actions.prevenir(j, "%s te suit." % s.nom)
	monde.actions.salir(j)
	monde.actions.prevenir(j, "Service accepté. %s est marqué sur ta carte ({carte})." % q["court"])


func _abandonner(j: Joueur, donneur: String) -> void:
	for q: Dictionary in _services(j).duplicate():
		if q["donneur"] == donneur:
			_services(j).erase(q)
			_repos(j, donneur, REPOS * 0.5)
			_ranger(j, q)
	monde.actions.salir(j)


func _repos(j: Joueur, donneur: String, h: float) -> void:
	_pret[j.ident + "|" + donneur] = _heure() + h


## Reprend ce qui n'a plus de raison d'être : objet confié, sac posé, compagnon de route.
func _ranger(j: Joueur, q: Dictionary) -> void:
	match q["genre"]:
		"colis", "souvenir":
			Inventaire.retirer(j.fiche["inv"], q["genre"], 1)
			monde.actions.maj_main(j)
			if q["genre"] == "souvenir" and _objets.has(j.ident):
				if monde.entites.liste.has(_objets[j.ident]):
					monde.entites.retirer(_objets[j.ident])
				_objets.erase(j.ident)
		"escorte":
			var s := _protege(j, q)
			if s:
				monde.entites.retirer(s.eid)


func _payer(j: Joueur, q: Dictionary) -> void:
	_services(j).erase(q)
	_ranger(j, q)
	_repos(j, q["donneur"], REPOS)
	j.fiche["argent"] += q["gain"]
	var c: Array = CADEAUX.pick_random()
	monde.actions.donner(j, c[0], c[1])
	var p: Vector3 = q["retour"]
	var f: String = REGION.get(monde.gen.milieu_en(p.x, p.z), "")
	if f != "":
		monde.factions.changer(j.ident, f, 5)
	monde.actions.gagner(j, "resistance", 10.0)
	monde.actions.salir(j)
	if q.get("direct", false) and q["genre"] != "colis":
		monde.actions.prevenir(j, "Contrat rempli pour %s : +%d %s." % [q["nom"], q["gain"], DB.MONNAIE])
		return
	monde.actions.montrer_dialogue(j, q["nom"], [{"nettoyer": "On a dormi sans bruit de griffes sur la toile. Merci.", "chef": "Il est tombé ? Alors la route est à tout le monde, maintenant.", "souvenir": "C'est bien elle. Je croyais avoir oublié son visage.",
		"colis": "Colis bien arrivé.", "escorte": "Arrivée à bon port."}[q["genre"]], "Tiens, comme promis : %d %s." % [q["gain"], DB.MONNAIE]])


## Où en sont les services de ce joueur.
func _suivre_services(j: Joueur) -> void:
	for q: Dictionary in _services(j).duplicate():
		var avant := [q["n"], q["fini"], q["ou"]]
		var l := monde.lieu_par_id(q["cible"])
		if l.is_empty():
			_services(j).erase(q)
			monde.actions.salir(j)
			continue
		var pres := Vector2(l["pos"].x - j.global_position.x, l["pos"].z - j.global_position.z).length()
		match q["genre"]:
			"nettoyer":                  # vidé par d'autres : c'est fait aussi
				if q["n"] >= q["nb"] or (monde._camps.has(q["cible"]) and _combien(q["cible"]) == 0):
					q["fini"] = true
			"chef":
				if monde._camps.has(q["cible"]) and _vivants(q["cible"]).get("chef_pillard", 0) == 0:
					q["fini"] = true
			"souvenir":
				q["fini"] = Inventaire.compter(j.fiche["inv"], "souvenir") > 0
				if not q["fini"] and pres < l["rayon"] + 60.0 and not monde.entites.liste.has(_objets.get(j.ident, 0)):
					var p := _coin_souvenir(l)
					var cases := Inventaire.vide(8)
					Inventaire.ajouter(cases, "souvenir", 1)
					_objets[j.ident] = monde.entites.creer_sac(p, cases, "Affaires abandonnées").eid
			"colis":
				if pres < l["rayon"] + 4.0 and not j.mort:
					if Inventaire.compter(j.fiche["inv"], "colis") > 0:
						_payer(j, q)
						continue
			"escorte":
				var s := _protege(j, q)
				if s == null:                # congédié en chemin
					_perdre(j, q)
					continue
				if pres < l["rayon"] + 4.0 and s.global_position.distance_to(j.global_position) < 30.0:
					var v: Ville = monde.villes[q["cible"]]
					v.societe.en_route.append([v.societe.fait + 0.5, s.fiche])
					_payer(j, q)
					continue
		if q["fini"] and q.get("direct", false):         # demandé par un crieur : la prime est versée sur place
			_payer(j, q)
			continue
		q["ou"] = q["retour"] if q["fini"] else l["pos"]
		if avant != [q["n"], q["fini"], q["ou"]]:
			if q["fini"] and not avant[1]:
				monde.actions.prevenir(j, "C'est fait. Retourne voir %s pour ta récompense." % q["nom"])
			monde.actions.salir(j)


func _protege(j: Joueur, q: Dictionary) -> Survivant:
	for s: Survivant in monde.entites.de_genre("survivant"):
		if s.maitre == j.ident and not s.mort and s.donnees.get("escorte", "") == q["cible"]:
			return s
	return null


## À côté d'une caisse de ce lieu, dehors.
func _coin_souvenir(l: Dictionary) -> Vector3:
	for c: Dictionary in monde.gen.caisses:
		var p: Vector3 = c["pos"]
		if absf(p.x - l["pos"].x) > l["rayon"] or absf(p.z - l["pos"].z) > l["rayon"]:
			continue
		if absf(p.y - monde.gen.hauteur(p.x, p.z)) > 0.6:
			continue
		var devant: Vector3 = p + Vector3(sin(c.get("rot", 0.0)), 0, cos(c.get("rot", 0.0))) * 1.3
		return Vector3(devant.x, p.y + 0.1, devant.z)
	return Vector3.INF


## Un zombie ou un pillard vient de tomber sous les coups de ce joueur (ou de son animal).
func mort(e: Entite, _tueur: Joueur) -> void:
	var lieu: String = e.donnees.get("lieu", "")
	if lieu != "":
		for j in monde.entites.joueurs():       # à plusieurs, tout le monde avance
			if j.global_position.distance_to(e.global_position) < 150.0:
				for q: Dictionary in _services(j):
					if q["genre"] == "nettoyer" and q["cible"] == lieu and not q["fini"]:
						q["n"] = mini(q["n"] + 1, q["nb"])
						monde.actions.salir(j)


## Un survivant est mort : celui qu'on escortait, peut-être.
func perdu(s: Survivant) -> void:
	var j := monde.entites.joueur_par_id(s.maitre)
	if j == null or not s.donnees.has("escorte"):
		return
	for q: Dictionary in _services(j).duplicate():
		if q["genre"] == "escorte" and q["cible"] == s.donnees["escorte"]:
			_perdre(j, q)


func _perdre(j: Joueur, q: Dictionary) -> void:
	_services(j).erase(q)
	_repos(j, q["donneur"], REPOS)
	monde.actions.salir(j)
	monde.actions.prevenir(j, "Tu avais promis de l'emmener vivant. Service perdu.")


# ============================================================ Les rencontres

func bandit(p: Vector3, chef := false, d := {}) -> Bandit:
	d.merge({"faction": "pillards", "apparence": Apparence.hasard(), "taille": randf_range(1.84, 1.92) if chef else randf_range(1.66, 1.86), "chef": chef})
	if d.has("lieu"):
		d["poste"] = p
	return monde.entites.creer("bandit", d, p, randf() * TAU) as Bandit


func _provoquer(j: Joueur) -> void:
	if not _prochaine.has(j.ident):
		_prochaine[j.ident] = monde.temps_jeu + randf_range(PREMIERE[0], PREMIERE[1])
	if monde.temps_jeu < _prochaine[j.ident] or j.mort or j.en_cage or j.fiche.get("bagne", "") != "" or j.protege() or j.vehicule != null or monde.paysage.sous_roche(j.global_position):
		return
	if monde.zone_sure(j.global_position) or _rencontres.any(func(r): return r["pos"].distance_to(j.global_position) < 300.0):
		return
	var h := randf()
	if rencontrer(j, "piege" if h < 0.45 else ("vrai" if h < 0.8 else "voyageur")):
		_prochaine[j.ident] = monde.temps_jeu + randf_range(ATTENTE[0], ATTENTE[1])


## Prépare une rencontre à quelques dizaines de mètres de ce joueur. Faux s'il n'y a pas la place.
func rencontrer(j: Joueur, genre: String) -> bool:
	var p := monde._point_autour(j.global_position, 28.0, 40.0) if genre == "voyageur" else monde._point_autour(j.global_position, 50.0, 72.0)
	if p == Vector3.INF or monde.zone_sure(p) or not monde.gen._libre(p.x, p.z, 16.0) or absf(monde.gen.hauteur(p.x + 3.0, p.z) - monde.gen.hauteur(p.x - 3.0, p.z)) > 2.4:
		return false
	if monde.structures.pieces.values().any(func(s): return s["t"].origin.distance_to(p) < 45.0):
		return false
	var fiche := Societe.fiche_neuve()
	var s := monde.entites.creer("survivant", {"fiche": fiche, "besoin": "" if genre == "voyageur" else "aide", "rencontre": genre}, p, _vers(p, j.global_position)) as Survivant
	var r := {"genre": genre, "pos": p, "victime": s.eid, "ids": [], "surgi": false, "fini": false, "complice": randf() < 0.6}
	s.donnees["rencontre"] = genre
	match genre:
		"piege":
			for q in _cachettes(p, j.global_position, mini(3 + monde.ciel.jour / 5, 5)):
				r["ids"].append(bandit(q, false, {"cache": true}).eid)
		"vrai":
			for i in mini(3 + monde.ciel.jour / 4, 6):
				var q := p + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, 9.0)
				q.y = monde.gen.hauteur(q.x, q.z) + 0.2
				r["ids"].append(monde.entites.creer("zombie", {"type": monde._type_zombie(q), "rencontre": true}, q).eid)
	_rencontres.append(r)
	if genre == "voyageur":
		monde.entites.montrer_action(s, "salut")
		monde.actions.prevenir(j, "Un voyageur te fait signe.")
	else:
		monde.entites.crier(s, "appel")
		monde.actions.prevenir(j, "Quelqu'un appelle à l'aide, tout près...")
	return true


func _vers(de: Vector3, a: Vector3) -> float:
	return atan2(a.x - de.x, a.z - de.z)


## Derrière les arbres autour, du côté opposé à celui qui arrive ; accroupis dans l'herbe s'il n'y en a pas assez.
func _cachettes(c: Vector3, oeil: Vector3, n: int) -> Array[Vector3]:
	var r: Array[Vector3] = []
	var g := monde.gen
	var arbres: Array[Vector3] = []
	for i in g.nat_type.size():
		if g.nat_type[i] == "arbre" and absf(g.nat_pos[i].x - c.x) < 20.0 and absf(g.nat_pos[i].z - c.z) < 20.0:
			var d := g.nat_pos[i].distance_to(c)
			if d > 9.0 and d < 20.0:
				arbres.append(g.nat_pos[i])
	arbres.shuffle()
	for a in arbres:
		if r.size() < n:
			r.append(a + (a - oeil).slide(Vector3.UP).normalized() * 1.1)
	var loin := (c - oeil).slide(Vector3.UP).normalized()
	while r.size() < n:
		r.append(c + loin.rotated(Vector3.UP, randf_range(-1.7, 1.7)) * randf_range(13.0, 19.0))
	for i in r.size():
		r[i].y = g.hauteur(r[i].x, r[i].z) + 0.2
	return r


func _suivre_rencontre(r: Dictionary) -> void:
	r["ids"] = r["ids"].filter(func(i): return monde.entites.liste.has(i) and not monde.entites.liste[i].mort)
	var s = monde.entites.liste.get(r["victime"])
	if not monde.joueur_proche(r["pos"], ABANDON):
		for i: int in r["ids"]:
			monde.entites.retirer(i)
		if s is Survivant and s.maitre == "":
			monde.entites.retirer(s.eid)
		_rencontres.erase(r)
		return
	if r["genre"] == "piege" and not r["surgi"]:
		for j in monde.entites.joueurs():
			if not j.mort and not j.en_cage and not j.protege() and (j.global_position.distance_to(r["pos"]) < 7.0 or r["ids"].any(func(i): return monde.entites.liste[i].global_position.distance_to(j.global_position) < 4.0)):
				_refermer(r, j)
				return
		if r["ids"].any(func(i): return not monde.entites.liste[i].cache):         # l'un d'eux a été repéré et frappé
			var proies := monde.entites.joueurs().filter(func(j): return j.global_position.distance_to(r["pos"]) < ABANDON)
			if not proies.is_empty():
				_refermer(r, proies[0])


## Un pillard ne suit pas sa proie à l'autre bout de la carte : il s'en va quand elle est tombée, capturée ou loin.
func _renvoyer_pillards() -> void:
	for b: Bandit in monde.entites.de_genre("bandit"):
		if b.mort or b.proie == "":
			continue
		var j := monde.entites.joueur_par_id(b.proie)
		if j == null or j.mort or not b.hait(j) or b.global_position.distance_to(j.global_position) > 130.0:
			monde.entites.retirer(b.eid)


## Les pillards sortent de leur cachette.
func _refermer(r: Dictionary, j: Joueur) -> void:
	r["surgi"] = true
	var s = monde.entites.liste.get(r["victime"])
	var dit := "C'est un piège !"
	if s is Survivant and not s.mort:
		if r["complice"]:
			dit = "%s : « Désolé, c'est toi ou moi. »  C'est un piège !" % s.nom
			var p: Vector3 = s.global_position
			var d := {"apparence": s.fiche["apparence"], "taille": s.taille}
			monde.entites.retirer(s.eid)
			var b: Bandit = bandit(p, false, d)
			b.surgir(j.ident)
			r["ids"].append(b.eid)
			r["fini"] = true
		else:
			dit = "%s : « Fuis ! Ils se servent de moi ! »  C'est un piège !" % s.nom
	for i: int in r["ids"]:
		monde.entites.liste[i].surgir(j.ident)
	monde.entites.crier(j, "embuscade")
	monde.actions.prevenir(j, dit)
	monde.evenements.embuscade(j, r["ids"])


## Le joueur aborde quelqu'un d'une rencontre. Vrai si c'est réglé ici.
func aborder(j: Joueur, s: Survivant) -> bool:
	if s.maitre != "" or not s.donnees.has("rencontre"):
		return false
	var r := {}
	for x in _rencontres:
		if x["victime"] == s.eid:
			r = x
	if r.is_empty():
		s.besoin = ""
		return false
	if r["genre"] == "voyageur":
		if r["fini"]:
			monde.actions.montrer_dialogue(j, s.nom, ["Bonne route à toi."])
		else:
			r["fini"] = true
			_reveler(j, s.nom)
		return true
	if r["genre"] == "piege" and not r["surgi"]:
		_refermer(r, j)
		return true
	r["ids"] = r["ids"].filter(func(i): return monde.entites.liste.has(i) and not monde.entites.liste[i].mort)
	if r["ids"].any(func(i): return monde.entites.liste[i].global_position.distance_to(s.global_position) < 35.0):
		monde.actions.montrer_dialogue(j, s.nom, ["Ils sont encore là ! Débarrasse-moi d'eux, je t'en supplie !"])
		return true
	if not r["fini"]:
		r["fini"] = true
		s.besoin = ""
		monde.recrues.synchro(s)
		monde.actions.evenement(j, "aider", "", 1)
		monde.actions.gagner(j, "resistance", 8.0)
		var c: Array = CADEAUX.pick_random()
		monde.actions.donner(j, c[0], c[1])
		j.fiche["argent"] += randi_range(20, 50)
		monde.actions.salir(j)
	monde.recrues.remercier(j, s, ["Tu es venu pour de vrai. Personne ne vient jamais.", "Prends ça, c'est tout ce qui me reste."])
	return true


# ============================================================ Sauvegarde

func exporter() -> Dictionary:
	return {"pret": _pret.duplicate()}


func importer(d: Dictionary) -> void:
	_pret = d.get("pret", {}).duplicate()
