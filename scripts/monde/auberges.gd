class_name Auberges
extends Node
## Les auberges des villes, des villages et du refuge : leurs lits, à louer pour la nuit, et le comptoir du refuge.
## Celles des villes sont les bâtiments « taverne » de leur plan ; celle du refuge est une maison de la carte.

const PRIX := 12
const PORTEE := 1.9

var monde: Monde
var _refuge := {}            # {repere, plan} de l'auberge du refuge ; vide sur la petite île
var _cherche := false


func _auberge_du_refuge() -> Dictionary:
	if not _cherche:
		_cherche = true
		var c: Vector3 = monde.lieu("village")["pos"]
		for b: Dictionary in monde.gen.batiments if monde.grand else []:
			if b["t"]["type"] == "taverne" and b["etat"] == "habitee" and b["pos"].distance_to(c) < 40.0:
				_refuge = {"repere": Transform3D(Basis(Vector3.UP, b["rot"]), b["pos"]), "plan": Batiment.connu(b["t"])}
	return _refuge


## Derrière le comptoir du refuge : [position, rotation], ou rien.
func comptoir() -> Array:
	var a := _auberge_du_refuge()
	if not a.is_empty():
		for p: Dictionary in a["plan"].places:
			if p["meuble"] == "comptoir":
				return [a["repere"] * (p["pos"] as Vector3), p["rot"] + (a["repere"] as Transform3D).basis.get_euler().y]
	return []


## L'auberge où se trouve ce point : {marche, repere, plan}. Vide ailleurs.
func auberge_en(p: Vector3) -> Dictionary:
	var v := monde.ville_en(p)
	if v:
		var i := v.batiment_a(p)
		if i >= 0 and v.plan.terrains[i]["type"] == "taverne" and v.etats[i][0] == "habitee":
			return {"marche": v.plan.id, "repere": v.plan.repere(v.plan.terrains[i]), "plan": v.batiment(i)}
		return {}
	var a := _auberge_du_refuge()
	if a.is_empty():
		return {}
	var q: Vector3 = (a["repere"] as Transform3D).affine_inverse() * p
	return {"marche": "village", "repere": a["repere"], "plan": a["plan"]} if absf(q.x) < a["plan"].l / 2 and absf(q.z) < a["plan"].p / 2 and absf(q.y) < 7.0 else {}


## Les lits de cette auberge : [milieu du matelas, là où l'on se lève].
static func lits(a: Dictionary) -> Array:
	var r := []
	for p: Dictionary in a["plan"].places:
		if p["genre"] == "lit":
			r.append([a["repere"] * (p["pos"] as Vector3), a["repere"] * a["plan"].noeuds[p["n"]]])
	return r


## Le lit devant le joueur. Tourne chez lui, pour l'affichage.
func cible(p: Vector3, dir: Vector3, _j: Joueur) -> Dictionary:
	var a := auberge_en(p)
	if a.is_empty() or not _lit_devant(a, p, dir):
		return {}
	return {"genre": "lit_auberge", "id": a["marche"], "texte": "Passer la nuit dans ce lit" if monde.ciel.nuit() else "Lit de l'auberge : reviens à la nuit tombée"}


func _lit_devant(a: Dictionary, p: Vector3, dir := Vector3.ZERO) -> bool:
	for l: Array in lits(a):
		var v: Vector3 = l[0] - p
		if absf(v.y) < 1.4:
			v.y = 0.0
			if v.length() < PORTEE and (dir == Vector3.ZERO or v.length() < 0.8 or dir.angle_to(v) < 0.8):
				return true
	return false


## Ce que paie ce joueur pour une nuit. Rien dans sa propre ville.
func prix(j: Joueur, id: String) -> int:
	if monde.villes.has(id) and monde.villes[id].est_chez_lui(j):
		return 0
	return roundi(PRIX * monde.commerce.remise(j, id))


## au_comptoir : l'aubergiste lui donne une chambre ; sinon il se couche dans le lit qui est devant lui.
func dormir(j: Joueur, au_comptoir: bool) -> void:
	var a := auberge_en(j.global_position)
	if a.is_empty() or not (au_comptoir or _lit_devant(a, j.global_position)):
		return
	var v: Ville = monde.villes.get(a["marche"])
	if v and v.ennemi_public(j):
		monde.actions.prevenir(j, "Personne ne te donnera un lit ici.")
		return
	var n := prix(j, a["marche"])
	if n > j.fiche["argent"]:
		monde.actions.prevenir(j, "Une nuit coûte %d %s. Il t'en manque %d : l'aubergiste achète ce que tu as à vendre." % [n, DB.MONNAIE, n - j.fiche["argent"]])
		return
	if monde.actions._dormir(j, n) and au_comptoir:
		monde.actions.teleporter(j, lits(a)[0][1] + Vector3.UP * 0.05)


## Au réveil, la nuit est due.
func regler(j: Joueur, n: int) -> void:
	n = mini(n, j.fiche["argent"])
	var a := auberge_en(j.global_position)
	if n > 0:
		if not a.is_empty():
			monde.commerce._encaisser(a["marche"], "auberge", n)
		monde.commerce._payer(j, -n)
	monde.actions.evenement(j, "auberge", "", 1)
	monde.actions.prevenir(j, "Une bonne nuit au chaud." if n == 0 else "Une bonne nuit au chaud, pour %d %s." % [n, DB.MONNAIE])
