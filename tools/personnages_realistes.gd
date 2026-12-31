extends Node
## Range dans le jeu les morceaux fabriqués par tools/personnages_realistes.py :
##   godot --headless --path . res://tools/personnages_realistes.tscn -- <dossier de travail>
## Chaque morceau garde aussi une version très simple pour son ombre (voir OmbreCorps).

const SORTIE := "res://assets/models/humains/"
const SANS_OMBRE := ["yeux", "sourcils", "barbe_courte", "barbe_moustache", "barbe_bouc"]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(SORTIE)
	for f in DirAccess.get_files_at(a[0]):
		var nom := f.get_basename()
		match f.get_extension():
			"bin": _morceau(a[0].path_join(f), nom)
			"json": _peau(a[0].path_join(f), nom)
			"webp": _image(a[0].path_join(f), nom)
	get_tree().quit()


func _morceau(source: String, nom: String) -> void:
	var f := FileAccess.open(source, FileAccess.READ)
	var n := f.get_32()
	var ni := f.get_32()
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
	tab[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
	tab[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
	tab[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array()
	tab[Mesh.ARRAY_WEIGHTS] = f.get_buffer(n * 16).to_float32_array()
	tab[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	var st := SurfaceTool.new()
	st.create_from_arrays(tab)
	st.generate_tangents()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(60.0, 25.0, [])
	var m := im.get_mesh()
	m.resource_name = nom
	if nom.substr(2) in SANS_OMBRE:
		m.set_meta("ombre", [])
	else:
		m.set_meta("ombre", _simple(im, ni))
	ResourceSaver.save(m, SORTIE + nom + ".res", ResourceSaver.FLAG_COMPRESS)


## La finesse qui garde environ un quart des triangles, avec ses seuls sommets : [points, os, poids, triangles].
func _simple(im: ImporterMesh, ni: int) -> Array:
	var tab := im.get_surface_arrays(0)
	var ix: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		var q := im.get_surface_lod_indices(0, l)
		if q.size() >= ni * 0.12 or l == 0:
			ix = q
	var neuf := {}
	var r := [PackedVector3Array(), PackedInt32Array(), PackedFloat32Array(), PackedInt32Array()]
	for i in ix:
		if not neuf.has(i):
			neuf[i] = r[0].size()
			r[0].append(tab[Mesh.ARRAY_VERTEX][i])
			r[1].append_array(tab[Mesh.ARRAY_BONES].slice(i * 4, i * 4 + 4))
			r[2].append_array(tab[Mesh.ARRAY_WEIGHTS].slice(i * 4, i * 4 + 4))
		r[3].append(neuf[i])
	return r


func _peau(source: String, nom: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
	var peau := Skin.new()
	for i in d["os"].size():
		var v: Array = d["attaches"][i]
		peau.add_named_bind(d["os"][i], Transform3D(Vector3(v[0], v[4], v[8]), Vector3(v[1], v[5], v[9]), Vector3(v[2], v[6], v[10]), Vector3(v[3], v[7], v[11])))
	peau.set_meta("longueurs", d["longueurs"])
	ResourceSaver.save(peau, SORTIE + nom + "_attaches.res", ResourceSaver.FLAG_COMPRESS)


func _image(source: String, nom: String) -> void:
	var image := SORTIE + nom + ".webp"
	DirAccess.copy_absolute(source, ProjectSettings.globalize_path(image))
	if not FileAccess.file_exists(image + ".import"):
		var r := ConfigFile.new()
		r.set_value("remap", "importer", "texture")
		r.set_value("remap", "type", "CompressedTexture2D")
		r.set_value("deps", "source_file", image)
		r.set_value("params", "compress/mode", 2)
		r.set_value("params", "compress/normal_map", 1 if nom.ends_with("_n") else 2)
		r.set_value("params", "mipmaps/generate", true)
		r.save(image + ".import")
