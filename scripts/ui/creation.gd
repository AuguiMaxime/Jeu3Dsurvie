class_name Creation
extends Control
## Création du survivant : aperçu 3D à gauche, choix à droite. L'apparence est gardée dans les réglages.

signal valide

const ONGLETS := ["Visage", "Tenue", "Silhouette"]

var a := {}
var _bouton_valider := ""
var _onglet := "Visage"
var _choix: VBoxContainer
var _boutons := {}
var _modele: Node3D
var _mannequin: Mannequin


func _init(valider := "Valider") -> void:
	_bouton_valider = valider
	a = Apparence.nettoyer(Reglages.apparence)


func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var voile := ColorRect.new()
	voile.color = Color(0.03, 0.04, 0.035, 0.86)
	voile.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(voile)
	_creer_apercu()
	var p := PanelContainer.new()
	add_child(p)
	p.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	p.offset_left = -640
	p.offset_right = -40
	p.offset_top = 40
	p.offset_bottom = -40
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(Style.label("Ton survivant", 36, Style.TEXTE, true))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	ligne.add_child(Style.label("Nom", 18, Style.DOUX))
	var nom := LineEdit.new()
	nom.text = Reglages.pseudo
	nom.max_length = 20
	nom.size_flags_horizontal = SIZE_EXPAND_FILL
	nom.text_changed.connect(func(t: String): Reglages.pseudo = t.strip_edges() if t.strip_edges() != "" else "Survivant")
	ligne.add_child(nom)
	v.add_child(ligne)
	var modeles := HBoxContainer.new()
	modeles.add_theme_constant_override("separation", 10)
	for m: Array in [["Homme", func(): return Apparence.DEFAUT.duplicate()], ["Femme", func(): return Apparence.FEMME.duplicate()], ["Au hasard", Apparence.hasard]]:
		var b := Style.bouton(m[0], func():
			a = m[1].call()
			_maj(), 19)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		modeles.add_child(b)
	v.add_child(modeles)
	var onglets := HBoxContainer.new()
	onglets.add_theme_constant_override("separation", 6)
	for o: String in ONGLETS:
		var b := Style.bouton(o, func():
			_onglet = o
			_maj(), 20)
		b.add_theme_font_override("font", Style.police(700, true))
		b.toggle_mode = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		onglets.add_child(b)
		_boutons[o] = b
	v.add_child(onglets)
	_choix = VBoxContainer.new()
	_choix.add_theme_constant_override("separation", 9)
	_choix.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(_choix)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 10)
	bas.add_child(Style.bouton("Retour", queue_free, 22))
	var ok := Style.bouton(_bouton_valider, func():
		Reglages.apparence = a
		Reglages.enregistrer()
		queue_free()
		valide.emit(), 22)
	ok.size_flags_horizontal = SIZE_EXPAND_FILL
	ok.add_theme_stylebox_override("normal", Style.boite(Style.ACCENT.darkened(0.45), 6, 10, Style.ACCENT))
	bas.add_child(ok)
	v.add_child(bas)
	_maj()


func _creer_apercu() -> void:
	_mannequin = Mannequin.new()
	add_child(_mannequin)
	_mannequin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_mannequin.offset_right = -640
	_mannequin.camera.position = Vector3(0, 1.68, 1.5)
	_modele = _mannequin.modele
	var aide := Style.ombre(Style.label("Glisse la souris pour tourner", 17, Style.DOUX))
	add_child(aide)
	aide.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	aide.offset_left = 40
	aide.offset_top = -56


func _process(delta: float) -> void:
	# De près pour le visage, en pied pour le reste
	var but := Vector3(0, 1.66 * a["taille"], 1.55) if _onglet == "Visage" else Vector3(0, 0.95, 4.2)
	_mannequin.camera.position = _mannequin.camera.position.lerp(but, 1.0 - exp(-7.0 * delta))


func _maj() -> void:
	Apparence.habiller(_modele, a)
	for o: String in ONGLETS:
		_boutons[o].button_pressed = o == _onglet
	Style.vider(_choix)
	match _onglet:
		"Visage":
			_fleches("Visage", "visage", Apparence.VISAGES)
			_couleurs("Peau", "peau", Apparence.PEAUX)
			_fleches("Coiffure", "coiffure", Apparence.COIFFURES.map(func(x): return x[0]))
			_fleches("Barbe", "barbe", Apparence.BARBES.map(func(x): return x[0]))
			_couleurs("Cheveux et barbe", "cheveux", Apparence.POILS)
		"Tenue":
			_fleches("Haut", "haut", Apparence.HAUTS.map(func(x): return x[0]))
			_couleurs("Couleur du haut", "c_haut", Apparence.HABITS)
			_fleches("Bas", "bas", Apparence.BAS.map(func(x): return x[0]))
			_couleurs("Couleur du bas", "c_bas", Apparence.HABITS)
			if a["bas"] == 0:
				_fleches("Chaussures", "chaussures", Apparence.CHAUSSURES.map(func(x): return x[0]))
			_fleches("Mains", "gants", Apparence.GANTS)
			_couleurs("Chaussures et gants", "c_chaussures", Apparence.HABITS)
			_fleches("Dos", "sac", Apparence.SACS)
		"Silhouette":
			_glissiere("Taille", "taille", Apparence.TAILLE_MIN, Apparence.TAILLE_MAX, func(x): return "%.2f m" % (1.8 * x))
			_glissiere("Carrure", "carrure", Apparence.CARRURE_MIN, Apparence.CARRURE_MAX, func(x): return "%d %%" % roundi(x * 100.0))
			var l := Style.label("La silhouette ne change que l'apparence : tout le monde court, frappe et se cache aussi bien.", 16, Style.DOUX)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_choix.add_child(l)


func _ligne(titre: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := Style.label(titre, 18)
	l.custom_minimum_size.x = 172
	h.add_child(l)
	_choix.add_child(h)
	return h


func _fleches(titre: String, cle: String, noms: Array) -> void:
	var h := _ligne(titre)
	for sens in [-1, 1]:
		var b := Style.bouton("‹" if sens < 0 else "›", func():
			a[cle] = posmod(a[cle] + sens, noms.size())
			_maj(), 20)
		b.custom_minimum_size.x = 44
		h.add_child(b)
		if sens < 0:
			var n := Style.label(noms[a[cle]], 18, Style.ACCENT)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n.size_flags_horizontal = SIZE_EXPAND_FILL
			h.add_child(n)


func _couleurs(titre: String, cle: String, liste: Array) -> void:
	var h := _ligne(titre)
	var g := GridContainer.new()
	g.columns = 8
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	h.add_child(g)
	for i in liste.size():
		var b := Style.bouton("", func():
			a[cle] = i
			_maj())
		b.custom_minimum_size = Vector2(38, 30)
		for etat in ["normal", "hover", "pressed"]:
			var s := Style.boite(liste[i], 6, 0, Color.WHITE if etat == "hover" else Style.BORD)
			if a[cle] == i:
				s.border_color = Style.ACCENT
				s.set_border_width_all(3)
			b.add_theme_stylebox_override(etat, s)
		g.add_child(b)


func _glissiere(titre: String, cle: String, mini: float, maxi: float, ecrire: Callable) -> void:
	var h := _ligne(titre)
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxi
	s.step = 0.01
	s.value = a[cle]
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	h.add_child(s)
	var l := Style.label(ecrire.call(a[cle]), 18, Style.ACCENT)
	l.custom_minimum_size.x = 76
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(l)
	s.value_changed.connect(func(x: float):
		a[cle] = x
		l.text = ecrire.call(x)
		Apparence.habiller(_modele, a))
