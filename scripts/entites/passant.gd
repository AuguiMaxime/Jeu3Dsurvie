class_name Passant
extends Voyageur
## Quelqu'un qui a quelque chose à dire au joueur : ivrogne, mendiant, crieur, fêtard (voir Evenements).
## Il se bat comme un voyageur, à mains nues s'il n'a pas d'arme.

var role := ""
var a_terre_a := 0.0             # en arène : sous cette vie il s'avoue vaincu au lieu de mourir
var vaincu := false
var _tangue := randf() * 10.0


func initialiser() -> void:
	role = donnees["role"]
	super()
	nom = fiche["nom"]           # sans son titre
	if donnees.get("arme", "") == "":
		force = 6.0


func _uniforme() -> Dictionary:
	return {"soldat": "%s\n%s" % [fiche["nom"], donnees["titre"]], "couleur": Color(0.95, 0.72, 0.35), "tenue": {"sac": 0}}


func _tenir(sq: Skeleton3D, _objet_voulu: String) -> void:
	if donnees.get("arme", "") != "":
		super(sq, donnees["arme"])


func geste(cle: String, vitesse := 1.0) -> void:
	match cle:
		"attaque":
			if _objet != "":
				super(cle, vitesse)
			else:
				action("Punch_Right", vitesse)
		"manger": _lancer("avaler")
		"ramasser": _lancer("ramasser")
		"salut": action("Wave", vitesse)
		_: super(cle, vitesse)


func _physics_process(delta: float) -> void:
	super(delta)
	if donnees.get("ivre", false) and not mort and assomme <= 0.0 and modele:
		_tangue += delta
		modele.rotation = Vector3(sin(_tangue * 1.3) * 0.06, 0.0, sin(_tangue * 1.9) * 0.11)


## En arène, il s'écroule au lieu de mourir.
func blesser(degats: float, source: Entite, infos := {}) -> void:
	if vaincu:
		return
	if a_terre_a > 0.0 and pv - degats <= a_terre_a:
		vaincu = true
		pv = a_terre_a
		_ennemi = null
		coleres.clear()
		monde.entites.montrer_coup(self, degats, source)
		return
	super(degats, source, infos)
