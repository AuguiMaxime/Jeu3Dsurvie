class_name Ciel
extends Node3D
## Cycle jour / nuit, lumière, brouillard et température.

const MINUTES_PAR_JOUR := 24.0   # durée réelle d'une journée de jeu

var jour := 1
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
	heure += delta * 24.0 / (MINUTES_PAR_JOUR * 60.0)
	if heure >= 24.0:
		heure -= 24.0
		jour += 1
	_appliquer()


func nuit() -> bool:
	return heure < 5.5 or heure > 20.5


## 0 en pleine nuit, 1 en plein jour.
func clarte() -> float:
	return smoothstep(5.0, 7.5, heure) * (1.0 - smoothstep(19.0, 21.3, heure))


## Température de l'air en degrés.
func temperature(altitude: float) -> float:
	return lerpf(1.0, 17.0, clarte()) - maxf(altitude - 12.0, 0.0) * 0.18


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


@rpc("authority", "call_remote", "reliable")
func regler(j: int, h: float) -> void:
	jour = j
	heure = h


func texte_heure() -> String:
	return "Jour %d   %02d:%02d" % [jour, int(heure), int(fmod(heure, 1.0) * 60)]
