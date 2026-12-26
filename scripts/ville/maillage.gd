class_name Maillage
extends RefCounted
## Assemble des faces et des boîtes texturées en un seul maillage, une surface par matière.

var dehors := 0.0        # 1 pour les faces extérieures : elles se salissent
var boites := []         # collisions : [taille, transform]
var _s := {}             # matière -> tableaux


func vide() -> bool:
	return _s.is_empty()


## Face de coin o et de côtés u (vers la droite) et v (vers le haut), vue du côté de u × v.
func face(mat: Array, o: Vector3, u: Vector3, v: Vector3, uv := Vector2.ZERO) -> void:
	polygone(mat, [o, o + u, o + u + v, o + v], uv)


## Polygone convexe, points dans le sens inverse des aiguilles d'une montre vu de face.
func polygone(mat: Array, pts: Array, uv := Vector2.ZERO) -> void:
	if not _s.has(mat):
		_s[mat] = [PackedVector3Array(), PackedVector3Array(), PackedFloat32Array(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	var s: Array = _s[mat]
	var u: Vector3 = (pts[1] - pts[0]).normalized()
	var n: Vector3 = u.cross(pts[2] - pts[0]).normalized()
	var v := n.cross(u)
	var base: int = s[0].size()
	for p: Vector3 in pts:
		var d: Vector3 = p - pts[0]
		s[0].append(p)
		s[1].append(n)
		s[2].append_array([u.x, u.y, u.z, 1.0])
		s[3].append(Vector2(uv.x + d.dot(u), -uv.y - d.dot(v)))
		s[4].append(Vector2(dehors, p.y))
	for k in range(1, pts.size() - 1):
		s[5].append_array([base, base + k + 1, base + k])


## Boîte pleine. solide = elle arrête aussi les personnages.
func boite(mat: Array, taille: Vector3, centre: Vector3, rot := Vector3.ZERO, solide := false, base := Transform3D.IDENTITY) -> void:
	var t := base * Transform3D(Basis.from_euler(rot), centre)
	var h := taille / 2.0
	for f: Array in [
		[Vector3(-h.x, -h.y, h.z), Vector3(taille.x, 0, 0), Vector3(0, taille.y, 0)],
		[Vector3(h.x, -h.y, -h.z), Vector3(-taille.x, 0, 0), Vector3(0, taille.y, 0)],
		[Vector3(h.x, -h.y, h.z), Vector3(0, 0, -taille.z), Vector3(0, taille.y, 0)],
		[Vector3(-h.x, -h.y, -h.z), Vector3(0, 0, taille.z), Vector3(0, taille.y, 0)],
		[Vector3(-h.x, h.y, h.z), Vector3(taille.x, 0, 0), Vector3(0, 0, -taille.z)],
		[Vector3(-h.x, -h.y, -h.z), Vector3(taille.x, 0, 0), Vector3(0, 0, taille.z)]]:
		# Les fibres du bois suivent la longueur de la pièce
		var o: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		if v.length() > u.length() * 1.2:
			polygone(mat, [t * (o + u), t * (o + u + v), t * (o + v), t * o], Vector2(centre.x + centre.z, centre.y))
		else:
			polygone(mat, [t * o, t * (o + u), t * (o + u + v), t * (o + v)], Vector2(centre.x + centre.z, centre.y))
	if solide:
		boites.append([taille, t])


func cylindre(mat: Array, rayon: float, haut: float, pied: Vector3, solide := false, cotes := 10, rayon_haut := -1.0) -> void:
	var r2 := rayon if rayon_haut < 0.0 else rayon_haut
	for i in cotes:
		var a := i * TAU / cotes
		var b := (i + 1) * TAU / cotes
		var pa := Vector3(sin(a), 0, cos(a))
		var pb := Vector3(sin(b), 0, cos(b))
		polygone(mat, [pied + pa * rayon, pied + pb * rayon, pied + pb * r2 + Vector3.UP * haut, pied + pa * r2 + Vector3.UP * haut], Vector2(i * TAU / cotes * rayon, 0))
		if r2 > 0.01:
			polygone(mat, [pied + Vector3.UP * haut, pied + pa * r2 + Vector3.UP * haut, pied + pb * r2 + Vector3.UP * haut])
	if solide:
		boites.append([Vector3(rayon * 1.8, haut, rayon * 1.8), Transform3D(Basis(), pied + Vector3.UP * haut / 2.0)])


func finir() -> ArrayMesh:
	var m := ArrayMesh.new()
	for mat: Array in _s:
		var s: Array = _s[mat]
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = s[0]
		t[Mesh.ARRAY_NORMAL] = s[1]
		t[Mesh.ARRAY_TANGENT] = s[2]
		t[Mesh.ARRAY_TEX_UV] = s[3]
		t[Mesh.ARRAY_TEX_UV2] = s[4]
		t[Mesh.ARRAY_INDEX] = s[5]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		m.surface_set_material(m.get_surface_count() - 1, Matieres.obtenir(mat))
	return m


## Le même volume en une seule surface, pour les ombres : bien moins cher que matière par matière.
func finir_ombre() -> ArrayMesh:
	var points := PackedVector3Array()
	var ordre := PackedInt32Array()
	for mat: Array in _s:
		if mat[0] == "vitre":
			continue
		var base := points.size()
		points.append_array(_s[mat][0])
		for i: int in _s[mat][5]:
			ordre.append(base + i)
	var m := ArrayMesh.new()
	if points.is_empty():
		return m
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = points
	t[Mesh.ARRAY_INDEX] = ordre
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m


## Le même volume vu de loin : une seule surface, une couleur unie par matière.
func finir_loin() -> ArrayMesh:
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var ordre := PackedInt32Array()
	for mat: Array in _s:
		var base := points.size()
		points.append_array(_s[mat][0])
		normales.append_array(_s[mat][1])
		var c := PackedColorArray()
		c.resize(_s[mat][0].size())
		c.fill(Matieres.couleur_loin(mat))
		couleurs.append_array(c)
		for i: int in _s[mat][5]:
			ordre.append(base + i)
	var m := ArrayMesh.new()
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = points
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_INDEX] = ordre
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	m.surface_set_material(0, Matieres.loin())
	return m


## Ajoute les collisions rassemblées à un corps.
func solidifier(corps: Node3D) -> void:
	for b in boites:
		var c := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = b[0]
		c.shape = f
		c.transform = b[1]
		corps.add_child(c)
