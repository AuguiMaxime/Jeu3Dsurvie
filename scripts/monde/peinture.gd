class_name Peinture
extends RefCounted
## Sols peints dans l'éditeur, par cases de 2 m : une grille par carte (surface, chaque carte souterraine).
## La matière du sol la lit comme une image. Les numéros sont enregistrés dans les cartes : ne jamais les changer.

const CASE := 2.0
const TUILE := 32
## Moins de 10 : matières naturelles, aux bords irréguliers. À partir de 10 : sols construits, aux bords droits.
const SOLS := {"Herbe": 1, "Sable": 2, "Terre": 3, "Neige": 4, "Boue": 5, "Gravier": 6, "Roche": 7,
	"Carrelage de labo": 10, "Carrelage blanc": 11, "Parquet de maison": 12, "Béton": 13, "Plaques de métal": 14, "Bitume": 15}

var coin := Vector2.ZERO
var cote := 0
var cases := PackedByteArray()        # vide tant que rien n'est peint
var _tex: ImageTexture


func _init(c := Vector2.ZERO, taille := 0.0) -> void:
	coin = c
	cote = ceili(taille / CASE)


func en(x: float, z: float) -> int:
	if cases.is_empty():
		return 0
	var c := Vector2i(((Vector2(x, z) - coin) / CASE).floor())
	return cases[c.y * cote + c.x] if c.x >= 0 and c.y >= 0 and c.x < cote and c.y < cote else 0


## Peint un disque. Note dans « avant » ce que chaque case contenait.
func peindre(p: Vector2, rayon: float, sorte: int, avant: Dictionary) -> void:
	if cases.is_empty():
		if sorte == 0:
			return
		cases.resize(cote * cote)
	var q := (p - coin) / CASE
	var r := rayon / CASE
	for y in range(maxi(floori(q.y - r), 0), mini(floori(q.y + r), cote - 1) + 1):
		for x in range(maxi(floori(q.x - r), 0), mini(floori(q.x + r), cote - 1) + 1):
			var i := y * cote + x
			if cases[i] != sorte and (Vector2(x + 0.5, y + 0.5).distance_to(q) <= r or Vector2i(x, y) == Vector2i(q.floor())):
				if not avant.has(i):
					avant[i] = cases[i]
				cases[i] = sorte


## Tuiles qui contiennent quelque chose.
func exporter() -> Dictionary:
	var r := {}
	if cases.is_empty():
		return r
	for ty in ceili(cote / float(TUILE)):
		for tx in ceili(cote / float(TUILE)):
			var t := PackedByteArray()
			for y in range(ty * TUILE, mini((ty + 1) * TUILE, cote)):
				var ligne := cases.slice(y * cote + tx * TUILE, y * cote + mini((tx + 1) * TUILE, cote))
				ligne.resize(TUILE)
				t.append_array(ligne)
			if t.count(0) != t.size():
				t.resize(TUILE * TUILE)
				r[Vector2i(tx, ty)] = t
	return r


func importer(d: Dictionary) -> void:
	if d.is_empty():
		return
	cases.resize(cote * cote)
	for c: Vector2i in d:
		var t: PackedByteArray = d[c]
		for k in t.size():
			var x := c.x * TUILE + k % TUILE
			var y := c.y * TUILE + k / TUILE
			if t[k] and x < cote and y < cote:
				cases[y * cote + x] = t[k]


## Donne la grille à une matière du sol, et la met à jour.
func montrer(m: ShaderMaterial) -> void:
	if m == null or cases.is_empty():
		return
	var img := Image.create_from_data(cote, cote, false, Image.FORMAT_R8, cases)
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
	m.set_shader_parameter("peints", _tex)
	m.set_shader_parameter("peint_coin", coin)
	m.set_shader_parameter("peint_cote", cote)
	for t in ["beton_sol", "carrelage", "parquet"]:
		m.set_shader_parameter(t + "_c", load("res://assets/textures/ville/%s_c.webp" % t))
