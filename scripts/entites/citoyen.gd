class_name Citoyen
extends Humain
## Habitant d'une ville : il a un nom, un métier, un logis, et une seule vie.
## L'hôte décide où il va (voir Ville) ; ici, il marche, travaille, dort, fuit ou se bat.

# Outil et geste de ceux qui travaillent dehors ou à la forge
const OUTILS := {"fermier": ["pioche_pierre", "pioche"], "bucheron": ["hache_fer", "hache"], "macon": ["massue", "pioche"], "forgeron": ["massue", "pioche"], "ferrailleur": ["pioche_fer", "pioche"]}

# Ce qu'attrapent les autres quand un zombie entre en ville
const DEFENSE := ["fourche", "pied_de_biche", "massue", "machette", "batte_barbelee"]
const COURAGE := 0.4           # sous cette part de sa vie, un habitant qui n'est pas garde s'enfuit

const PORTEE := 110.0          # au-delà, on ne le dessine plus

var ville: Ville
var id := 0                    # numéro dans le registre de la ville
var metier := ""
var sort := "routine"          # routine, fuite, combat, depart, blobe (voir Blobage)
var but := {}                  # {lieu, place, pos, rot, etat, cle}
var lieu := -1                 # bâtiment où il se trouve ; -1 dehors
var chemin := PackedVector3Array()
var pas := 0
var attente := 0.0
var porte_blob := false        # il a un blob dans les bras
var _penser := 0.0
var _course := false
var _peur_de := Vector3.INF
var _ennemi: Entite
var _coup := 0.0
var _piste := 0.0
var suspect: Joueur            # celui qu'un bruit pourrait trahir (sort « verifie »)
var _perdu := 0.0              # secondes sans voir le joueur qu'il poursuit
var _sortie := 0.0             # secondes à garder l'arme en main après un coup
var _t_geste := 0.0            # avant le prochain geste de travail
var _assise: Assise
var _echelle := Vector3.ONE
var _ecart := Vector3.ZERO     # il s'écarte pour laisser passer un joueur
var _etiquette: Label3D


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
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "mort": "Death", "attaque": "Sword_Slash", "touche": "HitRecieve", "salut": "Wave", "assis": "Idle_Neutral", "dort": "Idle_Neutral", "travaille": "Idle_Neutral", "porte": "Walk", "porte_eau": "Walk"}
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
	if enfant():
		_assise.grosse_tete = lerpf(1.45, 1.12, clampf((taille - 0.85) / 0.8, 0.0, 1.0))
	if metier == "garde":
		if donnees.get("arme", "lance") != "":       # une ville trop pauvre ne les arme pas
			_tenir(sq, donnees.get("arme", "lance"))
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
	menager(1.2, taille)


func enfant() -> bool:
	return metier == "enfant"


func se_montrer(delta: float) -> void:
	_montrer(delta)


## On l'assomme : il lâche ce qu'il faisait, et tombe de son lit ou de sa chaise.
func interrompre() -> void:
	if etat in ["dort", "assis"]:
		position.y = ville.sol(global_position) + 0.05
	_ennemi = null
	rancune = ""
	sort = "routine"
	chemin = PackedVector3Array()
	pas = 0


func reprendre_ses_esprits() -> void:
	if not mort:
		attente = 0.0
		_penser = 0.0
		ville.reprendre(self)


func _physics_process(delta: float) -> void:
	if gesir(delta):
		return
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
		_sortie -= delta
		_arme.visible = not etat in ["dort", "assis"] if metier == "garde" else (_sortie > 0.0 or (etat == "travaille" and OUTILS.has(metier)))
	_charger_hotte()
	_regarder(delta)
	if etat == "travaille":
		_t_geste -= delta
		if _t_geste <= 0.0:
			_t_geste = randf_range(1.5, 3.2)
			_lancer(OUTILS[metier][1] if OUTILS.has(metier) else ["utiliser", "utiliser", "ramasser"].pick_random())
	_animer_geste(delta)
	posture.gauche = {}
	if porte_blob:
		posture.droite = {"poids": 1.0, "pos": Vector3(0.20, 0.98, 0.50)}
		posture.gauche = {"poids": 1.0, "pos": Vector3(-0.20, 0.98, 0.50)}


func geste(cle: String, vitesse := 1.0) -> void:
	if cle == "attaque":
		_sortie = 4.0
		if _arme == null:
			_tenir(modele.find_child("Skeleton3D", true, false), DEFENSE[id % DEFENSE.size()])
	super(cle, vitesse)


const CHARGES := {"fermier": "ressources/food-crate-small-berries", "bucheron": "ressources/wood-log-b", "macon": "ressources/stone-chunks-small", "ferrailleur": "ressources/containers-crate-small-grey"}
var _hotte: Node3D
var _dans_la_hotte := ""

## Ce qu'il rapporte à la réserve, ou l'eau qu'il porte au champ, sur son dos.
func _charger_hotte() -> void:
	var quoi := ""
	if etat in ["porte", "porte_eau"]:
		quoi = CHARGES.get(metier, "") if etat == "porte" else "ressources/food-barrel-empty"
	if quoi == _dans_la_hotte:
		return
	_dans_la_hotte = quoi
	if _hotte:
		_hotte.queue_free()
		_hotte = null
	if quoi != "" and not monde.headless:
		_hotte = Node3D.new()
		add_child(_hotte)
		_hotte.position = Vector3(0, taille * 0.68, -0.32)
		ville._modele(_hotte, quoi, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), 1, 45.0, 0.42 if metier == "bucheron" else 0.4)


## Il suit des yeux le joueur qui passe.
func _regarder(delta: float) -> void:
	var regard := Vector2.ZERO
	if monde.local and not mort and assomme <= 0.0 and etat != "dort":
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
	if not but.has("pos"):       # on a changé ses plans en chemin
		attente = 0.0
		return
	placer(but["pos"], but["rot"])
	lieu = but["lieu"]
	etat = but["etat"]
	attente = but.get("duree", 20.0) * randf_range(0.7, 1.4)


func _routine(delta: float) -> void:
	if pas < chemin.size():
		var cible := chemin[pas]
		var v := (3.9 if _course else 1.45 + (id % 5) * 0.06) * taille / 1.8
		etat = "course" if _course else but.get("porte", "marche")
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
	if _penser <= 0.0 and sort != "blobe":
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
	if mort or assomme > 0.0 or (metier != "garde" and not (e is Zombie and brave()) and not (e is Joueur and rancune == e.ident)):
		return
	if sort != "combat":
		_piste = 0.0
		_perdu = 0.0
		chemin = PackedVector3Array()
	_ennemi = e
	sort = "combat"
	if etat in ["dort", "assis"]:
		ville.lever(self)
	etat = "course"


## Tourné vers lui ?
func fait_face(e: Entite) -> bool:
	return avant().dot((e.global_position - global_position).normalized()) > Zombie.CHAMP


## Voit-il ce joueur ? Comme les zombies : accroupi, on passe dans leur dos ; la nuit, ils voient moins loin.
func remarque(j: Joueur) -> bool:
	if assomme > 0.0:
		return false
	var d := global_position.distance_to(j.global_position)
	var portee := (18.0 if monde.ciel.nuit() else 26.0) * minf(j.visibilite(), 1.0)
	if not fait_face(j):
		portee = Zombie.DOS_ACCROUPI if j.accroupi else 8.0
	return d < portee and voit(j)


## Pour l'affichage chez le joueur : 0 caché, 1 regardé de près, 2 poursuivi.
func menace(j: Joueur) -> int:
	if assomme > 0.0:
		return 0
	var d := global_position.distance_to(j.global_position)
	if metier == "garde" and etat == "course" and d < 20.0 and fait_face(j):
		return 2
	return 1 if etat != "dort" and d < 26.0 * j.visibilite() * 1.4 and fait_face(j) and voit(j) else 0


func curieux() -> bool:
	return not mort and assomme <= 0.0 and not enfant() and sort in ["routine", "verifie"]


## Il va voir d'où venait un bruit, regarde un moment, puis reprend sa journée.
func verifier(vers: Dictionary, qui: Joueur) -> void:
	var de := global_position
	if etat in ["dort", "assis"]:
		de.y = ville.sol(de)
	ville._liberer(self)
	sort = "verifie"
	suspect = qui
	aller(vers, ville.trajet(de, vers), true)
	if lieu < 0:
		lieu = vers["lieu"]


func brave() -> bool:
	return pv > pv_max * COURAGE and not enfant()


func fuir() -> void:
	if mort or assomme > 0.0 or sort in ["fuite", "combat"]:
		return
	sort = "fuite"
	attente = 0.0
	_penser = 0.0


func _se_battre(delta: float) -> void:
	var duel := adversaire()       # il ne fuit plus et ne se calme plus : c'est lui ou le joueur
	if duel:
		_ennemi = duel
		_perdu = 0.0
	elif not is_instance_valid(_ennemi) or _ennemi.mort or global_position.distance_to(_ennemi.global_position) > 170.0 or not ville.est_ennemi(_ennemi) or (_ennemi is Joueur and (_perdu > 12.0 or not ville.contient(_ennemi.global_position, 45.0))) or (metier != "garde" and (not brave() or not ville.contient(_ennemi.global_position, 12.0))):
		_ennemi = null
		sort = "routine"
		attente = 0.0
		ville.reprendre(self)
		if not brave() and metier != "garde":
			fuir()
		return
	var d := global_position.distance_to(_ennemi.global_position)
	if d >= 2.0 and metier == "garde" and a_portee_de_tir(_ennemi):
		etat = "repos"
		_perdu = 0.0
		avancer(global_position, 0.0, delta)
		tourner_vers(_ennemi.global_position - global_position, delta, 12.0)
		if _coup <= 0.0:
			_coup = faire_feu(_ennemi)
		return
	if d < 2.0 and atteint(_ennemi):
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_ennemi.global_position - global_position, delta, 12.0)
		if _coup <= 0.0:
			_coup = 1.1
			monde.entites.montrer_action(self, "attaque")
			var vise := _ennemi
			await get_tree().create_timer(0.35).timeout
			if is_instance_valid(self) and not mort and is_instance_valid(vise) and global_position.distance_to(vise.global_position) < 2.7 and atteint(vise):
				vise.blesser(17.0 if metier == "garde" and _arme else 10.0, self)
		return
	etat = "course"
	_piste -= delta
	if _piste <= 0.0:
		_piste = randf_range(0.8, 1.2)
		var p := _ennemi.global_position
		if d < 3.0 or not _ennemi is Joueur or voit(_ennemi):
			_perdu = 0.0
		elif d < 20.0:          # arrivé sur place, il cherche ; caché assez longtemps, on s'en tire
			_perdu += 1.0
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
	if mort or enfant():         # on ne touche pas aux enfants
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
