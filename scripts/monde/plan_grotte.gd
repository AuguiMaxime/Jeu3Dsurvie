class_name PlanGrotte
extends RefCounted
## Une grotte : une colline de roche posée sur un terrain plat, creusée de tunnels et de salles.
## Tout est calculé à partir de la graine, l'entrée regarde vers « sortie ».

const RAYON := 62.0
const PAS := 1.2             # finesse de la roche
const HAUT := 25.0

var centre := Vector3.ZERO
var milieu := "foret"
var boss := ""
var id := ""
var nom := ""
var rot := 0.0
var graine := 0
var salles: Array = []       # [Vector2, rayon, hauteur] ; la dernière est celle du boss
var tunnels: Array = []      # [Vector2, Vector2, rayon, hauteur]
var tresors: Array = []      # [position, table]
var lumieres: Array = []     # [position, couleur]
var _b := FastNoiseLite.new()
var _r := Transform2D()


func _init(g: int, c: Vector3, m: String, b: String, i: String, n: String) -> void:
	graine = g
	centre = c
	milieu = m
	boss = b
	id = i
	nom = n
	var a := RandomNumberGenerator.new()
	a.seed = g
	rot = a.randf() * TAU
	_b.seed = g & 0x7fffffff
	_b.frequency = 0.085
	_b.fractal_octaves = 3
	var cote := 1.0 if a.randf() < 0.5 else -1.0
	var hall := Vector2(a.randf_range(-3, 3), 19)
	var ga := Vector2(-29 * cote, a.randf_range(6, 11))
	var gb := Vector2(28 * cote, a.randf_range(1, 6))
	var antre := Vector2(a.randf_range(-3, 3), -22)
	salles = [[hall, 9.0, 7.5], [ga, 7.0, 6.0], [gb, 7.5, 6.0], [antre, 16.0, 12.5]]
	var coude := Vector2(5 * cote, 41)
	tunnels = [[Vector2(0, 64), coude, 3.2, 4.8], [coude, hall, 2.8, 4.4], [hall, ga, 2.3, 3.6], [hall, gb, 2.3, 3.6],
		[hall, Vector2(-5 * cote, 3), 2.7, 4.2], [Vector2(-5 * cote, 3), antre, 3.0, 5.0], [gb, antre + Vector2(12 * cote, 4), 2.0, 3.2]]
	tresors = [[monde(ga + Vector2(-2.5 * cote, 1.5)), "camp"], [monde(gb + Vector2(3.0 * cote, -1)), "camp"], [monde(ga + Vector2(0.5, -3.2)), "ville"], [monde(antre + Vector2(0, -11.0)), "boss"]]
	if boss == "":
		_creuser_nid(a, cote)
	var teinte: Color = {"neige": Color(0.45, 0.75, 1.0), "desert": Color(1.0, 0.55, 0.2), "marais": Color(0.45, 1.0, 0.4), "ruine": Color(1.0, 0.8, 0.5)}.get(milieu, Color(0.75, 0.5, 1.0))
	if boss == "":
		for t: Array in tunnels.slice(0, 2):
			lumieres.append([monde(t[1]), teinte])
		for q: Array in salles.slice(1):
			lumieres.append([monde(q[0] + Vector2.from_angle(a.randf() * TAU) * q[1] * 0.55), teinte])
		return
	for q: Array in [[coude, 2.4], [hall + Vector2(5, -5), 1.5], [hall + Vector2(-6, 3), 1.5], [ga, 0.8], [gb + Vector2(0, 4), 0.8], [Vector2(-5 * cote, 3), 0.8],
			[antre + Vector2(12, 5), 1.0], [antre + Vector2(-12, 5), 1.0], [antre + Vector2(9, -11), 1.0], [antre + Vector2(-9, -11), 1.0]]:
		lumieres.append([monde(q[0]), teinte])


## Un nid n'a pas de monstre : six salles reliées en boucle, toutes habitées.
func _creuser_nid(a: RandomNumberGenerator, cote: float) -> void:
	var hall := Vector2(a.randf_range(-3, 3), 22)
	var coeur := Vector2(-2 * cote, a.randf_range(-3, 1))
	var ga := Vector2(-28 * cote, a.randf_range(8, 13))
	var gb := Vector2(27 * cote, a.randf_range(3, 8))
	var gc := Vector2(-21 * cote, a.randf_range(-19, -15))
	var gd := Vector2(15 * cote, a.randf_range(-27, -23))
	salles = [[hall, 7.5, 6.0], [coeur, 8.0, 7.0], [ga, 7.0, 5.5], [gb, 7.5, 6.0], [gc, 8.5, 6.5], [gd, 9.0, 7.5]]
	var coude := Vector2(-6 * cote, 42)
	tunnels = [[Vector2(0, 64), coude, 3.2, 4.8], [coude, hall, 2.8, 4.4], [hall, coeur, 2.5, 3.8], [hall, ga, 2.2, 3.5], [coeur, gb, 2.3, 3.6],
		[ga, gc, 2.2, 3.5], [coeur, gc, 2.2, 3.5], [gb, gd, 2.4, 3.8], [gc, gd, 2.0, 3.2]]
	tresors = [[monde(ga + Vector2(-2.5 * cote, 1.5)), "ruine"], [monde(gb + Vector2(3.0 * cote, -1)), "camp"], [monde(gc + Vector2(-3.4 * cote, -2)), "ville"], [monde(gc + Vector2(0, -4.6)), "camp"], [monde(gd + Vector2(1.5, -5.0)), "nid"]]


func monde(q: Vector2, y := 0.35) -> Vector3:
	var v := q.rotated(rot)
	return centre + Vector3(v.x, y, v.y)


func local(p: Vector3) -> Vector2:
	return Vector2(p.x - centre.x, p.z - centre.z).rotated(-rot)


func antre_local() -> Vector2:
	return salles[-1][0]


func antre() -> Vector3:
	return monde(salles[-1][0])


## Le joueur est-il sous la roche ? Renvoie 0 dehors, 1 bien à l'intérieur.
func profondeur(p: Vector3) -> float:
	var q := local(p)
	if q.length() > 60.0 or p.y > centre.y + 14.0 or p.y < centre.y - 3.0:
		return 0.0
	if _creux(q, 1.0) > 1.0:
		return 0.0
	return smoothstep(54.0, 40.0, q.y) if q.y > 30.0 else 1.0


## Distance signée à la cavité (négative dedans), en repère local ; y = hauteur au-dessus du sol.
func _creux(q: Vector2, y: float) -> float:
	var d := 99.0
	for s: Array in salles:
		var a := q.distance_to(s[0]) / s[1] as float
		var b := maxf(y, 0.0) / s[2] as float
		d = minf(d, (sqrt(a * a + b * b) - 1.0) * minf(s[1], s[2]))
	for t: Array in tunnels:
		var a := q.distance_to(Geometry2D.get_closest_point_to_segment(q, t[0], t[1])) / t[2] as float
		var b := maxf(y, 0.0) / t[3] as float
		d = minf(d, (sqrt(a * a + b * b) - 1.0) * t[2])
	return d


func _sommet(q: Vector2) -> float:
	var r := q.length() / (52.0 + _b.get_noise_2d(q.x * 0.8, q.y * 0.8) * 9.0)
	return HAUT * (1.0 - pow(minf(r, 1.3), 5.0)) * (0.78 + _b.get_noise_2d(q.x * 0.6 + 200.0, q.y * 0.6) * 0.7) + _b.get_noise_2d(q.x * 2.0, q.y * 2.0 + 90.0) * 2.0


## Taille la roche (surface nets). Lourd : à lancer hors du fil principal.
## Renvoie [sommets, normales, couleurs, indices], positions relatives au centre, dans le repère du monde.
func tailler() -> Array:
	var n := int(2.0 * RAYON / PAS) + 2
	var ny := int((HAUT + 8.0) / PAS) + 3
	var bas := -1.8
	var f := PackedFloat32Array()
	f.resize(n * n * ny)
	f.fill(1.0)
	var dedans := PackedFloat32Array()
	dedans.resize(n * n * ny)
	dedans.fill(-9.0)
	for iz in n:
		for ix in n:
			var q := Vector2(ix * PAS - RAYON, iz * PAS - RAYON)
			var haut := _sommet(q)
			var bosses := _b.get_noise_2d(q.x * 3.0, q.y * 3.0) * 0.16
			var bord := smoothstep(61.0, 52.0, q.length())
			var dalle := lerpf(-1.2, 0.28 + bosses, bord)
			var creux_au_sol := _creux(q, 0.0)
			for iy in ny:
				var y := bas + iy * PAS
				var d := y - dalle
				if d > 0.0 and (y < haut + 3.0 or creux_au_sol < 5.0):
					var roche := (y - haut) * 0.55 + _b.get_noise_3d(q.x * 1.7, y * 2.2, q.y * 1.7) * 1.6
					if creux_au_sol < 5.0:
						# Toujours au moins trois mètres de roche au-dessus des salles
						roche = minf(roche, _creux(q, y) - 3.6 + maxf(q.y - 44.0, 0.0) * 0.6)
						var c := _creux(q, y) + _b.get_noise_3d(q.x * 2.4, y * 2.4 + 50.0, q.y * 2.4) * 1.1
						dedans[(iz * n + ix) * ny + iy] = -c
						roche = maxf(roche, -c)
					d = minf(d, roche)
				elif creux_au_sol < 2.5:
					dedans[(iz * n + ix) * ny + iy] = -creux_au_sol
				f[(iz * n + ix) * ny + iy] = clampf(d, -1.5, 1.5)
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var num := PackedInt32Array()
	num.resize(n * n * ny)
	num.fill(-1)
	var coins := [0, 1, ny, ny + 1, n * ny, n * ny + 1, n * ny + ny, n * ny + ny + 1]
	var dec := [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(1, 0, 1), Vector3(1, 1, 1)]
	var aretes := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	for iz in n - 1:
		for ix in n - 1:
			for iy in ny - 1:
				var i := (iz * n + ix) * ny + iy
				var signes := 0
				for k in 8:
					if f[i + coins[k]] < 0.0:
						signes += 1
				if signes == 0 or signes == 8:
					continue
				var somme := Vector3.ZERO
				var nb := 0
				for a: Array in aretes:
					var va := f[i + coins[a[0]]]
					var vb := f[i + coins[a[1]]]
					if (va < 0.0) != (vb < 0.0):
						somme += (dec[a[0]] as Vector3).lerp(dec[a[1]], va / (va - vb))
						nb += 1
				num[i] = pts.size()
				var p := (Vector3(ix, iy, iz) + somme / nb) * PAS + Vector3(-RAYON, bas, -RAYON)
				var v := Vector2(p.x, p.z)
				var c := smoothstep(-1.6, -0.3, dedans[i]) * smoothstep(58.0, 47.0, v.length())
				cols.append(Color(c, 0, 0))
				v = v.rotated(rot)
				pts.append(Vector3(v.x, p.y, v.y))
	var ind := PackedInt32Array()
	var normales := PackedVector3Array()
	normales.resize(pts.size())
	var pas := [ny, 1, n * ny]           # x, y, z
	for iz in range(1, n - 1):
		for ix in range(1, n - 1):
			for iy in range(1, ny - 1):
				var i := (iz * n + ix) * ny + iy
				var plein := f[i] < 0.0
				for axe in 3:
					if plein == (f[i + pas[axe]] < 0.0):
						continue
					var u: int = pas[(axe + 1) % 3]
					var v: int = pas[(axe + 2) % 3]
					var a := num[i - u - v]
					var b := num[i - v]
					var c := num[i]
					var d := num[i - u]
					if a < 0 or b < 0 or c < 0 or d < 0:
						continue
					# Sens des triangles : la face regarde du plein vers le vide
					var q := [a, c, b, a, d, c] if plein else [a, b, c, a, c, d]
					ind.append_array(q)
					var nn := (pts[q[2]] - pts[q[0]]).cross(pts[q[1]] - pts[q[0]]) + (pts[q[5]] - pts[q[3]]).cross(pts[q[4]] - pts[q[3]])
					for s in [a, b, c, d]:
						normales[s] += nn
	for i in normales.size():
		normales[i] = normales[i].normalized()
	return [pts, normales, cols, ind]
