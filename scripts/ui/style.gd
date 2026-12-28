class_name Style
extends RefCounted
## Couleurs, polices et petits composants communs à toute l'interface.

## Bois, cuir, laiton et parchemin. Les textures viennent de tools/textures_interface.py, les pictogrammes de tools/pictos_interface.mjs.

const FOND2 := Color(0.17, 0.125, 0.085, 0.92)
const CASE_ := Color(0.20, 0.15, 0.105, 0.95)
const BORD := Color(0.48, 0.37, 0.23, 0.85)
const TEXTE := Color(0.95, 0.91, 0.82)
const DOUX := Color(0.73, 0.67, 0.56)
const ENCRE := Color(0.20, 0.13, 0.08)             # sur le parchemin
const ENCRE_DOUCE := Color(0.40, 0.29, 0.18)
const ENCRE_ROUGE := Color(0.58, 0.15, 0.09)
const ACCENT := Color(0.93, 0.62, 0.24)
const ROUGE := Color(0.84, 0.27, 0.22)
const VERT := Color(0.52, 0.76, 0.38)

static var _theme: Theme
static var _titre: FontVariation
static var _gardes := {}


static func police(graisse := 500, condensee := false) -> Font:
	var nom := "barlow-%slatin-%d" % ["condensed-" if condensee else "", graisse]
	if not _gardes.has(nom):
		_gardes[nom] = load("res://assets/polices/%s-normal.woff2" % nom)
	return _gardes[nom]


## Police des titres.
static func police_titre() -> Font:
	if _titre == null:
		_titre = FontVariation.new()
		_titre.base_font = load("res://assets/polices/alegreya-latin-800-normal.woff2")
		_titre.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}      # chiffres tous à la même hauteur
	return _titre


static func texture(nom: String) -> Texture2D:
	if not _gardes.has(nom):      # gardé en mémoire : ce qu'on dessine à la main doit survivre au dessin
		_gardes[nom] = load("res://assets/interface/%s.png" % nom)
	return _gardes[nom]


static func picto(nom: String) -> Texture2D:
	return texture("pictos/" + nom)


static func image_picto(nom: String, cote: float) -> TextureRect:
	var r := image(picto(nom), cote)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return r


## Fond découpé dans une texture : les bords (« coupe ») gardent leur taille, le milieu se répète.
static func matiere(nom: String, coupe: float, marge := -1.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = texture(nom)
	s.set_texture_margin_all(coupe)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.set_content_margin_all(marge if marge >= 0.0 else coupe)
	return s


static func plaque(marge := 12.0) -> StyleBoxTexture:
	return matiere("plaque", 14, marge)


static func _bouton(nom: String) -> StyleBoxTexture:
	var s := matiere(nom, 5, 10)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return s


## Ce qui remplit une jauge.
static func plein(c: Color) -> StyleBoxTexture:
	var s := matiere("jauge_pleine", 0, 0)
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.modulate_color = c
	return s


static func boite(c: Color, rayon := 4, marge := 0, bord := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	if bord.a > 0.0:
		s.border_color = bord
		s.set_border_width_all(1)
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = police(500)
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXTE)
	t.set_stylebox("normal", "Button", _bouton("bouton"))
	t.set_stylebox("hover", "Button", _bouton("bouton_survol"))
	t.set_stylebox("pressed", "Button", _bouton("bouton_presse"))
	t.set_stylebox("hover_pressed", "Button", _bouton("bouton_presse"))
	t.set_stylebox("disabled", "Button", _bouton("bouton_eteint"))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXTE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(DOUX, 0.5))
	t.set_stylebox("panel", "PanelContainer", matiere("cadre", 44, 28))
	t.set_stylebox("panel", "TooltipPanel", plaque())
	t.set_color("font_color", "TooltipLabel", TEXTE)
	t.set_stylebox("normal", "LineEdit", boite(Color(0.07, 0.05, 0.035), 4, 10, BORD))
	t.set_stylebox("focus", "LineEdit", boite(Color.TRANSPARENT, 4, 10, ACCENT))
	var creux := matiere("jauge", 4, 0)
	creux.set_expand_margin_all(3)          # le bord de laiton reste visible autour du plein
	t.set_stylebox("background", "ProgressBar", creux)
	t.set_stylebox("fill", "ProgressBar", plein(ACCENT))
	t.set_stylebox("scroll", "VScrollBar", boite(Color(0, 0, 0, 0.3), 4, 3))
	t.set_stylebox("grabber", "VScrollBar", boite(BORD, 4, 3))
	_theme = t
	return t


static func label(texte: String, taille := 18, couleur := TEXTE, titre := false) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if titre:
		l.add_theme_font_override("font", police_titre())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func ombre(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 6)
	return l


static func bouton(texte: String, action: Callable, taille := 18) -> Button:
	var b := Button.new()
	b.text = texte
	b.add_theme_font_size_override("font_size", taille)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		Sons.jouer("clic")
		action.call())
	return b


## Bouton d'une colonne d'onglets : image, nom, et à droite le nombre de choses faisables (voir `compter`).
static func onglet(texte: String, icone: Texture2D, action: Callable) -> Button:
	var b := bouton(texte, action)
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(228, 46)
	if icone:
		b.icon = icone
		b.add_theme_constant_override("icon_max_width", 28)
		b.add_theme_constant_override("h_separation", 9)
	var l := label("", 16, VERT)
	l.name = "Compte"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_right = -10
	return b


static func compter(b: Button, n: int) -> void:
	(b.get_node("Compte") as Label).text = str(n) if n > 0 else ""


static func vider(n: Node) -> void:
	for e in n.get_children():
		n.remove_child(e)
		e.queue_free()


static func image(t: Texture2D, cote: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = Vector2(cote, cote)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Tient une fenêtre au milieu de l'écran, ou à « bas » pixels du bord inférieur. À appeler tant qu'elle est
## visible : elle reste en place même si son contenu change de taille.
static func centrer(c: Control, bas := -1.0) -> void:
	var t := c.get_combined_minimum_size().ceil()
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5 if bas < 0.0 else 1.0
	c.anchor_bottom = c.anchor_top
	c.offset_left = -floorf(t.x / 2.0)
	c.offset_right = c.offset_left + t.x
	c.offset_top = -floorf(t.y / 2.0) if bas < 0.0 else -bas - t.y
	c.offset_bottom = c.offset_top + t.y
