class_name Humain
extends Entite
## Ce que partagent habitants et soldats : tenir une arme ou un outil, et s'en servir.

var _objet := ""              # arme ou outil
var _arme: Node3D
var _geste := ""
var _geste_t := 0.0
var _epaule := 0.0             # secondes à garder l'arme à feu pointée

# Armes à feu des gardes et des soldats : [dégâts, secondes entre deux tirs, portée]
const FEU := {"pistolet": [8.0, 1.2, 18.0], "revolver": [12.0, 1.7, 18.0], "fusil": [18.0, 2.0, 11.0], "carabine": [18.0, 2.4, 28.0], "mitraillette": [5.0, 0.3, 17.0], "fusil_assaut": [7.0, 0.4, 24.0]}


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
	posture.objet_axe = pose * (Vector3.BACK if FEU.has(objet) else Vector3.UP)
	posture.objet_arete = pose * (Vector3.UP if FEU.has(objet) else Vector3.RIGHT)
	posture.objet_origine = place.origin
	posture.appui_mode = "dessous" if FEU.has(objet) else ""
	mi.basis = pose.scaled(mi.scale)
	mi.position = place.origin
	mi.layers = 3
	_arme.add_child(mi)
	posture.serre_droite = 1.0
	_arme.scale = Vector3.ONE / maxf(sq.global_basis.get_scale().x, 0.0001)


func epauler() -> void:
	_epaule = 1.6


## Peut-il l'atteindre d'une balle d'ici ?
func a_portee_de_tir(e: Entite) -> bool:
	return FEU.has(_objet) and global_position.distance_to(e.global_position) < FEU[_objet][2] and voit(e)


## Chez l'hôte : un tir, qui touche moins souvent de loin. Renvoie les secondes avant le suivant.
func faire_feu(e: Entite) -> float:
	var f: Array = FEU[_objet]
	var d := global_position.distance_to(e.global_position)
	var fin := e.global_position + Vector3.UP * minf(e.taille * 0.6, 1.1)
	var touche := randf() < lerpf(0.75, 0.35, d / f[2])
	if not touche:
		fin += Vector3(randf_range(-0.8, 0.8), randf_range(-0.5, 0.6), randf_range(-0.8, 0.8))
	monde.nations.tir.rpc(eid, _objet, fin, false)
	if touche:
		e.blesser(f[0], self)
	return f[1] * randf_range(0.85, 1.25)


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
	_epaule -= delta
	if _epaule > 0.0 and not mort:
		var poing: bool = DB.OBJETS[_objet].get("prise", "") == "poing"
		posture.droite = {"poids": 1.0, "pos": Vector3(0.10, 1.42, 0.42) if poing else Vector3(0.13, 1.38, 0.2), "axe": Vector3(0, 0, 1), "arete": Vector3.UP}
		posture.gauche_sur_objet = 0.0 if poing else DB.OBJETS[_objet].get("appui", 0.25)
		posture.torsion = 0.0 if poing else -0.3
		return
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
