class_name Carte
extends Control
## Carte du monde sur parchemin : lieux connus, quêtes, base, animaux, joueurs, et le marqueur que pose le joueur.

const IMPORTANCE := ["ville", "metropole", "village", "arene", "aerodrome", "grotte", "camp", "nid", "infeste", "repaire", "bagne", "bivouac", "ruine", "isole"]
## Teinte de chaque signe ; le dessin porte le même nom que le type de lieu.
const COULEURS := {"arene": Color(0.96, 0.56, 0.36), "ville": Color(1.0, 0.80, 0.40), "metropole": Color(0.72, 0.77, 0.88), "village": Color(1.0, 0.80, 0.40), "aerodrome": Color(0.55, 0.85, 0.98), "grotte": Color(0.79, 0.57, 1.0), "nid": Color(0.66, 0.50, 0.80),
	"camp": Color(0.97, 0.38, 0.30), "infeste": Color(0.70, 0.80, 0.60), "repaire": Color(1.0, 0.56, 0.24), "bagne": Color(0.90, 0.45, 0.50), "bivouac": Color(1.0, 0.93, 0.66), "ruine": Color(0.76, 0.72, 0.64), "isole": Color(0.76, 0.72, 0.64)}
const TAILLES := {"ville": 40.0, "metropole": 44.0, "village": 31.0, "camp": 31.0, "grotte": 31.0, "ruine": 22.0, "isole": 19.0}      # 28 pour les autres
const PETITS := ["ruine", "isole"]
const MIENS := Color(0.55, 0.95, 0.92)              # ce qui appartient au joueur
const LEGENDE := [
	["Quêtes", [["quete", "Quête principale"], ["annexe", "Quête annexe"], ["appel", "Appel à l'aide"]]],
	["À toi", [["joueur", "Toi et tes amis"], ["marqueur", "Ton marqueur"], ["base", "Ta base"], ["patte", "Tes animaux"], ["vehicule", "Tes véhicules"], ["sac", "Un sac perdu"]]],
	["Lieux", [["ville", "Ville"], ["village", "Village"], ["arene", "Arène"], ["bivouac", "Bivouac"], ["aerodrome", "Aérodrome"], ["metropole", "Ville en ruine"], ["ruine", "Hameau en ruine"], ["isole", "Maison isolée"]]],
	["Dangers", [["camp", "Camp de zombies"], ["infeste", "Village de zombies"], ["nid", "Nid de zombies"], ["grotte", "Grotte et son monstre"], ["repaire", "Repaire de pillards"], ["bagne", "Camp d'esclaves"]]]]
const CONNUS := ["refuge", "camp", "hauteroche", "bivouac_0"]        # lieux dont on a entendu parler dès le début
const FICHIER := "user://decouvertes.cfg"

var monde: Monde
var decouverts := {}
var zoom := 1.0
var milieu := Vector2.ZERO        # point du monde au centre de la carte
var _tex: ImageTexture
var _fil: Thread
var _largeurs := {}              # nom écrit -> largeur
var _fond: Control
var marqueur = null              # Vector3 posé par le joueur, ou rien
var _lu := false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Le terrain se dessine à part, dessous : lui seul est vieilli en parchemin
	_fond = Control.new()
	_fond.show_behind_parent = true
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/carte.gdshader")
	mat.set_shader_parameter("papier", Style.texture("papier_carte"))
	_fond.material = mat
	_fond.draw.connect(_dessiner_fond)
	add_child(_fond)


func _exit_tree() -> void:
	if _fil:
		_fil.wait_to_finish()


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()
		_fond.queue_redraw()


## Molette pour zoomer, glisser pour se déplacer, clic droit pour poser ou retirer le marqueur.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var avant := _depuis(e.position)
		zoom = clampf(zoom * (1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, 10.0)
		milieu += avant - _depuis(e.position)
		_borner()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and _tex:
		if marqueur is Vector3 and Rect2(_vers(marqueur) - Vector2(17, 36), Vector2(34, 40)).has_point(e.position):
			marquer(null)
		else:
			var p := _depuis(e.position).clamp(-Vector2.ONE * monde.gen.demi, Vector2.ONE * monde.gen.demi)
			marquer(Vector3(p.x, 0, p.y))
		Sons.jouer("clic")
		accept_event()
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		milieu -= e.relative / _echelle()
		_borner()


func _borner() -> void:
	var m := monde.gen.demi * (1.0 - 1.0 / zoom)
	milieu = milieu.clamp(-Vector2.ONE * m, Vector2.ONE * m)


func _cle() -> String:
	return "%d_%s" % [monde.gen.graine, Reseau.sauvegarde.validate_filename()]


## Pose le marqueur ici, ou le retire (null). Il est gardé avec les découvertes de cette partie.
func marquer(ou: Variant) -> void:
	marqueur = ou
	if Reseau.sauvegarde == "":
		return
	var cfg := ConfigFile.new()
	cfg.load(FICHIER)
	cfg.set_value("marqueurs", _cle(), ou)      # une valeur nulle efface la clé
	cfg.save(FICHIER)


## Une ville hostile est en rouge, une ville alliée en vert.
func couleur(l: Dictionary) -> Color:
	if monde.local and l.get("faction", "") != "" and l["type"] in ["ville", "village"]:
		var lien := Factions.relation_de(monde.local.fiche, l["faction"])
		if lien <= Factions.HOSTILE:
			return Color(1.0, 0.36, 0.28)
		if lien >= Factions.ALLIE:
			return Color(0.58, 0.90, 0.40)
	return COULEURS.get(l["type"], Color.WHITE)


## Dessin d'un type de lieu ; un type qui n'a pas encore le sien prend celui d'une ruine.
static func signe(type: String) -> String:
	return type if COULEURS.has(type) else "ruine"


func reperer() -> void:
	if monde.local == null:
		return
	if not _lu:
		_lu = true
		var cfg := ConfigFile.new()
		cfg.load(FICHIER)
		if cfg.has_section_key("marqueurs", _cle()):
			marqueur = cfg.get_value("marqueurs", _cle())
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


func _dessiner_fond() -> void:
	_fond.draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.13, 0.16))
	if _tex:
		var c := monde.gen.taille * _echelle()
		_fond.draw_texture_rect(_tex, Rect2(_vers(Vector3(-monde.gen.demi, 0, -monde.gen.demi)), Vector2(c, c)), false)


## Un signe centré sur ce point ; « pied » : c'est son bas qui touche le point.
func _signe(nom: String, p: Vector2, cote: float, c := Color.WHITE, pied := false) -> void:
	draw_texture_rect(Style.picto(nom), Rect2(p - Vector2(cote / 2, cote * (0.94 if pied else 0.5)), Vector2(cote, cote)), false, c)


func _ecrire(p: Vector2, t: String, taille: int, c := Style.ENCRE, bord := Color(0.96, 0.90, 0.76, 0.85)) -> void:
	draw_string_outline(Style.police_titre(), p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 6, bord)
	draw_string(Style.police_titre(), p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)


func _largeur(t: String) -> float:
	if not _largeurs.has(t):
		_largeurs[t] = Style.police_titre().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	return _largeurs[t]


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
			_ecrire(size / 2 - Vector2(95, 0), "La carte se dessine...", 22)
			return
		_tex = ImageTexture.create_from_image(_fil.wait_to_finish())
		_fil = null
	var vue := Rect2(Vector2.ZERO, size)
	var souris := get_local_mouse_position()
	var sous := ["", 15.0, Vector2.ZERO]           # ce que montre la souris : nom, distance, place
	var viser := func(nom: String, p: Vector2) -> void:
		if p.distance_to(souris) < sous[1]:
			sous[0] = nom
			sous[1] = p.distance_to(souris)
			sous[2] = p
	_dessiner_bases()
	# Les lieux importants par-dessus les autres
	var ordre := decouverts.keys()
	ordre.sort_custom(func(a, b): return IMPORTANCE.find(monde.gen.lieux[a]["type"]) < IMPORTANCE.find(monde.gen.lieux[b]["type"]))
	var k := clampf(0.68 + zoom * 0.11, 0.78, 1.15) if monde.grand else 1.0
	var services: Array = monde.local.fiche.get("annexes", []) if monde.local else []
	for n in range(ordre.size() - 1, -1, -1):
		var l: Dictionary = monde.gen.lieux[ordre[n]]
		var p := _vers(l["pos"])
		if not vue.grow(30).has_point(p):
			continue
		viser.call(l["nom"], p)
		if monde.grand and l["type"] in PETITS and zoom < 2.0:      # de loin, un simple point
			draw_circle(p, 4.0, Style.ENCRE, true, -1, true)
			draw_circle(p, 2.6, COULEURS[l["type"]], true, -1, true)
			continue
		var cote: float = TAILLES.get(l["type"], 28.0) * k
		_signe(signe(l["type"]), p, cote, couleur(l))
		# On y propose des services : un petit point d'interrogation
		if l["type"] == "bivouac" and not monde.annexes.parti(l["id"]) and services.size() < Annexes.MAX_SERVICES and not services.any(func(q): return q["donneur"] == l["id"]):
			_signe("annexe", p + Vector2(cote, -cote) * 0.4, 17.0 * k)
	# Leurs noms : ceux qui en recouvriraient un plus important attendent qu'on zoome
	var pris: Array[Rect2] = []
	for i: int in ordre:
		var l: Dictionary = monde.gen.lieux[i]
		var p := _vers(l["pos"])
		if not vue.has_point(p) or (monde.grand and l["type"] in PETITS and zoom < (2.0 if l["type"] == "ruine" else 3.5)):
			continue
		var bas: float = TAILLES.get(l["type"], 28.0) * k / 2
		var r := Rect2(p.x - _largeur(l["nom"]) / 2, p.y + bas - 1, _largeur(l["nom"]), 17)
		if pris.any(func(q: Rect2): return q.intersects(r)):
			continue
		pris.append(r)
		_ecrire(r.position + Vector2(0, 13), l["nom"], 16)
	# Les portes des grottes à carte d'accès, de la couleur de leur carte ; celle de la ville souterraine reste secrète
	for x: Dictionary in monde.gen.entrees:
		var niveau := monde.sous_sols.par_id(x["niveau"])
		if niveau == null or (niveau.id == "ville" and not monde.sous_sols.ville_ouverte):
			continue
		var p := _vers(x["pos"])
		if vue.has_point(p):
			draw_rect(Rect2(p - Vector2(9, 9), Vector2(18, 18)), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(p - Vector2(7, 7), Vector2(14, 14)), DB.CARTES_ACCES[niveau.carte])
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 10)), Color(0, 0, 0, 0.85))
			viser.call(niveau.nom, p)
	# Ce qui bouge
	for e: Entite in monde.entites.liste.values():
		if e is Animal and monde.local and e.maitre == monde.local.ident:
			var p := _vers(e.global_position)
			_signe("patte", p, 20, MIENS if e.soin == "" else (Style.ROUGE if e.soin == "inconscient" else Style.VERT))
			viser.call(e.nom + (", inconscient" if e.soin == "inconscient" else ""), p)
		elif e is Sac and e.donnees.get("joueur", false):
			_signe("sac", _vers(e.global_position), 26, MIENS)
			viser.call("Sac perdu", _vers(e.global_position))
		elif e is Vehicule and monde.local and e.proprio == monde.local.ident and not e.occupe():
			_signe("vehicule", _vers(e.global_position), 22, MIENS)
			viser.call(e.nom, _vers(e.global_position))
	if monde.local:
		for q: Dictionary in services:
			_signe("annexe", _vers(q["ou"]), 38, Color.WHITE, true)
			viser.call("Retourne voir " + q["nom"] if q["fini"] else q["titre"], _vers(q["ou"]) - Vector2(0, 18))
		# Réservé à l'histoire : même forme que les services (« ou », « court », « titre »)
		for q: Dictionary in monde.local.fiche.get("principales", []):
			_signe("quete", _vers(q["ou"]), 44, Color.WHITE, true)
			viser.call(q["titre"], _vers(q["ou"]) - Vector2(0, 20))
		if monde.local.fiche.get("appel") is Vector3:
			_signe("appel", _vers(monde.local.fiche["appel"]), 30)
			viser.call("Quelqu'un appelle à l'aide", _vers(monde.local.fiche["appel"]))
	if marqueur is Vector3:
		var p := _vers(marqueur)
		_signe("marqueur", p, 38, Color.WHITE, true)
		if monde.local:
			var d: Vector3 = marqueur - monde.sous_sols.surface(monde.local)
			viser.call("Ton marqueur, à %d m" % roundi(Vector2(d.x, d.z).length()), p - Vector2(0, 18))
	for e: Entite in monde.entites.liste.values():
		if e is Joueur and (e.local or not monde.pvp):       # en PvP, à chacun de trouver les autres
			var a: float = -e.rotation.y if not e.local else -(e.lacet + PI)
			draw_set_transform(_vers(monde.sous_sols.surface(e)), a + PI)
			_signe("joueur", Vector2.ZERO, 30, Color.WHITE if e.local else MIENS)
			draw_set_transform(Vector2.ZERO)
	# Bord usé, puis le nom de ce qu'on vise
	for n in 14:
		draw_rect(vue.grow(-n - 0.5), Color(0.13, 0.08, 0.04, 0.75 * pow(1.0 - n / 14.0, 1.6)), false, 1.0)
	if sous[0] != "" and vue.has_point(souris):
		var l := _largeur(sous[0]) + 24
		var p: Vector2 = sous[2] + Vector2(-l / 2, -52)
		p = p.clamp(Vector2(4, 4), Vector2(maxf(size.x - l - 4, 4), size.y - 34))
		draw_style_box(Style.plaque(), Rect2(p, Vector2(l, 32)))
		draw_string(Style.police_titre(), p + Vector2(12, 21), sous[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.TEXTE)


## Chaque construction est un point ; un drapeau marque chaque base (lit, coffre ou établi loin du drapeau précédent).
func _dessiner_bases() -> void:
	var drapeaux: Array[Vector3] = []
	for s: Dictionary in monde.structures.pieces.values():
		var o: Vector3 = s["t"].origin
		draw_rect(Rect2(_vers(o) - Vector2.ONE * 1.5, Vector2.ONE * 3), Color(0.35, 0.12, 0.05))
		if s["type"] in ["lit", "coffre", "etabli"] and not drapeaux.any(func(d: Vector3): return d.distance_to(o) < 90.0):
			drapeaux.append(o)
	for d in drapeaux:
		_signe("base", _vers(d) + Vector2(9, 0), 32, MIENS, true)


## Colonne à droite de la carte : à quoi correspond chaque signe.
static func legende() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.matiere("papier", 18, 20))
	p.custom_minimum_size.x = 250
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	for g: Array in LEGENDE:
		v.add_child(Style.label(g[0], 18, Style.ENCRE_ROUGE, true))
		for x: Array in g[1]:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 9)
			var i := Style.image_picto(x[0], 23)
			i.modulate = COULEURS.get(x[0], MIENS if x[0] in ["base", "patte", "vehicule", "sac"] else Color.WHITE)
			h.add_child(i)
			h.add_child(Style.label(x[1], 15, Style.ENCRE))
			v.add_child(h)
	var aide := Style.label("Villes : vert alliées, rouge hostiles.\nClic droit : poser ou ôter le marqueur.\nMolette : zoomer. Glisser : bouger.", 13, Style.ENCRE_DOUCE)
	aide.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	v.add_child(aide)
	return p
