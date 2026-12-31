class_name Gladiateur
extends Soldat
## Combattant des arènes (voir Jeux) : il ne se bat que contre ceux que le défi lui désigne, et ne laisse rien derrière lui.

var ardeur := 0.0                # secondes gagnées entre deux coups, par seconde


func initialiser() -> void:
	super()
	pv_max = donnees["vie"]
	pv = donnees.get("pv", pv_max)
	force = donnees["force"]
	ardeur = donnees.get("ardeur", 0.0)


func _uniforme() -> Dictionary:
	return {"soldat": donnees["titre"], "couleur": Color(0.45, 0.70, 0.95) if donnees["camp"] == "a" else Color(0.95, 0.45, 0.25), "tenue": donnees["tenue"]}


## Un allié : les coups du joueur l'épargnent.
func paisible() -> bool:
	return donnees["camp"] == "a"


func hait(e: Entite) -> bool:
	return monde.jeux.ennemis(self, e)


func adversaire() -> Joueur:
	return null


func _reflechir() -> void:
	_ennemi = monde.jeux.proie_de(self)


func _physics_process(delta: float) -> void:
	if simule():
		_coup -= delta * ardeur
	super(delta)


func geste(cle: String, vitesse := 1.0) -> void:
	if cle == "attaque" and _objet == "":
		action("Punch_Right", vitesse)
	else:
		super(cle, vitesse)


func entendre(_p: Vector3) -> void:
	pass


func _tomber(_source: Entite) -> void:
	monde.entites._mourir.rpc(eid)
