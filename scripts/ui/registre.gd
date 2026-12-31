class_name Registre
extends PanelContainer
## Le registre de la mairie : l'état de la ville d'un seul coup d'œil.

var _corps: VBoxContainer
var _courbe: Control
var _d := {}


func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	visible = false
	_corps = VBoxContainer.new()
	_corps.custom_minimum_size = Vector2(980, 0)
	_corps.add_theme_constant_override("separation", 14)
	add_child(_corps)


func montrer(d: Dictionary, gouverner := Callable()) -> void:
	_d = d
	Style.vider(_corps)
	_corps.add_child(Style.label("Registre de " + d["nom"], 34, Style.TEXTE, true))
	_corps.add_child(Style.label("La ville se gouverne seule." if d["proprietaire"] == "" else "La ville appartient à %s." % d["maitre"], 17, Style.DOUX))
	var chiffres := HBoxContainer.new()
	chiffres.add_theme_constant_override("separation", 44)
	_corps.add_child(chiffres)
	var vivres: float = d["vivres"]
	for c: Array in [["Habitants", str(d["habitants"]), "dont %d gardes" % d["metiers"]["garde"], Style.TEXTE],
		["Vivres", "%.1f jours" % vivres, "%d repas en réserve" % d["rations"], Style.ROUGE if vivres < 1.5 else (Style.ACCENT if vivres < 4.0 else Style.VERT)],
		["Lits libres", str(d["lits"]), "%d maisons à vendre" % d["maisons"].get("vente", 0) if d["maisons"].get("vente", 0) > 0 else "%d maisons abandonnées" % d["maisons"].get("abandonnee", 0), Style.TEXTE],
		["Morts", str(d["morts"]), "leur nom est derrière la chapelle", Style.TEXTE],
		["Peur", ["aucune", "un peu", "forte", "panique"][clampi(int(d["peur"] * 4.0 + 0.4), 0, 3)], "elle fait fuir les arrivants", Style.VERT if d["peur"] < 0.15 else Style.ROUGE]]:
		var v := VBoxContainer.new()
		v.add_child(Style.label(c[0], 16, Style.DOUX))
		v.add_child(Style.label(c[1], 28, c[3], true))
		v.add_child(Style.label(c[2], 14, Style.DOUX))
		chiffres.add_child(v)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 40)
	_corps.add_child(bas)
	var gauche := VBoxContainer.new()
	gauche.add_theme_constant_override("separation", 6)
	gauche.custom_minimum_size.x = 420
	bas.add_child(gauche)
	gauche.add_child(Style.label("Population jour après jour", 18, Style.ACCENT, true))
	_courbe = Control.new()
	_courbe.custom_minimum_size = Vector2(420, 130)
	_courbe.draw.connect(_dessiner)
	gauche.add_child(_courbe)
	gauche.add_child(Style.label("Métiers", 18, Style.ACCENT, true))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	gauche.add_child(g)
	for m: String in d["metiers"]:
		var n: int = d["metiers"][m]
		if n > 0:
			g.add_child(Style.label("%d  %s%s" % [n, Societe.METIERS[m][0], "s" if n > 1 else ""], 16))
	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 6)
	bas.add_child(droite)
	droite.add_child(Style.label("Dernières nouvelles", 18, Style.ACCENT, true))
	for k in range(d["journal"].size() - 1, -1, -1):
		var l := Style.label("Jour %d : %s" % d["journal"][k], 16, Style.TEXTE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 500
		droite.add_child(l)
	var b := Style.bouton(Commandes.texte("Fermer ({interagir})"), func(): visible = false)
	var pied := HBoxContainer.new()
	pied.alignment = BoxContainer.ALIGNMENT_END
	pied.add_theme_constant_override("separation", 10)
	_corps.add_child(pied)
	if gouverner.is_valid():
		pied.add_child(Style.bouton("Acheter, conquérir ou gouverner la ville", func(): gouverner.call(d["id"])))
	pied.add_child(b)
	visible = true
	_centrer()
	# Les nouvelles se replient à la ligne : la hauteur n'est juste qu'à l'image suivante.
	_centrer.call_deferred()


func _centrer() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _dessiner() -> void:
	var h: Array = _d["histoire"]
	var t := _courbe.size
	var haut := 10
	for e in h:
		haut = maxi(haut, e[1])
	haut = ceili(haut / 20.0) * 20
	var f := Style.police(500)
	for k in 3:
		var y := t.y - 18 - (t.y - 28) * k / 2.0
		_courbe.draw_line(Vector2(34, y), Vector2(t.x, y), Color(Style.BORD, 0.5), 1)
		_courbe.draw_string(f, Vector2(0, y + 5), str(haut * k / 2), HORIZONTAL_ALIGNMENT_RIGHT, 28, 13, Style.DOUX)
	var pts := PackedVector2Array()
	for i in h.size():
		pts.append(Vector2(38 + (t.x - 46) * (float(i) / maxi(h.size() - 1, 1)), t.y - 18 - (t.y - 28) * h[i][1] / haut))
	if pts.size() > 1:
		_courbe.draw_polyline(pts, Style.ACCENT, 2.5, true)
	for q in pts:
		_courbe.draw_circle(q, 3.0, Style.ACCENT)
	_courbe.draw_string(f, Vector2(38, t.y - 2), "jour %d" % h[0][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.DOUX)
	if h.size() > 1:
		_courbe.draw_string(f, Vector2(t.x - 90, t.y - 2), "jour %d" % h[-1][0], HORIZONTAL_ALIGNMENT_RIGHT, 88, 13, Style.DOUX)
