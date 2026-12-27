class_name Voyageur
extends Soldat
## Marcheur sans faction : il va sur les chemins avec son groupe (voir Convois) et ne se bat que si on l'attaque.

const VUE_ZOMBIE := 14.0
const PATIENCE := 2              # coups d'un même joueur avant que tout le groupe se fâche

var fiche := {}                  # nom, visage, âge, comme un habitant (voir Societe)
var coleres := {}                # joueur -> coups reçus de lui ou de ses bêtes ; connu de l'hôte
var _ecoute := 0.0


func initialiser() -> void:
	fiche = donnees["fiche"]
	super()
	force = 12.0


func _uniforme() -> Dictionary:
	return {"soldat": fiche["nom"], "couleur": Color(0.80, 0.76, 0.55), "tenue": {"sac": 1}}


func paisible() -> bool:
	return not coleres.values().any(func(n): return n >= PATIENCE)


func hait(e: Entite) -> bool:
	if garde != Vector3.INF and e.global_position.distance_to(garde) > 45.0:
		return false
	if e is Joueur:
		return coleres.get(e.ident, 0) >= PATIENCE and not e.en_cage and not e.protege()
	if e is Animal:
		return not e.sauvage() and coleres.get(e.maitre, 0) >= PATIENCE
	if e is Bandit:
		return not e.cache
	return e is Zombie and global_position.distance_to(e.global_position) < VUE_ZOMBIE


func _physics_process(delta: float) -> void:
	if _ecoute > 0.0 and assomme <= 0.0 and simule() and not mort and _ennemi == null:
		_ecoute -= delta
		_penser -= delta
		if _penser <= 0.0:
			_penser = 0.4
			_reflechir()
		etat = "repos"
		animer(delta)
		avancer(global_position, 0.0, delta)
		return
	super(delta)


## Il s'arrête pour parler ; son groupe l'attend.
func ecouter(j: Joueur) -> void:
	_ecoute = 7.0
	var v := j.global_position - global_position
	rotation.y = atan2(v.x, v.z)


func ecoute() -> bool:
	return _ecoute > 0.0


func blesser(degats: float, source: Entite, infos := {}) -> void:
	if not mort:
		monde.convois.facher(self, source)
	super(degats, source, infos)


func _tomber(source: Entite) -> void:
	monde.entites.mort_voyageur(self, source)
