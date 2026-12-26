class_name EtatConstruction
extends HBoxContainer
## Solidité d'une construction, avec de quoi la réparer ou la démolir.

var monde: Monde
var sid := -1
var _barre: ProgressBar
var _txt: Label
var _reparer: Button
var _demolir: Button
var _sur := false          # premier clic sur « Démolir » fait


func _init(m: Monde) -> void:
	monde = m
	add_theme_constant_override("separation", 10)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	_txt = Style.label("", 15, Style.DOUX)
	v.add_child(_txt)
	_barre = ProgressBar.new()
	_barre.show_percentage = false
	_barre.custom_minimum_size = Vector2(120, 8)
	v.add_child(_barre)
	_reparer = Style.bouton("", func(): monde.actions.reparer_piece.rpc_id(1, sid), 16)
	add_child(_reparer)
	_demolir = Style.bouton("", _clic_demolir, 16)
	add_child(_demolir)


func montrer(s: int) -> void:
	if s != sid:
		_sur = false
	sid = s
	visible = monde.structures.pieces.has(s)
	_maj()


func _process(_d: float) -> void:
	if is_visible_in_tree():
		_maj()


func _maj() -> void:
	if not monde.structures.pieces.has(sid):
		return
	var s: Dictionary = monde.structures.pieces[sid]
	var plein: float = DB.CONSTRUCTIONS[s["type"]]["pv"]
	_txt.text = "Solidité : %d / %d" % [ceili(s["pv"]), plein]
	_barre.max_value = plein
	_barre.value = s["pv"]
	var cout := monde.structures.cout_reparation(sid)
	var prix := []
	for o: String in cout:
		prix.append("%d %s" % [cout[o], DB.nom_objet(o).to_lower()])
	_reparer.visible = not cout.is_empty()
	_reparer.text = "Réparer (%s)" % ", ".join(prix)
	_reparer.disabled = not Actions.payable(monde.local.fiche, cout)
	_demolir.text = "Confirmer ?" if _sur else "Démolir"


func _clic_demolir() -> void:
	if not _sur:
		_sur = true
		return
	_sur = false
	monde.actions.demolir.rpc_id(1, sid)
	monde.interface.fermer_menu()
	monde.interface.panneau.fermer()
