class_name CommerceUI
extends PanelContainer
## Fenêtre du marché : une ligne par marchandise, vendre à gauche, acheter à droite.

const RAYONS := {"Ressources": ["ressource"], "Nourriture et soins": ["conso", "special"], "Outils et armes": ["outil", "arme", "tir", "jet", "munition"], "Équipement": ["equip"], "Blobs": []}
const TRES_VERT := Color(0.62, 0.86, 0.45)

var monde: Monde
var _d := {}
var _rayon := "Ressources"
var _titre: Label
var _accueil: Label
var _argent: Label
var _nouvelle: Label
var _boutons := {}
var _defile: ScrollContainer
var _liste: VBoxContainer


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 170
	offset_right = -170
	offset_top = 60
	offset_bottom = -60
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	_titre = Style.label("", 30, Style.TEXTE, true)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_titre)
	_argent = Style.label("", 24, Style.ACCENT, true)
	h.add_child(_argent)
	var e := Control.new()
	e.custom_minimum_size.x = 20
	h.add_child(e)
	h.add_child(Style.bouton(Commandes.texte("Fermer ({interagir})"), fermer))
	_accueil = Style.label("", 19)
	v.add_child(_accueil)
	_nouvelle = Style.label("", 17, Style.DOUX)
	v.add_child(_nouvelle)
	var onglets := HBoxContainer.new()
	onglets.add_theme_constant_override("separation", 6)
	v.add_child(onglets)
	for r: String in RAYONS:
		var b := Style.bouton(r, func():
			_rayon = r
			_defile.scroll_vertical = 0
			_afficher(), 19)
		b.toggle_mode = true
		onglets.add_child(b)
		_boutons[r] = b
	_defile = ScrollContainer.new()
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_defile)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 4)
	_defile.add_child(_liste)


func montrer(d: Dictionary) -> void:
	_d = d
	if d["rayon"] != "":
		_rayon = d["rayon"]
		_accueil.text = Histoire.accueil(d["rayon"])
		monde.interface.fermer_menu()
		monde.interface._hud.visible = false
		visible = true
	elif not visible:
		return
	_afficher()


func fermer() -> void:
	if visible:
		visible = false
		monde.interface._hud.visible = true
		monde.commerce.fermer.rpc_id(1)


func _afficher() -> void:
	_titre.text = _d["nom"]
	_argent.text = "Toi : %d %s" % [_d["argent"], DB.MONNAIE]
	_nouvelle.text = "%s   Caisse du marché : %d %s." % [_d["nouvelle"], _d["caisse"], DB.MONNAIE]
	for r: String in _boutons:
		_boutons[r].set_pressed_no_signal(r == _rayon)
	Style.vider(_liste)
	if _rayon == "Blobs":
		_afficher_blobs()
		return
	var n := 0
	for o: String in _d["objets"]:
		if DB.OBJETS[o]["type"] in RAYONS[_rayon]:
			_liste.add_child(_ligne(o, _d["objets"][o]))
			n += 1
	if n == 0:
		_liste.add_child(Style.label("Rien dans ce rayon aujourd'hui.", 18, Style.DOUX))


func _rangee() -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 6, 6))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	return [p, h]


func _colonne(texte: String, largeur: float, taille := 18, couleur := Style.TEXTE) -> Label:
	var l := Style.label(texte, taille, couleur)
	l.custom_minimum_size.x = largeur
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _ligne(o: String, x: Array) -> Control:
	var moi: int = x[0]
	var etal: int = x[1]
	var r := _rangee()
	var h: HBoxContainer = r[1]
	h.add_child(Style.image(DB.icone(o), 44))
	var nom := _colonne(DB.nom_objet(o), 190, 19)
	nom.tooltip_text = DB.OBJETS[o]["desc"]
	nom.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(nom)
	var rap: float = Commerce.prix_unitaire(o, etal, x[2], x[3]) / DB.VALEURS[o]
	var avis := ["recherché", TRES_VERT] if rap > 1.45 else (["en trop", Style.ROUGE] if rap < 0.75 else ["", Style.DOUX])
	h.add_child(_colonne(avis[0], 95, 16, avis[1]))
	h.add_child(_colonne("Tu en as %d" % moi if moi > 0 else "", 105, 17))
	for q: Array in _paliers(moi):
		h.add_child(_bouton("Vendre %s" % q[1], Commerce.total(o, etal, x[2], x[3], q[0], false), moi > 0, "vendre", [o, q[0]]))
	var e := Control.new()
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(e)
	h.add_child(_colonne("Étal : %d" % etal, 85, 17, Style.TEXTE if etal > 0 else Style.DOUX))
	for n: int in [1, 10]:
		var cout := ceili(Commerce.total(o, etal, x[2], x[3], n, true) * _d["remise"]) if etal >= n else 0
		if DB.OBJETS[o]["pile"] > 1 or n == 1:
			h.add_child(_bouton("Acheter %d" % n, cout, etal >= n and cout <= _d["argent"], "acheter", [o, n]))
		else:
			h.add_child(_colonne("", 122))
	return r[0]


## Quantités proposées à la vente : 1, 10 et tout, sans doublon.
func _paliers(moi: int) -> Array:
	if moi <= 0:
		return []
	var r := [[1, "1"]]
	if moi > 10:
		r.append([10, "10"])
	if moi > 1:
		r.append([moi, "tout"])
	return r


## action : nom d'une fonction de Commerce, appelée chez l'hôte avec le marché puis args.
func _bouton(texte: String, prix: int, actif: bool, action: String, args: Array) -> Button:
	var b := Style.bouton("%s\n%+d" % [texte, prix if action == "vendre" else -prix] if prix > 0 else texte, func(): monde.commerce.rpc_id.callv([1, action, _d["id"]] + args), 15)
	b.custom_minimum_size = Vector2(114, 46)
	b.disabled = not actif
	return b


# --- Rayon des blobs ---

func _afficher_blobs() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	_liste.add_child(h)
	for cote: Array in [["À vendre", _d["a_vendre"], true, "L'enclos est vide, reviens demain."], ["Tes blobs qui te suivent", _d["miens"], false, "Aucun blob ne te suit. Capture-en un avec un filet, ou achètes-en un."]]:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.custom_minimum_size.x = 540
		v.add_theme_constant_override("separation", 6)
		h.add_child(v)
		v.add_child(Style.label(cote[0], 23, Style.TEXTE, true))
		if cote[1].is_empty():
			var l := Style.label(cote[3], 17, Style.DOUX)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
		for b: Array in cote[1]:
			v.add_child(_fiche_blob(b, cote[2]))


func _fiche_blob(b: Array, achat: bool) -> Control:
	var r := _rangee()
	var h: HBoxContainer = r[1]
	var pastille := Panel.new()
	pastille.add_theme_stylebox_override("panel", Style.boite(CorpsBlob.COULEURS[b[5]], 15))
	pastille.custom_minimum_size = Vector2(30, 40)
	pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pastille)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 0)
	t.add_child(Style.label("%s   niv. %d" % [b[1], b[2]], 20, Style.TEXTE, true))
	t.add_child(Style.label("Doué pour : %s" % DB.METIERS[b[3]]["nom"].to_lower(), 16, Style.DOUX))
	h.add_child(t)
	var bouton := Style.bouton(("Acheter  %d" if achat else "Vendre  %d") % b[4], func():
		if achat:
			monde.commerce.acheter_blob.rpc_id(1, b[0])
		else:
			monde.commerce.vendre_blob.rpc_id(1, b[0], _d["id"]))
	bouton.custom_minimum_size.x = 150
	bouton.disabled = achat and b[4] > _d["argent"]
	h.add_child(bouton)
	return r[0]
