extends Node
## Fabrique toutes les icônes du jeu à partir des modèles 3D :
##   godot --path . res://tools/icones.tscn
## À relancer après l'ajout d'un objet ou d'une construction.

func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(128, 128)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.75
	vp.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.6, 0)
	l.light_energy = 1.4
	vp.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(4, 3.2, 6), Vector3.ZERO)
	var liste := []
	for id: String in DB.OBJETS:
		liste.append([id, Modeles.maille(DB.OBJETS[id]["modele"]), DB.OBJETS[id].get("teinte", null), DB.OBJETS[id]["type"]])
	for id: String in DB.CONSTRUCTIONS:
		liste.append(["c_" + id, Pieces.obtenir(id)["maille"], null, ""])
	for id: String in DB.BATISSES:
		liste.append(["c_" + id, Construction.maille_batisse(id), null, ""])
	for id: String in DB.VEHICULES:
		liste.append(["v_" + id, Modeles.maille("vehicules/" + id), null, ""])
	# Quelques noms après « -- » : on ne refait que ces icônes
	var choix := OS.get_cmdline_user_args()
	if not choix.is_empty():
		liste = liste.filter(func(e): return e[0] in choix)
	for e in liste:
		var mi := MeshInstance3D.new()
		mi.mesh = e[1]
		if e[2] != null:
			mi.material_overlay = Modeles._voile(e[2])
		var p := Node3D.new()
		p.add_child(mi)
		if e[0] == "tronconneuse":
			p.rotation = Vector3(0.45, -1.15, 0.0)
		elif e[3] in ["outil", "arme"] or e[0] in ["couteau_lancer", "tomahawk", "javelot"]:
			p.rotation = Vector3(0, 0.5, -0.75)
		elif e[3] == "tir" or e[0].begins_with("fleche") or e[0] in ["carreau", "roquette"]:
			p.rotation = Vector3(0.45, -1.15, 0.0) if DB.OBJETS[e[0]]["modele"].begins_with("armurerie/") and DB.OBJETS[e[0]].get("prise", "") != "arc" else Vector3(0.6, 0.9, 0.3)
		vp.add_child(p)
		var b: AABB = (cam.global_transform.affine_inverse() * p.transform) * e[1].get_aabb()
		mi.position = -e[1].get_aabb().get_center()
		cam.size = maxf(b.size.x, b.size.y) * 1.06
		for i in 3:
			await get_tree().process_frame
		vp.get_texture().get_image().save_png("res://assets/icones/%s.png" % e[0])
		p.free()
	print("%d icônes" % liste.size())
	get_tree().quit()
