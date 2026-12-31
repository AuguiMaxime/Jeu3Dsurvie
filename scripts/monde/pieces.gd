class_name Pieces
extends RefCounted
## Fabrique le maillage et les collisions des pièces de construction (rondins et planches).

const G := 3.0       # largeur d'une case de construction
const H := 2.8       # hauteur d'un étage
const BOIS := Color(0.40, 0.26, 0.15)
const BOIS2 := Color(0.47, 0.32, 0.19)
const BOIS3 := Color(0.34, 0.22, 0.13)
const PIERRE := Color(0.42, 0.42, 0.40)
const PAILLE := Color(0.50, 0.42, 0.20)

const FER := Color(0.33, 0.33, 0.35)
const ROUILLE := Color(0.36, 0.22, 0.15)
const PIVOT := 2.85     # hauteur où pend le tronc balancier

static var _cache := {}

var _st := {}
var _boites := []   # [taille, transform]


## Renvoie {maille, boites}. boites = [[taille, transform], ...]
static func obtenir(type: String) -> Dictionary:
	if not _cache.has(type):
		if type == "#c_salle":
			_cache[type] = MobilierCasino.salle()
			return _cache[type]
		var p: Pieces = MobilierCasino.new() if type.begins_with("#c_") else Labo.new() if type.begins_with("#l_") or type.begins_with("#entree_") else Pieces.new()
		if type == "#enclos_blobs":          # le nom date des premières cartes ; c'est une boutique depuis
			var m := Boutiques.boutique_blobs()
			_cache[type] = {"maille": m.finir(), "boites": m.boites}
			return _cache[type]
		p._construire(type)
		_cache[type] = {"maille": p._finir(), "boites": p._boites}
	return _cache[type]


func _ajout(mesh: PrimitiveMesh, t: Transform3D, c: Color) -> void:
	if not _st.has(c):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[c] = st
	_st[c].append_from(mesh, 0, t)


func _boite(taille: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = taille
	_ajout(b, Transform3D(Basis.from_euler(rot), pos), c)


func _rondin(rayon: float, longueur: float, pos: Vector3, c: Color, rot := Vector3.ZERO, pointe := false) -> void:
	var cy := CylinderMesh.new()
	cy.top_radius = 0.02 if pointe else rayon
	cy.bottom_radius = rayon
	cy.height = longueur
	cy.radial_segments = 8
	cy.rings = 1
	_ajout(cy, Transform3D(Basis.from_euler(rot), pos), c)


## Toile carrée tendue entre quatre poteaux et tirée vers un trou au centre, visible des deux côtés.
func _toile(demi: float, haut: float, trou: float, bas: float, c: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var b := Basis(Vector3.UP, k * PI / 2)
		var a1 := b * Vector3(-demi, haut, demi)
		var a2 := b * Vector3(demi, haut, demi)
		var b1 := b * Vector3(-trou, bas, trou)
		var b2 := b * Vector3(trou, bas, trou)
		for p: Vector3 in [a1, b1, a2, a2, b1, b2, a1, a2, b1, a2, b2, b1]:
			st.set_uv(Vector2.ZERO)
			st.add_vertex(p)
	st.generate_normals()
	_st[c] = st


func _ajout_rondin(t: Transform3D, rayon: float, longueur: float, c: Color) -> void:
	var cy := CylinderMesh.new()
	cy.top_radius = rayon
	cy.bottom_radius = rayon
	cy.height = longueur
	cy.radial_segments = 8
	cy.rings = 1
	_ajout(cy, t, c)


## Pointe de fer, base en p, dressée dans la direction donnée par rot.
func _clou(p: Vector3, longueur: float, rayon: float, c: Color, rot := Vector3.ZERO, repere := Transform3D.IDENTITY) -> void:
	var cy := CylinderMesh.new()
	cy.top_radius = 0.001
	cy.bottom_radius = rayon
	cy.height = longueur
	cy.radial_segments = 5
	cy.rings = 1
	var b := Basis.from_euler(rot)
	_ajout(cy, repere * Transform3D(b, p + b.y * longueur / 2.0), c)


## Une mâchoire ouverte, couchée du côté +X ; elle se referme en tournant autour de Z.
func _machoire(repere: Transform3D) -> void:
	var n := 10
	for i in n:
		var a := -PI / 2 + (i + 0.5) * PI / n
		var p := Vector3(cos(a) * 0.4, 0.07, sin(a) * 0.4)
		var b := BoxMesh.new()
		b.size = Vector3(0.03, 0.06, 0.15)
		_ajout(b, repere * Transform3D(Basis(Vector3.UP, -a), p), FER)
		_clou(p + Vector3.UP * 0.02, 0.11, 0.02, FER.lightened(0.2), Vector3.ZERO, repere)


func _tronc_balancier(repere: Transform3D) -> void:
	var l := 1.65
	_ajout_rondin(repere * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, -l, 0)), 0.19, 2.3, BOIS2)
	for x in [-0.85, 0.85]:
		_ajout_rondin(repere * Transform3D(Basis(), Vector3(x, -l / 2, 0)), 0.025, l, PAILLE.darkened(0.25))
		_ajout_rondin(repere * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x, -l, 0)), 0.205, 0.09, PAILLE.darkened(0.25))
	for i in 7:
		for c in [-1, 1]:
			_clou(Vector3(-0.96 + i * 0.32, -l + 0.05 * (i % 2), c * 0.14), 0.36, 0.045, BOIS.lightened(0.15), Vector3(c * PI / 2, 0, 0), repere)


func _solide(taille: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	_boites.append([taille, Transform3D(Basis.from_euler(rot), pos)])


func _finir() -> ArrayMesh:
	var m := ArrayMesh.new()
	for c: Color in _st:
		_st[c].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, Modeles.materiau(c))
	return m


func _planches(y: float, ep: float, c1 := BOIS2, c2 := BOIS) -> void:
	for i in 6:
		_boite(Vector3(G / 6 - 0.02, ep, G), Vector3(-G / 2 + (i + 0.5) * G / 6, y, 0), c1 if i % 2 == 0 else c2)


## Rondins horizontaux empilés entre x0 et x1, de y0 à y1.
func _mur_rondins(x0: float, x1: float, y0: float, y1: float) -> void:
	var n := maxi(roundi((y1 - y0) / 0.28), 1)
	var pas := (y1 - y0) / n
	for i in n:
		_rondin(pas * 0.56, x1 - x0, Vector3((x0 + x1) / 2, y0 + (i + 0.5) * pas, 0), BOIS if i % 2 == 0 else BOIS2, Vector3(0, 0, PI / 2))
	_solide(Vector3(x1 - x0, y1 - y0, 0.25), Vector3((x0 + x1) / 2, (y0 + y1) / 2, 0))


func _poteaux() -> void:
	for x in [-G / 2, G / 2]:
		_rondin(0.15, H, Vector3(x, H / 2, 0), BOIS3)


## Atelier ouvert devant : dalle, ossature en bois, tôles rouillées, établi mécanique le long du mur de droite.
func _garage() -> void:
	var dx := Structures.GARAGE_X
	var dz := Structures.GARAGE_Z
	var beton := Color(0.36, 0.355, 0.34)
	var tole := Color(0.33, 0.36, 0.37)
	var rouille := Color(0.36, 0.20, 0.12)
	var acier := Color(0.20, 0.21, 0.22)
	var pneu := Color(0.055, 0.055, 0.06)
	# Dalle et rampe : elles descendent assez pour rattraper le terrain
	_boite(Vector3(dx * 2 + 0.3, 1.2, dz * 2 + 0.3), Vector3(0, -0.6, 0), beton)
	_solide(Vector3(dx * 2 + 0.3, 1.2, dz * 2 + 0.3), Vector3(0, -0.6, 0))
	var long := Vector2(Structures.GARAGE_RAMPE, 0.95).length()
	var pente := atan2(0.95, Structures.GARAGE_RAMPE)
	var ou := Vector3(0, -0.475, dz + 0.15 + Structures.GARAGE_RAMPE / 2.0) - Vector3(0, cos(pente), sin(pente)) * 0.15
	_boite(Vector3(dx * 2 - 0.7, 0.3, long), ou, beton.darkened(0.12), Vector3(pente, 0, 0))
	_solide(Vector3(dx * 2 - 0.7, 0.3, long), ou, Vector3(pente, 0, 0))
	for x: float in [-2.6, 0.0, 2.6]:
		_boite(Vector3(0.03, 0.004, dz * 2), Vector3(x, 0.003, 0), beton.darkened(0.35))
	for q: Array in [[-2.3, 0.6, 0.55], [0.5, -0.5, 0.42], [-1.9, -1.2, 0.3]]:      # vieilles taches d'huile
		var rond := CylinderMesh.new()
		rond.top_radius = q[2]
		rond.bottom_radius = q[2]
		rond.height = 0.006
		_ajout(rond, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.7)), Vector3(q[0], 0.004, q[1])), beton.darkened(0.55))
	# Poteaux et poutres
	for x: float in [-dx, dx]:
		for z: float in [-dz, 0.0, dz]:
			var h := 3.0 + (z + dz) / (dz * 2) * 0.6
			_boite(Vector3(0.22, h, 0.22), Vector3(x, h / 2, z), BOIS3)
		_solide(Vector3(0.26, 3.3, 0.26), Vector3(x, 1.65, dz))
	_boite(Vector3(dx * 2 + 0.3, 0.5, 0.2), Vector3(0, 3.27, dz + 0.1), BOIS)
	_boite(Vector3(dx * 2 + 0.2, 0.2, 0.2), Vector3(0, 2.92, -dz), BOIS3)
	for x: float in [-2.0, 0.0, 2.0]:
		_boite(Vector3(0.14, 0.2, dz * 2 + 0.3), Vector3(x, 3.2, 0), BOIS3, Vector3(-0.077, 0, 0))
	# Murs de planches ; une rangée de moins au fond laisse entrer le jour
	for k in 9:
		var y := 0.17 + k * 0.325
		var c := [BOIS, BOIS2, BOIS2.darkened(0.1)][k % 3] as Color
		for cote: float in [-1.0, 1.0]:
			_boite(Vector3(0.07, 0.31, dz * 2), Vector3(cote * (dx - 0.04), y, 0), c.darkened(0.04 * ((k * 5) % 3)))
		if k != 6:
			_boite(Vector3(dx * 2, 0.31, 0.07), Vector3(0, y, -dz + 0.04), c)
	for cote: float in [-1.0, 1.0]:
		_boite(Vector3(0.05, 0.36, dz * 2), Vector3(cote * (dx - 0.04), 3.1, 0), BOIS, Vector3(-0.077, 0, 0))
		_solide(Vector3(0.2, 3.1, dz * 2), Vector3(cote * dx, 1.55, 0))
	_solide(Vector3(dx * 2, 3.0, 0.2), Vector3(0, 1.5, -dz))
	# Toit de tôle ondulée, quelques plaques rouillées
	for k in 9:
		var x := -4.0 + k * 1.0
		var c := rouille if k in [2, 7] else (tole.darkened(0.12) if k % 2 else tole)
		_boite(Vector3(1.04, 0.03, dz * 2 + 1.0), Vector3(x, 3.36 + 0.012 * (k % 2), 0.1), c, Vector3(-0.077, 0, 0))
		for o: float in [-0.35, -0.12, 0.12, 0.35]:
			_boite(Vector3(0.08, 0.05, dz * 2 + 1.0), Vector3(x + o, 3.385 + 0.012 * (k % 2), 0.1), c.lightened(0.05), Vector3(-0.077, 0, 0))
	_solide(Vector3(dx * 2 + 1.0, 0.15, dz * 2 + 1.0), Vector3(0, 3.36, 0.1), Vector3(-0.077, 0, 0))
	# Établi mécanique : plateau, étau, moteur démonté, outils au mur
	_boite(Vector3(0.75, 0.08, 2.6), Vector3(dx - 0.47, 0.92, 0.3), BOIS2)
	for z: float in [-0.9, 0.3, 1.5]:
		_boite(Vector3(0.66, 0.88, 0.09), Vector3(dx - 0.47, 0.44, z), BOIS3)
	_boite(Vector3(0.7, 0.05, 2.4), Vector3(dx - 0.47, 0.3, 0.3), BOIS)
	_solide(Vector3(0.8, 0.96, 2.6), Vector3(dx - 0.47, 0.48, 0.3))
	_boite(Vector3(0.3, 0.14, 0.12), Vector3(dx - 0.62, 1.03, 1.2), acier)
	_boite(Vector3(0.06, 0.16, 0.2), Vector3(dx - 0.74, 1.12, 1.2), acier.lightened(0.1))
	_boite(Vector3(0.06, 0.16, 0.2), Vector3(dx - 0.62, 1.12, 1.2), acier.lightened(0.1))
	_rondin(0.018, 0.24, Vector3(dx - 0.84, 1.08, 1.2), acier.lightened(0.25))
	_boite(Vector3(0.36, 0.3, 0.46), Vector3(dx - 0.42, 1.11, -0.35), acier.lightened(0.04))
	for k in 4:
		_rondin(0.045, 0.14, Vector3(dx - 0.42, 1.32, -0.52 + k * 0.115), acier.lightened(0.2))
	_rondin(0.12, 0.05, Vector3(dx - 0.42, 1.1, -0.08), rouille, Vector3(PI / 2, 0, 0))
	_boite(Vector3(0.03, 0.9, 2.2), Vector3(dx - 0.1, 1.75, 0.3), BOIS3)
	for k in 8:
		var h := 0.24 + 0.05 * ((k * 3) % 5)
		_boite(Vector3(0.025, h, 0.035), Vector3(dx - 0.13, 2.05 - h / 2, -0.6 + k * 0.25), acier.lightened(0.18))
		_boite(Vector3(0.03, 0.06, 0.085), Vector3(dx - 0.13, 2.05, -0.6 + k * 0.25), acier.lightened(0.18) if k % 3 else Color(0.45, 0.07, 0.05))
	# Servante rouge, pots de peinture, pneus, jerricans
	_boite(Vector3(0.6, 0.95, 0.8), Vector3(dx - 0.5, 0.53, -2.0), Color(0.42, 0.05, 0.04))
	for k in 5:
		_boite(Vector3(0.02, 0.02, 0.6), Vector3(dx - 0.81, 0.24 + k * 0.17, -2.0), acier.lightened(0.3))
	_solide(Vector3(0.6, 1.0, 0.8), Vector3(dx - 0.5, 0.5, -2.0))
	for k in 5:
		var c: Color = DB.PEINTURES[[0, 2, 4, 7, 10][k]][1]
		_rondin(0.09, 0.2, Vector3(dx - 0.42 - 0.05 * (k % 2), 0.43, -0.6 + k * 0.42), acier.lightened(0.35))
		_rondin(0.093, 0.05, Vector3(dx - 0.42 - 0.05 * (k % 2), 0.545, -0.6 + k * 0.42), c)
	for k in 4:
		var tore := TorusMesh.new()
		tore.inner_radius = 0.17
		tore.outer_radius = 0.34
		tore.rings = 20
		tore.ring_segments = 8
		_ajout(tore, Transform3D(Basis().scaled(Vector3(1, 1.15, 1)), Vector3(dx - 0.55 - 0.03 * (k % 2), 0.1 + k * 0.19, -3.25)), pneu)
	_solide(Vector3(0.68, 0.8, 0.68), Vector3(dx - 0.55, 0.4, -3.25))
	for k in 2:
		_boite(Vector3(0.36, 0.46, 0.17), Vector3(dx - 0.45, 0.23, 2.1 + k * 0.28), Color(0.40, 0.08, 0.05) if k else Color(0.16, 0.20, 0.12), Vector3(0, 0.12 * k, 0))
		_boite(Vector3(0.14, 0.04, 0.04), Vector3(dx - 0.45, 0.5, 2.1 + k * 0.28), acier, Vector3(0, 0.12 * k, 0))
	# Lampe suspendue
	_rondin(0.012, 0.35, Vector3(0, 3.1, 0.2), acier)
	_rondin(0.19, 0.12, Vector3(0, 2.9, 0.2), acier)
	_rondin(0.06, 0.05, Vector3(0, 2.83, 0.2), Color(1.0, 0.86, 0.6))


func _construire(type: String) -> void:
	match type:
		"fondation":
			_planches(-0.08, 0.16)
			for x in [-1, 1]:
				_rondin(0.14, G, Vector3(x * (G / 2 - 0.14), -0.26, 0), BOIS3, Vector3(PI / 2, 0, 0))
				for z in [-1, 1]:
					_rondin(0.17, 3.0, Vector3(x * (G / 2 - 0.2), -1.6, z * (G / 2 - 0.2)), BOIS3)
			_solide(Vector3(G, 0.5, G), Vector3(0, -0.25, 0))
			for x in [-1, 1]:
				_solide(Vector3(0.3, 2.6, G), Vector3(x * (G / 2 - 0.2), -1.8, 0))
		"etage":
			_planches(-0.08, 0.16)
			_rondin(0.09, G, Vector3(0, -0.2, 0), BOIS3, Vector3(0, 0, PI / 2))
			_solide(Vector3(G, 0.2, G), Vector3(0, -0.1, 0))
		"mur":
			_mur_rondins(-G / 2, G / 2, 0, H)
			_poteaux()
		"mur_fenetre":
			_mur_rondins(-G / 2, G / 2, 0, 1.0)
			_mur_rondins(-G / 2, G / 2, 2.0, H)
			_mur_rondins(-G / 2, -0.55, 1.0, 2.0)
			_mur_rondins(0.55, G / 2, 1.0, 2.0)
			_poteaux()
			_boite(Vector3(1.2, 0.08, 0.35), Vector3(0, 1.02, 0), BOIS3)
			_boite(Vector3(0.06, 1.0, 0.06), Vector3(0, 1.5, 0), BOIS3)
		"mur_porte":
			_mur_rondins(-G / 2, -0.62, 0, H)
			_mur_rondins(0.62, G / 2, 0, H)
			_mur_rondins(-0.62, 0.62, 2.25, H)
			_poteaux()
			for x in [-0.62, 0.62]:
				_boite(Vector3(0.1, 2.25, 0.34), Vector3(x, 1.125, 0), BOIS3)
		"porte":
			# Le pivot est sur le côté gauche
			for i in 4:
				_boite(Vector3(0.28, 2.18, 0.08), Vector3(0.15 + i * 0.29, 1.1, 0), BOIS2 if i % 2 == 0 else BOIS)
			for y in [0.5, 1.7]:
				_boite(Vector3(1.1, 0.14, 0.12), Vector3(0.58, y, 0), BOIS3)
			_boite(Vector3(0.05, 0.2, 0.2), Vector3(1.02, 1.1, 0), Color(0.2, 0.2, 0.22))
			_solide(Vector3(1.16, 2.2, 0.12), Vector3(0.58, 1.1, 0))
		"toit":
			var l := sqrt(G * G + 1.6 * 1.6)
			var a := atan2(1.6, G)
			for i in 6:
				_boite(Vector3(G / 6 - 0.01, 0.14, l + 0.3), Vector3(-G / 2 + (i + 0.5) * G / 6, 0.85, 0), PAILLE if i % 2 == 0 else PAILLE.darkened(0.15), Vector3(a, 0, 0))
			for x in [-1, 1]:
				_rondin(0.09, l, Vector3(x * (G / 2 - 0.15), 0.72, 0), BOIS3, Vector3(a + PI / 2, 0, 0))
			_solide(Vector3(G, 0.2, l), Vector3(0, 0.82, 0), Vector3(a, 0, 0))
		"escalier":
			var n := 9
			for i in n:
				_boite(Vector3(1.6, 0.1, 0.42), Vector3(0, (i + 1) * H / n - 0.05, G / 2 - (i + 0.5) * G / n), BOIS2 if i % 2 == 0 else BOIS)
			var l2 := sqrt(G * G + H * H)
			var a2 := atan2(H, G)
			for x in [-0.75, 0.75]:
				_boite(Vector3(0.1, 0.24, l2), Vector3(x, H / 2 - 0.08, 0), BOIS3, Vector3(a2, 0, 0))
			_solide(Vector3(1.6, 0.12, l2 + 0.1), Vector3(0, H / 2 + 0.05, 0), Vector3(a2, 0, 0))
		"palissade", "#palissade":
			var alea := RandomNumberGenerator.new()
			alea.seed = 7
			for i in 8:
				var h := alea.randf_range(2.3, 2.7)
				var x := -G / 2 + (i + 0.5) * G / 8
				_rondin(0.19, h + 0.6, Vector3(x, h / 2 - 0.3, 0), [BOIS, BOIS2, BOIS3][i % 3])
				_rondin(0.19, 0.5, Vector3(x, h + 0.25, 0), BOIS2.lightened(0.1), Vector3.ZERO, true)
			for y in [0.7, 1.9]:
				_rondin(0.07, G, Vector3(0, y, 0.2), BOIS3, Vector3(0, 0, PI / 2))
			_solide(Vector3(G, 3.4, 0.4), Vector3(0, 1.1, 0))
		"pieux":
			for i in 7:
				_rondin(0.09, 1.7, Vector3(-1.2 + i * 0.4, 0.55, 0.15), BOIS if i % 2 == 0 else BOIS2, Vector3(0.8, 0, 0.12 * (i % 3 - 1)), true)
			_rondin(0.12, 2.8, Vector3(0, 0.35, 0.0), BOIS3, Vector3(0, 0, PI / 2))
			_solide(Vector3(2.8, 0.9, 0.5), Vector3(0, 0.4, 0.1))
		"barbeles":
			for x in [-1.42, 0.0, 1.42]:
				for c in [-1, 1]:
					_rondin(0.045, 1.25, Vector3(x, 0.36, 0), BOIS3, Vector3(c * 0.62, 0, 0))
			var n := 150
			for i in n:
				var a := i * TAU / 15.0
				var a2 := (i + 1) * TAU / 15.0
				var p := Vector3(-1.5 + i * 3.0 / n, 0.42 + sin(a) * 0.36, cos(a) * 0.36)
				var q := Vector3(-1.5 + (i + 1) * 3.0 / n, 0.42 + sin(a2) * 0.36, cos(a2) * 0.36)
				var b := Basis(Quaternion(Vector3.UP, (q - p).normalized()))
				_ajout_rondin(Transform3D(b, (p + q) / 2.0), 0.009, p.distance_to(q) * 1.04, FER)
				if i % 2 == 0:
					_boite(Vector3(0.09, 0.012, 0.012), p, FER.lightened(0.15), Vector3(a, a * 0.7, 0.6))
			for y in [0.42, 0.75]:
				_rondin(0.008, 3.0, Vector3(0, y, 0), FER, Vector3(0, 0, PI / 2))
			_solide(Vector3(3.0, 0.8, 0.75), Vector3(0, 0.4, 0))
		"pointes":
			for k in 4:
				var z := -0.6 + k * 0.4
				_boite(Vector3(2.9, 0.05, 0.3), Vector3(0.04 * (k % 2), 0.05, z), [BOIS, BOIS2, BOIS3][k % 3], Vector3(0, 0.02 * (k % 3 - 1), 0))
				for i in 13:
					_clou(Vector3(-1.32 + i * 0.22 + 0.06 * (k % 2), 0.07, z + 0.07 * (1 if i % 2 else -1)), 0.17, 0.014, FER.lightened(0.15 * (i % 2)), Vector3(0.16 * sin(i * 2.1 + k), 0, 0.16 * cos(i * 1.3 + k)))
			for x in [-1.1, 1.1]:
				_boite(Vector3(0.16, 0.04, 1.55), Vector3(x, 0.015, 0), BOIS3)
			_solide(Vector3(2.9, 0.16, 1.6), Vector3(0, 0.08, 0))
		"machoires", "#machoires_socle":
			_boite(Vector3(0.16, 0.03, 1.0), Vector3(0, 0.03, 0), FER.darkened(0.2))
			_boite(Vector3(1.0, 0.03, 0.09), Vector3(0, 0.03, 0), FER.darkened(0.2))
			_rondin(0.12, 0.025, Vector3(0, 0.075, 0), ROUILLE)
			for c in [-1, 1]:
				_rondin(0.035, 0.2, Vector3(0, 0.07, c * 0.43), FER, Vector3(PI / 2, 0, 0))
				_boite(Vector3(0.05, 0.05, 0.22), Vector3(c * 0.06, 0.05, 0.36), ROUILLE, Vector3(0.2, 0, 0))
			for i in 7:          # la chaîne et son piquet
				_boite(Vector3(0.07, 0.02, 0.035), Vector3(0.52 + i * 0.065, 0.03, 0.03 * sin(i * 1.4)), FER, Vector3(PI / 2 * (i % 2), 0.3 * cos(i), 0))
			_rondin(0.03, 0.3, Vector3(0.98, 0.06, 0), ROUILLE)
			if type == "machoires":
				_machoire(Transform3D.IDENTITY)
				_machoire(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
			_solide(Vector3(1.0, 0.2, 1.0), Vector3(0, 0.1, 0))
		"#machoire":
			_machoire(Transform3D.IDENTITY)
		"balancier", "#balancier_portique":
			for x in [-1.5, 1.5]:
				_rondin(0.13, 3.5, Vector3(x, 1.4, 0), BOIS3)
				_solide(Vector3(0.28, 3.2, 0.28), Vector3(x, 1.55, 0))
				for c in [-1, 1]:
					_rondin(0.07, 1.9, Vector3(x, 0.75, c * 0.42), BOIS, Vector3(-c * 0.48, 0, 0))
				_rondin(0.15, 0.22, Vector3(x, 2.95, 0), PAILLE.darkened(0.25))
			_rondin(0.11, 3.5, Vector3(0, PIVOT + 0.12, 0), BOIS2, Vector3(0, 0, PI / 2))
			if type == "balancier":
				_tronc_balancier(Transform3D(Basis(Vector3.RIGHT, Pieges.LEVE), Vector3.UP * PIVOT))
		"#balancier_tronc":
			_tronc_balancier(Transform3D.IDENTITY)
		"alarme":
			for x in [-1.45, 1.45]:
				_rondin(0.045, 1.0, Vector3(x, 0.35, 0), BOIS3, Vector3(0, 0, -signf(x) * 0.12))
			_rondin(0.01, 2.85, Vector3(0, 0.62, 0), PAILLE, Vector3(0, 0, PI / 2))
			for i in 7:
				var x := -1.2 + i * 0.4
				_rondin(0.006, 0.1, Vector3(x, 0.57, 0), PAILLE)
				_rondin(0.05, 0.13, Vector3(x, 0.46, 0), [FER.lightened(0.3), ROUILLE, Color(0.45, 0.16, 0.12)][i % 3], Vector3(0.12 * sin(i * 2.0), 0, 0.2 * cos(i * 1.7)))
			_solide(Vector3(2.9, 0.7, 0.2), Vector3(0, 0.35, 0))
		"fougasse":
			_rondin(0.29, 0.86, Vector3(0, 0.43, 0), Color(0.46, 0.13, 0.09))
			for y in [0.03, 0.3, 0.58, 0.85]:
				_rondin(0.305, 0.04, Vector3(0, y, 0), ROUILLE)
			_rondin(0.04, 0.06, Vector3(0.13, 0.89, 0), FER)
			_boite(Vector3(0.2, 0.12, 0.12), Vector3(-0.05, 0.93, 0.05), FER.darkened(0.3), Vector3(0, 0.4, 0))
			for c in [-1, 1]:
				_rondin(0.03, 0.4, Vector3(c * 1.5, 0.14, 0), BOIS3)
				_rondin(0.008, 1.24, Vector3(c * 0.9, 0.27, 0), PAILLE, Vector3(0, 0, PI / 2))
			_solide(Vector3(0.58, 0.9, 0.58), Vector3(0, 0.45, 0))
		"mine_sol":
			_rondin(0.42, 0.05, Vector3(0, 0.01, 0), Color(0.24, 0.17, 0.11))
			_rondin(0.24, 0.07, Vector3(0, 0.05, 0), Color(0.23, 0.26, 0.17))
			_rondin(0.09, 0.03, Vector3(0, 0.095, 0), ROUILLE)
			for i in 9:
				var a := i * 2.4
				_boite(Vector3(0.14, 0.05, 0.1), Vector3(cos(a) * (0.27 + 0.03 * (i % 4)), 0.04, sin(a) * (0.27 + 0.03 * (i % 4))), Color(0.3, 0.2, 0.13).darkened(0.08 * (i % 3)), Vector3(0.2, a, 0.15))
			_solide(Vector3(0.7, 0.15, 0.7), Vector3(0, 0.07, 0))
		"feu":
			for i in 9:
				var a := i * TAU / 9
				var s := SphereMesh.new()
				s.radius = 0.17
				s.height = 0.28
				s.radial_segments = 6
				s.rings = 3
				_ajout(s, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), 0.12, sin(a)) * Vector3(0.62, 1, 0.62)), PIERRE.darkened(0.1 * (i % 3)))
			for i in 5:
				var a := i * TAU / 5
				_rondin(0.07, 0.8, Vector3(cos(a) * 0.18, 0.28, sin(a) * 0.18), BOIS3, Vector3(sin(a) * 0.7, 0, -cos(a) * -0.7))
			_solide(Vector3(1.2, 0.35, 1.2), Vector3(0, 0.17, 0))
		"etabli":
			for i in 4:
				_boite(Vector3(2.0, 0.1, 0.23), Vector3(0, 0.95, -0.36 + i * 0.24), BOIS2 if i % 2 == 0 else BOIS)
			for x in [-0.85, 0.85]:
				for z in [-0.35, 0.35]:
					_boite(Vector3(0.13, 0.92, 0.13), Vector3(x, 0.46, z), BOIS3)
			_boite(Vector3(1.7, 0.07, 0.7), Vector3(0, 0.3, 0), BOIS)
			_boite(Vector3(0.3, 0.18, 0.18), Vector3(-0.7, 1.08, 0.2), Color(0.3, 0.32, 0.35))
			_boite(Vector3(0.5, 0.04, 0.12), Vector3(0.35, 1.02, 0.1), Color(0.55, 0.56, 0.58), Vector3(0, 0.5, 0))
			_rondin(0.03, 0.35, Vector3(0.7, 1.03, -0.15), BOIS3, Vector3(PI / 2, 0.7, 0))
			_solide(Vector3(2.0, 1.0, 1.0), Vector3(0, 0.5, 0))
		"couture":
			# Machine à pédale : plateau de bois, pieds de fonte, corps noir et volant
			var fonte := Color(0.10, 0.10, 0.11)
			var acier := Color(0.62, 0.63, 0.65)
			_boite(Vector3(1.5, 0.06, 0.62), Vector3(0, 0.80, 0), BOIS2)
			_boite(Vector3(1.38, 0.10, 0.5), Vector3(0, 0.73, 0), BOIS3)
			for x in [-0.55, 0.55]:
				_boite(Vector3(0.05, 0.05, 0.56), Vector3(x, 0.03, 0), fonte)
				_boite(Vector3(0.05, 0.05, 0.46), Vector3(x, 0.66, 0), fonte)
				for c in [-1, 1]:
					_boite(Vector3(0.045, 0.74, 0.045), Vector3(x, 0.35, 0), fonte, Vector3(c * 0.52, 0, 0))
			_rondin(0.02, 1.1, Vector3(0, 0.35, 0), fonte, Vector3(0, 0, PI / 2))
			_boite(Vector3(0.42, 0.03, 0.30), Vector3(0, 0.12, 0.03), fonte, Vector3(0.16, 0, 0))
			_rondin(0.19, 0.025, Vector3(0.46, 0.34, 0), fonte, Vector3(0, 0, PI / 2))
			# Le corps de la machine
			_boite(Vector3(0.52, 0.05, 0.20), Vector3(0.05, 0.855, 0), fonte)
			_boite(Vector3(0.11, 0.24, 0.12), Vector3(0.24, 0.99, 0), fonte)
			_boite(Vector3(0.44, 0.10, 0.10), Vector3(0.06, 1.12, 0), fonte)
			_boite(Vector3(0.09, 0.16, 0.10), Vector3(-0.15, 1.07, 0), fonte)
			_boite(Vector3(0.30, 0.012, 0.104), Vector3(0.06, 1.11, 0), Color(0.72, 0.56, 0.22))
			_rondin(0.008, 0.13, Vector3(-0.15, 0.94, 0), acier)
			_boite(Vector3(0.05, 0.012, 0.06), Vector3(-0.15, 0.885, 0.01), acier)
			_rondin(0.085, 0.03, Vector3(0.33, 1.10, 0), acier, Vector3(0, 0, PI / 2))
			_rondin(0.024, 0.07, Vector3(0.10, 1.205, 0), Color(0.62, 0.16, 0.13))
			# Ouvrage en cours, coupons pliés, bobines
			_boite(Vector3(0.40, 0.016, 0.44), Vector3(-0.28, 0.845, 0.06), Color(0.30, 0.36, 0.42), Vector3(0, 0.12, 0))
			for i in 3:
				_boite(Vector3(0.26, 0.05, 0.22), Vector3(-0.58, 0.86 + i * 0.05, -0.12), [Color(0.42, 0.26, 0.15), Color(0.55, 0.50, 0.38), Color(0.33, 0.38, 0.26)][i], Vector3(0, 0.08 * (i - 1), 0))
			for i in 3:
				_rondin(0.022, 0.06, Vector3(0.52 + i * 0.06, 0.86, 0.16 - i * 0.05), [Color(0.80, 0.76, 0.66), Color(0.20, 0.30, 0.42), Color(0.70, 0.52, 0.18)][i])
			_solide(Vector3(1.5, 1.1, 0.65), Vector3(0, 0.55, 0))
		"four":
			_boite(Vector3(1.5, 0.35, 1.4), Vector3(0, 0.17, 0), PIERRE.darkened(0.2))
			for r in 4:
				for k in 8:
					var a := (k + 0.5 * (r % 2)) * TAU / 8
					if r < 2 and absf(angle_difference(a, PI / 2)) < 0.45:
						continue
					_boite(Vector3(0.5, 0.33, 0.3), Vector3(cos(a) * (0.58 - r * 0.05), 0.5 + r * 0.33, sin(a) * (0.58 - r * 0.05)), PIERRE.darkened(0.07 * ((k + r) % 3)), Vector3(0, -a + PI / 2, 0))
			_rondin(0.25, 0.9, Vector3(0, 1.95, 0), PIERRE.darkened(0.25))
			_boite(Vector3(0.5, 0.35, 0.1), Vector3(0, 0.55, 0.35), Color(1.0, 0.45, 0.1))
			_solide(Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))
		"coffre":
			_boite(Vector3(1.2, 0.6, 0.75), Vector3(0, 0.32, 0), BOIS2)
			_boite(Vector3(1.26, 0.22, 0.81), Vector3(0, 0.72, 0), BOIS)
			for x in [-0.45, 0.45]:
				_boite(Vector3(0.1, 0.84, 0.84), Vector3(x, 0.43, 0), Color(0.28, 0.29, 0.31))
			_boite(Vector3(0.16, 0.2, 0.06), Vector3(0, 0.6, 0.41), Color(0.7, 0.6, 0.25))
			_solide(Vector3(1.26, 0.84, 0.81), Vector3(0, 0.42, 0))
		"poteau":
			_rondin(0.13, 2.9, Vector3(0, 1.4, 0), BOIS3)
			for y in [0.95, 1.02, 1.09, 1.35, 1.42]:      # la corde enroulée
				_rondin(0.15, 0.05, Vector3(0, y, 0), PAILLE.lightened(0.1))
			for k in 6:
				_boite(Vector3(0.24, 0.2, 0.2), Vector3(cos(k * TAU / 6) * 0.26, 0.06, sin(k * TAU / 6) * 0.26), PIERRE.darkened(0.06 * (k % 3)), Vector3(0.2 * k, k, 0))
			_solide(Vector3(0.24, 2.8, 0.24), Vector3(0, 1.4, 0))
		"cellule":
			_boite(Vector3(G, 0.12, G), Vector3(0, 0.05, 0), PIERRE)
			_boite(Vector3(G - 0.3, 0.02, G - 0.3), Vector3(0, 0.115, 0), PAILLE.darkened(0.35))
			_solide(Vector3(G, 0.12, G), Vector3(0, 0.05, 0))
			for x in [-1, 1]:
				for z in [-1, 1]:
					_boite(Vector3(0.18, 2.5, 0.18), Vector3(x * 1.41, 1.25, z * 1.41), BOIS3)
			for k in 4:
				var b := Basis(Vector3.UP, k * PI / 2)
				for y in [0.2, 1.3, 2.4]:
					_boite(b.x.abs() * (G - 0.2) + b.z.abs() * 0.07 + Vector3(0, 0.07, 0), b * Vector3(0, y, 1.41), FER)
				for i in 13:
					_boite(Vector3(0.035, 2.25, 0.035), b * Vector3(-1.2 + i * 0.2, 1.3, 1.41), FER.lightened(0.05 * (i % 2)))
				_solide(b.x.abs() * G + b.z.abs() * 0.12 + Vector3(0, 2.5, 0), b * Vector3(0, 1.25, 1.41))
			for i in 9:
				_boite(Vector3(0.05, 0.04, G - 0.1), Vector3(-1.2 + i * 0.3, 2.45, 0), FER)
			# La porte : un cadre plus épais et sa serrure
			for x in [-0.5, 0.5]:
				_boite(Vector3(0.09, 2.2, 0.1), Vector3(x, 1.3, 1.43), ROUILLE)
			for y in [0.25, 2.35]:
				_boite(Vector3(1.09, 0.09, 0.1), Vector3(0, y, 1.43), ROUILLE)
			_boite(Vector3(0.2, 0.26, 0.1), Vector3(0.38, 1.2, 1.47), Color(0.55, 0.45, 0.2))
			for q: Array in [[-0.8, -0.65], [0.8, -0.65]]:      # deux paillasses
				_boite(Vector3(0.75, 0.1, 1.3), Vector3(q[0], 0.15, q[1]), PAILLE)
		"torchere":
			_rondin(0.07, 2.0, Vector3(0, 1.0, 0), BOIS3)
			_rondin(0.13, 0.3, Vector3(0, 2.05, 0), Color(0.25, 0.22, 0.2))
			_solide(Vector3(0.2, 2.1, 0.2), Vector3(0, 1.05, 0))
		"lit":
			_boite(Vector3(1.2, 0.16, 2.2), Vector3(0, 0.3, 0), BOIS)
			for x in [-0.55, 0.55]:
				for z in [-1.0, 1.0]:
					_boite(Vector3(0.12, 0.6, 0.12), Vector3(x, 0.3, z), BOIS3)
			_boite(Vector3(1.1, 0.16, 2.0), Vector3(0, 0.44, 0), PAILLE)
			_boite(Vector3(1.12, 0.1, 1.3), Vector3(0, 0.52, 0.35), Color(0.36, 0.2, 0.18))
			_boite(Vector3(0.8, 0.14, 0.4), Vector3(0, 0.58, -0.72), Color(0.75, 0.72, 0.62))
			_solide(Vector3(1.2, 0.6, 2.2), Vector3(0, 0.3, 0))
		"potager":
			# Carré de terre bordé de rondins ; la terre et les plantes sont ajoutées par Cultures
			_boite(Vector3(G - 0.1, 0.9, G - 0.1), Vector3(0, -0.4, 0), Color(0.24, 0.17, 0.11))
			for c in [-1, 1]:
				_rondin(0.08, G, Vector3(0, 0.05, c * (G / 2 - 0.07)), BOIS if c > 0 else BOIS2, Vector3(0, 0, PI / 2))
				_rondin(0.08, G, Vector3(c * (G / 2 - 0.07), 0.05, 0), BOIS2 if c > 0 else BOIS, Vector3(PI / 2, 0, 0))
				for z in [-1, 1]:
					_rondin(0.07, 0.6, Vector3(c * (G / 2 - 0.07), -0.08, z * (G / 2 - 0.07)), BOIS3)
			_solide(Vector3(G, 1.0, G), Vector3(0, -0.4, 0))
		"#terre":
			# Billons où l'on sème
			for i in 5:
				_boite(Vector3(2.66, 0.12, 0.40), Vector3(0, 0.07, -1.08 + i * 0.54), Color(0.3, 0.2, 0.13))
				_boite(Vector3(2.66, 0.12, 0.24), Vector3(0, 0.09, -1.08 + i * 0.54), Color(0.3, 0.2, 0.13))
		"recuperateur":
			# Tonneau ouvert sous une toile tendue en entonnoir
			for i in 16:
				var a := i * TAU / 16
				_boite(Vector3(0.185, 1.05, 0.05), Vector3(sin(a) * 0.45, 0.55, cos(a) * 0.45), BOIS2 if i % 2 == 0 else BOIS, Vector3(0, a, 0))
				for y in [0.22, 0.88]:
					_boite(Vector3(0.2, 0.06, 0.02), Vector3(sin(a) * 0.48, y, cos(a) * 0.48), Color(0.28, 0.29, 0.31), Vector3(0, a, 0))
			_rondin(0.43, 0.06, Vector3(0, 0.08, 0), BOIS3)
			for x in [-0.95, 0.95]:
				for z in [-0.95, 0.95]:
					_rondin(0.055, 2.3, Vector3(x, 1.05, z), BOIS3)
			for c in [-1, 1]:
				_rondin(0.035, 1.95, Vector3(0, 2.05, c * 0.95), BOIS, Vector3(0, 0, PI / 2))
				_rondin(0.035, 1.95, Vector3(c * 0.95, 2.05, 0), BOIS2, Vector3(PI / 2, 0, 0))
			_toile(0.95, 2.05, 0.10, 1.42, Color(0.62, 0.57, 0.46))
			_solide(Vector3(1.0, 1.1, 1.0), Vector3(0, 0.55, 0))
			for x in [-0.95, 0.95]:
				for z in [-0.95, 0.95]:
					_solide(Vector3(0.12, 2.3, 0.12), Vector3(x, 1.05, z))
		"elevage", "#elevage_centre":
			# Mangeoire au milieu, abri de paille au fond ; la clôture suit le terrain (voir Structures._cloturer)
			_construire("mangeoire")
			for x in [-2.0, 2.0]:
				_rondin(0.09, 2.7, Vector3(x, 1.05, -5.4), BOIS3)
				_rondin(0.09, 3.1, Vector3(x, 1.25, -3.2), BOIS3)
				_solide(Vector3(0.2, 2.6, 0.2), Vector3(x, 1.1, -5.4))
				_solide(Vector3(0.2, 2.9, 0.2), Vector3(x, 1.2, -3.2))
			for i in 9:
				_boite(Vector3(0.56, 0.06, 2.9), Vector3(-2.2 + i * 0.55, 2.58, -4.3), PAILLE.darkened(0.06 * (i % 3)), Vector3(-0.17, 0, 0))
			for k in 4:
				_boite(Vector3(4.1, 0.34, 0.06), Vector3(0, 0.45 + k * 0.42, -5.45), BOIS if k % 2 else BOIS2)
			for k in 40:
				var a := k * 2.39996
				var r := sqrt((k + 0.5) / 40.0)
				_boite(Vector3(0.5, 0.03, 0.05), Vector3(cos(a) * r * 1.7, 0.04, -4.3 + sin(a) * r * 0.9), PAILLE.lightened(0.05 * (k % 4)), Vector3(0, k * 1.9, 0))
			if type == "elevage":
				for t: Transform3D in Structures.cloture_elevage():
					for x in [-1.5, 0.0, 1.5]:
						_ajout_rondin(t * Transform3D(Basis(), Vector3(x, 0.55, 0)), 0.07, 1.25, BOIS3)
					for y in [0.42, 0.88]:
						_ajout_rondin(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, y, 0.05)), 0.045, 3.1, BOIS2)
		"garage":
			_garage()
		"mangeoire":
			# Auge en planches, garnie de paille, sur deux chevalets
			_boite(Vector3(2.0, 0.07, 0.5), Vector3(0, 0.36, 0), BOIS)
			for z in [-0.32, 0.32]:
				_boite(Vector3(2.1, 0.36, 0.06), Vector3(0, 0.52, z), BOIS2, Vector3(signf(z) * 0.3, 0, 0))
			for x in [-1.0, 1.0]:
				_boite(Vector3(0.07, 0.42, 0.66), Vector3(x, 0.5, 0), BOIS3)
			for x in [-0.75, 0.75]:
				for z in [-0.24, 0.24]:
					_rondin(0.05, 0.42, Vector3(x, 0.2, z), BOIS3, Vector3(-signf(z) * 0.25, 0, 0))
			_boite(Vector3(1.85, 0.2, 0.46), Vector3(0, 0.5, 0), PAILLE)
			for k in 9:
				_boite(Vector3(0.5, 0.025, 0.03), Vector3(-0.8 + k * 0.2, 0.62, 0.1 * sin(k * 2.3)), PAILLE.lightened(0.15), Vector3(0, k * 1.1, 0.15 * cos(k * 1.7)))
			_solide(Vector3(2.1, 0.7, 0.75), Vector3(0, 0.35, 0))
		"cloture":
			for x in [-1.5, 0.0, 1.5]:
				_rondin(0.07, 1.25, Vector3(x, 0.55, 0), BOIS3)
			for y in [0.42, 0.88]:
				_rondin(0.045, 3.1, Vector3(0, y, 0.05), BOIS if y < 0.5 else BOIS2, Vector3(0, 0, PI / 2 + (0.02 if y < 0.5 else -0.015)))
			_solide(Vector3(3.0, 1.15, 0.16), Vector3(0, 0.55, 0))
		"#litiere":
			# Couche de paille où un animal blessé se repose
			for q: Array in [[0.62, -0.38, 0.06], [0.7, 0.05, 0.075], [0.6, 0.42, 0.05]]:
				_rondin(q[0], q[2], Vector3(0.05, q[2] / 2.0, q[1]), PAILLE.darkened(0.08))
			for k in 90:
				var a := k * 2.39996          # angle d'or : des brins répartis sans motif visible
				var r := 0.95 * sqrt((k + 0.5) / 90.0)
				_boite(Vector3(0.34 + 0.16 * sin(k * 1.7), 0.018, 0.022), Vector3(cos(a) * r * 0.75, 0.075 - r * 0.04 + 0.012 * (k % 3), sin(a) * r), PAILLE.lightened(0.07 * (k % 4)), Vector3(0, k * 1.9, 0.12 * sin(k * 2.1)))
		"#etal":
			# Étal de marché : comptoir, auvent rayé et caisses de marchandises
			for i in 5:
				_boite(Vector3(3.4, 0.08, 0.2), Vector3(0, 0.98, -0.1 + i * 0.21), BOIS2 if i % 2 == 0 else BOIS)
			_boite(Vector3(3.3, 0.9, 0.08), Vector3(0, 0.48, 0.72), BOIS)
			for x in [-1.7, 1.7]:
				_rondin(0.07, 2.2, Vector3(x, 1.1, 0.85), BOIS3)
				_rondin(0.07, 2.7, Vector3(x, 1.35, -1.5), BOIS3)
				_boite(Vector3(0.08, 0.9, 0.9), Vector3(x * 0.96, 0.48, 0.3), BOIS3)
			for i in 9:
				_boite(Vector3(0.44, 0.04, 2.75), Vector3(-1.76 + i * 0.44, 2.45, -0.3), Color(0.52, 0.18, 0.14) if i % 2 == 0 else Color(0.72, 0.68, 0.56), Vector3(0.2, 0, 0))
			for q: Array in [[-1.1, Color(0.62, 0.20, 0.16)], [-0.45, Color(0.40, 0.48, 0.20)], [0.2, Color(0.74, 0.52, 0.20)]]:
				_boite(Vector3(0.5, 0.2, 0.42), Vector3(q[0], 1.12, 0.35), BOIS3, Vector3(0.2, 0, 0))
				for k in 6:
					var s := SphereMesh.new()
					s.radius = 0.085
					s.height = 0.17
					s.radial_segments = 8
					s.rings = 4
					_ajout(s, Transform3D(Basis(), Vector3(q[0] - 0.15 + (k % 3) * 0.15, 1.24 - (k / 3) * 0.035, 0.27 + (k / 3) * 0.16)), q[1])
			_boite(Vector3(0.34, 0.26, 0.26), Vector3(1.15, 1.15, 0.25), Color(0.30, 0.31, 0.34))
			_solide(Vector3(3.4, 1.1, 1.0), Vector3(0, 0.55, 0.32))
			for x in [-1.7, 1.7]:
				_solide(Vector3(0.2, 2.6, 0.2), Vector3(x, 1.3, -1.5))
		"cage":
			for i in 7:
				for s in [-1.4, 1.4]:
					if s < 0 or absi(i - 3) > 1:
						_rondin(0.06, 2.4, Vector3(-1.4 + i * 0.466, 1.2, s), BOIS3)
					_rondin(0.06, 2.4, Vector3(s, 1.2, -1.4 + i * 0.466), BOIS)
			for y in [0.08, 2.4]:
				for s in [-1.4, 1.4]:
					_rondin(0.09, 3.0, Vector3(0, y, s), BOIS3, Vector3(0, 0, PI / 2))
					_rondin(0.09, 3.0, Vector3(s, y, 0), BOIS3, Vector3(PI / 2, 0, 0))
			for i in 5:
				_rondin(0.05, 2.9, Vector3(0, 2.45, -1.0 + i * 0.5), BOIS3, Vector3(0, 0, PI / 2))
			_solide(Vector3(3.0, 2.6, 0.2), Vector3(0, 1.2, -1.4))
			for s in [-1.4, 1.4]:
				_solide(Vector3(0.2, 2.6, 3.0), Vector3(s, 1.2, 0))
				_solide(Vector3(0.7, 2.6, 0.2), Vector3(s * 0.78, 1.2, 1.4))
			_solide(Vector3(3.0, 0.2, 3.0), Vector3(0, 2.5, 0))
		"cage_porte":
			for i in 5:
				_rondin(0.055, 2.3, Vector3(0.12 + i * 0.32, 1.2, 0), BOIS2)
			for y in [0.4, 2.0]:
				_boite(Vector3(1.5, 0.12, 0.1), Vector3(0.75, y, 0), BOIS3)
			_solide(Vector3(1.5, 2.4, 0.15), Vector3(0.75, 1.2, 0))
