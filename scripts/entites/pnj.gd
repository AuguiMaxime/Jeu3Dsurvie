class_name Pnj
extends Entite
## Habitant du village.

func initialiser() -> void:
	nom = donnees["nom"]
	collision_layer = 8
	collision_mask = 1
	clips = {"repos": "Idle_Neutral", "salut": "Wave"}
	charger_modele(donnees["modele"], donnees.get("hauteur", 1.75))
	capsule(0.35, 1.75)
	creer_posture()
	_phase = randf() * 10.0
	var l := Label3D.new()
	l.text = nom
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 2.1
	l.font_size = 44
	l.outline_size = 12
	l.pixel_size = 0.005
	l.visibility_range_end = 18.0
	l.modulate = Color(1.0, 0.9, 0.6)
	add_child(l)
	menager(1.0, 1.75)


var _phase := 0.0
## Suit des yeux le joueur qui passe, et regarde autour de lui sinon.
func _physics_process(delta: float) -> void:
	animer(delta)
	if posture == null or monde.local == null:
		return
	_phase += delta
	var vers := monde.local.global_position - global_position
	var regard := Vector2(0.0, sin(_phase * 0.35) * 0.45)
	if vers.length() < 7.0:
		var ecart := angle_difference(rotation.y, atan2(vers.x, vers.z))
		if absf(ecart) < 1.7:
			regard = Vector2(0.25 if monde.local.accroupi else 0.0, clampf(ecart, -1.1, 1.1))
	posture.tete = posture.tete.lerp(regard, 1.0 - exp(-5.0 * delta))
