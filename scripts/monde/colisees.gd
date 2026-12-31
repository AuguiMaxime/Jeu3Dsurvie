class_name Colisees
extends Node3D
## Les arènes de gladiateurs : la grande de Sang-et-Sable et une plus petite près de chaque grande ville.
## Ici : la bâtisse, les grilles, le public et le comptoir du maître des jeux. Les défis eux-mêmes : voir Jeux.
## Leurs places viennent de Bourgs ; la piste est en plein air, au niveau du sol.

# piste : rayon du sable ; mur : hauteur de la fosse ; podium : fin de l'allée du premier rang ; haut : dernier gradin
const GRANDE := {"piste": 17.0, "dehors": 30.0, "cotes": 36, "mur": 3.0, "podium": 18.8, "gradins": 8, "pas": 1.2, "marche": 0.75, "foule": 340, "deux": true}
const PETITE := {"piste": 10.5, "dehors": 19.0, "cotes": 24, "mur": 2.6, "podium": 11.9, "gradins": 4, "pas": 1.35, "marche": 0.7, "foule": 120, "deux": false}
const LOIN := 170.0              # au-delà, une version unie de la bâtisse
const PUBLIC := 130.0            # d'où l'on voit le public
const PIERRE := ["beton", Color(0.80, 0.70, 0.54)]
const CLAIRE := ["beton", Color(0.90, 0.82, 0.67)]
const SOMBRE := ["beton", Color(0.10, 0.08, 0.07)]
const SABLE := ["terre_cuite", Color(0.93, 0.76, 0.50)]
const SANG := ["uni", Color(0.20, 0.055, 0.03)]
const ROUGE := ["tissu", Color(0.58, 0.09, 0.07)]
const OR := ["metal", Color(0.78, 0.58, 0.22)]
const FER := ["metal", Color(0.24, 0.24, 0.25)]
const BRAISE := ["braise", Color(1.0, 0.50, 0.14)]

var monde: Monde
var lieux := {}                  # id -> {pos, base, d (cotes), nom, noeud, grilles, public, ferveur, sud, nord}
var _baties := false
var _t := 0.0
var _en_cours := false
static var _gens: Array[ArrayMesh] = []


## Toutes les arènes de cette carte : [id, nom, position, rotation, grande].
static func de_la_carte(gen: Generateur) -> Array:
	var r := []
	for l: Dictionary in gen.lieux:
		if l["type"] == "arene" or (l["type"] == "ville" and l["id"] == "arene"):
			r.append([l["id"], l["nom"], l["pos"], l.get("rot", 0.0), l["type"] == "ville"])
	return r


func construire() -> void:
	for n in get_children():
		n.queue_free()
	lieux.clear()
	for x: Array in de_la_carte(monde.gen):
		_batir(x)


# ============================================================ Où est-on ?

## Un point de l'arène : angle depuis l'entrée (sud), distance au centre, hauteur.
func point(id: String, angle: float, r: float, h := 0.12) -> Vector3:
	var l: Dictionary = lieux[id]
	return l["pos"] + l["base"] * Vector3(sin(angle) * r, h, cos(angle) * r)


## L'arène dont la fosse contient ce point, ou "".
func fosse(p: Vector3, marge := 0.0) -> String:
	for id: String in lieux:
		var l: Dictionary = lieux[id]
		var q: Vector3 = p - l["pos"]
		if absf(q.y) < 9.0 and Vector2(q.x, q.z).length() < l["d"]["piste"] + marge:
			return id
	return ""


func proche(p: Vector3, marge := 14.0) -> String:
	for id: String in lieux:
		if Vector2(p.x - lieux[id]["pos"].x, p.z - lieux[id]["pos"].z).length() < lieux[id]["d"]["dehors"] + marge:
			return id
	return ""


func comptoir(id: String) -> Vector3:
	var d: Dictionary = lieux[id]["d"]
	return point(id, 5.2 / d["dehors"], d["dehors"] + 1.9, 0.0)


func cible(p: Vector3, dir: Vector3, _j: Joueur) -> Dictionary:
	var id := proche(p, 6.0)
	if id == "":
		return {}
	var v := (comptoir(id) - p) * Vector3(1, 0, 1)
	if v.length() < 3.6 and (v.length() < 1.4 or dir.angle_to(v) < 0.8):
		return {"genre": "jeux", "id": id, "texte": "Parler au maître des jeux"}
	return {}


# ============================================================ Grilles et public

## ouverte : la grille du sud laisse passer. ferveur : 0 un public clairsemé, 1 il est debout et hurle.
@rpc("authority", "call_local", "reliable")
func regler(id: String, ouverte: bool, ferveur: float) -> void:
	if not lieux.has(id):
		return
	var l: Dictionary = lieux[id]
	l["ouverte"] = ouverte
	l["ferveur"] = ferveur
	l["forme"].set_deferred("disabled", ouverte)
	if l["foule"]:
		for m: MultiMeshInstance3D in l["foule"].get_children():
			m.multimesh.visible_instance_count = int(m.multimesh.instance_count * (0.4 if ouverte else 1.0))


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	for l: Dictionary in lieux.values():
		if cam and l["pos"].distance_to(cam.global_position) > LOIN + 30.0:
			continue
		var g: Node3D = l["grille"]
		g.position.y = move_toward(g.position.y, l["d"]["mur"] - 0.55 if l["ouverte"] else 0.0, delta * 3.0)
		l["elan"] = lerpf(l["elan"], l["ferveur"], 1.0 - exp(-1.5 * delta))
		if l["foule"]:
			var k := 0
			for m: Node3D in l["foule"].get_children():      # chaque groupe saute à son rythme
				m.position.y = maxf(sin(_t * (5.0 + k % 3) + k * 1.7), 0.0) * 0.34 * l["elan"]
				k += 1


# ============================================================ La bâtisse

func _batir(x: Array) -> void:
	var d: Dictionary = GRANDE if x[4] else PETITE
	var n := Node3D.new()
	n.name = "Colisee_" + str(x[0])
	add_child(n)
	n.position = x[2]
	n.rotation.y = x[3]
	var murs := StaticBody3D.new()
	murs.collision_layer = 1
	murs.collision_mask = 0
	n.add_child(murs)
	var m := Maillage.new()
	m.dehors = 1.0
	var pas: float = TAU / d["cotes"]
	for i: int in d["cotes"]:
		_tranche(m, murs, d, i, pas)
	_loge(m, d, pas)
	m.dehors = 0.0
	_piste(m, d, hash(x[0]))
	m.solidifier(murs)
	var grille := _grilles(n, d, pas)
	var l := {"pos": x[2], "base": Basis(Vector3.UP, x[3]), "d": d, "nom": x[1], "noeud": n, "grille": grille[0], "forme": grille[1], "ouverte": true, "ferveur": 0.12, "elan": 0.12, "foule": null}
	lieux[x[0]] = l
	_comptoir(n, d, x[1])
	if monde.headless:
		return
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = m.finir() if k == 0 else m.finir_loin()
		mi.visibility_range_begin = 0.0 if k == 0 else LOIN
		mi.visibility_range_end = LOIN if k == 0 else 0.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	var o := MeshInstance3D.new()
	o.mesh = m.finir_ombre()
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	o.visibility_range_end = 220.0
	n.add_child(o)
	for k in 4:
		var f := OmniLight3D.new()
		f.light_color = Color(1.0, 0.68, 0.36)
		f.light_energy = 3.0
		f.omni_range = d["piste"] * 1.15
		f.distance_fade_enabled = true
		f.distance_fade_begin = 70.0
		f.distance_fade_length = 20.0
		n.add_child(f)
		f.position = Vector3(sin((k + 0.5) * PI / 2), 0, cos((k + 0.5) * PI / 2)) * (d["piste"] + 0.2) + Vector3.UP * (d["mur"] + 2.1)
	_public.call_deferred(l)


static func _p(a: float, r: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


## Une part de la couronne. i = 0 : l'entrée des combattants ; à l'opposé, celle de leurs adversaires ; à l'est et à l'ouest, les escaliers du public.
func _tranche(m: Maillage, murs: StaticBody3D, d: Dictionary, i: int, pas: float) -> void:
	var a0 := (i - 0.5) * pas
	var a1 := (i + 0.5) * pas
	var a := i * pas
	var nb: int = d["cotes"]
	var r0: float = d["piste"]
	var r1: float = d["podium"]
	var r2: float = d["dehors"]
	var rt: float = r1 + d["gradins"] * d["pas"]
	var w: float = d["mur"]
	var yt: float = w + d["gradins"] * d["marche"]
	var yp := yt + 1.15
	var tunnel := i == 0 or i == nb / 2
	var escalier := i == nb / 4 or i == nb * 3 / 4
	var bas := w - 0.35 if tunnel else 0.0         # sous les gradins, le passage
	# Mur de la fosse, vu du sable : pierre, puis un bandeau clair et son rebord
	m.polygone(PIERRE, [_p(a1, r0, bas), _p(a0, r0, bas), _p(a0, r0, w), _p(a1, r0, w)])
	var large := 2.0 * r0 * tan(pas / 2.0)
	m.boite(CLAIRE, Vector3(large + 0.1, 0.16, 0.34), _p(a, r0 * cos(pas / 2.0) + 0.08, w + 0.02), Vector3(0, a, 0))
	m.boite(FER, Vector3(large + 0.02, 0.045, 0.045), _p(a, r0 * cos(pas / 2.0) + 0.1, w + 0.95), Vector3(0, a, 0))
	m.boite(FER, Vector3(0.045, 0.9, 0.045), _p(a0, r0 + 0.1, w + 0.5), Vector3(0, a0, 0))
	if not tunnel and i % 3 == 1:                  # tentures rouges sur le mur
		m.boite(ROUGE, Vector3(1.1, w * 0.62, 0.05), _p(a, r0 * cos(pas / 2.0) - 0.05, w * 0.62), Vector3(0, a, 0))
		m.boite(OR, Vector3(1.2, 0.07, 0.09), _p(a, r0 * cos(pas / 2.0) - 0.06, w * 0.94), Vector3(0, a, 0))
	# L'allée du premier rang
	m.polygone(CLAIRE, [_p(a0, r0, w), _p(a0, r1, w), _p(a1, r1, w), _p(a1, r0, w)])
	_bloc(murs, a0, a1, r0, r1, bas, w, w)
	# Personne ne saute dans la fosse, personne n'en sort
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(large + 0.3, 9.0, 0.3)
	f.shape = b
	f.transform = Transform3D(Basis(Vector3.UP, a), _p(a, r0 * cos(pas / 2.0) + 0.18, w + 4.5))
	murs.add_child(f)
	if escalier:
		var n := 14
		for k in n:                                # les marches montent du dehors vers l'allée
			var ra := lerpf(r2, r1, float(k) / n)
			var rb := lerpf(r2, r1, float(k + 1) / n)
			var y0 := w * k / n
			var y1 := w * (k + 1) / n
			m.polygone(CLAIRE, [_p(a0, ra, y0), _p(a1, ra, y0), _p(a1, ra, y1), _p(a0, ra, y1)])
			m.polygone(PIERRE, [_p(a0, rb, y1), _p(a0, ra, y1), _p(a1, ra, y1), _p(a1, rb, y1)])
		_bloc(murs, a0, a1, r1, r2 + 0.4, -0.4, w, 0.0)
	else:
		for g: int in d["gradins"]:
			var ra: float = r1 + g * d["pas"]
			var rb: float = ra + d["pas"]
			var y0: float = w + g * d["marche"]
			var y1: float = y0 + d["marche"]
			m.polygone(PIERRE, [_p(a1, ra, y0), _p(a0, ra, y0), _p(a0, ra, y1), _p(a1, ra, y1)])
			m.polygone(CLAIRE if g % 2 else PIERRE, [_p(a0, ra, y1), _p(a0, rb, y1), _p(a1, rb, y1), _p(a1, ra, y1)])
		m.polygone(CLAIRE, [_p(a0, rt, yt), _p(a0, r2, yt), _p(a1, r2, yt), _p(a1, rt, yt)])
		m.polygone(PIERRE, [_p(a1, r2 - 0.4, yt), _p(a0, r2 - 0.4, yt), _p(a0, r2 - 0.4, yp), _p(a1, r2 - 0.4, yp)])
		m.polygone(CLAIRE, [_p(a0, r2 - 0.4, yp), _p(a0, r2, yp), _p(a1, r2, yp), _p(a1, r2 - 0.4, yp)])
		_bloc(murs, a0, a1, r1, rt, bas, w + 0.15, yt)
		_bloc(murs, a0, a1, rt, r2, bas, yt, yt)
		_bloc(murs, a0, a1, r2 - 0.4, r2, yt, yp, yp)
		_facade(m, d, i, a, a0, a1, bas, yp)
	if tunnel:
		m.polygone(PIERRE, [_p(a0, r0, bas), _p(a1, r0, bas), _p(a1, r2, bas), _p(a0, r2, bas)])
	if tunnel or escalier:                         # les flancs des gradins voisins, des deux côtés du passage
		for s: Array in [[a0, false], [a1, true]]:
			var pans := [[[r0, 0.0], [r2, 0.0], [r2, bas], [r0, bas]]] if tunnel else [[[r1, 0.0], [rt, 0.0], [rt, yt], [r1, w]], [[rt, 0.0], [r2, 0.0], [r2, yp], [rt, yp]]]
			for q: Array in pans:
				var l := q.map(func(z): return _p(s[0], z[0], z[1]))
				if s[1]:
					l.reverse()
				m.polygone(PIERRE, l)


## Un quartier plein entre deux rayons : le dessus monte de y1 (côté piste) à y2 (côté dehors).
func _bloc(murs: StaticBody3D, a0: float, a1: float, ra: float, rb: float, bas: float, y1: float, y2: float) -> void:
	var f := ConvexPolygonShape3D.new()
	f.points = PackedVector3Array([_p(a0, ra, bas), _p(a1, ra, bas), _p(a0, rb, bas), _p(a1, rb, bas), _p(a0, ra, y1), _p(a1, ra, y1), _p(a0, rb, y2), _p(a1, rb, y2)])
	var c := CollisionShape3D.new()
	c.shape = f
	murs.add_child(c)


## Le mur du dehors : des arcades aveugles, des pilastres, deux corniches.
func _facade(m: Maillage, d: Dictionary, i: int, a: float, a0: float, a1: float, bas: float, yp: float) -> void:
	var r2: float = d["dehors"]
	var long := 2.0 * r2 * sin((a1 - a0) / 2.0)
	var plat := r2 * cos((a1 - a0) / 2.0)          # le milieu de la face
	m.polygone(PIERRE, [_p(a0, r2, bas), _p(a1, r2, bas), _p(a1, r2, yp), _p(a0, r2, yp)])
	var etages := [[0.0, yp * 0.5], [yp * 0.5, yp * 0.93]] if d["deux"] else [[0.0, yp * 0.86]]
	var b := Basis(Vector3.UP, a)
	for e: Array in etages:
		var h: float = e[1] - e[0]
		if e[0] > 0.0 or not d["deux"]:
			m.boite(CLAIRE, Vector3(long + 0.12, 0.26, 0.4), b * Vector3(0, e[0] if e[0] > 0.0 else e[1], plat + 0.12), Vector3(0, a, 0))
		if bas > 0.0 and e[0] == 0.0:              # au-dessus de la porte, un fronton
			m.boite(ROUGE, Vector3(long * 0.8, 0.7, 0.08), b * Vector3(0, bas + 0.55, plat + 0.06), Vector3(0, a, 0))
			m.boite(OR, Vector3(long * 0.84, 0.08, 0.12), b * Vector3(0, bas + 0.92, plat + 0.08), Vector3(0, a, 0))
			continue
		for q: Array in [[CLAIRE, 0.62, 0.86, 0.03], [SOMBRE, 0.50, 0.80, 0.06]]:
			var l: float = long * q[1] / 2.0
			var sommet: float = h * q[2] - l
			var pts := [b * Vector3(-l, e[0] + 0.02, plat + q[3]), b * Vector3(l, e[0] + 0.02, plat + q[3])]
			for k in 9:
				var t := k * PI / 8
				pts.append(b * Vector3(cos(t) * l, e[0] + sommet + sin(t) * l, plat + q[3]))
			m.polygone(q[0], pts)
	m.boite(PIERRE, Vector3(0.62, yp - bas * 0.0, 0.42), _p(a0, r2 + 0.08, yp / 2.0), Vector3(0, a0, 0))
	m.boite(CLAIRE, Vector3(0.8, 0.3, 0.6), _p(a0, r2 + 0.08, 0.15), Vector3(0, a0, 0))
	m.boite(CLAIRE, Vector3(long + 0.3, 0.3, 0.75), b * Vector3(0, yp + 0.05, plat + 0.02), Vector3(0, a, 0))
	if i % 4 == 2:                                 # drapeaux tout autour
		m.cylindre(Meubles.BOIS_FONCE, 0.06, 3.4, _p(a, r2 - 0.2, yp), false, 6)
		m.boite(ROUGE, Vector3(0.05, 0.9, 1.6), _p(a, r2 + 0.62, yp + 2.8), Vector3(0, a, 0))
		m.boite(ROUGE, Vector3(0.05, 0.9, 1.6), _p(a, r2 + 0.62, yp + 2.8), Vector3(0, a, 0))


## La loge du maître de la ville, au-dessus de la porte des fauves.
func _loge(m: Maillage, d: Dictionary, pas: float) -> void:
	var r: float = d["podium"] + 0.9
	var w: float = d["mur"]
	var h := 3.1
	var l: float = 2.0 * d["piste"] * tan(pas / 2.0) * 1.5
	m.boite(CLAIRE, Vector3(l, 0.5, 2.6), Vector3(0, w + 0.25, -r - 0.4), Vector3.ZERO, true)
	for x in [-1, 1]:
		for z in [0.7, -1.5]:
			m.cylindre(CLAIRE, 0.12, h, Vector3(x * (l / 2 - 0.2), w + 0.5, -r - 0.4 + z + 0.2), false, 10)
	m.boite(ROUGE, Vector3(l + 0.5, 0.1, 3.1), Vector3(0, w + h + 0.6, -r - 0.5), Vector3(-0.1, 0, 0))
	m.boite(ROUGE, Vector3(l + 0.5, 0.45, 0.05), Vector3(0, w + h + 0.55, -r + 1.05))
	m.boite(OR, Vector3(l + 0.55, 0.06, 0.07), Vector3(0, w + h + 0.33, -r + 1.06))
	m.boite(Meubles.BOIS_FONCE, Vector3(0.9, 0.5, 0.8), Vector3(0, w + 0.75, -r - 0.9))
	m.boite(ROUGE, Vector3(0.9, 1.5, 0.14), Vector3(0, w + 1.4, -r - 1.3))
	m.boite(OR, Vector3(1.0, 0.1, 0.2), Vector3(0, w + 2.2, -r - 1.3))


func _piste(m: Maillage, d: Dictionary, graine: int) -> void:
	var r2: float = d["dehors"]
	var n: int = d["cotes"]
	var pas := TAU / n
	m.polygone(SABLE, range(n).map(func(i): return _p((i - 0.5) * pas, d["piste"] + 0.1, 0.05)))
	for i in n:
		var a0 := (i - 0.5) * pas
		if i == 0 or i == n / 2:
			m.polygone(SABLE, [_p(a0, d["piste"], 0.05), _p(a0, r2 + 1.2, 0.05), _p(a0 + pas, r2 + 1.2, 0.05), _p(a0 + pas, d["piste"], 0.05)])
	var al := RandomNumberGenerator.new()
	al.seed = graine
	for k in 7:                                    # d'anciens combats
		var c := _p(al.randf() * TAU, al.randf_range(2.0, d["piste"] - 2.5), 0.06 + k * 0.002)
		var pts := []
		for q in 9:
			pts.append(c + _p(q * TAU / 9, al.randf_range(0.25, 0.8), 0.0))
		m.polygone(SANG, pts)
	for k in 4:                                    # les brasiers au bord de la fosse
		var q := _p((k + 0.5) * PI / 2, d["piste"] + 0.35, d["mur"])
		m.cylindre(FER, 0.07, 1.25, q, false, 6)
		m.cylindre(FER, 0.16, 0.3, q + Vector3.UP * 1.2, false, 8, 0.36)
		m.cylindre(BRAISE, 0.28, 0.35, q + Vector3.UP * 1.45, false, 7, 0.03)


## Deux grilles : au sud elle se lève, au nord elle reste close.
func _grilles(n: Node3D, d: Dictionary, pas: float) -> Array:
	var h: float = d["mur"] - 0.35
	var r: float = d["piste"] * cos(pas / 2.0) + 0.45
	var l := 2.0 * r * tan(pas / 2.0) + 0.1
	var r_ := []
	for s in [1, -1]:
		var corps := StaticBody3D.new()
		corps.collision_layer = 1
		corps.collision_mask = 0
		n.add_child(corps)
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(l, h, 0.2)
		c.shape = b
		c.position = Vector3(0, h / 2, s * r)
		corps.add_child(c)
		var g := Node3D.new()
		n.add_child(g)
		if not monde.headless:
			var m := Maillage.new()
			for k in 11:
				m.cylindre(FER, 0.035, h, Vector3((k - 5) * l / 11.0, 0, s * r), false, 6)
			for k in 3:
				m.boite(FER, Vector3(l, 0.09, 0.09), Vector3(0, 0.35 + k * (h - 0.6) / 2.0, s * r))
			var mi := MeshInstance3D.new()
			mi.mesh = m.finir()
			mi.visibility_range_end = 90.0
			g.add_child(mi)
		if s == 1:
			c.disabled = true
			g.position.y = d["mur"] - 0.55
			r_ = [g, c]
	return r_


## Le comptoir du maître des jeux, dehors, à côté de l'entrée.
func _comptoir(n: Node3D, d: Dictionary, nom: String) -> void:
	var a: float = 5.2 / d["dehors"]
	var pied := Node3D.new()
	n.add_child(pied)
	pied.position = _p(a, d["dehors"] + 1.9, 0.0)
	pied.rotation.y = a
	var corps := StaticBody3D.new()
	corps.collision_layer = 1
	corps.collision_mask = 0
	pied.add_child(corps)
	var m := Maillage.new()
	m.boite(Meubles.BOIS_FONCE, Vector3(2.6, 0.95, 0.6), Vector3(0, 0.475, 0.55), Vector3.ZERO, true)
	m.boite(Meubles.BOIS, Vector3(2.8, 0.08, 0.8), Vector3(0, 0.99, 0.55))
	for x in [-1, 1]:
		m.boite(Meubles.BOIS_FONCE, Vector3(0.12, 2.9, 0.12), Vector3(x * 1.35, 1.45, 0.85))
	m.boite(ROUGE, Vector3(3.1, 0.06, 2.4), Vector3(0, 2.85, -0.1), Vector3(0.14, 0, 0))
	m.boite(Meubles.BOIS, Vector3(2.7, 0.55, 0.08), Vector3(0, 2.35, 0.9))
	m.solidifier(corps)
	if monde.headless:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = m.finir()
	mi.visibility_range_end = 110.0
	pied.add_child(mi)
	Boutiques.ecrire(pied, "DÉFIS ET PARIS", Transform3D(Basis(), Vector3(0, 2.35, 0.96)), 0.0042)
	var porte := Node3D.new()
	n.add_child(porte)
	Boutiques.ecrire(porte, nom.to_upper(), Transform3D(Basis(), Vector3(0, d["mur"] + (1.35 if d["deux"] else 0.95), d["dehors"] + 0.75)), 0.007)
	var s := Modeles.scene(Apparence.MODELE)
	pied.add_child(s)
	s.scale *= 1.84 / maxf(Modeles.boite(s).size.y, 0.01)
	var app := Apparence.hasard(hash(nom))
	app.merge({"haut": 2, "c_haut": 4, "gants": 1, "sac": 0}, true)
	Apparence.habiller(s, app)
	for g: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		g.visibility_range_end = 60.0
	var anim: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
	if anim and anim.has_animation("Idle_Neutral"):
		anim.get_animation("Idle_Neutral").loop_mode = Animation.LOOP_LINEAR
		anim.play("Idle_Neutral")


# ============================================================ Le public

## Quelques silhouettes figées dans leur geste, allégées, puis répétées par centaines.
func _modeler_gens() -> void:
	var al := RandomNumberGenerator.new()
	al.seed = 11
	for k in 9:
		var s := Modeles.scene(Apparence.MODELE)
		add_child(s)
		var echelle := al.randf_range(1.62, 1.85) / maxf(Modeles.boite(s).size.y, 0.01)
		var app := Apparence.hasard(k * 7 + 3)
		app.merge({"sac": 0, "coiffure": 1 + k % 4, "peau": 1 + k % 6, "cheveux": k % 5, "c_haut": k * 3 % 8, "c_bas": (k * 5 + 1) % 8}, true)
		Apparence.habiller(s, app)
		var anim: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
		var geste: String = ["Wave", "Idle_Neutral", "Punch_Right"][k % 3]
		if anim and anim.has_animation(geste):
			anim.play(geste)
			anim.seek(anim.get_animation(geste).length * [0.45, 0.3, 0.35][k % 3], true)
		var sq: Skeleton3D = s.find_child("Skeleton3D", true, false)
		if anim:
			anim.pause()
		s.position.y = -200.0
		for i in 2:                                # le temps que les habits s'attachent aux os
			await get_tree().process_frame
		sq.force_update_all_bone_transforms()
		var r := ArrayMesh.new()
		var faces := 0
		for g: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if not g.visible or g.mesh == null:
				continue
			var fige: ArrayMesh = g.bake_mesh_from_current_skeleton_pose() if g.skin else (g.mesh as ArrayMesh)
			if fige == null:
				continue
			var t := (s.global_transform.affine_inverse() * g.global_transform).scaled(Vector3.ONE * echelle * s.scale.x)
			for q in fige.get_surface_count():
				var st := SurfaceTool.new()
				st.append_from(fige, q, t)
				st.index()
				var tab := st.commit_to_arrays()
				var nb: int = tab[Mesh.ARRAY_INDEX].size()
				if nb > 600:
					tab[Mesh.ARRAY_INDEX] = st.generate_lod(1.0, maxi(nb / 12, 240))
				if tab[Mesh.ARRAY_INDEX].is_empty():
					continue
				faces += tab[Mesh.ARRAY_INDEX].size() / 3
				r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
				r.surface_set_material(r.get_surface_count() - 1, g.get_active_material(q))
		s.queue_free()
		if faces > 0 and faces < 5000:             # une tenue qui s'allège mal reste chez elle
			_gens.append(r)


func _public(l: Dictionary) -> void:
	if not is_instance_valid(l["noeud"]):
		return
	if _gens.is_empty():
		if _en_cours:                              # une autre arène s'en occupe déjà
			while _en_cours:
				await get_tree().process_frame
		else:
			_en_cours = true
			await _modeler_gens()
			_en_cours = false
		if not is_instance_valid(l["noeud"]):
			return
	var d: Dictionary = l["d"]
	var al := RandomNumberGenerator.new()
	al.seed = hash(l["nom"])
	var groupes := []
	for g in _gens:
		groupes.append([])
	if groupes.is_empty():
		return
	var pas: float = TAU / d["cotes"]
	for k: int in d["foule"]:
		var rang: int = al.randi() % d["gradins"]
		var r: float = d["podium"] + (rang + 0.55) * d["pas"]
		var a := al.randf() * TAU
		var loin := func(b: float, marge: float) -> bool: return absf(angle_difference(a, b)) * r > marge
		if not loin.call(PI / 2, pas * r * 0.5 + 0.4) or not loin.call(-PI / 2, pas * r * 0.5 + 0.4) or (rang < 3 and not loin.call(PI, 4.0)):
			continue
		var fond := cos(angle_difference(a, roundf(a / pas) * pas)) / cos(pas / 2.0)      # les gradins sont à pans droits
		groupes[al.randi() % groupes.size()].append(Transform3D(Basis(Vector3.UP, a + PI + al.randf_range(-0.25, 0.25)), _p(a, r / fond, d["mur"] + (rang + 1) * d["marche"])))
	var foule := Node3D.new()
	l["noeud"].add_child(foule)
	for i in groupes.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _gens[i]
		mm.instance_count = groupes[i].size()
		for k: int in groupes[i].size():
			mm.set_instance_transform(k, groupes[i][k])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_end = PUBLIC
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foule.add_child(mi)
	l["foule"] = foule
	for m: MultiMeshInstance3D in foule.get_children():
		m.multimesh.visible_instance_count = int(m.multimesh.instance_count * (0.4 if l["ouverte"] else 1.0))
