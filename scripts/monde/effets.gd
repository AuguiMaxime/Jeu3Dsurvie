class_name Effets
extends Node3D
## Petits effets visuels : éclats, flammes, chiffres de dégâts, traces de tir.

const TACHES_MAX := 40
var _taches: Array[Decal] = []
var _rond: Texture2D


func _muet() -> bool:
	return DisplayServer.get_name() == "headless"


func _gerbe(pos: Vector3, nb: int, dir: Vector3, ouverture: float, vmin: float, vmax: float, vie: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = nb
	p.lifetime = vie
	p.direction = dir
	p.spread = ouverture
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	return p


## Morceaux solides qui sautent dans la direction donnée.
func eclats(pos: Vector3, couleur: Color, nb := 12, dir := Vector3.UP, forme := Vector3(0.09, 0.09, 0.09)) -> void:
	if _muet():
		return
	var p := _gerbe(pos, nb, dir, 80.0 if dir == Vector3.UP else 38.0, 1.5, 4.5, 0.8)
	p.gravity = Vector3(0, -11, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	var m := BoxMesh.new()
	m.size = forme
	m.material = Modeles.materiau(couleur)
	p.mesh = m
	p.emitting = true


## Nuage doux : poussière, fumée, embruns.
func nuage(pos: Vector3, couleur: Color, nb := 6, taille := 0.4, dir := Vector3.UP, vitesse := 0.8, vie := 0.9) -> void:
	if _muet():
		return
	var p := _gerbe(pos, nb, dir, 60.0, vitesse * 0.4, vitesse, vie)
	p.gravity = Vector3(0, 0.25, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.35))
	courbe.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = courbe
	var g := Gradient.new()
	g.colors = PackedColorArray([couleur, Color(couleur, 0.0)])
	p.color_ramp = g
	var m := QuadMesh.new()
	m.size = Vector2.ONE * taille
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _texture_ronde()
	mat.roughness = 1.0
	m.material = mat
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true


func _texture_ronde() -> Texture2D:
	if _rond == null:
		var t := GradientTexture2D.new()
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		t.gradient = Gradient.new()
		t.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		t.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		_rond = t
	return _rond


## Tache qui reste au sol un moment.
func tache(pos: Vector3, couleur: Color, taille: float) -> void:
	if _muet():
		return
	var d := Decal.new()
	d.texture_albedo = _texture_ronde()
	d.modulate = couleur
	d.size = Vector3(taille, 1.6, taille * randf_range(0.6, 1.0))
	d.rotation.y = randf() * TAU
	d.cull_mask = 1
	add_child(d)
	d.global_position = pos
	_taches.append(d)
	if _taches.size() > TACHES_MAX:
		var vieille: Decal = _taches.pop_front()
		if is_instance_valid(vieille):
			vieille.queue_free()
	var tw := d.create_tween()
	tw.tween_interval(25.0)
	tw.tween_property(d, "albedo_mix", 0.0, 5.0)
	tw.tween_callback(func():
		_taches.erase(d)
		d.queue_free())


## Pied qui touche le sol ou l'eau.
func pas(pos: Vector3, eau: bool, force: float) -> void:
	if eau:
		eclats(Vector3(pos.x, 0.03, pos.z), Color(0.75, 0.88, 0.95), roundi(4 + 8 * force), Vector3.UP, Vector3.ONE * 0.035)
		nuage(Vector3(pos.x, 0.05, pos.z), Color(0.85, 0.93, 1.0, 0.35), 3, 0.35, Vector3.UP, 0.7, 0.5)
	else:
		nuage(pos + Vector3.UP * 0.05, Color(0.52, 0.46, 0.34, 0.12 + 0.22 * force), roundi(2 + 7 * force), 0.25 + 0.3 * force, Vector3.UP, 0.4 + 0.9 * force, 0.8)


## Cercle qui se remplit au sol avant un coup puissant, puis poussière.
@rpc("authority", "call_local", "reliable")
func menace(pos: Vector3, rayon: float, delai: float, couleur: Color) -> void:
	if _muet():
		return
	var d := Decal.new()
	d.texture_albedo = _texture_ronde()
	d.texture_emission = _texture_ronde()
	d.emission_energy = 1.6
	d.modulate = Color(couleur, 0.75)
	d.size = Vector3(0.5, 3.0, 0.5)
	add_child(d)
	d.global_position = pos
	var tw := d.create_tween()
	tw.tween_property(d, "size", Vector3(rayon * 2.2, 3.0, rayon * 2.2), delai)
	tw.tween_callback(func():
		Sons.jouer("roche_cassee", pos, 60.0)
		for k in 14:
			var a := k * TAU / 14
			nuage(pos + Vector3(sin(a), 0.1, cos(a)) * rayon * 0.6, Color(0.55, 0.50, 0.44, 0.5), 5, 1.4, Vector3(sin(a), 0.4, cos(a)), 3.5, 1.1)
		eclats(pos + Vector3.UP * 0.3, Color(0.4, 0.38, 0.35), 40, Vector3.UP, Vector3.ONE * 0.16))
	tw.tween_property(d, "albedo_mix", 0.0, 0.5)
	tw.tween_callback(d.queue_free)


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
func sang(pos: Vector3, couleur: Color, dir := Vector3.UP) -> void:
	eclats(pos, couleur, 14, (dir + Vector3.UP * 0.5).normalized() if dir != Vector3.UP else dir, Vector3.ONE * 0.05)
	nuage(pos, Color(couleur, 0.55), 5, 0.35, dir, 1.4, 0.45)
	tache(pos + dir * randf_range(0.3, 1.0) - Vector3.UP * 1.1, Color(couleur * 0.7, 0.85), randf_range(0.35, 0.8))
	Sons.jouer("impact_chair", pos)


## Coup de fusil : éclair, fumée et impact.
@rpc("authority", "call_local", "unreliable")
func tracer(de: Vector3, a: Vector3) -> void:
	if _muet():
		return
	var dir := (a - de).normalized()
	_eclair(de + dir * 0.4)
	nuage(de + dir * 0.5, Color(0.7, 0.7, 0.7, 0.4), 9, 0.5, dir, 2.4, 1.1)
	eclats(a, Color(0.8, 0.7, 0.5), 8, -dir)
	nuage(a, Color(0.55, 0.5, 0.42, 0.4), 6, 0.5, -dir, 1.0, 0.9)
	Sons.jouer("fusil", de, 200.0)


func _eclair(pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.8, 0.5)
	l.light_energy = 6.0
	l.omni_range = 9.0
	add_child(l)
	l.global_position = pos
	var eclair := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 0.55
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.75, 0.35)
	mat.albedo_texture = _texture_ronde()
	m.material = mat
	eclair.mesh = m
	l.add_child(eclair)
	get_tree().create_timer(0.06).timeout.connect(l.queue_free)


## Montre chaque effet et chaque créature une fois derrière l'écran de chargement :
## la carte graphique prépare tout ici, au lieu de figer l'image au premier combat.
func prechauffer() -> void:
	if _muet():
		return
	var haut := Vector3(0, 400, 0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(haut + Vector3(0, 0.5, 6), haut)
	cam.make_current()
	var decor := Node3D.new()
	add_child(decor)
	decor.global_position = haut
	var x := -3.0
	var modeles := {}
	for table: Dictionary in [DB.ZOMBIES, DB.ANIMAUX]:
		for t: String in table:
			for nom: String in table[t].get("modeles", [table[t].get("modele", "")]):
				modeles[nom] = true
	for nom: String in modeles:
		var n := Modeles.scene(nom)
		decor.add_child(n)
		n.position.x = x
		x += 1.2
	var sol := MeshInstance3D.new()
	sol.mesh = BoxMesh.new()
	sol.scale = Vector3(8, 0.2, 3)
	sol.position.y = -1.0
	decor.add_child(sol)
	decor.add_child(flamme(1.3))
	var voile := Trainee.new()
	decor.add_child(voile)
	for k in 8:
		if k % 3 == 0:
			eclats(haut, Color(0.7, 0.5, 0.3), 6)
			nuage(haut, Color(0.6, 0.6, 0.6, 0.4), 4)
			tache(haut - Vector3.UP * 0.9, Color(0.3, 0.05, 0.05, 0.8), 0.8)
			chiffre(haut, "0", Color.WHITE)
			_eclair(haut)
		voile.ajouter(haut + Vector3(k * 0.1, 0, 0), haut + Vector3(k * 0.1, 0.6, 0))
		await get_tree().process_frame
	for d in _taches:
		d.queue_free()
	_taches.clear()
	decor.queue_free()
	cam.queue_free()
