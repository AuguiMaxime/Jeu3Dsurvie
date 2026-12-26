class_name Ciel
extends Node3D
## Cycle jour / nuit, lumière, brouillard et température.

const AUBE := 5.5
const CREPUSCULE := 20.5
# Durées réelles. Leur somme reste de 24 minutes : ce qui se compte en jours de jeu garde son rythme.
const MINUTES_DE_JOUR := 20.0
const MINUTES_DE_NUIT := 4.0

var jour := 1
var grand := false          # grande carte : horizon plus lointain, un air par milieu
var heure := 8.0
var soleil: DirectionalLight3D
var env: Environment
var _ciel_mat: ShaderMaterial


func _ready() -> void:
	soleil = DirectionalLight3D.new()
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 140.0
	soleil.light_angular_distance = 0.5
	add_child(soleil)
	env = Environment.new()
	_ciel_mat = ShaderMaterial.new()
	_ciel_mat.shader = load("res://assets/shaders/ciel.gdshader")
	var s := Sky.new()
	s.sky_material = _ciel_mat
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	s.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = s
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.25
	env.fog_aerial_perspective = 0.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.92
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	Reglages.change.connect(_qualite)
	_qualite()
	_appliquer()


func _qualite() -> void:
	env.ssao_enabled = Reglages.qualite >= 2
	env.ssil_enabled = Reglages.qualite >= 3
	env.volumetric_fog_enabled = Reglages.qualite >= 3
	env.volumetric_fog_density = 0.006
	soleil.directional_shadow_max_distance = [60.0, 100.0, 140.0, 200.0][Reglages.qualite]


func _process(delta: float) -> void:
	heure += delta * vitesse()
	if heure >= 24.0:
		heure -= 24.0
		jour += 1
	_appliquer()


func nuit() -> bool:
	return heure < AUBE or heure > CREPUSCULE


## Heures de jeu par seconde réelle : l'horloge va plus vite la nuit.
func vitesse() -> float:
	var clair := CREPUSCULE - AUBE
	return ((24.0 - clair) / MINUTES_DE_NUIT if nuit() else clair / MINUTES_DE_JOUR) / 60.0


## 0 en pleine nuit, 1 en plein jour.
func clarte() -> float:
	return smoothstep(5.0, 7.5, heure) * (1.0 - smoothstep(19.0, 21.3, heure))


## Température de l'air en degrés.
func temperature(altitude: float, m := Vector4.ZERO) -> float:
	return lerpf(1.0, 17.0, clarte()) - clampf(altitude - 12.0, 0.0, 50.0) * 0.18 - 10.0 * m.x + lerpf(-7.0, 17.0, clarte()) * m.y - 2.0 * m.z


# --- Ambiance de chaque milieu, vue depuis la caméra ---

var _milieu := Vector4.ZERO
var _noir := 0.0
var _flocons: CPUParticles3D

func ambiance(m: Vector4, noir: float, oeil: Vector3, delta: float) -> void:
	_milieu = _milieu.lerp(m, 1.0 - exp(-1.5 * delta))
	_noir = move_toward(_noir, noir, delta * 0.8)
	if _flocons == null:
		_flocons = CPUParticles3D.new()
		_flocons.amount = 420
		_flocons.lifetime = 5.0
		_flocons.local_coords = false
		_flocons.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_flocons.emission_box_extents = Vector3(17, 7, 17)
		_flocons.direction = Vector3(0.3, -1, 0.1)
		_flocons.spread = 18.0
		_flocons.gravity = Vector3.ZERO
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.055
		var mat := StandardMaterial3D.new()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var degrade := Gradient.new()
		degrade.set_color(0, Color.WHITE)
		degrade.set_color(1, Color(1, 1, 1, 0))
		degrade.set_offset(0, 0.45)
		var rond := GradientTexture2D.new()
		rond.gradient = degrade
		rond.width = 32
		rond.height = 32
		rond.fill = GradientTexture2D.FILL_RADIAL
		rond.fill_from = Vector2(0.5, 0.5)
		rond.fill_to = Vector2(1.0, 0.5)
		mat.albedo_texture = rond
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 2.5
		mat.distance_fade_max_distance = 6.0
		q.material = mat
		_flocons.mesh = q
		_flocons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flocons.emitting = false
		add_child(_flocons)
	var neige := _milieu.x > 0.5
	_flocons.global_position = oeil + Vector3(0, 4, 0)
	_flocons.emitting = _noir < 0.3 and (neige or _milieu.y > 0.7)
	_flocons.color = Color(0.95, 0.97, 1.0) if neige else Color(0.72, 0.55, 0.35)
	_flocons.initial_velocity_min = 1.0 if neige else 3.0
	_flocons.initial_velocity_max = 2.0 if neige else 6.0
	_flocons.direction = Vector3(0.3, -1, 0.1) if neige else Vector3(1, -0.1, 0.4)
	_flocons.scale_amount_min = 0.7 if neige else 0.3
	_flocons.scale_amount_max = 1.3 if neige else 0.6


func _appliquer() -> void:
	var c := clarte()
	var aube := maxf(0.0, 1.0 - absf(heure - 6.6) / 1.6) + maxf(0.0, 1.0 - absf(heure - 19.6) / 1.7)
	aube = clampf(aube, 0.0, 1.0)
	# Le soleil la journée, la lune la nuit : la même lumière change de rôle quand elle est éteinte.
	var a: float
	if c > 0.02:
		a = (heure - 5.0) / 16.0 * PI
		soleil.light_color = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.55, 0.28), aube)
		soleil.light_energy = 1.35 * c
	else:
		a = fposmod(heure - 21.0, 24.0) / 8.5 * PI * 0.8 + 0.3
		soleil.light_color = Color(0.55, 0.68, 1.0)
		var bord := minf(absf(angle_difference(heure / 24.0 * TAU, 21.3 / 24.0 * TAU)), absf(angle_difference(heure / 24.0 * TAU, 5.0 / 24.0 * TAU)))
		soleil.light_energy = 0.3 * clampf(bord * 6.0, 0.0, 1.0)
	soleil.rotation = Vector3(-clampf(a, 0.12, PI - 0.12), -0.6, 0)
	var haut := Color(0.012, 0.018, 0.045).lerp(Color(0.20, 0.38, 0.62), c)
	var bas := Color(0.03, 0.045, 0.08).lerp(Color(0.60, 0.68, 0.70), c).lerp(Color(0.92, 0.50, 0.28), aube * 0.65)
	_ciel_mat.set_shader_parameter("haut", haut)
	_ciel_mat.set_shader_parameter("bas", bas)
	_ciel_mat.set_shader_parameter("clarte", c)
	_ciel_mat.set_shader_parameter("couleur_nuage", Color(0.10, 0.12, 0.18).lerp(Color(0.95, 0.95, 0.93), c).lerp(Color(1.0, 0.62, 0.42), aube * 0.6))
	env.ambient_light_color = Color(0.32, 0.42, 0.68).lerp(Color(0.72, 0.78, 0.82), c)
	env.ambient_light_energy = lerpf(0.38, 0.62, c)
	env.fog_light_color = bas
	env.fog_density = lerpf(0.0065, 0.0024, c) + aube * 0.0015
	if grand:
		# L'air est plus clair sur la grande carte : on voit les montagnes et les villes de loin
		env.fog_density = lerpf(0.0042, 0.0013, c) + aube * 0.0008 + (_milieu.x * 0.0010 + _milieu.y * 0.0006 + _milieu.z * 0.0062 + _milieu.w * 0.0024)
		var teinte := bas.lerp(Color(0.74, 0.80, 0.86) * bas.v * 1.25, _milieu.x * 0.7).lerp(Color(0.86, 0.68, 0.46) * bas.v * 1.2, _milieu.y * 0.7)
		env.fog_light_color = teinte.lerp(Color(0.46, 0.53, 0.38) * bas.v * 1.15, _milieu.z * 0.8).lerp(Color(0.60, 0.57, 0.52) * bas.v * 1.1, _milieu.w * 0.8)
		env.fog_sky_affect = 0.25 + 0.5 * maxf(_milieu.z, _milieu.w)
	if _noir > 0.0:
		env.ambient_light_energy = lerpf(env.ambient_light_energy, 0.10, _noir)
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.45, 0.50, 0.65), _noir)
		env.fog_light_color = env.fog_light_color.lerp(Color(0.02, 0.02, 0.025), _noir)
		env.fog_density = lerpf(env.fog_density, 0.012, _noir)


@rpc("authority", "call_remote", "reliable")
func regler(j: int, h: float) -> void:
	jour = j
	heure = h


func texte_heure() -> String:
	return "Jour %d   %02d:%02d" % [jour, int(heure), int(fmod(heure, 1.0) * 60)]
