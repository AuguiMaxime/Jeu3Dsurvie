class_name Carte
extends Control
## Carte de l'île avec les lieux connus, la base, les animaux et les joueurs.

const IMPORTANCE := ["ville", "metropole", "village", "aerodrome", "grotte", "camp", "nid", "infeste", "repaire", "bivouac", "ruine", "isole"]
const COULEURS := {"village": Color(0.55, 0.78, 0.42), "camp": Color(0.86, 0.30, 0.24), "ruine": Color(0.66, 0.64, 0.58), "ville": Color(0.95, 0.72, 0.32), "metropole": Color(0.62, 0.66, 0.74), "grotte": Color(0.74, 0.52, 0.95), "aerodrome": Color(0.55, 0.80, 0.90),
	"nid": Color(0.70, 0.42, 0.72), "infeste": Color(0.80, 0.42, 0.26), "repaire": Color(0.90, 0.24, 0.42), "bivouac": Color(0.98, 0.86, 0.50), "isole": Color(0.60, 0.57, 0.50)}
const PETITS := ["ruine", "isole"]
const CONNUS := ["refuge", "camp", "hauteroche", "bivouac_0"]        # lieux dont on a entendu parler dès le début
const FICHIER := "user://decouvertes.cfg"

var monde: Monde
var decouverts := {}
var zoom := 1.0
var milieu := Vector2.ZERO        # point du monde au centre de la carte
var _tex: ImageTexture
var _fil: Thread
var _noms := {}
var _lu := false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _exit_tree() -> void:
	if _fil:
		_fil.wait_to_finish()


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## Molette pour zoomer, glisser pour se déplacer.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var avant := _depuis(e.position)
		zoom = clampf(zoom * (1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, 10.0)
		milieu += avant - _depuis(e.position)
		_borner()
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		milieu -= e.relative / _echelle()
		_borner()


func _borner() -> void:
	var m := monde.gen.demi * (1.0 - 1.0 / zoom)
	milieu = milieu.clamp(-Vector2.ONE * m, Vector2.ONE * m)


func _cle() -> String:
	return "%d_%s" % [monde.gen.graine, Reseau.sauvegarde.validate_filename()]


func reperer() -> void:
	if monde.local == null:
		return
	if not _lu:
		_lu = true
		var cfg := ConfigFile.new()
		cfg.load(FICHIER)
		# Autrefois notés par numéro : ceux d'après le remplissage de la carte ont pu changer
		var stables: int = monde.gen.nb_avant.get("lieux", 0) if monde.grand else monde.gen.lieux.size()
		for i: int in cfg.get_value("lieux", _cle(), []):
			if i < stables:
				decouverts[i] = true
		var noms: Array = cfg.get_value("noms", _cle(), [])
		for i in monde.gen.lieux.size():
			if monde.gen.lieux[i].get("id", "") in noms:
				decouverts[i] = true
	var avant := decouverts.size()
	var ici := monde.local.global_position
	for i in monde.gen.lieux.size():
		if decouverts.has(i):
			continue
		var l: Dictionary = monde.gen.lieux[i]
		if monde.grand:
			if l["id"] in CONNUS or l["id"] in monde.local.fiche.get("reperes", []):
				decouverts[i] = true
			elif l["pos"].distance_to(ici) < l["rayon"] + (60.0 if not l["type"] in ["ville", "village", "metropole", "aerodrome"] else 160.0):
				decouverts[i] = true
				monde.interface.message("Lieu découvert : " + l["nom"])
		elif l["type"] != "ruine" or l["pos"].distance_to(ici) < 70.0:
			decouverts[i] = true
	if decouverts.size() != avant and Reseau.sauvegarde != "":
		var cfg := ConfigFile.new()
		cfg.load(FICHIER)
		cfg.set_value("noms" if monde.grand else "lieux", _cle(), decouverts.keys().map(func(i): return monde.gen.lieux[i]["id"]) if monde.grand else decouverts.keys())
		cfg.save(FICHIER)


## Dessine la carte vue du ciel. Se fait à côté du jeu : une à deux secondes pour les 4 km.
static func fabriquer(gen: Generateur) -> Image:
	var pas := 2 if gen.points > 1100 else 1
	var n := (gen.points - 1) / pas + 1
	var o := PackedByteArray()
	o.resize(n * n * 3)
	var h := gen.hauteurs
	var grand := gen is GenerateurMonde
	for z in n:
		for x in n:
			var i := z * pas * gen.points + x * pas
			var y := h[i]
			var c: Color
			if y < 0.0:
				c = Color(0.16, 0.25, 0.28).lerp(Color(0.08, 0.13, 0.16), clampf(-y / 9.0, 0, 1))
			else:
				c = Color(0.30, 0.36, 0.21).lerp(Color(0.52, 0.49, 0.42), clampf((y - 6.0) / 50.0, 0, 1))
				if grand:
					var m := gen.milieux(x * pas * Generateur.PAS - gen.demi, z * pas * Generateur.PAS - gen.demi)
					var reste := 1.0 - m.x - m.y - m.z - m.w
					c = Color(c.r * reste + 0.80 * m.x + 0.72 * m.y + 0.24 * m.z + 0.42 * m.w, c.g * reste + 0.84 * m.x + 0.58 * m.y + 0.27 * m.z + 0.41 * m.w, c.b * reste + 0.88 * m.x + 0.36 * m.y + 0.15 * m.z + 0.38 * m.w)
				if y < 1.4:
					c = c.lerp(Color(0.62, 0.56, 0.40), 0.6)
				if x > 0 and z > 0:
					var d := (y - h[i - pas * gen.points - pas]) / pas
					c = c.lightened(clampf(d * 0.09, 0, 0.3)) if d >= 0.0 else c.darkened(clampf(-d * 0.11, 0, 0.45))
			if grand:
				var r: float = gen.masque_route[i] / 255.0
				if r > 0.2:
					c = c.lerp(Color(0.16, 0.14, 0.12), r * 0.8)
			var k := (z * n + x) * 3
			o[k] = int(c.r * 255.0)
			o[k + 1] = int(c.g * 255.0)
			o[k + 2] = int(c.b * 255.0)
	for i in gen.nat_type.size():
		if gen.nat_type[i] == "arbre":
			var p := gen.nat_pos[i]
			var k := (int((p.z + gen.demi) / Generateur.PAS / pas) * n + int((p.x + gen.demi) / Generateur.PAS / pas)) * 3
			var s := 0.45 if gen.nat_modele[i].ends_with("@neige") else 0.62
			o[k] = int(lerpf(o[k], 34, s))
			o[k + 1] = int(lerpf(o[k + 1], 56, s))
			o[k + 2] = int(lerpf(o[k + 2], 30, s))
	return Image.create_from_data(n, n, false, Image.FORMAT_RGB8, o)


func _echelle() -> float:
	return minf(size.x, size.y) / monde.gen.taille * zoom


func _vers(p: Vector3) -> Vector2:
	return size / 2 + (Vector2(p.x, p.z) - milieu) * _echelle()


func _depuis(p: Vector2) -> Vector2:
	return (p - size / 2) / _echelle() + milieu


func _draw() -> void:
	if not monde.charge:
		return
	if _tex == null:
		if _fil == null:
			_fil = Thread.new()
			_fil.start(fabriquer.bind(monde.gen))
			if monde.local:
				zoom = 2.5 if monde.grand else 1.0
				var la := monde.sous_sols.surface(monde.local)
				milieu = Vector2(la.x, la.z)
				_borner()
		if _fil.is_alive():
			draw_string(Style.police(600), size / 2 - Vector2(110, 0), "La carte se dessine...", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Style.DOUX)
			return
		_tex = ImageTexture.create_from_image(_fil.wait_to_finish())
		_fil = null
	var c := monde.gen.taille * _echelle()
	draw_texture_rect(_tex, Rect2(_vers(Vector3(-monde.gen.demi, 0, -monde.gen.demi)), Vector2(c, c)), false)
	for s in monde.structures.pieces.values():
		draw_rect(Rect2(_vers(s["t"].origin) - Vector2.ONE * 1.5, Vector2.ONE * 3), Color(1.0, 0.8, 0.45))
	# Les noms les plus importants d'abord : ceux qui les recouvriraient attendent qu'on zoome
	var ordre := decouverts.keys()
	ordre.sort_custom(func(a, b): return IMPORTANCE.find(monde.gen.lieux[a]["type"]) < IMPORTANCE.find(monde.gen.lieux[b]["type"]))
	var pris: Array[Rect2] = []
	for i: int in ordre:
		var l: Dictionary = monde.gen.lieux[i]
		var p := _vers(l["pos"])
		var col: Color = COULEURS[l["type"]]
		# Une ville hostile est en rouge, une ville alliée en vert
		if monde.local and l.get("faction", "") != "" and l["type"] in ["ville", "village"]:
			var lien := Factions.relation_de(monde.local.fiche, l["faction"])
			col = Style.ROUGE if lien <= Factions.HOSTILE else (Style.VERT if lien >= Factions.ALLIE else Style.ACCENT)
		var gros := 3.0 if l["type"] in ["ville", "metropole"] else (-2.0 if l["type"] in PETITS else 0.0)
		draw_circle(p, 8 + gros, Color(0, 0, 0, 0.7))
		draw_circle(p, 6 + gros, col)
		if l["type"] in Monde.REPAIRES:
			draw_line(p - Vector2(3, 3), p + Vector2(3, 3), Color.BLACK, 2)
			draw_line(p - Vector2(3, -3), p + Vector2(3, -3), Color.BLACK, 2)
		if not _noms.has(i):
			_noms[i] = Style.ombre(Style.label(l["nom"], 16, col.lightened(0.35)))
			add_child.call_deferred(_noms[i])
		_noms[i].position = p - Vector2(_noms[i].size.x / 2, 34 + gros)
		_noms[i].visible = (not l["type"] in PETITS or zoom > (2.0 if l["type"] == "ruine" else 3.5) or not monde.grand) and Rect2(Vector2.ZERO, size).has_point(p)
		var r := Rect2(_noms[i].position + Vector2(0, 3), _noms[i].size - Vector2(0, 6))
		if _noms[i].visible and pris.any(func(q: Rect2): return q.intersects(r)):
			_noms[i].visible = false
		if _noms[i].visible:
			pris.append(r)
	# Les portes des grottes à carte d'accès, de la couleur de leur carte ; celle de la ville souterraine reste secrète
	for i in monde.gen.entrees.size():
		var niveau := monde.sous_sols.par_id(monde.gen.entrees[i]["niveau"])
		if niveau == null or (niveau.id == "ville" and not monde.sous_sols.ville_ouverte):
			continue
		var p := _vers(monde.gen.entrees[i]["pos"])
		var col: Color = DB.CARTES_ACCES[niveau.carte]
		draw_rect(Rect2(p - Vector2(9, 9), Vector2(18, 18)), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(p - Vector2(7, 7), Vector2(14, 14)), col)
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 10)), Color(0, 0, 0, 0.85))
		var cle := "entree_%d" % i
		if not _noms.has(cle):
			_noms[cle] = Style.ombre(Style.label(niveau.nom, 16, col.lightened(0.45)))
			add_child.call_deferred(_noms[cle])
		_noms[cle].position = p - Vector2(_noms[cle].size.x / 2, 38)
		_noms[cle].visible = Rect2(Vector2.ZERO, size).has_point(p)
	if monde.local:
		for q: Dictionary in monde.local.fiche.get("annexes", []):
			var ou := _vers(q["ou"])
			var losange := func(r: float) -> PackedVector2Array: return PackedVector2Array([ou + Vector2(0, -r), ou + Vector2(r, 0), ou + Vector2(0, r), ou + Vector2(-r, 0)])
			draw_colored_polygon(losange.call(13.0), Color(0, 0, 0, 0.8))
			draw_colored_polygon(losange.call(10.0), Style.ACCENT)
	for e: Entite in monde.entites.liste.values():
		if e is Animal and monde.local and e.maitre == monde.local.ident:
			var ou := _vers(e.global_position)
			if e.soin == "inconscient":
				draw_circle(ou, 8, Color(0, 0, 0, 0.7))
				draw_line(ou - Vector2(5, 0), ou + Vector2(5, 0), Style.ROUGE, 3)
				draw_line(ou - Vector2(0, 5), ou + Vector2(0, 5), Style.ROUGE, 3)
			else:
				draw_circle(ou, 4, Color(0.45, 0.9, 0.95) if e.soin == "" else Style.VERT)
		elif e is Sac and e.donnees.get("joueur", false):
			draw_circle(_vers(e.global_position), 5, Color(0.4, 0.7, 1.0))
		elif e is Vehicule and monde.local and e.proprio == monde.local.ident and not e.occupe():
			var ou := _vers(e.global_position)
			draw_rect(Rect2(ou - Vector2(6, 4), Vector2(12, 8)), Color(0, 0, 0, 0.75))
			draw_rect(Rect2(ou - Vector2(5, 3), Vector2(10, 6)), Color(1.0, 0.82, 0.35))
		elif e is Joueur:
			var p := _vers(monde.sous_sols.surface(e))
			var a: float = -e.rotation.y if not e.local else -(e.lacet + PI)
			var d := Vector2(0, 1).rotated(a)
			var g := d.orthogonal()
			draw_colored_polygon(PackedVector2Array([p + d * 12, p - d * 7 + g * 7, p - d * 3, p - d * 7 - g * 7]), Color.WHITE if e.local else Color(0.6, 0.85, 1.0))
