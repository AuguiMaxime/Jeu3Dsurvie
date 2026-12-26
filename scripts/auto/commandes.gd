class_name Commandes
extends RefCounted
## Touches du jeu. On utilise la position physique : Z Q S D sur un clavier français.

const RESUME := "Z Q S D : bouger      Maj : courir      Espace : sauter      Ctrl : s'accroupir      C : roulade
Clic gauche : frapper      Clic droit : viser      E : utiliser      G : jeter
Tab : sac et fabrication      B : construction      M : carte      F : ordre à l'animal"

const TOUCHES := {
	"avant": KEY_W, "arriere": KEY_S, "gauche": KEY_A, "droite": KEY_D, "sauter": KEY_SPACE, "courir": KEY_SHIFT,
	"accroupi": KEY_CTRL, "esquive": KEY_C, "interagir": KEY_E, "menu": KEY_TAB, "construire": KEY_B, "tourner": KEY_R, "jeter": KEY_G,
	"ordre": KEY_F, "echap": KEY_ESCAPE,
	"case_1": KEY_1, "case_2": KEY_2, "case_3": KEY_3, "case_4": KEY_4, "case_5": KEY_5, "case_6": KEY_6, "case_7": KEY_7, "case_8": KEY_8,
}


static func installer() -> void:
	if InputMap.has_action("avant"):
		return
	for a: String in TOUCHES:
		var e := InputEventKey.new()
		e.physical_keycode = TOUCHES[a]
		InputMap.add_action(a, 0.3)
		InputMap.action_add_event(a, e)
	# M n'est pas à la même place sur AZERTY : on suit la lettre écrite sur la touche.
	var m := InputEventKey.new()
	m.keycode = KEY_M
	InputMap.add_action("carte")
	InputMap.action_add_event("carte", m)
	for a in [["frapper", MOUSE_BUTTON_LEFT], ["viser", MOUSE_BUTTON_RIGHT]]:
		var e := InputEventMouseButton.new()
		e.button_index = a[1]
		InputMap.add_action(a[0])
		InputMap.action_add_event(a[0], e)
