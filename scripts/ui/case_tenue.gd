class_name CaseTenue
extends Case
## Un emplacement du vestiaire. N'accepte que les pièces faites pour lui.

const CLE := "tenue"

var emplacement := ""


func _init(m: Monde, e: String) -> void:
	super(m, CLE, 0, 72.0)
	emplacement = e
	tooltip_text = "Glisse ici une pièce de ton sac. Clic droit pour l'enlever."


func _gui_input(ev: InputEvent) -> void:
	if contenu != null and ev is InputEventMouseButton and ev.pressed and (ev.button_index == MOUSE_BUTTON_RIGHT or (ev.button_index == MOUSE_BUTTON_LEFT and ev.shift_pressed)):
		monde.actions.retirer_equipement.rpc_id(1, emplacement)
		accept_event()


func _get_drag_data(p: Vector2) -> Variant:
	var d = super(p)
	if d != null:
		d["emplacement"] = emplacement
	return d


func _can_drop_data(_p: Vector2, d: Variant) -> bool:
	return d is Dictionary and d.get("cle", CLE) != CLE and d.get("emplacement", "") == emplacement


func _drop_data(_p: Vector2, d: Variant) -> void:
	monde.actions.equiper.rpc_id(1, d["cle"], d["i"])
