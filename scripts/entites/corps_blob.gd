class_name CorpsBlob
extends Node3D
## Le corps d'un blob, fabriqué et animé par le code : pas de modèle ni d'animation à charger.
## Il regarde vers +Z et mesure environ un mètre.

const COULEURS := {
	"violet": Color(0.40, 0.27, 0.53), "vert": Color(0.33, 0.49, 0.25), "bleu": Color(0.21, 0.42, 0.53),
	"orange": Color(0.70, 0.39, 0.18), "rose": Color(0.66, 0.35, 0.44), "jaune": Color(0.70, 0.57, 0.22), "gris": Color(0.40, 0.45, 0.46),
}
const METAL := Color(0.36, 0.37, 0.40)
const OUTILS := {"bois": "hache_pierre", "mine": "pioche_pierre", "atelier": "massue", "jardin": "pelle", "elevage": "fourche"}

static var _maille_corps: ArrayMesh
static var _peaux := {}
static var _formes := {}         # les mêmes formes servent à tous les blobs : la carte graphique les dessine d'un coup

var couleur := Color.WHITE
var teinte_libre = null         # couleur hors des sept teintes des gentils blobs
var yeux := 1
var tout := Node3D.new()        # écrasement et bonds, pivot aux pieds
var bascule := Node3D.new()     # roulades, pivot au centre du corps
var tete := Node3D.new()
var _bras := {}
var _jambes := {}
var _paupieres: Array[Node3D] = []
var _iris: Array[Node3D] = []
var _bouche: Node3D
var _antennes: Array[Node3D] = []
var _main: Node3D
var _coiffe: Node3D
var _sac: Node3D
var _metier := "-"

var _t := randf() * 10.0
var _pas := 0.0
var _cligne := 1.0
var _parle := 0.0
var _gifle := 0.0
var _roule := 0.0
var _allonge := 0.0
var _ecrase := 0.0
var _v_ecrase := 0.0
var regard := Vector2.ZERO      # x sur le côté, y vers le haut
var _regard := Vector2.ZERO


func construire(teinte: String, nb_yeux: int, antennes: int) -> void:
	couleur = teinte_libre if teinte_libre != null else COULEURS.get(teinte, COULEURS["violet"])
	yeux = nb_yeux
	add_child(tout)
	bascule.position.y = 0.42
	tout.add_child(bascule)
	tete.position.y = -0.42
	bascule.add_child(tete)
	_piece(tete, _corps(), Vector3.ZERO, true)
	_visage()
	for i in antennes:
		var p := Node3D.new()
		p.position = Vector3(0 if antennes == 1 else (i * 2 - 1) * 0.09, 0.87, -0.02)
		p.rotation.z = 0.0 if antennes == 1 else (0.35 if i == 0 else -0.35)
		tete.add_child(p)
		_piece(p, Modeles._cyl(0.009, 0.02, 0.17), Vector3(0, 0.08, 0))
		_piece(p, _boule(0.038), Vector3(0, 0.18, 0), false, Modeles.materiau(couleur.lightened(0.45), 0.9))
		_antennes.append(p)
	for c: int in [-1, 1]:
		var b := Node3D.new()
		b.position = Vector3(c * 0.255, 0.50, 0.02)
		tete.add_child(b)
		_piece(b, _capsule(0.036, 0.30), Vector3(0, -0.12, 0))
		_piece(b, _boule(0.055), Vector3(0, -0.27, 0))
		for d in 3:
			_piece(b, _boule(0.024), Vector3((d - 1) * 0.036, -0.315, 0.012 * (1 - absi(d - 1))))
		_bras[c] = b
		var j := Node3D.new()
		j.position = Vector3(c * 0.115, 0.15, 0)
		tete.add_child(j)
		_piece(j, _capsule(0.05, 0.16), Vector3(0, -0.06, 0))
		var pied := _piece(j, _boule(0.075), Vector3(0, -0.115, 0.035))
		pied.scale = Vector3(1.0, 0.5, 1.45)
		_jambes[c] = j
	# Un fer d'esclave au poignet, chaîne brisée
	var fer := TorusMesh.new()
	fer.inner_radius = 0.040
	fer.outer_radius = 0.062
	fer.rings = 14
	fer.ring_segments = 6
	_piece(_bras[1], fer, Vector3(0, -0.20, 0), false, Modeles.materiau(METAL))
	var maillon := TorusMesh.new()
	maillon.inner_radius = 0.014
	maillon.outer_radius = 0.026
	maillon.rings = 8
	maillon.ring_segments = 5
	for i in 2:
		var m := _piece(_bras[1], maillon, Vector3(0.062, -0.235 - i * 0.034, 0), false, Modeles.materiau(METAL))
		m.rotation = Vector3(PI / 2, i * PI / 2, 0)
	_main = Node3D.new()
	_main.position = Vector3(0, -0.28, 0.02)
	_bras[-1].add_child(_main)
	# Baluchon de porteur, visible quand il transporte quelque chose
	_sac = Node3D.new()
	_sac.position = Vector3(0, 0.50, -0.29)
	tete.add_child(_sac)
	var toile := Modeles.materiau(Color(0.50, 0.41, 0.27))
	_piece(_sac, _boule(0.19), Vector3.ZERO, false, toile).scale = Vector3(1.0, 1.05, 0.8)
	_piece(_sac, Modeles._cyl(0.07, 0.035, 0.09), Vector3(0, 0.21, 0), false, toile)
	_sac.visible = false
	equiper("")


func _piece(parent: Node3D, m: Mesh, p: Vector3, dessin := false, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	# Doigts, reflets et maillons ne se voient que de près : inutile de les dessiner au loin
	var grand := m.get_aabb().get_longest_axis_size()
	mi.visibility_range_end = 20.0 if grand < 0.07 else (45.0 if grand < 0.12 else 140.0)
	if grand < 0.12:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mat == null:
		mi.material_override = _peau(dessin)
		mi.set_instance_shader_parameter("couleur", couleur)
	else:
		mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _peau(dessin: bool) -> ShaderMaterial:
	if not _peaux.has(dessin):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/blob.gdshader")
		m.set_shader_parameter("dessin", 1.0 if dessin else 0.0)
		_peaux[dessin] = m
	return _peaux[dessin]


static func _boule(r: float) -> SphereMesh:
	var cle := "boule %.4f" % r
	if _formes.has(cle):
		return _formes[cle]
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 18
	s.rings = 10
	_formes[cle] = s
	return s


static func _rond(haut: float, bas: float, h: float) -> CylinderMesh:
	var cle := "rond %.4f %.4f %.4f" % [haut, bas, h]
	if _formes.has(cle):
		return _formes[cle]
	var c := CylinderMesh.new()
	c.top_radius = haut
	c.bottom_radius = bas
	c.height = h
	c.radial_segments = 24
	c.rings = 1
	_formes[cle] = c
	return c


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var cle := "capsule %.4f %.4f" % [r, h]
	if _formes.has(cle):
		return _formes[cle]
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	_formes[cle] = c
	return c


## Rayon du corps à une hauteur donnée : une gélule un peu plus large en bas.
static func rayon(y: float) -> float:
	var u := clampf((y - 0.50) / 0.41, -1.0, 1.0)
	return 0.262 * pow(1.0 - pow(absf(u), 2.6), 0.5) * (1.0 - 0.10 * u)


static func _corps() -> ArrayMesh:
	if _maille_corps:
		return _maille_corps
	const COTES := 32
	const ETAGES := 26
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in ETAGES + 1:
		var y := 0.50 - cos(e * PI / ETAGES) * 0.41
		var r := rayon(y)
		for c in COTES:
			var a := c * TAU / COTES
			st.add_vertex(Vector3(sin(a) * r, y, cos(a) * r))
	for e in ETAGES:
		for c in COTES:
			var a := e * COTES + c
			var b := e * COTES + (c + 1) % COTES
			for i in [a, a + COTES, b, b, a + COTES, b + COTES]:
				st.add_index(i)
	st.generate_normals()
	_maille_corps = st.commit()
	return _maille_corps


func _visage() -> void:
	var places := {1: [[0.0, 0.665, 0.135]], 2: [[-0.098, 0.665, 0.098], [0.098, 0.665, 0.098]], 3: [[-0.125, 0.645, 0.074], [0.0, 0.725, 0.082], [0.125, 0.645, 0.074]]}
	var blanc := Modeles.materiau(Color(0.93, 0.92, 0.86))
	var noir := Modeles.materiau(Color(0.03, 0.03, 0.04))
	var teinte := Color.from_hsv(fposmod(couleur.h + 0.45, 1.0), 0.65, 0.6)
	for e: Array in places[yeux]:
		var r: float = e[2]
		var o := Node3D.new()
		var z := sqrt(maxf(pow(rayon(e[1]), 2) - e[0] * e[0], 0.0))
		o.position = Vector3(e[0], e[1], z - r * 0.38)
		tete.add_child(o)
		_piece(o, _boule(r), Vector3.ZERO, false, blanc)
		var pivot := Node3D.new()
		o.add_child(pivot)
		_piece(pivot, _boule(r * 0.52), Vector3(0, 0, r * 0.62), false, Modeles.materiau(teinte)).scale.z = 0.78
		_piece(pivot, _boule(r * 0.30), Vector3(0, 0, r * 0.90), false, noir).scale.z = 0.55
		_piece(pivot, _boule(r * 0.09), Vector3(r * 0.14, r * 0.16, r * 1.03), false, Modeles.materiau(Color.WHITE, 0.6))
		_iris.append(pivot)
		var dome := SphereMesh.new()
		dome.is_hemisphere = true
		dome.radius = r * 1.10
		dome.height = r * 1.10
		dome.radial_segments = 18
		dome.rings = 8
		var p := Node3D.new()
		o.add_child(p)
		_piece(p, dome, Vector3.ZERO)
		_paupieres.append(p)
	# La fameuse bouche ronde
	_bouche = Node3D.new()
	_bouche.position = Vector3(0, 0.415, rayon(0.415) - 0.006)
	_bouche.rotation.x = 0.06
	tete.add_child(_bouche)
	var levre := TorusMesh.new()
	levre.inner_radius = 0.040
	levre.outer_radius = 0.074
	levre.rings = 22
	levre.ring_segments = 10
	var l := _piece(_bouche, levre, Vector3.ZERO)
	l.rotation.x = PI / 2
	l.set_instance_shader_parameter("couleur", couleur.lerp(Color(0.75, 0.32, 0.36), 0.45))
	_piece(_bouche, _boule(0.054), Vector3.ZERO, false, Modeles.materiau(Color(0.10, 0.02, 0.05))).scale.z = 0.16
	_piece(_bouche, _boule(0.032), Vector3(0, -0.024, 0.004), false, Modeles.materiau(Color(0.72, 0.28, 0.34))).scale = Vector3(1.0, 0.6, 0.45)


## Donne au blob la coiffe et l'outil de son métier.
func equiper(metier: String) -> void:
	if metier == _metier:
		return
	_metier = metier
	Style.vider(_main)
	if _coiffe:
		_coiffe.queue_free()
	_coiffe = Node3D.new()
	_coiffe.position.y = 0.80
	tete.add_child(_coiffe)
	if OUTILS.has(metier):
		var mi := Modeles.objet(OUTILS[metier], 0.52)
		mi.basis = Basis(Vector3.RIGHT, 1.25).scaled(mi.scale)
		_main.add_child(mi)
	match metier:
		"bois":      # bonnet rouge
			var laine := Modeles.materiau(Color(0.62, 0.16, 0.13))
			_dome(0.205, 0.17, laine)
			_anneau(0.165, 0.225, 0.01, Modeles.materiau(Color(0.80, 0.76, 0.66)))
			_piece(_coiffe, _boule(0.05), Vector3(0, 0.19, 0), false, Modeles.materiau(Color(0.80, 0.76, 0.66)))
		"mine":      # casque à lampe
			var casque := Modeles.materiau(Color(0.80, 0.60, 0.14))
			_dome(0.215, 0.17, casque)
			_piece(_coiffe, _rond(0.25, 0.26, 0.022), Vector3(0, 0.01, 0.02), false, casque)
			var lampe := _piece(_coiffe, Modeles._cyl(0.045, 0.045, 0.05), Vector3(0, 0.09, 0.20), false, Modeles.materiau(Color(1.0, 0.93, 0.70), 2.0))
			lampe.rotation.x = PI / 2
		"jardin":    # chapeau de paille à ruban vert et sa fleur
			var paille := Modeles.materiau(Color(0.80, 0.70, 0.42))
			_piece(_coiffe, _rond(0.30, 0.33, 0.018), Vector3(0, 0.02, 0), false, paille)
			_dome(0.19, 0.13, paille)
			_anneau(0.175, 0.205, 0.045, Modeles.materiau(Color(0.24, 0.46, 0.18)))
			_piece(_coiffe, _boule(0.045), Vector3(0.14, 0.08, 0.14), false, Modeles.materiau(Color(0.85, 0.42, 0.55)))
		"elevage":   # béret brun
			var feutre := Modeles.materiau(Color(0.30, 0.22, 0.16))
			_piece(_coiffe, _rond(0.24, 0.20, 0.06), Vector3(0.02, 0.06, 0), false, feutre)
			_anneau(0.17, 0.205, 0.01, feutre)
			_piece(_coiffe, _boule(0.022), Vector3(0.02, 0.10, 0), false, feutre)
		"blober":    # maquillé en clown : perruque frisée, petit chapeau, nez rouge, joues rondes et collerette
			var frises := [Color(0.90, 0.35, 0.12), Color(0.95, 0.70, 0.15), Color(0.20, 0.55, 0.75)]
			for c: int in [-1, 1]:
				for k in 5:
					_piece(_coiffe, _boule(0.085 - 0.006 * (k % 2)), Vector3(c * (0.20 + 0.035 * sin(k * 1.3)), 0.075 - k * 0.055, 0.06 - k * 0.05), false, Modeles.materiau(frises[k % 3]))
				var joue := _piece(_coiffe, _boule(0.05), Vector3(c * 0.165, 0.475 - 0.80, 0.0), false, Modeles.materiau(Color(0.92, 0.40, 0.45)))
				joue.position.z = sqrt(maxf(pow(rayon(0.475), 2) - 0.165 * 0.165, 0.0)) - 0.008
				joue.scale.z = 0.45
			var nez := _piece(_coiffe, _boule(0.052), Vector3(0, 0.515 - 0.80, rayon(0.515) + 0.025), false, Modeles.materiau(Color(0.88, 0.08, 0.08), 0.25))
			nez.scale = Vector3.ONE
			var feutre := Modeles.materiau(Color(0.22, 0.50, 0.28))
			var chapeau := Node3D.new()
			chapeau.position = Vector3(0.05, 0.10, 0)
			chapeau.rotation.z = -0.22
			_coiffe.add_child(chapeau)
			_piece(chapeau, _rond(0.13, 0.13, 0.014), Vector3.ZERO, false, feutre)
			_piece(chapeau, _rond(0.075, 0.085, 0.12), Vector3(0, 0.06, 0), false, feutre)
			_piece(chapeau, _rond(0.088, 0.088, 0.025), Vector3(0, 0.02, 0), false, Modeles.materiau(frises[1]))
			var plis := Modeles.materiau(Color(0.94, 0.92, 0.86))
			for k in 14:
				var a := k * TAU / 14
				_piece(_coiffe, _boule(0.055), Vector3(sin(a) * 0.262, 0.30 - 0.80 + 0.018 * (k % 2), cos(a) * 0.262), false, plis if k % 2 == 0 else Modeles.materiau(frises[(k / 2) % 3]))
		"tout":      # bandeau d'ouvrier
			_anneau(0.185, 0.215, 0.0, Modeles.materiau(Color(0.70, 0.22, 0.14)))
		"cueillette": # chapeau de paille
			var paille := Modeles.materiau(Color(0.74, 0.62, 0.32))
			_piece(_coiffe, _rond(0.33, 0.35, 0.018), Vector3(0, 0.02, 0), false, paille)
			_dome(0.19, 0.15, paille)
			_anneau(0.175, 0.205, 0.045, Modeles.materiau(Color(0.45, 0.20, 0.15)))
		"atelier":   # lunettes de soudeur sur le front
			var cuir := Modeles.materiau(Color(0.27, 0.18, 0.12))
			_anneau(0.185, 0.222, 0.0, cuir)
			for c: int in [-1, 1]:
				var v := _piece(_coiffe, Modeles._cyl(0.055, 0.06, 0.05), Vector3(c * 0.07, 0.0, 0.20), false, Modeles.materiau(METAL))
				v.rotation.x = PI / 2
				var w := _piece(_coiffe, Modeles._cyl(0.043, 0.043, 0.052), Vector3(c * 0.07, 0.0, 0.203), false, Modeles.materiau(Color(0.25, 0.60, 0.50), 0.4))
				w.rotation.x = PI / 2
		"entretien": # fichu noué
			var tissu := Modeles.materiau(Color(0.30, 0.42, 0.55))
			_dome(0.208, 0.14, tissu)
			for c: int in [-1, 1]:
				var n := _piece(_coiffe, _boule(0.05), Vector3(c * 0.055, 0.02, -0.21), false, tissu)
				n.scale = Vector3(1.3, 0.7, 0.5)
				n.rotation.z = c * -0.6


func _dome(r: float, h: float, mat: Material) -> void:
	var d := SphereMesh.new()
	d.is_hemisphere = true
	d.radius = r
	d.height = h
	d.radial_segments = 20
	d.rings = 8
	_piece(_coiffe, d, Vector3.ZERO, false, mat)


func _anneau(interieur: float, exterieur: float, y: float, mat: Material) -> void:
	var t := TorusMesh.new()
	t.inner_radius = interieur
	t.outer_radius = exterieur
	t.rings = 22
	t.ring_segments = 8
	_piece(_coiffe, t, Vector3(0, y, 0), false, mat)


# ============================================================ Gestes ponctuels

func parler(duree: float) -> void:
	_parle = duree


## Un coup reçu : il s'écrase comme de la gelée puis reprend sa forme.
func gifler(force: float) -> void:
	_gifle = 1.0
	_v_ecrase = -9.0 * force


# ============================================================ Animation

## charge : 0 (rien) à 3 (plein). parle, travail et sommeil viennent de l'état.
func animer(delta: float, etat: String, allure: float, charge: int) -> void:
	_t += delta
	_gifle = maxf(_gifle - delta * 1.6, 0.0)
	_parle = maxf(_parle - delta, 0.0)
	var court := etat == "course"
	var bouge := etat in ["marche", "course"] and allure > 0.15
	_pas += delta * (allure * 5.2 if bouge else 0.0)
	var sp := sin(_pas)
	# Ressort d'écrasement : rebondit autour de la forme normale
	_v_ecrase += (-_ecrase * 170.0 - _v_ecrase * 9.0) * delta
	_ecrase = clampf(_ecrase + _v_ecrase * delta, -0.5, 0.5)
	var souffle := sin(_t * (1.3 if etat == "dort" else 2.4)) * (0.045 if etat == "dort" else 0.016)
	var e := _ecrase + souffle
	var saut := 0.0
	if bouge:
		saut = absf(sp) * (0.10 if court else 0.035)
		e += cos(_pas * 2.0) * (-0.05 if court else -0.02)
	tout.scale = Vector3(1.0 - e * 0.55, 1.0 + e, 1.0 - e * 0.55)
	# Position du corps entier
	var couche := 1.0 if etat in ["dort", "assomme"] else 0.0
	_allonge = move_toward(_allonge, couche, delta * 4.0)
	var pose := smoothstep(0.0, 1.0, _allonge)
	if etat == "vole":
		_roule += delta * 11.0
	else:
		_roule = lerp_angle(_roule, 0.0, 1.0 - exp(-9.0 * delta))
	bascule.rotation = Vector3(-_roule - pose * 1.45, 0, sp * (0.13 if court else 0.09) if bouge else 0.0)
	bascule.position.y = 0.42 - pose * 0.15
	tout.position.y = saut
	# Bras et jambes
	var bg := Vector3(0.15, 0, 0.22 + sin(_t * 1.7) * 0.04)
	var bd := Vector3(0.15, 0, -0.22 - sin(_t * 1.7) * 0.04)
	var jg := 0.0
	var jd := 0.0
	var penche := 0.0
	if bouge:
		jg = sp * (0.95 if court else 0.6)
		jd = -jg
		if court:          # panique : les bras en l'air
			bg = Vector3(-2.75 + sin(_t * 23.0) * 0.35, 0, 0.45)
			bd = Vector3(-2.75 - sin(_t * 23.0) * 0.35, 0, -0.45)
			penche = 0.16
		else:
			bg.x -= sp * 0.55
			bd.x += sp * 0.55
	match etat:
		"frappe":          # coups d'outil réguliers
			var c := fposmod(_t * 0.92, 1.0)
			var coup := smoothstep(0.0, 0.55, c) if c < 0.55 else 1.0 - smoothstep(0.55, 0.70, c)
			bd = Vector3(lerpf(-0.5, -2.7, coup), 0, -0.05)
			bg = Vector3(lerpf(-0.4, -1.9, coup), 0, 0.15)
			penche = lerpf(0.24, -0.16, coup)
		"cueille":
			var c := sin(_t * 6.0)
			penche = 0.55
			bg = Vector3(-1.0 + c * 0.4, 0, 0.05)
			bd = Vector3(-1.0 - c * 0.4, 0, -0.05)
		"salue":
			bd = Vector3(-2.6, 0, -0.35 + sin(_t * 9.0) * 0.4)
		"assomme":
			bg = Vector3(-0.3, 0, 1.25)
			bd = Vector3(-0.3, 0, -1.25)
			jg = sin(_t * 13.0) * 0.18
			jd = -jg
		"vole":
			bg = Vector3(-1.6, 0, 1.2)
			bd = Vector3(-1.6, 0, -1.2)
			jg = 0.7
			jd = -0.7
	if charge > 0 and etat in ["marche", "repos"]:
		penche += 0.06 * charge
	var doux := 1.0 - exp(-(30.0 if etat in ["frappe", "course", "cueille"] else 12.0) * delta)
	_bras[1].rotation = (_bras[1].rotation as Vector3).lerp(bg, doux)
	_bras[-1].rotation = (_bras[-1].rotation as Vector3).lerp(bd, doux)
	_jambes[1].rotation.x = lerpf(_jambes[1].rotation.x, jg, doux)
	_jambes[-1].rotation.x = lerpf(_jambes[-1].rotation.x, jd, doux)
	tete.rotation.x = lerpf(tete.rotation.x, penche, doux)
	_sac.visible = charge > 0
	_sac.scale = Vector3.ONE * (0.55 + 0.22 * charge)
	_animer_visage(delta, etat)
	for i in _antennes.size():
		_antennes[i].rotation.x = sin(_t * 2.6 + i) * 0.10 - _ecrase * 1.6 - (0.5 if court else 0.0)


func _animer_visage(delta: float, etat: String) -> void:
	_cligne -= delta
	if _cligne < -0.13:
		_cligne = randf_range(1.2, 5.0)
	var ouvert := -0.35
	if etat == "dort":
		ouvert = 1.62
	elif _cligne < 0.0:
		ouvert = 1.62
	elif etat in ["assomme", "frappe"]:
		ouvert = 0.45
	elif etat == "repos":
		ouvert = 0.0
	for p in _paupieres:
		p.rotation.x = lerpf(p.rotation.x, ouvert, 1.0 - exp(-32.0 * delta))
	_regard = _regard.lerp(regard, 1.0 - exp(-8.0 * delta))
	for i in _iris.size():
		var r := Vector3(-_regard.y * 0.55, _regard.x * 0.6, 0)
		if etat == "assomme":      # les yeux qui tournent
			r = Vector3(sin(_t * 9.0 + i) * 0.45, cos(_t * 9.0 + i) * 0.45, 0)
		_iris[i].rotation = r
	var b := 0.95
	if _parle > 0.0:
		b = 0.85 + absf(sin(_t * 15.0)) * 0.6
	elif etat in ["course", "vole"] or _gifle > 0.4:
		b = 1.45
	elif etat == "dort":
		b = 0.55 + sin(_t * 1.3) * 0.12
	_bouche.scale = _bouche.scale.lerp(Vector3(b, b, 1.0), 1.0 - exp(-24.0 * delta))
