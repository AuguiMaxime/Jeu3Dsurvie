class_name CibleTir
extends Entite
## Cible de paille du tir à l'arc, dans l'arène : elle glisse d'un côté à l'autre jusqu'à ce qu'on la touche.

var _t := 0.0


func initialiser() -> void:
	nom = "Cible"
	pv = 1.0
	pv_max = 1.0
	taille = 1.9
	collision_layer = 8
	collision_mask = 0
	capsule(0.5, 1.9)
	_t = donnees["phase"]
	if monde.headless:
		return
	var m := Maillage.new()
	var paille := ["lin", Color(0.86, 0.70, 0.36)]
	m.boite(Meubles.BOIS_FONCE, Vector3(0.1, 1.0, 0.1), Vector3(0, 0.5, -0.05))
	m.boite(Meubles.BOIS_FONCE, Vector3(0.8, 0.12, 0.5), Vector3(0, 0.08, -0.05))
	for c: Array in [[paille, 0.56, 0.0], [["uni", Color(0.92, 0.90, 0.84)], 0.44, 0.02], [["uni", Color(0.66, 0.10, 0.08)], 0.28, 0.03], [["uni", Color(0.95, 0.80, 0.20)], 0.12, 0.04]]:
		for face in [1, -1]:
			var pts := []
			for k in 16:
				pts.append(Vector3(cos(k * TAU / 16) * c[1] * face, 1.35 + sin(k * TAU / 16) * c[1], (0.08 + c[2]) * face))
			m.polygone(c[0], pts)
	for k in 16:
		var a := Vector3(cos(k * TAU / 16), sin(k * TAU / 16), 0) * 0.56 + Vector3(0, 1.35, 0)
		var b := Vector3(cos((k + 1) * TAU / 16), sin((k + 1) * TAU / 16), 0) * 0.56 + Vector3(0, 1.35, 0)
		m.polygone(paille, [a + Vector3(0, 0, 0.08), a - Vector3(0, 0, 0.08), b - Vector3(0, 0, 0.08), b + Vector3(0, 0, 0.08)])
	var mi := MeshInstance3D.new()
	mi.mesh = m.finir()
	add_child(mi)


func _physics_process(delta: float) -> void:
	if not simule():
		suivre_reseau(delta)
		return
	_t += delta * donnees["allure"]
	position = donnees["pos"] + donnees["axe"] * sin(_t)


func blesser(_degats: float, source: Entite, _infos := {}) -> void:
	if mort:
		return
	mort = true
	monde.entites._son.rpc("fleche_plantee", global_position)
	monde.effets.chiffre.rpc(global_position + Vector3.UP * 2.1, "Touché !", Color(1.0, 0.75, 0.25))
	monde.jeux.cible_touchee(self, source)
