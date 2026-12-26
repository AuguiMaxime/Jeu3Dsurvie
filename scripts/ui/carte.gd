class_name Carte
extends Control
## Carte de l'île avec les lieux connus, la base, les animaux et les joueurs.

var monde: Monde
var decouverts := {}
var _tex: ImageTexture
var _noms := {}


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func reperer() -> void:
	if monde.local == null:
		return
	for i in monde.gen.lieux.size():
		var l: Dictionary = monde.gen.lieux[i]
		if l["type"] != "ruine" or l["pos"].distance_to(monde.local.global_position) < 70.0:
			decouverts[i] = true


func _fabriquer() -> void:
	var n := Generateur.N
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var h := monde.gen.hauteurs
	for z in range(0, n):
		for x in range(0, n):
			var y := h[z * n + x]
			var c: Color
			if y < 0.0:
				c = Color(0.16, 0.25, 0.28).lerp(Color(0.08, 0.13, 0.16), clampf(-y / 9.0, 0, 1))
			elif y < 1.4:
				c = Color(0.62, 0.56, 0.40)
			else:
				c = Color(0.30, 0.36, 0.21).lerp(Color(0.52, 0.49, 0.42), clampf((y - 6.0) / 32.0, 0, 1))
				if x > 0 and z > 0:
					c = c.lightened(clampf((y - h[(z - 1) * n + x - 1]) * 0.09, -0.3, 0.3)) if y >= h[(z - 1) * n + x - 1] else c.darkened(clampf((h[(z - 1) * n + x - 1] - y) * 0.11, 0, 0.45))
			img.set_pixel(x, z, c)
	for i in range(0, monde.gen.nat_type.size()):
		if monde.gen.nat_type[i] == "arbre":
			var p := monde.gen.nat_pos[i]
			var px := int((p.x + Generateur.DEMI) / Generateur.PAS)
			var pz := int((p.z + Generateur.DEMI) / Generateur.PAS)
			img.set_pixel(px, pz, img.get_pixel(px, pz).lerp(Color(0.13, 0.22, 0.11), 0.75))
	_tex = ImageTexture.create_from_image(img)


func _vers(p: Vector3) -> Vector2:
	var c := minf(size.x, size.y)
	return Vector2((size.x - c) / 2, (size.y - c) / 2) + Vector2(p.x + Generateur.DEMI, p.z + Generateur.DEMI) / Generateur.TAILLE * c


func _draw() -> void:
	if not monde.charge:
		return
	if _tex == null:
		_fabriquer()
	var c := minf(size.x, size.y)
	draw_texture_rect(_tex, Rect2((size.x - c) / 2, (size.y - c) / 2, c, c), false)
	for s in monde.structures.pieces.values():
		draw_rect(Rect2(_vers(s["t"].origin) - Vector2.ONE * 1.5, Vector2.ONE * 3), Color(1.0, 0.8, 0.45))
	for i: int in decouverts:
		var l: Dictionary = monde.gen.lieux[i]
		var p := _vers(l["pos"])
		var col: Color = {"village": Style.VERT, "camp": Style.ROUGE, "ruine": Style.DOUX, "ville": Style.ACCENT}[l["type"]]
		# Une ville hostile est en rouge, une ville alliée en vert
		if l.has("faction") and l["type"] != "camp":
			var r := Factions.relation_de(monde.local.fiche, l["faction"])
			col = Style.ROUGE if r <= Factions.HOSTILE else (Style.VERT if r >= Factions.ALLIE else col)
		draw_circle(p, 8, Color(0, 0, 0, 0.7))
		draw_circle(p, 6, col)
		if l["type"] == "camp":
			draw_line(p - Vector2(3, 3), p + Vector2(3, 3), Color.BLACK, 2)
			draw_line(p - Vector2(3, -3), p + Vector2(3, -3), Color.BLACK, 2)
		if not _noms.has(i):
			_noms[i] = Style.ombre(Style.label(l["nom"], 16, col.lightened(0.35)))
			add_child.call_deferred(_noms[i])
		_noms[i].position = p - Vector2(_noms[i].size.x / 2, 34)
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
		elif e is Joueur:
			var p := _vers(e.global_position)
			var a: float = -e.rotation.y if not e.local else -(e.lacet + PI)
			var d := Vector2(0, 1).rotated(a)
			var g := d.orthogonal()
			draw_colored_polygon(PackedVector2Array([p + d * 12, p - d * 7 + g * 7, p - d * 3, p - d * 7 - g * 7]), Color.WHITE if e.local else Color(0.6, 0.85, 1.0))
