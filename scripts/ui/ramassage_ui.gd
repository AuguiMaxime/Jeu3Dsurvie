class_name RamassageUI
extends PanelContainer
## La liste de ce qui traîne autour du joueur. La touche « utiliser » prend tout.

var monde: Monde
var _corps: VBoxContainer
var _defile: ScrollContainer
var _tout: Button


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	theme = Style.theme()
	visible = false
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 460
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	v.add_child(Style.label("À ramasser autour de toi", 28, Style.TEXTE, true))
	_defile = ScrollContainer.new()
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_defile)
	_corps = VBoxContainer.new()
	_corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corps.add_theme_constant_override("separation", 6)
	_defile.add_child(_corps)
	var pied := HBoxContainer.new()
	pied.add_theme_constant_override("separation", 10)
	v.add_child(pied)
	_tout = Style.bouton("", tout, 20)
	_tout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pied.add_child(_tout)
	pied.add_child(Style.bouton("Fermer", fermer))


func montrer(liste: Array) -> void:
	if liste.is_empty() or monde.local == null or monde.local.mort:
		fermer()
		return
	Style.vider(_corps)
	for l: Dictionary in liste:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.add_child(Style.image(DB.icone(l["objet"]), 44))
		var n := Style.label(l["nom"], 19)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(Style.label("x%d" % l["nb"], 19, Style.ACCENT, true))
		h.add_child(Style.bouton("Prendre", func(): monde.ramassage.prendre.rpc_id(1, l["cle"])))
		_corps.add_child(h)
	_defile.custom_minimum_size.y = mini(liste.size(), 8) * 52
	_tout.text = Commandes.texte("Tout ramasser ({interagir})")
	visible = true
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func tout() -> void:
	fermer()
	monde.ramassage.prendre.rpc_id(1, "")


func fermer() -> void:
	visible = false
