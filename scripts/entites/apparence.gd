class_name Apparence
extends RefCounted
## Apparence d'un survivant : un petit dictionnaire de numéros, envoyé en coop et sauvegardé.
## Le squelette et les animations restent ceux de « adventurer » : on n'échange que les maillages.
## Ces listes sont lues par numéro dans les sauvegardes : ajouter à la fin, ne jamais réordonner.

const MODELE := "personnages/adventurer"
const PIECES := "res://assets/models/humains/"

# Chaque visage a sa silhouette ; les morceaux portent sa lettre (voir tools/personnages_realistes.py)
const FORMES := ["h", "f", "m"]
enum {PEAU, TISSU, CUIR, POIL, YEUX}
const VISAGES := ["Homme", "Femme", "Homme mûr"]
const COIFFURES := [["Rasé", ""], ["Mèches", "cheveux_meches", "short02"], ["En arrière", "cheveux_arriere", "short04"], ["Carré", "cheveux_carre", "bob02"],
	["Queue de cheval", "cheveux_queue", "ponytail01"], ["Chignon", "cheveux_chignon", "rehmanpolanski_hair_bun_brown"], ["Crête", "cheveux_crete", "short01"], ["Capuche", "capuche"]]
const BARBES := [["Aucune", ""], ["Moustache", "barbe_moustache"], ["Bouc", "barbe_bouc"], ["Courte", "barbe_courte"], ["Fournie", "barbe_fournie"]]
# Haut : [nom, texture pour un homme, pour une femme, matière]
const HAUTS := [["T-shirt", "male_casualsuit04", "female_casualsuit01", TISSU], ["Chemise", "male_casualsuit03", "male_casualsuit03", TISSU],
	["Blouson sans manches", "male_casualsuit05", "male_casualsuit05", CUIR]]
const BAS := [["Pantalon"], ["Bouffant et bottes hautes"]]
const CHAUSSURES := [["Chaussures", "shoes02"], ["Bottes", "shoes03"]]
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

static var _matieres := {}
static var _dos := []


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


## Toujours la même pour une même graine.
static func hasard(graine := -1) -> Dictionary:
	var alea := RandomNumberGenerator.new()
	if graine >= 0:
		alea.seed = graine
	var r := {}
	for cle: String in DEFAUT:
		if DEFAUT[cle] is int:
			r[cle] = alea.randi() % choix(cle)
	r["taille"] = snappedf(alea.randf_range(TAILLE_MIN, TAILLE_MAX), 0.01)
	r["carrure"] = snappedf(alea.randf_range(CARRURE_MIN, CARRURE_MAX), 0.01)
	if r["visage"] == 1:
		r["barbe"] = 0
	if alea.randf() < 0.75:
		r["cheveux"] = alea.randi() % 9       # couleurs naturelles le plus souvent
	return r


## Habille le modèle déjà chargé. Peut être rappelé pour changer d'apparence.
## tenue : pièces portées par-dessus, {emplacement: objet} (voir Tenue).
static func habiller(modele: Node3D, voulue: Dictionary, tenue := {}) -> void:
	var a := Tenue.dessous(nettoyer(voulue), tenue)
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	for n in sq.get_children():
		if n is MeshInstance3D:
			sq.remove_child(n)
			n.queue_free()
	if not modele.has_meta("echelle"):
		modele.set_meta("echelle", modele.scale)
	var e: float = a["taille"]
	modele.scale = modele.get_meta("echelle") * Vector3(e * a["carrure"], e, e * a["carrure"])
	var f: String = FORMES[a["visage"]]
	Corps.allonger(sq, attaches(f).get_meta("longueurs"))
	var peau: Color = PEAUX[a["peau"]]
	var poil: Color = POILS[a["cheveux"]]
	# Corps et vêtements
	var nu := matiere("peau_" + f, peau, PEAU)
	_poser(sq, f, "tete", nu)
	_poser(sq, f, "corps_%d" % a["haut"], nu)
	_poser(sq, f, "mains", matiere("peau_" + f, HABITS[a["c_chaussures"]].darkened(0.1), CUIR) if a["gants"] == 1 else nu)
	var haut: Array = HAUTS[a["haut"]]
	_poser(sq, f, "haut_%d" % a["haut"], matiere(haut[2 if f == "f" else 1], HABITS[a["c_haut"]], haut[3]))
	_poser(sq, f, "bas_%d" % a["bas"], matiere(HAUTS[0][2 if f == "f" else 1], HABITS[a["c_bas"]], TISSU))
	# Le pantalon bouffant se glisse dans des bottes
	var pied: int = 1 if a["bas"] == 1 else a["chaussures"]
	if not tenue.has("pieds"):
		_poser(sq, f, "pieds_%d" % pied, matiere(CHAUSSURES[pied][1], HABITS[a["c_chaussures"]], CUIR))
	if a["sac"] == 1:
		_sac(sq)
	Tenue.poser(sq, tenue, f)
	# Visage, cheveux et barbe
	_poser(sq, f, "yeux", matiere("yeux", Color.WHITE, YEUX))
	_poser(sq, f, "sourcils", matiere("sourcils", poil.darkened(0.35), POIL))
	var barbe: String = BARBES[a["barbe"]][1]
	if barbe != "":
		_poser(sq, f, barbe, matiere(barbe, poil, POIL))
	var coiffure: Array = COIFFURES[a["coiffure"]]
	if coiffure[1] == "capuche":
		_poser(sq, f, "capuche", matiere(haut[2 if f == "f" else 1], HABITS[a["c_haut"]].darkened(0.15), TISSU))
	elif coiffure[1] != "":
		_poser(sq, f, coiffure[1], matiere(coiffure[2], poil, POIL), tenue.get("tete", ""))


## Les attaches aux os d'une silhouette, communes à tous ses morceaux.
static func attaches(f: String) -> Skin:
	return load("%s%s_attaches.res" % [PIECES, f])


static func matiere(dessin: String, couleur: Color, sorte: int) -> ShaderMaterial:
	var cle := "%s/%s/%d" % [dessin, couleur.to_html(), sorte]
	if not _matieres.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/humain.gdshader")
		m.set_shader_parameter("dessin", load(PIECES + dessin + ".webp"))
		if sorte < POIL:
			m.set_shader_parameter("relief", load(PIECES + dessin + "_n.webp"))
		m.set_shader_parameter("couleur", couleur)
		m.set_shader_parameter("matiere", sorte)
		_matieres[cle] = m
	return _matieres[cle]


static func _poser(sq: Skeleton3D, f: String, morceau: String, m: Material, casque := "") -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load("%s%s_%s.res" % [PIECES, f, morceau])
	if casque != "":
		mi.mesh = Tenue.couper_cheveux(mi.mesh, casque, f)
	mi.skin = attaches(f)
	mi.material_override = m
	sq.add_child(mi)
	mi.skeleton = NodePath("..")


## Le sac à dos vient du modèle d'origine.
static func _sac(sq: Skeleton3D) -> void:
	if _dos.is_empty():
		var s := Modeles.scene(MODELE)
		var o: MeshInstance3D = s.find_child("Backpack", true, false)
		_dos = [o.mesh, o.skin]
		s.free()
	var mi := MeshInstance3D.new()
	mi.mesh = _dos[0]
	mi.skin = _dos[1]
	sq.add_child(mi)
	mi.skeleton = NodePath("..")
