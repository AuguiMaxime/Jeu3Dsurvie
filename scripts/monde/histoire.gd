class_name Histoire
extends RefCounted
## Les habitants du Refuge, et ce qu'ils disent selon l'avancée. Les phrases sont dans textes/ (voir Textes).

const HABITANTS := [
	# "quete" : ce personnage en donne une, donc un joueur peut le tuer (voir Regrets)
	{"role": "mado", "quete": {"genre": "principale", "titre": "les objectifs du Refuge"}, "nom": "Mado", "modele": "personnages/hooded_adventurer", "pos": Vector2(2.2, 3.6), "rot": 0.6},
	{"role": "ilyes", "nom": "Ilyès", "modele": "personnages/adventurer", "pos": Vector2(-5.0, -4.4), "rot": 0.4},
	{"role": "nour", "nom": "Nour", "modele": "personnages/hooded_adventurer", "pos": Vector2(11.0, -1.2), "rot": 3.6, "soigneur": "village"},
	{"role": "leonie", "nom": "Léonie", "modele": "personnages/hooded_adventurer", "pos": Vector2(-4.4, -13.6), "rot": 0.2, "rayon": "Fruits et légumes", "genre": "primeur", "etal": "PRIMEUR"},
	{"role": "gustave", "nom": "Gustave", "modele": "personnages/worker", "pos": Vector2(-10.6, -10.8), "rot": 0.8, "rayon": "Viandes", "genre": "boucher", "etal": "BOUCHERIE"},
	{"role": "honorine", "nom": "Honorine", "modele": "personnages/hooded_adventurer", "pos": Vector2(-8.0, 1.6), "rot": 1.2, "rayon": "À manger, à boire", "genre": "auberge"},
	{"role": "sacha", "nom": "Sacha", "modele": "personnages/adventurer", "pos": Vector2(-4.6, 2.4), "rot": 1.2, "diplomate": true},
]


static func dialogue(role: String, f: Dictionary) -> Array:
	match role:
		"mado":
			if f["quete"] == 0:
				return Textes.suite("Mado : premier réveil")
			if f["quete"] == _retour_mado():
				return Textes.suite("Mado : la Brute est morte")
			if f["quete"] >= DB.QUETES.size():
				return [Textes.hasard("Mado : tout est fini")]
			return [Textes.hasard("Mado : objectif en cours", {"objectif": DB.QUETES[f["quete"]]["titre"]})]
		"ilyes":
			return Textes.scene("Ilyès : discussions")
		"nour":
			return Textes.scene("Nour : discussions")
	return ["..."]


## Rang de la quête où l'on revient voir Mado.
static func _retour_mado() -> int:
	for i in range(1, DB.QUETES.size()):
		if DB.QUETES[i]["evt"] == "parler" and DB.QUETES[i]["cible"] == "mado":
			return i
	return -1

