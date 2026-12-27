class_name Survivant
extends Humain
## Quelqu'un qui n'a pas de ville : un rescapé à aider, un compagnon qui te suit, ou un habitant enlevé.
## Les règles sont dans Recrues ; ici, il attend, marche, se laisse porter ou s'écroule.

const MARCHE := 2.6
const COURSE := 5.6

var fiche := {}                # la même qu'un habitant : nom, visage, âge (voir Societe)
var besoin := ""               # ce qu'il lui faut avant de suivre quelqu'un (voir Recrues.BESOINS), "" = rien
var maitre := ""               # joueur qu'il suit, ou qui l'a enlevé
var ordre := "suivre"          # suivre, rester ou partir (congédié)
var rentre := false            # sauvé, il retourne vivre dans sa ville
var captivite := {}            # prisonnier : volonté, repas, rançon (voir Captifs)
var _assise: Assise
var _echelle := Vector3.ONE
var _etiquette: Label3D
var _t_soin := 0.0
var _chemin := PackedVector3Array()
var _pas := 0


func initialiser() -> void:
	fiche = donnees["fiche"]
	nom = fiche["nom"]
	pv_max = 80.0
	pv = donnees.get("pv", pv_max)
	collision_layer = 8
	collision_mask = 1 | 2
	taille = fiche["taille"]
	pas_cales = true
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "mort": "Death", "touche": "HitRecieve", "salut": "Wave", "assis": "Idle_Neutral"}
	charger_modele(Apparence.MODELE, taille)
	Apparence.habiller(modele, fiche["apparence"])
	_echelle = modele.scale
	capsule(0.3, taille)
	for mi: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 3
		mi.visibility_range_end = Citoyen.PORTEE
	_assise = Assise.new()
	(modele.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(_assise)
	posture = _assise
	_etiquette = Label3D.new()
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.font_size = 36
	_etiquette.outline_size = 11
	_etiquette.pixel_size = 0.0048
	_etiquette.visibility_range_end = 20.0
	add_child(_etiquette)
	menager(1.2, taille)
	recevoir_infos(donnees)
	eveil = donnees.get("eveil", 0.0)
	porteur = donnees.get("porteur", 0)
	if porteur != 0:
		process_physics_priority = 1


func infos() -> Dictionary:
	return {"besoin": besoin, "maitre": maitre, "captif": captif, "ordre": ordre, "rentre": rentre, "noue": noue, "place": place, "captivite": captivite}


func recevoir_infos(d: Dictionary) -> void:
	besoin = d.get("besoin", "")
	maitre = d.get("maitre", "")
	captif = d.get("captif", false)
	noue = d.get("noue", captif)
	place = d.get("place", -1)
	captivite = d.get("captivite", {})
	rentre = d.get("rentre", false)
	ordre = d.get("ordre", "suivre")
	if not a_terre() and etat == "assis":
		etat = "repos"
	maj_etiquette()


func exporter() -> Dictionary:
	var d := donnees.duplicate()
	d.merge(infos(), true)
	d["pos"] = global_position
	d["eveil"] = eveil
	return d


## Assis par terre : ligoté, blessé ou à bout de forces.
func a_terre() -> bool:
	return captif or besoin != ""


func maj_etiquette() -> void:
	_etiquette.visible = porteur == 0
	_etiquette.position.y = 1.35 if a_terre() else taille + 0.28
	var gene: String = Recrues.BESOINS[besoin]["etat"] if besoin != "" else ((("attaché" if monde.captifs.au_poteau(self) else "enfermé") if place >= 0 else ("ligoté" if noue else "inconscient")) if captif else "")
	_etiquette.text = nom if gene == "" else "%s\n%s%s" % [nom, gene, "e" if fiche["femme"] else ""]
	if besoin == "aide":
		_etiquette.text = "À l'aide !\nPar ici !"
	_etiquette.visibility_range_end = 70.0 if besoin == "aide" else 20.0
	_etiquette.modulate = Color(1.0, 0.82, 0.45) if besoin != "" else Color(0.95, 0.92, 0.82)


func se_montrer(delta: float) -> void:
	animer(delta)
	_montrer(delta)


func _physics_process(delta: float) -> void:
	if gesir(delta):
		return
	if porteur != 0:
		collision_layer = 0          # sinon il pousse celui qui le porte
		_sur_les_epaules()
		revenir_a_soi(delta)
		return
	if collision_layer == 0 and not mort:
		collision_layer = 8
	animer(delta)
	_montrer(delta)
	if not simule():
		suivre_reseau(delta)
		return
	if mort:
		if recul.length() > 0.2 or not is_on_floor():
			avancer(global_position, 0.0, delta)
		return
	if monde.captifs.au_poteau(self):
		etat = "repos"
		return
	if a_terre():
		etat = "assis" if eveil <= 0.0 else "mort"
		revenir_a_soi(delta)
		if not is_on_floor():
			avancer(global_position, 0.0, delta)
		return
	_t_soin += delta
	if _t_soin > 2.0:
		_t_soin = 0.0
		pv = minf(pv + 1.5, pv_max)
	if ordre == "partir":
		_partir(delta)
	else:
		_suivre(delta)


## Congédié : il s'éloigne des joueurs et disparaît une fois hors de vue.
var _depart := 0.0
var _cap := Vector3.ZERO
func _partir(delta: float) -> void:
	_depart += delta
	var pres: Joueur = null
	for j in monde.entites.joueurs():
		if pres == null or j.global_position.distance_to(global_position) < pres.global_position.distance_to(global_position):
			pres = j
	var d := pres.global_position.distance_to(global_position) if pres else INF
	if d > 70.0 or (_depart > 60.0 and d > 25.0) or _depart > 150.0:
		monde.entites.retirer(eid)
		return
	if _cap == Vector3.ZERO:
		_cap = ((global_position - pres.global_position) * Vector3(1, 0, 1)).normalized()
		if _cap == Vector3.ZERO:
			_cap = Vector3.FORWARD
	if bloque > 1.0 or monde.gen.hauteur(global_position.x + _cap.x * 6.0, global_position.z + _cap.z * 6.0) < 0.3:
		_cap = _cap.rotated(Vector3.UP, randf_range(0.7, 1.6) * [1, -1].pick_random())
		bloque = 0.0
	etat = "marche" if _depart < 4.0 else "course"
	avancer(global_position + _cap * 10.0, MARCHE if _depart < 4.0 else COURSE * 0.8, delta)


func _montrer(delta: float) -> void:
	_assise.assis = move_toward(_assise.assis, 1.0 if etat == "assis" else 0.0, delta * 3.0)
	# La posture assise est celle d'une chaise : sans chaise, il descend jusqu'au sol
	modele.transform = Transform3D(Basis().scaled(_echelle), Vector3(0, -0.36 * _assise.assis, 0))
	var lie := noue and not monde.captifs.en_cellule(self)
	var mains := Vector3(0.05, 0.86, -0.2) if monde.captifs.au_poteau(self) else Vector3(0.05, 0.78, 0.2)      # derrière lui au poteau, sinon devant
	_assise.droite = {"poids": 1.0, "pos": mains} if lie else {}
	_assise.gauche = {"poids": 1.0, "pos": mains * Vector3(-1, 1, 1)} if lie else {}
	var regard := Vector2(0.45 if a_terre() and etat != "mort" else 0.0, 0.0)
	if monde.local and not mort and etat != "mort":
		var vers := monde.local.global_position - global_position
		var ecart := angle_difference(rotation.y, atan2(vers.x, vers.z))
		if vers.length() < 7.0 and absf(ecart) < 1.7:
			regard = Vector2(-0.35 if a_terre() else 0.0, clampf(ecart, -1.1, 1.1))
	_assise.tete = _assise.tete.lerp(regard, 1.0 - exp(-5.0 * delta))


## En travers des épaules, le ventre contre la nuque de celui qui le porte.
func _sur_les_epaules() -> void:
	var j = monde.entites.liste.get(porteur)
	if not j is Joueur:
		return
	j.porte = eid
	_etiquette.visible = false
	etat = "repos"
	animer(get_physics_process_delta_time())
	_assise.assis = 0.45
	_assise.droite = {}
	_assise.gauche = {}
	modele.transform = Transform3D(Basis().scaled(_echelle), Vector3.ZERO)
	var bas: float = j.posture.bas * 0.4 if j.posture else 0.0
	# Tête à droite, pieds à gauche, le visage vers le sol
	var couche := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
	global_transform = j.global_transform * Transform3D(couche, Vector3(0, 1.62 - bas, -0.10)) * Transform3D(Basis(), Vector3(0, -taille * 0.58, 0))


func _suivre(delta: float) -> void:
	var j := monde.entites.joueur_par_id(maitre)
	if j == null or ordre != "suivre" or j.en_cage:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		return
	var d := global_position.distance_to(j.global_position)
	if d > 60.0 and j.is_on_floor():
		global_position = j.global_position - j.avant() * 2.0 + Vector3.UP * 0.3
		return
	var ecart := 2.6 + (eid % 4) * 0.8
	# Coincé derrière une maison : en ville, il prend les rues
	if bloque > 0.6 and d > ecart and _pas >= _chemin.size():
		var v := monde.ville_en(global_position, 12.0)
		_chemin = v.piste_vers(self, j.global_position) if v else PackedVector3Array()
		_pas = 0
	if _pas < _chemin.size():
		if d < ecart:
			_chemin = PackedVector3Array()
			return
		etat = "course"
		bloque = 0.0
		velocity = Vector3.ZERO
		tourner_vers(_chemin[_pas] - position, delta, 9.0)
		position = position.move_toward(_chemin[_pas], COURSE * delta)
		if position.distance_squared_to(_chemin[_pas]) < 0.0025:
			_pas += 1
		return
	if d > ecart + 4.0:
		etat = "course"
		avancer(j.global_position, COURSE if d < 16.0 else 7.4, delta)
	elif d > ecart:
		etat = "marche"
		avancer(j.global_position, MARCHE, delta)
	else:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(j.global_position - global_position, delta, 4.0)


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort or source is Joueur:
		return
	var offert := monde.captifs.au_poteau(self)
	pv -= degats * (0.35 if offert else 1.0)      # au poteau, le repas dure
	monde.entites.montrer_coup(self, degats, source)
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		collision_mask = 1
		if offert:
			monde.captifs.devore(self)
		monde.recrues.mort(self)
