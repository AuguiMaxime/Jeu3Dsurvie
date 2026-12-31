class_name Case
extends Panel
## Une case d'inventaire : glisser-déposer, clic droit pour utiliser, Maj+clic pour transférer.

var monde: Monde
var cle := "inv"
var indice := 0
var contenu = null
var choisie := false
var _icone: TextureRect
var _nb: Label
var _num: Label
var _usure: ProgressBar
var _bord: Panel          # à la couleur de la rareté
var _rang := -1

signal survol(c: Dictionary)


func _init(m: Monde, c: String, i: int, cote := 68.0, numero := "") -> void:
	monde = m
	cle = c
	indice = i
	custom_minimum_size = Vector2(cote, cote)
	_bord = Panel.new()
	_bord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bord.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	_bord.visible = false
	add_child(_bord)
	_icone = Style.image(null, 0)
	_icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	add_child(_icone)
	_nb = Style.ombre(Style.label("", 16))
	_nb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	_nb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_nb.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_nb)
	_usure = ProgressBar.new()
	_usure.show_percentage = false
	_usure.max_value = 1.0
	_usure.step = 0.0
	_usure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_usure.add_theme_stylebox_override("background", Style.boite(Color(0, 0, 0, 0.65), 2, 0))
	_usure.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_usure.offset_left = 8
	_usure.offset_right = -8
	_usure.offset_top = -11
	_usure.offset_bottom = -6
	_usure.visible = false
	add_child(_usure)
	if numero != "":
		_num = Style.label(numero, 13, Style.DOUX)
		_num.position = Vector2(6, 2)
		add_child(_num)
	_style()
	mouse_entered.connect(func():
		_style(true)
		if contenu != null:
			survol.emit(contenu))
	mouse_exited.connect(func(): _style())


func _style(survolee := false) -> void:
	add_theme_stylebox_override("panel", Style.matiere("case_choisie" if choisie else ("case_survol" if survolee else "case"), 12, 0))


func maj(c, sel := false) -> void:
	contenu = c
	if sel != choisie:
		choisie = sel
		_style()
	_icone.texture = DB.icone(c["id"]) if c != null else null
	_bord.visible = c != null and (c["id"] == Rarete.PLAN or Rarete.concerne(c["id"]))
	if _bord.visible and _rang != Rarete.rang(c):
		_rang = Rarete.rang(c)
		_bord.add_theme_stylebox_override("panel", Style.boite(Color(Rarete.COULEURS[_rang], 0.10 if _rang == 0 else 0.24), 5, 0, Color(Rarete.COULEURS[_rang], 0.55 if _rang == 0 else 1.0)))
	var etat := Inventaire.etat(c)
	_usure.visible = etat < 1.0
	if _usure.visible and _usure.value != etat:
		_usure.value = etat
		_usure.add_theme_stylebox_override("fill", Style.boite(Color(0.80, 0.22, 0.14).lerp(Color(0.52, 0.68, 0.28), etat), 2, 0))
	_nb.text = str(c["n"]) if c != null and c["n"] > 1 else ""
	if c != null and DB.OBJETS[c["id"]].has("gorgees"):
		_nb.text = ("%dx " % c["n"] if c["n"] > 1 else "") + "%d/%d" % [Inventaire.gorgees(c), DB.OBJETS[c["id"]]["gorgees"]]


func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed) or contenu == null:
		return
	if ev.button_index == MOUSE_BUTTON_LEFT and ev.shift_pressed:
		var autre := "inv" if cle != "inv" else monde.interface.conteneur_ouvert()
		if autre != "":
			monde.actions.deplacer.rpc_id(1, cle, indice, autre, -1, false)
		accept_event()
	elif ev.button_index == MOUSE_BUTTON_RIGHT:
		if cle == "inv":
			monde.actions.utiliser.rpc_id(1, indice)
		else:
			monde.actions.deplacer.rpc_id(1, cle, indice, "inv", -1, false)
		accept_event()


func _get_drag_data(_p: Vector2) -> Variant:
	if contenu == null or Input.is_key_pressed(KEY_SHIFT):
		return null
	var r := Style.image(_icone.texture, 56)
	r.size = Vector2(56, 56)
	r.position = Vector2(-28, -28)
	var c := Control.new()
	c.add_child(r)
	set_drag_preview(c)
	var o: Dictionary = DB.OBJETS[contenu["id"]]
	return {"cle": cle, "i": indice, "type": o["type"], "emplacement": o.get("emplacement", "")}


func _can_drop_data(_p: Vector2, d: Variant) -> bool:
	return d is Dictionary and d.has("cle")


func _drop_data(_p: Vector2, d: Variant) -> void:
	if d["cle"] == CaseTenue.CLE:
		monde.actions.retirer_equipement.rpc_id(1, d["emplacement"], cle, indice)
		return
	monde.actions.deplacer.rpc_id(1, d["cle"], d["i"], cle, indice, Input.is_key_pressed(KEY_CTRL))
