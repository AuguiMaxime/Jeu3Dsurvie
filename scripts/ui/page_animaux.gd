class_name PageAnimaux
extends VBoxContainer
## Onglet « Animaux » : santé, nom, soins et ordres de chacun.

var monde: Monde
var _hash := 0
var _liste: VBoxContainer
var _titre: Label


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_titre = Style.label("", 17, Style.DOUX)
	_titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_titre)
	var base := Style.bouton("Ma base est ici", func(): monde.elevage.fixer_base.rpc_id(1), 16)
	base.tooltip_text = "Les animaux qui ne t'accompagnent pas vivront là où tu te tiens.\nSans ce choix, ils vont là où tu as le plus construit."
	base.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(base)
	var d := ScrollContainer.new()
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(d)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 6)
	d.add_child(_liste)


func oublier() -> void:
	_hash = 0


## Vrai pendant qu'on tape un nom : la page ne doit pas se refaire sous le curseur.
func en_saisie() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit and is_ancestor_of(f)


func maj() -> void:
	if en_saisie():
		return
	var moi := monde.local.global_position
	var miens := monde.entites.de_genre("animal").filter(func(a): return a.maitre == monde.local.ident)
	var h := hash(miens.map(func(a): return [a.eid, a.nom, a.ordre, a.compagnon, a.niveau, roundi(a.pv), _etat(a), a.global_position.distance_to(moi) < 7.0]) + [_soins()])
	if h == _hash:
		return
	_hash = h
	Style.vider(_liste)
	if miens.is_empty():
		_titre.text = Commandes.texte("Aucun animal pour l'instant.\nFabrique un collier d'apprivoisement (Fabrication, Outils), prends-le en main, approche un animal sans courir et appuie sur {interagir}. Reste près de lui 4 secondes et il te suit.")
		return
	_titre.text = Commandes.texte("Un seul animal t'accompagne, les autres vivent à la base. {interagir} en le regardant : ses ordres. {ordre} en visant un ennemi : il l'attaque. À zéro vie, l'animal est inconscient : couche-le une minute dans un lit, ou porte-le à l'infirmerie d'une ville ou à Nour, au village.")
	# Ceux qui ont besoin de toi d'abord, puis les plus proches
	miens.sort_custom(func(a, b):
		var ua: bool = a.soin == "inconscient"
		var ub: bool = b.soin == "inconscient"
		return ua if ua != ub else a.global_position.distance_squared_to(moi) < b.global_position.distance_squared_to(moi))
	for a: Animal in miens:
		_liste.add_child(_ligne(a, moi))


## Objets du sac qui soignent ou nourrissent.
func _soins() -> Array:
	return (["bandage"] + DB.nourritures()).filter(func(o): return Inventaire.compter(monde.local.fiche["inv"], o) > 0)


func _etat(a: Animal) -> String:
	var h := monde.elevage.heure()
	if a.porteur != 0:
		return "Inconscient, sur tes épaules" if a.porteur == monde.local.eid else "Inconscient, porté par un ami"
	if a.soin == "inconscient":
		return "Inconscient ! Encore %d h pour le ramener" % ceili(maxf(a.echeance - h, 0.0))
	if a.soin == "convalescence":
		return "Se remet : encore %d h" % ceili(maxf(a.echeance - h, 0.0))
	if a.soin == "alite":
		return "Couché, il se réveille dans %d s" % ceili(maxf(a.echeance - h, 0.0) * 60.0)
	var r := []
	if not a.adulte():
		r.append("Petit, grandi à %d %%, adulte dans %d h" % [int(a.croissance() * 100.0), ceili(Elevage.CROISSANCE - (h - a.naissance))])
	if a.gestation > 0.0:
		r.append("Attend des petits (%d h)" % ceili(maxf(a.gestation - h, 0.0)))
	if a.repu > h:
		r.append("Nourri pour %d h" % ceili(a.repu - h))
	elif a.ordre == "elevage":
		r.append("A faim, remplis la mangeoire")
	return ", ".join(r)


func _ligne(a: Animal, moi: Vector3) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 6, 8, Style.ROUGE if a.soin == "inconscient" else (Style.VERT if a.compagnon else Color.TRANSPARENT)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var nom := LineEdit.new()
	nom.text = a.nom
	nom.max_length = 16
	nom.tooltip_text = "Clique pour le renommer, Entrée pour valider"
	nom.custom_minimum_size = Vector2(150, 0)
	nom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nom.add_theme_font_size_override("font_size", 19)
	var valider := func():
		if is_instance_valid(a) and nom.text.strip_edges() != a.nom:
			monde.elevage.renommer.rpc_id(1, a.eid, nom.text)
		oublier()
	nom.text_submitted.connect(func(_t): nom.release_focus())
	nom.focus_exited.connect(valider)
	var gauche := VBoxContainer.new()
	gauche.alignment = BoxContainer.ALIGNMENT_CENTER
	gauche.add_theme_constant_override("separation", 2)
	gauche.add_child(nom)
	gauche.add_child(Style.bouton("Renommer", func():
		nom.grab_focus()
		nom.select_all(), 14))
	h.add_child(gauche)
	var t := VBoxContainer.new()
	t.custom_minimum_size.x = 330
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 1)
	t.add_child(Style.label("%s %s   niv. %d   à %d m" % [a.def["nom"], "mâle" if a.sexe == "m" else "femelle", a.niveau, a.global_position.distance_to(moi)], 17, Style.TEXTE, true))
	var barre := ProgressBar.new()
	barre.show_percentage = false
	barre.custom_minimum_size.y = 8
	barre.max_value = a.pv_max
	barre.value = a.pv
	var part := a.pv / maxf(a.pv_max, 1.0)
	barre.add_theme_stylebox_override("fill", Style.boite(Style.VERT if part > 0.5 else (Style.ACCENT if part > 0.25 else Style.ROUGE), 3))
	barre.add_theme_stylebox_override("background", Style.boite(Style.CASE_, 3))
	t.add_child(barre)
	var e := _etat(a)
	t.add_child(Style.label(("Vie %d / %d" % [roundi(a.pv), roundi(a.pv_max)] if a.soin == "" else "") + ("   " if a.soin == "" and e != "" else "") + e, 15, Style.ROUGE if a.soin == "inconscient" else Style.DOUX))
	h.add_child(t)
	if a.soin != "":
		return p
	if a.global_position.distance_to(moi) < 7.0:
		for u: String in ["Soigner", "Nourrir"]:
			for o: String in _soins():
				if monde.elevage.usage(a, o) == u:
					var s := Style.bouton(u, func(): monde.elevage.demander_soin.rpc_id(1, a.eid, o), 16)
					s.tooltip_text = "Utilise 1 %s" % DB.nom_objet(o).to_lower()
					h.add_child(s)
					break
	for o: String in DB.ORDRES_ANIMAL:
		var b := Style.bouton(DB.ORDRES_ANIMAL[o], func():
			monde.actions.ordonner.rpc_id(1, a.eid, o)
			oublier(), 16)
		b.toggle_mode = true
		b.set_pressed_no_signal(a.ordre == o)
		h.add_child(b)
	return p
