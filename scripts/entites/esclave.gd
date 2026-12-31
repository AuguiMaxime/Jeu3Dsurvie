class_name Esclave
extends Voyageur
## Esclave d'un camp (voir Bagnes) : il casse des pierres, jusqu'à ce qu'on le libère ou qu'on le convainque de se révolter.

const LOQUES := {"haut": 1, "c_haut": 4, "bas": 0, "c_bas": 4, "chaussures": 0, "gants": 0, "sac": 0}

var bagne := ""
var rang := 0
var gagne := false               # il attend le signal ; connu de l'hôte, comme la suite
var revolte := false
var libre := false
var boude := 0.0                 # temps de jeu avant qu'il accepte d'en reparler
var _pioche := 0.0
var _depuis := 0.0


func initialiser() -> void:
	bagne = donnees["bagne"]
	rang = donnees["rang"]
	allure = 1.3
	donnees["allure"] = allure
	super()
	pv_max = 60.0
	pv = donnees.get("pv", pv_max)
	_pioche = randf() * 2.0
	but = _place()


func _uniforme() -> Dictionary:
	return {"soldat": fiche["nom"], "couleur": Color(0.72, 0.68, 0.60), "tenue": LOQUES}


func _place() -> Vector3:
	return donnees["jour"]


func paisible() -> bool:
	return true


func hait(e: Entite) -> bool:
	if e is Geolier:
		return revolte and not libre
	return e is Zombie and global_position.distance_to(e.global_position) < 6.0


func partir(p: Vector3) -> void:
	libre = true
	but = p
	allure = 0.0
	_ennemi = null


func _physics_process(delta: float) -> void:
	super(delta)
	if not simule() or mort or assomme > 0.0:
		return
	if libre:
		_depuis += delta
		if _depuis > 25.0 and not monde.joueur_proche(global_position, 30.0) or _depuis > 90.0:
			monde.entites.retirer(eid)
		return
	if _ennemi or revolte or ecoute() or etat != "repos" or monde.ciel.nuit():
		return
	var f := Vector3.INF
	for q: Vector2 in Bagnes.FILONS:
		var p: Vector3 = monde.bagnes.ici(monde.bagnes.par_id(bagne), q)
		if p.distance_to(global_position) < f.distance_to(global_position):
			f = p
	if f.distance_to(global_position) > 5.0:         # posé loin des rochers dans l'éditeur : il attend là
		rotation.y = rotate_toward(rotation.y, donnees["face"], delta * 1.5)
		return
	tourner_vers(f - global_position, delta, 6.0)
	_pioche -= delta
	if _pioche <= 0.0:
		_pioche = randf_range(1.5, 2.6)
		monde.entites.montrer_action(self, "attaque")
