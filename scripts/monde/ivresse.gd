class_name Ivresse
extends Node
## L'alcool : la vue tangue, on ne marche plus droit, et un verre de trop fait vomir. L'hôte compte les verres.

const DEGRISE := 0.0028          # part perdue par seconde : de la limite à sobre en six minutes environ
const RESTE := 0.55              # ce qu'il reste d'ivresse après avoir vomi
const PALIERS := [[0.75, "Tu vois double. Un verre de plus et tout ressort."], [0.45, "Le sol bouge. Ou c'est toi."], [0.15, "Tu es un peu pompette."]]
const OMBRE := """shader_type canvas_item;
uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap;
uniform float force = 0.0;
void fragment() {
	vec2 u = SCREEN_UV + vec2(sin(UV.y * 5.0 + TIME * 1.3), cos(UV.x * 4.0 + TIME * 1.1)) * 0.012 * force;
	vec2 d = vec2(sin(TIME * 0.7), cos(TIME * 0.9) * 0.4) * 0.028 * force;
	float flou = 1.8 * force;
	COLOR = vec4(mix(textureLod(ecran, u + d, flou).rgb, textureLod(ecran, u - d, flou).rgb, 0.45), 1.0);
}"""

var monde: Monde
var _voile: ColorRect
var _vue := 0.0                  # ivresse montrée à l'écran, lissée
var _t := 0.0


func _ready() -> void:
	process_priority = 10        # après le joueur, qui place la caméra à chaque image
	if monde.headless:
		return
	var couche := CanvasLayer.new()
	couche.layer = 1             # sous l'interface
	add_child(couche)
	_voile = ColorRect.new()
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = OMBRE
	_voile.material = m
	_voile.visible = false
	couche.add_child(_voile)


# ============================================================ Hôte

func _physics_process(delta: float) -> void:
	if not monde.charge or monde.edition or not multiplayer.is_server():
		return
	for j: Joueur in monde.entites.joueurs():
		if j.fiche.get("ivresse", 0.0) > 0.0:
			j.fiche["ivresse"] = maxf(j.fiche["ivresse"] - DEGRISE * delta, 0.0)


## Un verre. Vrai si c'était celui de trop.
func boire(j: Joueur, n: float) -> bool:
	var avant: float = j.fiche.get("ivresse", 0.0)
	var v := avant + n
	j.fiche["ivresse"] = v
	if v >= 1.0:
		j.fiche["ivresse"] = RESTE
		j.fiche["faim"] = maxf(j.fiche["faim"] - 15.0, 0.0)
		j.fiche["soif"] = maxf(j.fiche["soif"] - 15.0, 0.0)
		vomir(j, 1.2)
		monde.actions.prevenir(j, "Celui-là ne passe pas...")
	else:
		for p: Array in PALIERS:
			if v >= p[0]:
				if avant < p[0]:
					monde.actions.prevenir(j, p[1])
				break
	monde.actions.salir(j)
	return v >= 1.0


func vomir(e: Entite, delai := 0.0) -> void:
	if delai > 0.0:
		await get_tree().create_timer(delai).timeout
	if is_instance_valid(e) and e.is_inside_tree() and not e.mort:
		_vomir.rpc(e.eid)


@rpc("authority", "call_local", "reliable")
func _vomir(eid: int) -> void:
	var e = monde.entites.liste.get(eid)
	if not e is Entite or monde.headless:
		return
	e.geste("ramasser")
	Sons.jouer("vomi", e.global_position)
	var bile := Color(0.52, 0.55, 0.16)
	for k in 6:
		await get_tree().create_timer(0.12).timeout
		if not is_instance_valid(e) or not e.is_inside_tree():
			return
		monde.effets.eclats(e.global_position + Vector3.UP * 1.05 + e.avant() * 0.5, bile.lightened(randf() * 0.2), 10, (e.avant() + Vector3.DOWN * 0.8).normalized(), Vector3.ONE * 0.045)
	var flaque := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 0.42
	d.bottom_radius = 0.42
	d.height = 0.012
	flaque.mesh = d
	flaque.material_override = Modeles.materiau(bile, 0.6)
	flaque.scale = Vector3(1.0, 1.0, 0.7)
	add_child(flaque)
	flaque.global_position = e.global_position + e.avant() * 0.95 + Vector3.UP * 0.015
	get_tree().create_timer(60.0).timeout.connect(func():
		if is_instance_valid(flaque):
			flaque.queue_free())


# ============================================================ Chez le joueur

func _process(delta: float) -> void:
	if monde.local == null or monde.edition:
		return
	var j := monde.local
	_vue = lerpf(_vue, clampf(j.fiche.get("ivresse", 0.0), 0.0, 1.0), 1.0 - exp(-1.2 * delta))
	if _voile:
		_voile.visible = _vue > 0.02
		_voile.material.set_shader_parameter("force", _vue)
	if _vue <= 0.02:
		return
	_t += delta
	if j.cam_pivot:
		j.cam_pivot.rotation += Vector3(sin(_t * 0.9) * 0.05, sin(_t * 0.63) * 0.07, sin(_t * 0.75) * 0.17) * _vue
	if not j.mort and monde.jeu_actif() and Vector2(j._vitesse.x, j._vitesse.z).length() > 0.5:
		j.lacet += (sin(_t * 1.1) + sin(_t * 0.47)) * 0.28 * _vue * delta      # il ne marche plus droit
