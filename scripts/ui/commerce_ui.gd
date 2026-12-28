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
var _onglets: HBoxContainer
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
	_onglets = HBoxContainer.new()
	_onglets.add_theme_constant_override("separation", 6)
	v.add_child(_onglets)
	_defile = ScrollContainer.new()
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_defile)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 4)
	_defile.add_child(_liste)


const TOUT := "Vendre mes affaires"
const CHAMBRES := "Passer la nuit"

## Les onglets de ce marchand : tout chez celui qui vend de tout, sinon son métier et ce qu'on a à lui vendre.
func _rayons() -> Array:
	var g: String = _d["genre"]
	if g == "":
		return RAYONS.keys()
	return [Boutiques.GENRES[g]["nom"]] + ([CHAMBRES] if g == "auberge" else []) + [TOUT]


func _faire_onglets() -> void:
	Style.vider(_onglets)
	_boutons.clear()
	for r: String in _rayons():
		var b := Style.bouton(r, func():
			_rayon = r
			_defile.scroll_vertical = 0
			_afficher(), 19)
		b.toggle_mode = true
		_onglets.add_child(b)
		_boutons[r] = b


func montrer(d: Dictionary) -> void:
	_d = d
	if d["rayon"] != "":
		_rayon = d["rayon"]
		var g: String = d["genre"] if d["genre"] != "" else ("blobs" if d["rayon"] == "Blobs" else "")
		_accueil.text = Histoire.accueil() if g == "" else "%s « %s »" % [d["qui"] + " :" if d["qui"] != "" else "", Boutiques.accueil(g)]
		_faire_onglets()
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
	_titre.text = _d["nom"] if _d["genre"] == "" else "%s, %s" % [Boutiques.GENRES[_d["genre"]]["enseigne"].capitalize(), _d["nom"].trim_prefix("Marché de ").trim_prefix("Marché du ")]
	_argent.text = "Toi : %d %s" % [_d["argent"], DB.MONNAIE]
	_nouvelle.text = "%s   %s : %d %s." % [_d["nouvelle"], "Caisse du marché" if _d["genre"] == "" else "Ce marchand peut encore dépenser", _d["caisse"], DB.MONNAIE]
	for r: String in _boutons:
		_boutons[r].set_pressed_no_signal(r == _rayon)
	Style.vider(_liste)
	if _rayon == "Blobs":
		_afficher_blobs()
		return
	if _rayon == CHAMBRES:
		_afficher_chambres()
		return
	if _d["genre"] == "animaux" and _rayon != TOUT:
		_afficher_betes()
	var n := 0
	for o: String in _d["objets"]:
		if DB.OBJETS[o]["type"] in RAYONS[_rayon] if _d["genre"] == "" else (_d["objets"][o][0] > 0 if _rayon == TOUT else Boutiques.vend(_d["genre"], o)):
			_liste.add_child(_ligne(o, _d["objets"][o]))
			n += 1
	if n == 0:
		_liste.add_child(Style.label("Rien dans ce rayon aujourd'hui." if _rayon != TOUT else "Ton sac est vide : rien à vendre.", 18, Style.DOUX))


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
	var prime := Commerce.prime(_d["genre"], o)
	var avis := ["recherché", TRES_VERT] if rap > 1.45 else (["en trop", Style.ROUGE] if rap < 0.75 else ["", Style.DOUX])
	h.add_child(_colonne(avis[0], 95, 16, avis[1]))
	h.add_child(_colonne("Tu en as %d" % moi if moi > 0 else "", 105, 17))
	for q: Array in _paliers(moi):
		h.add_child(_bouton("Vendre %s" % q[1], Commerce.use(Commerce.total(o, etal, x[2], x[3], q[0], false, prime), x[4], q[0]), moi > 0, "vendre", [o, q[0]]))
	var e := Control.new()
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(e)
	if _d["genre"] != "" and not Boutiques.vend(_d["genre"], o):       # il l'achète, mais n'en vend pas
		return r[0]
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


# --- Auberge ---

func _afficher_chambres() -> void:
	var nuit := monde.ciel.nuit()
	for t: String in ["Les chambres sont à l'étage. Choisis un lit et couche-toi, ou demande une chambre ici.", "La nuit passe jusqu'au matin, tu te réveilles au chaud et en pleine forme.",
			"" if nuit else "Il fait encore jour : reviens à la nuit tombée, vers 20 h 30."]:
		if t != "":
			_liste.add_child(Style.label(t, 19, Style.TEXTE))
	var b := Style.bouton("Prendre une chambre" + ("  %d %s" % [_d["nuit"], DB.MONNAIE] if _d["nuit"] > 0 else "  (gratuit)"), func():
		fermer()
		monde.actions.interagir.rpc_id(1, "lit_auberge", "comptoir"), 21)
	b.disabled = not nuit
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_liste.add_child(b)


# --- Animaux ---

func _afficher_betes() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	_liste.add_child(h)
	for cote: Array in [["À vendre", _d["betes"], true, "L'enclos est vide, reviens demain."], ["Tes animaux près d'ici", _d["mes_betes"], false, "Aucun de tes animaux n'est là."]]:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.custom_minimum_size.x = 540
		v.add_theme_constant_override("separation", 6)
		h.add_child(v)
		v.add_child(Style.label(cote[0], 23, Style.TEXTE, true))
		if cote[1].is_empty():
			v.add_child(Style.label(cote[3], 17, Style.DOUX))
		for a: Array in cote[1]:
			var r := _rangee()
			var t := VBoxContainer.new()
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.add_theme_constant_override("separation", 0)
			t.add_child(Style.label("%s   niv. %d" % [a[1], a[2]], 20, Style.TEXTE, true))
			var fiche: Dictionary = DB.ANIMAUX[a[3]]
			t.add_child(Style.label("%s, %s. Vie %d, attaque %d" % [fiche["nom"], "femelle" if a[5] == "f" else "mâle", fiche["pv"], fiche["degats"]], 16, Style.DOUX))
			r[1].add_child(t)
			var b := Style.bouton(("Acheter  %d" if cote[2] else "Vendre  %d") % a[4], func():
				if cote[2]:
					monde.commerce.acheter_bete.rpc_id(1, a[0])
				else:
					monde.commerce.vendre_bete.rpc_id(1, a[0], _d["id"]))
			b.custom_minimum_size.x = 150
			b.disabled = cote[2] and a[4] > _d["argent"]
			r[1].add_child(b)
			v.add_child(r[0])


# --- Rayon des blobs ---

func _afficher_blobs() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	_liste.add_child(h)
	for cote: Array in [["À vendre", _d["a_vendre"], true, "Les cages sont vides, reviens demain."], ["Tes blobs qui te suivent", _d["miens"], false, "Aucun blob ne te suit. Achètes-en un, il te suivra."]]:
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
