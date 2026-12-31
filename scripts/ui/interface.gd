class_name Interface
extends CanvasLayer
## Tout ce qui s'affiche à l'écran pendant la partie.

const BAS_DIALOGUE := 118.0      # entre la barre de dialogue et le bas de l'écran
const ONGLETS := ["Sac", "Fabrication", "Construction", "Compétences", "Animaux", "Survivants", "Blobs", "Royaume", "Carte", "Regrets"]

var monde: Monde
var _racine: Control
var _hud: Control
var _barres := {}
var _ronds := {}              # faim, soif, chaleur, infection -> Medaillon
var _cases_barre: Array[Case] = []
var _objectif: Label
var _objectif_n: Label
var _releve := {}             # soleil, temperature, argent -> [image, texte]
var _boussole: Control
var _invite: PanelContainer
var _invite_txt: Label
var _jauge: ProgressBar
var _jauge_txt: Label
var _messages: VBoxContainer
var _gains: VBoxContainer
var _aide: PanelContainer
var _aide_txt: Label
var _nom_objet: Label
var _munitions: Label
var _rouge: ColorRect
var _noir: ColorRect
var _noir_txt: Label
var _soigne := false
var _rideau: Tween             # un seul fondu au noir à la fois
var _viseur: Control
var _ecart := -1.0          # ouverture du viseur, -1 = un simple point
var _lunette: Control
var _attente: Control
var _attente_barre: ProgressBar
var _attente_txt: Label

var _menu: PanelContainer
var _onglet := ""
var _boutons_onglets := {}
var _pages := {}
var _cases_sac: Array[Case] = []
var _cases_boite: Array[Case] = []
var _boite: VBoxContainer
var _boite_grille: GridContainer
var _boite_titre: Label
var _cle := ""
var _detail: VBoxContainer
var _vestiaire: Vestiaire
var _dehors: Control         # lâcher un objet là le jette au sol
var carte: Carte
var arene: AreneUI
var commerce: CommerceUI
var casino: CasinoUI
var _page_blobs: PageBlobs
var _page_survivants: PageSurvivants
var page_royaume: PageRoyaume
var _page_animaux: PageAnimaux
var _page_regrets: PageRegrets
var ordres: PanneauOrdres
var cadre: CadreAnimal
var _curseur := false        # le joueur maintient la touche qui libère la souris

var _cat := {"Fabrication": "Outils", "Construction": "Structure"}
var _choix := {"Fabrication": "", "Construction": ""}
var _dialogue: PanelContainer
var _dialogue_nom: Label
var _dialogue_txt: Label
var _dialogue_suite: Array = []
var _dialogue_b: Button
var _dialogue_choix: HBoxContainer
var _reponses: Array = []
var _annexes: VBoxContainer
var _pause: PanelContainer
var _registre: Registre
var ecriteau: Ecriteau
var panneau: PanneauConstruction
var tas: RamassageUI
var _boite_actions: HBoxContainer
var _boite_etat: EtatConstruction
var _fige := 0               # la touche qui ferme une fenêtre ne doit pas en rouvrir une
var _t := 0.0


func _ready() -> void:
	layer = 5
	_racine = Control.new()
	_racine.theme = Style.theme()
	_racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_racine)
	_creer_hud()
	_creer_menu()
	_creer_dialogue()
	commerce = CommerceUI.new(monde)
	_racine.add_child(commerce)
	arene = AreneUI.new(monde)
	_racine.add_child(arene)
	casino = CasinoUI.new(monde)
	_racine.add_child(casino)
	ordres = PanneauOrdres.new(monde)
	_racine.add_child(ordres)
	_creer_pause()
	_registre = Registre.new()
	_racine.add_child(_registre)
	ecriteau = Ecriteau.new()
	_racine.add_child(ecriteau)
	panneau = PanneauConstruction.new(monde)
	_racine.add_child(panneau)
	tas = RamassageUI.new(monde)
	_racine.add_child(tas)
	_noir = ColorRect.new()
	_noir.color = Color.BLACK
	_noir.modulate.a = 0.0
	_noir.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.add_child(_noir)
	_noir_txt = Style.label("", 34, Style.TEXTE, true)
	_noir_txt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_noir_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_noir_txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_noir.add_child(_noir_txt)
	_creer_attente()
	Reglages.touches_changees.connect(fiche_changee)


func _plein(n: Control) -> Control:
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


## Place un élément sur un coin ou un bord de l'écran.
func _ancrer(n: Control, preset: int, marge := 24) -> void:
	n.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, marge)
	if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT]:
		n.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	elif preset in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER]:
		n.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM]:
		n.grow_vertical = Control.GROW_DIRECTION_BEGIN
	elif preset in [Control.PRESET_CENTER, Control.PRESET_CENTER_RIGHT]:
		n.grow_vertical = Control.GROW_DIRECTION_BOTH


# ============================================================ HUD

func _creer_hud() -> void:
	_rouge = ColorRect.new()
	_plein(_rouge)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/vignette.gdshader")
	_rouge.material = mat
	_racine.add_child(_rouge)
	_hud = _plein(Control.new())
	_racine.add_child(_hud)
	_hud.add_child(Discretion.new(monde))
	# Viseur
	_viseur = Control.new()
	_viseur.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_viseur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viseur.draw.connect(func():
		_viseur.draw_circle(Vector2.ZERO, 3.2, Color(0, 0, 0, 0.5))
		_viseur.draw_circle(Vector2.ZERO, 2.0, Color(1, 1, 1, 0.85))
		if _ecart >= 0.0:
			for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var de := d * (7.0 + _ecart * 38.0)
				_viseur.draw_line(de - d, de + d * 10.0, Color(0, 0, 0, 0.5), 4.0)
				_viseur.draw_line(de, de + d * 9.0, Color(1, 1, 1, 0.85), 2.0))
	_lunette = Control.new()
	_lunette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lunette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lunette.visible = false
	_lunette.draw.connect(_dessiner_lunette)
	_hud.add_child(_lunette)
	_hud.add_child(_viseur)
	# Jauges de survie
	var support := _panneau(Style.plaque(16))
	_hud.add_child(support)
	var bas := VBoxContainer.new()
	bas.add_theme_constant_override("separation", 9)
	support.add_child(bas)
	cadre = CadreAnimal.new(monde)
	bas.add_child(cadre)
	for d in [["pv", "vie", Style.ROUGE, 18], ["souffle", "souffle", Color(0.84, 0.76, 0.50), 9]]:
		bas.add_child(_barre(d[0], d[1], d[2], d[3]))
	var ronds := HBoxContainer.new()
	ronds.add_theme_constant_override("separation", 8)
	for d in [["faim", Color(0.80, 0.50, 0.20)], ["soif", Color(0.25, 0.53, 0.75)], ["chaleur", Color(0.82, 0.33, 0.17)], ["infection", Color(0.46, 0.60, 0.17)]]:
		var r := Medaillon.new(d[0], d[1])
		_ronds[d[0]] = r
		ronds.add_child(r)
	bas.add_child(ronds)
	_ancrer(support, Control.PRESET_BOTTOM_LEFT, 18)
	# Barre d'objets
	var centre := VBoxContainer.new()
	centre.add_theme_constant_override("separation", 6)
	_nom_objet = Style.ombre(Style.label("", 18))
	_nom_objet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre.add_child(_nom_objet)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 6)
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in DB.TAILLE_BARRE:
		var c := Case.new(monde, "inv", i, 62, str(i + 1))
		_suivre_touches(c._num, "{case_%d}" % (i + 1))
		_cases_barre.append(c)
		rangee.add_child(c)
	var ceinture := _panneau(Style.plaque(10))
	ceinture.add_child(rangee)
	centre.add_child(ceinture)
	_hud.add_child(centre)
	_ancrer(centre, Control.PRESET_CENTER_BOTTOM, 18)
	_munitions = Style.ombre(Style.label("", 30, Style.TEXTE, true))
	var fm := Style.plaque(10)
	fm.content_margin_left = 50
	fm.content_margin_right = 18
	_munitions.add_theme_stylebox_override("normal", fm)
	var im := Style.image_picto("munitions", 34)
	im.position = Vector2(12, 12)
	_munitions.add_child(im)
	_hud.add_child(_munitions)
	_ancrer(_munitions, Control.PRESET_BOTTOM_RIGHT, 18)
	# Objectif
	var obj := VBoxContainer.new()
	obj.add_theme_constant_override("separation", 0)
	obj.add_child(Style.label("Objectif", 21, Style.ENCRE_ROUGE, true))
	_objectif = Style.label("", 18, Style.ENCRE)
	_objectif.custom_minimum_size.x = 310
	_objectif.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj.add_child(_objectif)
	_objectif_n = Style.label("", 17, Style.ENCRE_DOUCE)
	obj.add_child(_objectif_n)
	_annexes = VBoxContainer.new()
	_annexes.add_theme_constant_override("separation", 2)
	obj.add_child(_annexes)
	var note := _panneau(Style.matiere("papier", 18, 20))
	note.add_child(obj)
	_hud.add_child(note)
	_ancrer(note, Control.PRESET_TOP_LEFT, 14)
	# Boussole et heure
	_boussole = Control.new()
	_boussole.custom_minimum_size = Vector2(560, 104)
	_boussole.clip_contents = true
	_boussole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boussole.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_boussole.draw.connect(_dessiner_boussole)
	_hud.add_child(_boussole)
	_ancrer(_boussole, Control.PRESET_CENTER_TOP, 12)
	var releve := VBoxContainer.new()
	releve.add_theme_constant_override("separation", 3)
	for r: String in ["soleil", "temperature", "argent"]:
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 8)
		var i := Style.image_picto(r, 24)
		var t := Style.label("", 18)
		ligne.add_child(i)
		ligne.add_child(t)
		releve.add_child(ligne)
		_releve[r] = [i, t]
	var pr := _panneau(Style.plaque(14))
	pr.add_child(releve)
	_hud.add_child(pr)
	_ancrer(pr, Control.PRESET_TOP_RIGHT, 14)
	# Invite et jauge
	var milieu := VBoxContainer.new()
	milieu.add_theme_constant_override("separation", 8)
	milieu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_invite = PanelContainer.new()
	_invite.add_theme_stylebox_override("panel", Style.plaque(11))
	_invite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_invite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var touche := PanelContainer.new()
	touche.add_theme_stylebox_override("panel", Style.matiere("touche", 7, 3))
	var lt := _suivre_touches(Style.label("", 17, Color(0.08, 0.07, 0.05), true), " {interagir} ")
	touche.add_child(lt)
	h.add_child(touche)
	_invite_txt = Style.label("", 18)
	h.add_child(_invite_txt)
	_invite.add_child(h)
	milieu.add_child(_invite)
	_jauge_txt = Style.ombre(Style.label("", 16))
	_jauge_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	milieu.add_child(_jauge_txt)
	_jauge = ProgressBar.new()
	_jauge.max_value = 1.0
	_jauge.step = 0.001
	_jauge.show_percentage = false
	_jauge.custom_minimum_size = Vector2(260, 10)
	_jauge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	milieu.add_child(_jauge)
	_hud.add_child(milieu)
	milieu.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	milieu.offset_top = 90
	_invite.modulate.a = 0.0
	_jauge.visible = false
	# Messages et gains
	_messages = VBoxContainer.new()
	_messages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_messages)
	_messages.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_messages.offset_top = 118
	_gains = VBoxContainer.new()
	_gains.alignment = BoxContainer.ALIGNMENT_END
	_gains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_gains)
	_ancrer(_gains, Control.PRESET_CENTER_RIGHT)
	# Aide du mode construction
	_aide = PanelContainer.new()
	_aide.add_theme_stylebox_override("panel", Style.plaque(14))
	_aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aide_txt = Style.label("", 17)
	_aide_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.add_child(_aide_txt)
	_hud.add_child(_aide)
	_aide.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_aide.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_aide.offset_bottom = -152
	_aide.offset_top = -152
	_aide.visible = false


func _panneau(fond: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", fond)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Une jauge en longueur, son pictogramme à gauche ; la valeur s'écrit dessus si elle est assez haute.
func _barre(cle: String, dessin: String, c: Color, h: float) -> Control:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	v.add_child(Style.image_picto(dessin, 26))
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(222, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("fill", Style.plein(c))
	v.add_child(b)
	var t := Style.ombre(Style.label("", 15))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.visible = h >= 15.0
	b.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_barres[cle] = [b, t]
	return v


func _dessiner_boussole() -> void:
	if monde.local == null:
		return
	var milieu := _boussole.size.x / 2
	var f := Style.police_titre()
	var cap := monde.local.lacet
	# La règle de cuir : graduations et points cardinaux
	_boussole.draw_texture(Style.texture("ruban"), Vector2(milieu - 230, 0))
	for k in 24:
		var a := angle_difference(cap, -k * PI / 12)
		var x := milieu - a / 1.3 * 205.0
		if absf(a) > 1.25:
			continue
		if k % 3 != 0:
			_boussole.draw_line(Vector2(x, 13), Vector2(x, 21), Color(Style.DOUX, 0.6), 1.5)
			continue
		var t: String = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"][k / 3]
		var taille := 22 if k % 6 == 0 else 15
		var larg := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		_boussole.draw_string(f, Vector2(x - larg / 2, 24 if k % 6 == 0 else 22), t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(1.0, 0.45, 0.32) if k == 0 else (Style.TEXTE if k % 6 == 0 else Style.DOUX))
	_boussole.draw_colored_polygon(PackedVector2Array([Vector2(milieu - 6, 0), Vector2(milieu + 6, 0), Vector2(milieu, 9)]), Style.ACCENT)
	# Les lieux, avec leur signe de la carte, les plus pressants d'abord
	var reperes := []
	var ajouter := func(ou: Vector3, nom: String, dessin: String, c: Color, teinte: Color) -> void:
		var d := ou - monde.local.global_position
		reperes.append([angle_difference(cap, atan2(-d.x, -d.z)), nom, dessin, c, teinte])
	if monde.local.fiche.get("appel") is Vector3:
		ajouter.call(monde.local.fiche["appel"], "À l'aide !", "appel", Color(1.0, 0.55, 0.45), Color.WHITE)
	if carte.marqueur is Vector3:
		var d: Vector3 = carte.marqueur - monde.local.global_position
		ajouter.call(carte.marqueur, "%d m" % roundi(Vector2(d.x, d.z).length()), "marqueur", Color(1.0, 0.66, 0.82), Color.WHITE)
	for q: Dictionary in monde.local.fiche.get("principales", []):
		ajouter.call(q["ou"], q["court"], "quete", Color(1.0, 0.82, 0.38), Color.WHITE)
	for q: Dictionary in monde.local.fiche.get("annexes", []):
		ajouter.call(q["ou"], q["nom"] if q["fini"] else q["court"], "annexe", Color(0.62, 0.88, 1.0), Color.WHITE)
	for i: int in carte.decouverts:
		var l: Dictionary = monde.gen.lieux[i]
		var d: Vector3 = l["pos"] - monde.local.global_position
		var t: String = l["type"]
		var loin := Vector2(d.x, d.z).length()
		if not t in Carte.PETITS and loin > 45.0 and (not monde.grand or loin < (350.0 if t in ["bivouac", "infeste", "nid", "repaire", "bagne", "arene"] else 900.0)):
			ajouter.call(l["pos"], l["nom"] if monde.grand else {"village": "Village", "camp": "Camp", "ville": "Ville"}[t], Carte.signe(t), Style.TEXTE, carte.couleur(l))
	# Un nom qui en toucherait un autre descend d'une ligne
	var pris: Array[Rect2] = []
	for r: Array in reperes:
		if absf(r[0]) > 1.3:
			continue
		var larg := f.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var place := Rect2(milieu - r[0] / 1.3 * 205.0 - 11, 38, larg + 32, 20)
		while pris.any(func(p: Rect2) -> bool: return p.intersects(place)):
			place.position.y += 22
		pris.append(place)
		var o := 1.0 - pow(absf(r[0]) / 1.3, 3)
		_boussole.draw_texture_rect(Style.picto(r[2]), Rect2(place.position + Vector2(0, -1), Vector2(22, 22)), false, Color(r[4], o))
		var ou := place.position + Vector2(25, 15)
		_boussole.draw_string_outline(f, ou, r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color(0.08, 0.05, 0.03, 0.8 * o))
		_boussole.draw_string(f, ou, r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(r[3], o))


func _process(delta: float) -> void:
	if monde.local == null or monde.local.fiche.is_empty():
		return
	_t -= delta
	if _dialogue.visible:
		Style.centrer(_dialogue, BAS_DIALOGUE)
	_boussole.queue_redraw()
	var j := monde.local
	_barres["souffle"][0].max_value = j.souffle_max
	_barres["souffle"][0].value = j.souffle
	var danger := 0.0
	if j.fiche["pv"] < 30.0:
		danger = (1.0 - j.fiche["pv"] / 30.0) * 0.5 + sin(Time.get_ticks_msec() * 0.005) * 0.06
	var v: float = _rouge.material.get_shader_parameter("force") if _rouge.material.get_shader_parameter("force") != null else 0.0
	_rouge.material.set_shader_parameter("force", maxf(v - delta * 1.2, danger))
	if _t <= 0.0:
		_t = 0.5
		carte.reperer()
		_releve["soleil"][0].texture = Style.picto("lune" if monde.ciel.nuit() else "soleil")
		_releve["soleil"][1].text = monde.ciel.texte_heure()
		_releve["temperature"][1].text = "%d °C ressentis" % roundi(j.fiche.get("ressenti", 15.0))
		_releve["argent"][1].text = "%d %s" % [j.fiche["argent"], DB.MONNAIE]
		_maj_boss()
		_maj_annexes()
	var lunette := j.dans_lunette() and _onglet == "" and j.vehicule == null
	if _lunette.visible != lunette:
		_lunette.visible = lunette
	_munitions.visible = _munitions.text != "" and not is_instance_valid(_bord_v)
	_viseur.visible = _onglet == "" and j.vehicule == null and not lunette
	var ecart := j.imprecision()
	if absf(ecart - _ecart) > 0.004:
		_ecart = ecart
		_viseur.queue_redraw()
	_maj_bord()
	_curseur = Input.is_action_pressed("curseur") and j.vehicule == null and not j.mort
	var capture := monde.jeu_actif()
	var mode := Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode


## Vue dans la lunette : un rond, une croix, tout le reste est noir.
func _dessiner_lunette() -> void:
	var t := _lunette.size
	var c := t / 2.0
	var r := t.y * 0.45
	var bord := t.length()
	_lunette.draw_arc(c, (r + bord) / 2.0, 0.0, TAU, 96, Color.BLACK, bord - r)
	for k in 6:
		_lunette.draw_arc(c, r - k * 3.0, 0.0, TAU, 96, Color(0, 0, 0, 0.5 - k * 0.08), 3.5)
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_lunette.draw_line(c + d * 6.0, c + d * r, Color(0, 0, 0, 0.85), 1.5)
		_lunette.draw_line(c + d * r * 0.45, c + d * r, Color(0, 0, 0, 0.9), 5.0)
	for k in range(1, 4):
		_lunette.draw_line(c + Vector2(-7, k * r * 0.1), c + Vector2(7, k * r * 0.1), Color(0, 0, 0, 0.85), 1.5)
	_lunette.draw_circle(c, 2.0, Color(0.9, 0.15, 0.1))


# --- Tableau de bord ---

var _bord: PanelContainer
var _bord_vitesse: Label
var _bord_infos: Label
var _bord_essence: ProgressBar
var _bord_etat: ProgressBar
var _bord_v: Vehicule

func tableau_de_bord(v: Vehicule) -> void:
	_bord_v = v
	if _bord == null:
		_bord = _panneau(Style.plaque(16))
		var lignes := VBoxContainer.new()
		lignes.add_theme_constant_override("separation", 6)
		_bord.add_child(lignes)
		_bord_vitesse = Style.ombre(Style.label("", 44, Style.TEXTE, true))
		_bord_vitesse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_bord_infos = Style.ombre(Style.label("", 17, Style.DOUX))
		_bord_infos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lignes.add_child(_bord_infos)
		lignes.add_child(_bord_vitesse)
		for t: Array in [["Essence", Color(0.90, 0.68, 0.28)], ["État", Color(0.62, 0.72, 0.78)]]:
			var b := ProgressBar.new()
			b.show_percentage = false
			b.custom_minimum_size = Vector2(230, 11)
			b.add_theme_stylebox_override("fill", Style.plein(t[1]))
			var n := Style.ombre(Style.label(t[0], 15, Style.DOUX))
			b.set_meta("nom", n)
			lignes.add_child(n)
			lignes.add_child(b)
			if t[0] == "Essence":
				_bord_essence = b
			else:
				_bord_etat = b
		_hud.add_child(_bord)
		_ancrer(_bord, Control.PRESET_BOTTOM_RIGHT, 18)
	_bord.visible = v != null
	if v == null:
		return
	_bord_essence.visible = v.def["reservoir"] > 0.0
	_bord_essence.get_meta("nom").visible = v.def["reservoir"] > 0.0
	var aide := "{avant} {arriere} {gauche} {droite} conduire, {interagir} descendre"
	if monde.local.siege != 0:
		aide = "{interagir} descendre"
	else:
		match v.def["genre"]:
			"helico": aide = "{sauter} monter, {accroupi} descendre, {avant} {arriere} avancer ou reculer, {gauche} {droite} tourner, {interagir} sortir une fois posé"
			"avion": aide = "{avant} {arriere} gaz, {gauche} {droite} virer, {sauter} lever le nez, {accroupi} le baisser, {interagir} sortir une fois posé"
			_: aide += ", {sauter} frein à main" + (", {courir} pédaler plus fort" if v.type == "velo" else "")
		aide += ", {frapper} " + ("sonnette" if v.type == "velo" else "klaxon")
		if v.def.has("phares"):
			aide += ", {ordre} phares"
	message(Commandes.texte(aide))


func _maj_bord() -> void:
	if _bord_v == null or not is_instance_valid(_bord_v):
		return
	var v := _bord_v
	_bord_vitesse.text = "%d km/h" % roundi(absf(v.vitesse) * 3.6)
	var infos := v.nom
	if v.def["genre"] == "avion":
		infos += "   gaz %d %%" % roundi(v.gaz * 100.0)
	elif v.def["genre"] == "helico":
		infos += "   rotor %d %%" % roundi(v.gaz * 100.0)
	if v.vol:
		infos += "   altitude %d m" % roundi(maxf(v.position.y - maxf(monde.gen.hauteur(v.position.x, v.position.z), 0.0), 0.0))
	_bord_infos.text = infos
	_bord_essence.max_value = maxf(v.def["reservoir"], 1.0)
	_bord_essence.value = v.carburant
	_bord_essence.get_meta("nom").text = "Essence  %d / %d L" % [roundi(v.carburant), v.def["reservoir"]]
	_bord_essence.get_meta("nom").add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if v.carburant < v.def["reservoir"] * 0.12 else Style.DOUX)
	_bord_etat.max_value = v.pv_max
	_bord_etat.value = v.pv
	_bord_etat.get_meta("nom").text = "État  %d %%" % roundi(v.pv / v.pv_max * 100.0)


## Nom et vie du monstre quand on entre dans son antre.
var _boss: VBoxContainer
var _boss_nom: Label
var _boss_vie: ProgressBar
func _maj_boss() -> void:
	var z: Zombie = null
	for e: Entite in monde.entites.liste.values():
		if e is Zombie and e.def.has("boss") and not e.mort and e.global_position.distance_to(monde.local.global_position) < 26.0:
			z = e
	if _boss == null:
		_boss = VBoxContainer.new()
		_boss_nom = Style.ombre(Style.label("", 24, Style.TEXTE, true))
		_boss_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_vie = ProgressBar.new()
		_boss_vie.show_percentage = false
		_boss_vie.custom_minimum_size = Vector2(520, 14)
		_boss_vie.add_theme_stylebox_override("fill", Style.plein(Style.ROUGE))
		_boss.add_child(_boss_nom)
		_boss.add_child(_boss_vie)
		_hud.add_child(_boss)
		_ancrer(_boss, Control.PRESET_CENTER_TOP, 145)
	_boss.visible = z != null
	if z:
		_boss_nom.text = z.nom
		_boss_vie.max_value = z.pv_max
		create_tween().tween_property(_boss_vie, "value", z.pv, 0.3)


## Les services promis aux voyageurs, sous l'objectif, avec le même signe que sur la carte.
func _maj_annexes() -> void:
	var l := []
	for q: Dictionary in monde.local.fiche.get("annexes", []):
		var d := Vector2(q["ou"].x - monde.local.global_position.x, q["ou"].z - monde.local.global_position.z).length()
		var etat: String = ("%s n'est plus : onglet Regrets" if monde.annexes.parti(q["donneur"]) else "Retourne voir %s") % q["nom"] if q["fini"] else q["titre"] + (" (%d / %d)" % [q["n"], q["nb"]] if q["nb"] > 1 else "")
		l.append("%s, à %d m" % [etat, roundi(d / 10.0) * 10])
	if l == _annexes.get_meta("lignes", []):
		return
	_annexes.set_meta("lignes", l)
	Style.vider(_annexes)
	for t: String in l:
		var h := HBoxContainer.new()
		var i := Style.image_picto("annexe", 24)
		i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(i)
		var n := Style.label(t, 17, Style.ENCRE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size.x = 280
		h.add_child(n)
		_annexes.add_child(h)


func fiche_changee() -> void:
	if monde.local == null or monde.local.fiche.is_empty():
		return
	var f := monde.local.fiche
	_barres["pv"][0].max_value = f["pv_max"]
	_barres["pv"][0].value = f["pv"]
	_barres["pv"][1].text = "%d / %d" % [roundi(f["pv"]), roundi(f["pv_max"])]
	for k: String in _ronds:
		_ronds[k].montrer(f[k], f[k] < 20.0 if k != "infection" else f[k] > 60.0)
	for i in DB.TAILLE_BARRE:
		_cases_barre[i].maj(f["inv"][i], i == f["main"])
	var c = f["inv"][f["main"]]
	_nom_objet.text = Rarete.nom(c) if c != null else ""
	_munitions.text = ""
	if c != null and DB.OBJETS[c["id"]].has("munition"):
		var arme: Dictionary = DB.OBJETS[c["id"]]
		var m := Combat.munition(f, c["id"])
		_munitions.text = "%d" % Inventaire.compter(f["inv"], m)
		if arme.has("chargeur"):
			_munitions.text = "%d / %s" % [Combat.dans_chargeur(f, c["id"]), _munitions.text]
		elif arme.has("munitions"):
			_munitions.text = "%s  %s" % [DB.nom_objet(m), _munitions.text]
	elif c != null and DB.OBJETS[c["id"]]["type"] == "jet":
		_munitions.text = "%d" % c["n"]
	if f.get("bagne", "") != "":           # esclave : on ne pense plus qu'à l'ordre reçu
		var o: Dictionary = f.get("ordre", {})
		_objectif.text = Commandes.texte(o.get("texte", "Esclave : attends les ordres"))
		_objectif_n.text = "%d / %d" % [o["n"], o["nb"]] if o.get("nb", 1) > 1 else ""
	elif f["quete"] < DB.QUETES.size():
		var q: Dictionary = DB.QUETES[f["quete"]]
		_objectif.text = Commandes.texte(q["titre"])
		if q["evt"] == "parler" and monde.regrets.absent("refuge:" + q["cible"]):
			_objectif.text += Commandes.texte(" (à ressusciter dans l'onglet Regrets, {menu})")
		_objectif_n.text = "%d / %d" % [f["quete_n"], q["nb"]] if q["nb"] > 1 else ""
	else:
		_objectif.text = "Survivre, explorer, agrandir ta base"
		_objectif_n.text = ""
	if _onglet != "":
		_maj_page()
	if panneau.visible:
		panneau.maj()


func message(texte: String) -> void:
	texte = Commandes.texte(texte)      # l'hôte envoie {interagir}, chacun lit sa propre touche
	for e in _messages.get_children():
		if e.text == texte:
			return
	var l := Style.ombre(Style.label(texte, 21))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messages.add_child(l)
	if _messages.get_child_count() > 4:
		_messages.get_child(0).queue_free()
	var tw := l.create_tween()
	tw.tween_interval(3.5 + texte.length() * 0.03)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func gain(id: String, n: int) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(Style.ombre(Style.label("+%d  %s" % [n, DB.nom_objet(id)], 18)))
	h.add_child(Style.image(DB.icone(id), 34))
	_gains.add_child(h)
	var tw := h.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(h, "modulate:a", 0.0, 0.5)
	tw.tween_callback(h.queue_free)


func invite(cible: Dictionary) -> void:
	_invite.modulate.a = 0.0 if cible.is_empty() else 1.0
	if not cible.is_empty():
		_invite_txt.text = cible["texte"]


func jauge(v: float, texte := "") -> void:
	_jauge.visible = v >= 0.0
	_jauge.value = v
	_jauge_txt.text = texte if v >= 0.0 else ""


func aide_construction(nom: String) -> void:
	_aide.visible = nom != ""
	if nom == "Démolition":
		_aide_txt.text = Commandes.texte("Démolition : vise une construction\n{frapper}, ou {interagir} maintenu : démolir (rend la moitié)      {viser} : quitter")
	else:
		_aide_txt.text = nom + Commandes.texte("\n{frapper} : poser      {tourner} : tourner      {interagir} maintenu : détruire      {viser} : quitter")


func blessure(degats: float) -> void:
	_rouge.material.set_shader_parameter("force", clampf(0.35 + degats * 0.02, 0.0, 0.9))


func _nouveau_rideau() -> Tween:
	if _rideau:
		_rideau.kill()
	_soigne = false
	_rideau = create_tween()
	return _rideau


func ecran_capture(texte: String) -> void:
	fermer_menu()
	ordres.fermer()
	panneau.fermer()
	tas.fermer()
	_noir_txt.text = ""
	var tw := _nouveau_rideau()
	tw.tween_property(_noir, "modulate:a", 1.0, 1.8)
	tw.tween_callback(func(): _noir_txt.text = texte)
	tw.tween_interval(3.6)
	tw.tween_callback(func(): _noir_txt.text = "")
	tw.tween_property(_noir, "modulate:a", 0.0, 1.6)


## Soins à l'infirmerie : le noir, un mot, puis le jour revient. Le joueur ne bouge pas pendant ce temps.
func ecran_soin(texte: String) -> void:
	fermer_menu()
	ordres.fermer()
	_noir_txt.text = ""
	var tw := _nouveau_rideau()
	_soigne = true
	tw.tween_property(_noir, "modulate:a", 1.0, 0.9)
	tw.tween_callback(func(): _noir_txt.text = texte)
	tw.tween_interval(2.4)
	tw.tween_callback(func():
		_noir_txt.text = ""
		_soigne = false)
	tw.tween_property(_noir, "modulate:a", 0.0, 1.4)


func fondu(texte: String) -> void:
	_noir_txt.text = texte
	var tw := _nouveau_rideau()
	_noir.modulate.a = 1.0
	tw.tween_interval(1.8)
	tw.tween_property(_noir, "modulate:a", 0.0, 1.4)


func sauvegarde_faite() -> void:
	message("Partie sauvegardée")


# ============================================================ Chargement

func _creer_attente() -> void:
	_attente = ColorRect.new()
	_attente.color = Color(0.075, 0.055, 0.04)
	_attente.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(_attente)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_attente.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	_attente_txt = Style.label("", 26, Style.TEXTE, true)
	_attente_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_attente_txt)
	_attente_barre = ProgressBar.new()
	_attente_barre.max_value = 1.0
	_attente_barre.step = 0.01
	_attente_barre.show_percentage = false
	_attente_barre.custom_minimum_size = Vector2(420, 8)
	v.add_child(_attente_barre)
	var astuce := Style.label(["Les zombies entendent mieux qu'ils ne voient.", "Près de ta base, le craft pioche directement dans tes coffres.", "Un manteau de cuir change tout la nuit.", "Collier en main et sans courir, même un cerf se laisse approcher.", "Plus ton animal se bat, plus il devient fort.", "Un animal inconscient se porte sur les épaules : Nour saura le soigner.", "Un chien qui grogne a senti des zombies avant toi.", "Un blob qui te suit porte aussi tes marchandises au marché.", "Un blob endormi au travail se réveille dès que tu approches."].pick_random(), 18, Style.DOUX)
	astuce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(astuce)


func chargement(v: float, texte := "") -> void:
	_attente.visible = v >= 0.0
	_attente_barre.value = v
	if texte != "":
		_attente_txt.text = texte


# ============================================================ Menu

## L'éditeur de carte ne garde de l'interface que les messages.
func cacher() -> void:
	for n in _hud.get_children():
		if n != _messages:
			n.visible = false


## Le joueur blobe : la réaction du blob, puis tout se brouille, des bruits idiots, et le récit qui n'explique rien.
func ecran_blobage(nom: String, textes: Array) -> void:
	fermer_menu()
	ordres.fermer()
	var flou := ColorRect.new()
	_plein(flou)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/flou_ecran.gdshader")
	mat.set_shader_parameter("force", 0.0)
	flou.material = mat
	_racine.add_child(flou)
	_nouveau_rideau()
	_soigne = true
	var tw := _rideau
	tw.tween_method(func(x: float): mat.set_shader_parameter("force", x), 0.0, 1.0, 0.9)
	for k in 6:
		tw.tween_callback(_bruit_de_blobage.bind(flou))
		tw.tween_interval(0.75)
	tw.tween_callback(func():
		_soigne = false
		dialogue(nom, textes))
	tw.tween_method(func(x: float): mat.set_shader_parameter("force", x), 1.0, 0.0, 1.0)
	flou.tree_exiting.connect(func(): _soigne = false)
	# Le rideau peut être repris par autre chose (une capture) : le flou part de toute façon
	get_tree().create_timer(6.6).timeout.connect(flou.queue_free)


func _bruit_de_blobage(sur: Control) -> void:
	var l := Style.label(Textes.hasard("Blober : bruits derrière la porte"), randi_range(34, 58), Style.TEXTE, true)
	sur.add_child(l)
	l.position = sur.size * Vector2(randf_range(0.12, 0.62), randf_range(0.15, 0.75))
	l.rotation = randf_range(-0.2, 0.2)
	Sons.jouer(["blob", "coup_bois", "rebond", "sonnette", "blobage"].pick_random())
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50.0, 1.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(1.0)


func occupe() -> bool:
	return _soigne or _curseur or ordres.visible or _onglet != "" or commerce.visible or casino.visible or arene.visible or _dialogue.visible or _pause.visible or _attente.visible or _registre.visible or ecriteau.visible or panneau.visible or tas.visible or Engine.get_physics_frames() < _fige


func conteneur_ouvert() -> String:
	return _cle


func _creer_menu() -> void:
	_dehors = Control.new()
	_dehors.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dehors.visible = false
	_racine.add_child(_dehors)
	_menu = PanelContainer.new()
	_racine.add_child(_menu)
	for n: Control in [_dehors, _menu]:
		n.set_drag_forwarding(Callable(), _peut_jeter, _jeter)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.offset_left = 120
	_menu.offset_right = -120
	_menu.offset_top = 48
	_menu.offset_bottom = -48
	_menu.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	_menu.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	for o: String in ONGLETS:
		var b := Style.bouton(o, func(): ouvrir_menu(o), 21)
		b.add_theme_font_override("font", Style.police_titre())
		b.toggle_mode = true
		h.add_child(b)
		_boutons_onglets[o] = b
	var vide := Control.new()
	vide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(vide)
	h.add_child(_suivre_touches(Style.bouton("", fermer_menu), "Fermer ({menu})"))
	for o: String in ONGLETS:
		var p: BoxContainer = VBoxContainer.new() if o in ["Compétences", "Animaux", "Survivants", "Regrets"] else HBoxContainer.new()
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.add_theme_constant_override("separation", 22)
		p.visible = false
		v.add_child(p)
		_pages[o] = p
	_creer_sac(_pages["Sac"])
	for o in ["Fabrication", "Construction"]:
		_creer_catalogue(o)
	_page_animaux = PageAnimaux.new(monde)
	_pages["Animaux"].add_child(_page_animaux)
	_page_survivants = PageSurvivants.new(monde)
	_pages["Survivants"].add_child(_page_survivants)
	_page_blobs = PageBlobs.new(monde)
	_pages["Blobs"].add_child(_page_blobs)
	page_royaume = PageRoyaume.new(monde)
	_pages["Royaume"].add_child(page_royaume)
	carte = Carte.new()
	carte.monde = monde
	carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pages["Carte"].add_child(carte)
	_pages["Carte"].add_child(Carte.legende())
	_page_regrets = PageRegrets.new(monde)
	_pages["Regrets"].add_child(_page_regrets)
	_boutons_onglets["Regrets"].visible = false      # il apparaît au premier donneur de quête tué


## Lâché hors des cases, un objet tombe au sol.
func _peut_jeter(_p: Vector2, d: Variant) -> bool:
	return _onglet == "Sac" and d is Dictionary and d.has("cle")


func _jeter(_p: Vector2, d: Variant) -> void:
	if d["cle"] == CaseTenue.CLE:
		monde.actions.jeter_equipement.rpc_id(1, d["emplacement"])
	else:
		monde.actions.jeter.rpc_id(1, d["cle"], d["i"], Input.is_key_pressed(KEY_CTRL))


func _creer_sac(p: Container) -> void:
	_boite = VBoxContainer.new()
	_boite.add_theme_constant_override("separation", 10)
	var th := HBoxContainer.new()
	_boite_titre = Style.label("", 24, Style.TEXTE, true)
	_boite_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(_boite_titre)
	th.add_child(Style.bouton("Tout prendre", func(): monde.actions.tout_prendre.rpc_id(1, _cle)))
	_boite.add_child(th)
	_boite_grille = GridContainer.new()
	_boite_grille.columns = 6
	_boite_grille.mouse_filter = Control.MOUSE_FILTER_STOP      # lâcher entre deux cases ne jette rien
	_boite.add_child(_boite_grille)
	_boite_actions = HBoxContainer.new()
	_boite_actions.add_theme_constant_override("separation", 8)
	var b1 := Style.bouton("Tout déposer", func(): monde.actions.ranger.rpc_id(1, _cle, true))
	b1.tooltip_text = "Vide le sac, sauf ta barre rapide."
	var b2 := Style.bouton("Compléter", func(): monde.actions.ranger.rpc_id(1, _cle, false))
	b2.tooltip_text = "Dépose seulement ce que le coffre contient déjà."
	_boite_actions.add_child(b1)
	_boite_actions.add_child(b2)
	_boite.add_child(_boite_actions)
	_boite_etat = EtatConstruction.new(monde)
	_boite.add_child(_boite_etat)
	p.add_child(_boite)
	var sac := VBoxContainer.new()
	sac.add_theme_constant_override("separation", 10)
	sac.add_child(Style.label("Sac à dos", 24, Style.TEXTE, true))
	var g := GridContainer.new()
	g.columns = 8
	g.mouse_filter = Control.MOUSE_FILTER_STOP
	for i in DB.TAILLE_INVENTAIRE:
		var c := Case.new(monde, "inv", i, 72, str(i + 1) if i < DB.TAILLE_BARRE else "")
		if i < DB.TAILLE_BARRE:
			_suivre_touches(c._num, "{case_%d}" % (i + 1))
		c.survol.connect(_montrer_objet)
		_cases_sac.append(c)
		g.add_child(c)
	sac.add_child(g)
	sac.add_child(_suivre_touches(Style.label("", 15, Style.DOUX), "Clic droit : utiliser ou équiper.   Maj + clic : transférer.   Ctrl en déposant : la moitié.\nGlisser hors des cases : jeter au sol.   La première rangée est ta barre rapide ({case_1} à {case_8})."))
	p.add_child(sac)
	var droite := VBoxContainer.new()
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	droite.add_theme_constant_override("separation", 10)
	_vestiaire = Vestiaire.new(monde)
	_vestiaire.survol.connect(_montrer_objet)
	droite.add_child(_vestiaire)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	droite.add_child(_detail)
	p.add_child(droite)


func _montrer_objet(c: Dictionary) -> void:
	Style.vider(_detail)
	var id: String = c["id"]
	var etat := Inventaire.etat(c)
	var rang := Rarete.rang(c)
	var o := Rarete.fiche(id, rang)
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 14)
	tete.add_child(Style.image(DB.icone(id), 80))
	var noms := VBoxContainer.new()
	noms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	noms.alignment = BoxContainer.ALIGNMENT_CENTER
	tete.add_child(noms)
	_detail.add_child(tete)
	var titre := Style.label(Rarete.nom(c) if id == Rarete.PLAN else o["nom"], 24, Style.ACCENT, true)
	titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	noms.add_child(titre)
	if Rarete.concerne(id):
		noms.add_child(Style.label(Rarete.NOMS[rang], 18, Rarete.COULEURS[rang].lightened(0.25)))
	_detail.add_child(_paragraphe(o["desc"]))
	var infos := []
	for k in [["degats", "Dégâts"], ["bois", "Coupe du bois"], ["roche", "Minage"], ["faim", "Faim"], ["soif", "Soif"], ["pv", "Vie"], ["chaleur", "Chaleur"], ["infection", "Infection"]]:
		if o.has(k[0]):
			if k[0] == "degats" and o[k[0]] == 0:
				continue
			infos.append("%s : %s%d" % [k[1], "+" if k[0] in ["faim", "soif", "pv", "chaleur", "infection"] and o[k[0]] > 0 else "", o[k[0]]])
	if o["type"] == "equip":
		infos.append("%s : coups réduits de %d %%" % [DB.EMPLACEMENTS[o["emplacement"]], roundi(o.get("armure", 0.0) * 100.0)])
	if DB.solidite(id) > 0:
		infos.append("État : %d %%. %s, sans réparation possible." % [ceili(etat * 100.0), ("Neuf, encaisse %d points de dégâts" if o["type"] == "equip" else "Neuf, tient %d coups portés à l'ennemi") % roundi(DB.solidite(id) * Rarete.SOLIDE[rang])])
	if o.has("gorgees"):
		infos.append("Pleine, elle sert %d fois (effets d'une fois ci-dessus)" % o["gorgees"])
	if o.has("cadence") and o["type"] in ["arme", "tir", "jet"]:
		infos.append("Coups par seconde : %s" % str(snappedf(1.0 / o["cadence"], 0.1)).replace(".", ","))
	if o.has("explosion"):
		infos.append("Explosion : %d dégâts sur %s m" % [o["explosion"][1], str(o["explosion"][0]).replace(".", ",")])
	if o.has("munition"):
		infos.append("Munition : %s" % DB.nom_objet(o["munition"]))
	if o.has("chargeur"):
		infos.append("Chargeur : %d" % o["chargeur"])
	if o.has("bruit") and o["type"] in ["arme", "tir"]:
		infos.append("Entendu à %d m" % roundi(o["bruit"] * (1.3 if o["bruit"] >= Combat.COUP_DE_FEU and o["type"] == "tir" and not o.has("jet_feu") else 1.0)))
	if not infos.is_empty():
		_detail.add_child(_paragraphe("\n".join(infos), Style.TEXTE))


func _paragraphe(t: String, c := Style.DOUX) -> Label:
	var l := Style.label(Commandes.texte(t), 17, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# --- Fabrication et construction : catégories, grille, détail ---

var _cat_boutons := {}
var _grilles := {}
var _details := {}

func _creer_catalogue(o: String) -> void:
	var p: Container = _pages[o]
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size.x = 228
	p.add_child(gauche)
	_cat_boutons[o] = {}
	for c: String in (DB.CATEGORIES_CRAFT if o == "Fabrication" else DB.CATEGORIES_CONSTRUCTION):
		var b := Style.onglet(c, DB.icone_categorie(c), func():
			_cat[o] = c
			_choix[o] = ""
			_maj_page())
		gauche.add_child(b)
		_cat_boutons[o][c] = b
	if o == "Construction":
		var e := Control.new()
		e.custom_minimum_size.y = 20
		gauche.add_child(e)
		gauche.add_child(Style.bouton("Démolir", func():
			fermer_menu()
			monde.local.construction.demolir()))
	var defile := ScrollContainer.new()
	defile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(defile)
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	defile.add_child(g)
	_grilles[o] = g
	var d := PanelContainer.new()
	d.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 8, 18))
	d.custom_minimum_size.x = 380
	p.add_child(d)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 9)
	d.add_child(dv)
	_details[o] = dv


## Tout ce qui se bâtit : les pièces de la base et les bâtiments de ville.
static var _batir := {}
static func _fiches(o: String) -> Dictionary:
	if o == "Fabrication":
		return DB.RECETTES
	if _batir.is_empty():
		_batir = DB.CONSTRUCTIONS.duplicate()
		_batir.merge(DB.BATISSES)
	return _batir


func _elements(o: String) -> Array:
	var source := _fiches(o)
	return source.keys().filter(func(k): return source[k]["cat"] == _cat[o])


func _maj_catalogue(o: String) -> void:
	var f := monde.local.fiche
	var ids := _elements(o)
	if not _choix[o] in ids:
		_choix[o] = ids[0]
	for c: String in _cat_boutons[o]:
		_cat_boutons[o][c].set_pressed_no_signal(c == _cat[o])
		var tous := _fiches(o)
		Style.compter(_cat_boutons[o][c], tous.keys().filter(func(k): return tous[k]["cat"] == c and _possible(o, k)).size())
	# La grille n'est refaite que si la catégorie change
	var g: GridContainer = _grilles[o]
	if g.get_meta("cat", "") != _cat[o]:
		g.set_meta("cat", _cat[o])
		Style.vider(g)
		for id: String in ids:
			var b := Button.new()
			b.custom_minimum_size = Vector2(118, 126)
			b.focus_mode = Control.FOCUS_NONE
			b.toggle_mode = true
			b.set_meta("id", id)
			var v := VBoxContainer.new()
			v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_child(Style.image(DB.icone(id if o == "Fabrication" else "c_" + id), 66))
			var l := Style.label(DB.nom_objet(id) if o == "Fabrication" else _fiches(o)[id]["nom"], 15)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
			b.add_child(v)
			b.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
					_valider(o, id, 1))
			b.pressed.connect(func():
				_choix[o] = id
				_maj_page())
			g.add_child(b)
	for b in g.get_children():
		var id: String = b.get_meta("id")
		b.set_pressed_no_signal(id == _choix[o])
		b.modulate = Color.WHITE if _possible(o, id) else Color(1, 1, 1, 0.45)
	# Détail
	var id: String = _choix[o]
	var def: Dictionary = _fiches(o)[id]
	var cle := [id, f["inv"].map(func(c): return [c["id"], c["n"]] if c != null else 0), f.get("stock", {}), f.get("stations", []), ChoixRarete.vu(f)]
	var h := hash(cle)
	var d: VBoxContainer = _details[o]
	if d.get_meta("cle", 0) == h:
		return
	d.set_meta("cle", h)
	Style.vider(d)
	d.add_child(Style.image(DB.icone(id if o == "Fabrication" else "c_" + id), 110))
	var titre: String = DB.nom_objet(id) if o == "Fabrication" else def["nom"]
	if def.get("nb", 1) > 1:
		titre += "  x%d" % def["nb"]
	d.add_child(Style.label(titre, 26, Style.ACCENT, true))
	d.add_child(_paragraphe(Commandes.texte(DB.OBJETS[id]["desc"] if o == "Fabrication" else def["desc"])))
	var rang := ChoixRarete.actuel(f, id) if o == "Fabrication" else 0
	if o == "Fabrication" and Rarete.concerne(id):
		d.add_child(ChoixRarete.new(f, id, _maj_page))
		if rang > 0:
			d.add_child(_paragraphe(Rarete.bienfait(id, rang)))
	var station: String = Rarete.station(id, rang) if o == "Fabrication" else ""
	if station != "":
		var ok: bool = station in f.get("stations", [])
		d.add_child(Style.label("%s : %s" % [DB.CONSTRUCTIONS[station]["nom"], "à portée" if ok else "trop loin ou à construire"], 17, Style.VERT if ok else Style.ROUGE))
	var cout: Dictionary = Rarete.cout(id, rang) if o == "Fabrication" else def["cout"]
	for r: String in cout:
		var sac := Inventaire.compter(f["inv"], r)
		var base: int = f.get("stock", {}).get(r, 0)
		var l := HBoxContainer.new()
		l.add_child(Style.image(DB.icone(r), 34))
		var n := Style.label(DB.nom_objet(r), 17)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(n)
		l.add_child(Style.label("%d / %d" % [sac + base, cout[r]], 18, Style.VERT if sac + base >= cout[r] else Style.ROUGE))
		d.add_child(l)
	if not f.get("stock", {}).is_empty():
		d.add_child(Style.label("Ressources illimitées activées" if f.get("illimite", false) else "Coffres de la base et réserves de ta ville inclus", 15, Style.DOUX))
	var pied := HBoxContainer.new()
	d.add_child(pied)
	for n in ([1, 5] if o == "Fabrication" else [1]):
		var b := Style.bouton(("Fabriquer" if n == 1 else "x5") if o == "Fabrication" else "Placer", func(): _valider(o, id, n), 20)
		b.disabled = not _possible(o, id, n)
		if n == 1:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pied.add_child(b)


func _possible(o: String, id: String, n := 1) -> bool:
	var f := monde.local.fiche
	if o == "Construction":
		return Actions.payable(f, _fiches(o)[id]["cout"])
	var r := ChoixRarete.actuel(f, id)
	return Actions.payable(f, Rarete.cout(id, r), n) and (Rarete.station(id, r) == "" or Rarete.station(id, r) in f.get("stations", []))


func _valider(o: String, id: String, n: int) -> void:
	if not _possible(o, id, n):
		return
	if o == "Fabrication":
		monde.actions.fabriquer.rpc_id(1, id, n, ChoixRarete.actuel(monde.local.fiche, id))
	else:
		fermer_menu()
		monde.local.construction.commencer(id)


# --- Compétences et animaux ---

func _maj_competences() -> void:
	var p: Container = _pages["Compétences"]
	Style.vider(p)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 24)
	p.add_child(Style.label("Tu progresses dans ce que tu fais.", 18, Style.DOUX))
	p.add_child(g)
	var f := monde.local.fiche
	for c: String in DB.COMPETENCES:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Style.label("%s   %d" % [DB.COMPETENCES[c]["nom"], f["niv"][c]], 24, Style.TEXTE, true))
		var b := ProgressBar.new()
		b.show_percentage = false
		b.custom_minimum_size = Vector2(300, 9)
		b.max_value = DB.xp_pour_niveau(f["niv"][c])
		b.step = 0.01
		b.value = f["xp"][c]
		v.add_child(b)
		v.add_child(Style.label(DB.COMPETENCES[c]["desc"], 16, Style.DOUX))
		g.add_child(v)


# --- Ouverture et mise à jour ---

func ouvrir_menu(o: String) -> void:
	if monde.local == null or monde.local.fiche.is_empty() or monde.local.mort:
		return
	panneau.fermer()
	tas.fermer()
	monde.local.construction.arreter()
	ordres.fermer()
	if o != "Sac" and _cle != "":
		_fermer_boite()
	_onglet = o
	_menu.visible = true
	_dehors.visible = true
	_hud.visible = false
	for k: String in ONGLETS:
		_pages[k].visible = k == o
		_boutons_onglets[k].set_pressed_no_signal(k == o)
	_boite.visible = _cle != ""
	_page_animaux.oublier()
	_page_survivants.oublier()
	_page_blobs.oublier()
	page_royaume.oublier()
	_boutons_onglets["Regrets"].visible = o == "Regrets" or not monde.regrets.liste.is_empty()
	if o == "Regrets":
		_page_regrets.maj()
	_maj_page()


func _maj_page() -> void:
	var f := monde.local.fiche
	match _onglet:
		"Sac":
			for i in _cases_sac.size():
				_cases_sac[i].maj(f["inv"][i], i == f["main"])
			_vestiaire.visible = _cle == ""      # un coffre ouvert prend sa place
			_vestiaire.maj()
		"Fabrication", "Construction":
			_maj_catalogue(_onglet)
		"Compétences":
			_maj_competences()
		"Animaux":
			_page_animaux.maj()
		"Survivants":
			_page_survivants.maj()
		"Blobs":
			_page_blobs.maj()


## La liste des donneurs de quêtes tués a changé.
func regrets_changes() -> void:
	if _onglet != "":
		_boutons_onglets["Regrets"].visible = _onglet == "Regrets" or not monde.regrets.liste.is_empty()
		if _onglet == "Regrets":
			_page_regrets.maj()
	fiche_changee()


func fermer_menu() -> void:
	if _onglet == "":
		return
	_onglet = ""
	_menu.visible = false
	_dehors.visible = false
	_hud.visible = true
	_fermer_boite()


func _fermer_boite() -> void:
	if _cle != "":
		_cle = ""
		_boite.visible = false
		monde.actions.fermer_conteneur.rpc_id(1)


func montrer_conteneur(cle: String, titre: String, cases: Array) -> void:
	if _cle != cle or _cases_boite.size() != cases.size():
		_cle = cle
		Style.vider(_boite_grille)
		_cases_boite.clear()
		for i in cases.size():
			var c := Case.new(monde, cle, i, 72)
			c.survol.connect(_montrer_objet)
			_cases_boite.append(c)
			_boite_grille.add_child(c)
	_boite_titre.text = titre
	_boite_actions.visible = cle.left(2) in ["s:", "v:", "b:"] or (cle.begins_with("e:") and monde.entites.liste.get(int(cle.substr(2))) is Vehicule)
	_boite_etat.montrer(int(cle.substr(2)) if cle.begins_with("s:") else -1)
	for i in cases.size():
		_cases_boite[i].maj(cases[i])
	if _onglet != "Sac":
		ouvrir_menu("Sac")


# ============================================================ Dialogues et pause

func _creer_dialogue() -> void:
	_dialogue = PanelContainer.new()
	_racine.add_child(_dialogue)
	_dialogue.custom_minimum_size = Vector2(860, 0)
	_dialogue.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_dialogue.add_child(v)
	_dialogue_nom = Style.label("", 26, Style.ACCENT, true)
	v.add_child(_dialogue_nom)
	_dialogue_txt = Style.label("", 21)
	_dialogue_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_txt.custom_minimum_size = Vector2(820, 84)
	v.add_child(_dialogue_txt)
	var b := _suivre_touches(Style.bouton("", _dialogue_suivant), "Suite ({interagir})") as Button
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	_dialogue_b = b
	_dialogue_choix = HBoxContainer.new()
	_dialogue_choix.alignment = BoxContainer.ALIGNMENT_END
	_dialogue_choix.add_theme_constant_override("separation", 14)
	v.add_child(_dialogue_choix)


func dialogue(nom: String, textes: Array, choix := []) -> void:
	fermer_menu()
	ordres.fermer()
	_dialogue_nom.text = nom
	_dialogue_suite = textes.duplicate()
	_reponses = choix
	Style.vider(_dialogue_choix)
	for i in choix.size():
		_dialogue_choix.add_child(Style.bouton(choix[i], func(): _repondre(i), 20))
	_dialogue.visible = true
	_dialogue_suivant()


func _dialogue_suivant() -> void:
	if _dialogue_suite.is_empty():
		if _reponses.is_empty():       # sinon, il attend une réponse
			_dialogue.visible = false
			_prendre_conge()
		return
	_dialogue_txt.text = Commandes.texte(_dialogue_suite.pop_front())
	var au_choix := _dialogue_suite.is_empty() and not _reponses.is_empty()
	_dialogue_choix.visible = au_choix
	_dialogue_b.visible = not au_choix
	Style.centrer(_dialogue, BAS_DIALOGUE)


func _repondre(i: int) -> void:
	_dialogue.visible = false
	_prendre_conge()
	_reponses = []
	monde.annexes.repondre.rpc_id(1, i)


## Panneau d'une construction : son numéro, ou la place d'un feu de village.
func montrer_panneau(id: Variant) -> void:
	fermer_menu()
	invite({})
	panneau.montrer(id)


func montrer_tas(liste: Array) -> void:
	invite({})
	tas.montrer(liste)


func montrer_registre(d: Dictionary) -> void:
	_registre.montrer(d, func(id: String): monde.factions.demander.rpc_id(1, id))


## L'hôte envoie les factions et les villes ; « ouvrir » dit quelle page montrer.
func montrer_royaume(d: Dictionary) -> void:
	var ouvrir: bool = d.get("ouvrir", "") != ""
	page_royaume.recevoir(d)
	if ouvrir:
		_registre.visible = false
		ouvrir_menu("Royaume")


func _creer_pause() -> void:
	_pause = PanelContainer.new()
	_racine.add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause.visible = false
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 460
	v.add_theme_constant_override("separation", 12)
	_pause.add_child(v)
	v.add_child(Style.label("Pause", 34, Style.TEXTE, true))
	v.add_child(Style.bouton("Reprendre", func(): _pause.visible = false, 20))
	v.add_child(Reglages_UI.creer())
	var illimite := Style.bouton("", func(): monde.actions.basculer_illimite(), 20)
	illimite.tooltip_text = "Pour essayer : tout se fabrique et se construit gratuitement, partout."
	illimite.visible = multiplayer.is_server()
	var maj := func(): illimite.text = "Ressources illimitées : " + ("oui" if monde.illimite else "non")
	illimite.pressed.connect(maj)
	_pause.visibility_changed.connect(maj)
	v.add_child(illimite)
	var pvp := Style.bouton("", func(): monde.regler_pvp.rpc(not monde.pvp), 20)
	pvp.tooltip_text = "En PvP, les joueurs peuvent se blesser, se tuer et se prendre leur sac."
	pvp.visible = multiplayer.is_server() and Reseau.en_ligne
	var maj_pvp := func(): pvp.text = "Mode : " + ("PvP" if monde.pvp else "coop")
	pvp.pressed.connect(maj_pvp)
	_pause.visibility_changed.connect(maj_pvp)
	v.add_child(pvp)
	v.add_child(Style.bouton("Sauvegarder", func(): monde.enregistrer(), 20))
	v.add_child(Style.bouton("Quitter vers le menu", func(): monde.quitter(), 20))
	v.add_child(_suivre_touches(Style.label("", 16, Style.DOUX), ""))


## Texte qui contient des touches : il se met à jour quand le joueur change ses raccourcis.
func _suivre_touches(c: Control, modele: String) -> Control:
	var maj := func(): c.set("text", Commandes.texte(modele) if modele != "" else Commandes.resume())
	Reglages.touches_changees.connect(maj)
	c.tree_exiting.connect(func(): Reglages.touches_changees.disconnect(maj))
	maj.call()
	return c


func _figer() -> void:
	_fige = Engine.get_physics_frames() + 2


const CONGE := 0.8               # secondes après une discussion pendant lesquelles on ne peut pas la relancer
var _conge := 0

## Une discussion se termine : la même touche ne doit pas la recommencer aussitôt.
func _prendre_conge() -> void:
	_figer()
	_conge = Engine.get_physics_frames() + int(CONGE * Engine.physics_ticks_per_second)


func vient_de_parler() -> bool:
	return Engine.get_physics_frames() < _conge


func _input(ev: InputEvent) -> void:
	if monde.edition:
		return
	if not monde.charge or monde.local == null:
		return
	if ecriteau.visible:          # on écrit : les touches ne sont pas des raccourcis
		if ev.is_action_pressed("echap"):
			ecriteau.fermer()
			get_viewport().set_input_as_handled()
		elif ecriteau.avale(ev):
			get_viewport().set_input_as_handled()
		return
	if (_onglet == "Animaux" and _page_animaux.en_saisie()) or ordres.en_saisie():
		if ev.is_action_pressed("echap"):
			get_viewport().gui_release_focus()
			get_viewport().set_input_as_handled()
		return      # on tape un nom : les touches ne sont pas des raccourcis
	if ev.is_action_pressed("echap"):
		if _dialogue.visible:
			_dialogue.visible = false
			_prendre_conge()
		elif _registre.visible:
			_registre.visible = false
		elif panneau.visible:
			panneau.fermer()
		elif tas.visible:
			tas.fermer()
		elif commerce.visible:
			commerce.fermer()
		elif arene.visible:
			arene.fermer()
		elif casino.visible:
			casino.fermer()
		elif ordres.visible:
			ordres.fermer()
		elif _onglet != "":
			fermer_menu()
		elif monde.local.construction.active():
			monde.local.construction.arreter()
		else:
			_pause.visible = not _pause.visible
		get_viewport().set_input_as_handled()
	elif _dialogue.visible:
		if ev.is_action_pressed("interagir") or ev.is_action_pressed("sauter"):
			_dialogue_suivant()
			get_viewport().set_input_as_handled()
	elif _registre.visible:
		if ev.is_action_pressed("interagir") or ev.is_action_pressed("menu"):
			_registre.visible = false
			_figer()
			get_viewport().set_input_as_handled()
	elif panneau.visible:
		if ev.is_action_pressed("interagir") or ev.is_action_pressed("menu"):
			panneau.fermer()
			_figer()
			get_viewport().set_input_as_handled()
	elif tas.visible:
		if ev.is_action_pressed("interagir"):
			tas.tout()
			_figer()
			get_viewport().set_input_as_handled()
		elif ev.is_action_pressed("menu"):
			tas.fermer()
			get_viewport().set_input_as_handled()
	elif _pause.visible:
		return
	elif _onglet != "" and ev is InputEventMouseButton:
		return      # dans un menu, les clics servent aux boutons même si une action utilise la souris
	elif casino.visible:
		if ev.is_action_pressed("interagir") or ev.is_action_pressed("menu"):
			casino.fermer()
			_prendre_conge()
			get_viewport().set_input_as_handled()
	elif commerce.visible:
		if ev.is_action_pressed("interagir") or ev.is_action_pressed("menu"):
			commerce.fermer()
			_prendre_conge()
			get_viewport().set_input_as_handled()
	elif arene.visible:
		if ev.is_action_pressed("interagir") or ev.is_action_pressed("menu"):
			arene.fermer()
			_figer()
			get_viewport().set_input_as_handled()
	elif ordres.visible:
		if ev.is_action_pressed("interagir") or ev.is_action_pressed("menu") or ev.is_action_pressed("ordre"):
			ordres.fermer()
			_prendre_conge()
			get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("menu"):
		if _onglet == "":
			ouvrir_menu("Sac")
		else:
			fermer_menu()
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("interagir") and _onglet != "":
		fermer_menu()
		_figer()
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("construire"):
		if _onglet == "Construction":
			fermer_menu()
		else:
			ouvrir_menu("Construction")
	elif ev.is_action_pressed("carte"):
		if _onglet == "Carte":
			fermer_menu()
		else:
			ouvrir_menu("Carte")
