extends Node
## Découpe les personnages en pièces séparées pour la création du survivant :
## visages sans cheveux, coiffures et barbes. À relancer seulement si on change ces modèles :
##   godot --headless --path . res://tools/pieces_survivant.tscn

const SOURCE := "res://assets/models/personnages/"
const SORTIE := SOURCE + "pieces/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SORTIE)
	# Homme : cheveux en mèches séparées, tout ce qui est sous l'oreille est de la barbe
	var a := _tete("adventurer")
	_visage("visage_1", a, ["Skin", "Eyebrows", "Eye"])
	var m := _meches(a, "Hair")
	_piece("cheveux_meches", m.filter(func(x): return x["c"].y > 0.08))
	_piece("barbe_moustache", m.filter(func(x): return x["n"] == 120))
	_piece("barbe_bouc", m.filter(func(x): return x["n"] == 120 or x["c"].y < 0.0))
	_piece("barbe_courte", m.filter(func(x): return x["c"].y < 0.08))
	_piece("cheveux_crete", _crete(m))
	# Homme mûr : la couronne est retirée, ses sourcils sont rangés avec les cheveux
	var r := _tete("visage_roi")
	_visage("visage_3", r, ["Skin", "Eye"])
	m = _meches(r, "Hair_White")
	var sourcil := func(x): return x["n"] == 36 and x["c"].y > 0.1
	_piece("sourcils_3", m.filter(sourcil))
	var arriere := m.filter(func(x): return x["c"].y > 0.08 and not sourcil.call(x))
	_piece("cheveux_arriere", arriere)
	_piece("barbe_fournie", m.filter(func(x): return x["c"].y < 0.08))
	_piece("cheveux_chignon", arriere + [_boule(Vector3(0, 0.215, -0.115), Vector3(0.048, 0.044, 0.048))])
	_piece("cheveux_queue", arriere + _queue())
	# Femme : carré long et capuche
	var f := _tete("hooded_adventurer")
	_visage("visage_2", f, ["Skin", "Brown"])
	_crane(a)
	_piece("cheveux_carre", _meches(f, "White") + _allonger(arriere.filter(func(x): return x["c"].z < 0.02)))
	_piece("capuche", _meches(f, "DarkBrown"))
	_corps("corps_1", "adventurer", "Adventurer_Body")
	_corps("corps_2", "hooded_adventurer", "Medieval_Body")
	get_tree().quit()


## Haut du corps : la peau est séparée en bras et mains, pour les manches longues et les gants.
func _corps(nom: String, modele: String, maillage: String) -> void:
	var s: Node3D = load(SOURCE + modele + ".glb").instantiate()
	add_child(s)
	var mi: MeshInstance3D = s.find_child(maillage, true, false)
	var sq: Skeleton3D = s.find_child("Skeleton3D", true, false)
	var m := ArrayMesh.new()
	for n in mi.mesh.get_surface_count():
		var tab := mi.mesh.surface_get_arrays(n)
		var mat := mi.mesh.surface_get_material(n)
		var pas: int = tab[Mesh.ARRAY_BONES].size() / tab[Mesh.ARRAY_VERTEX].size()
		var parts := {mat.resource_name: tab[Mesh.ARRAY_INDEX]}
		if mat.resource_name == "Skin":
			parts = {"Skin": PackedInt32Array(), "Bras": PackedInt32Array(), "Mains": PackedInt32Array()}
			var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size(), 3):
				var poids := {"Skin": 0.0, "Bras": 0.0, "Mains": 0.0}
				for k in 3:
					for w in pas:
						var j: int = ix[i + k] * pas + w
						var b: int = tab[Mesh.ARRAY_BONES][j]
						var os := String(mi.skin.get_bind_name(b))
						if os == "":
							os = sq.get_bone_name(mi.skin.get_bind_bone(b))
						var zone := "Mains"
						if os.contains("Arm"):
							zone = "Bras"
						elif os.begins_with("Shoulder") or os in ["Chest", "Torso", "Neck", "Abdomen", "Body", "Hips", "Head"]:
							zone = "Skin"
						poids[zone] += tab[Mesh.ARRAY_WEIGHTS][j]
				var ou: String = poids.keys().reduce(func(x, y): return x if poids[x] >= poids[y] else y)
				parts[ou].append_array(ix.slice(i, i + 3))
		if maillage == "Medieval_Body" and mat.resource_name == "Black":
			parts["Black"] = _sans_col(tab, mi.skin, sq, pas)
		for p: String in parts:
			if parts[p].is_empty():
				continue
			var t2 := tab.duplicate()
			t2[Mesh.ARRAY_INDEX] = parts[p]
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t2, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if pas == 8 else 0)
			m.surface_set_name(m.get_surface_count() - 1, p)
			# Les couleurs sont posées par Apparence ; celles d'origine servent pour le reste
			m.surface_set_material(m.get_surface_count() - 1, mat if p == mat.resource_name else null)
		print(nom, " ", parts.keys())
	ResourceSaver.save(m, SORTIE + nom + ".res", ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(mi.skin, SORTIE + nom + "_peau.res", ResourceSaver.FLAG_COMPRESS)


## Le col de la tunique était caché par la capuche ; sans elle, il traverse le cou.
func _sans_col(tab: Array, peau: Skin, sq: Skeleton3D, pas: int) -> PackedInt32Array:
	var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
	var r := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		var cou := 0.0
		for k in 3:
			for w in pas:
				var j: int = ix[i + k] * pas + w
				var b: int = tab[Mesh.ARRAY_BONES][j]
				var os := String(peau.get_bind_name(b))
				if os == "":
					os = sq.get_bone_name(peau.get_bind_bone(b))
				if os in ["Neck", "Head"]:
					cou += tab[Mesh.ARRAY_WEIGHTS][j] / 3.0
		if cou < 0.4:
			r.append_array(ix.slice(i, i + 3))
	return r


func _tete(nom: String) -> Dictionary:
	var s: Node3D = load(SOURCE + nom + ".glb").instantiate()
	add_child(s)
	var mi: MeshInstance3D = s.find_children("*Head*", "MeshInstance3D", true, false)[0]
	var sq: Skeleton3D = s.find_child("Skeleton3D", true, false)
	for i in mi.skin.get_bind_count():
		if mi.skin.get_bind_name(i) == &"Head" or mi.skin.get_bind_bone(i) == sq.find_bone("Head"):
			return {"mi": mi, "pose": mi.skin.get_bind_pose(i)}
	return {}


## Visage animé (le cou suit le corps) : seulement les surfaces voulues.
func _visage(nom: String, t: Dictionary, garder: Array) -> void:
	var mi: MeshInstance3D = t["mi"]
	var m := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(s)
		if mat.resource_name in garder:
			var tab := mi.mesh.surface_get_arrays(s)
			var huit: bool = tab[Mesh.ARRAY_BONES].size() == tab[Mesh.ARRAY_VERTEX].size() * 8
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if huit else 0)
			m.surface_set_name(m.get_surface_count() - 1, mat.resource_name)
	ResourceSaver.save(m, SORTIE + nom + ".res", ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(mi.skin, SORTIE + nom + "_peau.res", ResourceSaver.FLAG_COMPRESS)


## Le visage de femme n'a ni arrière du crâne ni cou : on les prend sur celui d'homme.
func _crane(t: Dictionary) -> void:
	var mi: MeshInstance3D = t["mi"]
	var pose: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * 100.0), Vector3.ZERO) * t["pose"]
	for s in mi.mesh.get_surface_count():
		if mi.mesh.surface_get_material(s).resource_name != "Skin":
			continue
		var tab := mi.mesh.surface_get_arrays(s)
		var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
		var garde := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var c: Vector3 = pose * ((tab[Mesh.ARRAY_VERTEX][ix[i]] + tab[Mesh.ARRAY_VERTEX][ix[i + 1]] + tab[Mesh.ARRAY_VERTEX][ix[i + 2]]) / 3.0)
			if c.y < -0.03 or c.z < (0.1 if c.y > 0.13 else (0.082 if c.y > 0.03 else 0.068)):
				garde.append_array(ix.slice(i, i + 3))
		tab[Mesh.ARRAY_INDEX] = garde
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if tab[Mesh.ARRAY_BONES].size() == tab[Mesh.ARRAY_VERTEX].size() * 8 else 0)
		m.surface_set_name(0, "Skin")
		ResourceSaver.save(m, SORTIE + "crane_2.res", ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(mi.skin, SORTIE + "crane_2_peau.res", ResourceSaver.FLAG_COMPRESS)


## Sépare une surface en morceaux qui ne se touchent pas, en mètres dans le repère de la tête.
func _meches(t: Dictionary, materiau: String) -> Array:
	var mesh: Mesh = t["mi"].mesh
	var pose: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * 100.0), Vector3.ZERO) * t["pose"]
	for s in mesh.get_surface_count():
		if mesh.surface_get_material(s).resource_name != materiau:
			continue
		var tab := mesh.surface_get_arrays(s)
		var ids := {}
		var chef := []
		var sommet := []
		for p: Vector3 in tab[Mesh.ARRAY_VERTEX]:
			var c := (p * 2000.0).round()
			if not ids.has(c):
				ids[c] = chef.size()
				chef.append(chef.size())
			sommet.append(ids[c])
		var racine := func(i: int) -> int:
			while chef[i] != i:
				i = chef[i]
			return i
		var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			var q: int = racine.call(sommet[ix[i]])
			chef[racine.call(sommet[ix[i + 1]])] = q
			chef[racine.call(sommet[ix[i + 2]])] = q
		var groupes := {}
		for i in range(0, ix.size(), 3):
			var g: Dictionary = groupes.get_or_add(racine.call(sommet[ix[i]]), {"p": PackedVector3Array(), "nor": PackedVector3Array()})
			for k in 3:
				g["p"].append(pose * tab[Mesh.ARRAY_VERTEX][ix[i + k]])
				g["nor"].append((pose.basis * tab[Mesh.ARRAY_NORMAL][ix[i + k]]).normalized())
		for g: Dictionary in groupes.values():
			_mesurer(g)
		return groupes.values()
	return []


func _mesurer(g: Dictionary) -> void:
	var b := AABB(g["p"][0], Vector3.ZERO)
	for p: Vector3 in g["p"]:
		b = b.expand(p)
	g["c"] = b.get_center()
	g["n"] = g["p"].size() / 3


func _piece(nom: String, morceaux: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g: Dictionary in morceaux:
		for i in g["p"].size():
			st.set_normal(g["nor"][i])
			st.add_vertex(g["p"][i])
	st.index()
	ResourceSaver.save(st.commit(), SORTIE + nom + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s : %d mèches" % [nom, morceaux.size()])


## Le carré d'origine n'a pas de dos (il était sous la capuche) : on descend les mèches arrière jusqu'à la nuque.
func _allonger(morceaux: Array) -> Array:
	var r := []
	for g: Dictionary in morceaux:
		var p := PackedVector3Array()
		for v: Vector3 in g["p"]:
			p.append(Vector3(v.x * 1.03, v.y if v.y > 0.15 else 0.15 + (v.y - 0.15) * 1.45, v.z * 1.03))
		r.append({"p": p, "nor": g["nor"], "c": g["c"], "n": g["n"]})
	return r


func _boule(centre: Vector3, rayons: Vector3, incline := 0.0) -> Dictionary:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 8
	s.rings = 4
	var tab := s.get_mesh_arrays()
	var t := Transform3D(Basis(Vector3.RIGHT, incline) * Basis().scaled(rayons), centre)
	var g := {"p": PackedVector3Array(), "nor": PackedVector3Array()}
	var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
	for i in range(0, ix.size(), 3):
		var tri := [t * tab[0][ix[i]], t * tab[0][ix[i + 1]], t * tab[0][ix[i + 2]]]
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		if n == Vector3.ZERO:
			continue
		for p: Vector3 in tri:
			g["p"].append(p)
			g["nor"].append(n)
	_mesurer(g)
	return g


## Queue de cheval : quelques boules qui s'affinent vers la nuque.
func _queue() -> Array:
	return [_boule(Vector3(0, 0.165, -0.125), Vector3(0.026, 0.026, 0.03)), _boule(Vector3(0, 0.095, -0.158), Vector3(0.036, 0.085, 0.032), 0.25),
		_boule(Vector3(0, 0.005, -0.165), Vector3(0.027, 0.075, 0.024), 0.0)]


## Crête : des pointes dressées du front à la nuque.
func _crete(_m: Array) -> Array:
	var r := []
	for i in 7:
		var a := lerpf(-0.55, 1.75, i / 6.0)      # du front vers la nuque
		var dir := Vector3(0, cos(a), -sin(a))
		r.append(_boule(Vector3(0, 0.125, 0.0) + dir * 0.125, Vector3(0.017, 0.062 - absf(i - 2.5) * 0.004, 0.034), -a))
	return r
