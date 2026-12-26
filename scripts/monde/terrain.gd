class_name Terrain
extends Node3D
## Affiche le relief, la mer et l'herbe, et gère la collision du sol.

const BLOC := 32            # cases par bloc (64 m)
const HERBE_BLOC := 16.0
const HERBE_RAYON := 4      # en blocs d'herbe

var gen: Generateur
var _herbes := {}
var _maille_herbe: Mesh
var _mat_sol: ShaderMaterial


func construire(g: Generateur, progres: Callable) -> void:
	gen = g
	_collision()
	if DisplayServer.get_name() == "headless":
		return
	_mat_sol = ShaderMaterial.new()
	_mat_sol.shader = load("res://assets/shaders/sol.gdshader")
	var nb := (Generateur.N - 1) / BLOC
	for bz in nb:
		for bx in nb:
			_bloc(bx, bz)
		progres.call(float(bz + 1) / nb)
		await get_tree().process_frame
	_mer()
	_maille_herbe = Modeles.maille("foret/grass-2-d-singlesided")


func _collision() -> void:
	var forme := HeightMapShape3D.new()
	forme.map_width = Generateur.N
	forme.map_depth = Generateur.N
	# La forme a un pas de 1 m : on la réduit puis on l'agrandit d'autant.
	var h := PackedFloat32Array(gen.hauteurs)
	for i in h.size():
		h[i] /= Generateur.PAS
	forme.map_data = h
	var corps := StaticBody3D.new()
	corps.name = "Sol"
	corps.collision_layer = 1
	corps.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = forme
	c.scale = Vector3.ONE * Generateur.PAS
	corps.add_child(c)
	add_child(corps)


func _bloc(bx: int, bz: int) -> void:
	var n := BLOC + 1
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	sommets.resize(n * n)
	normales.resize(n * n)
	var h := gen.hauteurs
	var dim := Generateur.N
	var max_h := -INF
	var k := 0
	for iz in n:
		var gz := bz * BLOC + iz
		for ix in n:
			var gx := bx * BLOC + ix
			var i := gz * dim + gx
			var y := h[i]
			max_h = maxf(max_h, y)
			sommets[k] = Vector3(gx * Generateur.PAS - Generateur.DEMI, y, gz * Generateur.PAS - Generateur.DEMI)
			var g := h[i - 1] if gx > 0 else y
			var d := h[i + 1] if gx < dim - 1 else y
			var a := h[i - dim] if gz > 0 else y
			var b := h[i + dim] if gz < dim - 1 else y
			normales[k] = Vector3(g - d, Generateur.PAS * 2.0, a - b).normalized()
			k += 1
	if max_h < -8.0:
		return
	for iz in BLOC:
		for ix in BLOC:
			var i := iz * n + ix
			indices.append_array([i, i + 1, i + n, i + 1, i + n + 1, i + n])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = sommets
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	m.surface_set_material(0, _mat_sol)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)


func _mer() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(4000, 4000)
	p.subdivide_width = 1
	p.subdivide_depth = 1
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/eau.gdshader")
	p.material = mat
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
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(cle)
	var ts: Array[Transform3D] = []
	for i in 150:
		var x := (cle.x + alea.randf()) * HERBE_BLOC
		var z := (cle.y + alea.randf()) * HERBE_BLOC
		if absf(x) > Generateur.DEMI - 4 or absf(z) > Generateur.DEMI - 4:
			continue
		if gen.villes.any(func(v: PlanVille): return v.sans_herbe(Vector2(x - v.centre.x, z - v.centre.z))):
			continue
		var h := gen.hauteur(x, z)
		if h < 1.5 or h > 30.0 or gen.normale(x, z).y < 0.85:
			continue
		var e := alea.randf_range(0.35, 0.8)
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
