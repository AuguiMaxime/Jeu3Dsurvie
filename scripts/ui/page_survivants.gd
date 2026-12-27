class_name PageSurvivants
extends VBoxContainer
## Onglet « Survivants » : ceux qui nous accompagnent, puis les habitants de nos villes. Un ordre pour chacun, en un clic.

const ORDRES := {"suivre": "Me suivre", "rester": "Attendre ici", "ville": "Rejoindre ma ville"}

var monde: Monde
var _hash := 0
var _t := 0.0                  # avant de redemander les fiches des habitants
var _vu := 0.0
var _confirme := 0             # celui à qui on vient de dire « Va-t'en » une première fois
var _defile: ScrollContainer
var _liste: VBoxContainer


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defile = ScrollContainer.new()
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_defile)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 8)
	_defile.add_child(_liste)


func oublier() -> void:
	_hash = 0
	_confirme = 0
	_t = 0.0


## Les fiches des habitants viennent de l'hôte, par la page Royaume.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t -= delta
	_vu -= delta
	if _vu <= 0.0:
		_vu = 0.15
		maj()
	if _t <= 0.0:
		_t = 1.5
		monde.factions.demander.rpc_id(1, "")


func _miens() -> Array:
	return monde.entites.de_genre("survivant").filter(func(s): return s.maitre == monde.local.ident and not s.mort and not s.a_terre())


func _villes() -> Array:
	return monde.interface.page_royaume.villes_a_moi()


## Refaite seulement si quelque chose change, et jamais sous un clic ou un menu ouvert.
func maj() -> void:
	var moi := monde.local.global_position
	var miens := _miens()
	var villes := _villes()
	var h := hash([miens.map(func(s): return [s.eid, s.nom, s.ordre, roundi(s.pv / 5.0), roundi(s.global_position.distance_to(moi) / 5.0)]),
		villes.map(func(v): return [v["id"], v["nom"], v["noms"], v["en_route"]]), _confirme, monde.interface.page_royaume.a_confirmer()])
	if h == _hash or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _hash != 0:
		return
	if _liste.find_children("*", "OptionButton", true, false).any(func(b): return b.get_popup().visible):
		return
	_hash = h
	var haut := _defile.scroll_vertical
	Style.vider(_liste)
	_liste.add_child(Style.label("Avec moi (%d)" % miens.size(), 24, Style.TEXTE, true))
	if miens.is_empty():
		_liste.add_child(_texte("Personne ne t'accompagne pour l'instant. Aide les rescapés que tu croises, ou délivre les prisonniers des camps."))
	elif miens.size() > 1:
		var tous := HBoxContainer.new()
		tous.add_theme_constant_override("separation", 8)
		_liste.add_child(tous)
		for o: String in ["suivre", "rester"]:
			tous.add_child(Style.bouton("Tous : " + ORDRES[o].to_lower(), func():
				for s: Survivant in _miens():
					monde.recrues.ordonner.rpc_id(1, s.eid, o), 16))
	miens.sort_custom(func(a, b): return a.global_position.distance_squared_to(moi) < b.global_position.distance_squared_to(moi))
	for s: Survivant in miens:
		_liste.add_child(_ligne(s, moi, not villes.is_empty()))
	for v: Dictionary in villes:
		_liste.add_child(Style.label("%s (%d)" % [v["nom"], v["noms"].size()], 24, Style.TEXTE, true))
		if v["en_route"] > 0:
			_liste.add_child(_texte("%d en route vers la ville." % v["en_route"]))
		if v["noms"].is_empty():
			_liste.add_child(_texte("Personne n'y habite pour l'instant."))
		for g: Dictionary in v["noms"]:
			_liste.add_child(monde.interface.page_royaume.carte_habitant(v, g))
	_defile.set_deferred("scroll_vertical", haut)


func _texte(t: String) -> Label:
	var l := Style.label(t, 17, Style.DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _ligne(s: Survivant, moi: Vector3, ville: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 8, 14))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 3)
	h.add_child(t)
	t.add_child(Style.label(s.nom, 19, Style.TEXTE, true))
	t.add_child(Style.label("%s, à %d m.   Vie %d / %d" % ["T'attend" if s.ordre == "rester" else "Te suit", s.global_position.distance_to(moi), roundi(s.pv), roundi(s.pv_max)], 15, Style.DOUX))
	for o: String in ORDRES:
		var b := Style.bouton(ORDRES[o], func(): monde.recrues.ordonner.rpc_id(1, s.eid, o), 16)
		b.toggle_mode = true
		b.set_pressed_no_signal(s.ordre == o)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if o == "ville" and not ville:
			b.disabled = true
			b.tooltip_text = "Il te faut une ville : fonde la tienne (Construction, Ville) ou achète-en une."
		h.add_child(b)
	var eid := s.eid
	var part := Style.bouton("Sûr ? Clique encore" if _confirme == eid else "Va-t'en", func():
		if _confirme == eid:
			_confirme = 0
			monde.recrues.ordonner.rpc_id(1, eid, "partir")
		else:
			_confirme = eid, 16)
	part.tooltip_text = "Il quitte ton groupe pour de bon."
	part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(part)
	return p
