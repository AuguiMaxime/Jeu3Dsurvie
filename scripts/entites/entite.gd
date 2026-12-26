class_name Entite
extends CharacterBody3D
## Base de tout ce qui bouge. L'hôte simule, les autres joueurs affichent.

const ETATS := ["repos", "marche", "course", "recul", "vise", "mort", "mange", "accroupi", "nage", "assis"]
const GRAVITE := 22.0

var monde: Monde
var eid := 0
var genre := ""
var donnees := {}
var nom := ""
var pv := 100.0
var pv_max := 100.0
var etat := "repos"
var mort := false

var modele: Node3D
var anim: AnimationPlayer
var clips := {}            # état -> nom de l'animation
var _cible_pos := Vector3.ZERO
var _cible_rot := 0.0
var _anim_action := 0.0
var _clip := ""


## Appelé juste après la création, chez tout le monde.
func initialiser() -> void:
	pass


func simule() -> bool:
	return multiplayer.is_server()


func charger_modele(chemin: String, dimension: float, axe := Vector3.AXIS_Y) -> void:
	modele = Modeles.scene(chemin)
	add_child(modele)
	var b := Modeles.boite(modele)
	modele.scale *= dimension / maxf(b.size[axe], 0.01)
	anim = modele.find_child("AnimationPlayer", true, false)
	if anim:
		anim.playback_default_blend_time = 0.18
		for n in clips.values():
			if anim.has_animation(n) and n != clips.get("mort", ""):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR


func capsule(rayon: float, hauteur: float) -> void:
	var c := CollisionShape3D.new()
	var f := CapsuleShape3D.new()
	f.radius = rayon
	f.height = maxf(hauteur, rayon * 2.0)
	c.shape = f
	c.position.y = f.height / 2.0
	add_child(c)
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.5


func placer(p: Vector3, rot := 0.0) -> void:
	position = p
	rotation.y = rot
	_cible_pos = p
	_cible_rot = rot


## Reçoit une position du réseau.
func recevoir(p: Vector3, rot: float, e: int) -> void:
	_cible_pos = p
	_cible_rot = rot
	etat = ETATS[e]


func suivre_reseau(delta: float) -> void:
	if position.distance_squared_to(_cible_pos) > 100.0:
		position = _cible_pos
	position = position.lerp(_cible_pos, 1.0 - exp(-14.0 * delta))
	rotation.y = lerp_angle(rotation.y, _cible_rot, 1.0 - exp(-14.0 * delta))


func animer(delta: float) -> void:
	if anim == null:
		return
	_anim_action -= delta
	if _anim_action > 0.0 and etat != "mort":
		return
	var c: String = clips.get(etat, clips.get("repos", ""))
	if c != _clip and anim.has_animation(c):
		_clip = c
		anim.play(c)


## Animation ponctuelle (attaque, coup reçu...).
func action(clip: String, vitesse := 1.0) -> void:
	if anim and anim.has_animation(clip):
		anim.stop(true)
		anim.play(clip, 0.1, vitesse)
		_clip = ""
		_anim_action = anim.get_animation(clip).length / vitesse


# --- Côté hôte ---

func blesser(_degats: float, _source: Entite, _infos := {}) -> void:
	pass


func tourner_vers(dir: Vector3, delta: float, vitesse := 8.0) -> void:
	if Vector2(dir.x, dir.z).length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(vitesse * delta, 0.0, 1.0))


func avant() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


## Déplacement des créatures : avance, évite les obstacles simples, colle au sol.
var _evite := 0.0
var _t_evite := 0.0
var bloque := 0.0          # secondes passées sans réussir à avancer

func avancer(vers: Vector3, vitesse: float, delta: float) -> void:
	var dir := vers - global_position
	dir.y = 0
	var d := dir.length()
	if d > 0.2 and vitesse > 0.0:
		dir /= d
		_t_evite -= delta
		if _t_evite <= 0.0:
			_t_evite = 0.25
			_evite = _angle_libre(dir, minf(d, 2.2))
		dir = dir.rotated(Vector3.UP, _evite)
		tourner_vers(dir, delta)
		velocity.x = dir.x * vitesse
		velocity.z = dir.z * vitesse
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	velocity.y -= GRAVITE * delta
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	var ancien := global_position
	move_and_slide()
	if global_position.y < -0.9:       # flotte au lieu de couler
		global_position.y = -0.9
		velocity.y = 0.0
	if global_position.y < monde.gen.hauteur(global_position.x, global_position.z) - 1.5:
		global_position.y = monde.gen.hauteur(global_position.x, global_position.z) + 0.2
	if vitesse > 0.0 and d > 0.6:
		var fait := Vector2(global_position.x - ancien.x, global_position.z - ancien.z).length()
		bloque = bloque + delta if fait < vitesse * delta * 0.3 else maxf(bloque - delta * 2.0, 0.0)
	else:
		bloque = 0.0


func _angle_libre(dir: Vector3, distance: float) -> float:
	var espace := get_world_3d().direct_space_state
	var de := global_position + Vector3.UP * 0.7
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		if signf(a) != signf(_evite) and absf(_evite) > 0.1 and absf(a) > 0.1:
			a = -a     # garde le même côté pour ne pas hésiter
		var q := PhysicsRayQueryParameters3D.create(de, de + dir.rotated(Vector3.UP, a) * distance, 1 | 2)
		var r := espace.intersect_ray(q)
		if r.is_empty() or r["normal"].y > 0.6:
			return a
	return 0.0


func voit(cible: Entite) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.3, cible.global_position + Vector3.UP * 1.2, 1 | 2)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
