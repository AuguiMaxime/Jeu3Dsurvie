class_name CasinoUI
extends PanelContainer
## L'écran des jeux du casino. Le tapis est dessiné à la main ; clic gauche pour miser, clic droit pour reprendre sa mise.
## Tout est déjà tiré par l'hôte quand une animation commence : elle ne fait que retarder l'annonce.

const JETONS := [5, 10, 25, 50, 100, 250]
const COULEURS := [Color(0.80, 0.77, 0.70), Color(0.72, 0.14, 0.12), Color(0.12, 0.48, 0.24), Color(0.14, 0.32, 0.68), Color(0.12, 0.12, 0.14), Color(0.50, 0.18, 0.62)]
const DUREES := {"machine": 1.9, "roulette": 3.4, "roue": 3.4, "craps": 0.9, "sic_bo": 1.1, "keno": 2.4, "course": 6.4, "baccara": 1.9, "blackjack": 0.4, "poker": 0.4, "video_poker": 0.4, "bataille": 0.5}
const TAPIS := ["roulette", "baccara", "craps", "sic_bo", "roue"]

var monde: Monde
var mises := {}              # ce qui est posé sur le tapis
var jeton := 10
var coches: Array = []
var choix := -1
var gardees: Array = []
var t := 99.0                # temps depuis la dernière réponse
var v := {}
var _avant := {}             # dernières mises, pour les rejouer
var _annonce := true
var _titre: Label
var _argent: Label
var _regle: Label
var _dit: Label
var _texte: Label
var _barre: HBoxContainer
var _actions: HBoxContainer
var _tapis: Tapis
var _boutons_jetons: Array[Button] = []


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 150
	offset_right = -150
	offset_top = 40
	offset_bottom = -40
	visible = false
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 8)
	add_child(c)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	c.add_child(h)
	_titre = Style.label("", 30, Style.TEXTE, true)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_titre)
	_argent = Style.label("", 24, Style.ACCENT, true)
	h.add_child(_argent)
	h.add_child(Style.bouton(Commandes.texte("Quitter la table ({interagir})"), fermer))
	_regle = Style.label("", 17, Style.DOUX)
	_regle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(_regle)
	_tapis = Tapis.new()
	_tapis.ui = self
	_tapis.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(_tapis)
	_texte = Style.label("", 24, Style.TEXTE, true)
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(_texte)
	_dit = Style.label("", 17, Style.DOUX)
	_dit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(_dit)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 14)
	c.add_child(bas)
	_barre = HBoxContainer.new()
	_barre.add_theme_constant_override("separation", 6)
	_barre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(_barre)
	_barre.add_child(Style.label("Mise :", 19, Style.DOUX))
	for i in JETONS.size():
		var b := Style.bouton(str(JETONS[i]), func():
			jeton = JETONS[i]
			_afficher(), 20)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(62, 46)
		_barre.add_child(b)
		_boutons_jetons.append(b)
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	bas.add_child(_actions)


func montrer(vue: Dictionary, ouvre: bool) -> void:
	if not visible and not ouvre:
		return
	var autre: bool = v.get("jeu", "") != vue["jeu"]
	v = vue
	if ouvre:
		if autre:
			mises = {}
			_avant = {}
			coches = []
			choix = -1
		t = 99.0
		_annonce = true
		_dit.text = "« %s »" % Textes.hasard("Casino : accueil")
		_texte.text = v["texte"]
		monde.interface.fermer_menu()
		monde.interface._hud.visible = false
		visible = true
	else:
		if v["phase"] == "mise" or v["texte"].begins_with("Mise d'abord") or v["texte"].begins_with("Tu n'as p"):
			t = 99.0
		else:
			t = 0.0
			Sons.jouer("clic")
		_annonce = false
		gardees = []
	_afficher()


func fermer() -> void:
	if visible:
		visible = false
		monde.interface._hud.visible = true


func anime() -> bool:
	return t < DUREES.get(v.get("jeu", ""), 0.0)


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	_tapis.queue_redraw()
	if not _annonce and not anime():
		_annonce = true
		_annoncer()
		_afficher()


func _annoncer() -> void:
	_texte.text = v["texte"]
	if v["phase"] != "fini" or v["texte"].begins_with("Mise d'abord") or v["texte"].begins_with("Tu n'as p"):
		return
	var net: int = v["gain"] - v["mise"]
	if net >= v["mise"] * 10:
		_dit.text = "« %s »" % Textes.hasard("Casino : gros lot")
		Sons.jouer("cloche")
	elif net > 0:
		_dit.text = "« %s »" % Textes.hasard("Casino : tu gagnes")
		Sons.jouer("achat")
	elif v["argent"] < PartieCasino.MINI:
		_dit.text = "« %s »" % Textes.hasard("Casino : plus un éclat")
	elif net < 0:
		_dit.text = "« %s »" % Textes.hasard("Casino : tu perds")


func _afficher() -> void:
	if v.is_empty():
		return
	var j: String = v["jeu"]
	_titre.text = PartieCasino.JEUX[j][0]
	_regle.text = PartieCasino.JEUX[j][1]
	_argent.text = "Toi : %d %s" % [v["argent"] - (0 if _annonce else v["gain"]), DB.MONNAIE]
	_texte.modulate = Style.VERT.lightened(0.3) if _annonce and v["phase"] == "fini" and v["gain"] > v["mise"] else Color.WHITE
	if not _annonce:
		_texte.text = {"roulette": "Rien ne va plus...", "course": "Et ils sont partis !", "machine": "...", "roue": "La roue tourne...", "keno": "Le tirage..."}.get(j, "")
		_dit.text = ""
	for i in JETONS.size():
		_boutons_jetons[i].set_pressed_no_signal(JETONS[i] == jeton)
		_boutons_jetons[i].disabled = v["phase"] == "jeu" or not _annonce
	Style.vider(_actions)
	if not _annonce:
		return
	if v["phase"] == "jeu":
		match j:
			"blackjack":
				for a: String in v["peut"]:
					_bouton({"tirer": "Tirer", "rester": "Rester", "doubler": "Doubler (+%d)" % v["mises"][v["active"]], "separer": "Séparer (+%d)" % v["mises"][0]}[a], a)
			"poker":
				_bouton("Se coucher", "coucher")
				_bouton("Parole" if v["a_payer"] == 0 else "Suivre (%d)" % mini(v["a_payer"], v["argent"]), "suivre")
				if v["relancer"]:
					_bouton(("Miser" if v["a_payer"] == 0 else "Relancer") + " (%d)" % (v["a_payer"] + v["unite"]), "relancer", null, v["argent"] < v["a_payer"] + v["unite"])
			"video_poker":
				_bouton("Changer les autres cartes" if gardees.size() < 5 else "Tout garder", "changer", gardees.duplicate())
			"craps": _bouton("Lancer les dés", "lancer")
			"bataille":
				_bouton("Reprendre la moitié (%d)" % (v["mise"] / 2), "abandonner")
				_bouton("La guerre ! (+%d)" % v["mise"], "guerre", null, v["argent"] < v["mise"])
		return
	if j in TAPIS:
		if not mises.is_empty():
			_actions.add_child(Style.bouton("Tout reprendre", func():
				mises = {}
				_afficher()))
		elif not _avant.is_empty():
			_actions.add_child(Style.bouton("Mêmes mises (%d)" % _somme(_avant), func():
				mises = _avant.duplicate()
				_afficher()))
		_bouton({"roulette": "Lancer la bille", "baccara": "Distribuer", "craps": "Lancer les dés", "sic_bo": "Secouer les dés", "roue": "Faire tourner"}[j] + " (%d)" % _somme(mises), "miser", mises.duplicate(), mises.is_empty() or _somme(mises) > v["argent"])
	else:
		var pret: bool = v["argent"] >= jeton and (j != "keno" or not coches.is_empty()) and (j != "course" or choix >= 0)
		var arg: Variant = [jeton, coches.duplicate()] if j == "keno" else [jeton, choix] if j == "course" else jeton
		if j == "keno" and not coches.is_empty():
			_actions.add_child(Style.bouton("Tout décocher", func():
				coches = []
				_afficher()))
		_bouton({"machine": "Tirer le bras", "keno": "Lancer le tirage", "course": "Parier"}.get(j, "Distribuer") + " (%d)" % jeton, "miser", arg, not pret)


func _bouton(texte: String, acte: String, arg: Variant = null, eteint := false) -> void:
	var b := Style.bouton(texte, demander.bind(acte, arg), 20)
	b.custom_minimum_size = Vector2(120, 46)
	b.disabled = eteint
	_actions.add_child(b)


func demander(acte: String, arg: Variant = null) -> void:
	if anime():
		return
	if acte == "miser" and v["jeu"] in TAPIS:
		_avant = mises.duplicate()
		mises = {}
	for b: Button in _actions.get_children():      # pas deux fois de suite
		b.disabled = true
	monde.casino.jouer.rpc_id(1, acte, arg)


func _somme(d: Dictionary) -> int:
	return d.values().reduce(func(a, b): return a + b, 0)


## Un clic sur le tapis. reprendre : clic droit.
func cliquer(zone: String, reprendre: bool) -> void:
	if anime():
		return
	var j: String = v["jeu"]
	if v["phase"] == "jeu":
		if j == "video_poker" and zone.is_valid_int():
			var i := int(zone)
			if i in gardees:
				gardees.erase(i)
			else:
				gardees.append(i)
	elif j == "keno":
		var n := int(zone)
		if n in coches:
			coches.erase(n)
		elif coches.size() < PartieCasino.KENO_MAX:
			coches.append(n)
	elif j == "course":
		choix = int(zone)
	elif j in TAPIS:
		if reprendre:
			mises.erase(zone)
		elif mises.get(zone, 0) + jeton <= PartieCasino.MAXI and _somme(mises) + jeton <= mini(v["argent"], PartieCasino.TOTAL):
			mises[zone] = mises.get(zone, 0) + jeton
		else:
			_texte.text = "Pas plus : %d par case, %d en tout, et ce que tu as en poche." % [PartieCasino.MAXI, PartieCasino.TOTAL]
	Sons.jouer("clic")
	_afficher()


# ============================================================ Le tapis

class Tapis extends Control:
	const L := 1160.0
	const H := 500.0
	const FEUTRE := Color(0.05, 0.25, 0.14)
	const ROUGE := Color(0.70, 0.10, 0.09)
	const NOIR := Color(0.07, 0.07, 0.08)
	const OR := Color(0.88, 0.66, 0.26)
	const CREME := Color(0.95, 0.92, 0.84)

	var ui: CasinoUI
	var _zones := []             # [rectangle, nom]
	var _tr := Transform2D()
	var _survol := ""

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouse:
			var p: Vector2 = _tr.affine_inverse() * e.position
			_survol = ""
			for z: Array in _zones:
				if z[0].has_point(p):
					_survol = z[1]
			if e is InputEventMouseButton and e.pressed and _survol != "" and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				ui.cliquer(_survol, e.button_index == MOUSE_BUTTON_RIGHT)
				accept_event()

	func _draw() -> void:
		if ui.v.is_empty():
			return
		var k := minf(size.x / L, size.y / H)
		_tr = Transform2D(0.0, Vector2.ONE * k, 0.0, (size - Vector2(L, H) * k) / 2.0)
		draw_style_box(Style.boite(FEUTRE if not ui.v["jeu"] in ["machine", "video_poker", "keno"] else Color(0.10, 0.07, 0.14), 10, 0, OR), Rect2(Vector2.ZERO, size))
		draw_set_transform_matrix(_tr)
		_zones.clear()
		match ui.v["jeu"]:
			"machine": _machine()
			"roulette": _roulette()
			"blackjack": _blackjack()
			"poker": _poker()
			"video_poker": _video()
			"baccara": _baccara()
			"craps": _craps()
			"sic_bo": _sic_bo()
			"roue": _roue()
			"keno": _keno()
			"bataille": _bataille()
			"course": _course()

	# ------------------------------------------------ Petits dessins

	func _ecrit(s: String, p: Vector2, taille := 20, c := CREME) -> void:
		var f := Style.police(700, true)
		var l := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
		draw_string(f, p + Vector2(-l.x / 2, taille * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)

	func _cadre(r: Rect2, fond: Color, bord := CREME, ep := 1.5) -> void:
		draw_rect(r, fond)
		draw_rect(r, bord, false, ep)

	func _case(r: Rect2, zone: String, s: String, fond: Color, taille := 20, sous := "") -> void:
		_cadre(r, fond.lightened(0.18) if _survol == zone and not ui.anime() else fond)
		_ecrit(s, r.get_center() - Vector2(0, 9 if sous != "" else 0), taille)
		if sous != "":
			_ecrit(sous, r.get_center() + Vector2(0, taille * 0.65), 14, OR)
		_zones.append([r, zone])
		var n: int = ui.mises.get(zone, 0)
		var pose: bool = n == 0 and ui.v.get("tapis", {}).has(zone) and ui.mises.is_empty()       # ce qu'on vient de jouer
		if n > 0 or pose:
			_jeton(r.end - Vector2(17, 17), n if n > 0 else ui.v["tapis"][zone], pose and not ui.anime() and ui.v["phase"] == "fini")

	func _jeton(p: Vector2, n: int, pale := false) -> void:
		var i := 0
		while i < 5 and JETONS[i + 1] <= n:
			i += 1
		var c: Color = COULEURS[i]
		if pale:
			draw_set_transform_matrix(_tr)
			c.a = 0.45
		draw_circle(p + Vector2(1, 2), 16, Color(0, 0, 0, 0.35 if not pale else 0.1))
		draw_circle(p, 16, c, true, -1, true)
		draw_arc(p, 12.5, 0, TAU, 24, Color(CREME, c.a), 1.5, true)
		_ecrit(str(n), p, 14, Color(NOIR if i == 0 else CREME, c.a))

	func _couleur(k: int, p: Vector2, r: float) -> void:
		var c := NOIR if k in [0, 3] else ROUGE
		match k:
			0:       # pique
				for s in [-1, 1]:
					draw_circle(p + Vector2(s * r * 0.45, r * 0.22), r * 0.5, c, true, -1, true)
				draw_colored_polygon([p + Vector2(0, -r), p + Vector2(r * 0.9, r * 0.1), p + Vector2(-r * 0.9, r * 0.1)], c)
				draw_colored_polygon([p, p + Vector2(r * 0.35, r), p + Vector2(-r * 0.35, r)], c)
			1:       # coeur
				for s in [-1, 1]:
					draw_circle(p + Vector2(s * r * 0.45, -r * 0.3), r * 0.5, c, true, -1, true)
				draw_colored_polygon([p + Vector2(-r * 0.92, -r * 0.14), p + Vector2(r * 0.92, -r * 0.14), p + Vector2(0, r)], c)
			2: draw_colored_polygon([p + Vector2(0, -r), p + Vector2(r * 0.72, 0), p + Vector2(0, r), p + Vector2(-r * 0.72, 0)], c)
			3:       # trèfle
				for q in [Vector2(0, -0.48), Vector2(-0.48, 0.2), Vector2(0.48, 0.2)]:
					draw_circle(p + q * r, r * 0.44, c, true, -1, true)
				draw_colored_polygon([p + Vector2(0, -r * 0.2), p + Vector2(r * 0.35, r), p + Vector2(-r * 0.35, r)], c)

	## Carte de 84 × 118. -1 : vue de dos.
	func _carte(c: int, p: Vector2, haute := false, e := 1.0) -> void:
		var r := Rect2(p, Vector2(84, 118) * e)
		draw_style_box(Style.boite(Color(0, 0, 0, 0.3), 7), Rect2(r.position + Vector2(3, 4), r.size))
		if c < 0:
			draw_style_box(Style.boite(Color(0.40, 0.07, 0.10), 7, 0, CREME), r)
			draw_rect(r.grow(-8 * e), OR, false, 1.5)
			_blob(r.get_center() + Vector2(0, 4) * e, 0.42 * e, OR)
			return
		draw_style_box(Style.boite(CREME, 7, 0, OR if haute else NOIR), r)
		if haute:
			draw_rect(r.grow(2), OR, false, 4)
		var s: String = ["2", "3", "4", "5", "6", "7", "8", "9", "10", "V", "D", "R", "A"][c % 13]
		var teinte := NOIR if c / 13 in [0, 3] else ROUGE
		_ecrit(s, p + Vector2(17, 20) * e, int(27 * e), teinte)
		_couleur(c / 13, p + Vector2(17, 44) * e, 8 * e)
		_couleur(c / 13, p + Vector2(49, 72) * e, 21 * e)

	func _main(cartes: Array, p: Vector2, pas := 92.0, e := 1.0) -> void:
		var x := p.x - (pas * (cartes.size() - 1) + 84 * e) / 2
		for i in cartes.size():
			_carte(cartes[i], Vector2(x + i * pas, p.y), false, e)

	func _de(n: int, p: Vector2, c := CREME, angle := 0.0) -> void:
		draw_set_transform_matrix(_tr * Transform2D(angle, p))
		draw_style_box(Style.boite(c, 9, 0, NOIR), Rect2(-32, -32, 64, 64))
		var pts: Array = {1: [0], 2: [1, 2], 3: [0, 1, 2], 4: [1, 2, 3, 4], 5: [0, 1, 2, 3, 4], 6: [1, 2, 3, 4, 5, 6]}[n]
		for i: int in pts:
			draw_circle([Vector2.ZERO, Vector2(-18, -18), Vector2(18, 18), Vector2(18, -18), Vector2(-18, 18), Vector2(-18, 0), Vector2(18, 0)][i], 6, ROUGE if n == 1 else NOIR if c == CREME else CREME, true, -1, true)
		draw_set_transform_matrix(_tr)

	func _des(l: Array, p: Vector2, c := CREME) -> void:
		for i in l.size():
			var roule := ui.anime()
			_de(randi() % 6 + 1 if roule else l[i], p + Vector2((i - (l.size() - 1) / 2.0) * 86, 14 * sin(ui.t * 14 + i) if roule else 0.0), c, sin(ui.t * 17 + i * 2) if roule else 0.08 * (i - 0.5))

	func _blob(p: Vector2, e: float, c: Color) -> void:
		for s in [-1, 1]:
			draw_line(p + Vector2(s * 9, -34) * e, p + Vector2(s * 17, -58) * e, c, 4 * e, true)
			draw_circle(p + Vector2(s * 17, -60) * e, 6 * e, c.lightened(0.3), true, -1, true)
			draw_line(p + Vector2(s * 26, 0) * e, p + Vector2(s * 42, 16) * e, c.darkened(0.1), 8 * e, true)
			draw_circle(p + Vector2(s * 14, 42) * e, 11 * e, c.darkened(0.15), true, -1, true)
		draw_set_transform_matrix(_tr * Transform2D(0.0, Vector2(0.78, 1.05), 0.0, p))
		draw_circle(Vector2.ZERO, 40 * e, c, true, -1, true)
		draw_set_transform_matrix(_tr)
		for s in [-1, 1]:
			draw_circle(p + Vector2(s * 11, -12) * e, 10 * e, CREME, true, -1, true)
			draw_circle(p + Vector2(s * 11, -11) * e, 5 * e, NOIR, true, -1, true)
		draw_circle(p + Vector2(0, 12) * e, 7 * e, NOIR, true, -1, true)

	func _symbole(s: String, p: Vector2, e := 1.0) -> void:
		match s:
			"cerise":
				for q in [Vector2(-20, 20), Vector2(20, 26)]:
					draw_line(p + q * e, p + Vector2(8, -36) * e, Color(0.20, 0.42, 0.14), 4 * e, true)
					draw_circle(p + q * e, 20 * e, ROUGE, true, -1, true)
					draw_circle(p + (q + Vector2(-6, -7)) * e, 5 * e, Color(1, 0.7, 0.7), true, -1, true)
			"citron":
				draw_set_transform_matrix(_tr * Transform2D(-0.5, Vector2(1.25, 0.85), 0.0, p))
				draw_circle(Vector2.ZERO, 36 * e, Color(0.92, 0.78, 0.16), true, -1, true)
				draw_circle(Vector2(35, 0) * e, 8 * e, Color(0.86, 0.70, 0.12), true, -1, true)
				draw_set_transform_matrix(_tr)
			"trefle":
				var c := Color(0.14, 0.50, 0.20)
				draw_line(p, p + Vector2(10, 46) * e, c, 6 * e, true)
				for a in 4:
					draw_circle(p + Vector2.from_angle(a * PI / 2 + PI / 4) * 21 * e, 19 * e, c.lightened(0.08 * (a % 2)), true, -1, true)
			"cloche":
				draw_circle(p + Vector2(0, -12) * e, 25 * e, OR, true, -1, true)
				draw_colored_polygon([p + Vector2(-25, -12) * e, p + Vector2(25, -12) * e, p + Vector2(38, 28) * e, p + Vector2(-38, 28) * e], OR)
				draw_circle(p + Vector2(0, 34) * e, 9 * e, OR.darkened(0.3), true, -1, true)
			"sept": _ecrit("7", p, int(104 * e), ROUGE)
			"blob": _blob(p + Vector2(0, 8) * e, 0.85 * e, Color(0.48, 0.32, 0.64))

	# ------------------------------------------------ Les jeux

	func _machine() -> void:
		var r: Array = ui.v.get("rouleaux", ["sept", "blob", "sept"])
		var noms := PartieCasino.SYMBOLES.keys()
		draw_style_box(Style.boite(Color(0.42, 0.05, 0.07), 22, 0, OR), Rect2(170, 40, 560, 330))
		for i in 3:
			var c := Rect2(205 + i * 168, 90, 154, 230)
			draw_style_box(Style.boite(CREME, 8, 0, NOIR), c)
			var arret := 0.8 + i * 0.45
			if ui.t < arret:
				for k in 3:
					var y := fposmod(ui.t * 900.0 + k * 77.0 + i * 31, 230.0)
					_symbole(noms[(int(ui.t * 11.0) + k * 2 + i) % noms.size()], c.position + Vector2(77, clampf(y, 42, 188)), 0.8)
			else:
				_symbole(r[i], c.get_center(), 1.25)
		draw_line(Vector2(190, 205), Vector2(205, 205), OR, 5)
		draw_line(Vector2(695, 205), Vector2(710, 205), OR, 5)
		var bas := clampf(1.0 - absf(ui.t - 0.25) * 4.0, 0.0, 1.0)
		draw_line(Vector2(745, 250), Vector2(775, lerpf(110, 330, bas)), Color(0.6, 0.6, 0.62), 9, true)
		draw_circle(Vector2(777, lerpf(105, 335, bas)), 19, ROUGE, true, -1, true)
		_ecrit("Ce que ça rapporte", Vector2(975, 60), 22, OR)
		var y := 100.0
		for s: String in ["blob", "sept", "cloche", "trefle", "citron", "cerise"]:
			for i in 3:
				_symbole(s, Vector2(865 + i * 44, y), 0.36)
			_ecrit("× %d" % PartieCasino.SYMBOLES[s][1], Vector2(1070, y), 24)
			y += 47
		for l: Array in [["blob", "× %d" % PartieCasino.DEUX_BLOBS], ["cerise", "mise rendue"]]:
			for i in 2:
				_symbole(l[0], Vector2(865 + i * 44, y), 0.36)
			_ecrit(l[1], Vector2(1070, y), 22)
			y += 47

	func _roulette() -> void:
		var n: int = ui.v.get("numero", 0)
		var o := Vector2(185, 215)
		var fin := DUREES["roulette"] as float
		var u := clampf(ui.t / fin, 0.0, 1.0)
		var tourne := -6.0 * pow(1.0 - u, 2.0) + (0.0 if ui.t > fin else 0.0)
		draw_circle(o, 172, Color(0.28, 0.13, 0.07), true, -1, true)
		draw_arc(o, 172, 0, TAU, 64, OR, 3, true)
		var pas := TAU / 37
		for i in 37:
			var m: int = PartieCasino.ROUE_ROULETTE[i]
			var a := i * pas + tourne - PI / 2
			var pts := PackedVector2Array()
			for k in 3:
				pts.append(o + Vector2.from_angle(a + (k / 2.0 - 0.5) * pas) * 152)
			for k in 3:
				pts.append(o + Vector2.from_angle(a + (0.5 - k / 2.0) * pas) * 104)
			draw_colored_polygon(pts, Color(0.05, 0.42, 0.16) if m == 0 else ROUGE if m in PartieCasino.ROUGES else NOIR)
			draw_set_transform_matrix(_tr * Transform2D(a + PI / 2, o + Vector2.from_angle(a) * 140))
			_ecrit(str(m), Vector2.ZERO, 14)
			draw_set_transform_matrix(_tr)
		draw_circle(o, 104, Color(0.22, 0.10, 0.06), true, -1, true)
		draw_circle(o, 34, OR, true, -1, true)
		for k in 4:
			draw_line(o, o + Vector2.from_angle(tourne * 1.0 + k * PI / 2) * 62, OR, 6, true)
		if ui.v.has("numero"):
			var but: float = PartieCasino.ROUE_ROULETTE.find(n) * pas - PI / 2 + tourne
			var a := but + 22.0 * pow(1.0 - u, 2.0)
			draw_circle(o + Vector2.from_angle(a) * lerpf(163, 114, smoothstep(0.6, 0.95, u)), 7, Color.WHITE, true, -1, true)
			if not ui.anime():
				draw_circle(o, 42, Color(0.05, 0.42, 0.16) if n == 0 else ROUGE if n in PartieCasino.ROUGES else NOIR, true, -1, true)
				_ecrit(str(n), o, 40)
		var x := 24.0
		var vieux: Array = ui.v.get("passes", [])
		for i in range(1 if ui.anime() else 0, vieux.size()):
			_cadre(Rect2(x, 420, 26, 30), Color(0.05, 0.42, 0.16) if vieux[i] == 0 else ROUGE if vieux[i] in PartieCasino.ROUGES else NOIR, OR if i == 0 else Color(CREME, 0.3), 1)
			_ecrit(str(vieux[i]), Vector2(x + 13, 435), 16)
			x += 28
		var p := Vector2(445, 40)
		_case(Rect2(p - Vector2(56, 0), Vector2(54, 210)), "n0", "0", Color(0.05, 0.42, 0.16), 28)
		for i in range(1, 37):
			_case(Rect2(p + Vector2(((i - 1) / 3) * 50, (2 - (i - 1) % 3) * 70), Vector2(50, 70)), "n%d" % i, str(i), ROUGE if i in PartieCasino.ROUGES else NOIR, 24)
		for i in 3:
			_case(Rect2(p + Vector2(602, (2 - i) * 70), Vector2(74, 70)), "c%d" % (i + 1), "× 2", FEUTRE, 22, "colonne")
			_case(Rect2(p + Vector2(i * 200, 214), Vector2(200, 62)), "d%d" % (i + 1), ["1 à 12", "13 à 24", "25 à 36"][i], FEUTRE, 24)
		var bas := [["manque", "1 à 18"], ["pair", "Pair"], ["rouge", "Rouge"], ["noir", "Noir"], ["impair", "Impair"], ["passe", "19 à 36"]]
		for i in 6:
			_case(Rect2(p + Vector2(i * 100, 280), Vector2(100, 70)), bas[i][0], bas[i][1], ROUGE if i == 2 else NOIR if i == 3 else FEUTRE, 22)
		if ui.v.has("numero") and not ui.anime() and ui.mises.is_empty():
			var r := Rect2(p - Vector2(56, 0), Vector2(54, 210)) if n == 0 else Rect2(p + Vector2(((n - 1) / 3) * 50, (2 - (n - 1) % 3) * 70), Vector2(50, 70))
			draw_rect(r.grow(2), Color(1, 0.9, 0.3), false, 5)
		_ecrit("Clic gauche : poser un jeton.   Clic droit : le reprendre.", Vector2(760, 440), 18, Color(CREME, 0.6))

	func _blackjack() -> void:
		_ecrit("Le croupier tire jusqu'à 17. Blackjack payé 3 pour 2.", Vector2(580, 232), 20, Color(OR, 0.8))
		if not ui.v.has("mains"):
			_main([12, 24], Vector2(580, 300), 60)
			_main([-1, -1], Vector2(580, 60), 60)
			return
		_main(ui.v["croupier"], Vector2(580, 60))
		_ecrit("Croupier : %d" % ui.v["total_croupier"], Vector2(580, 38), 22)
		var nb: int = ui.v["mains"].size()
		for i in nb:
			var x := 580.0 if nb == 1 else 320.0 + i * 520
			var m: Array = ui.v["mains"][i]
			_main(m, Vector2(x, 290), 92.0 if m.size() < 5 else 60.0)
			var actif: bool = ui.v["active"] == i and nb > 1
			_ecrit("%s : %d" % ["Toi" if nb == 1 else "Main %d" % (i + 1), ui.v["totaux"][i]], Vector2(x, 266), 24, Color(1, 0.9, 0.3) if actif else CREME)
			_jeton(Vector2(x - 30, 440), ui.v["mises"][i])
			if ui.v["issues"].size() > i:
				_ecrit(ui.v["issues"][i], Vector2(x + 50, 440), 24, OR)

	func _poker() -> void:
		draw_set_transform_matrix(_tr * Transform2D(0.0, Vector2(2.35, 1.0), 0.0, Vector2(580, 235)))
		draw_circle(Vector2.ZERO, 212, Color(0.26, 0.11, 0.06), true, -1, true)
		draw_circle(Vector2.ZERO, 198, Color(0.38, 0.06, 0.09), true, -1, true)
		draw_set_transform_matrix(_tr)
		if not ui.v.has("bots"):
			_main([-1, -1, -1, -1, -1], Vector2(580, 175))
			return
		var table: Array = ui.v["table"].duplicate()
		while table.size() < 5:
			table.append(-1)
		_main(table, Vector2(580, 150), 76, 0.85)
		_ecrit("Pot : %d" % ui.v["pot"], Vector2(580, 280), 28, OR)
		for i in 3:
			var b: Dictionary = ui.v["bots"][i]
			var p: Vector2 = [Vector2(175, 170), Vector2(580, 20), Vector2(985, 170)][i]
			if not b["couche"]:
				_main(b["cartes"], p + Vector2(0, 0), 50, 0.72)
			_ecrit(b["nom"], p + Vector2(0 if i != 1 else -160, 100 if i != 1 else 25), 22, Color(CREME, 0.45 if b["couche"] else 1.0))
			_ecrit(b["main"] if b["main"] != "" else b["dit"], p + Vector2(0 if i != 1 else -160, 124 if i != 1 else 50), 18, OR)
			if b["mis"] > 0:
				_jeton(p + (Vector2(130 * (1 - i), 60) if i != 1 else Vector2(120, 60)), b["mis"])
		_main(ui.v["cartes"], Vector2(580, 325), 78, 1.1)
		_ecrit(ui.v["main"], Vector2(790, 390), 24, Color(1, 0.9, 0.3))
		_jeton(Vector2(420, 390), ui.v["mise"])
		_ecrit("engagé", Vector2(420, 420), 15, Color(CREME, 0.6))

	func _video() -> void:
		var paie := PartieCasino.VIDEO
		for i in 9:
			var g := 9 - i
			var r := Rect2(130 + (i % 3) * 305, 24 + (i / 3) * 42, 295, 38)
			_cadre(r, Color(0.10, 0.14, 0.42) if ui.v.get("main", "") != PartieCasino.MAINS[g] or ui.v["phase"] != "fini" else Color(0.60, 0.30, 0.05), Color(OR, 0.6))
			_ecrit("%s : × %d" % ["Paire de valets ou plus" if g == 1 else PartieCasino.MAINS[g], paie[g]], r.get_center(), 19)
		var c: Array = ui.v.get("cartes", [-1, -1, -1, -1, -1])
		for i in 5:
			var p := Vector2(180 + i * 168, 215)
			_carte(c[i], p, ui.v["phase"] == "jeu" and i in ui.gardees, 1.55)
			if ui.v["phase"] == "jeu":
				_zones.append([Rect2(p, Vector2(130, 183)), str(i)])
				_ecrit("GARDÉE" if i in ui.gardees else "clique pour garder", p + Vector2(65, 205), 22 if i in ui.gardees else 16, OR if i in ui.gardees else Color(CREME, 0.6))

	func _baccara() -> void:
		var fini: bool = ui.v.has("joueur")
		for q: Array in [["joueur", 300.0, "Joueur"], ["banque", 860.0, "Banque"]]:
			_ecrit(q[2], Vector2(q[1], 36), 28, OR)
			var m: Array = ui.v.get(q[0], [-1, -1]).duplicate()
			var vues := 9 if not ui.anime() else int(ui.t / 0.45)
			for i in m.size():
				if fini and i * 2 + int(q[0] == "banque") > vues:
					m[i] = -1
			_main(m, Vector2(q[1], 64))
			if fini and not ui.anime():
				_ecrit(str(ui.v["points"][0 if q[0] == "joueur" else 1]), Vector2(q[1], 215), 44, Color(1, 0.9, 0.3) if ui.v["gagnant"] == q[0] else CREME)
		_case(Rect2(90, 290, 300, 130), "joueur", "Joueur", Color(0.10, 0.22, 0.46), 34, "payé 1 pour 1")
		_case(Rect2(430, 290, 300, 130), "egalite", "Égalité", Color(0.05, 0.36, 0.18), 34, "payée 8 pour 1")
		_case(Rect2(770, 290, 300, 130), "banque", "Banque", Color(0.46, 0.09, 0.10), 34, "1 pour 1, moins 5 %")

	func _craps() -> void:
		_des(ui.v.get("des", [3, 4]), Vector2(290, 110), Color(0.78, 0.12, 0.10))
		var pt: int = ui.v.get("point", 0) if ui.v["phase"] == "jeu" and not ui.anime() else 0
		_ecrit("Le point", Vector2(790, 36), 22, OR)
		for i in 6:
			var n: int = [4, 5, 6, 8, 9, 10][i]
			_cadre(Rect2(560 + i * 78, 60, 74, 92), Color(0.62, 0.45, 0.10) if n == pt else Color(0.06, 0.18, 0.11))
			_ecrit(str(n), Vector2(597 + i * 78, 106), 36)
		var l: Array = ui.v.get("lances", [])
		for i in mini(l.size(), 14):
			var x: Array = l[l.size() - 1 - i]
			_ecrit(str(x[0] + x[1]), Vector2(575 + i * 34, 185), 20, Color(CREME, 1.0 - i * 0.05))
		_case(Rect2(60, 230, 510, 95), "passe", "Passe", Color(0.08, 0.32, 0.18), 34, "payé 1 pour 1")
		_case(Rect2(590, 230, 510, 95), "contre", "Contre", Color(0.36, 0.08, 0.09), 34, "payé 1 pour 1 ; 12 au premier lancer : rendu")
		_case(Rect2(60, 345, 760, 95), "champ", "Champ : 2, 3, 4, 9, 10, 11, 12", Color(0.10, 0.20, 0.40), 28, "au premier lancer ; 2 payé double, 12 payé triple")
		_case(Rect2(840, 345, 260, 95), "sept", "Sept", Color(0.40, 0.28, 0.06), 34, "premier lancer, 4 pour 1")

	func _sic_bo() -> void:
		_des(ui.v.get("des", [2, 5, 6]), Vector2(580, 62))
		var g := [["petit", "Petit", "4 à 10"], ["pair", "Pair", "1 pour 1"], ["triple", "Un triple", "30 pour 1"], ["impair", "Impair", "1 pour 1"], ["grand", "Grand", "11 à 17"]]
		for i in 5:
			_case(Rect2(50 + i * 214, 116, 206, 76), g[i][0], g[i][1], [Color(0.10, 0.22, 0.46), FEUTRE, Color(0.40, 0.28, 0.06), FEUTRE, Color(0.46, 0.09, 0.10)][i], 27, g[i][2])
		for i in 14:
			_case(Rect2(50 + (i % 7) * 152.3, 204 + (i / 7) * 66, 148, 62), "s%d" % (i + 4), "Total %d" % (i + 4), Color(0.06, 0.18, 0.11), 21, "%d pour 1" % PartieCasino.SOMMES[i + 4])
		for i in 6:
			_case(Rect2(50 + i * 178, 346, 172, 62), "f%d" % (i + 1), "Un %d" % (i + 1), Color(0.10, 0.20, 0.34), 21, "1, 2 ou 3 pour 1")
			_case(Rect2(50 + i * 178, 414, 172, 62), "t%d" % (i + 1), "Triple %d" % (i + 1), Color(0.34, 0.22, 0.06), 21, "180 pour 1")

	func _roue() -> void:
		var cases := PartieCasino.cases_roue()
		var o := Vector2(270, 255)
		var u := clampf(ui.t / (DUREES["roue"] as float), 0.0, 1.0)
		var pas := TAU / 54
		var a0: float = -PI / 2 - ui.v.get("case", 0) * pas - 24.0 * pow(1.0 - u, 2.6)
		draw_circle(o, 232, OR, true, -1, true)
		for i in 54:
			var a := a0 + i * pas
			draw_colored_polygon([o, o + Vector2.from_angle(a - pas / 2) * 222, o + Vector2.from_angle(a + pas / 2) * 222], _teinte(cases[i]))
			draw_line(o, o + Vector2.from_angle(a - pas / 2) * 222, Color(0, 0, 0, 0.4), 1.5, true)
			draw_set_transform_matrix(_tr * Transform2D(a + PI / 2, o + Vector2.from_angle(a) * 203))
			if cases[i] == "blob":
				_blob_ici(0.22)
			else:
				_ecrit("★" if cases[i] == "etoile" and Style.police(700, true).has_char(0x2605) else "É" if cases[i] == "etoile" else cases[i], Vector2.ZERO, 19, NOIR if cases[i] == "etoile" else CREME)
			draw_set_transform_matrix(_tr)
		draw_circle(o, 74, Color(0.10, 0.07, 0.14), true, -1, true)
		_blob(o + Vector2(0, 6), 1.0, OR)
		draw_colored_polygon([o + Vector2(-15, -248), o + Vector2(15, -248), o + Vector2(0, -212)], ROUGE)
		var i := 0
		for c: String in PartieCasino.CASES:
			var r := Rect2(560 + (i % 2) * 280, 30 + (i / 2) * 112, 268, 100)
			_case(r, c, {"etoile": "Étoile", "blob": "Blob"}.get(c, c), _teinte(c).darkened(0.15), 36, "%d pour 1, %d case%s sur 54" % [PartieCasino.CASES[c][1], PartieCasino.CASES[c][0], "s" if PartieCasino.CASES[c][0] > 1 else ""])
			if ui.v.get("sorti", "") == c and not ui.anime() and ui.mises.is_empty():
				draw_rect(r.grow(2), Color(1, 0.9, 0.3), false, 5)
			i += 1

	func _blob_ici(e: float) -> void:
		draw_circle(Vector2.ZERO, 40 * e, Color(0.62, 0.45, 0.80), true, -1, true)
		for s in [-1, 1]:
			draw_circle(Vector2(s * 13, -8) * e, 10 * e, CREME, true, -1, true)

	func _teinte(c: String) -> Color:
		return {"1": Color(0.62, 0.48, 0.12), "2": Color(0.12, 0.28, 0.62), "5": Color(0.42, 0.14, 0.52), "10": Color(0.08, 0.42, 0.18), "20": Color(0.74, 0.34, 0.08), "etoile": Color(0.72, 0.70, 0.62), "blob": Color(0.62, 0.08, 0.10)}[c]

	func _keno() -> void:
		var tires: Array = ui.v.get("tires", [])
		var vus := tires.slice(0, int(ui.t / 0.22)) if ui.anime() else tires
		var faits: Array = ui.v.get("coches", [])
		var neuf: bool = not ui.anime() and ui.coches != faits
		for n in range(1, 41):
			var r := Rect2(60 + ((n - 1) % 8) * 88, 30 + ((n - 1) / 8) * 86, 80, 78)
			var coche: bool = n in ui.coches
			var sorti: bool = n in vus and not neuf
			_cadre(r, Color(0.75, 0.48, 0.05) if coche and sorti else Color(0.14, 0.30, 0.62) if coche else Color(0.26, 0.20, 0.34) if sorti else Color(0.13, 0.10, 0.19) if _survol != str(n) else Color(0.22, 0.18, 0.30), OR if sorti else Color(CREME, 0.35), 3.0 if sorti else 1.0)
			_ecrit(str(n), r.get_center(), 30)
			_zones.append([r, str(n)])
		_ecrit("Tu as coché %d numéro%s" % [ui.coches.size(), "s" if ui.coches.size() > 1 else ""], Vector2(950, 50), 24, OR)
		var y := 100.0
		if ui.coches.is_empty():
			_ecrit("Choisis de 1 à 8 numéros.", Vector2(950, y), 20)
			return
		var p := PartieCasino.paie_keno(ui.coches.size())
		var l := p.keys()
		l.sort()
		for k: int in l:
			var bon: bool = ui.v.get("bons", -1) == k and not neuf and not ui.anime()
			_ecrit("%d bon%s : × %s" % [k, "s" if k > 1 else "", str(p[k]).trim_suffix(".0").replace(".", ",")], Vector2(950, y), 24, Color(1, 0.9, 0.3) if bon else CREME)
			y += 40

	func _bataille() -> void:
		_ecrit("Toi", Vector2(380, 70), 30, OR)
		_ecrit("Croupier", Vector2(780, 70), 30, OR)
		_carte(ui.v.get("toi", -1), Vector2(290, 110), false, 2.1)
		_carte(ui.v.get("croupier", -1), Vector2(690, 110), false, 2.1)
		_ecrit("contre", Vector2(580, 235), 28)
		if ui.v.has("guerre"):
			_carte(ui.v["guerre"][0], Vector2(170, 170))
			_carte(ui.v["guerre"][1], Vector2(905, 170))
		if ui.v["mise"] > 0:
			_jeton(Vector2(380, 420), ui.v["mise"])

	func _course() -> void:
		var ordre: Array = ui.v.get("ordre", [])
		var court: bool = ui.anime()
		var arrivee := not court and not ordre.is_empty() and ui.t < 60.0
		for i in 6:
			var y := 40.0 + i * 74
			var r := Rect2(24, y, 1112, 70)
			var pris: bool = ui.choix == i
			draw_rect(r, Color(0.40, 0.23, 0.12) if i % 2 else Color(0.46, 0.27, 0.14))
			if _survol == str(i) and not court:
				draw_rect(r, Color(1, 1, 1, 0.08))
			if pris:
				draw_rect(r.grow(-1), OR, false, 4)
			_zones.append([r, str(i)])
			_ecrit(PartieCasino.COUREURS[i], Vector2(105, y + 24), 22)
			_ecrit("payé %s fois" % str(ui.v["cotes"][i]).replace(".", ","), Vector2(105, y + 50), 17, OR)
			for k in 4:
				draw_rect(Rect2(1040 + (k % 2) * 9, y + k * 17.5, 9, 17.5), CREME)
				draw_rect(Rect2(1049 - (k % 2) * 9, y + k * 17.5, 9, 17.5), NOIR)
			var x := 0.0
			var rang := ordre.find(i)
			if rang >= 0 and (court or arrivee):
				var duree := 4.2 + rang * 0.32
				var u := clampf(ui.t / duree, 0.0, 1.0)
				var g := float(ui.v["graine"] % 97) + i * 13.0
				x = clampf(u + (0.10 * sin(u * 5.0 + g) + 0.05 * sin(u * 11.0 + g * 2.0) - 0.10 * sin(g) - 0.05 * sin(g * 2.0)) * (1.0 - u) * minf(u * 4.0, 1.0), 0.0, 1.0)
			var saut := absf(sin(ui.t * 9.0 + i)) * 9.0 if court and x < 1.0 else 0.0
			_blob(Vector2(lerpf(220, 1065, x), y + 38 - saut), 0.55, CorpsBlob.COULEURS.values()[i].lightened(0.1))
			if arrivee:
				_ecrit(["1er", "2e", "3e", "4e", "5e", "6e"][rang], Vector2(1112, y + 35), 24 if rang else 32, Color(1, 0.9, 0.3) if rang == 0 else CREME)
