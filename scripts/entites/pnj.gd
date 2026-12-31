class_name Pnj
extends Entite
## Habitant du village. Il repousse les zombies qui entrent, puis reprend sa place.
## Seuls ceux qui donnent une quête (donnees["quete"]) peuvent être tués, et par un joueur seulement (voir Regrets).

const GARDE := 24.0            # distance de sa place jusqu'où il se bat
const COLERE := 25.0           # secondes à en vouloir à celui qui l'a frappé
const REPRISE := 20.0          # secondes sans coup avant qu'il soit guéri

# Les gens du Refuge ; les autres tirent leur allure de leur nom.
const ALLURES := {
	"mado": {"visage": 1, "coiffure": 5, "barbe": 0, "haut": 2, "chaussures": 1, "peau": 1, "cheveux": 8, "c_haut": 5, "c_bas": 0, "c_chaussures": 3},
	"ilyes": {"visage": 0, "coiffure": 1, "barbe": 3, "haut": 1, "bas": 1, "peau": 3, "cheveux": 0, "c_haut": 8, "c_bas": 4},
	"nour": {"visage": 1, "coiffure": 3, "barbe": 0, "haut": 1, "peau": 3, "cheveux": 0, "c_haut": 12, "c_bas": 8},
	"basile": {"visage": 2, "coiffure": 2, "barbe": 4, "haut": 0, "peau": 1, "cheveux": 7, "c_haut": 9, "c_bas": 0},
	"zora": {"visage": 1, "coiffure": 6, "barbe": 0, "haut": 2, "bas": 1, "peau": 5, "cheveux": 11, "c_haut": 0, "c_bas": 1},
	"leonie": {"visage": 1, "coiffure": 4, "barbe": 0, "haut": 0, "peau": 0, "cheveux": 6, "c_haut": 7, "c_bas": 3},
	"gustave": {"visage": 0, "coiffure": 0, "barbe": 1, "haut": 1, "peau": 0, "cheveux": 3, "c_haut": 12, "c_bas": 11, "carrure": 1.1},
	"honorine": {"visage": 1, "coiffure": 5, "barbe": 0, "haut": 1, "peau": 6, "cheveux": 0, "c_haut": 6, "c_bas": 3},
	"sacha": {"visage": 0, "coiffure": 2, "barbe": 2, "haut": 2, "peau": 1, "cheveux": 4, "c_haut": 10, "c_bas": 11, "chaussures": 1},
}

var _place := Vector3.INF
var _angle := 0.0
var _ennemi: Entite
var _fache := ""             # le joueur qui l'a frappé
var _depuis := 0.0           # secondes depuis le dernier coup reçu
var _retour := 0.0           # secondes passées à revenir
var _guet := randf()
var _coup := 0.0

func initialiser() -> void:
	nom = donnees["nom"]
	collision_layer = 8
	collision_mask = 1 | 2
	clips = {"repos": "Idle_Neutral", "salut": "Wave", "marche": "Walk", "course": "Run", "attaque": "Punch_Right", "mort": "Death", "touche": "HitRecieve"}
	charger_modele(Apparence.MODELE, donnees.get("hauteur", 1.75))
	var a: Dictionary = Apparence.hasard(absi(hash(nom + str(donnees.get("annexe", "")))))
	if ALLURES.has(donnees.get("role", "")):
		a = Apparence.DEFAUT.duplicate()
		a.merge(ALLURES[donnees["role"]], true)
	a["sac"] = 0
	Apparence.habiller(modele, a)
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
	pv = donnees.get("pv", pv_max)
	if pv <= 0.0:                 # déjà à terre quand un ami rejoint la partie
		mort = true
		etat = "mort"
		collision_layer = 0


var _phase := 0.0
## Suit des yeux le joueur qui passe, et regarde autour de lui sinon.
func _physics_process(delta: float) -> void:
	animer(delta)
	if mort:
		if simule():
			avancer(global_position, 0.0, delta)
		return
	if simule():
		if not etourdi(delta):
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
	_depuis += delta
	if pv < pv_max and _depuis > REPRISE:
		pv = pv_max
		monde.entites.synchro_pv(self)
	if _guet <= 0.0:
		_guet = 0.6
		_ennemi = null
		var dmin := GARDE
		for z: Zombie in monde.entites.de_genre("zombie"):
			var d := z.global_position.distance_to(global_position)
			if not z.mort and d < dmin and z.global_position.distance_to(_place) < GARDE and (d < 3.0 or voit(z)):
				dmin = d
				_ennemi = z
		if _ennemi == null:
			_ennemi = _agresseur()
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
			if not mort and is_instance_valid(vise) and not vise.mort and is_inside_tree() and global_position.distance_to(vise.global_position) < 2.7 and atteint(vise):
				vise.blesser(15.0 if vise is Zombie else 8.0, self)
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


## Le joueur qui l'a frappé, tant qu'il lui en veut et qu'il reste près d'ici.
func _agresseur() -> Joueur:
	if _fache == "":
		return null
	var j := monde.entites.joueur_par_id(_fache)
	if _depuis > COLERE or j == null or j.mort or j.en_cage or j.protege():
		_fache = ""
		return null
	return j if j.vehicule == null and j.global_position.distance_to(_place) < GARDE else null


func en_colere() -> bool:
	return _fache != ""


func tuable() -> bool:
	return donnees.has("quete")


func place_habituelle() -> Vector3:
	return _place if _place != Vector3.INF else position


func angle_habituel() -> float:
	return _angle if _place != Vector3.INF else rotation.y


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort or not tuable():
		return
	pv -= degats
	_depuis = 0.0
	var j := monde.entites._tueur(source)
	if j:
		_fache = j.ident
		_guet = 0.0
	monde.entites.montrer_coup(self, degats, source)
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		collision_mask = 1
		monde.entites.mort_pnj(self, source)


func _rentrer() -> void:
	etat = "repos"
	_retour = 0.0
	bloque = 0.0
	velocity = Vector3.ZERO
	position = _place
	rotation.y = _angle
	monde.entites.replacer(self)
