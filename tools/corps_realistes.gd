extends Node
## Range dans le jeu les corps fabriqués par tools/corps_realistes.py :
##   godot --headless --path . res://tools/corps_realistes.tscn -- <dossier de travail> [noms]
## Chaque corps donne un maillage avec ses finesses selon la distance, et sa peau (attaches aux os par leur nom).

const SORTIE := "res://assets/models/corps/"


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(SORTIE)
	for f in DirAccess.get_files_at(a[0]):
		if f.ends_with(".bin") and (a.size() < 2 or f.get_basename() in a.slice(1)):
			_ranger(a[0].path_join(f.get_basename()), f.get_basename())
	get_tree().quit()


func _ranger(source: String, nom: String) -> void:
	var f := FileAccess.open(source + ".bin", FileAccess.READ)
	var n := f.get_32()
	var ni := f.get_32()
	var pos := f.get_buffer(n * 12).to_vector3_array()
	var nor := f.get_buffer(n * 12).to_vector3_array()
	var uv := f.get_buffer(n * 8).to_vector2_array()
	var os := f.get_buffer(n * 16).to_int32_array()
	var poids := f.get_buffer(n * 16).to_float32_array()
	var ix := f.get_buffer(ni * 4).to_int32_array()
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = pos
	tab[Mesh.ARRAY_NORMAL] = nor
	tab[Mesh.ARRAY_TEX_UV] = uv
	tab[Mesh.ARRAY_BONES] = os
	tab[Mesh.ARRAY_WEIGHTS] = poids
	tab[Mesh.ARRAY_INDEX] = ix
	var st := SurfaceTool.new()
	st.create_from_arrays(tab)
	st.generate_tangents()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(60.0, 25.0, [])
	var m := im.get_mesh()
	m.resource_name = nom
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source + ".json"))
	var peau := Skin.new()
	for i in d["os"].size():
		var v: Array = d["attaches"][i]
		peau.add_named_bind(d["os"][i], Transform3D(Vector3(v[0], v[4], v[8]), Vector3(v[1], v[5], v[9]), Vector3(v[2], v[6], v[10]), Vector3(v[3], v[7], v[11])))
	m.set_meta("longueurs", d["longueurs"])
	ResourceSaver.save(m, SORTIE + nom + ".res", ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(peau, SORTIE + nom + "_peau.res", ResourceSaver.FLAG_COMPRESS)
	for t in ["peau", "habits", "peau_n", "habits_n"]:
		var image := SORTIE + "%s_%s.webp" % [nom, t]
		DirAccess.copy_absolute("%s_%s.webp" % [source, t], ProjectSettings.globalize_path(image))
		# Compressée pour la carte graphique : sans cela, chaque zombie y prendrait dix fois plus de place.
		if not FileAccess.file_exists(image + ".import"):
			var r := ConfigFile.new()
			r.set_value("remap", "importer", "texture")
			r.set_value("remap", "type", "CompressedTexture2D")
			r.set_value("deps", "source_file", image)
			r.set_value("params", "compress/mode", 2)
			r.set_value("params", "compress/normal_map", 1 if t.ends_with("_n") else 2)
			r.set_value("params", "mipmaps/generate", true)
			r.save(image + ".import")
	print(nom, " : ", im.get_surface_lod_count(0), " finesses")
