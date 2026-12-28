class_name CadreAnimal
extends VBoxContainer
## Au-dessus de la vie du joueur : l'animal qui l'accompagne, sa vie, son expérience et l'accès à ses ordres.

var monde: Monde
var _animal: Animal
var _nom: Label
var _etat: Label
var _vie: ProgressBar
var _xp: ProgressBar
var _bouton: Button
var _soin: Button
var _t := 0.0


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	custom_minimum_size.x = 260
	visible = false
	var h := HBoxContainer.new()
	add_child(h)
	_nom = Style.ombre(Style.label("", 17, Style.TEXTE, true))
	_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nom.clip_text = true
	h.add_child(_nom)
	_soin = Style.bouton("Soigner", _soigner, 14)
	_bouton = Style.bouton("Ordres", func(): monde.interface.ordres.ouvrir(_animal), 14)
	for b: Button in [_soin, _bouton]:
		for e: String in ["normal", "hover", "pressed"]:
			var s: StyleBox = Style.theme().get_stylebox(e, "Button").duplicate()
			s.set_content_margin_all(3)
			s.content_margin_left = 8
			s.content_margin_right = 8
			b.add_theme_stylebox_override(e, s)
		h.add_child(b)
	_vie = _barre(Style.VERT, 13)
	_xp = _barre(Color(0.62, 0.55, 0.90), 4)
	_etat = Style.ombre(Style.label("", 14, Style.DOUX))
	add_child(_etat)
	var bas := Control.new()
	bas.custom_minimum_size.y = 6
	add_child(bas)


func _barre(c: Color, h: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(260, h)
	b.add_theme_stylebox_override("fill", Style.plein(c))
	b.step = 0.01
	add_child(b)
	return b


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or monde.local == null:
		return
	_t = 0.15
	_animal = monde.entites.compagnon(monde.local.ident)
	visible = _animal != null
	if _animal == null:
		return
	var a := _animal
	_nom.text = "%s  niv. %d" % [a.nom, a.niveau]
	_vie.max_value = a.pv_max
	_vie.value = a.pv
	var part := a.pv / maxf(a.pv_max, 1.0)
	(_vie.get_theme_stylebox("fill") as StyleBoxTexture).modulate_color = Style.VERT if part > 0.5 else (Style.ACCENT if part > 0.25 else Style.ROUGE)
	_xp.max_value = a.xp_requis()
	_xp.value = a.xp
	_soin.visible = not a.mort and part < 0.95 and Inventaire.compter(monde.local.fiche.get("inv", []), "bandage") > 0 and a.global_position.distance_to(monde.local.global_position) < 7.0
	_bouton.text = Commandes.texte("Ordres ({interagir})")
	_bouton.tooltip_text = Commandes.texte("Regarde-le et appuie sur {interagir}, ou libère la souris avec {curseur} et clique ici.")
	_etat.text = etat_court(a, monde)
	_etat.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if a.soin == "inconscient" or part < 0.25 else Style.DOUX)


static func etat_court(a: Animal, m: Monde) -> String:
	if a.soin == "inconscient":
		return "Inconscient, à coucher dans un lit" if a.porteur == 0 else "Inconscient, sur des épaules"
	if a.soin == "convalescence":
		return "Se remet : encore %d h" % ceili(maxf(a.echeance - m.elevage.heure(), 0.0))
	if a.soin == "alite":
		return "Couché : réveil dans %d s" % ceili(maxf(a.echeance - m.elevage.heure(), 0.0) * 60.0)
	var r: String = "%d / %d   " % [roundi(a.pv), roundi(a.pv_max)]
	if a.a_bord:
		return r + "Dans le véhicule"
	if a.pv < a.pv_max * 0.25:
		return r + "Trop blessé pour se battre"
	return r + {"suivre": "Te suit", "rester": "T'attend", "base": "À la base", "travailler": "Récolte", "elevage": "À l'enclos"}.get(a.ordre, "") + ("" if a.ordre != "suivre" else ", " + DB.ATTITUDES[a.attitude][0].to_lower())


func _soigner() -> void:
	if is_instance_valid(_animal):
		monde.elevage.demander_soin.rpc_id(1, _animal.eid, "bandage")
