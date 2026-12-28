class_name Medaillon
extends Control
## Jauge ronde cerclée de laiton : le niveau monte derrière un pictogramme, la valeur est écrite dessous.

const COTE := 58.0

var _dessin: Texture2D
var _teinte: Color
var _valeur := 0.0
var _alerte := false


func _init(dessin: String, teinte: Color) -> void:
	_dessin = Style.picto(dessin)
	_teinte = teinte
	custom_minimum_size = Vector2(COTE, COTE + 17)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## « valeur » de 0 à 100.
func montrer(valeur: float, alerte: bool) -> void:
	if roundi(valeur) != roundi(_valeur) or alerte != _alerte:
		_valeur = valeur
		_alerte = alerte
		queue_redraw()


## En alerte, l'anneau bat doucement.
func _process(_d: float) -> void:
	self_modulate = Color.WHITE.lerp(Color(1.0, 0.42, 0.34), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if _alerte else Color.WHITE


func _draw() -> void:
	var c := Vector2.ONE * COTE / 2
	var r := COTE * 0.40
	draw_circle(c, r, Color(0.09, 0.065, 0.045))
	# Le niveau : la part du disque sous une ligne horizontale
	var part := clampf(_valeur / 100.0, 0.0, 1.0)
	if part > 0.02:
		var a := acos(clampf(1.0 - 2.0 * part, -1.0, 1.0))      # demi-ouverture, comptée depuis le bas
		var pts := PackedVector2Array()
		var n := 28
		for i in n + (0 if part >= 0.98 else 1):
			var t := PI / 2 - a + 2.0 * a * i / n
			pts.append(c + Vector2(cos(t), sin(t)) * r)
		draw_colored_polygon(pts, _teinte)
	draw_texture_rect(Style.texture("medaillon"), Rect2(Vector2.ZERO, Vector2.ONE * COTE), false)
	draw_texture_rect(_dessin, Rect2(c - Vector2.ONE * 15, Vector2.ONE * 30), false)
	var f := Style.police(600)
	var txt := str(roundi(_valeur))
	var ou := Vector2(c.x - f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2, COTE + 13)
	draw_string_outline(f, ou, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.75))
	draw_string(f, ou, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.55, 0.45) if _alerte else Style.TEXTE)
