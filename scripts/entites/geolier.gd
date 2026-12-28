class_name Geolier
extends Soldat
## Garde d'un camp d'esclaves (voir Bagnes). Il ne s'en prend qu'aux rebelles, aux fuyards, à ceux qu'on punit et aux ennemis de sa faction.

var bagne := ""
var rang := 0
var chef := false
var _b := {}


func initialiser() -> void:
	bagne = donnees["bagne"]
	rang = donnees["rang"]
	chef = donnees["chef"]
	_b = monde.bagnes.par_id(bagne)
	allure = 1.4
	donnees["allure"] = allure
	super()
	if chef:
		pv_max = 130.0
		pv = donnees.get("pv", pv_max)


func _uniforme() -> Dictionary:
	if Factions.FACTIONS.has(faction):
		var f: Dictionary = Factions.FACTIONS[faction]
		return {"soldat": "Chef du camp" if chef else "Geôlier", "couleur": f["couleur"], "tenue": f["tenue"]}
	return {"soldat": "Chef du camp" if chef else "Geôlier", "couleur": Color(0.85, 0.25, 0.20), "tenue": Bandit.TENUES[0 if chef else rang % Bandit.TENUES.size()]}


## La nuit, deux d'entre eux dorment près du feu.
func dort() -> bool:
	return rang >= Bagnes.DORMEURS and _ennemi == null and monde.ciel.nuit()


func hait(e: Entite) -> bool:
	if e.global_position.distance_to(_b["pos"]) > Bagnes.TRAQUE:
		return false
	if e is Joueur:
		return monde.bagnes.en_veut(bagne, e)
	if e is Animal:
		var j := monde.entites.joueur_par_id(e.maitre) if not e.sauvage() else null
		return j != null and monde.bagnes.en_veut(bagne, j)
	if e is Esclave:
		return e.revolte
	return e is Zombie and global_position.distance_to(e.global_position) < 14.0


func _reflechir() -> void:
	if dort() and _ennemi == null:       # seul un coup le réveille
		but = monde.bagnes.ici(_b, Bagnes.VEILLE[rang])
		return
	super()
	but = monde.bagnes.ici(_b, (Bagnes.VEILLE if monde.ciel.nuit() else Bagnes.POSTES)[rang])


## On rosse un esclave à la main, on ne lui tire pas dessus.
func a_portee_de_tir(e: Entite) -> bool:
	return not (e is Joueur and monde.bagnes.puni(bagne, e)) and super(e)


func _physics_process(delta: float) -> void:
	super(delta)
	if not simule() or mort or assomme > 0.0 or _ennemi or etat != "repos":
		return
	if dort():
		etat = "accroupi"
	# À la porte, ils regardent dehors ; les autres surveillent les rochers
	var vers: float = _b["rot"] + (0.0 if rang < 2 else PI + sin(monde.temps_jeu * 0.25 + rang * 2.0) * 1.1)
	rotation.y = rotate_toward(rotation.y, vers, delta * 1.5)
	if posture:
		posture.bas = lerpf(posture.bas, 1.0 if etat == "accroupi" else 0.0, 1.0 - exp(-8.0 * delta))


func blesser(degats: float, source: Entite, infos := {}) -> void:
	var j: Joueur = source if source is Joueur else (monde.entites.joueur_par_id(source.maitre) if source is Animal and not source.sauvage() else null)
	if j and not mort:
		monde.bagnes.rebelle(bagne, j)
	super(degats, source, infos)


func _tomber(source: Entite) -> void:
	monde.bagnes.mort_geolier(self, source)
