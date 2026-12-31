class_name Corps
extends RefCounted
## Corps réalistes, fabriqués par tools/corps_realistes.py à partir de MakeHuman (CC0). Chacun est un seul maillage,
## qui prend la place des morceaux d'« adventurer » et garde son squelette et ses animations.

const DOSSIER := "res://assets/models/corps/"

static var _mats := {}


## Remplace tout ce que porte ce modèle par ce corps.
static func vetir(modele: Node3D, nom: String, yeux := 0.0) -> MeshInstance3D:
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	for n in sq.get_children():
		if n is MeshInstance3D:
			sq.remove_child(n)
			n.queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = load(DOSSIER + nom + ".res")
	mi.skin = load(DOSSIER + nom + "_peau.res")
	mi.material_override = matiere(nom, yeux)
	allonger(sq, mi.mesh.get_meta("longueurs"))
	sq.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


static func matiere(nom: String, yeux := 0.0) -> ShaderMaterial:
	if not _mats.has(nom):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/corps.gdshader")
		for t: String in ["peau", "habits", "peau_n", "habits_n"]:
			m.set_shader_parameter(t, load("%s%s_%s.webp" % [DOSSIER, nom, t]))
		m.set_shader_parameter("yeux", yeux)
		_mats[nom] = m
	return _mats[nom]


## Donne au squelette les bras, le cou et les doigts de ce corps. Les animations ne règlent que l'angle de ces os.
static func allonger(sq: Skeleton3D, longueurs: Dictionary) -> void:
	if not sq.has_meta("os_d_origine"):
		var o := {}
		for i in sq.get_bone_count():
			o[sq.get_bone_name(i)] = sq.get_bone_rest(i)
		sq.set_meta("os_d_origine", o)
		sq.set_meta("metre", sq.get_bone_global_rest(sq.find_bone("Head")).origin.z / 1.5555)      # voir Posture
	var origine: Dictionary = sq.get_meta("os_d_origine")
	for n: String in longueurs:
		var i := sq.find_bone(n)
		if i < 0:
			continue
		var r: Transform3D = origine[n]
		r.origin *= longueurs[n]
		sq.set_bone_rest(i, r)
		sq.set_bone_pose_position(i, r.origin)
