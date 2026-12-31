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
	"nature/cactus": 4.2, "nature/tree-palm": 5.6, "nature/lily": 5.0, "nature/plant-flat": 4.0, "nature/statue-obelisk": 9.0, "nature/statue-head": 4.0, "nature/statue-column": 7.0,
	"foret/rock-1-a": 4.2, "foret/rock-2-a": 9.0, "foret/rock-4": 6.0, "foret/rock-6-a": 9.0, "foret/rock-6-d": 3.0, "foret/rock-6-g": 1.7,
	"rue/watertower": 14.0, "rue/streetlight": 6.0, "rue/trafficlight": 5.6, "rue/dumpster": 3.8, "rue/firehydrant": 3.8, "rue/car": 4.4,
}

var _mailles := {}
var _formes := {}


## Tout le modèle fusionné en un seul maillage (pour le décor et les objets).
func maille(nom: String) -> Mesh:
	if _mailles.has(nom):
		return _mailles[nom]
	if nom.ends_with("@geant"):  # le même modèle du catalogue, dans une autre taille
		_mailles[nom] = _fusionner(nom)
		return _mailles[nom]
	if nom.contains("@"):        # « arbre@neige » : le même modèle, adapté à son milieu
		_mailles[nom] = _variante(maille(nom.get_slice("@", 0)), nom.get_slice("@", 1), nom.begins_with("foret/tree"))
		return _mailles[nom]
	if nom.begins_with("armurerie/"):
		_mailles[nom] = Armurerie.maille(nom.get_slice("/", 1))
		return _mailles[nom]
	if nom.begins_with("acces/"):       # carte d'accès : de la couleur de sa porte, avec sa puce et sa bande
		var c: Color = DB.CARTES_ACCES[nom.get_slice("/", 1)]
		var plat := func(x: float, y: float) -> BoxMesh:
			var b := BoxMesh.new()
			b.size = Vector3(x, 0.012, y)
			return b
		_mailles[nom] = _fait_main([[plat.call(0.34, 0.21), Transform3D.IDENTITY, Color(0.10, 0.11, 0.13)], [plat.call(0.34, 0.07), Transform3D(Basis(), Vector3(0, 0.003, -0.05)), c],
			[plat.call(0.06, 0.05), Transform3D(Basis(), Vector3(-0.10, 0.003, 0.04)), Color(0.80, 0.62, 0.22)], [plat.call(0.14, 0.015), Transform3D(Basis(), Vector3(0.07, 0.003, 0.03)), Color(0.75, 0.76, 0.78)], [plat.call(0.14, 0.015), Transform3D(Basis(), Vector3(0.07, 0.003, 0.06)), Color(0.75, 0.76, 0.78)]])
		return _mailles[nom]
	if nom == "papier/plan":            # une feuille bleue quadrillée, à demi déroulée
		var ligne := func(x: float, y: float, t: Vector3) -> Array:
			var b := BoxMesh.new()
			b.size = Vector3(x, y, 0.012)
			return [b, Transform3D(Basis(), t), Color(0.80, 0.90, 1.0)]
		var feuille := BoxMesh.new()
		feuille.size = Vector3(0.40, 0.30, 0.01)
		var couche := Basis(Vector3.FORWARD, PI / 2)
		_mailles[nom] = _fait_main([[feuille, Transform3D.IDENTITY, Color(0.10, 0.27, 0.58)],
			[_cyl(0.025, 0.025, 0.42), Transform3D(couche, Vector3(0, 0.15, 0.012)), Color(0.16, 0.36, 0.70)], [_cyl(0.025, 0.025, 0.42), Transform3D(couche, Vector3(0, -0.15, 0.012)), Color(0.16, 0.36, 0.70)],
			ligne.call(0.30, 0.008, Vector3(0, 0.09, 0)), ligne.call(0.30, 0.008, Vector3(0, -0.09, 0)), ligne.call(0.008, 0.18, Vector3(-0.15, 0, 0)), ligne.call(0.008, 0.18, Vector3(0.15, 0, 0)),
			ligne.call(0.20, 0.022, Vector3(0.02, 0.01, 0)), ligne.call(0.022, 0.09, Vector3(-0.05, 0.01, 0)), ligne.call(0.05, 0.035, Vector3(-0.10, 0.01, 0))])
		return _mailles[nom]
	if nom.begins_with("tenue/"):
		_mailles[nom] = Tenue.posee(nom.get_slice("/", 1))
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
		"decor/graines":
			var toile := Color(0.72, 0.62, 0.44)
			m = _fait_main([[_sphere(0.3), Transform3D(Basis().scaled(Vector3(1.0, 1.05, 0.85)), Vector3(0, 0.3, 0)), toile],
				[_cyl(0.2, 0.08, 0.2), Transform3D(Basis(), Vector3(0, 0.68, 0)), toile],
				[_cyl(0.1, 0.1, 0.05), Transform3D(Basis(), Vector3(0, 0.6, 0)), Color(0.35, 0.24, 0.14)]])
		"ressources/pain":
			var croute := Color(0.62, 0.38, 0.17)
			var parties := [[_sphere(0.3), Transform3D(Basis().scaled(Vector3(1.0, 0.62, 1.55)), Vector3.ZERO), croute]]
			for k in 4:
				parties.append([_sphere(0.1), Transform3D(Basis(Vector3.UP, 0.5) * Basis().scaled(Vector3(2.0, 0.35, 0.45)), Vector3(0, 0.185 - absf(k - 1.5) * 0.03, (k - 1.5) * 0.19)), Color(0.86, 0.68, 0.42)])
			m = _fait_main(parties)
		"ressources/flageolets":
			var fer := Color(0.62, 0.63, 0.64)
			m = _fait_main([[_cyl(0.24, 0.24, 0.6), Transform3D(Basis(), Vector3(0, 0.3, 0)), fer],
				[_cyl(0.247, 0.247, 0.42), Transform3D(Basis(), Vector3(0, 0.3, 0)), Color(0.25, 0.46, 0.20)],
				[_cyl(0.251, 0.251, 0.14), Transform3D(Basis(), Vector3(0, 0.3, 0)), Color(0.88, 0.84, 0.66)],
				[_cyl(0.255, 0.255, 0.03), Transform3D(Basis(), Vector3(0, 0.015, 0)), fer], [_cyl(0.255, 0.255, 0.03), Transform3D(Basis(), Vector3(0, 0.585, 0)), fer]])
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
		_:
			m = _fusionner(nom)
	_mailles[nom] = m
	return m


## neige : tout ce qui regarde le ciel devient blanc ; gres et marais : couleurs changées.
func _variante(base: Mesh, genre: String, arbre: bool) -> Mesh:
	var r := ArrayMesh.new()
	if genre != "neige":
		var teinte := Color(1.45, 0.98, 0.62) if genre == "gres" else Color(0.62, 0.66, 0.50)
		for s in base.get_surface_count():
			r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base.surface_get_arrays(s))
			var m: Material = base.surface_get_material(s).duplicate()
			if m is BaseMaterial3D:
				m.albedo_color = m.albedo_color * teinte
			r.surface_set_material(s, m)
		return r
	var blanc := PackedVector3Array()
	var normales := PackedVector3Array()
	for s in base.get_surface_count():
		var t := base.surface_get_arrays(s)
		var pts: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
		var ind := PackedInt32Array()
		if t[Mesh.ARRAY_INDEX] != null:
			ind = t[Mesh.ARRAY_INDEX]
		else:
			for i in pts.size():
				ind.append(i)
		var reste := PackedInt32Array()
		for i in range(0, ind.size(), 3):
			var a := pts[ind[i]]
			var b := pts[ind[i + 1]]
			var c := pts[ind[i + 2]]
			var n := (c - a).cross(b - a).normalized()
			if n.y > (0.30 if arbre else 0.45):
				blanc.append_array([a, b, c])
				normales.append_array([n, n, n])
			else:
				reste.append_array([ind[i], ind[i + 1], ind[i + 2]])
		if reste.is_empty():
			continue
		t[Mesh.ARRAY_INDEX] = reste
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		r.surface_set_material(r.get_surface_count() - 1, base.surface_get_material(s))
	if not blanc.is_empty():
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = blanc
		t[Mesh.ARRAY_NORMAL] = normales
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.90, 0.93, 0.97)
		m.roughness = 0.75
		if arbre:
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			m.distance_fade_min_distance = 1.2
			m.distance_fade_max_distance = 5.0
		r.surface_set_material(r.get_surface_count() - 1, m)
	return r


## Silhouette très légère d'un arbre, pour les forêts lointaines. Hauteur 1, la couleur vient de l'instance.
func silhouette(conifere: bool) -> Mesh:
	var cle := "#conifere" if conifere else "#feuillu"
	if _mailles.has(cle):
		return _mailles[cle]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var anneaux: Array = [[0.12, 0.17], [0.55, 0.13], [0.56, 0.08], [1.0, 0.0]] if conifere else [[0.22, 0.10], [0.42, 0.29], [0.75, 0.25], [1.0, 0.04]]
	for k in 3:
		for c in 5:
			var a := c * TAU / 5
			var b := (c + 1) * TAU / 5
			var p := [Vector3(sin(a) * anneaux[k][1], anneaux[k][0], cos(a) * anneaux[k][1]), Vector3(sin(b) * anneaux[k][1], anneaux[k][0], cos(b) * anneaux[k][1]),
				Vector3(sin(b) * anneaux[k + 1][1], anneaux[k + 1][0], cos(b) * anneaux[k + 1][1]), Vector3(sin(a) * anneaux[k + 1][1], anneaux[k + 1][0], cos(a) * anneaux[k + 1][1])]
			for i in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(p[i])
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	_mailles[cle] = st.commit()
	return _mailles[cle]


func echelle(nom: String) -> float:
	if nom.begins_with("packs/"):
		return Catalogue.echelle(nom)
	for prefixe: String in ECHELLES:
		if nom.begins_with(prefixe):
			return ECHELLES[prefixe]
	return 1.0


var _packs := {}
func scene(nom: String) -> Node3D:
	if nom.begins_with("packs/"):         # un fichier par pack, un nœud par modèle ; ne sert qu'à en tirer le maillage
		var pack := nom.get_slice("/", 1)
		if not _packs.has(pack):
			_packs[pack] = (load(RACINE + "packs/" + pack + ".glb") as PackedScene).instantiate()
		var n := (_packs[pack] as Node).get_node_or_null(nom.get_slice("/", 2).get_slice("@", 0))
		if n:
			return n.duplicate()
		push_error("Modèle introuvable : " + nom)
		return Node3D.new()
	return (load(RACINE + nom + ".glb") as PackedScene).instantiate()


## Collision exacte d'un modèle de décor (maisons, voitures...).
func forme(nom: String) -> Shape3D:
	if not _formes.has(nom):
		_formes[nom] = maille(nom).create_trimesh_shape()
	return _formes[nom]


func _fusionner(nom: String) -> Mesh:
	var chemin := RACINE + ("packs/" + nom.get_slice("/", 1) if nom.begins_with("packs/") else nom) + ".glb"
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


func _exit_tree() -> void:
	for p: Node in _packs.values():
		p.free()
	_packs.clear()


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
	var grand := maxf(b.size.x, maxf(b.size.y, b.size.z))
	# Les armes de l'armurerie sont déjà à leur vraie taille
	var t: float = taille if taille > 0.0 else d.get("taille", grand if d["modele"].begins_with("armurerie/") else 0.35)
	var e := t / maxf(grand, 0.001)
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
