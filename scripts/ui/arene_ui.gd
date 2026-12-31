class_name AreneUI
extends PanelContainer
## Le panneau du maître des jeux : les défis de l'arène à gauche, les paris à droite. Et le tableau pendant un combat.

const TRANCHES := ["Pour commencer", "Combattant", "Vétéran", "Favori de la foule", "Champion"]

var monde: Monde
var _d := {}
var _titre: Label
var _argent: Label
var _phrase: Label
var _rang: Label
var _liste: VBoxContainer
var _paris: VBoxContainer
var _tableau: PanelContainer
var _tableau_txt: Label
var _mise := 20


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 130
	offset_right = -130
	offset_top = 50
	offset_bottom = -50
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	_titre = Style.label("", 30, Style.TEXTE, true)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_titre)
	_argent = Style.label("", 24, Style.ACCENT, true)
	h.add_child(_argent)
	h.add_child(Style.bouton(Commandes.texte("Fermer ({interagir})"), fermer))
	_phrase = Style.label("", 19)
	_phrase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_phrase)
	_rang = Style.label("", 18, Style.ACCENT)
	v.add_child(_rang)
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation", 18)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(c)
	_liste = _colonne(c, 1.9)
	_paris = _colonne(c, 1.0)


func _colonne(parent: Control, part: float) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_stretch_ratio = part
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(s)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", 5)
	s.add_child(l)
	return l


func montrer(d: Dictionary) -> void:
	_d = d
	monde.interface.fermer_menu()
	monde.interface._hud.visible = false
	visible = true
	_afficher()


func fermer() -> void:
	if visible:
		visible = false
		monde.interface._hud.visible = true


func _afficher() -> void:
	_titre.text = _d["nom"]
	_argent.text = "%d %s" % [_d["argent"], DB.MONNAIE]
	_phrase.text = "Le maître des jeux : « %s »" % _d["phrase"]
	_rang.text = "Ton rang : %s" % _d["rang"] + ("   Gloire : %d / %d avant le rang suivant" % [_d["gloire"], _d["suivant"]] if _d["suivant"] > 0 else "   Gloire : %d" % _d["gloire"]) + ("   Record : %d vagues" % _d["record"] if _d["record"] > 0 else "")
	Style.vider(_liste)
	Style.vider(_paris)
	var tri: Array = _d["defis"].duplicate()
	tri.sort_custom(func(a, b): return a["rang"] < b["rang"] or (a["rang"] == b["rang"] and a["gain"] < b["gain"]))
	var tranche := -1
	for x: Dictionary in tri:
		if x["rang"] != tranche:
			tranche = x["rang"]
			_liste.add_child(Style.label(TRANCHES[tranche] + ("" if x["ouvert"] else "  (rang à atteindre)"), 20, Style.ACCENT if x["ouvert"] else Style.DOUX, true))
		_liste.add_child(_defi(x))
	_paris.add_child(Style.label("Parier sur un combat", 20, Style.ACCENT, true))
	var m := HBoxContainer.new()
	_paris.add_child(m)
	for n: int in Jeux.MISES:
		var b := Style.bouton(str(n), func():
			_mise = n
			_afficher(), 17)
		b.toggle_mode = true
		b.set_pressed_no_signal(n == _mise)
		b.disabled = n > _d["argent"]
		m.add_child(b)
	for i in 2:
		_paris.add_child(_parieur(i, _d["paris"][i]))
		if i == 0:
			var contre := Style.label("contre", 17, Style.DOUX)
			contre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_paris.add_child(contre)


func _cadre() -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 6, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	return [p, v]


func _defi(x: Dictionary) -> Control:
	var c := _cadre()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	c[1].add_child(h)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(Style.label(x["nom"], 20, Style.TEXTE if x["ouvert"] else Style.DOUX, true))
	var desc := Style.label(x["desc"], 16, Style.DOUX)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(desc)
	if x["fait"]:
		t.add_child(Style.label("Déjà gagné aujourd'hui : récompense réduite jusqu'à demain.", 15, Style.DOUX))
	var g := Style.label("%d %s%s" % [x["gain"], DB.MONNAIE, " et plus\npar vague" if x["vague"] else ""], 19, Style.ACCENT if x["ouvert"] else Style.DOUX, true)
	g.custom_minimum_size.x = 120
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(g)
	var b := Style.bouton("Relever" if x["ouvert"] else "Verrouillé", func():
		fermer()
		monde.jeux.choisir.rpc_id(1, _d["id"], x["id"]), 18)
	b.disabled = not x["ouvert"] or _d["occupee"]
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = 120
	h.add_child(b)
	return c[0]


func _parieur(i: int, x: Dictionary) -> Control:
	var c := _cadre()
	c[1].add_child(Style.label(x["nom"], 20, Style.TEXTE, true))
	var t := Style.label("%s, %s\nArme : %s" % [x["titre"], x["etat"], x["arme"]], 16, Style.DOUX)
	c[1].add_child(t)
	var b := Style.bouton("Parier %d, gain %d" % [_mise, roundi(_mise * x["cote"])], func():
		fermer()
		monde.jeux.parier.rpc_id(1, _d["id"], i, _mise), 18)
	b.disabled = _mise > _d["argent"] or _d["occupee"]
	c[1].add_child(b)
	return c[0]


# ============================================================ Pendant le spectacle

func tableau(t: String) -> void:
	if _tableau == null:
		_tableau = PanelContainer.new()
		_tableau.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tableau.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 6, 12))
		get_parent().add_child(_tableau)
		get_parent().move_child(_tableau, 1)
		_tableau_txt = Style.label("", 24, Style.TEXTE, true)
		_tableau_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tableau.add_child(_tableau_txt)
		_tableau.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_tableau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tableau.visible = t != ""
	_tableau_txt.text = t
	_tableau.offset_left = 0.0                 # il se recentre autour de son texte
	_tableau.offset_right = 0.0
	_tableau.offset_top = 156.0
	_tableau.offset_bottom = 156.0
