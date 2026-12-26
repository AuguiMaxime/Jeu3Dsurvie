class_name Citoyen
extends Entite
## Habitant d'une ville : il a un nom, un métier, un logis, et une seule vie.
## L'hôte décide où il va (voir Ville) ; ici, il marche, travaille, dort, fuit ou se bat.

# Outil et geste de ceux qui travaillent dehors ou à la forge
const OUTILS := {"fermier": ["pioche_pierre", "pioche"], "bucheron": ["hache_fer", "hache"], "macon": ["massue", "pioche"], "forgeron": ["massue", "pioche"], "ferrailleur": ["pioche_fer", "pioche"]}

const PORTEE := 110.0          # au-delà, on ne le dessine plus

var ville: Ville
var id := 0                    # numéro dans le registre de la ville
var metier := ""
var sort := "routine"          # routine, fuite, combat, depart
var but := {}                  # {lieu, place, pos, rot, etat, cle}
var lieu := -1                 # bâtiment où il se trouve ; -1 dehors
var chemin := PackedVector3Array()
var pas := 0
var attente := 0.0
var _penser := 0.0
var _course := false
var _peur_de := Vector3.INF
var _ennemi: Entite
var _coup := 0.0
var _piste := 0.0
var _t_geste := 0.0            # avant le prochain geste de travail
var _geste := ""
var _geste_t := 0.0
var _objet := ""              # arme ou outil
var _assise: Assise
var _echelle := Vector3.ONE
var _ecart := Vector3.ZERO     # il s'écarte pour laisser passer un joueur
var _arme: Node3D
var _etiquette: Label3D
var _pieces: Array[MeshInstance3D] = []
var _squelette: Skeleton3D
var _ecran: VisibleOnScreenNotifier3D
var _ombre := true
var _fige := false             # personne ne le voit : son corps n'est plus animé
var _cadence := 0.0            # temps entre deux poses ; 0 = à chaque image
var _retard := 0.0


func initialiser() -> void:
	ville = monde.villes[donnees["ville"]]
	id = donnees["id"]
	nom = donnees["nom"]
	metier = donnees["metier"]
	pv_max = 110.0 if metier == "garde" else 60.0
	pv = donnees.get("pv", pv_max)
	collision_layer = 8
	collision_mask = 1 | 2
	taille = donnees["taille"]
	pas_cales = true
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "mort": "Death", "attaque": "Sword_Slash", "touche": "HitRecieve", "salut": "Wave", "assis": "Idle_Neutral", "dort": "Idle_Neutral", "travaille": "Idle_Neutral"}
	charger_modele(Apparence.MODELE, taille)
	var a: Dictionary = donnees["apparence"].duplicate()
	if metier == "garde":        # la tenue de la caserne
		a.merge({"haut": 2, "c_haut": 0, "bas": 0, "c_bas": 0, "chaussures": 1, "c_chaussures": 3, "gants": 1, "sac": 0}, true)
	Apparence.habiller(modele, a)
	_echelle = modele.scale
	capsule(0.3, taille)
	for mi: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 3            # éclairé aussi par les lampes des maisons
		mi.visibility_range_end = PORTEE
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	_assise = Assise.new()
	sq.add_child(_assise)
	posture = _assise
	_squelette = sq
	if not monde.headless:       # sans image, l'animation reste celle du moteur
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		sq.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
		_ecran = VisibleOnScreenNotifier3D.new()
		_ecran.aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, taille + 0.8, 2.4))
		add_child(_ecran)
	if metier == "garde":
		_tenir(sq, "lance" if id % 2 == 0 else "machette")
	elif OUTILS.has(metier):
		_tenir(sq, OUTILS[metier][0])
	_etiquette = Label3D.new()
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.position.y = taille + 0.28
	_etiquette.font_size = 34
	_etiquette.outline_size = 10
	_etiquette.pixel_size = 0.0045
	_etiquette.visibility_range_begin = 1.8
	_etiquette.visibility_range_end = 7.0
	_etiquette.modulate = Color(0.95, 0.92, 0.82)
	_etiquette.text = "%s\n%s" % [nom, donnees["titre"]]
	add_child(_etiquette)
	for mi: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		_pieces.append(mi)


## Règle la finesse de l'animation et du dessin selon la distance de la caméra (voir Ville).
func detailler(d: float, cache: bool) -> void:
	modele.visible = not cache
	_fige = cache or d > PORTEE or not _ecran.is_on_screen()
	_cadence = 0.0 if d < 22.0 else (0.05 if d < 50.0 else 0.12)
	var o := d < 45.0
	if o != _ombre:
		_ombre = o
		for mi in _pieces:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if o else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if _ecran == null or _fige:
		return
	_retard += delta
	if _retard < _cadence:
		return
	anim.advance(_retard)
	_squelette.advance(_retard)
	_retard = 0.0


func _tenir(sq: Skeleton3D, objet: String) -> void:
	_objet = objet
	var attache := BoneAttachment3D.new()
	sq.add_child(attache)
	attache.bone_name = "Wrist.R"
	_arme = Node3D.new()
	attache.add_child(_arme)
	var mi := Modeles.objet(objet)
	var pose := Basis(Vector3.BACK, 2.15)
	posture.objet_axe = pose * Vector3.UP
	posture.objet_arete = pose * Vector3.RIGHT
	mi.basis = pose.scaled(mi.scale)
	mi.position = Vector3(0, 0.09, 0.02)
	mi.layers = 3
	_arme.add_child(mi)
	_arme.scale = Vector3.ONE / maxf(sq.global_basis.get_scale().x, 0.0001)


func _physics_process(delta: float) -> void:
	if not simule():
		suivre_reseau(delta)
		_montrer(delta)
		return
	_montrer(delta)
	if mort:
		return
	_coup -= delta
	_penser -= delta
	match sort:
		"combat": _se_battre(delta)
		_: _routine(delta)


# ============================================================ Apparence

func _montrer(delta: float) -> void:
	animer(delta)
	var couche := etat == "dort"
	var pose := Transform3D(Basis(Vector3.RIGHT, -PI / 2) if couche else Basis(), Vector3(0, 0.1, 0.86) if couche else Vector3.ZERO)
	# Il fait un pas de côté quand un joueur le frôle
	var cote := Vector3.ZERO
	if monde.local and not couche and etat != "assis" and not mort:
		var v := global_position - monde.local.global_position
		v.y *= 0.3
		if v.length() < 0.75:
			v.y = 0.0
			cote = v.normalized().rotated(Vector3.UP, -rotation.y) * (0.75 - v.length())
	_ecart = _ecart.lerp(cote, 1.0 - exp(-8.0 * delta))
	modele.transform = Transform3D(pose.basis.scaled_local(_echelle), pose.origin + _ecart)
	_assise.assis = move_toward(_assise.assis, 1.0 if etat == "assis" else 0.0, delta * 3.0)
	if _arme:
		_arme.visible = not etat in ["dort", "assis"] if metier == "garde" else etat == "travaille"
	_regarder(delta)
	if etat == "travaille":
		_t_geste -= delta
		if _t_geste <= 0.0:
			_t_geste = randf_range(1.5, 3.2)
			_lancer(OUTILS[metier][1] if OUTILS.has(metier) else ["utiliser", "utiliser", "ramasser"].pick_random())
	_animer_geste(delta)


func _lancer(nom_: String) -> void:
	_geste = nom_
	_geste_t = 0.0


func geste(cle: String, vitesse := 1.0) -> void:
	if cle == "attaque":
		_lancer(Gestes.COUPS.get(_objet, "revers"))
	else:
		super(cle, vitesse)


func _animer_geste(delta: float) -> void:
	posture.droite = {}
	posture.torsion = 0.0
	posture.buste = 0.0
	posture.gauche_sur_objet = 0.0
	if _geste == "" or mort:
		return
	_geste_t += delta
	if _geste_t >= Gestes.duree(_geste):
		_geste = ""
		return
	var p := Gestes.pose(_geste, _geste_t)
	posture.droite = p
	posture.torsion = p["torsion"]
	posture.buste = p["penche"]
	posture.gauche_sur_objet = Gestes.TOUS[_geste].get("deux_mains", 0.0)


## Il suit des yeux le joueur qui passe.
func _regarder(delta: float) -> void:
	var regard := Vector2.ZERO
	if monde.local and not mort and etat != "dort":
		var vers := monde.local.global_position - global_position
		if vers.length() < 5.0:
			var ecart := angle_difference(rotation.y, atan2(vers.x, vers.z))
			if absf(ecart) < 1.7:
				regard.y = clampf(ecart, -1.1, 1.1)
	posture.tete = posture.tete.lerp(regard, 1.0 - exp(-5.0 * delta))


## Endormi ou assis, on voit son nom de moins loin.
func maj_titre(titre: String) -> void:
	donnees["titre"] = titre
	_etiquette.text = "%s\n%s" % [nom, titre]


# ============================================================ Vie de tous les jours (hôte)

func aller(vers: Dictionary, trajet: PackedVector3Array, court := false) -> void:
	but = vers
	chemin = trajet
	pas = 0
	_course = court
	if chemin.is_empty():
		_arriver()


## Le met directement à sa place, quand personne ne regarde.
func placer_au_but(vers: Dictionary) -> void:
	but = vers
	chemin = PackedVector3Array()
	_arriver()


func _arriver() -> void:
	placer(but["pos"], but["rot"])
	lieu = but["lieu"]
	etat = but["etat"]
	attente = but.get("duree", 20.0) * randf_range(0.7, 1.4)


func _routine(delta: float) -> void:
	if pas < chemin.size():
		var cible := chemin[pas]
		var v := (3.9 if _course else 1.45 + (id % 5) * 0.06) * taille / 1.8
		etat = "course" if _course else "marche"
		tourner_vers(cible - position, delta, 9.0)
		position = position.move_toward(cible, v * delta)
		if position.distance_squared_to(cible) < 0.0025:
			pas += 1
			if pas >= chemin.size():
				_arriver()
	else:
		attente -= delta
		if etat in ["repos", "travaille"]:
			rotation.y = lerp_angle(rotation.y, but.get("rot", rotation.y), clampf(delta * 5.0, 0.0, 1.0))
	if _penser <= 0.0:
		_penser = randf_range(0.6, 1.2)
		ville.decider(self)


## Quelqu'un lui parle : il s'arrête et se tourne.
func ecouter(j: Joueur) -> void:
	if etat in ["dort", "assis"]:
		return
	var v := j.global_position - global_position
	rotation.y = atan2(v.x, v.z)
	but["rot"] = rotation.y
	attente = maxf(attente, 6.0)


# ============================================================ Danger

func attaquer(e: Entite) -> void:
	if mort or metier != "garde":
		return
	if sort != "combat":
		_piste = 0.0
		chemin = PackedVector3Array()
	_ennemi = e
	sort = "combat"
	if etat == "dort":
		position.y = maxf(position.y - 0.5, ville.sol(global_position))
	etat = "course"


func fuir() -> void:
	if mort or sort in ["fuite", "combat"]:
		return
	sort = "fuite"
	attente = 0.0
	_penser = 0.0


func _se_battre(delta: float) -> void:
	if not is_instance_valid(_ennemi) or _ennemi.mort or global_position.distance_to(_ennemi.global_position) > 170.0 or not ville.est_ennemi(_ennemi):
		_ennemi = null
		sort = "routine"
		attente = 0.0
		ville.reprendre(self)
		return
	var d := global_position.distance_to(_ennemi.global_position)
	if d < 2.0:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_ennemi.global_position - global_position, delta, 12.0)
		if _coup <= 0.0:
			_coup = 1.1
			monde.entites.montrer_action(self, "attaque")
			var vise := _ennemi
			await get_tree().create_timer(0.35).timeout
			if is_instance_valid(self) and not mort and is_instance_valid(vise) and global_position.distance_to(vise.global_position) < 2.7:
				vise.blesser(17.0, self)
		return
	etat = "course"
	_piste -= delta
	if _piste <= 0.0:
		_piste = randf_range(0.8, 1.2)
		var p := _ennemi.global_position
		if d < 14.0 and voit(_ennemi):      # droit dessus s'il le voit
			chemin = PackedVector3Array()
		elif pas >= chemin.size() or chemin[-1].distance_to(p) > 3.0:      # sinon par les rues et les portes
			var trajet := ville.piste(self, _ennemi)
			if not trajet.is_empty() or pas >= chemin.size():
				chemin = trajet
				pas = 0
	if pas < chemin.size():
		# Le trajet évite déjà murs et meubles : il le suit sans se cogner aux lits de la caserne
		velocity = Vector3.ZERO
		bloque = 0.0
		tourner_vers(chemin[pas] - position, delta, 9.0)
		position = position.move_toward(chemin[pas], 4.9 * delta)
		if position.distance_squared_to(chemin[pas]) < 0.0025:
			pas += 1
	else:
		avancer(_ennemi.global_position, 4.9, delta)


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort:
		return
	pv -= degats
	monde.entites.montrer_coup(self, degats, source)
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		ville.mort_habitant(self, source)
	else:
		ville.agression(self, source, degats)
