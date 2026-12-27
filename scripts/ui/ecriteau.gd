class_name Ecriteau
extends PanelContainer
## Le texte du panneau planté devant une maison achetée en ville.

var _champ: LineEdit
var _valider := Callable()
var _tenue := true          # la touche qui a ouvert la fenêtre est encore enfoncée


func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	visible = false
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 520
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	v.add_child(Style.label("Ton panneau", 30, Style.ACCENT, true))
	v.add_child(Style.label("Écris ce que tu veux : tout le monde le lira devant ta maison.", 16, Style.DOUX))
	_champ = LineEdit.new()
	_champ.max_length = Ville.PANNEAU_MAX
	_champ.add_theme_font_size_override("font_size", 24)
	_champ.text_submitted.connect(func(_t): _finir())
	v.add_child(_champ)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	h.add_child(Style.bouton("Annuler", fermer, 18))
	h.add_child(Style.bouton("Valider", _finir, 18))


func ouvrir(texte: String, valider: Callable) -> void:
	_champ.text = texte
	_valider = valider
	_tenue = true
	visible = true
	_champ.grab_focus()
	_champ.select_all()


func fermer() -> void:
	_champ.release_focus()
	visible = false


## Vrai si cette touche ne doit pas s'écrire : celle qui a ouvert la fenêtre, tant qu'on ne l'a pas relâchée.
func avale(ev: InputEvent) -> bool:
	_tenue = _tenue and Input.is_action_pressed("interagir")
	return _tenue and ev.is_action("interagir")


func _finir() -> void:
	_valider.call(_champ.text)
	fermer()
