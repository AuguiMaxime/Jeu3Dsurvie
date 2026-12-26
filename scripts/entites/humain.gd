class_name Humain
extends Entite
## Ce que partagent habitants et soldats : tenir une arme ou un outil, et s'en servir.

var _objet := ""              # arme ou outil
var _arme: Node3D
var _geste := ""
var _geste_t := 0.0


func _tenir(sq: Skeleton3D, objet: String) -> void:
	_objet = objet
	var attache := BoneAttachment3D.new()
	sq.add_child(attache)
	attache.bone_name = "Wrist.R"
	_arme = Node3D.new()
	attache.add_child(_arme)
	var mi := Modeles.objet(objet)
	var place := Posture.dans_la_main(objet, mi)
	var pose := place.basis
	posture.objet_axe = pose * Vector3.UP
	posture.objet_arete = pose * Vector3.RIGHT
	mi.basis = pose.scaled(mi.scale)
	mi.position = place.origin
	mi.layers = 3
	_arme.add_child(mi)
	posture.serre_droite = 1.0
	_arme.scale = Vector3.ONE / maxf(sq.global_basis.get_scale().x, 0.0001)


func _lancer(nom_: String) -> void:
	_geste = nom_
	_geste_t = 0.0


func geste(cle: String, vitesse := 1.0) -> void:
	if cle == "attaque":
		_lancer(Gestes.coup(_objet, randi()))
	else:
		super(cle, vitesse)


func _animer_geste(delta: float) -> void:
	posture.droite = {}
	posture.torsion = 0.0
	posture.buste = 0.0
	posture.gauche_sur_objet = 0.0
	if _geste == "" or mort:
		return
	_geste_t += delta
	if _geste_t >= Gestes.duree(_geste):
		_geste = ""
		return
	var p := Gestes.pose(_geste, _geste_t)
	posture.droite = p
	posture.torsion = p["torsion"]
	posture.buste = p["penche"]
	posture.gauche_sur_objet = Gestes.TOUS[_geste].get("deux_mains", 0.0)
