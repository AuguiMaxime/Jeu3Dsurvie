class_name Armurerie
extends RefCounted
## Armes fabriquées par le code : aucun modèle à créditer ni licence à suivre.
## Repère d'une arme à feu, en mètres : z vers la bouche du canon, y en haut, l'origine dans la main droite.
## Repère d'une arme de corps à corps : y du manche vers le bout, x côté tranchant, l'origine dans la main.
## Pour une nouvelle arme : une fonction « _nom(a) » plus bas, puis "modele": "armurerie/nom" dans db.gd.

const MATIERES := {          # couleur, métal, rugosité
	"acier": [Color(0.42, 0.43, 0.45), 0.75, 0.38], "noir": [Color(0.115, 0.118, 0.125), 0.45, 0.45], "polymere": [Color(0.10, 0.10, 0.095), 0.0, 0.75],
	"bois": [Color(0.34, 0.19, 0.095), 0.0, 0.6], "bois_clair": [Color(0.56, 0.38, 0.21), 0.0, 0.65], "laiton": [Color(0.74, 0.54, 0.22), 0.8, 0.35],
	"olive": [Color(0.21, 0.24, 0.13), 0.1, 0.7], "rouge": [Color(0.52, 0.07, 0.05), 0.0, 0.55], "orange": [Color(0.80, 0.33, 0.05), 0.0, 0.5],
	"cuir": [Color(0.19, 0.11, 0.065), 0.0, 0.85], "ruban": [Color(0.50, 0.50, 0.47), 0.1, 0.6], "lame": [Color(0.66, 0.68, 0.70), 0.85, 0.27],
	"rouille": [Color(0.32, 0.20, 0.13), 0.35, 0.8], "fonte": [Color(0.13, 0.13, 0.135), 0.5, 0.6], "tissu": [Color(0.66, 0.60, 0.48), 0.0, 0.95],
	"verre": [Color(0.20, 0.36, 0.16), 0.0, 0.12], "blanc": [Color(0.82, 0.80, 0.74), 0.0, 0.6], "bleu": [Color(0.30, 0.60, 1.0), 0.0, 0.4],
	"poudre": [Color(0.17, 0.16, 0.16), 0.0, 1.0],
}

## Bout du canon de chaque arme à feu, dans le repère de son modèle.
static var bouches := {}
static var _mats := {}
var _parties := {}


static func matiere(nom: String) -> StandardMaterial3D:
	if not _mats.has(nom):
		var m := StandardMaterial3D.new()
		var d: Array = MATIERES[nom]
		m.albedo_color = d[0]
		m.metallic = d[1]
		m.roughness = d[2]
		if nom == "bleu":
			m.emission_enabled = true
			m.emission = d[0]
			m.emission_energy_multiplier = 1.5
		_mats[nom] = m
	return _mats[nom]


static func maille(nom: String) -> ArrayMesh:
	var a := Armurerie.new()
	a.call("_" + nom)
	var r := ArrayMesh.new()
	for mat: String in a._parties:
		(a._parties[mat] as SurfaceTool).commit(r)
		r.surface_set_material(r.get_surface_count() - 1, matiere(mat))
	return r


# ============================================================ Formes de base

func _ajoute(mat: String, m: Mesh, t: Transform3D) -> void:
	if not _parties.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parties[mat] = st
	(_parties[mat] as SurfaceTool).append_from(m, 0, t)


## Contour découpé dans une plaque aux arêtes adoucies. Points [z, y] ; pour les lames, voir _plaque_xy.
func _profil(mat: String, points: Array, larg: float, biseau := 0.003, x := 0.0) -> void:
	_plaque(mat, points, larg, biseau, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), biseau)


## Même chose avec des points [x, y] ; fil = largeur du tranchant affûté.
func _plaque_xy(mat: String, points: Array, larg: float, fil: float, z := 0.0) -> void:
	_plaque(mat, points, larg, larg * 0.5 - 0.0004, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, z)), fil)


func _plaque(mat: String, points: Array, larg: float, biseau: float, t: Transform3D, retrait: float) -> void:
	var dehors := PackedVector2Array()
	for p: Array in points:
		dehors.append(Vector2(p[0], p[1]))
	if Geometry2D.is_polygon_clockwise(dehors):
		dehors.reverse()
	var n := dehors.size()
	var dedans := PackedVector2Array()
	for i in n:
		var a := (dehors[i] - dehors[(i + n - 1) % n]).normalized().orthogonal()
		var b := (dehors[(i + 1) % n] - dehors[i]).normalized().orthogonal()
		var m := (a + b).normalized()
		dedans.append(dehors[i] - m * retrait / maxf(m.dot(a), 0.45))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var e := larg / 2.0
	var tri := Geometry2D.triangulate_polygon(dedans)
	if tri.is_empty():          # pointe trop fine pour le retrait : mêmes sommets, contour d'origine
		tri = Geometry2D.triangulate_polygon(dehors)
	for c: float in [-1.0, 1.0]:
		for i in range(0, tri.size(), 3):
			_face(st, [_p(dedans[tri[i]], e * c), _p(dedans[tri[i + 1]], e * c), _p(dedans[tri[i + 2]], e * c)], Vector3(c, 0, 0))
	for i in n:
		var k := (i + 1) % n
		var vers := (dehors[k] - dehors[i]).orthogonal()
		var dir := Vector3(0, vers.y, vers.x)
		for c: float in [-1.0, 1.0]:
			_carre(st, _p(dehors[i], (e - biseau) * c), _p(dehors[k], (e - biseau) * c), _p(dedans[k], e * c), _p(dedans[i], e * c), dir + Vector3(c, 0, 0) * dir.length())
		_carre(st, _p(dehors[i], biseau - e), _p(dehors[k], biseau - e), _p(dehors[k], e - biseau), _p(dehors[i], e - biseau), dir)
	st.generate_normals()
	st.index()          # comme les autres formes, sinon elles ne se mélangent pas
	_ajoute(mat, st.commit(), t)


func _p(v: Vector2, x: float) -> Vector3:
	return Vector3(x, v.y, v.x)


func _carre(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, dir: Vector3) -> void:
	_face(st, [a, b, c], dir)
	_face(st, [a, c, d], dir)


## Un triangle tourné vers `dir`.
func _face(st: SurfaceTool, p: Array, dir: Vector3) -> void:
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if n.length_squared() < 1e-16:
		return
	for k: int in ([0, 1, 2] if n.dot(dir) > 0.0 else [0, 2, 1]):
		st.add_vertex(p[k])


func _boite(mat: String, z0: float, z1: float, y0: float, y1: float, larg: float, x := 0.0, biseau := 0.0025) -> void:
	_profil(mat, [[z0, y0], [z1, y0], [z1, y1], [z0, y1]], larg, biseau, x)


func _tube(mat: String, a: Vector3, b: Vector3, r: float, r2 := -1.0, cotes := 14) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r2 < 0.0 else r2
	c.height = a.distance_to(b)
	c.radial_segments = cotes
	c.rings = 1
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	_ajoute(mat, c, Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0))


func _canon(mat: String, z0: float, z1: float, y: float, r: float, x := 0.0) -> void:
	_tube(mat, Vector3(x, y, z0), Vector3(x, y, z1), r)


## Pièce tournée le long du manche : [y, rayon] de bas en haut.
func _tourne(mat: String, anneaux: Array, cotes := 14) -> void:
	for i in anneaux.size() - 1:
		_tube(mat, Vector3(0, anneaux[i][0], 0), Vector3(0, anneaux[i + 1][0], 0), anneaux[i][1], anneaux[i + 1][1], cotes)


func _boule(mat: String, c: Vector3, r: float, ech := Vector3.ONE) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	_ajoute(mat, s, Transform3D(Basis.from_scale(ech), c))


func _anneau(mat: String, c: Vector3, r: float, ep: float, axe := Vector3.UP) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r - ep
	t.outer_radius = r + ep
	t.rings = 18
	t.ring_segments = 6
	_ajoute(mat, t, Transform3D(Basis(Quaternion(Vector3.UP, axe.normalized())), c))


func _bouche(nom: String, y: float, z: float) -> void:
	bouches["armurerie/" + nom] = Vector3(0, y, z)


## Pontet et détente, communs à toutes les armes à feu.
func _detente(z: float, y: float, mat := "noir") -> void:
	_boite(mat, z - 0.004, z + 0.052, y - 0.034, y - 0.029, 0.010, 0.0, 0.001)
	_boite(mat, z + 0.047, z + 0.052, y - 0.031, y + 0.004, 0.010, 0.0, 0.001)
	_profil("acier", [[z + 0.018, y + 0.002], [z + 0.025, y + 0.002], [z + 0.027, y - 0.021], [z + 0.021, y - 0.021]], 0.006, 0.001)


func _poignee(mat: String, y: float, larg := 0.030, z := 0.0) -> void:
	_profil(mat, [[z - 0.030, y], [z + 0.018, y], [z - 0.004, y - 0.105], [z - 0.052, y - 0.100]], larg, 0.006)


# ============================================================ Armes à feu

func _pistolet() -> void:
	_corps_pistolet()
	_bouche("pistolet", 0.062, 0.152)


func _corps_pistolet() -> void:
	_boite("noir", -0.050, 0.150, 0.046, 0.078, 0.027, 0.0, 0.004)
	_boite("polymere", -0.042, 0.140, 0.022, 0.047, 0.025)
	_poignee("polymere", 0.030, 0.030)
	_boite("acier", 0.045, 0.085, 0.060, 0.0785, 0.0275, 0.0, 0.002)      # fenêtre d'éjection
	for k in 5:
		_boite("polymere", -0.044 + k * 0.008, -0.041 + k * 0.008, 0.050, 0.074, 0.0285, 0.0, 0.0005)
	_detente(0.012, 0.024)
	_canon("acier", 0.148, 0.153, 0.062, 0.0075)
	_boite("noir", 0.138, 0.144, 0.077, 0.084, 0.004)
	_boite("noir", -0.046, -0.038, 0.077, 0.085, 0.016)
	_boite("noir", -0.056, -0.006, -0.082, -0.074, 0.032)


func _pistolet_silencieux() -> void:
	_corps_pistolet()
	_canon("noir", 0.150, 0.305, 0.062, 0.0165)
	_canon("acier", 0.150, 0.158, 0.062, 0.0175)
	_canon("polymere", 0.301, 0.3065, 0.062, 0.006)
	_bouche("pistolet_silencieux", 0.062, 0.307)


func _revolver() -> void:
	_boite("acier", -0.012, 0.095, 0.028, 0.040, 0.020)
	_boite("acier", -0.016, 0.092, 0.092, 0.104, 0.018)
	_boite("acier", -0.030, 0.012, 0.022, 0.102, 0.022, 0.0, 0.004)
	_boite("acier", 0.076, 0.098, 0.028, 0.104, 0.022, 0.0, 0.004)
	_canon("acier", 0.014, 0.074, 0.064, 0.0235)
	for k in 6:
		var a := k * TAU / 6.0
		_tube("noir", Vector3(sin(a) * 0.0235, 0.064 + cos(a) * 0.0235, 0.030), Vector3(sin(a) * 0.0235, 0.064 + cos(a) * 0.0235, 0.0745), 0.0045, -1, 8)
	_canon("acier", 0.095, 0.245, 0.080, 0.0105)
	_boite("acier", 0.095, 0.240, 0.088, 0.100, 0.009)
	_canon("acier", 0.095, 0.175, 0.060, 0.007)
	_canon("noir", 0.243, 0.2465, 0.080, 0.0055)
	_boite("rouge", 0.228, 0.238, 0.099, 0.110, 0.004)
	_profil("acier", [[-0.030, 0.085], [-0.014, 0.092], [-0.026, 0.118], [-0.046, 0.116], [-0.034, 0.105]], 0.008, 0.001)
	_profil("bois", [[-0.030, 0.050], [0.006, 0.030], [-0.004, -0.030], [-0.012, -0.075], [-0.060, -0.068], [-0.052, -0.020], [-0.046, 0.020]], 0.032, 0.008)
	_detente(0.016, 0.028, "acier")
	_bouche("revolver", 0.080, 0.247)


func _deux_canons(z1: float) -> void:
	for c: float in [-1.0, 1.0]:
		_canon("noir", 0.075, z1, 0.062, 0.0125, c * 0.0125)
		_canon("polymere", z1 - 0.001, z1 + 0.0008, 0.062, 0.0092, c * 0.0125)
	_boite("noir", 0.078, z1 - 0.004, 0.070, 0.077, 0.007)
	_profil("acier", [[-0.045, 0.030], [0.082, 0.026], [0.082, 0.078], [0.010, 0.082], [-0.045, 0.060]], 0.042, 0.005)
	_boite("laiton", -0.012, 0.040, 0.040, 0.058, 0.0435)
	_profil("acier", [[-0.030, 0.070], [-0.012, 0.078], [-0.034, 0.100], [-0.042, 0.096]], 0.024, 0.002)
	_detente(0.004, 0.030, "acier")


func _canon_scie() -> void:
	_deux_canons(0.330)
	_profil("bois", [[0.085, 0.030], [0.225, 0.036], [0.225, 0.052], [0.085, 0.052]], 0.044, 0.007)
	_profil("bois", [[-0.040, 0.066], [-0.040, 0.030], [-0.062, 0.010], [-0.092, -0.052], [-0.128, -0.036], [-0.104, 0.030]], 0.036, 0.009)
	_boite("ruban", -0.100, -0.070, -0.014, 0.012, 0.039)
	_bouche("canon_scie", 0.062, 0.331)


func _fusil_double() -> void:
	_deux_canons(0.720)
	_profil("bois", [[0.085, 0.028], [0.330, 0.038], [0.330, 0.052], [0.085, 0.052]], 0.044, 0.007)
	_crosse("bois", 0.064)
	_boule("laiton", Vector3(0, 0.081, 0.712), 0.004)
	_bouche("fusil_double", 0.062, 0.721)


func _fusil_pompe() -> void:
	_boite("noir", -0.060, 0.170, 0.028, 0.088, 0.040, 0.0, 0.007)
	_boite("acier", 0.050, 0.125, 0.054, 0.078, 0.0415)
	_crosse("bois", 0.074)
	_detente(0.004, 0.032)
	_canon("noir", 0.170, 0.640, 0.074, 0.0125)
	_canon("polymere", 0.639, 0.6412, 0.074, 0.0095)
	_canon("noir", 0.170, 0.560, 0.044, 0.0125)
	_canon("acier", 0.555, 0.575, 0.044, 0.0135)
	_boite("noir", 0.545, 0.560, 0.040, 0.080, 0.012)
	_boite("bois", 0.255, 0.430, 0.022, 0.066, 0.046, 0.0, 0.011)
	for k in 7:
		_boite("cuir", 0.270 + k * 0.022, 0.276 + k * 0.022, 0.024, 0.062, 0.0475, 0.0, 0.004)
	_boule("laiton", Vector3(0, 0.089, 0.630), 0.004)
	for k in 4:
		_tube("rouge", Vector3(0.022, 0.030, -0.005 + k * 0.026), Vector3(0.022, 0.072, -0.005 + k * 0.026), 0.0090, -1, 10)
		_tube("laiton", Vector3(0.022, 0.026, -0.005 + k * 0.026), Vector3(0.022, 0.038, -0.005 + k * 0.026), 0.0096, -1, 10)
	_bouche("fusil_pompe", 0.074, 0.641)


## Crosse de chasse, de la poignée à l'épaule.
func _crosse(mat: String, y: float) -> void:
	_profil(mat, [[-0.035, y], [-0.030, y - 0.040], [-0.050, y - 0.070], [-0.105, y - 0.085], [-0.375, y - 0.140], [-0.385, y - 0.010], [-0.180, y - 0.014], [-0.095, y - 0.020]], 0.040, 0.010)
	_boite("polymere", -0.394, -0.380, y - 0.142, y - 0.008, 0.041, 0.0, 0.004)


func _mitraillette() -> void:
	_boite("noir", -0.095, 0.185, 0.026, 0.088, 0.036, 0.0, 0.005)
	_boite("acier", 0.030, 0.085, 0.056, 0.080, 0.0372)
	_poignee("polymere", 0.034, 0.034)
	_detente(0.014, 0.028)
	_profil("noir", [[0.082, 0.030], [0.122, 0.030], [0.142, -0.155], [0.105, -0.158]], 0.024, 0.003)
	_canon("noir", 0.185, 0.300, 0.060, 0.0165)
	for k in 5:
		_canon("polymere", 0.200 + k * 0.018, 0.208 + k * 0.018, 0.060, 0.0172)
	_canon("acier", 0.298, 0.330, 0.060, 0.0085)
	_boite("noir", 0.150, 0.160, 0.087, 0.108, 0.005)
	_boite("noir", -0.070, -0.058, 0.087, 0.106, 0.018)
	for c: float in [-1.0, 1.0]:
		_tube("acier", Vector3(c * 0.014, 0.070, -0.090), Vector3(c * 0.014, 0.060, -0.290), 0.0045, -1, 8)
	_boite("noir", -0.300, -0.285, -0.020, 0.078, 0.034)
	_bouche("mitraillette", 0.060, 0.331)


func _fusil_assaut() -> void:
	_profil("noir", [[-0.085, 0.030], [0.195, 0.026], [0.195, 0.086], [0.150, 0.094], [-0.070, 0.090], [-0.085, 0.070]], 0.038, 0.005)
	_boite("acier", 0.045, 0.110, 0.062, 0.082, 0.0395)
	_poignee("bois", 0.034, 0.034)
	_detente(0.012, 0.030)
	# Chargeur courbé
	_profil("noir", [[0.082, 0.030], [0.140, 0.030], [0.154, -0.040], [0.182, -0.105], [0.226, -0.158], [0.186, -0.184], [0.140, -0.120], [0.108, -0.055]], 0.027, 0.004)
	_profil("bois", [[0.195, 0.030], [0.360, 0.036], [0.360, 0.066], [0.195, 0.068]], 0.044, 0.008)
	_boite("bois", 0.205, 0.345, 0.074, 0.098, 0.030, 0.0, 0.008)
	_canon("noir", 0.195, 0.400, 0.087, 0.0095)
	_canon("noir", 0.350, 0.560, 0.062, 0.0095)
	_canon("noir", 0.558, 0.600, 0.062, 0.0135)
	_profil("noir", [[0.505, 0.066], [0.530, 0.066], [0.522, 0.122], [0.512, 0.122]], 0.008, 0.001)
	_boite("noir", 0.120, 0.165, 0.092, 0.106, 0.020)
	_profil("bois", [[-0.085, 0.080], [-0.085, 0.036], [-0.330, -0.040], [-0.340, 0.064], [-0.200, 0.066]], 0.036, 0.008)
	_boite("noir", -0.350, -0.336, -0.044, 0.066, 0.037)
	_bouche("fusil_assaut", 0.062, 0.602)


func _carabine() -> void:
	_corps_verrou("bois", 0.560)
	_boite("noir", 0.030, 0.040, 0.088, 0.104, 0.014)
	_profil("noir", [[0.538, 0.078], [0.556, 0.078], [0.552, 0.104], [0.546, 0.104]], 0.004, 0.001)
	_bouche("carabine", 0.072, 0.561)


## Fusil à verrou : la base de la carabine et du fusil de précision.
func _corps_verrou(fut: String, z1: float) -> void:
	_crosse(fut, 0.068)
	_profil(fut, [[-0.040, 0.030], [0.330, 0.040], [0.338, 0.062], [-0.040, 0.066]], 0.042, 0.009)
	_boite("noir", -0.060, 0.150, 0.056, 0.088, 0.032, 0.0, 0.008)
	_boite("acier", 0.020, 0.090, 0.066, 0.0885, 0.0325)
	_canon("noir", 0.150, z1, 0.072, 0.0105)
	_canon("polymere", z1 - 0.001, z1 + 0.0008, 0.072, 0.005)
	_tube("acier", Vector3(-0.012, 0.074, -0.030), Vector3(-0.052, 0.052, -0.040), 0.0045, -1, 8)
	_boule("acier", Vector3(-0.056, 0.049, -0.041), 0.0105)
	_detente(0.002, 0.034)


func _fusil_precision() -> void:
	_corps_verrou("olive", 0.780)
	_canon("noir", 0.778, 0.840, 0.072, 0.0165)
	_boite("noir", 0.055, 0.115, -0.030, 0.045, 0.026)
	_canon("noir", -0.040, 0.190, 0.127, 0.0145)
	_tube("noir", Vector3(0, 0.127, 0.190), Vector3(0, 0.127, 0.235), 0.0145, 0.024)
	_canon("noir", 0.234, 0.285, 0.127, 0.024)
	_canon("verre", 0.2845, 0.286, 0.127, 0.021)
	_tube("noir", Vector3(0, 0.127, -0.040), Vector3(0, 0.127, -0.095), 0.0145, 0.020)
	_canon("noir", 0.070, 0.092, 0.127, 0.019)
	_tube("noir", Vector3(0, 0.127, 0.081), Vector3(0, 0.157, 0.081), 0.010)
	for z: float in [0.010, 0.140]:
		_boite("noir", z, z + 0.018, 0.084, 0.120, 0.018)
	for c: float in [-1.0, 1.0]:
		_tube("noir", Vector3(c * 0.012, 0.050, 0.320), Vector3(c * 0.040, 0.046, 0.520), 0.0055, -1, 8)
	_bouche("fusil_precision", 0.072, 0.842)


func _mitrailleuse() -> void:
	_boite("olive", -0.110, 0.250, 0.026, 0.100, 0.052, 0.0, 0.007)
	_boite("noir", -0.050, 0.170, 0.098, 0.114, 0.046, 0.0, 0.005)
	_poignee("polymere", 0.034, 0.036)
	_detente(0.014, 0.028)
	_boite("olive", 0.080, 0.210, -0.110, 0.022, 0.088, 0.018, 0.008)
	for k in 7:
		_tube("laiton", Vector3(0.020 + k * 0.004, 0.030 + k * 0.009, 0.118), Vector3(0.020 + k * 0.004, 0.030 + k * 0.009, 0.172), 0.0052, 0.003, 8)
	_canon("noir", 0.250, 0.660, 0.066, 0.0145)
	_canon("noir", 0.660, 0.715, 0.066, 0.0200)
	_canon("noir", 0.250, 0.480, 0.036, 0.0090)
	for k in 7:
		_canon("fonte", 0.270 + k * 0.024, 0.280 + k * 0.024, 0.066, 0.0225)
	_boite("noir", 0.200, 0.300, 0.132, 0.144, 0.016)
	_boite("noir", 0.200, 0.212, 0.100, 0.140, 0.012)
	for c: float in [-1.0, 1.0]:
		_tube("noir", Vector3(c * 0.012, 0.045, 0.560), Vector3(c * 0.030, 0.020, 0.330), 0.0060, -1, 8)
	_profil("polymere", [[-0.110, 0.096], [-0.110, 0.034], [-0.330, -0.040], [-0.345, 0.082]], 0.040, 0.010)
	_boite("noir", 0.560, 0.572, 0.080, 0.112, 0.005)
	_bouche("mitrailleuse", 0.066, 0.717)


func _lance_grenades() -> void:
	_canon("noir", 0.075, 0.400, 0.066, 0.0275)
	_canon("polymere", 0.399, 0.401, 0.066, 0.0225)
	_canon("acier", 0.390, 0.399, 0.066, 0.0300)
	_profil("acier", [[-0.050, 0.030], [0.085, 0.024], [0.085, 0.096], [0.010, 0.096], [-0.050, 0.062]], 0.044, 0.006)
	_profil("bois", [[0.090, 0.012], [0.260, 0.020], [0.260, 0.050], [0.090, 0.050]], 0.056, 0.010)
	_crosse("bois", 0.066)
	_detente(0.004, 0.030)
	_boite("noir", 0.180, 0.190, 0.090, 0.132, 0.022)
	_bouche("lance_grenades", 0.066, 0.402)


func _lance_roquettes() -> void:
	# Le tube passe au-dessus de l'épaule, la poignée est dessous
	_canon("olive", -0.420, 0.420, 0.110, 0.0420)
	_canon("bois", -0.200, 0.110, 0.110, 0.0480)
	_tube("olive", Vector3(0, 0.110, -0.420), Vector3(0, 0.110, -0.520), 0.0420, 0.0640)
	_canon("noir", 0.412, 0.424, 0.110, 0.0460)
	_poignee("polymere", 0.068, 0.034)
	_detente(0.014, 0.066)
	_poignee("polymere", 0.066, 0.032, 0.200)
	_boite("noir", 0.100, 0.150, 0.160, 0.205, 0.026, 0.050)
	_boite("noir", 0.300, 0.310, 0.150, 0.200, 0.006)
	_obus_roquette(0.424)
	_bouche("lance_roquettes", 0.110, 0.700)


func _obus_roquette(z: float) -> void:
	var y := 0.110
	_canon("olive", z - 0.05, z + 0.07, y, 0.0260)
	_tube("olive", Vector3(0, y, z + 0.07), Vector3(0, y, z + 0.14), 0.0260, 0.0480)
	_tube("olive", Vector3(0, y, z + 0.14), Vector3(0, y, z + 0.26), 0.0480, 0.0140)
	_canon("laiton", z + 0.258, z + 0.285, y, 0.0090)
	_canon("orange", z + 0.138, z + 0.146, y, 0.0488)


func _lance_flammes() -> void:
	_canon("acier", -0.060, 0.480, 0.070, 0.0150)
	_canon("noir", 0.300, 0.500, 0.070, 0.0260)
	for k in 5:
		_canon("polymere", 0.320 + k * 0.032, 0.334 + k * 0.032, 0.070, 0.0275)
	_tube("noir", Vector3(0, 0.070, 0.500), Vector3(0, 0.070, 0.540), 0.0260, 0.0340)
	_tube("laiton", Vector3(0, 0.030, 0.420), Vector3(0, 0.046, 0.555), 0.0060, -1, 8)
	_boite("acier", -0.090, 0.090, 0.030, 0.098, 0.044, 0.0, 0.006)
	_poignee("polymere", 0.034, 0.034)
	_poignee("polymere", 0.044, 0.030, 0.240)
	_detente(0.014, 0.030)
	for c: float in [-1.0, 1.0]:
		_canon("rouge", -0.330, -0.085, 0.030, 0.0480, c * 0.049)
		_boule("rouge", Vector3(c * 0.049, 0.030, -0.330), 0.0480, Vector3(1, 1, 0.6))
		_boule("rouge", Vector3(c * 0.049, 0.030, -0.085), 0.0480, Vector3(1, 1, 0.6))
		_canon("noir", -0.225, -0.205, 0.030, 0.0495, c * 0.049)
	_bouche("lance_flammes", 0.070, 0.550)


## La fronde se tient comme un arc : x le long de la fourche, z vers la cible.
func _fronde() -> void:
	_tube("bois", Vector3(-0.150, 0, 0), Vector3(0.010, 0, 0), 0.0150, 0.0130)
	_tube("cuir", Vector3(-0.140, 0, 0), Vector3(-0.030, 0, 0), 0.0170)
	for c: float in [-1.0, 1.0]:
		_tube("bois", Vector3(0.005, 0, 0), Vector3(0.050, c * 0.040, 0), 0.0125, 0.0110)
		_tube("bois", Vector3(0.050, c * 0.040, 0), Vector3(0.130, c * 0.048, 0), 0.0110, 0.0095)
		_tube("cuir", Vector3(0.118, c * 0.048, 0), Vector3(0.118, c * 0.010, -0.110), 0.0030, -1, 6)
	_boite("cuir", -0.114, -0.106, -0.014, 0.014, 0.026, 0.118, 0.001)


# ============================================================ Corps à corps

func _batte() -> void:
	_tourne("bois_clair", [[-0.150, 0.0215], [-0.135, 0.0220], [-0.130, 0.0140], [0.120, 0.0150], [0.300, 0.0220], [0.480, 0.0320], [0.640, 0.0340], [0.675, 0.0280], [0.690, 0.0120]])
	_tourne("cuir", [[-0.128, 0.0158], [0.090, 0.0168]])


func _batte_barbelee() -> void:
	_batte()
	for k in 7:
		_anneau("rouille", Vector3(0, 0.420 + k * 0.034, 0), 0.0345, 0.0022, Vector3(0.25 * (1 if k % 2 else -1), 1, 0.1))
	for k in 26:
		var a := k * 2.4
		var y := 0.415 + k * 0.0088
		var d := Vector3(sin(a), 0.15, cos(a))
		_tube("acier", Vector3(sin(a) * 0.028, y, cos(a) * 0.028), Vector3(sin(a) * 0.028, y, cos(a) * 0.028) + d * 0.030, 0.0026, 0.0004, 5)


func _tuyau() -> void:
	_tourne("rouille", [[-0.140, 0.0170], [0.560, 0.0170]])
	_tourne("fonte", [[0.545, 0.0240], [0.625, 0.0240]], 8)
	_tube("fonte", Vector3(-0.005, 0.600, 0), Vector3(0.085, 0.600, 0), 0.0225, -1, 8)
	_tube("rouille", Vector3(0.080, 0.600, 0), Vector3(0.105, 0.600, 0), 0.0170)
	_tourne("ruban", [[-0.110, 0.0185], [0.060, 0.0185]])


func _pied_de_biche() -> void:
	_tourne("rouge", [[-0.140, 0.0110], [0.520, 0.0110]], 6)
	var avant := Vector3(0, 0.515, 0)
	for k in 7:
		var a := (k + 1) * 0.42
		var p := Vector3(0.050 - cos(a) * 0.050, 0.515 + sin(a) * 0.050, 0)
		_tube("rouge", avant, p, 0.0110, -1, 6)
		avant = p
	_plaque_xy("acier", [[0.086, 0.530], [0.112, 0.530], [0.120, 0.455], [0.108, 0.450]], 0.030, 0.004)
	_plaque_xy("acier", [[-0.012, -0.135], [0.012, -0.135], [0.022, -0.200], [0.012, -0.204]], 0.028, 0.004)


func _poele() -> void:
	_plaque("fonte", [[-0.011, -0.110], [0.011, -0.110], [0.009, 0.200], [-0.009, 0.200]], 0.012, 0.002, Transform3D(Basis(Vector3.UP, 0.0), Vector3.ZERO), 0.002)
	var c := Vector3(0, 0.325, 0)
	_tube("fonte", c - Vector3(0.008, 0, 0), c + Vector3(0.024, 0, 0), 0.122, 0.140, 30)
	_anneau("fonte", c + Vector3(0.024, 0, 0), 0.137, 0.0045, Vector3.RIGHT)
	_tube("noir", c + Vector3(0.022, 0, 0), c + Vector3(0.0246, 0, 0), 0.128, -1, 30)


func _pelle() -> void:
	_tourne("bois_clair", [[-0.340, 0.0145], [0.480, 0.0155]])
	_tube("noir", Vector3(0, -0.380, -0.060), Vector3(0, -0.380, 0.060), 0.0130)
	for c: float in [-1.0, 1.0]:
		_tube("noir", Vector3(0, -0.330, 0), Vector3(0, -0.380, c * 0.052), 0.0090, -1, 8)
	_tourne("acier", [[0.400, 0.0185], [0.520, 0.0200]])
	_plaque("acier", [[-0.100, 0.500], [0.100, 0.500], [0.105, 0.690], [0.070, 0.760], [0.0, 0.800], [-0.070, 0.760], [-0.105, 0.690]], 0.008, 0.003, Transform3D.IDENTITY, 0.012)
	_tourne("acier", [[0.500, 0.0150], [0.640, 0.0050]])


func _fourche() -> void:
	_tourne("bois_clair", [[-0.460, 0.0150], [0.660, 0.0150]])
	_tourne("fonte", [[0.620, 0.0185], [0.740, 0.0140]])
	_tube("fonte", Vector3(0, 0.735, -0.105), Vector3(0, 0.735, 0.105), 0.0090, -1, 8)
	for k in 4:
		var z := -0.099 + k * 0.066
		_tube("acier", Vector3(0, 0.735, z), Vector3(0.012, 0.900, z), 0.0078, 0.0070, 8)
		_tube("acier", Vector3(0.012, 0.898, z), Vector3(0, 1.060, z), 0.0070, 0.0010, 8)


func _masse() -> void:
	_tourne("bois", [[-0.300, 0.0200], [-0.280, 0.0170], [0.460, 0.0165], [0.640, 0.0190]])
	_tourne("cuir", [[-0.270, 0.0190], [-0.060, 0.0185]])
	_tube("fonte", Vector3(-0.105, 0.590, 0), Vector3(0.105, 0.590, 0), 0.0480, -1, 8)
	for c: float in [-1.0, 1.0]:
		_tube("acier", Vector3(c * 0.103, 0.590, 0), Vector3(c * 0.122, 0.590, 0), 0.0480, 0.0420, 8)


func _couteau() -> void:
	_plaque_xy("bois", [[-0.013, -0.075], [0.011, -0.080], [0.014, 0.020], [0.010, 0.045], [-0.013, 0.045]], 0.022, 0.005)
	for y: float in [-0.050, 0.000, 0.028]:
		_tube("laiton", Vector3(0, y, -0.0118), Vector3(0, y, 0.0118), 0.0032, -1, 8)
	_plaque_xy("laiton", [[-0.020, 0.044], [0.026, 0.044], [0.026, 0.052], [-0.020, 0.052]], 0.026, 0.002)
	_plaque_xy("lame", [[-0.013, 0.050], [0.015, 0.050], [0.019, 0.130], [0.013, 0.190], [-0.006, 0.235], [-0.013, 0.180]], 0.0055, 0.010)


func _katana() -> void:
	_tourne("cuir", [[-0.200, 0.0135], [0.060, 0.0145]], 10)
	for k in 9:
		_boite_losange(-0.180 + k * 0.026)
	_tube("laiton", Vector3(0, 0.060, 0), Vector3(0, 0.068, 0), 0.0400, -1, 20)
	_tourne("laiton", [[-0.212, 0.0145], [-0.198, 0.0150]], 10)
	_tourne("laiton", [[0.067, 0.0130], [0.092, 0.0110]], 8)
	# Lame légèrement courbe
	var dos := []
	var fil := []
	for k in 13:
		var f := k / 12.0
		var y := 0.080 + f * 0.700
		var c := -0.052 * f * f
		dos.append([c - 0.012, y])
		fil.append([c + 0.017 - (0.029 * smoothstep(0.93, 1.0, f)), y])
	fil.reverse()
	_plaque_xy("lame", dos + fil, 0.0070, 0.011)


func _boite_losange(y: float) -> void:
	for c: float in [-1.0, 1.0]:
		_boule("blanc", Vector3(0, y, c * 0.0128), 0.0055, Vector3(1.0, 1.5, 0.35))


func _poing_americain() -> void:
	for k in 4:
		_anneau("laiton", Vector3(0, 0.0, -0.036 + k * 0.024), 0.0125, 0.0042, Vector3.RIGHT)
		_tube("laiton", Vector3(0, 0.012, -0.036 + k * 0.024), Vector3(0, 0.036, -0.036 + k * 0.024), 0.0080, 0.0015, 6)
	_boite("laiton", -0.044, 0.044, -0.040, -0.030, 0.010)
	for c: float in [-1.0, 1.0]:
		_boite("laiton", c * 0.034 - 0.004, c * 0.034 + 0.004, -0.034, -0.008, 0.009)


func _matraque_electrique() -> void:
	_tourne("polymere", [[-0.120, 0.0180], [0.060, 0.0185]])
	_tourne("noir", [[0.060, 0.0225], [0.085, 0.0225], [0.090, 0.0160], [0.430, 0.0160]])
	for k in 4:
		_tourne("laiton", [[0.300 + k * 0.032, 0.0172], [0.310 + k * 0.032, 0.0172]])
	for c: float in [-1.0, 1.0]:
		_tube("laiton", Vector3(c * 0.009, 0.430, 0), Vector3(c * 0.013, 0.456, 0), 0.0035, -1, 8)
	_boule("bleu", Vector3(0, 0.448, 0), 0.0075)


## La tronçonneuse se tient comme une arme à feu : z vers le bout du guide.
func _tronconneuse() -> void:
	_boite("orange", -0.130, 0.130, 0.000, 0.120, 0.120, 0.0, 0.018)
	_boite("noir", -0.110, 0.100, -0.030, 0.010, 0.110, 0.0, 0.010)
	_tube("noir", Vector3(0.055, 0.060, 0.010), Vector3(0.074, 0.060, 0.010), 0.0420, -1, 16)
	_tube("orange", Vector3(0.073, 0.060, 0.010), Vector3(0.080, 0.060, 0.010), 0.0200, -1, 12)
	_boite("noir", -0.250, -0.130, 0.085, 0.112, 0.032, 0.0, 0.008)
	_boite("noir", -0.250, -0.130, -0.010, 0.012, 0.050, 0.0, 0.006)
	_boite("noir", -0.262, -0.236, 0.000, 0.112, 0.034, 0.0, 0.008)
	_tube("noir", Vector3(-0.066, 0.030, 0.070), Vector3(-0.066, 0.165, 0.070), 0.0110, -1, 10)
	_tube("noir", Vector3(-0.066, 0.165, 0.070), Vector3(0.066, 0.165, 0.070), 0.0125, -1, 10)
	_tube("noir", Vector3(0.066, 0.165, 0.070), Vector3(0.066, 0.100, 0.070), 0.0110, -1, 10)
	_profil("lame", [[0.110, 0.022], [0.520, 0.024], [0.552, 0.036], [0.565, 0.056], [0.552, 0.076], [0.520, 0.088], [0.110, 0.092]], 0.008, 0.001)
	for k in 22:
		var z := 0.130 + k * 0.0185
		_boite("noir", z, z + 0.011, 0.086, 0.099, 0.011, 0.0, 0.002)
		_boite("noir", z, z + 0.011, 0.012, 0.025, 0.011, 0.0, 0.002)
	for k in 6:
		var a := -1.25 + k * 0.5
		var c := Vector3(0, 0.056 + sin(a) * 0.040, 0.528 + cos(a) * 0.042)
		_boule("noir", c, 0.0070, Vector3(0.8, 1, 1))
	_bouche("tronconneuse", 0.056, 0.565)


# ============================================================ À lancer, à poser

func _grenade() -> void:
	_boule("olive", Vector3.ZERO, 0.036, Vector3(1, 1.18, 1))
	for k in 5:
		_anneau("fonte", Vector3(0, -0.026 + k * 0.013, 0), sqrt(maxf(0.036 * 0.036 - pow((-0.026 + k * 0.013) / 1.18, 2), 0.0001)), 0.0014)
	_tube("acier", Vector3(0, 0.038, 0), Vector3(0, 0.062, 0), 0.0130)
	_plaque("acier", [[-0.006, 0.064], [0.016, 0.066], [0.046, 0.030], [0.046, -0.022], [0.041, -0.022], [0.041, 0.026], [0.014, 0.058], [-0.006, 0.058]], 0.012, 0.001, Transform3D.IDENTITY, 0.001)
	_anneau("laiton", Vector3(0.022, 0.054, -0.006), 0.0115, 0.0014, Vector3(1, 0, 0.3))


func _fumigene() -> void:
	_tourne("ruban", [[-0.060, 0.0290], [0.055, 0.0290]], 18)
	_tourne("orange", [[-0.005, 0.0296], [0.020, 0.0296]], 18)
	_tourne("acier", [[0.055, 0.0290], [0.062, 0.0220], [0.080, 0.0120]])
	_plaque("acier", [[-0.004, 0.082], [0.018, 0.082], [0.040, 0.050], [0.040, -0.020], [0.036, -0.020], [0.036, 0.048], [0.016, 0.077], [-0.004, 0.077]], 0.011, 0.001, Transform3D.IDENTITY, 0.001)


func _molotov() -> void:
	_tourne("verre", [[-0.105, 0.0330], [-0.100, 0.0360], [0.050, 0.0360], [0.085, 0.0200], [0.105, 0.0135], [0.150, 0.0135], [0.156, 0.0155], [0.166, 0.0155]], 18)
	_tourne("blanc", [[-0.070, 0.0366], [0.015, 0.0366]], 18)
	_tube("tissu", Vector3(0, 0.140, 0), Vector3(0.004, 0.185, 0.004), 0.0125, 0.0160, 8)
	_tube("tissu", Vector3(0.004, 0.184, 0.004), Vector3(0.030, 0.205, 0.012), 0.0150, 0.0080, 8)
	_tube("tissu", Vector3(0.016, 0.190, 0.008), Vector3(0.040, 0.150, 0.018), 0.0100, 0.0050, 6)


func _bombe_tuyau() -> void:
	_tourne("fonte", [[-0.095, 0.0290], [-0.065, 0.0290]], 8)
	_tourne("rouille", [[-0.066, 0.0225], [0.066, 0.0225]])
	_tourne("fonte", [[0.065, 0.0290], [0.095, 0.0290]], 8)
	_tourne("ruban", [[-0.030, 0.0240], [0.012, 0.0240]])
	var avant := Vector3(0, 0.095, 0)
	for k in 5:
		var p := Vector3(0.008 * k, 0.095 + 0.012 * (k + 1), sin(k * 1.4) * 0.010)
		_tube("tissu", avant, p, 0.0032, -1, 6)
		avant = p


func _couteau_lancer() -> void:
	_plaque_xy("lame", [[-0.010, 0.010], [0.010, 0.010], [0.015, 0.080], [0.0, 0.150], [-0.015, 0.080]], 0.0050, 0.008)
	_plaque_xy("noir", [[-0.008, -0.095], [0.008, -0.095], [0.010, 0.014], [-0.010, 0.014]], 0.0070, 0.002)
	_anneau("noir", Vector3(0, -0.104, 0), 0.0110, 0.0030, Vector3.BACK)


## Vieux réveil à cloches : il sonne, et les zombies accourent.
func _leurre() -> void:
	_tube("rouge", Vector3(0, 0, -0.022), Vector3(0, 0, 0.022), 0.052, -1, 24)
	_tube("blanc", Vector3(0, 0, 0.021), Vector3(0, 0, 0.0235), 0.045, -1, 24)
	_anneau("laiton", Vector3(0, 0, 0.022), 0.050, 0.0045, Vector3.BACK)
	_tube("noir", Vector3(0, 0, 0.025), Vector3(0.018, 0.018, 0.025), 0.0022, -1, 6)
	_tube("noir", Vector3(0, 0, 0.025), Vector3(-0.004, 0.034, 0.025), 0.0018, -1, 6)
	for c: float in [-1.0, 1.0]:
		_boule("laiton", Vector3(c * 0.032, 0.058, 0), 0.0210, Vector3(1, 0.75, 1))
		_tube("noir", Vector3(c * 0.026, -0.044, 0), Vector3(c * 0.036, -0.066, 0), 0.0050, -1, 8)
	_tube("acier", Vector3(0, 0.050, 0), Vector3(0, 0.074, 0), 0.0040, -1, 8)


func _mine() -> void:
	_tourne("olive", [[-0.030, 0.1150], [-0.022, 0.1250], [0.012, 0.1250], [0.022, 0.1120]], 26)
	_tourne("fonte", [[0.020, 0.0620], [0.034, 0.0580]], 22)
	_tourne("rouge", [[0.033, 0.0180], [0.042, 0.0150]])
	for k in 6:
		var a := k * TAU / 6.0
		_boule("noir", Vector3(sin(a) * 0.094, 0.018, cos(a) * 0.094), 0.0090)


func _roquette() -> void:
	_obus_roquette(0.0)
	for k in 4:
		var t := Transform3D(Basis(Vector3.BACK, k * PI / 2), Vector3(0, 0.110, 0))
		_plaque("acier", [[-0.090, 0.020], [-0.020, 0.024], [-0.075, 0.066], [-0.100, 0.066]], 0.003, 0.001, t, 0.001)
	_canon("noir", -0.100, -0.045, 0.110, 0.0200)


# ============================================================ Munitions et pièces

func _cartouches_debout(corps: String, bout: String, r: float, h: float, pointe: float) -> void:
	for k in 5:
		var p := Vector3((k % 3 - 1) * r * 2.4, 0, (k / 3) * r * 2.4)
		_tube("laiton", p, p + Vector3.UP * h * 0.1, r * 1.05)
		_tube(corps, p + Vector3.UP * h * 0.1, p + Vector3.UP * h, r)
		_tube(bout, p + Vector3.UP * h, p + Vector3.UP * (h + pointe * 0.6), r * 0.88, r * 0.62)
		_tube(bout, p + Vector3.UP * (h + pointe * 0.6), p + Vector3.UP * (h + pointe), r * 0.62, r * 0.15)


func _balle_pistolet() -> void:
	_cartouches_debout("laiton", "rouille", 0.0060, 0.0190, 0.0100)


func _balle_fusil() -> void:
	_cartouches_debout("laiton", "rouille", 0.0062, 0.0420, 0.0240)


func _cartouche() -> void:
	for k in 5:
		var p := Vector3((k % 3 - 1) * 0.024, 0, (k / 3) * 0.024)
		_tube("laiton", p, p + Vector3.UP * 0.016, 0.0108)
		_tube("rouge", p + Vector3.UP * 0.016, p + Vector3.UP * 0.062, 0.0100)
		_tube("rouge", p + Vector3.UP * 0.062, p + Vector3.UP * 0.066, 0.0100, 0.0070)


func _obus() -> void:
	_tourne("laiton", [[-0.045, 0.0215], [-0.040, 0.0200], [0.005, 0.0200]], 18)
	_tourne("olive", [[0.005, 0.0205], [0.030, 0.0200], [0.052, 0.0110], [0.058, 0.0030]], 18)
	_tourne("orange", [[0.008, 0.0210], [0.013, 0.0210]], 18)


func _fleche_a(bout: String) -> void:
	# Même sens que les flèches du jeu : la pointe vers z
	_canon("bois_clair", -0.360, 0.340, 0.0, 0.0050)
	_tube("acier", Vector3(0, 0, 0.400), Vector3(0, 0, 0.460), 0.0100, 0.0005, 6)
	_canon("acier", 0.330, 0.402, 0.0, 0.0065)
	for k in 3:
		_plaque(bout, [[-0.350, 0.004], [-0.255, 0.004], [-0.275, 0.026], [-0.355, 0.028]], 0.0018, 0.0005, Transform3D(Basis(Vector3.BACK, k * TAU / 3), Vector3.ZERO), 0.0005)


func _fleche_feu() -> void:
	_fleche_a("orange")
	_boule("tissu", Vector3(0, 0, 0.350), 0.0170, Vector3(1, 1, 2.2))
	_anneau("cuir", Vector3(0, 0, 0.335), 0.0150, 0.0025, Vector3.BACK)
	_anneau("cuir", Vector3(0, 0, 0.362), 0.0150, 0.0025, Vector3.BACK)


func _fleche_explosive() -> void:
	_fleche_a("rouge")
	_canon("rouge", 0.300, 0.400, 0.0, 0.0145)
	_canon("ruban", 0.335, 0.360, 0.0, 0.0152)


func _poudre() -> void:
	_boule("cuir", Vector3(0, 0, 0), 0.060, Vector3(1, 0.85, 1))
	_tourne("cuir", [[0.036, 0.0360], [0.062, 0.0260], [0.082, 0.0400]])
	_anneau("tissu", Vector3(0, 0.060, 0), 0.0280, 0.0045)
	_tourne("poudre", [[0.078, 0.0360], [0.092, 0.0050]])


func _mecanisme() -> void:
	_profil("acier", [[-0.070, 0.0], [0.070, 0.0], [0.070, 0.030], [0.020, 0.044], [-0.070, 0.036]], 0.020, 0.003)
	_tube("noir", Vector3(-0.012, 0.018, 0.030), Vector3(0.016, 0.018, 0.030), 0.0090)
	_profil("acier", [[-0.050, 0.034], [-0.032, 0.040], [-0.050, 0.070], [-0.064, 0.066]], 0.008, 0.001)
	_detente(-0.020, 0.002, "noir")
	for k in 9:
		_anneau("laiton", Vector3(0.026, 0.012, -0.050 + k * 0.009), 0.0080, 0.0016, Vector3(0.2, 0, 1))
