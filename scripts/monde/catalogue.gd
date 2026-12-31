class_name Catalogue
## Les modèles du catalogue de l'éditeur (packs CC0 et meubles déjà là), rangés par onglet et par filtre.
## Les données viennent de tools/catalogue_assets.py ; une carte retient la clé du modèle, jamais son nom.

const CHOSES := CatalogueDonnees.CHOSES
const ONGLETS := ["Intérieur", "Nourriture", "Rue", "Immeubles", "Industrie", "Transports", "Ruines", "Paysage", "Militaire"]
const LUEURS := {        # couleur, portée, force, vie
	"feu": [Color(1.0, 0.6, 0.25), 9.0, 1.8, "flamme"], "bougie": [Color(1.0, 0.62, 0.25), 4.0, 1.0, "flamme"], "chaud": [Color(1.0, 0.82, 0.55), 7.0, 1.5, ""],
	"rue": [Color(1.0, 0.84, 0.58), 18.0, 2.8, ""], "cristal": [Color(0.5, 0.7, 1.0), 8.0, 1.8, ""]}
# Ce qu'on fouille : [genre de butin, « Fouiller … »] ; le titre est le nom de la chose
const FOUILLES := {"cuisine": "les vivres", "vetements": "les vêtements", "chevet": "le meuble", "bureau": "les étagères et tiroirs", "soins": "la pharmacie", "atelier": "le matériel", "armes": "les armes",
	"caisses": "la caisse", "tonneau": "le tonneau", "coffre": "le coffre", "bidon": "le bidon", "poubelle": "la poubelle"}

static var _par_onglet := {}     # onglet -> {nom: modèle}
static var _filtres := {}        # onglet -> [filtres]


static func _lire() -> void:
	if not _par_onglet.is_empty():
		return
	for m: String in CHOSES:
		var c: Array = CHOSES[m]
		_par_onglet.get_or_add(c[1], {})[c[0]] = m
		var f: Array = _filtres.get_or_add(c[1], [])
		if not c[2] in f:
			f.append(c[2])


static func onglet(o: String) -> Dictionary:
	_lire()
	return _par_onglet.get(o, {})


static func filtres(o: String) -> Array:
	_lire()
	return _filtres.get(o, [])


static func filtre(modele: String) -> String:
	return CHOSES[modele][2] if CHOSES.has(modele) else ""


static func echelle(modele: String) -> float:
	return CHOSES[modele][3] if CHOSES.has(modele) else 1.0


## Ce qui suit une option « lettre: », ou "" ; options d'une lettre : voir `a`.
static func _apres(modele: String, lettre: String) -> String:
	if CHOSES.has(modele):
		var o: String = CHOSES[modele][4]
		var k := o.find(":")
		if k > 0 and lettre in o.left(k):
			return o.substr(k + 1)
	return ""


static func a(modele: String, lettre: String) -> bool:
	return CHOSES.has(modele) and lettre in (CHOSES[modele][4] as String).get_slice(":", 0)


static func fouillable(modele: String) -> bool:
	return a(modele, "f") or a(modele, "v")


## Fiche de fouille, comme dans Butin.DECORS.
static func butin(modele: String) -> Array:
	var g := _apres(modele, "f")
	return [g, FOUILLES[g], CHOSES[modele][0]] if g != "" else []


## Lumière d'une lampe ou d'un feu, placée en haut du modèle.
static func eclairer(n: Node3D, modele: String, ech: float) -> void:
	var g := _apres(modele, "e")
	if g == "":
		return
	var l: Array = LUEURS[g]
	var b := Modeles.maille(modele).get_aabb()
	var ou := Vector3(b.get_center().x, b.end.y * (0.35 if g == "feu" and b.size.x > 1.0 else 0.9), b.get_center().z + (b.size.z * 0.6 if g == "feu" and b.size.x > 1.0 else 0.0))
	n.add_child(Labo.lueur(l[0], l[1] * ech, ou * ech, l[2], l[3]))
