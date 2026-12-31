class_name Ciel
extends Node3D
## Cycle jour / nuit, lumière, brouillard et température.

const AUBE := 5.5
const CREPUSCULE := 20.5
# Durées réelles. Leur somme reste de 24 minutes : ce qui se compte en jours de jeu garde son rythme.
const MINUTES_DE_JOUR := 20.0
const MINUTES_DE_NUIT := 4.0
# Obscurité : sans torche, on devine à peine ce qui est proche. Plus la brume est forte, moins on voit loin.
const NUIT_LUEUR := 0.20          # lumière diffuse en pleine nuit
const NUIT_LUNE := 0.17
const NUIT_BRUME := 0.018
const GROTTE_LUEUR := 0.035       # lumière diffuse sous terre
const GROTTE_BRUME := 0.035

var jour := 1
var grand := false          # grande carte : horizon plus lointain, un air par milieu
var heure := 8.0
var graine := 0             # celle du monde : tous les joueurs voient la même pluie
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


# --- Pluie ---

## Force de la pluie, de 0 à 1, à une heure comptée depuis le début du monde (jour * 24 + heure).
## Au plus une averse par jour, tirée de la graine : un jour sur deux, plus au marais, très peu au désert.
func pluie_a(h: float, m := Vector4.ZERO) -> float:
	var alea := RandomNumberGenerator.new()
	var j := floori(h / 24.0)
	alea.seed = hash([graine, j, "pluie"])
	if alea.randf() > lerpf(lerpf(0.5, 0.12, m.y), 0.8, m.z):
		return 0.0
	var duree := alea.randf_range(3.0, 6.0)
	var debut := alea.randf_range(0.0, 24.0 - duree)
	var x := h - j * 24.0
	return smoothstep(debut, debut + 0.5, x) * (1.0 - smoothstep(debut + duree - 0.5, debut + duree, x))


func pluie_ici(p: Vector3, gen: Generateur) -> float:
	return pluie_a(jour * 24.0 + heure, gen.milieux(p.x, p.z))


var _pluie := 0.0          # ce que l'on voit, adouci
var _gouttes: CPUParticles3D
var _bruit_pluie: AudioStreamPlayer
var _abrite := false
var _t_abri := 0.0

## Gouttes autour de la caméra. Sous un toit, elles cessent et le bruit s'étouffe.
func _pleuvoir(oeil: Vector3, delta: float) -> void:
	_pluie = move_toward(_pluie, pluie_a(jour * 24.0 + heure, _milieu), delta * 0.2)
	_t_abri -= delta
	if _t_abri <= 0.0:
		_t_abri = 0.25
		_abrite = _pluie > 0.0 and not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(oeil, oeil + Vector3.UP * 25.0, 1 | 2)).is_empty()
	if _pluie > 0.0 and _gouttes == null:
		_gouttes = CPUParticles3D.new()
		_gouttes.amount = 1100
		_gouttes.lifetime = 0.75
		_gouttes.local_coords = false
		_gouttes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_gouttes.emission_box_extents = Vector3(15, 2, 15)
		_gouttes.direction = Vector3(0.08, -1, 0.03)
		_gouttes.spread = 2.0
		_gouttes.gravity = Vector3.ZERO
		_gouttes.initial_velocity_min = 19.0
		_gouttes.initial_velocity_max = 24.0
		var q := QuadMesh.new()
		q.size = Vector2(0.014, 0.6)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		q.material = mat
		_gouttes.mesh = q
		_gouttes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_gouttes)
		var son := Sons.boucle("pluie")
		if son:
			_bruit_pluie = AudioStreamPlayer.new()
			_bruit_pluie.stream = son
			add_child(_bruit_pluie)
	if _gouttes == null:
		return
	var tombe := _pluie > 0.05 and _noir < 0.3 and _milieu.x < 0.5      # dans la neige, ce sont les flocons
	_gouttes.global_position = oeil + Vector3(0, 9, 0)
	_gouttes.emitting = tombe and not _abrite
	var c := clarte()
	_gouttes.color = Color(0.72, 0.80, 0.88, 0.34 * _pluie) * Color(lerpf(0.25, 1.0, c), lerpf(0.28, 1.0, c), lerpf(0.36, 1.0, c))
	if _bruit_pluie:
		if tombe != _bruit_pluie.playing:
			_bruit_pluie.playing = tombe
		_bruit_pluie.volume_db = linear_to_db(maxf(_pluie * (0.3 if _abrite else 0.8), 0.001))


# --- Ambiance de chaque milieu, vue depuis la caméra ---

var _milieu := Vector4.ZERO
var _noir := 0.0
var chantier := false            # éditeur, carte souterraine ouverte : fond noir et air limpide
var sous_terre := false          # dans une carte souterraine : ni soleil ni lune
var eclaire := false             # sous terre mais dans une arène, que ses lampes laissent voir en entier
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
	_pleuvoir(oeil, delta)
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
		soleil.light_energy = NUIT_LUNE * clampf(bord * 6.0, 0.0, 1.0)
	soleil.rotation = Vector3(-clampf(a, 0.12, PI - 0.12), -0.6, 0)
	var haut := Color(0.012, 0.018, 0.045).lerp(Color(0.20, 0.38, 0.62), c)
	var bas := Color(0.009, 0.013, 0.024).lerp(Color(0.60, 0.68, 0.70), c).lerp(Color(0.92, 0.50, 0.28), aube * 0.65)
	_ciel_mat.set_shader_parameter("haut", haut)
	_ciel_mat.set_shader_parameter("bas", bas)
	_ciel_mat.set_shader_parameter("clarte", c)
	_ciel_mat.set_shader_parameter("couleur_nuage", Color(0.04, 0.05, 0.08).lerp(Color(0.95, 0.95, 0.93), c).lerp(Color(1.0, 0.62, 0.42), aube * 0.6))
	env.ambient_light_color = Color(0.32, 0.42, 0.68).lerp(Color(0.72, 0.78, 0.82), c)
	env.ambient_light_energy = lerpf(NUIT_LUEUR, 0.62, c)
	env.fog_light_color = bas
	env.fog_density = lerpf(NUIT_BRUME, 0.0024, c) + aube * 0.0015
	env.fog_sky_affect = 0.25
	if grand:
		# L'air est plus clair sur la grande carte : on voit les montagnes et les villes de loin
		env.fog_density = lerpf(NUIT_BRUME, 0.0013, c) + aube * 0.0008 + (_milieu.x * 0.0010 + _milieu.y * 0.0006 + _milieu.z * 0.0062 + _milieu.w * 0.0024)
		var teinte := bas.lerp(Color(0.74, 0.80, 0.86) * bas.v * 1.25, _milieu.x * 0.7).lerp(Color(0.86, 0.68, 0.46) * bas.v * 1.2, _milieu.y * 0.7)
		env.fog_light_color = teinte.lerp(Color(0.46, 0.53, 0.38) * bas.v * 1.15, _milieu.z * 0.8).lerp(Color(0.60, 0.57, 0.52) * bas.v * 1.1, _milieu.w * 0.8)
		env.fog_sky_affect = 0.25 + 0.5 * maxf(_milieu.z, _milieu.w)
	_ciel_mat.set_shader_parameter("couvert", _pluie)
	if _pluie > 0.0:      # ciel bas, lumière grise
		soleil.light_energy *= 1.0 - 0.75 * _pluie
		env.ambient_light_energy *= 1.0 - 0.12 * _pluie
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.66, 0.70, 0.75) * lerpf(0.5, 1.0, c), 0.6 * _pluie)
		env.fog_light_color = env.fog_light_color.lerp(Color(0.011, 0.014, 0.020).lerp(Color(0.50, 0.54, 0.57), c), 0.75 * _pluie)
		env.fog_density += 0.0022 * _pluie
		env.fog_sky_affect = lerpf(env.fog_sky_affect, 0.6, _pluie)
	if chantier:
		_ciel_mat.set_shader_parameter("haut", Color(0.012, 0.013, 0.016))
		_ciel_mat.set_shader_parameter("bas", Color(0.012, 0.013, 0.016))
		_ciel_mat.set_shader_parameter("clarte", 0.0)
		env.fog_density = 0.0
	if sous_terre:
		soleil.light_energy = 0.0
		_ciel_mat.set_shader_parameter("haut", Color.BLACK)
		_ciel_mat.set_shader_parameter("bas", Color.BLACK)
		_ciel_mat.set_shader_parameter("clarte", 0.0)
	if _noir > 0.0:
		env.ambient_light_energy = lerpf(env.ambient_light_energy, 0.10 if eclaire else GROTTE_LUEUR, _noir)
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.45, 0.50, 0.65), _noir)
		env.fog_light_color = env.fog_light_color.lerp(Color(0.02, 0.02, 0.025) if eclaire else Color(0.003, 0.003, 0.004), _noir)
		env.fog_density = lerpf(env.fog_density, 0.012 if eclaire else GROTTE_BRUME, _noir)


@rpc("authority", "call_remote", "reliable")
func regler(j: int, h: float) -> void:
	jour = j
	heure = h


func texte_heure() -> String:
	return "Jour %d   %02d:%02d%s" % [jour, int(heure), int(fmod(heure, 1.0) * 60), "   Pluie" if _pluie > 0.2 and _milieu.x < 0.5 else ""]
