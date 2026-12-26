extends Node
## Charge les modèles 3D et les transforme en maillages simples, avec un cache.

const RACINE := "res://assets/models/"

# Les modèles viennent de plusieurs packs : on les remet tous à l'échelle du jeu (en mètres).
const ECHELLES := {
	"maisons/": 7.0,
	"nature/tent": 3.6, "nature/campfire": 3.0, "nature/log": 2.8, "nature/sign": 3.6, "nature/crop": 1.7,
	"nature/mushroom": 1.7, "nature/flower": 2.2,
	"props/truck": 1.55, "props/police_car": 1.5, "props/sedan": 1.5, "props/van": 1.55,
	"decor/barrel": 0.8, "decor/crate": 0.8,
	"foret/tree-4": 2.4, "foret/tree-5-a": 2.7, "foret/tree-5-c": 1.9, "foret/tree-5-e": 2.2, "foret/tree-1": 2.4, "foret/tree-7": 2.2,
	"foret/tree-bare": 2.6, "foret/rock-3": 3.2, "foret/bush": 1.5, "foret/grass-2-c": 1.35,
	"ressources/iron-nugget-large": 5.5,
}

var _mailles := {}
var _formes := {}


## Tout le modèle fusionné en un seul maillage (pour le décor et les objets).
func maille(nom: String) -> Mesh:
	if _mailles.has(nom):
		return _mailles[nom]
	var m: Mesh = null
	match nom:
		"armes/wand-stick":
			m = _fait_main([[_cyl(0.035, 0.05, 1.0), Transform3D.IDENTITY, Color(0.42, 0.29, 0.18)],
				[_cyl(0.015, 0.03, 0.4), Transform3D(Basis(Vector3.FORWARD, 0.8), Vector3(0.14, 0.2, 0)), Color(0.45, 0.31, 0.19)]])
		"nature/branches":
			var brun := Color(0.36, 0.24, 0.14)
			m = _fait_main([[_cyl(0.025, 0.045, 0.95), Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.05, 0)), brun],
				[_cyl(0.02, 0.04, 0.8), Transform3D(Basis(Vector3.UP, 1.3) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.1, 0.09, 0.05)), brun],
				[_cyl(0.02, 0.035, 0.7), Transform3D(Basis(Vector3.UP, -0.7) * Basis(Vector3.RIGHT, PI / 2), Vector3(-0.12, 0.1, -0.05)), Color(0.42, 0.3, 0.18)]])
		"ressources/viande":
			m = _fait_main([[_sphere(0.3), Transform3D(Basis().scaled(Vector3(1.3, 0.75, 0.9)), Vector3.ZERO), Color(0.85, 0.75, 0.7)],
				[_cyl(0.05, 0.05, 0.75), Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(0.45, 0, 0)), Color(1.0, 1.0, 0.95)]])
		"ville/tonneau", "ville/caisses":
			m = Meubles.fait_main(nom)
		"ressources/pain":
			var croute := Color(0.62, 0.38, 0.17)
			var parties := [[_sphere(0.3), Transform3D(Basis().scaled(Vector3(1.0, 0.62, 1.55)), Vector3.ZERO), croute]]
			for k in 4:
				parties.append([_sphere(0.1), Transform3D(Basis(Vector3.UP, 0.5) * Basis().scaled(Vector3(2.0, 0.35, 0.45)), Vector3(0, 0.185 - absf(k - 1.5) * 0.03, (k - 1.5) * 0.19)), Color(0.86, 0.68, 0.42)])
			m = _fait_main(parties)
		"decor/collier":
			var t := TorusMesh.new()
			t.inner_radius = 0.3
			t.outer_radius = 0.42
			t.rings = 24
			t.ring_segments = 8
			m = _fait_main([[t, Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3.ZERO), Color(0.45, 0.25, 0.12)],
				[_sphere(0.12), Transform3D(Basis(), Vector3(0, -0.17, 0.33)), Color(0.35, 0.85, 1.0)]])
		"decor/ramure":
			var os := Color(0.80, 0.70, 0.54)
			var brins := []
			for c in [-1.0, 1.0]:
				for q: Array in [[0.55, 0.045, 0.45, Vector3(0.16, 0.24, 0)], [0.5, 0.035, -0.15, Vector3(0.24, 0.7, 0)], [0.32, 0.028, 1.2, Vector3(0.38, 0.52, 0.02)],
						[0.3, 0.025, 1.0, Vector3(0.33, 0.86, 0.02)], [0.26, 0.022, -0.9, Vector3(0.1, 0.92, 0)]]:
					brins.append([_cyl(q[1] * 0.35, q[1], q[0]), Transform3D(Basis(Vector3.FORWARD, q[2] * c), q[3] * Vector3(c, 1, 1)), os])
			m = _fait_main(brins)
		"decor/filet":
			var anneau := TorusMesh.new()
			anneau.inner_radius = 0.27
			anneau.outer_radius = 0.31
			anneau.rings = 20
			anneau.ring_segments = 6
			m = _fait_main([[_cyl(0.028, 0.034, 1.25), Transform3D(Basis(), Vector3(0, -0.62, 0)), Color(0.42, 0.29, 0.18)],
				[anneau, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.3, 0)), Color(0.36, 0.25, 0.16)]])
			var poche := SphereMesh.new()
			poche.is_hemisphere = true
			poche.radius = 0.28
			poche.height = 0.42
			poche.radial_segments = 16
			poche.rings = 7
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.append_from(poche, 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.3, 0)))
			st.commit(m)
			var mailles := ShaderMaterial.new()
			mailles.shader = load("res://assets/shaders/filet.gdshader")
			mailles.set_shader_parameter("mailles", Vector2(12, 5))
			m.surface_set_material(m.get_surface_count() - 1, mailles)
		_:
			m = _fusionner(nom)
	_mailles[nom] = m
	return m


func echelle(nom: String) -> float:
	for prefixe: String in ECHELLES:
		if nom.begins_with(prefixe):
			return ECHELLES[prefixe]
	return 1.0


func scene(nom: String) -> Node3D:
	return (load(RACINE + nom + ".glb") as PackedScene).instantiate()


## Collision exacte d'un modèle de décor (maisons, voitures...).
func forme(nom: String) -> Shape3D:
	if not _formes.has(nom):
		_formes[nom] = maille(nom).create_trimesh_shape()
	return _formes[nom]


func _fusionner(nom: String) -> Mesh:
	var chemin := RACINE + nom + ".glb"
	if not ResourceLoader.exists(chemin):
		push_error("Modèle introuvable : " + chemin)
		return BoxMesh.new()
	var racine := scene(nom)
	var par_materiau := {}
	_collecter(racine, Transform3D(Basis().scaled(Vector3.ONE * echelle(nom)), Vector3.ZERO), par_materiau)
	var resultat := ArrayMesh.new()
	for mat: Material in par_materiau:
		(par_materiau[mat] as SurfaceTool).commit(resultat)
		resultat.surface_set_material(resultat.get_surface_count() - 1, _adapter(mat, nom))
	racine.free()
	return resultat


var _palette: ImageTexture
## Palette de la forêt, assombrie : troncs bruns et verts profonds, ambiance fin du monde.
func _palette_foret(t: Texture2D) -> Texture2D:
	if _palette == null and t:
		var img := t.get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		for y in 256:
			for x in 256:
				var c := img.get_pixel(x, y)
				if c.s > 0.25 and (c.h < 0.12 or c.h > 0.94):
					c = Color.from_hsv(0.07, c.s * 0.62, c.v * 0.72)
				elif c.s > 0.2 and c.h > 0.18 and c.h < 0.45:
					c = Color.from_hsv(lerpf(c.h, 0.27, 0.35), c.s * 0.82, c.v * 0.78)
				img.set_pixel(x, y, c)
		img.generate_mipmaps()
		_palette = ImageTexture.create_from_image(img)
	return _palette


## Harmonise les couleurs des différents packs, et efface les arbres collés à la caméra.
func _adapter(mat: Material, nom: String) -> Material:
	if not mat is BaseMaterial3D:
		return mat
	if nom.begins_with("foret/"):
		var m: BaseMaterial3D = mat.duplicate()
		m.albedo_texture = _palette_foret(m.albedo_texture)
		if not nom.begins_with("foret/tree"):
			return m
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		m.distance_fade_min_distance = 1.2
		m.distance_fade_max_distance = 5.0
		return m
	if nom.begins_with("nature/"):
		var m: BaseMaterial3D = mat.duplicate()
		var c := m.albedo_color
		if c.h > 0.38 and c.h < 0.53 and c.s > 0.3:
			c = Color.from_hsv(0.27, 0.6, c.v * 0.55)
		elif c.h < 0.12 and c.s > 0.35:
			c = Color.from_hsv(c.h + 0.01, c.s * 0.75, c.v * 0.6)
		elif (c.h > 0.94 or c.h < 0.02) and c.s > 0.3 and nom.contains("tent"):
			c = Color(0.33, 0.32, 0.20)
		if nom.contains("tent") and m.albedo_color.r > m.albedo_color.g * 1.8:
			c = Color(0.34, 0.33, 0.21) if not m.resource_name.to_lower().contains("wood") else c
		m.albedo_color = c
		return m
	return mat


func _collecter(n: Node, t: Transform3D, sortie: Dictionary) -> void:
	if n is Node3D:
		t = t * (n as Node3D).transform
	if n is MeshInstance3D and n.mesh:
		for s in n.mesh.get_surface_count():
			var mat: Material = n.get_active_material(s)
			if not sortie.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				sortie[mat] = st
			(sortie[mat] as SurfaceTool).append_from(n.mesh, s, t)
	for e in n.get_children():
		_collecter(e, t, sortie)


func _cyl(haut: float, bas: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = haut
	c.bottom_radius = bas
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 12
	s.rings = 6
	return s


## Assemble des formes simples : [maillage, transform, couleur]
func _fait_main(parties: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for p in parties:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(p[0], 0, p[1])
		st.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, materiau(p[2]))
	return m


var _mats := {}
func materiau(c: Color, brillance := 0.0) -> StandardMaterial3D:
	var cle := [c, brillance]
	if not _mats.has(cle):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.roughness = 0.9
		if brillance > 0.0:
			mat.emission_enabled = true
			mat.emission = c
			mat.emission_energy_multiplier = brillance
		_mats[cle] = mat
	return _mats[cle]


## Boîte englobante d'une scène (posture de repos), pour mettre à l'échelle.
func boite(n: Node, t := Transform3D.IDENTITY) -> AABB:
	var r := AABB()
	if n is Node3D:
		t = t * (n as Node3D).transform
	if n is MeshInstance3D and n.mesh:
		r = _boite_animee(n, t) if n.skin else t * n.get_aabb()
	for e in n.get_children():
		var a := boite(e, t)
		if a.size != Vector3.ZERO:
			r = a if r.size == Vector3.ZERO else r.merge(a)
	return r


## Un personnage animé n'a sa vraie taille qu'une fois posé sur son squelette.
var _boites := {}
func _boite_animee(mi: MeshInstance3D, t: Transform3D) -> AABB:
	if _boites.has(mi.mesh):
		return _boites[mi.mesh]
	var sq := mi.get_node(mi.skeleton) as Skeleton3D
	var tsq := t * mi.transform.affine_inverse()      # repère du squelette (parent du maillage)
	if mi.get_parent() != sq:
		tsq = tsq * sq.transform
	var poses: Array[Transform3D] = []
	for b in mi.skin.get_bind_count():
		var os := mi.skin.get_bind_bone(b)
		if os < 0:
			os = sq.find_bone(mi.skin.get_bind_name(b))
		poses.append(sq.get_bone_global_rest(os) * mi.skin.get_bind_pose(b))
	var r := AABB()
	var vide := true
	for s in mi.mesh.get_surface_count():
		var tab := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = tab[Mesh.ARRAY_VERTEX]
		var os: PackedInt32Array = tab[Mesh.ARRAY_BONES]
		var pas := os.size() / v.size()
		for i in range(0, v.size(), 3):
			var p := tsq * (poses[os[i * pas]] * v[i])
			if vide:
				r = AABB(p, Vector3.ZERO)
				vide = false
			else:
				r = r.expand(p)
	_boites[mi.mesh] = r
	return r


## Objet tenu en main ou posé : maillage mis à la bonne taille.
func objet(id: String, taille := 0.0) -> MeshInstance3D:
	var d: Dictionary = DB.OBJETS[id]
	var mi := MeshInstance3D.new()
	mi.mesh = maille(d["modele"])
	var b := mi.mesh.get_aabb()
	var t: float = taille if taille > 0.0 else d.get("taille", 0.35)
	var e := t / maxf(maxf(b.size.x, maxf(b.size.y, b.size.z)), 0.001)
	mi.scale = Vector3.ONE * e
	if d.has("teinte"):
		mi.material_overlay = _voile(d["teinte"])
	return mi


func _voile(c: Color) -> StandardMaterial3D:
	var cle := ["voile", c]
	if not _mats.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c, 0.6)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[cle] = m
	return _mats[cle]
