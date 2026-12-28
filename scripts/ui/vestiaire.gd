class_name Vestiaire
extends VBoxContainer
## Dans l'onglet « Sac » : le personnage avec ce qu'il porte, et une case par emplacement.
## On y glisse une pièce depuis le sac, ou on la lâche sur le personnage.

signal survol(id: String, etat: float)

const GAUCHE := ["tete", "armure", "corps"]
const DROITE := ["gants", "jambes", "pieds"]

var monde: Monde
var _cases := {}
var _mannequin: Mannequin
var _bilan: Label
var _vu := 0


func _init(m: Monde) -> void:
	monde = m
	add_theme_constant_override("separation", 8)
	add_child(Style.label("Tenue", 24, Style.TEXTE, true))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(h)
	h.add_child(_colonne(GAUCHE))
	_mannequin = Mannequin.new()
	_mannequin.custom_minimum_size = Vector2(290, 360)
	_mannequin.camera.position = Vector3(0, 0.88, 4.0)
	_mannequin.set_drag_forwarding(Callable(), _peut_lacher, _lacher)
	h.add_child(_mannequin)
	h.add_child(_colonne(DROITE))
	_bilan = Style.label("", 17, Style.TEXTE)
	add_child(_bilan)


func _colonne(emplacements: Array) -> Container:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	for e: String in emplacements:
		var l := Style.label(DB.EMPLACEMENTS[e], 15, Style.DOUX)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var c := CaseTenue.new(monde, e)
		c.survol.connect(func(id: String, etat: float): survol.emit(id, etat))
		v.add_child(c)
		_cases[e] = c
	return v


func maj() -> void:
	var f := monde.local.fiche
	var tenue := Tenue.portee(f)
	var chaleur := 0
	for e: String in _cases:
		_cases[e].maj(Actions.piece_portee(f, e))
		if tenue.has(e):
			chaleur += DB.OBJETS[f[e]].get("chaleur", 0)
	_bilan.text = "Coups réduits de %d %%      Chaleur +%d °C" % [roundi(Actions.protection(f) * 100.0), chaleur]
	var h := hash([tenue, f.get("apparence", {})])
	if h != _vu:
		_vu = h
		Apparence.habiller(_mannequin.modele, f.get("apparence", {}), tenue)


func _peut_lacher(_p: Vector2, d: Variant) -> bool:
	return d is Dictionary and d.get("type", "") == "equip" and d["cle"] != CaseTenue.CLE


func _lacher(_p: Vector2, d: Variant) -> void:
	monde.actions.equiper.rpc_id(1, d["cle"], d["i"])
