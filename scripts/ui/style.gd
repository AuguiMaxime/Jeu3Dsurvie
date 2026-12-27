class_name Style
extends RefCounted
## Couleurs, polices et petits composants communs à toute l'interface.

const FOND := Color(0.055, 0.065, 0.058, 0.93)
const FOND2 := Color(0.10, 0.115, 0.10, 0.95)
const CASE_ := Color(0.15, 0.17, 0.15, 0.9)
const BORD := Color(0.30, 0.33, 0.28, 0.8)
const TEXTE := Color(0.90, 0.89, 0.83)
const DOUX := Color(0.62, 0.64, 0.57)
const ACCENT := Color(0.93, 0.62, 0.24)
const ROUGE := Color(0.84, 0.27, 0.22)
const VERT := Color(0.52, 0.76, 0.38)

static var _theme: Theme


static func police(graisse := 500, condensee := false) -> Font:
	return load("res://assets/polices/barlow-%slatin-%d-normal.woff2" % ["condensed-" if condensee else "", graisse])


static func boite(c: Color, rayon := 6, marge := 0, bord := Color.TRANSPARENT) -> StyleBoxFlat:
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
	t.set_stylebox("normal", "Button", boite(CASE_, 6, 10, BORD))
	t.set_stylebox("hover", "Button", boite(Color(0.23, 0.25, 0.21), 6, 10, ACCENT))
	t.set_stylebox("pressed", "Button", boite(ACCENT.darkened(0.45), 6, 10, ACCENT))
	t.set_stylebox("hover_pressed", "Button", boite(ACCENT.darkened(0.35), 6, 10, ACCENT))
	t.set_stylebox("disabled", "Button", boite(Color(0.1, 0.11, 0.1, 0.7), 6, 10, Color(BORD, 0.3)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXTE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(DOUX, 0.5))
	t.set_stylebox("panel", "PanelContainer", boite(FOND, 10, 18, BORD))
	t.set_stylebox("panel", "TooltipPanel", boite(FOND, 6, 10, BORD))
	t.set_color("font_color", "TooltipLabel", TEXTE)
	t.set_stylebox("normal", "LineEdit", boite(Color(0.03, 0.035, 0.03), 6, 10, BORD))
	t.set_stylebox("focus", "LineEdit", boite(Color.TRANSPARENT, 6, 10, ACCENT))
	t.set_stylebox("background", "ProgressBar", boite(Color(0, 0, 0, 0.55), 4))
	t.set_stylebox("fill", "ProgressBar", boite(ACCENT, 4))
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
		l.add_theme_font_override("font", police(700, true))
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
