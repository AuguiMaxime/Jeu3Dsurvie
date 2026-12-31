class_name Tenue
extends RefCounted
## Les pièces de tenue portées : casques, vestes, gants, jambières, bottes. Aucun modèle à charger : chaque pièce est
## une coque taillée sur le corps du survivant, un peu plus large que lui, qui bouge avec les mêmes os.
## Tout se dessine en mètres sur un personnage debout au repos, face à +z.
## Pour une nouvelle pièce : une fonction « _nom() » plus bas, puis "modele": "tenue/nom" dans db.gd.

const POSE := "Idle_Neutral"
const MATIERES := {          # couleur, couleur d'usure, métal, rugosité, motif (voir tenue.gdshader)
	"toile": [Color(0.25, 0.29, 0.22), Color(0.3, 0.3, 0.25), 0.0, 0.95, 1], "toile_unie": [Color(0.20, 0.21, 0.20), Color(0.3, 0.3, 0.3), 0.0, 0.95, 2],
	"laine": [Color(0.42, 0.15, 0.11), Color(0.5, 0.3, 0.2), 0.0, 1.0, 4], "mouton": [Color(0.74, 0.68, 0.56), Color(0.85, 0.80, 0.70), 0.0, 1.0, 2],
	"cuir": [Color(0.24, 0.135, 0.075), Color(0.38, 0.24, 0.14), 0.0, 0.62, 2], "cuir_noir": [Color(0.085, 0.07, 0.06), Color(0.19, 0.15, 0.12), 0.0, 0.6, 2],
	"manteau": [Color(0.17, 0.10, 0.06), Color(0.28, 0.18, 0.11), 0.0, 0.66, 2],
	"tole": [Color(0.40, 0.41, 0.42), Color(0.30, 0.16, 0.09), 0.75, 0.45, 3], "tole_sombre": [Color(0.22, 0.23, 0.24), Color(0.26, 0.14, 0.08), 0.7, 0.5, 3],
	"laiton": [Color(0.70, 0.50, 0.21), Color(0.5, 0.35, 0.15), 0.8, 0.35, 0], "verre": [Color(0.10, 0.17, 0.18), Color(0.2, 0.3, 0.3), 0.3, 0.1, 0],
}
const SANS_MODELE := {"gants": 0.17}       # posés au sol ou en icône, les deux gants se rapprochent

static var _repos: Array[Transform3D] = []      # place de chaque os, en mètres, dans la pose de référence
static var _noms := {}                          # os -> numéro
static var _peau: Skin
static var _sources := {}
static var _faites := {}
static var _coiffe := Transform3D()             # du repère où sont dessinés les couvre-chefs à celui de la tête
static var _etats := {}                         # silhouette -> tout ce qui précède : une veste se taille sur chacune
static var _mats := {}
static var _forme_du_corps := "h"

var _surfaces := {}          # matière -> tableaux de sommets


# ============================================================ Porter

## Ce que ce joueur porte, à partir de sa fiche : {emplacement: objet}.
static func portee(f: Dictionary) -> Dictionary:
	var r := {}
	for e: String in DB.EMPLACEMENTS:
		if f.get(e, "") != "":
			r[e] = f[e]
	return r


## Les vêtements choisis à la création qui dépasseraient d'une pièce de tenue sont remplacés dessous.
static func dessous(apparence: Dictionary, tenue: Dictionary) -> Dictionary:
	var a := apparence.duplicate()
	if tenue.has("jambes") or tenue.has("corps"):
		a["bas"] = 0
	if (tenue.has("armure") or tenue.has("corps")) and a["haut"] == 2:
		a["haut"] = 1
	if tenue.has("gants"):
		a["gants"] = 0
	if tenue.has("tete") and Apparence.COIFFURES[a["coiffure"]][1] == "capuche":
		a["coiffure"] = 3
	return a


static func poser(sq: Skeleton3D, tenue: Dictionary, forme := "h") -> void:
	for e: String in tenue:
		# Le manteau se porte par-dessus une veste, mais sous des plaques
		if e == "armure" and tenue.has("corps") and tenue[e] != "armure":
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = maille(tenue[e], forme)
		mi.skin = _peau
		sq.add_child(mi)
		mi.skeleton = NodePath("..")


static func maille(id: String, forme := "h") -> ArrayMesh:
	_preparer(forme)
	if not _faites.has(id):
		var t := Tenue.new()
		t.call("_" + id)
		_faites[id] = t._finir(true)
	return _faites[id]


## La même pièce, posée : pour l'icône, le sol et la main.
static func posee(id: String) -> ArrayMesh:
	_preparer()
	var t := Tenue.new()
	t.call("_" + id)
	var ecart: float = SANS_MODELE.get(DB.OBJETS[id]["emplacement"], 0.0)
	if ecart > 0.0:
		for s: Dictionary in t._surfaces.values():
			for i in s["p"].size():
				s["p"][i].x -= signf(s["p"][i].x) * ecart
	return t._finir(false)


## Cheveux sous un couvre-chef : on ne garde que ce qui dépasse en dessous.
static func couper_cheveux(m: Mesh, casque: String, forme := "h") -> Mesh:
	_preparer(forme)
	var cle := "%s/%s" % [m.resource_path, casque]
	if _faites.has(cle):
		return _faites[cle]
	var tab := m.surface_get_arrays(0)
	var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
	var pts: PackedVector3Array = tab[Mesh.ARRAY_VERTEX].duplicate()
	var garde := PackedInt32Array()
	# Le repère du couvre-chef, en mètres
	var vers := _coiffe.affine_inverse() * Transform3D(Basis().scaled(Vector3.ONE * 100.0), Vector3.ZERO) * _attache("Head", forme)
	for i in pts.size():
		pts[i] = vers * pts[i]
	for i in range(0, ix.size(), 3):
		var haut := -INF
		var c := Vector3.ZERO
		for k in 3:
			c += pts[ix[i + k]] / 3.0
			haut = maxf(haut, pts[ix[i + k]].y)
		if haut < bord(casque, atan2(c.x, c.z - TETE.z)):
			garde.append_array(ix.slice(i, i + 3))
	var r: Mesh = null
	if not garde.is_empty():
		tab[Mesh.ARRAY_INDEX] = garde
		r = ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	_faites[cle] = r
	return r


static func matiere(nom: String) -> ShaderMaterial:
	if not _mats.has(nom):
		var d: Array = MATIERES[nom]
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/tenue.gdshader")
		m.set_shader_parameter("couleur", d[0])
		m.set_shader_parameter("usure", d[1])
		m.set_shader_parameter("metal", d[2])
		m.set_shader_parameter("rugosite", d[3])
		m.set_shader_parameter("motif", d[4])
		_mats[nom] = m
	return _mats[nom]


# ============================================================ Le corps de référence

static func _preparer(forme := "h") -> void:
	if not _etats.has(forme):
		_etats[forme] = {"repos": [] as Array[Transform3D], "sources": {}, "faites": {}, "peau": null, "coiffe": Transform3D()}
	var etat: Dictionary = _etats[forme]
	_forme_du_corps = forme
	_repos = etat["repos"]
	_sources = etat["sources"]
	_faites = etat["faites"]
	_peau = etat["peau"]
	_coiffe = etat["coiffe"]
	if _peau:
		return
	var s := Modeles.scene(Apparence.MODELE)
	var sq: Skeleton3D = s.find_child("Skeleton3D", true, false)
	var monde := Transform3D.IDENTITY
	var n: Node = sq
	while n is Node3D:
		monde = (n as Node3D).transform * monde
		n = n.get_parent()
	Corps.allonger(sq, Apparence.attaches(forme).get_meta("longueurs"))
	# Le squelette au repos fait un pas ; la première image de l'attente, elle, est droite
	var anim: Animation = (s.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation(POSE)
	for t in anim.get_track_count():
		var os := sq.find_bone(anim.track_get_path(t).get_concatenated_subnames())
		if os < 0:
			continue
		match anim.track_get_type(t):
			Animation.TYPE_POSITION_3D: sq.set_bone_pose_position(os, anim.position_track_interpolate(t, 0.0))
			Animation.TYPE_ROTATION_3D: sq.set_bone_pose_rotation(os, anim.rotation_track_interpolate(t, 0.0))
			Animation.TYPE_SCALE_3D: sq.set_bone_pose_scale(os, anim.scale_track_interpolate(t, 0.0))
	_peau = Skin.new()
	for i in sq.get_bone_count():
		var parent := sq.get_bone_parent(i)
		_repos.append((_repos[parent] if parent >= 0 else monde) * sq.get_bone_pose(i))
		_noms[sq.get_bone_name(i)] = i
		_peau.add_bind(i, _repos[i].affine_inverse())
	s.free()
	etat["peau"] = _peau
	# Le crâne de cette silhouette : sa largeur, sa longueur et son sommet
	var vers := Transform3D(Basis().scaled(Vector3.ONE * 100.0), Vector3.ZERO) * _attache("Head", forme)
	var boite := AABB(Vector3(0.0, 0.1, 0.0), Vector3.ZERO)
	for p: Vector3 in (load("%s%s_tete.res" % [Apparence.PIECES, forme]) as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var q := vers * p
		if q.y > 0.07:
			boite = boite.expand(q)
	var taille := Vector3((boite.size.x / 2.0 + 0.016) / 0.114, 0.95, (boite.size.z / 2.0 + 0.017) / 0.129)
	_coiffe = Transform3D(Basis().scaled(taille), Vector3(0.0, boite.end.y + 0.022 - 0.257 * taille.y, boite.get_center().z - TETE.z * taille.z))
	etat["coiffe"] = _coiffe


## Du corps en mètres vers un os.
static func _attache(os: String, forme: String) -> Transform3D:
	var peau := Apparence.attaches(forme)
	for b in peau.get_bind_count():
		if peau.get_bind_name(b) == StringName(os):
			return peau.get_bind_pose(b)
	return Transform3D()


static func _os(nom: String) -> Vector3:
	return _repos[_noms[nom]].origin


## Un morceau du survivant, remis en mètres dans la pose de référence.
## Renvoie les sommets {p, n, d (vers où gonfler), os, poids} et les triangles, avec leurs bords libres.
static func _source(nom: String) -> Dictionary:
	if _sources.has(nom):
		return _sources[nom]
	var morceaux: Array = {"torse": ["haut_1"], "bras": ["haut_1"], "mains": ["mains"], "cou": ["tete", "corps_0"], "jambes": ["bas_0"], "bottes": ["pieds_0"]}[nom]
	var peau := Apparence.attaches(_forme_du_corps)
	var os_de := PackedInt32Array()
	var bras := {}
	for b in peau.get_bind_count():
		var o := String(peau.get_bind_name(b))
		os_de.append(_noms[o])
		if o.begins_with("UpperArm") or o.begins_with("LowerArm") or o.begins_with("Wrist"):
			bras[b] = true
	var r := {"p": PackedVector3Array(), "n": PackedVector3Array(), "d": PackedVector3Array(), "os": PackedInt32Array(), "poids": PackedFloat32Array(), "tri": PackedInt32Array(), "libre": PackedByteArray()}
	for morceau: String in morceaux:
		var tab := (load("%s%s_%s.res" % [Apparence.PIECES, _forme_du_corps, morceau]) as ArrayMesh).surface_get_arrays(0)
		var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
		var neuf := {}          # numéro d'origine -> numéro ici : beaucoup de sommets ne servent pas
		for j in ix.size():
			var i := ix[j]
			if nom == "torse" or nom == "bras":        # la chemise se partage en deux au niveau de l'épaule
				var part := 0.0
				var t := j - j % 3
				for k in 12:
					if bras.has(tab[Mesh.ARRAY_BONES][ix[t + k / 4] * 4 + k % 4]):
						part += tab[Mesh.ARRAY_WEIGHTS][ix[t + k / 4] * 4 + k % 4]
				if (part > 1.5) != (nom == "bras"):
					continue
			if not neuf.has(i):
				neuf[i] = r["p"].size()
				var p := Vector3.ZERO
				var nor := Vector3.ZERO
				for w in 4:
					var b: int = os_de[tab[Mesh.ARRAY_BONES][i * 4 + w]]
					var k: float = tab[Mesh.ARRAY_WEIGHTS][i * 4 + w]
					r["os"].append(b)
					r["poids"].append(k)
					if k > 0.0:
						var t := _repos[b] * peau.get_bind_pose(tab[Mesh.ARRAY_BONES][i * 4 + w])
						p += t * tab[Mesh.ARRAY_VERTEX][i] * k
						nor += (t.basis * tab[Mesh.ARRAY_NORMAL][i]).normalized() * k
				r["p"].append(p)
				r["n"].append(nor.normalized())
			r["tri"].append(neuf[i])
	# Les arêtes vives ont plusieurs sommets au même endroit : ils doivent s'écarter ensemble
	var ici := {}
	var place := PackedInt32Array()
	var sommes := PackedVector3Array()
	for i in r["p"].size():
		var c := Vector3i((r["p"][i] * 5000.0).round())
		if not ici.has(c):
			ici[c] = sommes.size()
			sommes.append(Vector3.ZERO)
		place.append(ici[c])
		sommes[ici[c]] += r["n"][i]
	for i in place.size():
		r["d"].append(sommes[place[i]].normalized())
	var aretes := {}
	for passe in 2:
		for i in range(0, r["tri"].size(), 3):
			for k in 3:
				var a := place[r["tri"][i + k]]
				var b := place[r["tri"][i + (k + 1) % 3]]
				var c := Vector2i(mini(a, b), maxi(a, b))
				if passe == 0:
					aretes[c] = aretes.get(c, 0) + 1
				else:
					r["libre"].append(int(aretes[c] == 1))
	_sources[nom] = r
	return r


# ============================================================ Tailler une pièce

func _surface(mat: String) -> Dictionary:
	if not _surfaces.has(mat):
		_surfaces[mat] = {"p": PackedVector3Array(), "n": PackedVector3Array(), "os": PackedInt32Array(), "poids": PackedFloat32Array(), "ix": PackedInt32Array()}
	return _surfaces[mat]


func _sommet(s: Dictionary, p: Vector3, n: Vector3, os: PackedInt32Array, poids: PackedFloat32Array) -> int:
	s["p"].append(p)
	s["n"].append(n)
	s["os"].append_array(os)
	s["poids"].append_array(poids)
	return s["p"].size() - 1


## Une face tournée vers ses normales.
func _triangle(s: Dictionary, a: int, b: int, c: int) -> void:
	var n: Vector3 = (s["p"][c] - s["p"][a]).cross(s["p"][b] - s["p"][a])
	s["ix"].append_array([a, b, c] if n.dot(s["n"][a] + s["n"][b] + s["n"][c]) >= 0.0 else [a, c, b])


## Coque à `ep` mètres du corps. Chaque limite est une fonction (point, normale) -> positif là où l'on garde ;
## la coupe est nette, et l'épaisseur se voit sur les bords.
func _coque(mat: String, source: String, ep: float, limites: Array = []) -> void:
	var src := _source(source)
	var s := _surface(mat)
	var P: PackedVector3Array = src["p"]
	var N: PackedVector3Array = src["n"]
	var tri: PackedInt32Array = src["tri"]
	var valeurs := []
	for l: Callable in limites:
		var v := PackedFloat32Array()
		for i in P.size():
			v.append(l.call(P[i], N[i]))
		valeurs.append(v)
	var faits := {}          # sommet d'origine -> sommet de la coque
	for i in range(0, tri.size(), 3):
		var dedans := true
		var dehors := false
		for v: PackedFloat32Array in valeurs:
			var a := int(v[tri[i]] >= 0.0) + int(v[tri[i + 1]] >= 0.0) + int(v[tri[i + 2]] >= 0.0)
			dedans = dedans and a == 3
			dehors = dehors or a == 0
		if dehors:
			continue
		# Sommets du morceau : [point, normale, écart, os, poids, valeurs, numéro d'origine]
		var poly := []
		var bords := []
		for k in 3:
			var q := tri[i + k]
			poly.append([P[q], N[q], src["d"][q], src["os"].slice(q * 4, q * 4 + 4), src["poids"].slice(q * 4, q * 4 + 4), valeurs.map(func(v): return v[q]), q])
			bords.append(src["libre"][i + k] == 1)
		if not dedans:
			for l in valeurs.size():
				var r := _couper(poly, bords, l)
				poly = r[0]
				bords = r[1]
				if poly.size() < 3:
					break
		if poly.size() < 3:
			continue
		var ids := []
		var centre := Vector3.ZERO
		for q: Array in poly:
			centre += q[0] / poly.size()
			if q[6] >= 0 and faits.has(q[6]):
				ids.append(faits[q[6]])
				continue
			ids.append(_sommet(s, q[0] + q[2] * ep, q[1], q[3], q[4]))
			if q[6] >= 0:
				faits[q[6]] = ids[-1]
		for k in range(1, poly.size() - 1):
			_triangle(s, ids[0], ids[k], ids[k + 1])
		for k in poly.size():
			if bords[k]:
				var a: Array = poly[k]
				var b: Array = poly[(k + 1) % poly.size()]
				var arete: Vector3 = (b[0] - a[0]).normalized()
				var vers: Vector3 = a[0] - centre
				vers = (vers - arete * vers.dot(arete)).normalized()
				var c := [_sommet(s, a[0] + a[2] * ep, vers, a[3], a[4]), _sommet(s, b[0] + b[2] * ep, vers, b[3], b[4]),
					_sommet(s, b[0], vers, b[3], b[4]), _sommet(s, a[0], vers, a[3], a[4])]
				_triangle(s, c[0], c[1], c[2])
				_triangle(s, c[0], c[2], c[3])


## Coupe un morceau le long d'une limite. Une arête née de la coupe devient un bord.
func _couper(poly: Array, bords: Array, l: int) -> Array:
	var r := []
	var br := []
	for k in poly.size():
		var a: Array = poly[k]
		var b: Array = poly[(k + 1) % poly.size()]
		var va: float = a[5][l]
		var vb: float = b[5][l]
		if va >= 0.0:
			r.append(a)
			br.append(bords[k])
		if (va >= 0.0) != (vb >= 0.0):
			var t := va / (va - vb)
			var pres: Array = a if t < 0.5 else b
			var v := []
			for x in a[5].size():
				v.append(lerpf(a[5][x], b[5][x], t))
			r.append([a[0].lerp(b[0], t), a[1].lerp(b[1], t).normalized(), a[2].lerp(b[2], t).normalized(), pres[3], pres[4], v, -1])
			br.append(true if va >= 0.0 else bords[k])
	return [r, br]


## Un volume simple attaché à un seul os ; t en mètres dans la pose de référence.
func _forme(mat: String, m: Mesh, t: Transform3D, os: String) -> void:
	var tab := (m as PrimitiveMesh).get_mesh_arrays()
	_rigide(mat, tab[Mesh.ARRAY_VERTEX], tab[Mesh.ARRAY_NORMAL], tab[Mesh.ARRAY_INDEX], t, PackedInt32Array([_noms[os], 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0]))


func _rigide(mat: String, pts: PackedVector3Array, nor: PackedVector3Array, ix: PackedInt32Array, t: Transform3D, os: PackedInt32Array, poids: PackedFloat32Array) -> void:
	var s := _surface(mat)
	var premier: int = s["p"].size()
	var bn := t.basis.inverse().transposed()
	for i in pts.size():
		_sommet(s, t * pts[i], (bn * nor[i]).normalized(), os, poids)
	for i in range(0, ix.size(), 3):
		_triangle(s, premier + ix[i], premier + ix[i + 1], premier + ix[i + 2])


## Tête de rivet sur la coque, au plus près d'un point.
func _rivet(mat: String, source: String, ep: float, p: Vector3, rayon := 0.0065) -> void:
	var src := _source(source)
	var q := 0
	for i in src["p"].size():
		if src["p"][i].distance_squared_to(p) < src["p"][q].distance_squared_to(p):
			q = i
	var tab := _boule(rayon).get_mesh_arrays()
	_rigide(mat, tab[Mesh.ARRAY_VERTEX], tab[Mesh.ARRAY_NORMAL], tab[Mesh.ARRAY_INDEX], Transform3D(Basis(), src["p"][q] + src["d"][q] * ep), src["os"].slice(q * 4, q * 4 + 4), src["poids"].slice(q * 4, q * 4 + 4))


static func _boule(r: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 8
	b.rings = 4
	return b


func _finir(porte: bool) -> ArrayMesh:
	var m := ArrayMesh.new()
	for mat: String in _surfaces:
		var s: Dictionary = _surfaces[mat]
		if s["ix"].is_empty():
			continue
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for p: Vector3 in s["p"]:
			uv.append(Vector2(p.x, p.y))
			uv2.append(Vector2(p.z, 0.0))
		var tab := []
		tab.resize(Mesh.ARRAY_MAX)
		tab[Mesh.ARRAY_VERTEX] = s["p"]
		tab[Mesh.ARRAY_NORMAL] = s["n"]
		tab[Mesh.ARRAY_TEX_UV] = uv
		tab[Mesh.ARRAY_TEX_UV2] = uv2
		tab[Mesh.ARRAY_INDEX] = s["ix"]
		if porte:
			tab[Mesh.ARRAY_BONES] = s["os"]
			tab[Mesh.ARRAY_WEIGHTS] = s["poids"]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
		m.surface_set_material(m.get_surface_count() - 1, matiere(mat))
	return m


# ============================================================ Limites

static func _entre(bas: float, haut: float) -> Array:
	return [func(p: Vector3, _n: Vector3) -> float: return p.y - bas, func(p: Vector3, _n: Vector3) -> float: return haut - p.y]


## Autour d'un point et de son symétrique.
static func _pres(c: Vector3, r: float) -> Callable:
	return func(p: Vector3, _n: Vector3) -> float: return r - minf(p.distance_to(c), p.distance_to(Vector3(-c.x, c.y, c.z)))


## Le côté tourné vers une direction (à gauche ; en miroir à droite).
static func _cote(dir: Vector3, seuil: float) -> Callable:
	return func(p: Vector3, n: Vector3) -> float: return n.dot(Vector3(dir.x * signf(p.x), dir.y, dir.z)) - seuil


## Une part de l'avant-bras : 0 au coude, 1 au poignet.
static func _avant_bras(de: float, a: float) -> Array:
	var f := func(p: Vector3) -> float:
		var c := ".L" if p.x > 0.0 else ".R"
		var coude := _os("LowerArm" + c)
		var axe := _os("Wrist" + c) - coude
		return (p - coude).dot(axe) / axe.length_squared()
	return [func(p: Vector3, _n: Vector3) -> float: return f.call(p) - de, func(p: Vector3, _n: Vector3) -> float: return a - f.call(p)]


static func _loin_du_poignet(de: float, a: float) -> Array:
	var f := func(p: Vector3) -> float: return p.distance_to(_os("Wrist.L" if p.x > 0.0 else "Wrist.R"))
	return [func(p: Vector3, _n: Vector3) -> float: return f.call(p) - de, func(p: Vector3, _n: Vector3) -> float: return a - f.call(p)]


# ============================================================ Tête

const TETE := Vector3(0.0, 0.125, 0.012)      # milieu du crâne dans le repère de l'os de la tête

## Hauteur du bas d'un couvre-chef selon l'angle (0 devant, PI derrière).
static func bord(casque: String, a: float) -> float:
	var d := absf(angle_difference(0.0, a))
	match casque:
		"bonnet": return lerpf(0.152, 0.075, smoothstep(0.3, 2.6, d))
		"casque_cuir": return lerpf(0.145, 0.0, smoothstep(0.75, 1.25, d)) + 0.035 * smoothstep(2.0, 2.7, d)
		"casque_fer": return lerpf(0.130, 0.045, smoothstep(0.7, 1.35, d))
	return 1.0


## Calotte autour du crâne : r = demi-largeur et demi-longueur, du bord jusqu'au sommet.
## bas et haut : seulement une bande, en mètres au-dessus du bord ; angle : seulement devant.
func _calotte(mat: String, casque: String, r: Vector2, sommet: float, bas := 0.0, haut := INF, angle := PI) -> void:
	const TOUR := 28
	const RANGS := 9
	var pts := PackedVector3Array()
	var nor := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in TOUR + 1:
		var a := lerpf(-angle, angle, i / float(TOUR))
		var b := bord(casque, a) + bas
		var fin := minf(sommet, b + haut)
		for k in RANGS + 1:
			var t := k / float(RANGS)
			# Plus de rangs vers le haut, là où ça s'arrondit
			var y := lerpf(b, fin, 1.0 - pow(1.0 - t, 1.7))
			var h := clampf((y - TETE.y) / (sommet - TETE.y), 0.0, 1.0)
			var e := sqrt(1.0 - pow(h, 2.4)) * lerpf(0.93, 1.0, clampf((y - 0.0) / 0.10, 0.0, 1.0))
			pts.append(Vector3(sin(a) * r.x * e, y, TETE.z + cos(a) * r.y * e))
			nor.append(Vector3(sin(a) / r.x, 0.0, cos(a) / r.y).normalized() * maxf(e, 0.0) + Vector3.UP * pow(h, 1.6) * 1.1)
			if i > 0 and k > 0:
				var q := i * (RANGS + 1) + k
				ix.append_array([q, q - 1, q - RANGS - 2, q, q - RANGS - 2, q - RANGS - 1])
	_rigide(mat, pts, nor, ix, _tete(), PackedInt32Array([_noms["Head"], 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0]))


## Repère de la tête, en mètres.
static func _tete() -> Transform3D:
	return _repos[_noms["Head"]].orthonormalized() * _coiffe


func _bonnet() -> void:
	_calotte("laine", "bonnet", Vector2(0.114, 0.135), 0.264)
	_calotte("laine", "bonnet", Vector2(0.123, 0.144), 0.264, -0.012, 0.045)


func _casque_cuir() -> void:
	_calotte("cuir", "casque_cuir", Vector2(0.114, 0.129), 0.257)
	_calotte("mouton", "casque_cuir", Vector2(0.117, 0.132), 0.257, -0.008, 0.016)
	# Lunettes relevées sur le front
	var t := _tete()
	for c: float in [-1.0, 1.0]:
		var o := t * Transform3D(Basis(Vector3.UP, c * 0.32) * Basis(Vector3.RIGHT, PI / 2 - 0.22), Vector3(c * 0.040, 0.182, TETE.z + 0.122))
		_forme("laiton", _disque(0.034, 0.028), o, "Head")
		_forme("verre", _disque(0.027, 0.032), o, "Head")
	_forme("cuir_noir", _bloc(Vector3(0.018, 0.012, 0.016)), t * Transform3D(Basis(), Vector3(0, 0.182, TETE.z + 0.130)), "Head")
	_sangle("cuir_noir", 0.170, 0.026, Vector2(0.1165, 0.1315), 0.257)


func _casque_fer() -> void:
	_calotte("tole", "casque_fer", Vector2(0.117, 0.133), 0.262)
	_calotte("tole_sombre", "casque_fer", Vector2(0.1215, 0.1375), 0.262, -0.004, 0.024)
	var t := _tete()
	# Arête du front à la nuque
	for i in 11:
		var a := lerpf(-1.15, 1.35, i / 10.0)
		var p := Vector3(0, TETE.y + cos(a) * 0.137, TETE.z - sin(a) * 0.134)
		_forme("tole_sombre", _bloc(Vector3(0.022, 0.012, 0.042)), t * Transform3D(Basis(Vector3.RIGHT, -a), p), "Head")
	# Visière et nasal
	for i in 9:
		var a := lerpf(-0.75, 0.75, i / 8.0)
		var p := Vector3(sin(a) * 0.128, bord("casque_fer", a) + 0.004, TETE.z + cos(a) * 0.146)
		_forme("tole_sombre", _bloc(Vector3(0.030, 0.006, 0.040)), t * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35), p), "Head")
	for i in 14:
		var a := (i + 0.5) * TAU / 14.0 - PI
		_forme("laiton", _boule(0.0055), t * Transform3D(Basis(), Vector3(sin(a) * 0.1225, bord("casque_fer", a) + 0.009, TETE.z + cos(a) * 0.1385)), "Head")


## Bande horizontale autour d'une calotte.
func _sangle(mat: String, y: float, h: float, r: Vector2, sommet: float) -> void:
	var pts := PackedVector3Array()
	var nor := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in 29:
		var a := i * TAU / 28.0
		for k in 2:
			var yy := y + (k - 0.5) * h
			var e := sqrt(1.0 - pow(clampf((yy - TETE.y) / (sommet - TETE.y), 0.0, 1.0), 2.4))
			pts.append(Vector3(sin(a) * r.x * e, yy, TETE.z + cos(a) * r.y * e))
			nor.append(Vector3(sin(a), 0.2, cos(a)).normalized())
		if i > 0:
			var q := i * 2
			ix.append_array([q, q + 1, q - 2, q + 1, q - 1, q - 2])
	_rigide(mat, pts, nor, ix, _tete(), PackedInt32Array([_noms["Head"], 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0]))


static func _disque(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	c.rings = 1
	return c


static func _bloc(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


# ============================================================ Torse

func _veste_matelassee() -> void:
	_coque("toile", "torse", 0.022)
	_coque("toile", "bras", 0.019, _avant_bras(-2.0, 0.93))
	_coque("toile_unie", "bras", 0.023, _avant_bras(0.84, 0.95))
	_col("toile", 0.026)
	_devant("laiton", 0.0245, 0.006)


func _veste_cuir() -> void:
	_coque("cuir", "torse", 0.015)
	_coque("cuir", "bras", 0.013, _avant_bras(-2.0, 0.95))
	_coque("cuir_noir", "torse", 0.026, [_pres(_epaule(), 0.105)])
	_coque("cuir_noir", "bras", 0.021, [_pres(_os("LowerArm.L"), 0.062)])
	_coque("cuir_noir", "torse", 0.022, _entre(_taille(), _taille() + 0.042))
	_col("cuir_noir", 0.020)
	_devant("laiton", 0.018, 0.005)


func _armure() -> void:
	var cou := _os("Neck")
	var large := func(p: Vector3, _n: Vector3) -> float: return absf(_epaule().x) - 0.012 - absf(p.x)
	var encolure := func(p: Vector3, _n: Vector3) -> float: return Vector3(p.x, (p.y - cou.y) * 0.8, p.z - cou.z).length() - 0.098
	var t := _taille()
	_coque("cuir_noir", "torse", 0.013, [large, encolure])
	_coque("tole", "torse", 0.030, _entre(t + 0.16, 9.0) + [large, encolure])
	for i in 3:                # lames qui se chevauchent sur le ventre
		_coque("tole_sombre" if i % 2 else "tole", "torse", 0.027 - i * 0.003, _entre(t + 0.105 - i * 0.055, t + 0.168 - i * 0.055) + [large])
	_coque("tole_sombre", "torse", 0.040, [_pres(_epaule() + Vector3(0.0, 0.01, 0.0), 0.088)])
	_coque("tole", "torse", 0.034, [_pres(_epaule() + Vector3(0.012, -0.035, 0.0), 0.098)])
	for x: float in [-0.11, -0.05, 0.05, 0.11]:
		for z: float in [-0.3, 0.4]:
			_rivet("laiton", "torse", 0.031, Vector3(x, t + 0.185, z))


func _manteau() -> void:
	_coque("manteau", "torse", 0.019)
	_coque("manteau", "bras", 0.016, _avant_bras(-2.0, 0.97))
	_coque("mouton", "bras", 0.024, _avant_bras(0.84, 0.99))
	_col("mouton", 0.034)
	_jupe("manteau", _taille() + 0.03, _os("LowerLeg.L").y + 0.03)
	_coque("cuir_noir", "torse", 0.027, _entre(_taille() + 0.02, _taille() + 0.062))


## Pans d'un manteau, ouverts devant : le haut suit le bassin, le bas suit chaque jambe.
func _jupe(mat: String, haut: float, bas: float) -> void:
	const TOUR := 32
	const RANGS := 8
	var s := _surface(mat)
	var premier: int = s["p"].size()
	var c := _os("Hips")
	for i in TOUR + 1:
		var a := lerpf(0.10, TAU - 0.10, i / float(TOUR))
		for k in RANGS + 1:
			var t := k / float(RANGS)
			var r := Vector2(lerpf(0.178, 0.232, t), lerpf(0.138, 0.200, t))
			var p := Vector3(sin(a) * r.x, lerpf(haut, bas, t), c.z + cos(a) * r.y)
			var jambe := 0.85 * smoothstep(0.12, 0.85, t)
			var gauche := smoothstep(-0.09, 0.09, p.x)
			_sommet(s, p, Vector3(sin(a) / r.x, 0.9, cos(a) / r.y).normalized(), PackedInt32Array([_noms["Hips"], _noms["UpperLeg.L"], _noms["UpperLeg.R"], 0]),
				PackedFloat32Array([1.0 - jambe, jambe * gauche, jambe * (1.0 - gauche), 0.0]))
			if i > 0 and k > 0:
				var q := premier + i * (RANGS + 1) + k
				_triangle(s, q, q - 1, q - RANGS - 2)
				_triangle(s, q, q - RANGS - 2, q - RANGS - 1)


func _col(mat: String, ep: float) -> void:
	var y := _os("Neck").y
	_coque(mat, "cou", ep, _entre(y - 0.045, y + 0.012))


## Fermeture au milieu du devant.
func _devant(mat: String, ep: float, demi: float) -> void:
	_coque(mat, "torse", ep, [func(p: Vector3, _n: Vector3) -> float: return demi - absf(p.x), func(_p: Vector3, n: Vector3) -> float: return n.z - 0.1])


static func _epaule() -> Vector3:
	return _os("UpperArm.L")


static func _taille() -> float:
	return _os("Abdomen").y


# ============================================================ Mains

func _mitaines() -> void:
	_coque("laine", "mains", 0.004, _loin_du_poignet(-1.0, 0.125))
	_coque("laine", "bras", 0.021, _avant_bras(0.80, 9.0))


func _gants_cuir() -> void:
	_coque("cuir", "mains", 0.0025)
	_coque("cuir", "bras", 0.023, _avant_bras(0.66, 9.0))
	_coque("cuir_noir", "bras", 0.026, _avant_bras(0.84, 0.92))


func _gantelets_fer() -> void:
	_coque("cuir_noir", "mains", 0.0025)
	_coque("cuir_noir", "bras", 0.021, _avant_bras(0.42, 9.0))
	var dehors := _cote(Vector3(0.9, 0.0, 0.1), -0.15)
	_coque("tole", "bras", 0.030, _avant_bras(0.46, 0.98) + [dehors])
	_coque("tole_sombre", "bras", 0.034, _avant_bras(0.60, 0.68) + [dehors])
	_coque("tole_sombre", "mains", 0.013, _loin_du_poignet(0.028, 0.092) + [_cote(Vector3(1, 0, 0.1), 0.35)])


# ============================================================ Jambes et pieds

func _genou() -> Vector3:
	return _os("LowerLeg.L")


func _pantalon_matelasse() -> void:
	_coque("toile", "jambes", 0.013)
	_coque("toile_unie", "jambes", 0.021, [_pres(_genou(), 0.095), _cote(Vector3.BACK, 0.1)])


func _jambieres_cuir() -> void:
	var g := _genou().y
	_coque("cuir_noir", "jambes", 0.008)
	_coque("cuir", "jambes", 0.019, _entre(g + 0.09, g + 0.33) + [_cote(Vector3(0.6, 0.0, 0.8), -0.1)])
	_coque("cuir", "jambes", 0.026, [_pres(_genou(), 0.085), _cote(Vector3.BACK, 0.0)])
	for y: float in [0.13, 0.27]:
		_coque("cuir_noir", "jambes", 0.022, _entre(g + y, g + y + 0.028))


func _jambieres_fer() -> void:
	var g := _genou().y
	var devant := _cote(Vector3(0.35, 0.0, 0.94), -0.05)
	_coque("toile_unie", "jambes", 0.007)
	_coque("tole", "jambes", 0.024, _entre(g + 0.07, g + 0.31) + [devant])
	_coque("tole", "jambes", 0.024, _entre(g - 0.31, g - 0.07) + [devant])
	_coque("tole_sombre", "jambes", 0.034, [_pres(_genou(), 0.085), _cote(Vector3.BACK, 0.05)])
	for y: float in [-0.26, -0.12, 0.12, 0.26]:
		_coque("cuir", "jambes", 0.014, _entre(g + y - 0.014, g + y + 0.014))
	for y: float in [-0.10, 0.10, 0.28]:
		for x: float in [-0.04, 0.04]:
			for c: float in [-1.0, 1.0]:
				_rivet("laiton", "jambes", 0.025, Vector3((_genou().x + x) * c, g + y, 0.3))


## Le pied, puis une tige qui serre le pantalon jusqu'à `haut`.
func _botte(mat: String, haut: float) -> void:
	_coque(mat, "bottes", 0.015, _entre(-1.0, 0.16))
	_coque(mat, "jambes", 0.020, _entre(-1.0, haut))


func _bottes_fourrees() -> void:
	_botte("cuir", 0.37)
	_coque("mouton", "jambes", 0.034, _entre(0.32, 0.40))


func _bottes_cuir() -> void:
	_botte("cuir", 0.41)
	_coque("cuir_noir", "jambes", 0.025, _entre(0.36, 0.41))
	_coque("cuir_noir", "jambes", 0.025, _entre(0.17, 0.20))


func _bottes_fer() -> void:
	_botte("cuir_noir", 0.24)
	_coque("tole", "bottes", 0.021, [func(p: Vector3, _n: Vector3) -> float: return p.z - _os("Foot.L").z - 0.10, func(p: Vector3, _n: Vector3) -> float: return p.y - 0.012])
	_coque("tole_sombre", "jambes", 0.029, _entre(0.14, 0.235) + [_cote(Vector3.BACK, 0.0)])
