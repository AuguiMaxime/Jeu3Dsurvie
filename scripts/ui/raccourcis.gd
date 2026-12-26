class_name Raccourcis
extends Control
## Menu des raccourcis : on clique sur une action, puis on appuie sur la nouvelle touche.

var _boutons := {}      # action -> bouton
var _attente := ""      # action qui attend sa nouvelle touche
var _info: Label


func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var voile := ColorRect.new()
	voile.color = Color(0.02, 0.025, 0.02, 0.8)
	voile.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(centre)
	var p := PanelContainer.new()
	centre.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(Style.label("Raccourcis", 34, Style.TEXTE, true))
	_info = Style.label("", 18, Style.DOUX)
	v.add_child(_info)
	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 36)
	v.add_child(colonnes)
	var groupes := Commandes.GROUPES.duplicate(true)
	# Une action ajoutée au jeu sans nom reste modifiable
	for a: String in Commandes.actions():
		if not a in Commandes.FIXES and not groupes.values().any(func(g): return g.has(a)):
			groupes.get_or_add("Autres", {})[a] = Commandes.nom_action(a)
	for g: String in groupes:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.add_child(Style.label(g, 21, Style.ACCENT, true))
		for a: String in groupes[g]:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 12)
			var l := Style.label(groupes[g][a], 17)
			l.size_flags_horizontal = SIZE_EXPAND_FILL
			h.add_child(l)
			var b := Style.bouton("", func(): _attendre(a), 17)
			b.custom_minimum_size.x = 138
			h.add_child(b)
			_boutons[a] = b
			col.add_child(h)
		colonnes.add_child(col)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 10)
	bas.alignment = BoxContainer.ALIGNMENT_END
	bas.add_child(Style.bouton("Remettre par défaut", func():
		_attente = ""
		Reglages.touches_par_defaut()
		_maj("Toutes les touches sont revenues par défaut."), 19))
	bas.add_child(Style.bouton("Fermer", queue_free, 19))
	v.add_child(bas)
	_maj()


func _maj(info := "") -> void:
	_info.text = info if info != "" else "Clique sur une touche pour la changer. La molette change d'objet et Échap ouvre la pause : ces deux-là sont fixes."
	for a: String in _boutons:
		var attend := a == _attente
		_boutons[a].text = "..." if attend else Commandes.nom(a)
		_boutons[a].add_theme_color_override("font_color", Style.ACCENT if attend or Commandes.touche(a) != Commandes.defaut(a) else Style.TEXTE)


func _attendre(a: String) -> void:
	_attente = a
	_maj("%s : appuie sur la nouvelle touche ou un bouton de la souris. Échap pour annuler." % Commandes.nom_action(a))


func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("echap"):
		if _attente != "":
			_attente = ""
			_maj()
		else:
			queue_free()
		get_viewport().set_input_as_handled()
		return
	if _attente == "":
		if ev is InputEventKey:
			get_viewport().set_input_as_handled()      # le jeu derrière ne doit pas réagir
		return
	if not (ev is InputEventKey or ev is InputEventMouseButton) or not ev.is_pressed() or ev.is_echo():
		return
	get_viewport().set_input_as_handled()
	var t := Commandes.lire(ev)
	if t == "":
		_maj("Cette touche ne peut pas servir. Essaies-en une autre, ou Échap pour annuler.")
		return
	var a := _attente
	_attente = ""
	var autre := Reglages.changer_touche(a, t)
	if autre != "":
		_maj("%s passe sur %s. %s l'utilisait et prend %s à la place." % [Commandes.nom_action(a), Commandes.nom(a), Commandes.nom_action(autre), Commandes.nom(autre)])
	else:
		_maj("%s : %s." % [Commandes.nom_action(a), Commandes.nom(a)])
