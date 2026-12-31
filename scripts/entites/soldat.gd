class_name Soldat
extends Humain
## Homme en armes d'une faction : il assiège une ville ou traque un joueur. L'hôte le dirige.

const VITESSE := 4.5
const PORTEE_VUE := 24.0
const ARMES := ["lance", "machette", "epee", "massue", "fourche", "hache_guerre", "sabre", "batte_barbelee", "pied_de_biche"]

var faction := ""
var ville: Ville               # la ville qu'il attaque, ou null
var proie := ""                # le joueur qu'il traque, ou ""
var force := 14.0              # dégâts d'un coup
var but := Vector3.INF         # où il va quand il ne voit personne
var garde := Vector3.INF       # l'endroit qu'il garde : il ne poursuit pas trop loin
var allure := 0.0              # pas de marche quand rien ne presse, 0 = il court toujours
var _ennemi: Entite
var _penser := 0.0
var _bruit := Vector3.INF
var _verifie := 0.0            # secondes à passer du côté de ce bruit
var _coup := 0.0
var _piste := 0.0
var _chemin := PackedVector3Array()
var _pas := 0


func initialiser() -> void:
	faction = donnees["faction"]
	ville = monde.villes.get(donnees.get("ville", ""))
	proie = donnees.get("proie", "")
	garde = donnees.get("garde", Vector3.INF)
	but = donnees.get("but", garde)
	allure = donnees.get("allure", 0.0)
	var f := _uniforme()
	nom = f["soldat"]
	pv_max = 85.0
	pv = donnees.get("pv", pv_max)
	collision_layer = 8
	collision_mask = 1 | 2
	taille = donnees["taille"]
	pas_cales = true
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "mort": "Death", "attaque": "Sword_Slash", "touche": "HitRecieve"}
	charger_modele(Apparence.MODELE, taille)
	var a: Dictionary = donnees["apparence"].duplicate()
	a.merge(f["tenue"], true)
	Apparence.habiller(modele, a)
	capsule(0.3, taille)
	for mi: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 3
		mi.visibility_range_end = Citoyen.PORTEE
	creer_posture()
	var arme_: String = donnees.get("arme", ARMES[eid % ARMES.size()])
	if arme_ == "":
		force = 8.0
	else:
		_tenir(modele.find_child("Skeleton3D", true, false), arme_)
	var l := Label3D.new()
	l.text = nom
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = taille + 0.28
	l.font_size = 34
	l.outline_size = 10
	l.pixel_size = 0.0045
	l.visibility_range_end = 20.0
	l.modulate = (f["couleur"] as Color).lightened(0.35)
	add_child(l)
	menager(1.2, taille)


## Un soldat est un ennemi pour tous ; un voyageur ne l'est que si on l'a cherché.
func paisible() -> bool:
	return false


## Il marche avec son groupe (voir Convois).
func suivre(p: Vector3) -> void:
	garde = p
	but = p


func _uniforme() -> Dictionary:
	return Factions.FACTIONS[faction]


func se_montrer(delta: float) -> void:
	animer(delta)
	_animer_geste(delta)


func _physics_process(delta: float) -> void:
	if gesir(delta):
		return
	if not simule():
		suivre_reseau(delta)
		animer(delta)
		_animer_geste(delta)
		return
	animer(delta)
	_animer_geste(delta)
	if mort:
		if recul.length() > 0.2 or not is_on_floor():
			avancer(global_position, 0.0, delta)
		return
	if etourdi(delta):
		return
	_coup -= delta
	_piste -= delta
	_penser -= delta
	if _penser <= 0.0:
		_penser = 0.4
		_reflechir()
	if _ennemi:
		_combattre(delta)
	elif _verifie > 0.0:       # il a entendu quelque chose
		_verifie -= delta
		if _a_plat(_bruit) > 2.5:
			_aller(_bruit, delta)
		else:
			etat = "repos"
			avancer(global_position, 0.0, delta)
	elif but != Vector3.INF and _a_plat(but) > 3.0:
		_aller(but, delta)
	else:
		etat = "repos"
		avancer(global_position, 0.0, delta)


## Un bruit suspect : il va voir, puis reprend ce qu'il faisait.
func entendre(p: Vector3) -> void:
	if not mort and assomme <= 0.0 and _ennemi == null:
		_bruit = p
		_verifie = 14.0


func _a_plat(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## À qui en veut-il ? Aux joueurs ennemis de sa faction, à leurs bêtes, à la ville assiégée, et aux zombies trop proches.
func hait(e: Entite) -> bool:
	if garde != Vector3.INF and e.global_position.distance_to(garde) > 60.0:
		return false
	if e is Joueur:
		return not e.en_cage and not e.protege() and monde.factions.hostile(e.ident, faction)
	if e is Citoyen:
		return e.ville == ville and not e.enfant()
	if e is Animal:
		return not e.sauvage() and monde.factions.hostile(e.maitre, faction)
	return e is Zombie and global_position.distance_to(e.global_position) < 9.0


func _reflechir() -> void:
	var duel := adversaire()
	if duel:
		_ennemi = duel
		return
	if _ennemi and (not is_instance_valid(_ennemi) or _ennemi.mort or not hait(_ennemi) or global_position.distance_to(_ennemi.global_position) > 45.0):
		_ennemi = null
	var dmin := PORTEE_VUE if _ennemi == null else global_position.distance_to(_ennemi.global_position) - 4.0
	for e: Entite in monde.entites.liste.values():
		if e.mort or e.assomme > 0.0 or e.captif or not (e is Joueur or e is Citoyen or e is Animal or e is Zombie or e is Survivant or e is Soldat) or e == self or (e is Animal and e.a_bord) or not hait(e):
			continue
		var d := global_position.distance_to(e.global_position)
		if e is Joueur:
			d /= maxf(e.visibilite(), 0.2)
		if d < dmin and (d < 3.0 or voit(e)):
			dmin = d
			_ennemi = e
	if _ennemi == null and proie != "":
		var j := monde.entites.joueur_par_id(proie)
		but = j.global_position if j and hait(j) and not j.mort else Vector3.INF


## Ce joueur ne l'intéresse plus ; sans joueur, plus personne.
func oublier(j: Joueur = null) -> void:
	if j == null or rancune == j.ident:
		rancune = ""
	if j == null or _ennemi == j:
		_ennemi = null
	if j == null or proie == j.ident:
		proie = ""
	but = garde
	_chemin = PackedVector3Array()


func _combattre(delta: float) -> void:
	var d := global_position.distance_to(_ennemi.global_position)
	if d >= 2.0 or not atteint(_ennemi):          # tout près mais derrière un tronc : il contourne
		if not a_portee_de_tir(_ennemi):
			_aller(_ennemi.global_position, delta)
			return
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_ennemi.global_position - global_position, delta, 12.0)
		if _coup <= 0.0:
			_coup = faire_feu(_ennemi)
		return
	etat = "repos"
	_chemin = PackedVector3Array()
	avancer(global_position, 0.0, delta)
	tourner_vers(_ennemi.global_position - global_position, delta, 12.0)
	if _coup > 0.0:
		return
	_coup = 1.15
	monde.entites.montrer_action(self, "attaque")
	var vise := _ennemi
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(self) and not mort and is_instance_valid(vise) and global_position.distance_to(vise.global_position) < 2.7 and atteint(vise):
		vise.blesser(force, self)
		if self is Geolier and vise is Joueur:
			monde.bagnes.coup_porte(get("bagne"), vise)


## Droit devant en pleine nature ; par les rues et les portes dès qu'il approche d'une ville.
func _aller(p: Vector3, delta: float) -> void:
	var v_pas := VITESSE
	etat = "course"
	if allure > 0.0 and _ennemi == null and _a_plat(p) < 14.0:       # au-delà, il rattrape son groupe
		v_pas = allure
		etat = "marche"
	if _piste <= 0.0:
		_piste = randf_range(0.8, 1.3)
		var v := monde.ville_en(global_position, 12.0)
		if v == null or (global_position.distance_to(p) < 12.0 and _ennemi and voit(_ennemi)):
			_chemin = PackedVector3Array()
		elif _pas >= _chemin.size() or _chemin[-1].distance_to(p) > 3.0:
			var t := v.piste_vers(self, p)
			if not t.is_empty():
				_chemin = t
				_pas = 0
	if _pas < _chemin.size():
		velocity = Vector3.ZERO
		bloque = 0.0
		tourner_vers(_chemin[_pas] - position, delta, 9.0)
		position = position.move_toward(_chemin[_pas], v_pas * delta)
		if position.distance_squared_to(_chemin[_pas]) < 0.0025:
			_pas += 1
	else:
		avancer(p, v_pas, delta)


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort:
		return
	pv -= degats
	monde.entites.montrer_coup(self, degats, source)
	if source and hait(source):
		_ennemi = source
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		collision_mask = 1
		_tomber(source)


func _tomber(source: Entite) -> void:
	monde.entites.mort_soldat(self, source)
