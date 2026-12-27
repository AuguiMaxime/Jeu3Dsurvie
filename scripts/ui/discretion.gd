class_name Discretion
extends Label
## Accroupi près des zombies ou chez les autres : dit au joueur s'il est caché, menacé ou repéré.

var monde: Monde
var _t := 0.0


func _init(m: Monde) -> void:
	monde = m
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 20)
	Style.ombre(self)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	position.y -= 130.0
	visible = false


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var j := monde.local
	visible = false
	if j == null or not j.accroupi or j.mort or j.en_cage or j.vehicule:
		return
	var danger := 0
	for z: Zombie in monde.entites.de_genre("zombie"):
		if z.mort or z.captif or z.assomme > 0.0 or z.global_position.distance_to(j.global_position) > 32.0:
			continue
		visible = true
		danger = maxi(danger, z.menace(j))
	var qui := "Un zombie"
	var v := monde.ville_en(j.global_position, 6.0)
	if v and (v.societe == null or not v.est_chez_lui(j)):
		for c: Citoyen in monde.entites.de_genre("citoyen"):
			if c.mort or c.ville != v or c.global_position.distance_to(j.global_position) > 32.0:
				continue
			visible = true
			var n := c.menace(j)
			if n > danger:
				danger = n
				qui = "Un garde" if c.metier == "garde" else "Quelqu'un"
	text = ["Caché", qui + " regarde vers toi", "Repéré !"][danger]
	modulate = [Color(0.65, 0.95, 0.65), Color(1.0, 0.85, 0.4), Color(1.0, 0.4, 0.35)][danger]
