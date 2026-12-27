class_name Refuge
extends RefCounted
## Où se tiennent les habitants du refuge, leurs étals et la boutique de blobs.
## D'ordinaire à leur place habituelle. Si la carte dessinée dans l'éditeur ou une construction des joueurs la couvre,
## ce sont eux qui se poussent : rien de ce qui a été posé à la main ne bouge.
## L'hôte choisit au chargement et envoie le résultat aux invités.

const BOUTIQUE := Vector2(7.5, -11.5)                 # depuis le centre du refuge
const SOL_BOUTIQUE := Rect2(-2.9, -2.65, 5.8, 5.4)    # place au sol, façade vers +Z
const SOL_ETAL := Rect2(-1.9, -0.6, 3.8, 2.6)         # le marchand et son étal devant lui
const SOL_PERSONNE := Rect2(-0.6, -0.6, 1.2, 1.2)
const DEVANT := 2.4                                   # à laisser libre devant une boutique, un étal ou une porte
const PORTEE := 48.0


## {nom de rôle ou "boutique" : [position, rotation]}. pieces : positions des constructions des joueurs.
static func choisir(gen: Generateur, pieces: Array) -> Dictionary:
	var l: Dictionary = {}
	for x: Dictionary in gen.lieux:
		if x["type"] == "village":
			l = x
			break
	var c := Vector2(l["pos"].x, l["pos"].z)
	var r := {}
	var fixes := []        # ce qui était là d'origine : n'oblige personne à bouger, mais on ne va pas s'y mettre
	var poses := []        # ce qui a été posé à la main
	_obstacles(gen, c, fixes, poses)
	for p: Vector3 in pieces:
		if Vector2(p.x, p.z).distance_to(c) < PORTEE and absf(p.y - l["pos"].y) < 6.0:
			poses.append(_coins(Rect2(-1.2, -1.2, 2.4, 2.4), Vector2(p.x, p.z), 0.0))
	var a_placer := {"boutique": [BOUTIQUE, 0.0, SOL_BOUTIQUE, true]}
	for h: Dictionary in Histoire.HABITANTS:
		if h["role"] != "zora":
			var etal: bool = h.has("etal") or h["role"] == "basile"
			a_placer[h["role"]] = [h["pos"], h["rot"], SOL_ETAL if etal else SOL_PERSONNE, etal]
	var genes := []
	for nom: String in a_placer:
		var x: Array = a_placer[nom]
		var sol := _coins(x[2], c + x[0], x[1])
		if _touche(sol, poses):
			genes.append(nom)
		else:
			r[nom] = [c + x[0], x[1]]
			fixes.append(_coins(_avec_devant(x[2]) if x[3] else x[2], c + x[0], x[1]))
	if not genes.is_empty():
		var pris := fixes + poses
		for i in gen.nat_pos.size():
			var q := Vector2(gen.nat_pos[i].x, gen.nat_pos[i].z)
			if gen.nat_type[i] in ["arbre", "rocher"] and q.distance_to(c) < PORTEE:
				pris.append(_coins(Rect2(-0.8, -0.8, 1.6, 1.6), q, 0.0))
		pris.append(_coins(Rect2(-2, -2, 4, 4), Vector2(gen.depart.x, gen.depart.z), 0.0))
		for nom: String in genes:
			var x: Array = a_placer[nom]
			r[nom] = _chercher(gen, c, minf(l["rayon"], PORTEE) - 6.0, x, pris)
			pris.append(_coins(_avec_devant(x[2]) if x[3] else x[2], r[nom][0], r[nom][1]))
	for nom: String in r:
		var q: Vector2 = r[nom][0]
		r[nom] = [Vector3(q.x, gen.hauteur(q.x, q.y), q.y), r[nom][1]]
	# Zora tient la boutique : elle la suit
	var t := Transform3D(Basis(Vector3.UP, r["boutique"][1]), r["boutique"][0])
	r["zora"] = [t * Boutiques.COMPTOIR, r["boutique"][1]]
	return r


## Met la boutique et l'étal de Basile, qui font partie du décor, là où ils ont été choisis. Leur numéro ne change pas.
static func appliquer(gen: Generateur) -> void:
	var b: Array = gen.refuge["boutique"]
	var basile: Array = gen.refuge["basile"]
	gen.enclos = b[0]
	var devant: Vector3 = basile[0] + Basis(Vector3.UP, basile[1]) * Vector3(0, 0, 0.9)
	var etal := {}
	for d: Dictionary in gen.decors:
		if d.has("source"):
			continue
		if d["modele"] == "#enclos_blobs":
			d["pos"] = b[0]
			d["rot"] = b[1]
		elif d["modele"] == "#etal" and d["pos"].distance_to(devant) < PORTEE and (etal.is_empty() or d["pos"].distance_to(devant) < etal["pos"].distance_to(devant)):
			etal = d
	if not etal.is_empty():
		etal["pos"] = Vector3(devant.x, gen.hauteur(devant.x, devant.z), devant.z)
		etal["rot"] = basile[1]


static func _avec_devant(r: Rect2) -> Rect2:
	return r.grow_side(SIDE_BOTTOM, DEVANT)


## Le même rectangle, tourné et posé dans le monde.
static func _coins(r: Rect2, p: Vector2, rot: float) -> PackedVector2Array:
	return Transform2D(-rot, p) * PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


static func _touche(a: PackedVector2Array, autres: Array) -> bool:
	return autres.any(func(b: PackedVector2Array): return not Geometry2D.intersect_polygons(a, b).is_empty())


static func _obstacles(gen: Generateur, c: Vector2, fixes: Array, poses: Array) -> void:
	var batis := gen.batiments.duplicate()
	if gen is GenerateurMonde:
		batis.append_array(gen.tours)
	for d: Dictionary in batis:
		var p := Vector2(d["pos"].x, d["pos"].z)
		if p.distance_to(c) < PORTEE + 12.0:
			var taille := Vector2(d["t"]["l"], d["t"]["p"]) if d.has("t") else Vector2(Tour.L, Tour.P)
			(poses if d.has("source") else fixes).append(_coins(_avec_devant(Rect2(-taille / 2, taille).grow(0.4)), p, d["rot"]))
	for d: Dictionary in gen.decors + gen.caisses:
		var p := Vector2(d["pos"].x, d["pos"].z)
		if p.distance_to(c) > PORTEE or (d.get("modele", "") in ["#enclos_blobs", "#etal"] and not d.has("source")):
			continue
		var place := Rect2(-0.6, -0.6, 1.2, 1.2)
		if d.has("modele"):
			var b: AABB = (Pieces.obtenir(d["modele"])["maille"] if d["modele"].begins_with("#") else Modeles.maille(d["modele"])).get_aabb()
			place = Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
			place = Rect2(place.position * d["ech"], place.size * d["ech"])
		(poses if d.has("source") and d.get("solide", true) else fixes).append(_coins(place, p, d["rot"]))
	if gen is GenerateurMonde:
		for d: Dictionary in gen.vehicules_poses:
			var p := Vector2(d["pos"].x, d["pos"].z)
			if p.distance_to(c) < PORTEE:
				poses.append(_coins(Rect2(-1.2, -2.6, 2.4, 5.2), p, d["rot"]))


## La place libre la plus proche de l'habituelle, tournée comme avant ou vers le centre du refuge.
static func _chercher(gen: Generateur, c: Vector2, rayon: float, x: Array, pris: Array) -> Array:
	var voulu: Vector2 = c + x[0]
	var sol: Rect2 = (_avec_devant(x[2]) if x[3] else x[2]).grow(0.5)
	var choix := []
	for i in range(-int(rayon), int(rayon) + 1):
		for k in range(-int(rayon), int(rayon) + 1):
			var q := c + Vector2(i, k)
			if q.distance_to(c) < rayon:
				choix.append([q.distance_to(voulu), q])
	choix.sort_custom(func(a, b): return a[0] < b[0])
	for e: Array in choix:
		var q: Vector2 = e[1]
		var h := gen.hauteur(q.x, q.y)
		for rot: float in [x[1], atan2(c.x - q.x, c.y - q.y)]:
			var coins := _coins(sol, q, rot)
			if not _touche(coins, pris) and Array(coins).all(func(v: Vector2): return absf(gen.hauteur(v.x, v.y) - h) < 0.35):
				return [q, rot]
	return [voulu, x[1]]        # refuge entièrement couvert : faute de mieux, à sa place
