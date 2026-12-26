extends Node3D
## Planche des blobs, pour juger leur apparence sans charger une partie :
##   godot --path . res://tests/apercu_blob.tscn -- <dossier>

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.85, 0.6, 0)
	l.light_energy = 1.3
	l.shadow_enabled = true
	add_child(l)
	var sol := MeshInstance3D.new()
	sol.mesh = PlaneMesh.new()
	(sol.mesh as PlaneMesh).size = Vector2(30, 30)
	sol.material_override = Modeles.materiau(Color(0.36, 0.40, 0.26))
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 34
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.5, 7.4), Vector3(0, 0.75, 0))
	var cas := [["violet", 1, 1, "repos", "", 0], ["vert", 2, 2, "marche", "", 3], ["orange", 1, 2, "frappe", "bois", 0], ["bleu", 2, 1, "frappe", "mine", 0], ["jaune", 3, 2, "cueille", "cueillette", 1],
		["rose", 2, 2, "course", "", 0], ["gris", 1, 1, "repos", "atelier", 0], ["vert", 1, 2, "salue", "entretien", 0], ["orange", 3, 1, "dort", "", 0], ["violet", 2, 2, "filet", "", 0]]
	var blobs := []
	for i in cas.size():
		var c: Array = cas[i]
		var b := CorpsBlob.new()
		add_child(b)
		b.construire(c[0], c[1], c[2])
		b.equiper(c[4])
		b.mettre_filet(c[3] == "filet")
		b.position = Vector3((i % 5 - 2) * 0.95, 0, -1.4 if i < 5 else 0.6)
		b.rotation.y = -0.25 + 0.12 * (i % 5)
		blobs.append(b)
	for k in 200:
		for i in blobs.size():
			blobs[i].animer(1.0 / 60.0, cas[i][3], 3.0 if cas[i][3] == "course" else 1.2, cas[i][5])
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0] + "/apercu.jpg", 0.92)
	get_tree().quit()
