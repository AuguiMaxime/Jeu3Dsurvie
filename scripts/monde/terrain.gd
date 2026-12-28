class_name Terrain
extends Node3D
## Affiche le relief, la mer et l'herbe, et gère la collision du sol.
## La carte graphique lit la hauteur dans une image : quatre maillages plats suffisent pour tout le monde.

const CARREAU := 128.0      # carré affiché d'un bloc
const FINESSES := [2.0, 4.0, 8.0, 16.0]        # pas du maillage
const DISTANCES := [170.0, 400.0, 900.0]       # distance où l'on passe au suivant
const TUILE := 128          # cases par carré de collision (256 m)
const HERBE_BLOC := 16.0
const HERBE_RAYON := 4      # en blocs d'herbe

var gen: Generateur
var mat_sol: ShaderMaterial
var mat_mer: ShaderMaterial
var _herbes := {}
var _maille_herbe: Mesh
var _mailles: Array[ArrayMesh] = []
var _carreaux: Array[MeshInstance3D] = []
var _formes := {}           # carré de collision -> forme
var _tex_hauteurs: ImageTexture
var _tex_milieux: ImageTexture
var _tex_routes: ImageTexture
var _dernier := Vector3.INF


func construire(g: Generateur, progres: Callable) -> void:
	gen = g
	var nb := ceili((gen.points - 1) / float(TUILE))
	for tz in nb:
		for tx in nb:
			_collision(Vector2i(tx, tz))
		progres.call(float(tz + 1) / nb)
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	mat_sol = ShaderMaterial.new()
	mat_sol.shader = load("res://assets/shaders/sol.gdshader")
	_tex_hauteurs = ImageTexture.create_from_image(_image_hauteurs())
	mat_sol.set_shader_parameter("hauteurs", _tex_hauteurs)
	regler_matiere(mat_sol)
	peindre()
	for f: float in FINESSES:
		_mailles.append(_plaque(f))
	nb = int(gen.taille / CARREAU)
	for bz in nb:
		for bx in nb:
			_carreau(bx, bz)
	_mer()
	_maille_herbe = Modeles.maille("foret/grass-2-d-singlesided")


## Donne à une matière les textures du sol et les cartes des milieux et des routes.
func regler_matiere(m: ShaderMaterial) -> void:
	if _tex_milieux == null:
		_tex_milieux = ImageTexture.create_from_image(_image_milieux())
		_tex_routes = ImageTexture.create_from_image(_image_routes())
	m.set_shader_parameter("milieux", _tex_milieux)
	m.set_shader_parameter("routes", _tex_routes)
	m.set_shader_parameter("demi", gen.demi)
	m.set_shader_parameter("pas", Generateur.PAS)
	m.set_shader_parameter("points", float(gen.points))
	for t in ["herbe_c", "herbe_n", "terre_c", "terre_n", "roche_c", "roche_n", "gres_c", "neige_n"]:
		m.set_shader_parameter(t, load("res://assets/textures/sol/%s.webp" % t))


func _image_hauteurs() -> Image:
	return Image.create_from_data(gen.points, gen.points, false, Image.FORMAT_RF, gen.hauteurs.to_byte_array())


func _image_milieux() -> Image:
	var m := gen as GenerateurMonde
	if m == null:
		return Image.create(4, 4, false, Image.FORMAT_RGBA8)
	return Image.create_from_data(m.cote_sol, m.cote_sol, false, Image.FORMAT_RGBA8, m.sol)


func _image_routes() -> Image:
	var m := gen as GenerateurMonde
	if m == null:
		return Image.create(4, 4, false, Image.FORMAT_R8)
	return Image.create_from_data(m.points, m.points, false, Image.FORMAT_R8, m.masque_route)


## L'éditeur a changé quelque chose : on renvoie les images à la carte graphique.
func rafraichir(relief: bool, sols: bool) -> void:
	if _tex_hauteurs == null:
		return
	if relief:
		_tex_hauteurs.update(_image_hauteurs())
	if sols:
		_tex_milieux.update(_image_milieux())
		_tex_routes.update(_image_routes())


## Montre les sols peints dans l'éditeur.
func peindre() -> void:
	var m := gen as GenerateurMonde
	if m and m.peint:
		m.peint.montrer(mat_sol)


## Refait la collision des carrés touchés par une zone.
func refaire_collision(r: Rect2) -> void:
	var a := Vector2i(((r.position + Vector2.ONE * gen.demi) / Generateur.PAS / TUILE).floor())
	var b := Vector2i(((r.end + Vector2.ONE * gen.demi) / Generateur.PAS / TUILE).floor())
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _formes.has(Vector2i(x, z)):
				_formes[Vector2i(x, z)].map_data = _hauteurs_tuile(Vector2i(x, z))


func refaire_herbe(centre: Vector3, rayon: float) -> void:
	for cle: Vector2i in _herbes.keys():
		if Vector2((cle.x + 0.5) * HERBE_BLOC - centre.x, (cle.y + 0.5) * HERBE_BLOC - centre.z).length() < rayon + 14.0:
			if _herbes[cle]:
				_herbes[cle].queue_free()
			_herbes.erase(cle)


func _hauteurs_tuile(t: Vector2i) -> PackedFloat32Array:
	var h := PackedFloat32Array()
	for iz in TUILE + 1:
		var i := (t.y * TUILE + iz) * gen.points + t.x * TUILE
		h.append_array(gen.hauteurs.slice(i, i + TUILE + 1))
	# La forme a un pas de 1 m : on la réduit puis on l'agrandit d'autant.
	for i in h.size():
		h[i] /= Generateur.PAS
	return h


func _collision(t: Vector2i) -> void:
	var forme := HeightMapShape3D.new()
	forme.map_width = TUILE + 1
	forme.map_depth = TUILE + 1
	forme.map_data = _hauteurs_tuile(t)
	_formes[t] = forme
	var corps := StaticBody3D.new()
	corps.name = "Sol_%d_%d" % [t.x, t.y]
	corps.collision_layer = 1
	corps.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = forme
	c.scale = Vector3.ONE * Generateur.PAS
	corps.add_child(c)
	corps.position = Vector3((t.x + 0.5) * TUILE * Generateur.PAS - gen.demi, 0, (t.y + 0.5) * TUILE * Generateur.PAS - gen.demi)
	add_child(corps)


## Carré plat de 128 m, avec une jupe sur les bords.
func _plaque(pas: float) -> ArrayMesh:
	var n := int(CARREAU / pas)
	var s := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	for iz in n + 1:
		for ix in n + 1:
			s.append(Vector3(ix * pas, 0, iz * pas))
			uv.append(Vector2.ZERO)
	var l := n + 1
	for iz in n:
		for ix in n:
			var i := iz * l + ix
			ind.append_array([i, i + 1, i + l, i + 1, i + l + 1, i + l])
	for bord in 4:
		var debut := s.size()
		for k in l:
			var i: int = [k, n * l + k, k * l, k * l + n][bord]
			s.append(s[i])
			uv.append(Vector2.ZERO)
			s.append(s[i])
			uv.append(Vector2(0, 1))
		for k in n:
			var a := debut + k * 2
			if bord in [0, 3]:
				ind.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
			else:
				ind.append_array([a, a + 2, a + 1, a + 2, a + 3, a + 1])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = s
	t[Mesh.ARRAY_TEX_UV] = uv
	t[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	m.surface_set_material(0, mat_sol)
	return m


func _carreau(bx: int, bz: int) -> void:
	var bas := INF
	var haut := -INF
	var n := int(CARREAU / Generateur.PAS)
	for iz in range(bz * n, (bz + 1) * n + 1, 4):
		for ix in range(bx * n, (bx + 1) * n + 1, 4):
			var h := gen.hauteurs[iz * gen.points + ix]
			bas = minf(bas, h)
			haut = maxf(haut, h)
	if haut < -10.0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _mailles[-1]
	mi.position = Vector3(bx * CARREAU - gen.demi, 0, bz * CARREAU - gen.demi)
	mi.custom_aabb = AABB(Vector3(0, bas - 16.0, 0), Vector3(CARREAU, haut - bas + 32.0, CARREAU))
	mi.set_meta("milieu", mi.position + Vector3(CARREAU / 2, (bas + haut) / 2, CARREAU / 2))
	add_child(mi)
	_carreaux.append(mi)


## Choisit la finesse de chaque carré selon la distance à la caméra.
func suivre(oeil: Vector3) -> void:
	if _carreaux.is_empty() or oeil.distance_squared_to(_dernier) < 100.0:
		return
	_dernier = oeil
	var f := maxf(Reglages.distance_vue(), 0.6)
	for mi in _carreaux:
		var d: float = oeil.distance_to(mi.get_meta("milieu")) - 90.0
		var k := 0
		while k < 3 and d > DISTANCES[k] * f:
			k += 1
		if mi.mesh != _mailles[k]:
			mi.mesh = _mailles[k]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mer() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * maxf(4000.0, gen.taille * 2.0)
	p.subdivide_width = 1
	p.subdivide_depth = 1
	mat_mer = ShaderMaterial.new()
	mat_mer.shader = load("res://assets/shaders/eau.gdshader")
	mat_mer.set_shader_parameter("milieux", _tex_milieux)
	mat_mer.set_shader_parameter("demi", gen.demi)
	p.material = mat_mer
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Herbe décorative, créée petit à petit autour de la caméra.
func maj_herbe(centre: Vector3) -> void:
	if _maille_herbe == null:
		return
	var rayon := int(ceil(HERBE_RAYON * Reglages.distance_vue()))
	var c := Vector2i(floori(centre.x / HERBE_BLOC), floori(centre.z / HERBE_BLOC))
	for cle: Vector2i in _herbes.keys():
		if maxi(absi(cle.x - c.x), absi(cle.y - c.y)) > rayon + 1:
			if _herbes[cle]:
				_herbes[cle].queue_free()
			_herbes.erase(cle)
	var crees := 0
	for r in rayon + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var cle := c + Vector2i(dx, dz)
				if not _herbes.has(cle):
					_herbes[cle] = _creer_herbe(cle)
					crees += 1
					if crees >= 2:
						return


func _creer_herbe(cle: Vector2i) -> MultiMeshInstance3D:
	var nus := (get_parent() as Monde).structures.sans_herbe_en(Vector3((cle.x + 0.5) * HERBE_BLOC, 0, (cle.y + 0.5) * HERBE_BLOC), HERBE_BLOC) if get_parent() is Monde else []
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(cle)
	var ts: Array[Transform3D] = []
	var m := gen.milieux((cle.x + 0.5) * HERBE_BLOC, (cle.y + 0.5) * HERBE_BLOC)
	var part := 1.0 - m.x * 0.97 - m.y * 0.98 - m.z * 0.15 - m.w * 0.55
	for i in int(150 * part):
		var x := (cle.x + alea.randf()) * HERBE_BLOC
		var z := (cle.y + alea.randf()) * HERBE_BLOC
		if absf(x) > gen.demi - 4 or absf(z) > gen.demi - 4 or gen.sans_herbe(x, z):
			continue
		if nus.any(func(n: Array): return absf((n[0] * Vector3(x, 0, z)).x) < n[1].x and absf((n[0] * Vector3(x, 0, z)).z) < n[1].y):
			continue
		var h := gen.hauteur(x, z)
		if h < (1.5 if m.z < 0.5 else 0.15) or h > 55.0 or gen.normale(x, z).y < 0.85:
			continue
		var ici := gen.milieux(x, z)
		if ici.x + ici.y > 0.3:
			continue
		var e := alea.randf_range(0.35, 0.8) * (1.0 + m.z * 0.7)
		ts.append(Transform3D(Basis(Vector3.UP, alea.randf() * TAU).scaled(Vector3.ONE * e), Vector3(x, h - 0.03, z)))
	if ts.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _maille_herbe
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
