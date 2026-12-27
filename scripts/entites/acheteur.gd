class_name Acheteur
extends Humain
## Visiteur d'une autre ville : il vient à l'étal, achète et repart. Voir Negoce.

const PAS := 1.7
const FUITE := 4.6
const PATIENCE := 160.0          # secondes au plus pour rejoindre l'étal, sinon il achète d'où il est

var ville: Ville
var achats := {}                 # ce qu'il a emporté
var _but := Vector3.INF
var _etape := "venir"            # venir, choisir, repartir
var _t := 0.0
var _peur := false
var _ecoute := 0.0
var _piste := 0.0
var _chemin := PackedVector3Array()
var _pas := 0


func initialiser() -> void:
	var fiche: Dictionary = donnees["fiche"]
	nom = fiche["nom"]
	ville = monde.villes.get(donnees["cite"])
	pv_max = 70.0
	pv = donnees.get("pv", pv_max)
	collision_layer = 8
	collision_mask = 1 | 2
	taille = fiche["taille"]
	pas_cales = true
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "mort": "Death", "touche": "HitRecieve", "salut": "Wave"}
	charger_modele(Apparence.MODELE, taille)
	var a: Dictionary = fiche["apparence"].duplicate()
	a["sac"] = 1                 # il vient pour remplir son sac
	Apparence.habiller(modele, a)
	capsule(0.3, taille)
	for mi: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 3
		mi.visibility_range_end = Citoyen.PORTEE
	creer_posture()
	var o: Dictionary = donnees["origine"]
	var l := Label3D.new()
	l.text = "%s\n%s" % [nom, Negoce.de(o["ville"]) if o["ville"] != "" else "voyageuse" if fiche["femme"] else "voyageur"]
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = taille + 0.34
	l.font_size = 34
	l.outline_size = 10
	l.pixel_size = 0.0045
	l.visibility_range_end = 20.0
	l.modulate = (Factions.FACTIONS[o["faction"]]["couleur"] as Color).lightened(0.35)
	add_child(l)
	menager(1.2, taille)
	_but = donnees["place"]


func se_montrer(delta: float) -> void:
	animer(delta)
	_animer_geste(delta)


func _physics_process(delta: float) -> void:
	if gesir(delta):
		return
	animer(delta)
	_animer_geste(delta)
	if not simule():
		suivre_reseau(delta)
		return
	if mort:
		if recul.length() > 0.2 or not is_on_floor():
			avancer(global_position, 0.0, delta)
		return
	_t += delta
	_piste -= delta
	_ecoute -= delta
	if _ecoute > 0.0 and not _peur:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		return
	match _etape:
		"venir":
			if _a_plat(_but) > 0.6 and _t < PATIENCE:
				_aller(delta)
			else:
				_etape = "choisir"
				_t = 0.0
				monde.entites.montrer_action(self, "salut")
		"choisir":
			etat = "repos"
			avancer(global_position, 0.0, delta)
			rotation.y = lerp_angle(rotation.y, donnees["place_rot"], clampf(delta * 5.0, 0.0, 1.0))
			if _t > 14.0:
				_conclure()
		_:
			if _a_plat(_but) > 3.0 and _t < PATIENCE:
				_aller(delta)
			else:
				monde.entites.retirer(eid)


func _conclure() -> void:
	if ville.societe.proprietaire != "" and not monde.factions.hostile(ville.societe.proprietaire, donnees["origine"]["faction"]):
		achats = monde.negoce.acheter(ville, donnees["origine"])
		if achats["argent"] > 0:
			monde.entites.montrer_action(self, "utiliser")
			Sons.jouer("vente", global_position)
			var liste := []
			for o: String in achats["objets"]:
				liste.append("%d %s" % [achats["objets"][o], DB.nom_objet(o).to_lower()])
			var j := monde.entites.joueur_par_id(ville.societe.proprietaire)
			if j and ville.contient(j.global_position, 30.0):
				monde.actions.prevenir(j, "%s achète %s : +%d %s pour la ville." % [nom, ", ".join(liste), achats["argent"], DB.MONNAIE])
	_repartir()


func _repartir() -> void:
	_etape = "repartir"
	_t = 0.0
	_but = donnees["sortie"]
	_chemin = PackedVector3Array()
	_piste = 0.0


## Un coup, un assaut : il file sans rien acheter.
func fuir() -> void:
	if not _peur:
		_peur = true
		_repartir()


func ecouter(j: Joueur) -> void:
	_ecoute = 6.0
	var v := j.global_position - global_position
	rotation.y = atan2(v.x, v.z)


func _a_plat(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## Par les rues et les portes en ville, droit devant dehors.
func _aller(delta: float) -> void:
	var v := FUITE if _peur else PAS
	etat = "course" if _peur else "marche"
	if _piste <= 0.0:
		_piste = 1.0
		if not ville.mairie._assaut.is_empty():
			fuir()
		if _pas >= _chemin.size() and ville.contient(global_position, 12.0):
			_chemin = ville.piste_vers(self, _but if ville.contient(_but, 12.0) else _porte_de_sortie())
			_pas = 0
	if _pas < _chemin.size():
		velocity = Vector3.ZERO
		bloque = 0.0
		tourner_vers(_chemin[_pas] - position, delta, 9.0)
		position = position.move_toward(_chemin[_pas], v * delta)
		if position.distance_squared_to(_chemin[_pas]) < 0.0025:
			_pas += 1
	else:
		avancer(_but, v, delta)


## Juste devant la porte par laquelle il est venu.
func _porte_de_sortie() -> Vector3:
	var g: Dictionary = ville.plan.portes[0]
	var q := ville.plan.local(donnees["sortie"])
	for x: Dictionary in ville.plan.portes:
		if (x["pos"] as Vector2).distance_to(q) < (g["pos"] as Vector2).distance_to(q):
			g = x
	return ville.plan.monde(g["pos"] + Vector2(sin(g["rot"]), cos(g["rot"])) * 7.0, 0.03)


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort:
		return
	pv -= degats
	monde.entites.montrer_coup(self, degats, source)
	fuir()
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		collision_mask = 1
		monde.negoce.mort(self, source)
