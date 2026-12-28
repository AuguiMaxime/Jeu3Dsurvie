class_name Boutiques
extends RefCounted
## Les commerces d'une ville : qui vend quoi, dans quel ordre ils ouvrent et à quoi ils ressemblent.
## Rien n'est sauvegardé ici : la liste se déduit du plan. Pour un nouveau métier : une ligne dans GENRES.

# titres : au masculin, au féminin. types et objets : ce qu'il vend et paie mieux que les autres. arrivage : ce qu'il a d'ordinaire en plus des réserves de la ville
const GENRES := {
	"primeur": {"nom": "Fruits et légumes", "enseigne": "PRIMEUR", "titres": ["primeur", "primeuse"], "toile": Color(0.28, 0.35, 0.20), "etal": ["ressources/food-crate-large-apples", "ressources/food-basket-a-berries"],
		"types": [], "objets": ["baies", "champignon", "fleur", "legumes", "mais", "citrouille", "ble", "pain", "graines_legumes", "graines_ble", "graines_mais", "graines_citrouille"],
		"arrivage": {"baies": 20, "champignon": 12, "mais": 12, "citrouille": 6, "fleur": 5, "graines_legumes": 5, "graines_ble": 5, "graines_mais": 4, "graines_citrouille": 3}},
	"boucher": {"nom": "Viandes", "enseigne": "BOUCHERIE", "titres": ["boucher", "bouchère"], "toile": Color(0.50, 0.17, 0.13), "etal": ["ressources/food-barrel-fish", "ressources/food-cheese"],
		"types": [], "objets": ["viande_crue", "viande_cuite", "lait"], "arrivage": {"viande_crue": 16, "viande_cuite": 12, "lait": 5}},
	"armes": {"nom": "Armes", "enseigne": "ARMURERIE", "titres": ["armurier", "armurière"], "toile": Color(0.20, 0.32, 0.36), "etal": ["ressources/parts-pile-small", "ressources/containers-crate-small-green"],
		"types": ["arme", "tir", "jet", "munition"], "objets": ["poudre", "mecanisme"], "arrivage": {"fleche": 40, "balle_pistolet": 36, "balle_fusil": 20, "cartouche": 14, "poudre": 8, "couteau_lancer": 6}},
	"cuir": {"nom": "Cuirs et vêtements", "enseigne": "TANNERIE", "titres": ["tanneur", "tanneuse"], "toile": Color(0.45, 0.28, 0.16), "etal": ["ressources/textiles-a", "ressources/textiles-b"],
		"types": ["equip"], "objets": ["cuir", "tissu", "corde", "fibre", "ramure", "collier"], "arrivage": {"cuir": 14, "tissu": 10, "corde": 8, "collier": 2}},
	"outils": {"nom": "Outils et matériaux", "enseigne": "QUINCAILLERIE", "titres": ["quincaillier", "quincaillière"], "toile": Color(0.52, 0.42, 0.20), "etal": ["ressources/containers-crate-small-grey", "ressources/parts-pile-small"],
		"types": ["outil"], "objets": ["bois", "branche", "pierre", "planche", "ferraille", "minerai_fer", "lingot_fer", "minerai_cuivre", "lingot_cuivre", "mecanisme", "pieces_moteur", "trousse_outils", "essence", "corde"],
		"arrivage": {"hache_fer": 1, "pioche_fer": 1, "torche": 4, "essence": 6, "trousse_outils": 2, "pieces_moteur": 2, "lingot_fer": 6}},
	"soins": {"nom": "Remèdes", "enseigne": "APOTHICAIRE", "titres": ["apothicaire", "apothicaire"], "toile": Color(0.33, 0.24, 0.35), "etal": ["ressources/containers-box-small", "ressources/textiles-c"],
		"types": [], "objets": ["bandage", "antidote", "fleur", "champignon", "eau_propre", "gourde_vide"], "arrivage": {"bandage": 8, "antidote": 4, "fleur": 8, "eau_propre": 4}},
	"blobs": {"nom": "Blobs", "enseigne": "BLOBS", "titres": ["marchand de blobs", "marchande de blobs"], "types": [], "objets": [], "arrivage": {}},
	"animaux": {"nom": "Animaux", "enseigne": "ANIMAUX", "titres": ["marchand d'animaux", "marchande d'animaux"], "types": [], "objets": ["collier"], "arrivage": {"collier": 3}},
	"auberge": {"nom": "À manger, à boire", "enseigne": "AUBERGE", "titres": ["aubergiste", "aubergiste"],
		"types": [], "objets": ["pain", "viande_cuite", "soupe", "eau_propre", "lait", "baies", "legumes", "flageolets", "biere", "gnole"], "arrivage": {"flageolets": 4, "pain": 10, "viande_cuite": 8, "soupe": 8, "eau_propre": 8, "lait": 4, "baies": 10}},
}
# Commerces d'une grande ville, du premier ouvert au dernier : si les marchands manquent, les derniers restent fermés
const VILLE := ["blobs", "primeur", "armes", "boucher", "cuir", "animaux", "outils", "soins"]
# Dans un village, après les blobs et le primeur, selon la région
const VILLAGE := {"libres": ["cuir", "outils", "armes"], "givre": ["boucher", "cuir", "soins"], "sables": ["armes", "outils", "cuir"], "vase": ["soins", "boucher", "outils"]}
const ETALS := ["outils", "primeur", "armes", "boucher", "cuir", "soins"]       # ceux qu'un joueur bâtit dans sa ville
# Armes que l'on trouve en vente : quelques-unes dans chaque ville, jamais les mêmes. Celles des boss n'y sont pas
const ARSENAL := ["poing_americain", "couteau", "poele", "tuyau", "batte", "batte_barbelee", "pied_de_biche", "pelle", "fourche", "matraque_electrique", "sabre", "rapiere", "katana", "masse", "hache_guerre", "espadon", "tronconneuse",
	"fronde", "arc_long", "arbalete_poing", "arbalete", "pistolet", "revolver", "canon_scie", "fusil_double", "fusil", "mitraillette", "carabine", "fusil_precision", "grenade", "molotov", "tomahawk", "javelot", "mine"]
const TENUES := {"givre": ["bonnet", "veste_matelassee", "mitaines", "pantalon_matelasse", "bottes_fourrees", "manteau"], "sables": ["casque_cuir", "gants_cuir", "bottes_cuir", "jambieres_cuir", "manteau"],
	"": ["casque_cuir", "veste_cuir", "gants_cuir", "jambieres_cuir", "bottes_cuir", "bonnet"]}
# Animaux à vendre : [espèce, chances]
const BETES := {"libres": [["chien", 4], ["cheval", 3], ["biche", 2], ["cerf", 2], ["renard", 2], ["sanglier", 1]], "givre": [["chien", 4], ["alpaga", 3], ["loup", 3], ["cheval", 2], ["ours_blanc", 1]],
	"sables": [["cheval", 4], ["ane", 4], ["chien", 2], ["puma", 2], ["tigre", 1]], "vase": [["vache", 4], ["taureau", 2], ["sanglier", 3], ["chien", 2], ["panthere", 1]]}
const PRIX_BETES := {"chien": 260, "loup": 420, "cerf": 300, "biche": 240, "renard": 180, "sanglier": 340, "puma": 620, "panthere": 700, "tigre": 1100, "ours": 1000, "ours_blanc": 1200, "cheval": 650, "ane": 320, "vache": 480, "taureau": 620, "alpaga": 380}

const COMPTOIR := Vector3(-1.25, 0.03, 0.55)     # où se tient le marchand de blobs, dans le repère de sa boutique
const DEVANT_PARC := Vector3(2.4, 0.03, 3.0)     # et celui des animaux, devant son enclos
const STALLES := [Vector3(-2.05, 0.05, -0.2), Vector3(0.0, 0.05, -0.2), Vector3(2.05, 0.05, -0.2)]
const PARC := Vector2(6.6, 4.6)


# ============================================================ Qui vend quoi

static func vend(genre: String, o: String) -> bool:
	return DB.OBJETS[o]["type"] in GENRES[genre]["types"] or o in GENRES[genre]["objets"]


## Ce qu'un commerce reçoit de lui-même. id : la ville, pour que deux armuriers n'aient pas les mêmes armes.
static func arrivage(genre: String, id: String, faction: String, grande: bool) -> Dictionary:
	var r: Dictionary = GENRES[genre]["arrivage"].duplicate()
	if genre == "armes":
		var a := RandomNumberGenerator.new()
		a.seed = hash([id, "arsenal"])
		var reste := ARSENAL.duplicate()
		for k in 14 if grande else 7:
			var o: String = reste.pop_at(a.randi() % reste.size())
			r[o] = 1 if DB.OBJETS[o]["pile"] == 1 else 3
	elif genre == "auberge" and (grande or id == "village" or hash([id, "alcool"]) % 2 == 0):       # un village sur deux ne sert pas d'alcool
		r.merge({"biere": 14, "gnole": 6})
	elif genre == "cuir":
		for o: String in TENUES.get(faction, TENUES[""]):
			r[o] = 2 if grande else 1
	return r


## Les commerces de cette ville : [{genre, pos, rot, etal}], dans l'ordre où ils ouvrent. etal : numéro sous la halle, ou -1.
static func pour(plan: PlanVille) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var suite := []
	if plan.modele == "ville":
		suite = VILLE
	elif plan.modele == "village":
		var rang := plan.id.right(1).to_int()        # les villages 1 et 2 de chaque région sont plus gros que les 3 et 4
		var local: Array = VILLAGE.get(plan.faction, VILLAGE["libres"])
		suite = ["blobs", "primeur"] + ([local[0], "animaux", local[1]] if rang == 1 else ([local[2], local[0]] if rang == 2 else [local[rang % 2]]))
	var k := 0
	for g: String in suite:
		if g == "blobs":
			r.append(_a_part(plan, g, plan.enclos, PI, COMPTOIR))
		elif g == "animaux":
			r.append(_a_part(plan, g, plan.parc, 0.0, DEVANT_PARC))
		else:
			r.append({"genre": g, "pos": plan.etals[k]["pos"], "rot": plan.etals[k]["rot"], "etal": k})
			k += 1
	if plan.modele != "fondee":
		k = plan.etals_origine()
	while k < plan.etals.size():
		r.append({"genre": ETALS[k % ETALS.size()], "pos": plan.etals[k]["pos"], "rot": plan.etals[k]["rot"], "etal": k})
		k += 1
	return r


static func _a_part(plan: PlanVille, genre: String, centre: Vector2, rot: float, place: Vector3) -> Dictionary:
	var q := Basis(Vector3.UP, rot) * place
	return {"genre": genre, "pos": centre + Vector2(q.x, q.z), "rot": rot, "etal": -1}


static func bete_neuve(faction: String) -> Dictionary:
	var urne := []
	for x: Array in BETES.get(faction, BETES["libres"]):
		for k in int(x[1]):
			urne.append(x[0])
	return {"type": urne.pick_random(), "nom": DB.NOMS_ANIMAUX.pick_random(), "niveau": [1, 1, 1, 2, 2, 3].pick_random(), "sexe": ["m", "f"].pick_random(), "race": randi() % 2}


static func valeur_bete(type: String, niveau: int, adulte := true) -> float:
	return PRIX_BETES.get(type, 300) * (1.0 + 0.12 * (niveau - 1)) * (1.0 if adulte else 0.5)


## Ce que dit celui qui tient ce commerce.
static func accueil(genre: String) -> String:
	return {
		"primeur": ["Cueilli ce matin. Enfin, hier. Enfin, ça se mange.", "Avec des légumes, on tient l'hiver. Sans légumes, on tient jusqu'à mardi."],
		"boucher": ["C'est du cerf. Si je te le dis, c'est que c'est du cerf.", "Tu chasses ? Je prends tout, tant que ça a quatre pattes."],
		"armes": ["Regarde avec les yeux. Les mains, c'est après avoir payé.", "Ce que tu ramasses sur les morts, je le reprends. Je ne demande jamais d'où ça vient."],
		"cuir": ["Touche-moi ce cuir. Une morsure là-dedans, et c'est le zombie qui pleure.", "Rapporte-moi des peaux, je te les paie mieux que les autres."],
		"outils": ["Un outil, ça se répare. Un doigt, non.", "Bois, fer, boulons : si ça traîne, je l'achète."],
		"soins": ["Mords dans quelque chose, ça va piquer. Ah, tu viens juste acheter ?", "Fleurs, champignons, bandages. Pour les miracles, c'est la chapelle."],
		"blobs": ["Docile, increvable, mange n'importe quoi. Il ne dit que blob, mais on s'habitue.", "Les cages, c'est pour les clients. Eux, ils ne pensent même pas à sortir.", "Regarde-moi ces petites bouches rondes. Celui-là blobe comme quatre."],
		"animaux": ["Ils sont doux. Presque tous. Pas celui-là.", "Un animal bien nourri, ça vaut trois gardes du corps."],
		"auberge": ["Assieds-toi, il reste de la soupe. Les lits sont à l'étage.", "Ici, on mange, on boit, on dort, et on ne parle pas de dehors.", "Tu as des choses à vendre ? Pose-les là, on verra."],
	}[genre].pick_random()


# ============================================================ Étals, boutique et enclos

## Où se tient chaque blob à vendre, dans le repère de la boutique : une cage chacun.
static func cages() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for k in 4:
		r.append(Vector3(-1.77 + k * 1.18, 0.44, -1.62))
	return r


static var _boutique: Maillage

## La boutique de blobs : trois murs, un toit de tôle, quatre cages au fond et un petit comptoir. Façade vers +Z.
static func boutique_blobs() -> Maillage:
	if _boutique:
		return _boutique
	var m := Maillage.new()
	m.dehors = 0.4
	var planches := ["planches", Color(0.86, 0.74, 0.60)]
	var fer := ["metal", Color(0.30, 0.31, 0.32)]
	m.boite(planches, Vector3(5.1, 0.06, 4.7), Vector3(0, 0.0, 0))
	m.boite(planches, Vector3(5.1, 2.7, 0.1), Vector3(0, 1.35, -2.3), Vector3.ZERO, true)
	for c in [-1, 1]:
		m.boite(planches, Vector3(0.1, 2.7, 2.7), Vector3(c * 2.5, 1.35, -0.95), Vector3.ZERO, true)
		m.boite(Meubles.BOIS_FONCE, Vector3(0.16, 3.0, 0.16), Vector3(c * 2.45, 1.5, 2.2), Vector3.ZERO, true)
		m.boite(Meubles.BOIS_FONCE, Vector3(0.12, 0.14, 4.9), Vector3(c * 2.5, 2.84, 0), Vector3(-0.09, 0, 0))
	# Toit en pente vers l'arrière
	var h1 := 3.2
	var h2 := 2.7
	m.polygone(["metal", Color(0.46, 0.30, 0.22)], [Vector3(-2.9, h1, 2.75), Vector3(2.9, h1, 2.75), Vector3(2.9, h2, -2.65), Vector3(-2.9, h2, -2.65)])
	m.polygone(planches, [Vector3(-2.9, h2 - 0.05, -2.65), Vector3(2.9, h2 - 0.05, -2.65), Vector3(2.9, h1 - 0.05, 2.75), Vector3(-2.9, h1 - 0.05, 2.75)])
	m.boite(Meubles.BOIS_FONCE, Vector3(5.8, 0.12, 0.08), Vector3(0, h1 - 0.02, 2.75))
	m.boites.append([Vector3(5.8, 0.15, 5.4), Transform3D(Basis(Vector3.RIGHT, -0.092), Vector3(0, 2.95, 0.05))])
	# Enseigne, avec une bouille de blob à chaque bout
	m.boite(Meubles.BOIS, Vector3(3.4, 0.62, 0.08), Vector3(0, 2.72, 2.34))
	for c in [-1, 1]:
		_bouille(m, Vector3(c * 1.38, 2.72, 2.39))
	# Cages
	m.boite(Meubles.BOIS_FONCE, Vector3(4.8, 0.34, 1.16), Vector3(0, 0.2, -1.64), Vector3.ZERO, true)
	m.boite(["terre_cuite", Color(0.62, 0.50, 0.22)], Vector3(4.7, 0.05, 1.06), Vector3(0, 0.39, -1.64))
	m.boite(fer, Vector3(4.8, 0.06, 1.16), Vector3(0, 1.92, -1.64))
	m.boites.append([Vector3(4.8, 0.1, 1.16), Transform3D(Basis(), Vector3(0, 1.95, -1.64))])
	m.boites.append([Vector3(4.8, 1.6, 0.06), Transform3D(Basis(), Vector3(0, 1.1, -1.08))])
	for k in 5:
		var x := -2.36 + k * 1.18
		m.boite(fer, Vector3(0.05, 1.55, 0.05), Vector3(x, 1.14, -1.08))
		m.boites.append([Vector3(0.05, 1.6, 1.1), Transform3D(Basis(), Vector3(x, 1.1, -1.64))])
		for i in 7:
			m.cylindre(fer, 0.014, 1.52, Vector3(x, 0.38, -2.1 + i * 0.155), false, 5)
		if k < 4:
			for i in 8:
				m.cylindre(fer, 0.016, 1.52, Vector3(x + 0.13 + i * 0.131, 0.38, -1.08), false, 5)
			m.boite(fer, Vector3(1.14, 0.04, 0.045), Vector3(x + 0.59, 1.15, -1.08))
			m.boite(["metal", Color(0.62, 0.48, 0.18)], Vector3(0.1, 0.13, 0.05), Vector3(x + 1.02, 1.12, -1.04))      # cadenas
	# Comptoir
	m.boite(Meubles.BOIS_FONCE, Vector3(1.5, 0.9, 0.42), Vector3(-1.62, 0.47, 1.3), Vector3.ZERO, true)
	m.boite(Meubles.BOIS, Vector3(1.66, 0.06, 0.58), Vector3(-1.62, 0.94, 1.3))
	m.boite(["uni", Color(0.35, 0.13, 0.10)], Vector3(0.34, 0.05, 0.26), Vector3(-1.9, 0.995, 1.32), Vector3(0, 0.25, 0))
	m.cylindre(["metal", Color(0.62, 0.48, 0.18)], 0.07, 0.03, Vector3(-1.3, 0.97, 1.28), false, 10)
	m.cylindre(["metal", Color(0.62, 0.48, 0.18)], 0.055, 0.06, Vector3(-1.12, 0.97, 1.36), false, 10)
	# Lanterne
	m.boite(fer, Vector3(0.02, 0.4, 0.02), Vector3(0.6, 2.75, 0.5))
	m.boite(["braise", Color(1.0, 0.72, 0.36)], Vector3(0.15, 0.2, 0.15), Vector3(0.6, 2.48, 0.5))
	# Écuelles et sac de graines
	for k in 2:
		m.cylindre(["metal", Color(0.50, 0.51, 0.52)], 0.13, 0.07, Vector3(2.1, 0.03, 0.3 - k * 0.4), false, 12, 0.17)
	_boutique = m
	return m


static func _bouille(m: Maillage, p: Vector3) -> void:
	for q: Array in [[0.21, Vector3(0, 0, 0), Color(0.40, 0.27, 0.53)], [0.085, Vector3(0, 0.07, 0.012), Color(0.93, 0.92, 0.86)], [0.036, Vector3(0, 0.07, 0.022), Color(0.08, 0.05, 0.08)], [0.05, Vector3(0, -0.09, 0.012), Color(0.10, 0.02, 0.05)]]:
		var pts := []
		for k in 16:
			var a := k * TAU / 16
			pts.append(p + q[1] + Vector3(cos(a), sin(a) * (1.15 if q[0] > 0.2 else 1.0), 0) * q[0])
		m.polygone(["uni", q[2]], pts)


## L'enclos des animaux à vendre, un abri au fond. Façade vers +Z.
static func parc(m: Maillage, t: Transform3D) -> void:
	var bois := Meubles.BOIS_FONCE
	var x := PARC.x / 2
	var z := PARC.y / 2
	for c in [-1, 1]:
		for k in 4:
			m.boite(bois, Vector3(0.13, 1.3, 0.13), Vector3(c * x, 0.65, lerpf(-z, z, k / 3.0)), Vector3.ZERO, false, t)
			m.boite(bois, Vector3(0.13, 1.3, 0.13), Vector3(lerpf(-x, x, k / 3.0), 0.65, c * z), Vector3.ZERO, false, t)
		for y in [0.45, 0.8, 1.15]:
			m.boite(Meubles.BOIS, Vector3(0.06, 0.12, PARC.y), Vector3(c * x, y, 0), Vector3.ZERO, false, t)
			m.boite(Meubles.BOIS, Vector3(PARC.x, 0.12, 0.06), Vector3(0, y, c * z), Vector3.ZERO, false, t)
		m.boites.append([Vector3(0.2, 1.4, PARC.y), t * Transform3D(Basis(), Vector3(c * x, 0.7, 0))])
		m.boites.append([Vector3(PARC.x, 1.4, 0.2), t * Transform3D(Basis(), Vector3(0, 0.7, c * z))])
		m.boite(bois, Vector3(0.14, 2.5, 0.14), Vector3(c * x, 1.25, -z), Vector3.ZERO, false, t)
		m.boite(bois, Vector3(0.14, 2.8, 0.14), Vector3(c * x, 1.4, -0.5), Vector3.ZERO, false, t)
	m.polygone(["planches", Color(0.72, 0.58, 0.46)], [t * Vector3(-x - 0.3, 2.85, -0.2), t * Vector3(x + 0.3, 2.85, -0.2), t * Vector3(x + 0.3, 2.45, -z - 0.3), t * Vector3(-x - 0.3, 2.45, -z - 0.3)])
	m.polygone(["planches", Color(0.60, 0.48, 0.38)], [t * Vector3(-x - 0.3, 2.42, -z - 0.3), t * Vector3(x + 0.3, 2.42, -z - 0.3), t * Vector3(x + 0.3, 2.82, -0.2), t * Vector3(-x - 0.3, 2.82, -0.2)])
	# Paille, auge et séparations
	for k in 5:
		m.boite(["terre_cuite", Color(0.62, 0.50, 0.22)], Vector3(1.3, 0.03, 1.0), Vector3(-2.4 + k * 1.2, 0.03 + k * 0.002, -0.9 + (k % 2) * 0.7), Vector3(0, k * 0.7, 0), false, t)
	m.boite(Meubles.BOIS, Vector3(2.2, 0.35, 0.4), Vector3(0, 0.3, z - 0.4), Vector3.ZERO, false, t)
	m.boite(["uni", Color(0.16, 0.27, 0.28)], Vector3(2.0, 0.02, 0.28), Vector3(0, 0.48, z - 0.4), Vector3.ZERO, false, t)
	m.boite(Meubles.BOIS, Vector3(2.2, 0.5, 0.07), Vector3(-1.6, 1.62, z + 0.02), Vector3.ZERO, false, t)
	for c in [-1, 1]:
		m.boite(bois, Vector3(0.09, 1.9, 0.09), Vector3(-1.6 + c * 1.0, 0.95, z), Vector3.ZERO, false, t)


## La boutique de blobs, une fois posée : son nom devant et derrière, et de quoi voir dans les cages.
static func eclairer_boutique(parent: Node3D, t: Transform3D) -> void:
	ecrire(parent, "BLOBS", t * Transform3D(Basis(), Vector3(0, 2.72, 2.39)), 0.005)
	ecrire(parent, "BLOBS", t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.7, -2.37)), 0.008)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.66)
	l.light_energy = 1.5
	l.omni_range = 5.5
	l.distance_fade_enabled = true
	l.distance_fade_begin = 25.0
	l.distance_fade_length = 10.0
	parent.add_child(l)
	l.position = t * Vector3(0, 2.2, 0.3)


## Écrit le nom d'un commerce sur son panneau. t : le milieu de l'écriteau, face vers +Z.
static func ecrire(parent: Node3D, texte: String, t: Transform3D, taille := 0.0035) -> void:
	var n := Label3D.new()
	n.text = texte
	n.font = Style.police(700, true)
	n.font_size = 80
	n.pixel_size = taille
	n.modulate = Color(0.95, 0.88, 0.70)
	n.outline_size = 14
	n.outline_modulate = Color(0.10, 0.07, 0.05)
	n.visibility_range_end = 45.0
	parent.add_child(n)
	n.transform = t
