class_name OmbreCorps
## Un personnage est fait de nombreux morceaux de couleurs différentes, et chacun serait redessiné dans chaque
## carte d'ombre. On fabrique ici une seule maille, sans couleurs, qui projette l'ombre de tout le corps.

static var _faites := {}          # morceaux -> [maille, peau]


## Remplace l'ombre des morceaux de ce squelette par une seule. Renvoie null s'il n'y a rien à gagner.
static func poser(os: Skeleton3D) -> MeshInstance3D:
	var morceaux: Array[MeshInstance3D] = []
	var surfaces := 0
	var cle := ""
	for mi in os.get_children():
		if mi is MeshInstance3D and mi.mesh and mi.skin and mi.visible and mi.transform.is_equal_approx(Transform3D.IDENTITY) \
				and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			morceaux.append(mi)
			surfaces += mi.mesh.get_surface_count()
			cle += "%d/%d " % [mi.mesh.get_instance_id(), mi.skin.get_instance_id()]
	if surfaces < 2:
		return null
	if not _faites.has(cle):
		_faites[cle] = _fondre(morceaux)
	var o := MeshInstance3D.new()
	o.mesh = _faites[cle][0]
	o.skin = _faites[cle][1]
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	os.add_child(o)
	o.skeleton = NodePath("..")
	for mi in morceaux:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o


## Met bout à bout les sommets de tous les morceaux, et leurs attaches aux os dans une peau commune.
static func _fondre(morceaux: Array[MeshInstance3D]) -> Array:
	var points := PackedVector3Array()
	var os := PackedInt32Array()
	var poids := PackedFloat32Array()
	var index := PackedInt32Array()
	var peau := Skin.new()
	var debuts := {}          # peau d'un morceau -> où commencent ses attaches : les morceaux d'un survivant ont la même
	for mi in morceaux:
		if mi.mesh.has_meta("ombre") and (mi.mesh.get_meta("ombre") as Array).is_empty():
			continue
		var attaches := peau.get_bind_count()
		if debuts.has(mi.skin):
			attaches = debuts[mi.skin]
		else:
			debuts[mi.skin] = attaches
			for b in mi.skin.get_bind_count():
				peau.add_bind(mi.skin.get_bind_bone(b), mi.skin.get_bind_pose(b))
				if mi.skin.get_bind_name(b) != &"":
					peau.set_bind_name(attaches + b, mi.skin.get_bind_name(b))
		if mi.mesh.has_meta("ombre"):      # une version simple, faite d'avance (tools/personnages_realistes.gd)
			var o: Array = mi.mesh.get_meta("ombre")
			var debut := points.size()
			points.append_array(o[0])
			poids.append_array(o[2])
			for b: int in o[1]:
				os.append(b + attaches)
			for i: int in o[3]:
				index.append(i + debut)
			continue
		for s in mi.mesh.get_surface_count():
			var t := mi.mesh.surface_get_arrays(s)
			var premier := points.size()
			points.append_array(t[Mesh.ARRAY_VERTEX])
			poids.append_array(t[Mesh.ARRAY_WEIGHTS])
			for b: int in t[Mesh.ARRAY_BONES]:
				os.append(b + attaches)
			if t[Mesh.ARRAY_INDEX] == null:
				for i in range(premier, points.size()):
					index.append(i)
			else:
				for i: int in t[Mesh.ARRAY_INDEX]:
					index.append(i + premier)
	var tout := []
	tout.resize(Mesh.ARRAY_MAX)
	tout[Mesh.ARRAY_VERTEX] = points
	tout[Mesh.ARRAY_BONES] = os
	tout[Mesh.ARRAY_WEIGHTS] = poids
	tout[Mesh.ARRAY_INDEX] = index
	var maille := ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tout)
	return [maille, peau]
