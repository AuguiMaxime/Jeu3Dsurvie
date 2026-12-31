class_name Butin
extends RefCounted
## Ce qu'on trouve en fouillant meubles, bidons, caisses de décor et épaves, selon la région.
## Les lignes se lisent [objet, minimum, maximum, poids].

## Chance qu'une fouille donne en plus quelque chose de la région (REGIONS), et chance de ne rien trouver.
const GENRES := {
	"cuisine": {"region": 0.12, "rien": 0.12, "nb": [1, 3], "table": [["pain", 1, 2, 5], ["legumes", 1, 4, 5], ["viande_cuite", 1, 2, 3], ["soupe", 1, 1, 2], ["baies", 2, 5, 3], ["gourde_vide", 1, 1, 2], ["eau_propre", 1, 1, 2], ["couteau", 1, 1, 2], ["poele", 1, 1, 2], ["molotov", 1, 1, 1], ["flageolets", 1, 2, 4]]},
	"vetements": {"region": 0.16, "rien": 0.18, "nb": [1, 2], "table": [["tissu", 1, 3, 7], ["cuir", 1, 2, 4], ["corde", 1, 1, 2], ["bandage", 1, 1, 3], ["manteau", 1, 1, 1], ["bonnet", 1, 1, 2], ["mitaines", 1, 1, 2], ["bottes_fourrees", 1, 1, 1], ["veste_cuir", 1, 1, 1], ["gants_cuir", 1, 1, 1], ["batte", 1, 1, 1], ["balle_pistolet", 3, 8, 2], ["poing_americain", 1, 1, 1]]},
	"chevet": {"region": 0.12, "rien": 0.25, "nb": [1, 1], "table": [["bandage", 1, 1, 4], ["antidote", 1, 1, 2], ["tissu", 1, 1, 3], ["leurre", 1, 1, 2], ["balle_pistolet", 4, 10, 3], ["pistolet", 1, 1, 1], ["couteau", 1, 1, 1]]},
	"bureau": {"region": 0.16, "rien": 0.2, "nb": [1, 2], "table": [["leurre", 1, 1, 3], ["tissu", 1, 1, 2], ["mecanisme", 1, 1, 3], ["corde", 1, 1, 2], ["balle_pistolet", 4, 10, 3], ["cartouche", 1, 4, 2], ["bandage", 1, 1, 2], ["revolver", 1, 1, 1], ["poudre", 1, 3, 2]]},
	"soins": {"region": 0.0, "rien": 0.08, "nb": [1, 3], "table": [["bandage", 1, 3, 7], ["antidote", 1, 2, 4], ["fleur", 1, 3, 3], ["tissu", 1, 2, 2], ["eau_propre", 1, 1, 1]]},
	"atelier": {"region": 0.18, "rien": 0.1, "nb": [1, 3], "table": [["ferraille", 2, 5, 7], ["planche", 2, 5, 4], ["corde", 1, 2, 3], ["lingot_fer", 1, 2, 3], ["mecanisme", 1, 2, 3], ["trousse_outils", 1, 1, 2], ["poudre", 1, 4, 2], ["hache_fer", 1, 1, 1], ["pioche_fer", 1, 1, 1], ["pied_de_biche", 1, 1, 1], ["masse", 1, 1, 1], ["tuyau", 1, 1, 1]]},
	"armes": {"region": 1.0, "rien": 0.0, "nb": [1, 2], "table": [["balle_pistolet", 6, 16, 4], ["balle_fusil", 5, 12, 3], ["cartouche", 3, 8, 4], ["fleche", 5, 10, 2], ["mecanisme", 1, 2, 2], ["grenade", 1, 1, 1]]},
	"bidon": {"region": 0.05, "rien": 0.22, "nb": [1, 2], "table": [["essence", 1, 1, 6], ["ferraille", 1, 3, 5], ["poudre", 1, 4, 3], ["eau_sale", 1, 1, 2], ["corde", 1, 1, 1], ["bombe_tuyau", 1, 1, 1]]},
	"tonneau": {"region": 0.06, "rien": 0.2, "nb": [1, 2], "table": [["legumes", 1, 4, 4], ["baies", 2, 5, 3], ["eau_propre", 1, 1, 3], ["viande_crue", 1, 2, 2], ["poudre", 1, 3, 2], ["fleche", 3, 6, 2], ["flageolets", 1, 2, 1]]},
	"caisses": {"region": 0.2, "rien": 0.12, "nb": [1, 3], "table": [["ferraille", 1, 4, 6], ["planche", 1, 4, 3], ["corde", 1, 2, 3], ["tissu", 1, 3, 4], ["pain", 1, 2, 2], ["cartouche", 1, 4, 2], ["balle_fusil", 3, 8, 1], ["essence", 1, 1, 2], ["molotov", 1, 2, 1], ["collier", 1, 1, 1], ["flageolets", 1, 3, 2]]},
	"poubelle": {"region": 0.04, "rien": 0.2, "nb": [1, 2], "table": [["ferraille", 1, 3, 7], ["tissu", 1, 2, 5], ["champignon", 1, 3, 2], ["gourde_vide", 1, 1, 2], ["tuyau", 1, 1, 1], ["batte", 1, 1, 1], ["corde", 1, 1, 2], ["flageolets", 1, 1, 1]]},
	# Coffres fermés à clé des maisons : jamais vides
	"coffre": {"region": 0.6, "rien": 0.0, "nb": [2, 4], "table": [["lingot_fer", 2, 5, 5], ["mecanisme", 1, 3, 5], ["balle_pistolet", 8, 18, 4], ["cartouche", 4, 10, 4], ["antidote", 1, 2, 4], ["bandage", 2, 4, 3], ["trousse_outils", 1, 1, 2], ["revolver", 1, 1, 2], ["pistolet", 1, 1, 2], ["armure", 1, 1, 1], ["grenade", 1, 2, 1], ["poudre", 3, 8, 2]]},
	# Épaves : en plus de l'essence et de la ferraille
	"voiture": {"region": 0.28, "rien": 0.25, "nb": [1, 2], "table": [["tissu", 1, 2, 4], ["corde", 1, 1, 2], ["bandage", 1, 2, 4], ["pain", 1, 1, 2], ["eau_propre", 1, 1, 2], ["pied_de_biche", 1, 1, 1], ["batte", 1, 1, 1], ["mecanisme", 1, 1, 2], ["manteau", 1, 1, 1], ["leurre", 1, 1, 1], ["flageolets", 1, 1, 2]]},
	"fourgon": {"region": 0.3, "rien": 0.1, "nb": [2, 3], "table": [["planche", 2, 6, 4], ["corde", 1, 3, 3], ["tissu", 2, 4, 3], ["lingot_fer", 1, 3, 3], ["pain", 1, 3, 2], ["mecanisme", 1, 2, 2], ["masse", 1, 1, 1], ["tronconneuse", 1, 1, 1], ["flageolets", 1, 4, 2]]},
	"camion": {"region": 0.35, "rien": 0.05, "nb": [2, 3], "table": [["ferraille", 3, 8, 5], ["lingot_fer", 2, 4, 4], ["planche", 4, 8, 3], ["essence", 1, 1, 4], ["cuir", 1, 4, 2], ["obus", 1, 1, 1], ["poudre", 2, 6, 2]]},
	"police": {"region": 0.2, "rien": 0.0, "nb": [2, 3], "table": [["balle_pistolet", 8, 18, 6], ["cartouche", 3, 8, 4], ["pistolet", 1, 1, 3], ["matraque_electrique", 1, 1, 3], ["fumigene", 1, 2, 3], ["fusil", 1, 1, 1], ["armure", 1, 1, 1], ["casque_fer", 1, 1, 1], ["bandage", 1, 2, 2]]},
}

## Chaque région a ses armes et ses trouvailles.
const REGIONS := {
	"foret": [["arc", 1, 1, 4], ["fleche", 5, 12, 4], ["fronde", 1, 1, 3], ["hache_fer", 1, 1, 3], ["couteau", 1, 1, 4], ["fusil_double", 1, 1, 2], ["arc_long", 1, 1, 1], ["tomahawk", 1, 2, 3], ["tronconneuse", 1, 1, 1], ["cuir", 1, 3, 3]],
	"neige": [["manteau", 1, 1, 4], ["arbalete", 1, 1, 3], ["carreau", 5, 12, 4], ["carabine", 1, 1, 2], ["balle_fusil", 5, 12, 3], ["hache_guerre", 1, 1, 1], ["pioche_fer", 1, 1, 3], ["cuir", 2, 4, 3], ["arbalete_poing", 1, 1, 2], ["epee", 1, 1, 1]],
	"desert": [["machette", 1, 1, 4], ["revolver", 1, 1, 3], ["balle_pistolet", 6, 14, 4], ["canon_scie", 1, 1, 3], ["cartouche", 3, 8, 3], ["sabre", 1, 1, 3], ["bombe_tuyau", 1, 2, 3], ["eau_propre", 1, 1, 4], ["mine", 1, 1, 1], ["couteau_lancer", 2, 5, 2]],
	"marais": [["fourche", 1, 1, 4], ["pelle", 1, 1, 4], ["molotov", 1, 3, 4], ["antidote", 1, 2, 4], ["javelot", 1, 3, 3], ["lance", 1, 1, 3], ["fusil_double", 1, 1, 2], ["fumigene", 1, 2, 2], ["lance_flammes", 1, 1, 1], ["champignon", 2, 5, 2]],
	"ruine": [["pistolet", 1, 1, 4], ["mitraillette", 1, 1, 3], ["balle_pistolet", 8, 20, 4], ["batte_barbelee", 1, 1, 3], ["matraque_electrique", 1, 1, 3], ["grenade", 1, 2, 3], ["katana", 1, 1, 1], ["fusil_assaut", 1, 1, 1], ["pistolet_silencieux", 1, 1, 1], ["fusil", 1, 1, 2], ["mecanisme", 1, 3, 3], ["fusil_precision", 1, 1, 1]],
}

## Ce qui se fouille dans une maison : [genre, « Fouiller … », titre].
const MEUBLES := {
	"cuisine": ["cuisine", "les placards", "Placards de cuisine"], "buffet": ["cuisine", "le buffet", "Buffet"], "comptoir": ["cuisine", "le comptoir", "Comptoir"], "caisses_nourriture": ["cuisine", "les cageots", "Cageots"], "sacs": ["cuisine", "les sacs", "Sacs de vivres"],
	"armoire": ["vetements", "l'armoire", "Armoire"], "commode": ["vetements", "la commode", "Commode"], "chevet": ["chevet", "la table de chevet", "Table de chevet"],
	"bureau": ["bureau", "le bureau", "Bureau"], "bibliotheque": ["bureau", "la bibliothèque", "Bibliothèque"], "etagere_chene": ["bureau", "l'étagère", "Étagère"], "autel": ["bureau", "l'autel", "Autel"],
	"etagere_acier": ["soins", "l'armoire à pharmacie", "Armoire à pharmacie"],
	"rayonnage": ["atelier", "le rayonnage", "Rayonnage"], "etagere_haute": ["atelier", "les étagères", "Étagères"], "etabli": ["atelier", "l'établi", "Établi"],
	"ratelier": ["armes", "le râtelier d'armes", "Râtelier d'armes"], "caisses": ["caisses", "les caisses", "Caisses"], "tonneaux": ["tonneau", "les tonneaux", "Tonneaux"], "coffre": ["coffre", "le coffre", "Coffre"],
}
## Ce qui se fouille dehors, par début de nom de modèle.
const DECORS := {
	"decor/barrel": ["bidon", "le bidon", "Bidon"], "props/barrel": ["bidon", "le bidon", "Bidon"], "ressources/fuel-": ["bidon", "les bidons", "Bidons"],
	"decor/crates": ["caisses", "les caisses", "Caisses"], "props/crate": ["caisses", "la caisse", "Caisse"], "ressources/containers-": ["caisses", "la caisse", "Caisse"], "ville/caisses": ["caisses", "les caisses", "Caisses"], "ville/tonneau": ["tonneau", "le tonneau", "Tonneau"],
	"rue/dumpster": ["poubelle", "la benne", "Benne à ordures"], "ressources/food-": ["cuisine", "les vivres", "Vivres"],
	"nature/tent-": ["vetements", "la tente", "Tente"],
}


static func decor(modele: String) -> Array:
	if modele.begins_with("packs/") or modele.begins_with("mobilier/"):
		return Catalogue.butin(modele)
	for debut: String in DECORS:
		if modele.begins_with(debut):
			return DECORS[debut]
	return []


static func _tirer(table: Array) -> Array:
	var total := 0
	for l: Array in table:
		total += l[3]
	var r := randi() % total
	for l: Array in table:
		r -= l[3]
		if r < 0:
			return [l[0], randi_range(l[1], l[2])]
	return []


## Quelque chose de la région ; une arme à feu ou un arc vient avec de quoi tirer un peu.
static func de_la_region(region: String) -> Array:
	var lot := _tirer(REGIONS.get(region, REGIONS["foret"]))
	var r := [lot]
	var fiche: Dictionary = DB.OBJETS[lot[0]]
	if fiche["type"] == "tir" and fiche.has("munition"):
		r.append([fiche["munition"], 1 if fiche["munition"] == "essence" else randi_range(4, 9)])
	return r


## Le contenu d'une fouille : [[objet, nombre], ...], parfois rien.
static func tirer(genre: String, region: String) -> Array:
	var g: Dictionary = GENRES[genre]
	var r := []
	if randf() >= g["rien"]:
		for k in randi_range(g["nb"][0], g["nb"][1]):
			r.append(_tirer(g["table"]))
	if randf() < g["region"]:
		r.append_array(de_la_region(region))
	return r


## Genre de butin d'une épave d'après son modèle.
static func epave(modele: String) -> String:
	if modele.begins_with("packs/"):
		var m := modele.get_file()
		return "police" if "police" in m else "fourgon" if m in ["van", "delivery", "ambulance"] else "camion" if m in ["firetruck", "garbage-truck", "delivery-flat", "truck", "truck-flat", "tractor", "tractor-shovel"] else "voiture"
	return {"props/police_car": "police", "props/van": "fourgon", "props/truck": "camion"}.get(modele, "voiture")
