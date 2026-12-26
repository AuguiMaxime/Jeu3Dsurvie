class_name Reglages_UI
extends RefCounted
## Panneau de réglages, commun au menu principal et au menu pause.

static func creer() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(_glissiere("Sensibilité de la souris", 0.2, 3.0, Reglages.sensibilite, func(x): Reglages.sensibilite = x))
	v.add_child(_glissiere("Volume", 0.0, 1.0, Reglages.volume, func(x): Reglages.volume = x))
	var h := HBoxContainer.new()
	var t := Style.label("Qualité", 18)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var groupe := ButtonGroup.new()
	for i in 4:
		var b := Style.bouton(["Basse", "Moyenne", "Haute", "Ultra"][i], func():
			Reglages.qualite = i
			_garder(), 16)
		b.toggle_mode = true
		b.button_group = groupe
		b.button_pressed = Reglages.qualite == i
		h.add_child(b)
	v.add_child(h)
	var p := Style.bouton("Plein écran : " + ("oui" if Reglages.plein_ecran else "non"), func(): pass)
	p.pressed.connect(func():
		Reglages.plein_ecran = not Reglages.plein_ecran
		p.text = "Plein écran : " + ("oui" if Reglages.plein_ecran else "non")
		_garder())
	v.add_child(p)
	var r := Style.bouton("Changer les raccourcis", func(): pass)
	r.pressed.connect(func():
		# Posé tout en haut de l'écran, par-dessus le menu ou la pause
		var haut: Node = r
		while haut.get_parent() is Control:
			haut = haut.get_parent()
		haut.add_child(Raccourcis.new()))
	v.add_child(r)
	return v


static func _garder() -> void:
	Reglages.appliquer()
	Reglages.enregistrer()


static func _glissiere(nom: String, a: float, b: float, val: float, change: Callable) -> Control:
	var h := HBoxContainer.new()
	var t := Style.label(nom, 18)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = 0.05
	s.value = val
	s.custom_minimum_size = Vector2(200, 24)
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(x):
		change.call(x)
		_garder())
	h.add_child(s)
	return h
