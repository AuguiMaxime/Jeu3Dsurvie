class_name Apparence
extends RefCounted
## Apparence d'un survivant : un petit dictionnaire de numéros, envoyé en coop et sauvegardé.
## Le squelette et les animations restent ceux de « adventurer » : on n'échange que les maillages.
## Ces listes sont lues par numéro dans les sauvegardes : ajouter à la fin, ne jamais réordonner.

const MODELE := "personnages/adventurer"
const PIECES := "res://assets/models/personnages/pieces/"

const VISAGES := ["Homme", "Femme", "Homme mûr"]
const COIFFURES := [["Rasé", ""], ["Mèches", "cheveux_meches"], ["En arrière", "cheveux_arriere"], ["Carré", "cheveux_carre"],
	["Queue de cheval", "cheveux_queue"], ["Chignon", "cheveux_chignon"], ["Crête", "cheveux_crete"], ["Capuche", "capuche"]]
const BARBES := [["Aucune", ""], ["Moustache", "barbe_moustache"], ["Bouc", "barbe_bouc"], ["Courte", "barbe_courte"], ["Fournie", "barbe_fournie"]]
# Haut : [nom, corps, matériaux de la couleur choisie, matériaux assombris]
const HAUTS := [["T-shirt", 1, ["Green"], ["LightGreen"]], ["Manches longues", 1, ["Green", "Bras"], ["LightGreen"]],
	["Cuir et épaulière", 2, ["Black"], []]]
# Bas et chaussures : [nom, modèle, maillage, matériaux de la couleur choisie, matériaux assombris]
const BAS := [["Pantalon", "adventurer", "Adventurer_Legs", ["Brown"], ["Brown2"]],
	["Bouffant et bottes hautes", "hooded_adventurer", "Medieval_Legs", ["Black"], []]]
const CHAUSSURES := [["Chaussures", "adventurer", "Adventurer_Feet", ["Black"], ["Grey"]],
	["Bottes", "hooded_adventurer", "Medieval_Feet", ["LightBrown"], ["DarkBrown"]]]
const GANTS := ["Mains nues", "Gants"]
const SACS := ["Sans sac", "Sac à dos"]

const PEAUX := [Color("f3d0b3"), Color("e3b18c"), Color("cf9468"), Color("b07a4f"), Color("8d5a38"), Color("6d4329"), Color("4d2e1e"), Color("35211a")]
const POILS := [Color("17120f"), Color("38231a"), Color("5b3820"), Color("85552c"), Color("b98a4a"), Color("dcc07e"), Color("93391c"), Color("77736d"),
	Color("d6d3cb"), Color("2f5d8c"), Color("3f7d4c"), Color("a03463")]
const HABITS := [Color("23251f"), Color("4a4f34"), Color("6b6a45"), Color("5a4430"), Color("8a6a47"), Color("77302a"), Color("a5602a"), Color("a88d3c"),
	Color("2c4a5e"), Color("47667a"), Color("4b3a55"), Color("6f6f6b"), Color("b3ac9b")]

const TAILLE_MIN := 0.94
const TAILLE_MAX := 1.06
const CARRURE_MIN := 0.92
const CARRURE_MAX := 1.1

const DEFAUT := {"visage": 0, "coiffure": 1, "barbe": 3, "haut": 0, "bas": 0, "chaussures": 0, "gants": 0, "sac": 1,
	"peau": 2, "cheveux": 1, "c_haut": 1, "c_bas": 3, "c_chaussures": 0, "taille": 1.0, "carrure": 1.0}
const FEMME := {"visage": 1, "coiffure": 3, "barbe": 0, "haut": 2, "bas": 0, "chaussures": 1, "gants": 0, "sac": 1,
	"peau": 1, "cheveux": 2, "c_haut": 8, "c_bas": 0, "c_chaussures": 3, "taille": 0.97, "carrure": 1.0}

static var _maillages := {}


## Nombre de choix possibles pour chaque réglage numéroté.
static func choix(cle: String) -> int:
	match cle:
		"visage": return VISAGES.size()
		"coiffure": return COIFFURES.size()
		"barbe": return BARBES.size()
		"haut": return HAUTS.size()
		"bas": return BAS.size()
		"chaussures": return CHAUSSURES.size()
		"gants": return GANTS.size()
		"sac": return SACS.size()
		"peau": return PEAUX.size()
		"cheveux": return POILS.size()
	return HABITS.size()


## Rend une apparence sûre : elle peut venir d'un autre joueur ou d'une vieille sauvegarde.
static func nettoyer(a: Variant) -> Dictionary:
	var r := DEFAUT.duplicate()
	if not a is Dictionary:
		return r
	for cle: String in DEFAUT:
		var v: Variant = a.get(cle)
		if DEFAUT[cle] is int:
			if v is int and v >= 0 and v < choix(cle):
				r[cle] = v
		elif (v is float or v is int) and is_finite(v):
			r[cle] = clampf(v, TAILLE_MIN if cle == "taille" else CARRURE_MIN, TAILLE_MAX if cle == "taille" else CARRURE_MAX)
	return r


static func hasard() -> Dictionary:
	var r := {}
	for cle: String in DEFAUT:
		if DEFAUT[cle] is int:
			r[cle] = randi() % choix(cle)
	r["taille"] = snappedf(randf_range(TAILLE_MIN, TAILLE_MAX), 0.01)
	r["carrure"] = snappedf(randf_range(CARRURE_MIN, CARRURE_MAX), 0.01)
	if r["visage"] == 1:
		r["barbe"] = 0
	if randf() < 0.75:
		r["cheveux"] = randi() % 9       # couleurs naturelles le plus souvent
	return r


## Habille le modèle déjà chargé. Peut être rappelé pour changer d'apparence.
## tenue : pièces portées par-dessus, {emplacement: objet} (voir Tenue).
static func habiller(modele: Node3D, voulue: Dictionary, tenue := {}) -> void:
	var a := Tenue.dessous(nettoyer(voulue), tenue)
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	for n in sq.get_children():
		if n is MeshInstance3D or n.name == &"Tete":
			sq.remove_child(n)
			n.queue_free()
	if not modele.has_meta("echelle"):
		modele.set_meta("echelle", modele.scale)
	var e: float = a["taille"]
	modele.scale = modele.get_meta("echelle") * Vector3(e * a["carrure"], e, e * a["carrure"])
	var peau: Color = PEAUX[a["peau"]]
	var poil: Color = POILS[a["cheveux"]]
	# Corps et vêtements
	var haut: Array = HAUTS[a["haut"]]
	var c_haut: Color = HABITS[a["c_haut"]]
	var couleurs := _nuances(haut[2], haut[3], c_haut)
	couleurs["Skin"] = peau
	couleurs.get_or_add("Bras", peau)
	couleurs["Mains"] = HABITS[a["c_chaussures"]].darkened(0.1) if a["gants"] == 1 else peau
	_poser(sq, _piece_animee("corps_%d" % haut[1]), couleurs)
	var bas: Array = BAS[a["bas"]]
	_poser(sq, _du_modele(bas[1], bas[2]), _nuances(bas[3], bas[4], HABITS[a["c_bas"]]))
	# Le pantalon bouffant s'arrête au genou : il lui faut les bottes hautes
	var pied: Array = CHAUSSURES[1 if a["bas"] == 1 else a["chaussures"]]
	if not tenue.has("pieds"):
		_poser(sq, _du_modele(pied[1], pied[2]), _nuances(pied[3], pied[4], HABITS[a["c_chaussures"]]))
	if a["sac"] == 1:
		_poser(sq, _du_modele("adventurer", "Backpack"), {})
	Tenue.poser(sq, tenue)
	# Visage, cheveux et barbe
	var i: int = a["visage"] + 1
	var sourcils := poil.darkened(0.35)
	_poser(sq, _piece_animee("visage_%d" % i), {"Skin": peau, "Eyebrows": sourcils, "Eye": Color(0.07, 0.05, 0.04), "Brown": sourcils.darkened(0.3)})
	if i == 2:
		_poser(sq, _piece_animee("crane_2"), {"Skin": peau})
	var tete := BoneAttachment3D.new()
	tete.name = "Tete"
	sq.add_child(tete)
	tete.bone_name = "Head"
	if i == 3:
		_coller(tete, "sourcils_3", sourcils)
	if BARBES[a["barbe"]][1] != "":
		_coller(tete, BARBES[a["barbe"]][1], poil)
	var coiffure: String = COIFFURES[a["coiffure"]][1]
	var casque: String = tenue.get("tete", "")
	if coiffure == "capuche":
		_coller(tete, coiffure, HABITS[a["c_haut"]].darkened(0.15), true)
		_coller(tete, "cheveux_carre", poil)
	elif coiffure != "":
		_coller(tete, coiffure, poil, false, casque)


static func _nuances(claires: Array, sombres: Array, c: Color) -> Dictionary:
	var r := {}
	for m: String in claires:
		r[m] = c
	for m: String in sombres:
		r[m] = c.darkened(0.3)
	return r


static func _piece_animee(nom: String) -> Array:
	return [load(PIECES + nom + ".res"), load(PIECES + nom + "_peau.res")]


static func _du_modele(modele: String, maillage: String) -> Array:
	var cle := modele + "/" + maillage
	if not _maillages.has(cle):
		var s := Modeles.scene("personnages/" + modele)
		var mi: MeshInstance3D = s.find_child(maillage, true, false)
		_maillages[cle] = [mi.mesh, mi.skin]
		s.free()
	return _maillages[cle]


static func _poser(sq: Skeleton3D, piece: Array, couleurs: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = piece[0]
	mi.skin = piece[1]
	for s in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(s)
		var nom: String = mat.resource_name if mat else (mi.mesh as ArrayMesh).surface_get_name(s)
		if couleurs.has(nom):
			mi.set_surface_override_material(s, Modeles.materiau(couleurs[nom]))
	sq.add_child(mi)
	mi.skeleton = NodePath("..")


## Pièce rigide, en mètres dans le repère de la tête. L'os garde l'échelle du modèle : 1 unité = 100 m.
static func _coller(tete: BoneAttachment3D, piece: String, c: Color, deux_faces := false, casque := "") -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load(PIECES + piece + ".res")
	if casque != "":
		mi.mesh = Tenue.couper_cheveux(mi.mesh, casque)
	mi.material_override = Modeles.materiau(c)
	if deux_faces:
		var m: StandardMaterial3D = mi.material_override.duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
	mi.scale = Vector3.ONE * 0.01
	tete.add_child(mi)
