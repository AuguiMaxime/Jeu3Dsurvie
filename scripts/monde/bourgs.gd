class_name Bourgs
extends RefCounted
## Villes et bâtisses ajoutées à la grande carte après coup : la ville de l'arène, les arènes des grandes villes...
## Chacune choisit une fois pour toutes un terrain libre, loin de ce qui est posé, dessiné ou bâti, et l'aplanit.
## Une carte de l'éditeur retient leurs places (Retouches.bourgs), une partie aussi (gen.bourgs) : rien d'autre ne change de numéro.
## Une place : {id, pos, rot}, ou {id, absent} si le terrain manquait ou si on l'a retirée dans l'éditeur.
## Pour ajouter une ville : une ligne dans LISTE, son plan dans PlanVille (SPECIAUX et une fonction « _tracer_... ») et son id dans Monde.VILLES.

# rayon : terrain plat ; bord : largeur du raccord avec le relief autour ; pres : le lieu près duquel on cherche
const LISTE := [
	{"id": "arene", "genre": "ville", "modele": "arene", "nom": "Sang-et-Sable", "milieu": "foret", "pres": "hauteroche", "rayon": 93.0, "bord": 40.0},
	{"id": "arene_hauteroche", "genre": "arene", "nom": "Arène de Hauteroche", "ville": "hauteroche", "rayon": 23.0, "bord": 18.0},
	{"id": "arene_blanchecombe", "genre": "arene", "nom": "Arène de Blanchecombe", "ville": "blanchecombe", "rayon": 23.0, "bord": 18.0},
	{"id": "arene_ocreval", "genre": "arene", "nom": "Arène d'Ocreval", "ville": "ocreval", "rayon": 23.0, "bord": 18.0},
	{"id": "arene_noiretang", "genre": "arene", "nom": "Arène de Noirétang", "ville": "noiretang", "rayon": 23.0, "bord": 18.0},
	{"id": "casino", "genre": "ville", "modele": "casino", "nom": "Blob-Vegas", "milieu": "desert", "pres": "ocreval", "rayon": 77.0, "bord": 40.0},
]
const PETITE := {"genre": "arene", "nom": "Arène", "rayon": 23.0, "bord": 18.0}      # celles ajoutées à la main dans l'éditeur
const ENTRE_EUX := 260.0         # mètres entre deux villes ajoutées
const CASE := 64.0

var g: GenerateurMonde
var _al := RandomNumberGenerator.new()
var _durs := {}                  # case -> Vector3(x, z, rayon) de ce que le jeu a posé : hors du terrain plat
var _sacres := {}                # ce qu'un joueur a posé, planté, retiré ou dessiné : hors du raccord aussi
var _routes := {}                # case -> points des routes


## Tout ce qu'on sait d'une place : sa ligne de LISTE, et ce que la carte en dit.
static func fiche(b: Dictionary) -> Dictionary:
	for f: Dictionary in LISTE:
		if f["id"] == b["id"]:
			return f.merged(b, true)
	return PETITE.merged(b, true)


## Place ce qui ne l'est pas encore, puis bâtit tout. pris : Vector3(x, z, rayon) des bases d'une partie commencée.
static func batir(gen: GenerateurMonde, pris := []) -> void:
	var b := Bourgs.new()
	b.g = gen
	b._al.seed = hash([gen.graine, "bourgs"])
	b._reperer(pris)
	var neufs := LISTE.filter(func(f): return not gen.bourgs.any(func(x): return x["id"] == f["id"]))
	# D'abord ceux qui ont déjà leur place : les autres se tiennent à l'écart
	for x: Dictionary in gen.bourgs:
		b._poser(x)
	for f: Dictionary in neufs:
		var x := b._place(f)
		gen.bourgs.append(x)
		b._poser(x)


# ============================================================ Choisir

func _ranger(ou: Dictionary, x: float, z: float, r: float) -> void:
	ou.get_or_add(Vector2i(floori(x / CASE), floori(z / CASE)), []).append(Vector3(x, z, r))


func _reperer(pris: Array) -> void:
	for l: Array in [g.batiments, g.tours, g.decors, g.caisses]:
		for d: Dictionary in l:
			_ranger(_durs, d["pos"].x, d["pos"].z, 13.0 if d.has("t") or d.has("etages") else 5.0)
	for p in g.cages:
		_ranger(_durs, p.x, p.z, 6.0)
	for r in g.routes:
		for p in r:
			_ranger(_routes, p.x, p.z, 4.0)
	for q: Vector3 in pris + g.menagees:
		_ranger(_sacres, q.x, q.y, q.z)
	for b: Dictionary in g.bagnes:
		_ranger(_sacres, b["pos"].x, b["pos"].z, Bagnes.RAYON + 6.0)
	var m := g.retouches
	if m == null:
		return
	for o in m.objets:
		if o != null and absf(o["pos"].x) < g.demi:
			_ranger(_sacres, o["pos"].x, o["pos"].z, 13.0 if o["genre"] in ["maison", "tour"] else 6.0)
	for l: Dictionary in m.lieux:
		if not l.get("retire", false):
			_ranger(_sacres, l["x"], l["z"], 62.0)
	for p: Array in m.plantes:
		_ranger(_sacres, p[2], p[3], 4.0)
	for c: Vector2i in m.arraches:
		_ranger(_sacres, c.x / 4.0, c.y / 4.0, 4.0)
	for c: String in m.retires:
		_ranger(_sacres, c.get_slice(":", 1).to_float() / 4.0, c.get_slice(":", 2).to_float() / 4.0, 6.0)
	for q: Array in [[m.relief, Retouches.BLOC * g.PAS, -g.demi], [m.routes, Retouches.BLOC * g.PAS, -g.demi], [m.sols.get("surface", {}), Peinture.TUILE * Peinture.CASE, -g.demi]]:
		for c: Vector2i in q[0]:
			_ranger(_sacres, (c.x + 0.5) * q[1] + q[2], (c.y + 0.5) * q[1] + q[2], q[1] * 0.71)
	for b: Dictionary in m.bagnes if m.bagnes != null else []:
		_ranger(_sacres, b["pos"].x, b["pos"].z, Bagnes.RAYON + 6.0)


func _touche(ou: Dictionary, p: Vector2, r: float) -> bool:
	var n := ceili((r + 64.0) / CASE)
	var c := Vector2i((p / CASE).floor())
	for z in range(c.y - n, c.y + n + 1):
		for x in range(c.x - n, c.x + n + 1):
			for q: Vector3 in ou.get(Vector2i(x, z), []):
				if Vector2(q.x, q.y).distance_squared_to(p) < (r + q.z) * (r + q.z):
					return true
	return false


## Le point de route le plus proche, ou Vector2.INF au-delà de `portee`.
func _route(p: Vector2, portee: float) -> Vector2:
	var r := Vector2.INF
	var mieux := portee * portee
	var n := ceili(portee / CASE)
	var c := Vector2i((p / CASE).floor())
	for z in range(c.y - n, c.y + n + 1):
		for x in range(c.x - n, c.x + n + 1):
			for q: Vector3 in _routes.get(Vector2i(x, z), []):
				var d := Vector2(q.x, q.y).distance_squared_to(p)
				if d < mieux:
					mieux = d
					r = Vector2(q.x, q.y)
	return r


func _place(f: Dictionary) -> Dictionary:
	return _aux_portes(f) if f.has("ville") else _en_campagne(f)


## Dénivelés du sol sous un disque : [plus bas, plus haut, moyenne].
func _relief(p: Vector2, r: float) -> Array:
	var bas := g.hauteur(p.x, p.y)
	var haut := bas
	var somme := bas
	for k in 36:
		var q: Vector2 = p + Vector2.from_angle(k * TAU / 12 + k / 12 * 0.2) * r * [1.0, 0.66, 0.33][k / 12]
		var h := g.hauteur(q.x, q.y)
		bas = minf(bas, h)
		haut = maxf(haut, h)
		somme += h
	return [bas, haut, somme / 37.0]


## Une ville entière : le grand terrain le plus plat de sa région, pas trop loin d'une route.
func _en_campagne(f: Dictionary) -> Dictionary:
	var ancre: Vector3 = g.lieu_id(f["pres"])["pos"]
	var r: float = f["rayon"]
	var loin: float = r + f["bord"]
	var k := GenerateurMonde.MILIEUX.find(f["milieu"])
	var mieux := INF
	var choix := {}
	for essai in 6000:
		var p := Vector2(ancre.x, ancre.z) + Vector2.from_angle(_al.randf() * TAU) * _al.randf_range(230.0, 420.0 + essai * 0.2)
		if maxf(absf(p.x), absf(p.y)) > g.demi * 0.84 or p.length() > g.demi * 0.86:
			continue
		var m := g.milieux(p.x, p.y)
		if (1.0 - m.x - m.y - m.z - m.w if k == 0 else m[k - 1]) < 0.6:
			continue
		if g.lieux.any(func(l): return Vector2(l["pos"].x, l["pos"].z).distance_to(p) < loin + l["rayon"] + (ENTRE_EUX if l.has("bourg") and l["type"] == "ville" else 6.0)):
			continue
		if _touche(_durs, p, r) or _touche(_routes, p, r) or _touche(_sacres, p, loin + 4.0):
			continue
		var h := _relief(p, r)
		if h[0] < 0.8 or h[1] - h[0] > 24.0:
			continue
		var route := _route(p, 400.0)
		var note: float = (h[1] - h[0]) * 3.0 + (route.distance_to(p) if route != Vector2.INF else 500.0) * 0.06 + p.distance_to(Vector2(ancre.x, ancre.z)) * 0.012
		if note < mieux:
			mieux = note
			choix = {"id": f["id"], "pos": Vector3(p.x, maxf(h[2], 2.4), p.y), "rot": 0.0}
	return choix if not choix.is_empty() else {"id": f["id"], "absent": true}


## Une bâtisse au pied des remparts de sa ville, au même niveau qu'elle.
func _aux_portes(f: Dictionary) -> Dictionary:
	var v: PlanVille
	for x in g.villes:
		if x.id == f["ville"]:
			v = x
	if v == null:
		return {"id": f["id"], "absent": true}
	var r: float = f["rayon"]
	var loin: float = r + f["bord"]
	var mieux := INF
	var choix := {}
	for a in 60:
		for d in range(84, 260, 6):
			var q := Vector2.from_angle(a * TAU / 60) * d
			if v.dedans(q, -r - 5.0):
				continue
			var p := q + Vector2(v.centre.x, v.centre.z)
			if g.lieux.any(func(l): return l["id"] != v.id and Vector2(l["pos"].x, l["pos"].z).distance_to(p) < loin + l["rayon"]):
				break
			if _touche(_durs, p, r) or _touche(_routes, p, r) or _touche(_sacres, p, loin + 2.0):
				continue
			var h := _relief(p, r)
			var ecart := maxf(h[1] - v.centre.y, v.centre.y - h[0])
			if h[0] < 0.8 or ecart > 11.0:
				continue
			var porte := Vector2.INF
			for x in v.portes:
				if porte == Vector2.INF or x["pos"].distance_to(q) < porte.distance_to(q):
					porte = x["pos"]
			var note := ecart * 4.0 + porte.distance_to(q)
			if note < mieux:
				mieux = note
				var vers := porte + porte.normalized() * 12.0 - q
				choix = {"id": f["id"], "pos": Vector3(p.x, v.centre.y, p.y), "rot": snappedf(atan2(vers.x, vers.y), 0.01)}
	return choix if not choix.is_empty() else {"id": f["id"], "absent": true}


# ============================================================ Poser

func _poser(b: Dictionary) -> void:
	if b.get("absent", false):
		return
	var f := fiche(b)
	var c: Vector3 = f["pos"]
	var plan: PlanVille
	if f["genre"] == "ville":
		plan = PlanVille.new(hash([g.graine, f["id"]]) % 1000000, c, f["modele"])
		plan.id = f["id"]
		plan.nom = f["nom"]
		plan.faction = GenerateurMonde.FACTIONS.get(g.milieu_en(c.x, c.z), "libres")
	var r: float = f["rayon"]
	var loin: float = r + f["bord"]
	var avant := g.hauteurs
	g.hauteurs = avant.duplicate()
	g._niveler(c, r, loin)
	var neuf := g.hauteurs
	var ecart := func(p: Vector3) -> float:
		g.hauteurs = avant
		var h := g.hauteur(p.x, p.z)
		g.hauteurs = neuf
		return g.hauteur(p.x, p.z) - h
	for i in g.nat_pos.size():
		var p := g.nat_pos[i]
		var q := Vector2(p.x - c.x, p.z - c.z)
		if g.nat_type[i] == "" or absf(q.x) > loin + 2.0 or absf(q.y) > loin + 2.0:
			continue
		if plan.occupe(q) if plan else q.length() < r - 0.5:
			g.nat_type[i] = ""
			g.nat_pos[i].y = -1000.0
		elif g.nat_type[i] != "nenuphar":
			g.nat_pos[i].y += ecart.call(p)
	for l: Array in [g.decors, g.batiments, g.tours, g.caisses]:
		for d: Dictionary in l:
			if Vector2(d["pos"].x - c.x, d["pos"].z - c.z).length() < loin:
				d["pos"].y += ecart.call(d["pos"])
	if plan:
		g.villes.append(plan)
	var portes: Array = plan.portes.map(func(x): return x["pos"] + (x["pos"] as Vector2).normalized() * 12.0) if plan else [Vector2(sin(f["rot"]), cos(f["rot"])) * (r - 3.0)]
	for q: Vector2 in portes:
		var de := q + Vector2(c.x, c.z)
		var vers := _route(de, 320.0)
		if vers != Vector2.INF:
			_sentier(de, vers)
	g.lieux.append({"type": f["genre"], "id": f["id"], "nom": f["nom"], "pos": c, "rayon": r, "faction": plan.faction if plan else "", "origine": c, "rot": f["rot"], "bourg": true, "milieu": g.milieu_en(c.x, c.z)})


## Un chemin de terre jusqu'à la route : le sol n'est pas creusé, juste usé.
func _sentier(a: Vector2, b: Vector2) -> void:
	var long := a.distance_to(b)
	var n := maxi(int(long / 1.5), 1)
	var cote := (b - a).orthogonal().normalized() * minf(long * 0.1, 9.0)
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(b, t) + cote * sin(t * PI))
	for p in pts:
		if _touche(_sacres, p, 0.0) or g.lieux.any(func(l): return Vector2(l["pos"].x, l["pos"].z).distance_to(p) < l["rayon"] * 0.8):
			return
	for p in pts:
		for iz in range(maxi(int((p.y - 3.0 + g.demi) / g.PAS), 0), mini(int((p.y + 3.0 + g.demi) / g.PAS) + 2, g.points)):
			for ix in range(maxi(int((p.x - 3.0 + g.demi) / g.PAS), 0), mini(int((p.x + 3.0 + g.demi) / g.PAS) + 2, g.points)):
				var d := Vector2(ix * g.PAS - g.demi, iz * g.PAS - g.demi).distance_to(p)
				var c := iz * g.points + ix
				g.masque_route[c] = maxi(g.masque_route[c], int(185.0 * (1.0 - smoothstep(0.8, 2.8, d))))
