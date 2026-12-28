class_name Pnj
extends Entite
## Habitant du village. Rien ne le tue ; il repousse les zombies qui entrent, puis reprend sa place.

const GARDE := 24.0            # distance de sa place jusqu'où il se bat

var _place := Vector3.INF
var _angle := 0.0
var _ennemi: Zombie
var _retour := 0.0           # secondes passées à revenir
var _guet := randf()
var _coup := 0.0

func initialiser() -> void:
	nom = donnees["nom"]
	collision_layer = 8
	collision_mask = 1 | 2
	clips = {"repos": "Idle_Neutral", "salut": "Wave", "marche": "Walk", "course": "Run", "attaque": "Punch_Right"}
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
	if simule():
		_defendre(delta)
	elif position.distance_squared_to(_cible_pos) > 0.0001 or etat != "repos":
		suivre_reseau(delta)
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


# --- Défense du village (hôte) ---

func en_garde() -> bool:
	return _ennemi != null or etat != "repos"


func _defendre(delta: float) -> void:
	if _place == Vector3.INF:
		_place = position
		_angle = rotation.y
	_guet -= delta
	_coup -= delta
	if _guet <= 0.0:
		_guet = 0.6
		_ennemi = null
		var dmin := GARDE
		for z: Zombie in monde.entites.de_genre("zombie"):
			var d := z.global_position.distance_to(global_position)
			if not z.mort and d < dmin and z.global_position.distance_to(_place) < GARDE and (d < 3.0 or voit(z)):
				dmin = d
				_ennemi = z
	if is_instance_valid(_ennemi) and not _ennemi.mort:
		if global_position.distance_to(_ennemi.global_position) > 1.9:
			etat = "course"
			_retour = 0.0
			avancer(_ennemi.global_position, 4.2, delta)
			return
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_ennemi.global_position - global_position, delta, 12.0)
		if _coup <= 0.0:
			_coup = 1.1
			monde.entites.montrer_action(self, "attaque")
			var vise := _ennemi
			await get_tree().create_timer(0.35).timeout
			if is_instance_valid(vise) and not vise.mort and is_inside_tree() and global_position.distance_to(vise.global_position) < 2.7 and atteint(vise):
				vise.blesser(15.0, self)
		return
	_ennemi = null
	if Vector2(position.x - _place.x, position.z - _place.z).length() > 0.3:
		etat = "marche"
		avancer(_place, 1.6, delta)
		_retour += delta
		if bloque > 4.0 or _retour > 20.0:      # coincé derrière une maison, ou il tourne autour d'un étal
			_rentrer()
	elif etat != "repos":
		_rentrer()


func _rentrer() -> void:
	etat = "repos"
	_retour = 0.0
	bloque = 0.0
	velocity = Vector3.ZERO
	position = _place
	rotation.y = _angle
	monde.entites.replacer(self)
