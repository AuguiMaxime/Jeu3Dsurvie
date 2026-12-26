class_name Effets
extends Node3D
## Petits effets visuels : éclats, flammes, chiffres de dégâts, traces de tir.

func eclats(pos: Vector3, couleur: Color, nb := 12) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = nb
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -11, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.09
	m.material = Modeles.materiau(couleur)
	p.mesh = m
	add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


static func flamme(taille := 1.0) -> Node3D:
	var racine := Node3D.new()
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.75
	p.preprocess = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16 * taille
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.8 * taille
	p.initial_velocity_max = 1.7 * taille
	p.gravity = Vector3.ZERO
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.7))
	courbe.add_point(Vector2(0.25, 1.0))
	courbe.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = courbe
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.72, 0.22, 0.9), Color(0.95, 0.33, 0.05, 0.8), Color(0.35, 0.08, 0.03, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	p.color_ramp = g
	var m := SphereMesh.new()
	m.radius = 0.12 * taille
	m.height = 0.26 * taille
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.28)
	l.light_energy = 2.6 * taille
	l.omni_range = 11.0 * taille
	l.position.y = 0.6
	l.shadow_enabled = taille >= 1.0
	racine.add_child(l)
	return racine


@rpc("authority", "call_local", "unreliable")
func chiffre(pos: Vector3, texte: String, couleur: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var l := Label3D.new()
	l.text = texte
	l.modulate = couleur
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 52
	l.outline_size = 14
	l.pixel_size = 0.005
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


@rpc("authority", "call_local", "unreliable")
func sang(pos: Vector3, couleur: Color) -> void:
	eclats(pos, couleur, 10)
	Sons.jouer("impact_chair", pos)


@rpc("authority", "call_local", "unreliable")
func tracer(de: Vector3, a: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.8, 0.5)
	l.light_energy = 6.0
	l.omni_range = 9.0
	add_child(l)
	l.global_position = de
	eclats(a, Color(0.8, 0.7, 0.5), 8)
	Sons.jouer("fusil", de, 200.0)
	get_tree().create_timer(0.06).timeout.connect(l.queue_free)
