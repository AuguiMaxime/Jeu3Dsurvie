class_name Pistes
extends Node
## Cherche un chemin pour les zombies : autour des murs, par les portes et les escaliers.
## Le terrain est sondé à la demande, et la recherche s'étale sur plusieurs images pour ne pas ralentir le jeu.
## On cherche d'abord un passage libre ; faute d'en trouver un, le chemin traverse une construction : le zombie la cassera.

const PAS := 0.5              # taille d'une case
const BUDGET := 1000          # microsecondes par image, pour tous les zombies
const CASES_MAX := 1300       # cases examinées avant de vouloir casser ; le double avant d'abandonner
const MARCHE := 0.55          # hauteur qu'un zombie enjambe
const CASSER := 4.0           # ce que coûte une case de construction, quand il faut casser
const VOISINS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
enum {BOUCHE, LIBRE, CASSABLE, PORTE, OCCUPE}

var monde: Monde
var _file: Array[Recherche] = []
var _sondes := {}             # case -> [état, hauteur] ; oublié souvent, les murs changent
var _fermes: Array = []      # [lieu, secondes] : aucun passage libre n'y mène, inutile de rechercher
var _t := 0.0
var _formes: Array[CapsuleShape3D] = []


class Recherche:
	var qui: Entite
	var vers: Vector3
	var gros: int
	var noeuds := {}          # case -> [coût, case d'avant, hauteur, état, fait]
	var tas := {}             # note arrondie -> cases à voir
	var bas := 0
	var vues := 0
	var meilleur: Vector3i
	var note := INF
	var casser := false       # deuxième essai, à travers les constructions
	var obstacle := false     # le premier essai a buté sur une construction


func _ready() -> void:
	for t: Vector2 in [Vector2(0.34, 1.75), Vector2(0.5, 2.6)]:
		var c := CapsuleShape3D.new()
		c.radius = t.x
		c.height = t.y - 0.45
		_formes.append(c)


## La réponse arrive par `recevoir_piste(points, vers, atteint, casse)`.
func demander(z: Entite, vers: Vector3) -> void:
	for f in _file:
		if f.qui == z:
			return
	var r := Recherche.new()
	r.qui = z
	r.vers = vers
	r.gros = 1 if z.taille > 2.0 else 0
	r.casser = _fermes.any(func(f): return f[0].distance_to(vers) < 2.5)
	_commencer(r)
	_file.append(r)


func _commencer(r: Recherche) -> void:
	r.noeuds.clear()
	r.tas.clear()
	r.vues = 0
	r.note = INF
	var p := r.qui.global_position
	var k := Vector3i(floori(p.x / PAS), roundi(p.y * 2.0), floori(p.z / PAS))
	r.noeuds[k] = [0.0, k, p.y, LIBRE, false]
	r.meilleur = k
	r.bas = _note(r, k, p.y, 0.0)
	r.tas[r.bas] = [k]


func _physics_process(delta: float) -> void:
	_t -= delta
	for f: Array in _fermes:
		f[1] -= delta
	_fermes = _fermes.filter(func(f): return f[1] > 0.0)
	if _t <= 0.0:
		_t = 2.0
		_sondes.clear()
	var fin := Time.get_ticks_usec() + BUDGET
	while not _file.is_empty() and Time.get_ticks_usec() < fin:
		var r := _file[0]
		if not is_instance_valid(r.qui) or r.qui.mort:
			_file.pop_front()
		elif _avancer(r, fin):
			_file.pop_front()


func _loin(r: Recherche, k: Vector3i, y: float) -> float:
	return Vector2((k.x + 0.5) * PAS - r.vers.x, (k.z + 0.5) * PAS - r.vers.z).length() / PAS + maxf(absf(y - r.vers.y) - 1.0, 0.0) * 3.0


func _note(r: Recherche, k: Vector3i, y: float, cout: float) -> int:
	return int((cout + _loin(r, k, y) * 1.5) * 2.0)


## Vrai quand la recherche est terminée.
func _avancer(r: Recherche, fin: int) -> bool:
	while true:
		if r.tas.is_empty() or r.vues >= (CASES_MAX if r.obstacle and not r.casser else CASES_MAX * 2):
			if r.obstacle and not r.casser:
				_fermes.append([r.vers, 5.0])
				r.casser = true
				_commencer(r)
				continue
			_rendre(r, r.meilleur, false)
			return true
		while not r.tas.has(r.bas):
			r.bas += 1
		var pile: Array = r.tas[r.bas]
		var k: Vector3i = pile.pop_back()
		if pile.is_empty():
			r.tas.erase(r.bas)
		var n: Array = r.noeuds[k]
		if n[4]:
			continue
		n[4] = true
		r.vues += 1
		var loin := _loin(r, k, n[2])
		if loin < r.note:
			r.note = loin
			r.meilleur = k
		if loin < 1.6:
			_rendre(r, k, true)
			return true
		for v in VOISINS:
			var s := _sonder(k.x + v.x, k.z + v.y, n[2], r.gros)
			if s[0] == BOUCHE:
				continue
			if s[0] == CASSABLE and not r.casser:
				r.obstacle = true
				continue
			var q := Vector3i(k.x + v.x, roundi(s[1] * 2.0), k.z + v.y)
			var cout: float = n[0] + (1.0 if v.x == 0 or v.y == 0 else 1.414)
			if s[0] == CASSABLE:
				cout += CASSER
			elif s[0] == PORTE:
				cout += 3.0
			elif s[0] == OCCUPE:       # quelqu'un s'y tient : mieux vaut le contourner
				cout += 6.0
			if r.noeuds.has(q) and (r.noeuds[q][4] or r.noeuds[q][0] <= cout):
				continue
			r.noeuds[q] = [cout, k, s[1], s[0], false]
			var f := _note(r, q, s[1], cout)
			if r.tas.has(f):
				r.tas[f].append(q)
			else:
				r.tas[f] = [q]
			r.bas = mini(r.bas, f)
		if Time.get_ticks_usec() >= fin:
			return false
	return false


## Peut-on se tenir dans cette case en venant de la hauteur y ? Renvoie [état, hauteur du sol].
func _sonder(x: int, z: int, y: float, gros: int) -> Array:
	var cle := Vector4i(x, z, roundi(y * 4.0), gros)
	if not _sondes.has(cle):
		_sondes[cle] = _tester(Vector3((x + 0.5) * PAS, y, (z + 0.5) * PAS), gros)
	return _sondes[cle]


func _tester(p: Vector3, gros: int) -> Array:
	var espace := monde.get_world_3d().direct_space_state
	var sol := p.y
	var etat := LIBRE
	var r := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.1, p + Vector3.DOWN * 1.5, 1 | 2))
	if r.is_empty():
		sol = monde.gen.hauteur(p.x, p.z)
		if absf(sol - p.y) > 1.5:
			return [BOUCHE, sol]
	elif r["position"].y - p.y > MARCHE and (r["normal"].y > 0.95 or r["position"].y - p.y > 0.75):
		if not r["collider"].has_meta("sid"):
			return [BOUCHE, sol]
		etat = CASSABLE       # un coffre, un établi
	else:
		sol = r["position"].y
		if r["normal"].y < 0.6:
			return [BOUCHE, sol]
	if sol < -0.8:            # trop profond
		return [BOUCHE, sol]
	var forme := _formes[gros]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.collision_mask = 1 | 2 | 8
	q.transform.origin = Vector3(p.x, sol + 0.45 + forme.height / 2.0, p.z)
	for t: Dictionary in espace.intersect_shape(q, 6):
		var c: Object = t["collider"]
		if c is Entite:
			if etat == LIBRE:
				etat = OCCUPE
		elif c.has_meta("sid"):
			etat = CASSABLE
		elif c.has_meta("battant"):
			if etat != CASSABLE:
				etat = PORTE
		else:
			return [BOUCHE, sol]
	return [etat, sol]


func _rendre(r: Recherche, k: Vector3i, atteint: bool) -> void:
	var cases: Array[Vector3i] = [k]
	var casse := false
	while r.noeuds[k][1] != k:
		casse = casse or r.noeuds[k][3] in [CASSABLE, PORTE]
		k = r.noeuds[k][1]
		cases.append(k)
	cases.reverse()
	var points := PackedVector3Array()
	var i := 0
	while i < cases.size() - 1:
		# On coupe tout droit tant que rien ne gêne
		var saut := 1
		for s: int in [16, 8, 4, 2]:
			if i + s < cases.size() and _ligne(r, cases[i], cases[i + s]):
				saut = s
				break
		i += saut
		points.append(Vector3((cases[i].x + 0.5) * PAS, r.noeuds[cases[i]][2], (cases[i].z + 0.5) * PAS))
	r.qui.recevoir_piste(points, r.vers, atteint, casse)


func _ligne(r: Recherche, a: Vector3i, b: Vector3i) -> bool:
	var y: float = r.noeuds[a][2]
	var n := maxi(absi(b.x - a.x), absi(b.z - a.z)) * 2
	for i in range(1, n + 1):
		var q := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), float(i) / n)
		var s := _sonder(roundi(q.x), roundi(q.y), y, r.gros)
		if s[0] != LIBRE:
			return false
		y = s[1]
	return absf(y - r.noeuds[b][2]) < 0.4
