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
	m.size = Vector2.ONE * taille * 1.35
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true       # sinon les particules pas encore nées font une boule noire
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


const ACIDE := Color(0.55, 0.85, 0.15)

## Jet acide d'un cracheur : une boule qui retombe là où se tenait sa proie.
@rpc("authority", "call_local", "reliable")
func crachat(de: Vector3, a: Vector3, duree: float) -> void:
	if _muet():
		return
	var mi := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.16
	b.height = 0.32
	b.radial_segments = 10
	b.rings = 5
	b.material = Modeles.materiau(ACIDE, 0.8)
	mi.mesh = b
	add_child(mi)
	mi.global_position = de
	var tw := mi.create_tween()
	tw.tween_method(func(t: float): mi.global_position = de.lerp(a, t) + Vector3.UP * sin(t * PI) * 1.6, 0.0, 1.0, duree)
	tw.tween_callback(func():
		eclaboussure(a, 1.4)
		mi.queue_free())


@rpc("authority", "call_local", "reliable")
func eclaboussure(pos: Vector3, rayon: float) -> void:
	if _muet():
		return
	Sons.jouer("zombie_acide", pos)
	tache(pos, Color(0.30, 0.42, 0.08), rayon * 0.9)
	eclats(pos + Vector3.UP * 0.2, ACIDE.darkened(0.2), int(12 * rayon), Vector3.UP, Vector3.ONE * 0.07)
	nuage(pos + Vector3.UP * 0.3, Color(0.55, 0.70, 0.25, 0.45), int(5 * rayon), rayon * 0.7, Vector3.UP, 1.2, 1.4)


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


## Éclair et fumée au bout du canon. Force : 0,35 pour un silencieux, 1 pour un fusil.
func feu_de_bouche(pos: Vector3, dir: Vector3, force: float, arme: Node3D = null) -> void:
	if _muet():
		return
	if force > 0.4:
		var l := _eclair(pos + dir * 0.05, force * 0.4)
		if arme:
			l.reparent(arme)       # l'éclair suit le recul
	nuage(pos + dir * 0.1, Color(0.7, 0.7, 0.7, 0.3 * force), roundi(3 + 6 * force), 0.25 + 0.3 * force, dir, 2.4, 0.4 + 0.7 * force)


## Trait clair d'une balle qui passe.
func trait_de_balle(de: Vector3, a: Vector3) -> void:
	var l := de.distance_to(a)
	if _muet() or l < 3.0:
		return
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.018, 0.018, minf(l * 0.5, 5.0))
	m.material = _mat_trait()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var d := (a - de) / l
	mi.look_at_from_position(de + d * m.size.z * 0.5, a, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", a - d * m.size.z * 0.5, clampf(l / 260.0, 0.03, 0.4))
	tw.tween_callback(mi.queue_free)


var _trait: StandardMaterial3D
func _mat_trait() -> StandardMaterial3D:
	if _trait == null:
		_trait = StandardMaterial3D.new()
		_trait.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_trait.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_trait.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_trait.albedo_color = Color(1.0, 0.82, 0.5, 0.55)
	return _trait


## Balle dans le sol, un mur ou un arbre.
func impact_balle(pos: Vector3, normale: Vector3, force := 1.0) -> void:
	if _muet():
		return
	eclats(pos, Color(0.55, 0.48, 0.38), roundi(5 * force), normale, Vector3.ONE * 0.035)
	nuage(pos, Color(0.55, 0.5, 0.42, 0.4), roundi(4 * force), 0.3, normale, 1.3, 0.7)


## Douille ou cartouche vide qui saute de l'arme.
func douille(pos: Vector3, dir: Vector3, munition: String) -> void:
	if _muet():
		return
	var p := _gerbe(pos, 1, (dir + Vector3.UP * 0.9).normalized(), 14.0, 1.8, 2.6, 0.9)
	p.gravity = Vector3(0, -9.8, 0)
	p.angular_velocity_min = 400.0
	p.angular_velocity_max = 900.0
	var m := CylinderMesh.new()
	var gros := munition == "cartouche"
	m.top_radius = 0.010 if gros else 0.006
	m.bottom_radius = m.top_radius
	m.height = 0.06 if gros else 0.035
	m.radial_segments = 6
	m.rings = 0
	m.material = Modeles.materiau(Color(0.7, 0.13, 0.1) if gros else Color(0.80, 0.62, 0.25))
	p.mesh = m
	p.emitting = true


func explosion(pos: Vector3, rayon: float) -> void:
	if _muet():
		return
	var k := rayon / 6.0
	_eclair(pos + Vector3.UP * 0.6, 6.0 * k, 0.16)
	# La boule de feu, puis la fumée noire, la terre et l'onde au sol
	var p := _gerbe(pos + Vector3.UP * 0.4, 60, Vector3.UP, 85.0, 4.0 * k, 17.0 * k, 0.7)
	p.damping_min = 16.0
	p.damping_max = 26.0
	_en_feu(p, 2.9 * k)
	p.emitting = true
	get_tree().create_timer(0.16).timeout.connect(func():
		nuage(pos + Vector3.UP * 1.4 * k, Color(0.13, 0.12, 0.11, 0.6), 22, 3.4 * k, Vector3.UP, 6.0 * k, 2.8)
		nuage(pos + Vector3.UP * 0.2, Color(0.50, 0.45, 0.37, 0.4), 18, 2.4 * k, Vector3.UP, 9.0 * k, 1.6))
	eclats(pos + Vector3.UP * 0.2, Color(0.25, 0.21, 0.16), 40, Vector3.UP, Vector3.ONE * 0.13)
	eclats(pos + Vector3.UP * 0.4, Color(1.0, 0.6, 0.2), 22, Vector3.UP, Vector3.ONE * 0.04)
	tache(pos, Color(0.03, 0.03, 0.03, 0.9), rayon * 0.9)
	var onde := Decal.new()
	onde.texture_albedo = _texture_ronde()
	onde.modulate = Color(0.85, 0.80, 0.70, 0.5)
	onde.size = Vector3(1, 2, 1)
	onde.cull_mask = 1
	add_child(onde)
	onde.global_position = pos
	var tw := onde.create_tween()
	tw.tween_property(onde, "size", Vector3(rayon * 2.4, 2, rayon * 2.4), 0.28)
	tw.parallel().tween_property(onde, "albedo_mix", 0.0, 0.3)
	tw.tween_callback(onde.queue_free)


## Donne à des particules l'allure d'une flamme qui noircit.
static func _en_feu(p: CPUParticles3D, taille: float) -> void:
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.35))
	courbe.add_point(Vector2(0.4, 1.0))
	courbe.add_point(Vector2(1, 0.7))
	p.scale_amount_curve = courbe
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.92, 0.6, 0.95), Color(1.0, 0.55, 0.12, 0.85), Color(0.6, 0.16, 0.04, 0.5), Color(0.1, 0.08, 0.07, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
	p.color_ramp = g
	var m := QuadMesh.new()
	m.size = Vector2.ONE * taille
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true       # sinon les particules pas encore nées font une boule noire
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _halo()
	m.material = mat
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _lueur: GradientTexture2D
static func _halo() -> Texture2D:
	if _lueur == null:
		_lueur = GradientTexture2D.new()
		_lueur.fill = GradientTexture2D.FILL_RADIAL
		_lueur.fill_from = Vector2(0.5, 0.5)
		_lueur.fill_to = Vector2(0.5, 0.0)
		_lueur.gradient = Gradient.new()
		_lueur.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return _lueur


## Flammes au sol après un cocktail Molotov.
func brasier(pos: Vector3, rayon: float, duree: float) -> void:
	if _muet():
		return
	eclats(pos + Vector3.UP * 0.2, Color(0.4, 0.55, 0.35), 12, Vector3.UP, Vector3.ONE * 0.04)
	var p := CPUParticles3D.new()
	p.amount = 130
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = rayon
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 15.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.4
	p.gravity = Vector3.ZERO
	_en_feu(p, 1.5)
	add_child(p)
	p.global_position = pos + Vector3.UP * 0.15
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.22)
	l.light_energy = 4.0
	l.omni_range = rayon * 3.0
	l.position.y = 1.2
	p.add_child(l)
	tache(pos, Color(0.03, 0.03, 0.03, 0.85), rayon * 1.8)
	var tw := p.create_tween()
	tw.tween_interval(duree)
	tw.tween_callback(func(): p.emitting = false)
	tw.tween_property(l, "light_energy", 0.0, 0.8)
	tw.tween_interval(0.3)
	tw.tween_callback(p.queue_free)


## Écran de fumée.
func fumee(pos: Vector3, rayon: float, duree: float) -> void:
	if _muet():
		return
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = Vector3.UP
	p.spread = 88.0
	p.initial_velocity_min = rayon * 0.25
	p.initial_velocity_max = rayon * 0.75
	p.damping_min = 0.8
	p.damping_max = 1.4
	p.gravity = Vector3(0, 0.12, 0)
	_en_feu(p, 4.2)
	p.scale_amount_curve = null
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.80, 0.82, 0.84, 0.0), Color(0.80, 0.82, 0.84, 0.75), Color(0.75, 0.77, 0.80, 0.6), Color(0.75, 0.77, 0.80, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.7, 1.0])
	p.color_ramp = g
	add_child(p)
	p.global_position = pos + Vector3.UP * 0.4
	var tw := p.create_tween()
	tw.tween_interval(maxf(duree - 4.0, 1.0))
	tw.tween_callback(func(): p.emitting = false)
	tw.tween_interval(5.2)
	tw.tween_callback(p.queue_free)


## Traînée d'une roquette ou d'une flèche en feu.
func sillage(feu: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 28 if feu else 60
	p.lifetime = 0.3 if feu else 1.1
	p.local_coords = false
	p.direction = Vector3.ZERO
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.gravity = Vector3(0, 0.6, 0)
	_en_feu(p, 0.22 if feu else 0.6)
	if not feu:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1.0, 0.8, 0.4, 0.9), Color(0.75, 0.74, 0.72, 0.6), Color(0.7, 0.7, 0.7, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
		p.color_ramp = g
	return p


static func lance_flammes() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 170
	p.lifetime = 0.62
	p.local_coords = false
	p.spread = 6.0
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 19.0
	p.damping_min = 3.0
	p.damping_max = 8.0
	p.gravity = Vector3(0, 1.5, 0)
	_en_feu(p, 2.1)
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.14))
	courbe.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = courbe
	p.emitting = false
	return p


## Petites étoiles autour d'une tête sonnée.
func etoiles(e: Node3D, duree: float) -> void:
	if _muet() or e.has_node("Etoiles"):
		return
	var tour := Node3D.new()
	tour.name = "Etoiles"
	tour.position.y = e.taille + 0.12
	e.add_child(tour)
	var m := SphereMesh.new()
	m.radius = 0.035
	m.height = 0.07
	m.radial_segments = 4
	m.rings = 2
	m.material = _mat_trait()
	for k in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = Vector3(sin(k * TAU / 4), 0, cos(k * TAU / 4)) * 0.24
		tour.add_child(mi)
	var tw := tour.create_tween()
	tw.tween_property(tour, "rotation:y", duree * 7.0, duree)
	tw.tween_callback(tour.queue_free)


## Support du trajet d'un objet lancé.
static func pointilles() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.top_level = true
	mi.mesh = ImmediateMesh.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.9, 0.65, 0.75)
	mi.material_override = mat
	return mi


static func anneau(im: ImmediateMesh, p: Vector3, n: Vector3, r: float) -> void:
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.UP).normalized()
	var v := n.cross(u)
	for k in 24:
		var a := (u * cos(k * TAU / 24) + v * sin(k * TAU / 24))
		var b := (u * cos((k + 1) * TAU / 24) + v * sin((k + 1) * TAU / 24))
		for q: Vector3 in [a * r, b * r, b * r * 1.18, a * r, b * r * 1.18, a * r * 1.18]:
			im.surface_add_vertex(p + q)


func _eclair(pos: Vector3, force := 1.0, duree := 0.06) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.8, 0.5)
	l.light_energy = 6.0 * force
	l.omni_range = 9.0 * sqrt(force)
	add_child(l)
	l.global_position = pos
	var eclair := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 0.55 * force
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
	get_tree().create_timer(duree).timeout.connect(func():
		if is_instance_valid(l):
			l.queue_free())
	return l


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
				if nom != "":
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
			feu_de_bouche(haut, Vector3.RIGHT, 1.0)
			trait_de_balle(haut, haut + Vector3.RIGHT * 6.0)
			douille(haut, Vector3.UP, "cartouche")
			explosion(haut, 1.5)
		voile.ajouter(haut + Vector3(k * 0.1, 0, 0), haut + Vector3(k * 0.1, 0.6, 0))
		await get_tree().process_frame
	for d in _taches:
		d.queue_free()
	_taches.clear()
	decor.queue_free()
	cam.queue_free()
