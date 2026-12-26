class_name Citoyen
extends Entite
## Habitant d'une ville : il a un nom, un métier, un logis, et une seule vie.
## L'hôte décide où il va (voir Ville) ; ici, il marche, travaille, dort, fuit ou se bat.

const HABITS := [Color(0.36, 0.40, 0.45), Color(0.45, 0.31, 0.24), Color(0.33, 0.37, 0.26), Color(0.52, 0.45, 0.33), Color(0.42, 0.24, 0.22), Color(0.27, 0.31, 0.40), Color(0.50, 0.50, 0.46), Color(0.38, 0.29, 0.36)]
const BAS := [Color(0.22, 0.21, 0.20), Color(0.27, 0.22, 0.17), Color(0.21, 0.24, 0.29), Color(0.30, 0.28, 0.23)]
const CHEVEUX := [Color(0.10, 0.07, 0.05), Color(0.23, 0.14, 0.08), Color(0.38, 0.25, 0.13), Color(0.52, 0.42, 0.28), Color(0.45, 0.44, 0.42)]
const PEAUX := [Color(0.80, 0.62, 0.50), Color(0.72, 0.53, 0.40), Color(0.58, 0.40, 0.28), Color(0.42, 0.28, 0.20)]
const GARDE := Color(0.19, 0.23, 0.27)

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
var _geste := 0.0
var _assise: Assise
var _echelle := Vector3.ONE
var _ecart := Vector3.ZERO     # il s'écarte pour laisser passer un joueur
var _arme: Node3D
var _etiquette: Label3D


func initialiser() -> void:
	id = donnees["id"]
	nom = donnees["nom"]
	metier = donnees["metier"]
	pv_max = 110.0 if metier == "garde" else 60.0
	pv = donnees.get("pv", pv_max)
	collision_layer = 8
	collision_mask = 1 | 2
	taille = donnees["taille"]
	pas_cales = true
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "mort": "Death", "attaque": "Sword_Slash" if metier == "garde" else "Punch_Right", "travail": "Interact", "touche": "HitRecieve", "salut": "Wave", "assis": "Idle_Neutral", "dort": "Idle_Neutral", "travaille": "Idle_Neutral"}
	charger_modele(donnees["modele"], taille)
	_echelle = modele.scale
	capsule(0.3, taille)
	_habiller(modele)
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	if sq:
		_assise = Assise.new()
		sq.add_child(_assise)
		posture = _assise
	if metier == "garde":
		_armer(sq)
	_etiquette = Label3D.new()
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.position.y = taille + 0.28
	_etiquette.font_size = 34
	_etiquette.outline_size = 10
	_etiquette.pixel_size = 0.0045
	_etiquette.visibility_range_end = 7.0
	_etiquette.modulate = Color(0.95, 0.92, 0.82)
	_etiquette.text = "%s\n%s" % [nom, donnees["titre"]]
	add_child(_etiquette)


## Habits, cheveux et peau tirés au sort, toujours les mêmes pour une même personne.
func _habiller(n: Node) -> void:
	var g: int = donnees["teinte"]
	if n is MeshInstance3D and n.mesh:
		n.layers = 3            # éclairé aussi par les lampes des maisons
		n.visibility_range_end = 150.0
		for s in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(s)
			if not m is BaseMaterial3D:
				continue
			var c := Color.TRANSPARENT
			match m.resource_name:
				"Shirt", "Green", "LightBrown": c = HABITS[g % HABITS.size()] if metier != "garde" else GARDE
				"LightGreen", "Grey", "Brown2": c = HABITS[g % HABITS.size()].darkened(0.3) if metier != "garde" else GARDE.darkened(0.3)
				"Pants", "Brown", "DarkBrown": c = BAS[g / 8 % BAS.size()]
				"Hair", "Eyebrows": c = CHEVEUX[g / 32 % CHEVEUX.size()]
				"Skin": c = PEAUX[g / 160 % PEAUX.size()]
			if c.a > 0.0:
				n.set_surface_override_material(s, Modeles.materiau(c))
	for e in n.get_children():
		_habiller(e)


func _armer(sq: Skeleton3D) -> void:
	if sq == null:
		return
	var attache := BoneAttachment3D.new()
	sq.add_child(attache)
	for i in sq.get_bone_count():
		if sq.get_bone_name(i) in ["Wrist.R", "Wrist_R", "Palm.R", "Palm_R"]:
			attache.bone_name = sq.get_bone_name(i)
	_arme = Node3D.new()
	attache.add_child(_arme)
	var mi := Modeles.objet("lance" if id % 2 == 0 else "machette")
	mi.basis = Basis(Vector3.BACK, 2.9 if id % 2 == 0 else 2.15).scaled(mi.scale)
	mi.position = Vector3(0, 0.09, 0.02)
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
	if _assise:
		_assise.assis = move_toward(_assise.assis, 1.0 if etat == "assis" else 0.0, delta * 3.0)
	if _arme:
		_arme.visible = not etat in ["dort", "assis"]
	if etat == "travaille":
		_geste -= delta
		if _geste <= 0.0:
			_geste = randf_range(1.6, 3.8)
			action(clips["travail"], randf_range(0.75, 1.0))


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
		monde.ville.decider(self)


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
		position.y = maxf(position.y - 0.5, monde.ville.sol(global_position))
	etat = "course"


func fuir() -> void:
	if mort or sort in ["fuite", "combat"]:
		return
	sort = "fuite"
	attente = 0.0
	_penser = 0.0


func _se_battre(delta: float) -> void:
	if not is_instance_valid(_ennemi) or _ennemi.mort or global_position.distance_to(_ennemi.global_position) > 45.0 or not monde.ville.est_ennemi(_ennemi):
		_ennemi = null
		sort = "routine"
		attente = 0.0
		monde.ville.reprendre(self)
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
		pas = 0
		# Droit dessus s'il le voit, sinon par les rues et les portes
		chemin = PackedVector3Array() if d < 14.0 and voit(_ennemi) else monde.ville.piste(self, _ennemi)
	while pas < chemin.size() and Vector2(chemin[pas].x - position.x, chemin[pas].z - position.z).length() < 0.6:
		pas += 1
	avancer(chemin[pas] if pas < chemin.size() else _ennemi.global_position, 4.9, delta)


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort:
		return
	pv -= degats
	monde.entites.montrer_coup(self, degats)
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		monde.ville.mort_habitant(self, source)
	else:
		monde.ville.agression(self, source, degats)
