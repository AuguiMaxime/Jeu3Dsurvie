class_name Labos
extends RefCounted
## Laboratoires entiers et vides, posés d'un clic dans l'éditeur. Ce ne sont que des assemblages de pièces de 4 m :
## une fois posée, chaque pièce vit sa vie, se gomme ou se remplace comme si Max l'avait mise à la main.
##
## Un plan par étage. Une ligne sur deux et une colonne sur deux sont des bords de cases, les autres des cases.
## Cases : . sol   n sol et néon   k néon qui clignote   s pied d'escalier (il monte vers le haut du plan)
##         o pas de sol, vide sur l'étage du dessous   u pareil avec un néon   espace : dehors
## Bords : - | mur   v vitre   w vitre avec passage   p passage   d porte automatique   f fenêtre   g grand passage

const COTE := 4.0
const H := 3.0
const PLANS := {
	"Salle seule (8 × 8 m)": [[
		"+-+-+",
		"|n .|",
		"+ + +",
		"|. n|",
		"+d+-+"]],
	"Poste de sécurité (12 × 8 m)": [[
		"+f+-+-+",
		"|npn .|",
		"+ + + +",
		"|.v. nf",
		"+f+d+-+"]],
	"Petit labo (16 × 12 m)": [[
		"+f+f+-+-+",
		"|n .|n .|",
		"+ + +p+-+",
		"|. .d. n|",
		"+-+d+ +v+",
		"|n .|np.|",
		"+f+-+d+f+"]],
	"Labo à couloir (20 × 20 m)": [[
		"+f+f+-+f+f+",
		"|n .d.d. n|",
		"+ + + + + +",
		"|. nvnvn .|",
		"+-+-+ +-+-+",
		"|n .v.v. n|",
		"+ + + + + +",
		"|. ndndn .|",
		"+-+-+ +-+-+",
		"|n .p.p. n|",
		"+f+f+d+f+f+"]],
	"Quarantaine, 9 cellules (24 × 12 m)": [[
		"+-+-+-+-+-+-+",
		"|k|k|k|k|k|k|",
		"+w+w+w+w+w+w+",
		"|. n . . n .|",
		"+w+w+w+-+d+-+",
		"|k|k|k|n . n|",
		"+-+-+-+-+d+f+"]],
	"Morgue (16 × 12 m)": [[
		"+-+-+-+-+",
		"|k . .|n|",
		"+ + + + +",
		"|. k .v.|",
		"+-+d+-+ +",
		"|n . nd.|",
		"+f+-+f+d+"]],
	"Hall d'expérience, haut (24 × 16 m)": [[
		"+-+-+-+-+-+-+",
		"|n . . n|n .|",
		"+ + + + + + +",
		"|. . . .v. .|",
		"+ + + + + + +",
		"|. n n .v. s|",
		"+ + + + +d+-+",
		"|n . . nd. n|",
		"+-+g+g+-+d+f+"], [
		"+-+-+-+-+f+f+",
		"|o o o ovn .|",
		"+ + + + + + +",
		"|u o o uv.vo|",
		"+ + + + + + +",
		"|o o o ovnvo|",
		"+ + + + + +v+",
		"|o u u ov. n|",
		"+-+-+-+-+f+f+"]],
	"Labo à étage (20 × 20 m)": [[
		"+f+f+-+f+f+",
		"|n .p. .|n|",
		"+ + + + +d+",
		"|. nv. n .|",
		"+-+-+ + + +",
		"|n .d. s .|",
		"+-+-+ +-+-+",
		"|n .d.dn .|",
		"+ + + + + +",
		"|. nvnv. n|",
		"+f+f+d+f+f+"], [
		"+f+f+-+f+f+",
		"|n .d. nd.|",
		"+ + + + + +",
		"|. nv.vovn|",
		"+-+-+ + +-+",
		"|n .d.vovn|",
		"+-+-+ +v+d+",
		"|n .d.dn .|",
		"+ + + + + +",
		"|. nvnv. n|",
		"+f+f+f+f+f+"]],
	"Grand complexe (36 × 32 m)": [[
		"+-+-+-+-+f+-+-+f+f+",
		"|k|k|k|k|n|n .|n .|",
		"+w+w+w+w+ + + + + +",
		"|. n . nd.v. npn .|",
		"+ + + + + + + +-+-+",
		"|n . . .v.dn .|n .|",
		"+-+-+-+-+ +-+-+d+-+",
		"d. n . . n . . n .d",
		"+-+d+-+d+ +-+g+g+-+",
		"|n .vn .|.|n . . .|",
		"+ + + + + + + + + +",
		"|. nv. nvnv. n n .|",
		"+-+-+-+-+ + + + + +",
		"|n .dn .d.|. . . n|",
		"+ + + + + + + + + +",
		"|. n|. nvnvn . . .|",
		"+f+f+f+f+d+-+g+g+-+"]],
	"Couloir (4 × 16 m)": [[
		"+ +",
		"|n|",
		"+ +",
		"|.|",
		"+ +",
		"|n|",
		"+ +",
		"|k|",
		"+ +"]],
	"Couloir en angle (8 × 8 m)": [[
		"+-+-+",
		"|n . ",
		"+ +-+",
		"|.|  ",
		"+ + +"]],
	"Carrefour de couloirs (12 × 12 m)": [[
		"+ + + +",
		"  |.|  ",
		"+-+ +-+",
		" . n . ",
		"+-+ +-+",
		"  |.|  ",
		"+ + + +"]],
}
const MURS := {"-": "#l_mur", "|": "#l_mur", "f": "#l_mur_vitre", "v": "#l_mur_vitre", "w": "#l_mur_vitre_porte", "p": "#l_mur_porte", "d": "#l_porte_auto", "g": "#l_mur_large"}
const FACADES := {"-": "#l_facade", "|": "#l_facade", "f": "#l_facade_fenetre", "v": "#l_facade_fenetre", "w": "#l_facade_porte", "p": "#l_facade_porte", "d": "#l_facade_auto", "g": "#l_facade_large"}

static var _faits := {}


## Largeur et profondeur, en cases.
static func cases(nom: String) -> Vector2i:
	var p: Array = PLANS[nom][0]
	return Vector2i((p[0].length() - 1) / 2, (p.size() - 1) / 2)


static func _case(etage: Array, x: int, z: int) -> String:
	if z < 0 or x < 0 or z * 2 + 1 >= etage.size() or x * 2 + 1 >= etage[0].length():
		return " "
	return etage[z * 2 + 1][x * 2 + 1]


## Toutes les pièces d'un labo : [modèle, position, angle, étage]. Repère : centre au sol, entrée vers +Z.
static func pieces(nom: String) -> Array:
	if _faits.has(nom):
		return _faits[nom]
	var l := []
	var n := cases(nom)
	var plans: Array = PLANS[nom]
	var coin := Vector3(-n.x / 2.0, 0, -n.y / 2.0) * COTE
	for e in plans.size():
		var plan: Array = plans[e]
		var y := e * H
		for z in n.y:
			for x in n.x:
				var c := _case(plan, x, z)
				if c == " ":
					continue
				var ici := coin + Vector3(x + 0.5, 0, z + 0.5) * COTE + Vector3.UP * y
				if not c in ["o", "u"]:
					l.append(["#l_sol" if e == 0 else "#l_dalle_etage", ici, 0.0, e])
				var couvert := e + 1 < plans.size() and _case(plans[e + 1], x, z) != " "
				if not couvert:
					l.append(["#l_toit", ici + Vector3.UP * H, 0.0, e])
				if c in ["n", "k", "u"] and not (couvert and _case(plans[e + 1], x, z) in ["o", "u"]):      # rien ne pend au milieu d'une salle haute
					l.append(["#l_neon_clignote" if c == "k" else "#l_neon", ici + Vector3.UP * (H - 0.16 if couvert else H), 0.0, e])
				if c == "s":             # sa dernière marche arrive au bord de la case d'après
					l.append(["#l_escalier", ici + Vector3(0, 0, -3.24), 0.0, e])
		# Bords est-ouest, puis nord-sud
		for z in n.y + 1:
			for x in n.x:
				_bord(l, plan[z * 2][x * 2 + 1], _case(plan, x, z - 1), _case(plan, x, z), coin + Vector3(x + 0.5, 0, z) * COTE + Vector3.UP * y, 0.0, e)
		for z in n.y:
			for x in n.x + 1:
				_bord(l, plan[z * 2 + 1][x * 2], _case(plan, x - 1, z), _case(plan, x, z), coin + Vector3(x, 0, z + 0.5) * COTE + Vector3.UP * y, PI / 2, e)
		# Un poteau ferme chaque angle saillant de la façade
		for z in n.y + 1:
			for x in n.x + 1:
				var dedans := [[-1, -1], [0, -1], [-1, 0], [0, 0]].filter(func(q): return _case(plan, x + q[0], z + q[1]) != " ")
				if dedans.size() == 1:
					l.append(["#l_coin", coin + Vector3(x, 0, z) * COTE + Vector3(-1 - dedans[0][0] * 2, 0, -1 - dedans[0][1] * 2) * 0.12 + Vector3.UP * y, 0.0, e])
	_faits[nom] = l
	return l


## Mur entre deux cases. Donnant dehors, c'est une façade, béton tourné vers l'extérieur.
static func _bord(l: Array, c: String, avant: String, apres: String, ou: Vector3, rot: float, e: int) -> void:
	if c in [" ", "+"]:
		return
	if avant == " " or apres == " ":
		l.append([FACADES[c], ou, rot + (0.0 if apres == " " else PI), e])
	else:
		l.append([MURS[c], ou, rot, e])


## Silhouette pour l'éditeur : sols, murs et ouvertures, sans toit.
static func silhouette(nom: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in pieces(nom):
		var m: String = q[0]
		var t := Transform3D(Basis(Vector3.UP, q[2]), q[1])
		var b := BoxMesh.new()
		var ou := Vector3.ZERO
		if m in ["#l_sol", "#l_dalle_etage"]:
			b.size = Vector3(COTE, 0.1, COTE)
		elif m.begins_with("#l_facade") or m.begins_with("#l_mur") or m == "#l_porte_auto":
			var ouvert := m.ends_with("porte") or m.ends_with("auto") or m.ends_with("large")
			b.size = Vector3(COTE, 0.5 if ouvert else H, 0.2)
			ou.y = H - 0.25 if ouvert else H / 2
		else:
			continue
		st.append_from(b, 0, t * Transform3D(Basis(), ou))
	return st.commit()
