class_name MobilierCasino
extends Labo
## Le grand casino et tout ce qui le garnit, fabriqués par le code. Le joueur se tient du côté +Z d'une table.
## Tout peut se poser n'importe où dans l'éditeur : une table marche dans une cave comme au casino.

const NOM := "LE BLOB D'OR"
# Nom dans l'éditeur -> modèle. Une carte retient le modèle : ne jamais en enlever, ajouter à la fin.
const MEUBLES := {
	"Grand casino (40 × 26 m, vide)": "#c_salle",
	"Machine à sous rouge": "#c_machine", "Machine à sous bleue": "#c_machine_bleue", "Machine à sous verte": "#c_machine_verte", "Borne de vidéo poker": "#c_video_poker", "Table de roulette": "#c_roulette", "Table de blackjack": "#c_blackjack",
	"Table de poker": "#c_poker", "Table de baccara": "#c_baccara", "Table de craps": "#c_craps", "Table de sic bo": "#c_sic_bo", "Roue de la fortune": "#c_roue", "Comptoir de keno": "#c_keno", "Table de bataille": "#c_bataille", "Piste de course de blobs": "#c_course",
	"Bar du casino": "#c_bar", "Guichet de la caisse": "#c_caisse", "Tabouret": "#c_tabouret", "Canapé rouge": "#c_canape", "Lustre": "#c_lustre", "Cordon de velours": "#c_cordon", "Palmier en pot": "#c_palmier", "Statue du blob d'or": "#c_statue", "Enseigne au néon": "#c_enseigne", "Palmier au néon": "#c_neon_palmier"}
const JEU := {"#c_machine": "machine", "#c_machine_bleue": "machine", "#c_machine_verte": "machine", "#c_video_poker": "video_poker", "#c_roulette": "roulette", "#c_blackjack": "blackjack", "#c_poker": "poker", "#c_baccara": "baccara", "#c_craps": "craps",
	"#c_sic_bo": "sic_bo", "#c_roue": "roue", "#c_keno": "keno", "#c_bataille": "bataille", "#c_course": "course"}
const SALLE := Vector3(40, 7, 26)
const HAUTS := {"#c_lustre": 5.2, "#c_enseigne": 0.0}
const ENTREE := 6.0
const LUEURS_C := {
	"#c_roue": [Color(1.0, 0.8, 0.45), 6.0, Vector3(0, 2.4, 1.6), 1.2], "#c_keno": [Color(0.4, 0.7, 1.0), 5.0, Vector3(0, 2.0, 1.2), 1.0], "#c_bar": [Color(1.0, 0.45, 0.75), 7.0, Vector3(0, 2.3, 0.6), 1.3],
	"#c_lustre": [Color(1.0, 0.82, 0.55), 15.0, Vector3(0, -0.5, 0), 2.6], "#c_statue": [Color(1.0, 0.8, 0.35), 8.0, Vector3(0, 2.4, 2.2), 1.6], "#c_enseigne": [Color(1.0, 0.35, 0.6), 14.0, Vector3(0, 3.6, 1.5), 2.2],
	"#c_neon_palmier": [Color(0.35, 1.0, 0.6), 10.0, Vector3(0, 3.4, 0.4), 1.8], "#c_caisse": [Color(1.0, 0.85, 0.6), 5.0, Vector3(0, 2.2, 1.0), 1.0]}
# Qui est là : [x, z, vers où il regarde, tient la table]. Le devant de la table reste libre.
const GENS := {
	"#c_machine_bleue": [], "#c_roulette": [[0.3, -1.25, 0.0, true], [-1.3, 1.25, PI, false], [2.1, 0.3, -PI / 2, false]], "#c_blackjack": [[0, -0.95, 0.0, true], [-1.5, 0.55, PI * 0.7, false]],
	"#c_poker": [[0, -1.25, 0.0, true], [-1.85, 0.0, PI / 2, false], [1.85, 0.0, -PI / 2, false], [1.1, -1.2, -0.3, false]], "#c_baccara": [[0, -1.25, 0.0, true], [2.15, 0.1, -PI / 2, false]], "#c_craps": [[0, -1.2, 0.0, true], [-2.1, 0.2, PI / 2, false], [1.3, 1.25, PI, false]],
	"#c_sic_bo": [[0, -0.95, 0.0, true]], "#c_roue": [[1.7, 0.2, 0.0, true]], "#c_keno": [[0.4, -0.75, 0.0, true]], "#c_bataille": [[0, -0.85, 0.0, true]], "#c_course": [[-3.0, -1.7, 0.0, true], [2.6, 1.7, PI, false]], "#c_bar": [[0.8, -0.75, 0.0, true], [-1.6, 1.2, PI, false]], "#c_caisse": [[0, -0.6, 0.0, true]]}

const OR := Color(0.80, 0.56, 0.16)
const ACAJOU := Color(0.27, 0.10, 0.06)
const FEUTRE := Color(0.05, 0.27, 0.14)
const VELOURS := Color(0.42, 0.04, 0.07)
const NUIT := Color(0.09, 0.08, 0.13)
const ROUGE := Color(0.68, 0.07, 0.07)
const NOIR := Color(0.06, 0.06, 0.07)
const CARTE := Color(0.88, 0.86, 0.80)
const JETONS := [Color(0.75, 0.12, 0.10), Color(0.12, 0.30, 0.68), Color(0.14, 0.50, 0.22), Color(0.10, 0.10, 0.11), Color(0.82, 0.62, 0.18)]


static func connait(nom: String) -> bool:
	return nom.begins_with("#c_")


## Encombrement au sol, tel que posé : la salle et les tables sont des boîtes centrées, face au joueur.
static func demi(nom: String) -> Vector2:
	if nom == "#c_salle":
		return Vector2(SALLE.x, SALLE.z) / 2.0
	var b: AABB = Pieces.obtenir(nom)["maille"].get_aabb()
	return Vector2(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z))


## Le casino garni : [modèle, x, z, rotation, hauteur], autour du centre de la salle.
static func garniture() -> Array:
	var r := []
	for i in 13:           # le long du mur ouest
		r.append([["#c_machine", "#c_machine_bleue", "#c_machine_verte"][i % 3], -18.9, -11.0 + i * 1.45, PI / 2, 0.0])
	for i in 9:            # deux rangées dos à dos
		r.append([["#c_machine_verte", "#c_machine", "#c_machine_bleue"][i % 3], -14.6, -9.0 + i * 1.45, -PI / 2, 0.0])
		r.append(["#c_video_poker" if i > 3 else ["#c_machine_bleue", "#c_machine_verte"][i % 2], -13.6, -9.0 + i * 1.45, PI / 2, 0.0])
	for o: Array in [["#c_roulette", -7.2, 4.6], ["#c_roulette", -7.2, -1.2], ["#c_craps", -7.2, -7.2], ["#c_roue", 0.0, -11.7], ["#c_sic_bo", 0.0, -5.4], ["#c_blackjack", 6.0, 5.4], ["#c_blackjack", 10.4, 5.4], ["#c_bataille", 5.6, 0.8], ["#c_poker", 10.6, 0.2],
		["#c_baccara", 7.4, -4.6], ["#c_course", 11.2, -10.0], ["#c_keno", -8.6, -12.0], ["#c_statue", 0.0, 1.6], ["#c_palmier", -3.8, 11.6], ["#c_palmier", 3.8, 11.6], ["#c_palmier", 18.8, 9.0], ["#c_palmier", -4.2, -11.8], ["#c_palmier", 4.2, -11.8]]:
		r.append([o[0], o[1], o[2], 0.0, 0.0])
	r.append(["#c_caisse", 10.5, 11.9, PI, 0.0])
	r.append(["#c_canape", -8.0, 12.0, PI, 0.0])
	r.append(["#c_canape", -12.0, 12.0, PI, 0.0])
	r.append(["#c_bar", 18.4, 0.0, -PI / 2, 0.0])
	for i in 4:
		r.append(["#c_tabouret", 16.6, -2.6 + i * 1.75, -PI / 2, 0.0])
	for x in [-2.6, 2.6]:
		r.append(["#c_cordon", x, 8.6, PI / 2, 0.0])
	for x in [-12.0, 0.0, 12.0]:
		for z in [-6.0, 5.0]:
			r.append(["#c_lustre", x, z, 0.0, HAUTS["#c_lustre"]])
	return r


# ============================================================ Pose

static func installer(n: Node3D, nom: String, ech: float, muet: bool) -> void:
	var p := Pieces.obtenir(nom)
	if not p["boites"].is_empty():
		var corps := StaticBody3D.new()
		corps.collision_layer = 1
		corps.collision_mask = 0
		n.add_child(corps)
		for b: Array in p["boites"]:
			var c := CollisionShape3D.new()
			var f := BoxShape3D.new()
			f.size = b[0] * ech
			c.shape = f
			c.transform = Transform3D(b[1].basis, b[1].origin * ech)
			corps.add_child(c)
	if muet:
		return
	var tout := Node3D.new()
	n.add_child(tout)
	tout.scale = Vector3.ONE * ech
	var mi := MeshInstance3D.new()
	mi.mesh = p["maille"]
	if not nom in ["#c_salle", "#c_enseigne", "#c_neon_palmier"]:
		mi.visibility_range_end = 60.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if JEU.has(nom) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tout.add_child(mi)
	if LUEURS_C.has(nom):
		var l: Array = LUEURS_C[nom]
		var o := lueur(l[0], l[1] * ech, l[2] * ech, l[3])
		o.distance_fade_begin = 45.0
		n.add_child(o)
	match nom:
		"#c_salle":
			_neon(tout, NOM, Vector3(0, 9.0, 13.15), 0.030, Color(1.0, 0.80, 0.25))
			_neon(tout, "CASINO", Vector3(0, 5.75, 17.12), 0.013, Color(1.0, 0.30, 0.45))
			for x in [-14.0, 0.0, 14.0]:
				n.add_child(lueur(Color(1.0, 0.45, 0.5) if x == 0.0 else Color(0.5, 0.45, 1.0), 16.0 * ech, Vector3(x, 5.0, 17.5) * ech, 2.4))
		"#c_enseigne": _neon(tout, "CASINO", Vector3(0, 3.6, 0.17), 0.010, Color(1.0, 0.82, 0.30))
		"#c_keno": _neon(tout, "KENO", Vector3(0, 2.95, -0.98), 0.003, Color(0.5, 0.85, 1.0))
		"#c_caisse": _neon(tout, "CAISSE", Vector3(0, 2.62, 0.08), 0.003, Color(1.0, 0.82, 0.35))
		"#c_bar": _neon(tout, "BAR", Vector3(0, 2.9, -1.12), 0.004, Color(1.0, 0.4, 0.75))
		"#c_course":
			for i in 6:
				var b := CorpsBlob.new()
				tout.add_child(b)
				b.construire(CorpsBlob.COULEURS.keys()[i], 1 + i % 2, i % 3)
				b.scale = Vector3.ONE * 0.36
				b.position = Vector3(-3.0, 0.78, -0.88 + i * 0.35)
				b.rotation.y = PI / 2
	if GENS.has(nom) and not GENS[nom].is_empty():
		var g := Gens.new()
		g.places = GENS[nom]
		tout.add_child(g)


static func _neon(n: Node3D, texte: String, p: Vector3, taille: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = texte
	l.font = Style.police(700, true)
	l.font_size = 96
	l.pixel_size = taille
	l.modulate = c
	l.outline_size = 18
	l.outline_modulate = c.darkened(0.72)
	l.double_sided = false
	l.position = p
	n.add_child(l)


## Croupiers et clients. Ils n'existent que lorsqu'on est assez près pour les voir : de loin, ils ne coûtent rien.
class Gens extends Node3D:
	const PRES := 32.0
	var places := []
	var _t := randf()

	func _process(delta: float) -> void:
		_t -= delta
		if _t > 0.0:
			return
		_t = 0.6
		var cam := get_viewport().get_camera_3d()
		var d := cam.global_position.distance_to(global_position) if cam else INF
		if d < PRES and get_child_count() == 0:
			for i in places.size():
				_un(places[i], hash(global_position.snappedf(0.5)) + i * 77)
		elif d > PRES + 10.0 and get_child_count() > 0:
			for c in get_children():
				c.queue_free()

	func _un(q: Array, graine: int) -> void:
		var s := Modeles.scene(Apparence.MODELE)
		add_child(s)
		s.scale *= 1.74 / maxf(Modeles.boite(s).size.y, 0.01)
		s.position = Vector3(q[0], 0, q[1])
		s.rotation.y = q[2]
		var a := Apparence.hasard(absi(graine))
		a["sac"] = 0
		if q[3]:                 # la tenue de la maison
			a.merge({"haut": 1, "c_haut": 5, "bas": 0, "c_bas": 0, "chaussures": 0, "c_chaussures": 0, "gants": 0}, true)
			if a["coiffure"] == 7:
				a["coiffure"] = 2
		Apparence.habiller(s, a)
		var anim: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
		if anim:
			anim.get_animation("Idle_Neutral").loop_mode = Animation.LOOP_LINEAR
			anim.play("Idle_Neutral", -1, randf_range(0.8, 1.15))
			anim.advance(randf() * 2.0)


# ============================================================ Formes

func _jetons(p: Vector3, n: int, i: int) -> void:
	_cy(0.022, 0.007 * n, p + Vector3(0, 0.0035 * n, 0), JETONS[i % 5], Vector3.ZERO, -1.0, 10)


func _carte(p: Vector3, rot := 0.0, dos := false) -> void:
	_boite(Vector3(0.09, 0.004, 0.13), p, VELOURS if dos else CARTE, Vector3(0, rot, 0))


## Table de jeu : plateau de feutre bordé de bois et de cuir sur un pied central.
func _table(l: float, p: float, feutre := FEUTRE, h := 0.86) -> void:
	_boite(Vector3(l * 0.62, h - 0.12, p * 0.5), Vector3(0, (h - 0.12) / 2, 0), ACAJOU)
	_boite(Vector3(l * 0.66, 0.05, p * 0.56), Vector3(0, 0.03, 0), OR)
	_boite(Vector3(l, 0.12, p), Vector3(0, h - 0.07, 0), ACAJOU)
	_boite(Vector3(l - 0.2, 0.02, p - 0.2), Vector3(0, h - 0.003, 0), feutre)
	for s in [-1, 1]:
		_boite(Vector3(l, 0.05, 0.1), Vector3(0, h + 0.005, s * (p / 2 - 0.05)), NOIR)
		_boite(Vector3(0.1, 0.05, p), Vector3(s * (l / 2 - 0.05), h + 0.005, 0), NOIR)
	_solide(Vector3(l, h, p), Vector3(0, h / 2, 0))


## Table en demi-lune : le croupier derrière le côté droit, les joueurs autour de l'arrondi.
func _demi_lune(r: float, feutre := FEUTRE, h := 0.86) -> void:
	_boite(Vector3(r * 1.1, h - 0.1, r * 0.5), Vector3(0, (h - 0.1) / 2, -0.05), ACAJOU)
	for q: Array in [[r, 0.10, h - 0.05, ACAJOU], [r - 0.02, 0.03, h + 0.005, NOIR], [r - 0.12, 0.03, h + 0.012, feutre]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y1: float = q[2] + q[1] / 2
		var y0: float = q[2] - q[1] / 2
		for i in 18:
			var a := Vector3(-cos(i * PI / 18) * q[0], 0, sin(i * PI / 18) * q[0] * 0.95 - 0.4)
			var b := Vector3(-cos((i + 1) * PI / 18) * q[0], 0, sin((i + 1) * PI / 18) * q[0] * 0.95 - 0.4)
			var m := Vector3(0, 0, -0.4)
			for v: Vector3 in [m + Vector3.UP * y1, b + Vector3.UP * y1, a + Vector3.UP * y1, m + Vector3.UP * y0, a + Vector3.UP * y0, b + Vector3.UP * y0,
				a + Vector3.UP * y0, a + Vector3.UP * y1, b + Vector3.UP * y1, a + Vector3.UP * y0, b + Vector3.UP * y1, b + Vector3.UP * y0]:
				st.set_uv(Vector2.ZERO)
				st.add_vertex(v)
		st.generate_normals()
		var am := st.commit()
		if not _st.has(q[3]):
			_st[q[3]] = SurfaceTool.new()
			_st[q[3]].begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[q[3]].append_from(am, 0, Transform3D.IDENTITY)
	_boite(Vector3(r * 2, 0.10, 0.03), Vector3(0, h - 0.05, -0.41), ACAJOU)
	_solide(Vector3(r * 2, h, r * 0.8), Vector3(0, h / 2, 0))


func _etoile(p: Vector3, r: float, c: Color) -> void:
	for i in 3:
		_boite(Vector3(r * 2, r * 0.3, 0.03), p, c, Vector3(0, 0, i * PI / 3))


func _blob(p: Vector3, e: float, c: Color) -> void:
	_bo(0.42 * e, p + Vector3(0, 0.5, 0) * e, c, Vector3(0.75, 1.1, 0.7))
	for x in [-1, 1]:
		_bo(0.095 * e, p + Vector3(x * 0.11, 0.70, 0.25) * e, CARTE)
		_bo(0.045 * e, p + Vector3(x * 0.11, 0.70, 0.33) * e, NOIR)
		_bo(0.09 * e, p + Vector3(x * 0.14, 0.05, 0.05) * e, c, Vector3(1, 0.7, 1.4))
		_barre(p + Vector3(x * 0.28, 0.52, 0) * e, p + Vector3(x * 0.44, 0.86, 0.05) * e, 0.045 * e, c)
		_bo(0.07 * e, p + Vector3(x * 0.45, 0.90, 0.05) * e, c)
		_barre(p + Vector3(x * 0.08, 0.92, 0) * e, p + Vector3(x * 0.15, 1.12, 0) * e, 0.015 * e, c)
		_bo(0.045 * e, p + Vector3(x * 0.155, 1.14, 0) * e, c)
	_bo(0.07 * e, p + Vector3(0, 0.50, 0.29) * e, NOIR, Vector3(1.2, 0.8, 0.4))


func _construire(type: String) -> void:
	match type:
		"#c_machine", "#c_machine_bleue", "#c_machine_verte":
			var c: Color = {"#c_machine": Color(0.50, 0.05, 0.07), "#c_machine_bleue": Color(0.06, 0.13, 0.42), "#c_machine_verte": Color(0.04, 0.30, 0.17)}[type]
			_boite(Vector3(0.78, 0.80, 0.62), Vector3(0, 0.40, 0), c)
			_boite(Vector3(0.78, 0.08, 0.80), Vector3(0, 0.82, 0.08), OR)
			_boite(Vector3(0.78, 0.86, 0.50), Vector3(0, 1.28, -0.06), c)
			_boite(Vector3(0.66, 0.40, 0.02), Vector3(0, 1.26, 0.195), NOIR)
			for i in 3:
				var x := (i - 1) * 0.20
				_boite(Vector3(0.18, 0.32, 0.02), Vector3(x, 1.26, 0.205), _vif(Color(0.93, 0.90, 0.80), 0.5))
				if i == 1:
					_bo(0.055, Vector3(x, 1.26, 0.215), Color(0.40, 0.27, 0.53), Vector3(1, 1.2, 0.3))
				else:
					_boite(Vector3(0.10, 0.03, 0.02), Vector3(x, 1.31, 0.215), ROUGE)
					_boite(Vector3(0.03, 0.10, 0.02), Vector3(x + 0.015, 1.25, 0.215), ROUGE, Vector3(0, 0, -0.35))
			_boite(Vector3(0.70, 0.20, 0.03), Vector3(0, 1.58, 0.20), _vif(Color(1.0, 0.72, 0.20), 1.4))
			_cy(0.39, 0.42, Vector3(0, 1.71, -0.06), c, Vector3(PI / 2, 0, 0), -1.0, 20)
			_cy(0.30, 0.44, Vector3(0, 1.74, -0.06), _vif({"#c_machine": Color(1.0, 0.25, 0.30), "#c_machine_bleue": Color(0.30, 0.55, 1.0), "#c_machine_verte": Color(0.30, 1.0, 0.50)}[type], 1.6), Vector3(PI / 2, 0, 0), -1.0, 20)
			for i in 3:
				_cy(0.032, 0.03, Vector3(-0.2 + i * 0.13, 0.875, 0.32), _vif([Color(1, 0.3, 0.2), Color(1, 0.8, 0.2), Color(0.3, 1, 0.4)][i], 1.2))
			_boite(Vector3(0.44, 0.10, 0.10), Vector3(0, 0.55, 0.35), OR)
			_barre(Vector3(0.42, 0.95, 0.0), Vector3(0.46, 1.40, 0.08), 0.02, INOX)
			_bo(0.05, Vector3(0.46, 1.43, 0.085), ROUGE)
			_solide(Vector3(0.85, 2.0, 0.75), Vector3(0, 1.0, 0))
		"#c_video_poker":
			_boite(Vector3(0.74, 0.85, 0.60), Vector3(0, 0.425, 0), NUIT)
			_boite(Vector3(0.74, 0.10, 0.75), Vector3(0, 0.88, 0.05), OR)
			_boite(Vector3(0.74, 0.80, 0.30), Vector3(0, 1.30, -0.12), NUIT, Vector3(-0.15, 0, 0))
			_boite(Vector3(0.64, 0.56, 0.02), Vector3(0, 1.31, 0.05), _vif(Color(0.05, 0.12, 0.50), 1.0), Vector3(-0.15, 0, 0))
			for i in 5:
				_boite(Vector3(0.10, 0.16, 0.02), Vector3(-0.24 + i * 0.12, 1.24, 0.065), _vif(Color(0.93, 0.90, 0.80), 0.5), Vector3(-0.15, 0, 0))
				_boite(Vector3(0.09, 0.03, 0.05), Vector3(-0.24 + i * 0.12, 0.945, 0.28), _vif(Color(1, 0.8, 0.2), 0.8))
			_boite(Vector3(0.74, 0.18, 0.34), Vector3(0, 1.75, -0.18), _vif(Color(1.0, 0.25, 0.55), 1.3))
			_solide(Vector3(0.78, 1.8, 0.75), Vector3(0, 0.9, 0))
		"#c_roulette":
			_table(3.6, 1.6)
			var y := 0.875
			_cy(0.52, 0.10, Vector3(-1.15, y + 0.04, 0), ACAJOU, Vector3.ZERO, 0.56, 32)
			for i in 37:
				var a := i * TAU / 37
				_boite(Vector3(0.068, 0.02, 0.12), Vector3(-1.15 + sin(a) * 0.40, y + 0.09, cos(a) * 0.40), Color(0.05, 0.42, 0.16) if i == 0 else ROUGE if i % 2 else NOIR, Vector3(0, a, 0))
			_cy(0.33, 0.03, Vector3(-1.15, y + 0.09, 0), OR, Vector3.ZERO, 0.10, 24)
			_cy(0.03, 0.14, Vector3(-1.15, y + 0.17, 0), OR)
			_bo(0.018, Vector3(-0.78, y + 0.115, 0.05), CARTE)
			for c in 12:
				for l in 3:
					_boite(Vector3(0.148, 0.004, 0.19), Vector3(-0.32 + c * 0.155, y + 0.008, -0.38 + l * 0.2), ROUGE if (c + l) % 2 else NOIR)
			for l in 3:
				_boite(Vector3(0.60, 0.004, 0.13), Vector3(-0.09 + l * 0.62, y + 0.008, 0.20), Color(0.08, 0.36, 0.20))
			for i in 9:
				_jetons(Vector3(-0.2 + (i * 0.37) - int(i / 5) * 1.7, y + 0.01, -0.35 + (i * 0.23) - int(i / 4) * 0.75), 2 + i % 5, i)
		"#c_blackjack", "#c_bataille":
			_demi_lune(1.25 if type == "#c_blackjack" else 1.0, FEUTRE if type == "#c_blackjack" else Color(0.07, 0.13, 0.36))
			var y := 0.895
			for i in 5 if type == "#c_blackjack" else 3:
				var a := lerpf(-1.0, 1.0, i / (4.0 if type == "#c_blackjack" else 2.0))
				var q := Vector3(sin(a) * 0.85, y, cos(a) * 0.75 - 0.35)
				_carte(q, a)
				if type == "#c_blackjack":
					_carte(q + Vector3(0.05, 0.004, 0.03), a + 0.1)
				_jetons(q + Vector3(sin(a), 0, cos(a)) * 0.17, 2 + i, i)
			_carte(Vector3(-0.08, y, -0.12))
			_carte(Vector3(0.06, y, -0.12), 0.0, true)
			_boite(Vector3(0.14, 0.12, 0.24), Vector3(0.62, y + 0.06, -0.2), NOIR, Vector3(0, -0.4, 0))
			for i in 6:
				_jetons(Vector3(-0.72 + i * 0.05, y, -0.25), 9, i)
		"#c_poker", "#c_baccara":
			var poker := type == "#c_poker"
			var y := 0.89
			for q: Array in [[1.6, 0.10, 0.80, ACAJOU], [1.58, 0.06, 0.86, NOIR], [1.42, 0.05, 0.875, Color(0.36, 0.05, 0.07) if poker else FEUTRE]]:
				var m := CylinderMesh.new()
				m.top_radius = q[0]
				m.bottom_radius = q[0]
				m.height = q[1]
				m.radial_segments = 32
				_ajout(m, Transform3D(Basis.from_scale(Vector3(1, 1, 0.56)), Vector3(0, q[2], 0)), q[3])
			_cy(0.35, 0.75, Vector3(0, 0.375, 0), ACAJOU, Vector3.ZERO, 0.22)
			_solide(Vector3(2.9, 0.88, 1.5), Vector3(0, 0.44, 0))
			for i in 5 if poker else 4:
				_carte(Vector3(-0.24 + i * 0.12 + (0.0 if poker or i < 2 else 0.25), y + 0.01, 0.0), 0.0, poker and i == 4)
			for q: Vector3 in [Vector3(-1.05, 0, 0), Vector3(1.05, 0, 0), Vector3(0.75, 0, -0.42), Vector3(0, 0, 0.5)]:
				_carte(q + Vector3(0, y + 0.01, 0), 0.2, true)
				_carte(q + Vector3(0.05, y + 0.014, 0.02), -0.1, true)
				for i in 3:
					_jetons(q * 0.8 + Vector3(i * 0.05 - 0.2, y + 0.01, 0.1), 3 + i * 2, i + int(q.x * 3) + 5)
			for i in 7:
				_jetons(Vector3(sin(i * 2.4) * 0.09, y + 0.01, 0.22 + cos(i * 2.4) * 0.07), 2 + i % 3, i)
		"#c_craps":
			_table(3.8, 1.6)
			for s in [-1, 1]:
				_boite(Vector3(3.8, 0.24, 0.08), Vector3(0, 0.99, s * 0.76), ACAJOU)
				_boite(Vector3(0.08, 0.24, 1.6), Vector3(s * 1.86, 0.99, 0), ACAJOU)
			_boite(Vector3(3.0, 0.004, 0.16), Vector3(0, 0.878, 0.52), CARTE)
			_boite(Vector3(2.96, 0.006, 0.12), Vector3(0, 0.878, 0.52), FEUTRE)
			for i in 6:
				_boite(Vector3(0.28, 0.004, 0.28), Vector3(-0.8 + i * 0.32, 0.878, -0.40), Color(0.62, 0.45, 0.12))
			for i in 2:
				_boite(Vector3.ONE * 0.06, Vector3(0.9 + i * 0.13, 0.91, 0.05 - i * 0.1), ROUGE, Vector3(0, 0.6 + i, 0))
				for k in 3:
					_bo(0.007, Vector3(0.9 + i * 0.13 + (k - 1) * 0.015, 0.94, 0.05 - i * 0.1 + (k - 1) * 0.015), CARTE)
			for i in 7:
				_jetons(Vector3(-1.2 + i * 0.33, 0.878, 0.50 - 0.9 * float(i % 2)), 2 + i % 4, i)
		"#c_sic_bo":
			_table(2.4, 1.3, Color(0.36, 0.05, 0.07))
			for i in 6:
				for k in 2:
					_boite(Vector3(0.30, 0.004, 0.26), Vector3(-0.84 + i * 0.335, 0.878, 0.02 + k * 0.32), Color(0.62, 0.45, 0.12) if (i + k) % 2 else NOIR)
			_cy(0.22, 0.05, Vector3(0, 0.90, -0.36), OR)
			for i in 3:
				_boite(Vector3.ONE * 0.065, Vector3(-0.08 + i * 0.08, 0.955, -0.36 + 0.05 * (i % 2)), CARTE, Vector3(0, i, 0))
			_bo(0.20, Vector3(0, 0.95, -0.36), VITRE)
			_bo(0.025, Vector3(0, 1.17, -0.36), OR)
			for i in 5:
				_jetons(Vector3(-0.8 + i * 0.36, 0.88, 0.1 + 0.3 * (i % 2)), 2 + i % 4, i)
		"#c_roue":
			_boite(Vector3(2.6, 0.20, 1.1), Vector3(0, 0.10, 0), ACAJOU)
			_boite(Vector3(2.62, 0.04, 1.12), Vector3(0, 0.21, 0), OR)
			for x in [-0.3, 0.3]:
				_barre(Vector3(x * 2.2, 0.2, -0.30), Vector3(x * 0.3, 2.0, -0.18), 0.06, ACAJOU)
			_cy(1.36, 0.10, Vector3(0, 2.0, 0), OR, Vector3(PI / 2, 0, 0), -1.0, 54)
			var cases := PartieCasino.cases_roue()
			for i in 54:
				var a := i * TAU / 54
				var c: Color = {"1": Color(0.75, 0.62, 0.20), "2": Color(0.10, 0.28, 0.66), "5": Color(0.42, 0.14, 0.52), "10": Color(0.08, 0.45, 0.18), "20": Color(0.80, 0.35, 0.08), "etoile": Color(0.90, 0.90, 0.86), "blob": Color(0.72, 0.08, 0.08)}[cases[i]]
				_boite(Vector3(0.138, 0.62, 0.03), Vector3(sin(a) * 0.96, 2.0 + cos(a) * 0.96, 0.05), c, Vector3(0, 0, -a))
				_cy(0.012, 0.05, Vector3(sin(a + 0.058) * 1.30, 2.0 + cos(a + 0.058) * 1.30, 0.075), INOX, Vector3(PI / 2, 0, 0), -1.0, 6)
			_cy(0.66, 0.05, Vector3(0, 2.0, 0.055), NUIT, Vector3(PI / 2, 0, 0), -1.0, 32)
			_etoile(Vector3(0, 2.0, 0.09), 0.38, _vif(Color(1.0, 0.75, 0.2), 0.8))
			for i in 24:
				var a := i * TAU / 24
				_bo(0.035, Vector3(sin(a) * 1.40, 2.0 + cos(a) * 1.40, 0.02), _vif(Color(1.0, 0.85, 0.5), 2.0))
			_boite(Vector3(0.10, 0.26, 0.04), Vector3(0, 3.42, 0.12), ROUGE)
			_solide(Vector3(2.7, 3.3, 0.7), Vector3(0, 1.65, -0.05))
		"#c_keno":
			_boite(Vector3(2.4, 1.0, 0.6), Vector3(0, 0.5, 0), ACAJOU)
			_boite(Vector3(2.5, 0.06, 0.7), Vector3(0, 1.02, 0), OR)
			_boite(Vector3(2.6, 1.5, 0.10), Vector3(0, 2.05, -1.10), NOIR)
			for i in 40:
				_boite(Vector3(0.21, 0.24, 0.02), Vector3(-1.08 + (i % 10) * 0.24, 2.42 - (i / 10) * 0.28, -1.045), _vif(Color(1.0, 0.75, 0.2), 1.6) if i in [3, 8, 14, 17, 22, 25, 31, 36, 38, 11] else _vif(Color(0.05, 0.16, 0.42), 0.6))
			for x in [-1.2, 1.2]:
				_barre(Vector3(x, 0, -1.10), Vector3(x, 1.4, -1.10), 0.05, NOIR)
			_cy(0.20, 0.05, Vector3(0.8, 1.07, 0), OR)
			_bo(0.20, Vector3(0.8, 1.27, 0), VITRE)
			for i in 9:
				_bo(0.035, Vector3(0.8 + sin(i * 2.4) * 0.10, 1.14 + (i % 3) * 0.05, cos(i * 2.4) * 0.10), JETONS[i % 5])
			_solide(Vector3(2.5, 1.05, 0.7), Vector3(0, 0.52, 0))
			_solide(Vector3(2.6, 2.8, 0.12), Vector3(0, 1.4, -1.10))
		"#c_course":
			_boite(Vector3(7.0, 0.70, 2.3), Vector3(0, 0.35, 0), ACAJOU)
			_boite(Vector3(7.1, 0.06, 2.4), Vector3(0, 0.71, 0), OR)
			for i in 6:
				_boite(Vector3(6.8, 0.03, 0.33), Vector3(0, 0.75, -0.88 + i * 0.35), Color(0.45, 0.24, 0.12) if i % 2 else Color(0.54, 0.31, 0.16))
			for i in 7:
				_boite(Vector3(6.8, 0.05, 0.02), Vector3(0, 0.77, -1.05 + i * 0.35), CARTE)
			for i in 12:
				_boite(Vector3(0.10, 0.034, 0.17), Vector3(2.95 + 0.1 * (i % 2), 0.752, -0.97 + i * 0.175), CARTE)
				_boite(Vector3(0.10, 0.033, 0.17), Vector3(3.05 - 0.1 * (i % 2), 0.752, -0.97 + i * 0.175), NOIR)
			for z in [-1.15, 1.15]:
				_barre(Vector3(3.0, 0.7, z), Vector3(3.0, 2.3, z), 0.05, OR)
			_boite(Vector3(0.12, 0.40, 2.4), Vector3(3.0, 2.2, 0), _vif(Color(1.0, 0.30, 0.45), 1.2))
			_solide(Vector3(7.1, 0.8, 2.4), Vector3(0, 0.4, 0))
		"#c_bar":
			_boite(Vector3(8.0, 1.05, 0.6), Vector3(0, 0.525, 0), ACAJOU)
			_boite(Vector3(8.2, 0.06, 0.8), Vector3(0, 1.08, 0.02), NOIR)
			_boite(Vector3(8.0, 0.04, 0.02), Vector3(0, 0.95, 0.31), _vif(Color(1.0, 0.35, 0.7), 1.8))
			_boite(Vector3(8.0, 0.04, 0.02), Vector3(0, 0.12, 0.31), OR)
			_boite(Vector3(8.0, 2.4, 0.14), Vector3(0, 1.2, -1.22), ACAJOU)
			for k in 3:
				_boite(Vector3(7.6, 0.03, 0.26), Vector3(0, 1.15 + k * 0.45, -1.05), OR)
				for i in 24:
					var c: Color = [Color(0.25, 0.45, 0.20), Color(0.55, 0.28, 0.08), Color(0.70, 0.66, 0.55), Color(0.50, 0.08, 0.12), Color(0.12, 0.25, 0.42)][(i * 7 + k * 3) % 5]
					_cy(0.04, 0.22, Vector3(-3.6 + i * 0.31, 1.28 + k * 0.45, -1.05), c, Vector3.ZERO, -1.0, 8)
					_cy(0.015, 0.10, Vector3(-3.6 + i * 0.31, 1.43 + k * 0.45, -1.05), c, Vector3.ZERO, -1.0, 6)
			for i in 6:
				_cy(0.035, 0.11, Vector3(-2.9 + i * 1.1, 1.165, 0.15), VITRE)
			_solide(Vector3(8.2, 1.1, 0.7), Vector3(0, 0.55, 0))
			_solide(Vector3(8.0, 2.4, 0.3), Vector3(0, 1.2, -1.15))
		"#c_caisse":
			_boite(Vector3(4.0, 1.05, 0.4), Vector3(0, 0.525, 0), ACAJOU)
			_boite(Vector3(4.1, 0.06, 0.6), Vector3(0, 1.08, 0), OR)
			_boite(Vector3(4.0, 0.42, 0.12), Vector3(0, 2.62, 0), ACAJOU)
			for i in 27:
				if absi(i - 13) > 2:
					_cy(0.014, 1.32, Vector3(-1.95 + i * 0.15, 1.75, 0), OR, Vector3.ZERO, -1.0, 6)
			_boite(Vector3(4.0, 0.04, 0.04), Vector3(0, 1.75, 0), OR)
			for x in [-2.0, 2.0]:
				_boite(Vector3(0.14, 2.85, 0.42), Vector3(x, 1.42, 0), ACAJOU)
			for i in 6:
				_jetons(Vector3(0.6 + i * 0.07, 1.11, 0.05), 12 - i, i)
			_solide(Vector3(4.1, 2.8, 0.5), Vector3(0, 1.4, 0))
		"#c_tabouret":
			_cy(0.20, 0.03, Vector3(0, 0.015, 0), OR)
			_cy(0.03, 0.70, Vector3(0, 0.37, 0), INOX)
			_cy(0.19, 0.09, Vector3(0, 0.76, 0), VELOURS)
			_solide(Vector3(0.32, 0.8, 0.32), Vector3(0, 0.4, 0))
		"#c_canape":
			_boite(Vector3(2.2, 0.32, 0.85), Vector3(0, 0.28, 0), VELOURS)
			_boite(Vector3(2.2, 0.60, 0.22), Vector3(0, 0.70, -0.34), VELOURS, Vector3(-0.12, 0, 0))
			for x in [-1.05, 1.05]:
				_cy(0.13, 0.85, Vector3(x, 0.55, 0), VELOURS.lightened(0.06), Vector3(PI / 2, 0, 0))
				_boite(Vector3(0.2, 0.42, 0.8), Vector3(x, 0.32, 0), VELOURS)
			for i in 5:
				_bo(0.022, Vector3(-0.8 + i * 0.4, 0.78, -0.21), OR)
			_pieds(2.2, 0.85, 0.12, OR)
			_solide(Vector3(2.3, 0.45, 0.85), Vector3(0, 0.22, 0))
			_solide(Vector3(2.3, 1.0, 0.25), Vector3(0, 0.5, -0.33))
		"#c_lustre":
			_barre(Vector3(0, 1.7, 0), Vector3(0, 0, 0), 0.02, OR)
			for k in 2:
				var r := 0.9 - k * 0.4
				for i in 12 - k * 4:
					var a := i * TAU / (12 - k * 4)
					var b := (i + 1) * TAU / (12 - k * 4)
					_barre(Vector3(sin(a) * r, k * 0.45, cos(a) * r), Vector3(sin(b) * r, k * 0.45, cos(b) * r), 0.025, OR)
					_bo(0.07, Vector3(sin(a) * r, k * 0.45 + 0.12, cos(a) * r), _vif(Color(1.0, 0.86, 0.60), 2.6))
					_bo(0.03, Vector3(sin(a) * r, k * 0.45 - 0.12, cos(a) * r), VITRE, Vector3(1, 2.4, 1))
					if i % 3 == 0:
						_barre(Vector3(sin(a) * r, k * 0.45, cos(a) * r), Vector3(0, k * 0.45 + 0.5, 0), 0.012, OR)
		"#c_cordon":
			for x in [-1.0, 1.0]:
				_cy(0.16, 0.03, Vector3(x, 0.015, 0), OR)
				_cy(0.025, 0.95, Vector3(x, 0.48, 0), OR)
				_bo(0.05, Vector3(x, 0.98, 0), OR)
			for i in 8:
				var f := func(t: float) -> Vector3: return Vector3(lerpf(-1.0, 1.0, t), 0.88 - 0.28 * (1.0 - pow(2.0 * t - 1.0, 2.0)), 0)
				_barre(f.call(i / 8.0), f.call((i + 1) / 8.0), 0.03, VELOURS)
			_solide(Vector3(2.1, 0.95, 0.15), Vector3(0, 0.47, 0))
		"#c_palmier":
			_cy(0.26, 0.5, Vector3(0, 0.25, 0), OR, Vector3.ZERO, 0.34)
			_cy(0.31, 0.02, Vector3(0, 0.49, 0), Color(0.16, 0.10, 0.06))
			for i in 7:
				_cy(0.075, 0.24, Vector3(0.03 * sin(i), 0.60 + i * 0.21, 0), Color(0.34, 0.23, 0.13), Vector3.ZERO, 0.09, 8)
			for i in 9:
				var a := i * TAU / 9
				var d := Vector3(sin(a), 0, cos(a))
				for k in 4:
					_boite(Vector3(0.17 - k * 0.03, 0.02, 0.36), Vector3(0, 2.08 + [0.10, 0.17, 0.10, -0.08][k], 0) + d * (0.17 + k * 0.31), Color(0.10, 0.32, 0.12) if i % 2 else Color(0.13, 0.38, 0.14), Vector3([-0.45, 0.0, 0.40, 0.75][k], a, 0))
			_solide(Vector3(0.6, 2.0, 0.6), Vector3(0, 1.0, 0))
		"#c_statue":
			_cy(1.5, 0.35, Vector3(0, 0.175, 0), NUIT, Vector3.ZERO, 1.4, 24)
			_cy(1.42, 0.05, Vector3(0, 0.37, 0), OR, Vector3.ZERO, -1.0, 24)
			_cy(0.8, 0.6, Vector3(0, 0.65, 0), NUIT, Vector3.ZERO, 0.7, 24)
			for i in 30:
				_cy(0.09, 0.02, Vector3(sin(i * 2.4) * (0.85 + 0.015 * i), 0.40 + 0.01 * (i % 3), cos(i * 2.4) * (0.85 + 0.015 * i)), OR, Vector3(0.1 * (i % 4), i, 0), -1.0, 12)
			_blob(Vector3(0, 0.95, 0), 2.6, _vif(OR, 0.18))
			_solide(Vector3(2.5, 0.95, 2.5), Vector3(0, 0.47, 0))
			_solide(Vector3(1.6, 3.0, 1.6), Vector3(0, 2.3, 0))
		"#c_enseigne":
			for x in [-1.8, 1.8]:
				_cy(0.12, 3.2, Vector3(x, 1.6, 0), Color(0.22, 0.20, 0.20))
			_boite(Vector3(5.0, 1.7, 0.3), Vector3(0, 3.6, 0), NUIT)
			_ampoules(5.2, 1.9, Vector3(0, 3.6, 0.1), 0.36)
			_etoile(Vector3(0, 5.0, 0), 0.6, _vif(Color(1.0, 0.75, 0.25), 1.6))
			for x in [-1.8, 1.8]:
				_solide(Vector3(0.3, 3.2, 0.3), Vector3(x, 1.6, 0))
		"#c_neon_palmier":
			var c := _vif(Color(1.0, 0.45, 0.20), 2.0)
			for i in 6:
				_barre(Vector3(0.05 * i * i * 0.4, i * 0.6, 0), Vector3(0.05 * (i + 1) * (i + 1) * 0.4, (i + 1) * 0.6, 0), 0.05, c)
			var v := _vif(Color(0.25, 1.0, 0.50), 2.0)
			for i in 7:
				var a := lerpf(-1.9, 1.9, i / 6.0)
				var t := Vector3(0.72, 3.6, 0)
				var m := t + Vector3(sin(a) * 0.7, cos(a) * 0.5 + 0.35, 0)
				_barre(t, m, 0.04, v)
				_barre(m, m + Vector3(sin(a) * 0.6, cos(a) * 0.3 - 0.55, 0), 0.04, v)
			_boite(Vector3(0.9, 0.12, 0.5), Vector3(0, 0.06, 0), NUIT)
			_solide(Vector3(0.4, 3.0, 0.4), Vector3(0.1, 1.5, 0))


## Cadre d'ampoules autour d'une enseigne.
func _ampoules(l: float, h: float, p: Vector3, pas: float) -> void:
	var c := _vif(Color(1.0, 0.85, 0.50), 2.2)
	for i in roundi(l / pas) + 1:
		for s in [-1, 1]:
			_bo(0.05, p + Vector3(-l / 2 + i * l / roundi(l / pas), s * h / 2, 0), c)
	for i in range(1, roundi(h / pas)):
		for s in [-1, 1]:
			_bo(0.05, p + Vector3(s * l / 2, -h / 2 + i * h / roundi(h / pas), 0), c)


## Le bâtiment : une grande salle sans fenêtre, un auvent, une tour d'hôtel murée et le blob d'or tout en haut.
static func salle() -> Dictionary:
	var m := Maillage.new()
	var lx := SALLE.x / 2
	var lz := SALLE.z / 2
	var h := SALLE.y
	var mur := ["enduit", Color(0.52, 0.20, 0.22)]
	var dedans := ["enduit", Color(0.36, 0.10, 0.12)]
	var bois := ["bois", Color(0.42, 0.22, 0.14)]
	var or_ := ["metal", Color(0.86, 0.62, 0.22)]
	var nuit := ["enduit", Color(0.20, 0.18, 0.27)]
	var rose := ["braise", Color(1.0, 0.22, 0.42)]
	var bleu := ["braise", Color(0.25, 0.40, 1.0)]
	var chaud := ["braise", Color(1.0, 0.70, 0.35)]
	var sombre := ["uni", Color(0.07, 0.06, 0.09)]
	# Sol : moquette et allées
	m.boite(["tapis", Color(0.50, 0.10, 0.14)], Vector3(SALLE.x - 0.4, 0.10, SALLE.z - 0.4), Vector3(0, 0.0, 0), Vector3.ZERO, true)
	m.boite(["tapis", Color(0.62, 0.45, 0.18)], Vector3(4.4, 0.012, 17.0), Vector3(0, 0.052, 4.3))
	m.boite(["tapis", Color(0.24, 0.09, 0.28)], Vector3(3.9, 0.014, 17.0), Vector3(0, 0.054, 4.3))
	m.boite(["beton_sol", Color(0.60, 0.56, 0.52)], Vector3(18.0, 0.10, 5.0), Vector3(0, 0.0, lz + 2.3), Vector3.ZERO, true)
	# Murs : [taille, centre]
	var e := (SALLE.x - ENTREE) / 2
	var pans := [[Vector3(SALLE.x, h, 0.4), Vector3(0, h / 2, -lz + 0.2)], [Vector3(0.4, h, SALLE.z), Vector3(-lx + 0.2, h / 2, 0)], [Vector3(0.4, h, SALLE.z), Vector3(lx - 0.2, h / 2, 0)],
		[Vector3(e, h, 0.4), Vector3(-ENTREE / 2 - e / 2, h / 2, lz - 0.2)], [Vector3(e, h, 0.4), Vector3(ENTREE / 2 + e / 2, h / 2, lz - 0.2)], [Vector3(ENTREE, h - 3.4, 0.4), Vector3(0, h / 2 + 1.7, lz - 0.2)]]
	for i in pans.size():
		var t: Vector3 = pans[i][0]
		var c: Vector3 = pans[i][1]
		var rentre := Vector3(-signf(c.x) if t.x < 1.0 else 0.0, 0, -signf(c.z) if t.z < 1.0 else 0.0)
		m.boite(mur, t, c, Vector3.ZERO, true)
		var plat := Vector3(0.0 if t.x < 1.0 else t.x, 0, 0.0 if t.z < 1.0 else t.z)
		m.boite(dedans, plat + Vector3(0.02 if t.x < 1.0 else 0.0, t.y, 0.02 if t.z < 1.0 else 0.0), c + rentre * 0.21)
		if i < 5:
			m.boite(bois, plat + Vector3(0.06 if t.x < 1.0 else 0.0, 1.1, 0.06 if t.z < 1.0 else 0.0), Vector3(c.x, 0.55, c.z) + rentre * 0.23)
			m.boite(or_, plat + Vector3(0.09 if t.x < 1.0 else 0.0, 0.05, 0.09 if t.z < 1.0 else 0.0), Vector3(c.x, 1.12, c.z) + rentre * 0.24)
		m.boite(rose, plat + Vector3(0.06 if t.x < 1.0 else 0.0, 0.05, 0.06 if t.z < 1.0 else 0.0), Vector3(c.x, h - 0.75, c.z) + rentre * 0.25)
		m.boite(or_, plat + Vector3(0.5 if t.x < 1.0 else 0.1, 0.35, 0.5 if t.z < 1.0 else 0.1), Vector3(c.x, h + 0.55, c.z))
		if i != 5:
			m.boite(sombre, plat + Vector3(0.44 if t.x < 1.0 else 0.0, 0.7, 0.44 if t.z < 1.0 else 0.0), Vector3(c.x, 0.35, c.z))
	# Plafond et toit
	m.boite(["enduit", Color(0.16, 0.11, 0.15)], Vector3(SALLE.x - 0.1, 0.45, SALLE.z - 0.1), Vector3(0, h + 0.1, 0), Vector3.ZERO, true)
	for x in range(-18, 19, 6):
		m.boite(or_, Vector3(0.18, 0.16, SALLE.z - 0.8), Vector3(x + 0.0, h - 0.2, 0))
	for z in [-9.0, -3.0, 3.0, 9.0]:
		m.boite(bois, Vector3(SALLE.x - 0.8, 0.12, 0.22), Vector3(0, h - 0.18, z))
	# Piliers
	for x in [-11.2, 3.2, 14.6]:
		for z in [-8.6 if x > 14.0 else -8.4, 8.2]:
			m.cylindre(["enduit", Color(0.30, 0.09, 0.11)], 0.38, h, Vector3(x, 0, z), true, 14)
			for y in [0.05, h - 0.75]:
				m.cylindre(or_, 0.47, 0.35, Vector3(x, y, z), false, 14)
			m.cylindre(chaud, 0.40, 0.06, Vector3(x, 3.2, z), false, 14)
	# Entrée : cadre d'or et portes vitrées, ouvertes
	for s in [-1, 1]:
		m.boite(or_, Vector3(0.25, 3.5, 0.6), Vector3(s * (ENTREE / 2 + 0.05), 1.75, lz - 0.2), Vector3.ZERO, true)
		m.boite(["vitre", Color.WHITE], Vector3(0.05, 2.9, 1.5), Vector3(s * (ENTREE / 2 - 0.12), 1.5, lz + 0.8))
		m.boite(or_, Vector3(0.09, 0.12, 1.5), Vector3(s * (ENTREE / 2 - 0.12), 2.98, lz + 0.8))
	m.boite(or_, Vector3(ENTREE + 0.4, 0.25, 0.6), Vector3(0, 3.5, lz - 0.2))
	# Auvent
	m.boite(nuit, Vector3(18, 1.3, 4.2), Vector3(0, 5.75, lz + 2.0), Vector3.ZERO, true)
	m.boite(or_, Vector3(18.2, 0.12, 4.4), Vector3(0, 5.08, lz + 2.0))
	m.boite(or_, Vector3(18.2, 0.12, 4.4), Vector3(0, 6.42, lz + 2.0))
	for x in [-6.0, -2.0, 2.0, 6.0]:
		m.boite(chaud, Vector3(2.4, 0.04, 0.5), Vector3(x, 5.0, lz + 2.0))
	for x in [-8.3, -3.8, 3.8, 8.3]:
		m.cylindre(or_, 0.22, 5.0, Vector3(x, 0, lz + 3.7), true, 12)
	for s in [-1, 1]:
		m.boite(rose, Vector3(18.1, 0.07, 0.06), Vector3(0, 5.75 + s * 0.5, lz + 4.12))
		# Bandes de néon sur la façade
		for k in 5:
			m.boite([rose, bleu, chaud, bleu, rose][k], Vector3(0.12, h - 1.6, 0.08), Vector3(s * (10.4 + k * 2.0), h / 2 + 0.2, lz + 0.05))
		m.boite(bleu, Vector3(9.6, 0.10, 0.08), Vector3(s * 14.9, 6.2, lz + 0.06))
	# Fronton du nom
	m.boite(nuit, Vector3(22, 3.6, 0.8), Vector3(0, 8.9, lz - 0.3))
	for s in [-1, 1]:
		m.boite(rose, Vector3(22.2, 0.14, 0.9), Vector3(0, 8.9 + s * 1.85, lz - 0.3))
		m.boite(rose, Vector3(0.14, 3.7, 0.9), Vector3(s * 11.05, 8.9, lz - 0.3))
	# Tour, fermée
	var ty := h + 0.3
	m.boite(["enduit", Color(0.40, 0.17, 0.21)], Vector3(17, 15, 9), Vector3(0, ty + 7.5, -6.5), Vector3.ZERO, true)
	for y in 5:
		for x in 7:
			var allume := (x * 5 + y * 3) % 4 != 0
			m.boite(chaud if allume else sombre, Vector3(1.3, 1.5, 0.06), Vector3(-7.0 + x * 2.33, ty + 2.6 + y * 2.6, -1.98))
			m.boite(or_, Vector3(1.6, 0.1, 0.25), Vector3(-7.0 + x * 2.33, ty + 1.8 + y * 2.6, -1.9))
	for s in [-1, 1]:
		m.boite(bleu, Vector3(0.18, 15.0, 0.18), Vector3(s * 8.5, ty + 7.5, -2.0))
	m.boite(or_, Vector3(17.6, 0.5, 9.6), Vector3(0, ty + 15.2, -6.5))
	m.cylindre(nuit, 2.6, 1.2, Vector3(0, ty + 15.4, -6.5), false, 20)
	m.cylindre(rose, 2.66, 0.15, Vector3(0, ty + 16.0, -6.5), false, 20)
	var maille := m.finir()
	# Le blob d'or
	var b := MobilierCasino.new()
	b._blob(Vector3(0, ty + 16.6, -6.5), 7.0, b._vif(OR, 0.35))
	var d := b._finir()
	for i in d.get_surface_count():
		maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d.surface_get_arrays(i))
		maille.surface_set_material(maille.get_surface_count() - 1, d.surface_get_material(i))
	return {"maille": maille, "boites": m.boites}
