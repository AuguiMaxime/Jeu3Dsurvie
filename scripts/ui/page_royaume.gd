class_name PageRoyaume
extends HBoxContainer
## Onglet « Royaume » : les factions, et les villes que l'on gouverne ou que l'on visite.
## Tout vient de l'hôte (voir Factions.page) ; ici, on affiche et on demande.

const RAYONS := ["Vue d'ensemble", "Coffre", "Habitants", "Travail", "Champs et eau", "Vivres et impôts", "Commerce", "Défense", "Statistiques"]
const STATUTS := {"guerre": ["En guerre", Style.ROUGE], "hostile": ["Hostile", Style.ROUGE], "neutre": ["Neutre", Style.TEXTE], "allié": ["Allié", Style.VERT]}
const NOMS_POSTES := {"garde": ["Gardes", "défendent la ville"], "bucheron": ["Bûcherons", "bois"], "macon": ["Maçons", "pierre, maisons et défenses"], "ferrailleur": ["Ferrailleurs", "ferraille"],
	"forgeron": ["Forgerons", "outils et armes"], "marchand": ["Marchands", "étals et tournées"], "boulanger": ["Boulangers", "pain"], "soignant": ["Soignants", "infirmerie"]}
const PHASES := {"semer": "On sème", "pousse": "Ça pousse", "recolte": "On récolte"}

var monde: Monde
var _d := {}
var _vue := "factions"           # « factions » ou l'id d'une ville
var _faction := "libres"
var _rayon := "Vue d'ensemble"
var _confirme := ""              # action à confirmer d'un second clic
var _envoi := 4                  # gardes de la prochaine expédition
var _renomme := false
var _hash := 0
var _t := 0.0
var _menu: VBoxContainer
var _corps: VBoxContainer


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 22)
	_menu = VBoxContainer.new()
	_menu.custom_minimum_size.x = 190
	add_child(_menu)
	_corps = VBoxContainer.new()
	_corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corps.add_theme_constant_override("separation", 12)
	add_child(_corps)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 1.5
		monde.factions.demander.rpc_id(1, "")
	# On ne refait pas la page sous un clic en cours
	if get_viewport().gui_get_focus_owner() is LineEdit:       # on est en train d'écrire un nom
		return
	if _hash == 0 and not _d.is_empty() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_afficher()


func oublier() -> void:
	_renomme = false
	_confirme = ""
	_t = 0.0
	_hash = 0


func recevoir(d: Dictionary) -> void:
	var ouvrir: String = d.get("ouvrir", "")
	d.erase("ouvrir")
	if ouvrir != "":
		_vue = ouvrir.get_slice(":", 0)
		_rayon = ouvrir.get_slice(":", 1) if ":" in ouvrir else RAYONS[0]
		_confirme = ""
	if ouvrir != "" or d.hash() != _d.hash():
		_hash = 0
	_d = d


## Pour l'onglet Survivants : nos villes, la fiche d'un habitant, et l'action qui attend un second clic.
func villes_a_moi() -> Array:
	return _d.get("villes", {}).values().filter(func(v): return v["a_moi"])


func a_confirmer() -> String:
	return _confirme


func carte_habitant(v: Dictionary, g: Dictionary) -> Control:
	return _habitant(v, g)


func _aller(changer: Callable) -> Callable:
	return func():
		_confirme = ""
		changer.call()
		_hash = 0


func _afficher() -> void:
	_hash = 1
	if _vue != "factions" and not _d["villes"].has(_vue):
		_vue = "factions"
	Style.vider(_menu)
	Style.vider(_corps)
	_choix(_menu, "Factions", _vue == "factions", func(): _vue = "factions")
	for id: String in _d["villes"]:
		_choix(_menu, _d["villes"][id]["nom"], _vue == id, func(): _vue = id)
	if not _d["villes"].values().any(func(v): return v["a_moi"]):
		_menu.add_child(_texte("Tu ne possèdes aucune ville. Parle au maire d'une ville, lis son registre à la mairie, ou fonde la tienne : Construction, Ville.", Style.DOUX, 16))
	if _d["roi"]:
		_menu.add_child(Style.label("Roi du monde", 22, Style.ACCENT, true))
	if _vue == "factions":
		_afficher_factions()
	else:
		_afficher_ville(_d["villes"][_vue])


# ============================================================ Petits morceaux

func _choix(p: Container, texte: String, actif: bool, action: Callable) -> Button:
	var b := Style.bouton(texte, _aller(action), 19)
	b.toggle_mode = true
	b.set_pressed_no_signal(actif)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(b)
	return b


func _texte(t: String, c := Style.DOUX, taille := 17) -> Label:
	var l := Style.label(t, taille, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _carte() -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 8, 14))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return [p, v]


func _barre(valeur: float, c: Color, largeur := 260.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.value = valeur
	b.custom_minimum_size = Vector2(largeur, 10)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("fill", Style.plein(c))
	return b


## Un bouton qui demande confirmation avant d'agir.
func _grave(texte: String, cle: String, action: Callable, empeche := "") -> Button:
	var b := Style.bouton("Sûr ? Clique encore" if _confirme == cle else texte, func():
		if _confirme == cle:
			_confirme = ""
			action.call()
		else:
			_confirme = cle
		_hash = 0)
	b.disabled = empeche != ""
	return b


func _ligne(separation := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


func _defilant(nom := "") -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	s.add_child(v)
	# La position de lecture survit à une mise à jour
	var cle := "defile_" + _vue + _faction + _rayon + nom
	var ou: int = get_meta(cle, 0) if has_meta(cle) else 0
	s.set_deferred("scroll_vertical", ou)
	s.get_v_scroll_bar().value_changed.connect(func(x): set_meta(cle, int(x)))
	return v


# ============================================================ Factions

func _afficher_factions() -> void:
	var h := _ligne(22)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corps.add_child(h)
	var liste := _defilant()
	liste.get_parent().custom_minimum_size.x = 410
	liste.get_parent().size_flags_horizontal = Control.SIZE_FILL
	liste.add_theme_constant_override("separation", 10)
	h.add_child(liste.get_parent())
	for f: String in Factions.FACTIONS:
		liste.add_child(_carte_faction(f))
	liste.add_child(_texte("Aider une faction plaît un peu à son amie et déplaît à sa rivale.", Style.DOUX, 15))
	var v := _defilant()
	h.add_child(v.get_parent())
	_detail_faction(v, _faction)


func _carte_faction(f: String) -> Button:
	var x: Dictionary = _d["factions"][f]
	var def: Dictionary = Factions.FACTIONS[f]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = f == _faction
	b.custom_minimum_size.y = 104
	b.pressed.connect(_aller(func(): _faction = f))
	var h := _ligne(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	b.add_child(h)
	var c := Panel.new()
	c.custom_minimum_size.x = 10
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_stylebox_override("panel", Style.boite(def["couleur"], 4))
	h.add_child(c)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Style.label(def["nom"], 22, Style.TEXTE, true))
	var s: Array = ["Soumise à toi", Style.ACCENT] if x["soumise"] else STATUTS[x["statut"]]
	v.add_child(Style.label("%s   (relation %+d)" % [s[0], x["relation"]], 17, Style.TEXTE if f == _faction else s[1]))
	var barre := _barre((x["relation"] + 100) / 200.0, s[1] if s[1] != Style.TEXTE else Style.ACCENT)
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(barre)
	return b


func _detail_faction(v: VBoxContainer, f: String) -> void:
	var x: Dictionary = _d["factions"][f]
	var def: Dictionary = Factions.FACTIONS[f]
	v.add_child(Style.label(def["nom"], 30, (def["couleur"] as Color).lightened(0.25), true))
	v.add_child(_texte("%s\nTerritoire : %s. Amis : %s. Rivaux : %s." % [def["desc"], def["lieu"].to_lower(), Factions.FACTIONS[def["ami"]]["nom"], Factions.FACTIONS[def["rival"]]["nom"]], Style.TEXTE))
	_richesse(v, x["monde"])
	# Dette et dons
	var c := _carte()
	v.add_child(c[0])
	var g: VBoxContainer = c[1]
	if x["dette"] > 0:
		g.add_child(Style.label("Dette : %d %s" % [x["dette"], DB.MONNAIE], 22, Style.ROUGE, true))
		g.add_child(_texte("Une fois payée, ils oublient tout. L'argent et le matériel comptent."))
	else:
		g.add_child(Style.label("Dons", 22, Style.TEXTE, true))
		g.add_child(_texte("Chaque tranche de %d %s donnée améliore la relation d'un point. À %+d, vous êtes alliés." % [int(Factions.DON), DB.MONNAIE, Factions.ALLIE]))
	if not x["ici"]:
		g.add_child(_texte("Pour payer ou donner, parle à Sacha, le messager du Refuge des Cendres, au maire d'une de leurs villes, ou paie à la boîte aux lettres devant leurs portes.", Style.ACCENT))
	else:
		var l := _ligne()
		g.add_child(l)
		l.add_child(Style.label("Tu as %d %s." % [_d["argent"], DB.MONNAIE], 17))
		var sommes := [50, 200, 1000]
		if x["dette"] > 0:
			sommes = [mini(x["dette"], _d["argent"])]
		for n: int in sommes:
			var b := Style.bouton("%s %d" % ["Payer" if x["dette"] > 0 else "Donner", n], func(): monde.factions.donner_argent.rpc_id(1, f, n))
			b.disabled = n <= 0 or n > _d["argent"]
			l.add_child(b)
		var compte := {}
		for o in monde.local.fiche["inv"]:
			if o != null and DB.VALEURS.has(o["id"]):
				compte[o["id"]] = compte.get(o["id"], 0) + o["n"]
		var grille := GridContainer.new()
		grille.columns = 2
		grille.add_theme_constant_override("h_separation", 16)
		g.add_child(grille)
		for o: String in compte:
			var n: int = compte[o]
			var r := _ligne(8)
			r.add_child(Style.image(DB.icone(o), 32))
			var nom := Style.label("%s x%d" % [DB.nom_objet(o), n], 16)
			nom.custom_minimum_size.x = 150
			nom.clip_text = true
			r.add_child(nom)
			r.add_child(Style.bouton("Donner tout (%d)" % (n * DB.VALEURS[o]), func(): monde.factions.donner_objet.rpc_id(1, f, o, n), 15))
			grille.add_child(r)
	# Guerre
	c = _carte()
	v.add_child(c[0])
	g = c[1]
	g.add_child(Style.label("Guerre", 22, Style.TEXTE, true))
	if x["soumise"]:
		g.add_child(_texte("Ils t'obéissent et versent %d %s par jour." % [Factions.TRIBUT, DB.MONNAIE], Style.VERT))
	elif x.has("guerre"):
		_guerre(g, f, x)
	else:
		g.add_child(_texte("Leur force militaire : %d. En guerre, ils attaqueront tes villes et tu pourras envoyer tes gardes chez eux jusqu'à ce qu'ils se rendent." % x["force"]))
		if x["non_guerre"] != "":
			g.add_child(_texte(x["non_guerre"], Style.ACCENT))
		else:
			var b := _grave("Déclarer la guerre", "guerre_" + f, func(): monde.factions.declarer_guerre.rpc_id(1, f))
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			g.add_child(b)


## Ce que vaut la faction, ville par ville. Elle vit sa vie, que le joueur s'en mêle ou non.
func _richesse(v: VBoxContainer, m: Dictionary) -> void:
	var c := _carte()
	v.add_child(c[0])
	var g: VBoxContainer = c[1]
	g.add_child(Style.label("PIB : %d %s par jour%s" % [m["pib"], DB.MONNAIE, ["", ", en hausse", ", en baisse"][m["tendance"]]], 22, Style.TEXTE, true))
	if not m["contre"].is_empty():
		g.add_child(_texte("En guerre contre : %s." % ", ".join(m["contre"]), Style.ROUGE))
	for l: Array in m["villes"]:
		g.add_child(_texte("%s : PIB %d, %d habitants. %s." % l, Style.DOUX, 16))
	g.add_child(_texte("Commerce avec une ville pour l'enrichir : plus de gardes, mieux armés." if not m["villes"].is_empty() else "Ils n'ont plus aucune ville.", Style.DOUX, 15))


func _guerre(g: VBoxContainer, f: String, x: Dictionary) -> void:
	var w: Dictionary = x["guerre"]
	g.add_child(_texte("En guerre depuis le jour %d. Victoires : %d. Il leur reste environ %d hommes." % [w["depuis"], w["victoires"], x["force"]], Style.TEXTE))
	if w["expedition"] >= 0.0:
		g.add_child(_texte("Tes gardes sont en route, retour dans environ %d minutes." % ceili(w["expedition"]), Style.ACCENT))
	else:
		for id: String in _d["villes"]:
			var ville: Dictionary = _d["villes"][id]
			if not ville["a_moi"]:
				continue
			var dispo: int = ville["gardes"]
			var l := _ligne()
			g.add_child(l)
			l.add_child(Style.label("%s, %d garde%s :" % [ville["nom"], dispo, "s" if dispo > 1 else ""], 17))
			var n := clampi(_envoi, mini(2, dispo), dispo)
			l.add_child(Style.bouton("-", _aller(func(): _envoi = maxi(n - 1, 2))))
			l.add_child(Style.label(str(n), 20, Style.TEXTE, true))
			l.add_child(Style.bouton("+", _aller(func(): _envoi = mini(n + 1, dispo))))
			var b := Style.bouton("Envoyer se battre", func(): monde.factions.envoyer_expedition.rpc_id(1, f, id, n))
			b.disabled = dispo < 2
			l.add_child(b)
		g.add_child(_texte("Les gardes envoyés ne défendent plus la ville pendant leur absence, et ceux qui tombent ne reviennent jamais.", Style.DOUX, 16))
	var paix := _grave("Faire la paix (gratuit)" if w["paix"] == 0 else "Acheter la paix (%d)" % w["paix"], "paix_" + f, func(): monde.factions.faire_la_paix.rpc_id(1, f), "" if w["paix"] <= _d["argent"] else "argent")
	paix.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	g.add_child(paix)


# ============================================================ Ville

func _mairie(v: Dictionary) -> Gouvernement:
	return monde.villes[v["id"]].mairie


func _afficher_ville(v: Dictionary) -> void:
	var h := _ligne(16)
	_corps.add_child(h)
	h.add_child(Style.label(v["nom"], 32, Style.TEXTE, true))
	var qui := "Ta ville" if v["a_moi"] else ("Elle appartient à %s" % v["maitre"] if v["proprietaire"] != "" else "Elle se gouverne seule, avec " + Factions._apres_envers(v["faction"]))
	var l := Style.label(qui, 18, Style.ACCENT if v["a_moi"] else Style.DOUX)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	if v["a_moi"]:
		if _renomme:
			var nom := LineEdit.new()
			nom.text = v["nom"]
			nom.max_length = 22
			nom.custom_minimum_size.x = 230
			nom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var valider := func(_t := ""):
				_renomme = false
				_hash = 0
				_mairie(v).renommer.rpc_id(1, nom.text)
				nom.release_focus()
			nom.text_submitted.connect(valider)
			h.add_child(nom)
			h.add_child(Style.bouton("Valider", valider, 17))
			nom.grab_focus.call_deferred()
			nom.select_all.call_deferred()
		else:
			h.add_child(Style.bouton("Changer le nom", _aller(func(): _renomme = true), 17))
	if v["assaut"]:
		h.add_child(Style.label("ATTAQUÉE !", 22, Style.ROUGE, true))
	if not v["a_moi"]:
		_chiffres(v)
		_prendre(v)
		return
	var onglets := _ligne(6)
	_corps.add_child(onglets)
	for r: String in RAYONS:
		_choix(onglets, r, r == _rayon, func(): _rayon = r)
	match _rayon:
		"Habitants": _habitants(v)
		"Travail": _travail(v)
		"Coffre": _coffre(v)
		"Vivres et impôts": _vivres(v)
		"Défense": _defense(v)
		"Champs et eau": _champs(v)
		"Statistiques": _statistiques(v)
		"Commerce": RayonCommerce.remplir(self, _corps, v)
		_: _ensemble(v)


func _chiffres(v: Dictionary) -> void:
	var h := _ligne(40)
	_corps.add_child(h)
	var vivres: float = v["vivres"]
	var dehors: int = v["stats"]["sans_lit"] + v["stats"]["blobs_dehors"]
	for c: Array in [["Habitants", str(v["habitants"] + v["blobs"]), "%d enfants, %d blobs" % [v["enfants"], v["blobs"]], Style.TEXTE],
		["Lits", str(v["stats"]["lits"]), "%d dorment dehors" % dehors if dehors > 0 else "%d libres" % v["places"], Style.ROUGE if dehors > 0 else Style.TEXTE],
		["Vivres", "%.1f jours" % vivres, "%d repas, sans les blobs" % v["rations"], Style.ROUGE if vivres < 1.5 else (Style.ACCENT if vivres < 4.0 else Style.VERT)],
		["Trésor", str(v["tresor"]), DB.MONNAIE, Style.ACCENT],
		["Gardes", str(v["gardes"]), "force de défense %d" % v["force"], Style.TEXTE],
		["Peur", ["aucune", "un peu", "forte", "panique"][clampi(int(v["peur"] * 4.0 + 0.4), 0, 3)], "%d morts depuis le début" % v["morts"], Style.VERT if v["peur"] < 0.15 else Style.ROUGE]]:
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", 0)
		b.add_child(Style.label(c[0], 16, Style.DOUX))
		b.add_child(Style.label(c[1], 27, c[3], true))
		b.add_child(Style.label(c[2], 15, Style.DOUX))
		h.add_child(b)


func _prendre(v: Dictionary) -> void:
	var h := _ligne(18)
	_corps.add_child(h)
	var c := _carte()
	h.add_child(c[0])
	c[1].add_child(Style.label("Acheter la ville", 24, Style.TEXTE, true))
	c[1].add_child(_texte("Prix : %d %s. Tu en as %d. Le trésor de la ville est compris." % [v["prix"], DB.MONNAIE, _d["argent"]], Style.TEXTE))
	if v["non_achat"] != "":
		c[1].add_child(_texte(v["non_achat"], Style.ACCENT))
	var b := _grave("Acheter", "acheter", func(): _mairie(v).acheter.rpc_id(1), v["non_achat"] if v["non_achat"] != "" else ("argent" if v["prix"] > _d["argent"] else ""))
	c[1].add_child(b)
	c = _carte()
	h.add_child(c[0])
	c[1].add_child(Style.label("La prendre par la force", 24, Style.TEXTE, true))
	c[1].add_child(_texte("Bats tous les gardes, puis reviens ici, devant le registre. La faction te haïra, tu lui devras %d %s et les habitants auront peur de toi." % [Factions.CRIMES["conquete"][1], DB.MONNAIE], Style.TEXTE))
	if v["non_conquete"] != "":
		c[1].add_child(_texte(v["non_conquete"], Style.ACCENT))
	c[1].add_child(_grave("Prendre la ville", "conquerir", func(): _mairie(v).conquerir.rpc_id(1), v["non_conquete"]))


func _ensemble(v: Dictionary) -> void:
	_chiffres(v)
	var dehors: int = v["stats"]["sans_lit"] + v["stats"]["blobs_dehors"]
	if dehors > 0:
		_corps.add_child(_texte("Il manque %d lit%s : bâtis une maison ou un dortoir. Ceux qui dorment dehors, blobs compris, travaillent moins bien." % [dehors, "s" if dehors > 1 else ""], Style.ROUGE))
	var hum: float = v["humeur"]
	var h := _ligne(14)
	_corps.add_child(h)
	h.add_child(Style.label("Humeur des habitants", 18))
	h.add_child(_barre(hum, Style.VERT if hum > 0.6 else (Style.ACCENT if hum > 0.35 else Style.ROUGE), 300))
	var sens: float = v["humeur_visee"] - hum
	h.add_child(Style.label("%d %%%s" % [roundi(hum * 100), ", elle monte" if sens > 0.03 else (", elle baisse" if sens < -0.03 else "")], 18))
	if v["colere"] > 0:
		_corps.add_child(_texte("La colère gronde ! Baisse les impôts, nourris tout le monde et ramène le calme, sinon la ville te chassera dans %d jour%s." % [3 - v["colere"], "s" if 3 - v["colere"] > 1 else ""], Style.ROUGE))
	var bas := _ligne(18)
	bas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corps.add_child(bas)
	var c := _carte()
	bas.add_child(c[0])
	c[1].add_child(Style.label("Trésor", 22, Style.TEXTE, true))
	if not v["bilan"].is_empty():
		c[1].add_child(_texte("Hier : %d %s d'impôts, %d pour les gardes." % [v["bilan"]["impots"], DB.MONNAIE, v["bilan"]["solde"]], Style.TEXTE))
	if _d["ici"] == v["id"]:
		for x: Array in [["Verser", 1], ["Prendre", -1]]:
			var l := _ligne(8)
			c[1].add_child(l)
			for n: int in [100, 500, 2000]:
				var b := Style.bouton("%s %d" % [x[0], n], func(): _mairie(v).tresor.rpc_id(1, n * x[1]), 16)
				b.disabled = (_d["argent"] if x[1] > 0 else v["tresor"]) < n
				l.add_child(b)
	else:
		c[1].add_child(_texte("Va à la mairie pour verser ou prendre de l'argent."))
	var partage := Style.bouton("Mes compagnons se servent dans les réserves : %s" % ("oui" if v["partage"] else "non"), func(): _mairie(v).regler.rpc_id(1, "partage", not v["partage"]), 16)
	c[1].add_child(partage)
	c[1].add_child(_grave("Renoncer à la ville", "renoncer", func(): _mairie(v).renoncer.rpc_id(1)))
	c[1].add_child(_texte("Elle redevient autonome et garde son trésor.", Style.DOUX, 15))
	c = _carte()
	bas.add_child(c[0])
	c[1].add_child(Style.label("Dernières nouvelles", 22, Style.TEXTE, true))
	for k in range(v["journal"].size() - 1, maxi(v["journal"].size() - 8, -1), -1):
		c[1].add_child(_texte("Jour %d : %s" % v["journal"][k], Style.TEXTE, 16))


## Chacun par son nom : ce qu'il aime, ce qu'on lui demande, et s'il veut bien.
func _habitants(v: Dictionary) -> void:
	_corps.add_child(_texte("Donne une tâche à qui tu veux ; les autres se débrouillent seuls. Ils s'y tiennent, mais à leur façon : un métier aimé rapporte plus, un métier détesté finit en bouderie."))
	var p := _defilant()
	_corps.add_child(p.get_parent())
	if v["en_route"] > 0:
		p.add_child(_texte("%d personne%s en route vers la ville." % [v["en_route"], "s" if v["en_route"] > 1 else ""], Style.ACCENT))
	if v["noms"].is_empty():
		p.add_child(_texte("Personne pour l'instant. Bâtis une maison et un champ, puis aide les rescapés des hameaux en ruine et les prisonniers des camps. Avec des vivres et des lits libres, des gens viendront aussi d'eux-mêmes.", Style.TEXTE, 18))
	for g: Dictionary in v["noms"]:
		p.add_child(_habitant(v, g))
	if not v["stats"]["petits"].is_empty():
		p.add_child(Style.label("Les enfants", 22, Style.TEXTE, true))
	for e: Dictionary in v["stats"]["petits"]:
		var c := _carte()
		var l := _ligne(14)
		c[1].add_child(l)
		var n := Style.label(e["nom"] + (", nouveau-né" if e["age"] < 1.0 else ""), 19, Style.TEXTE, true)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(n)
		l.add_child(Style.label("%sadulte dans %d jours" % ["parents : %s, " % e["parents"] if e["parents"] != "" else "", ceili(Societe.ADULTE - e["age"])], 16, Style.DOUX))
		l.add_child(_barre(e["age"] / Societe.ADULTE, Style.VERT, 140))
		p.add_child(c[0])
	if not v["ouvriers"].is_empty():
		p.add_child(Style.label("Tes blobs", 22, Style.TEXTE, true))
	for b: Dictionary in v["ouvriers"]:
		p.add_child(_ouvrier(v, b))


func _nom_metier(m: String) -> String:
	return PanneauOrdres._metier(m)


func _habitant(v: Dictionary, g: Dictionary) -> Control:
	var c := _carte()
	var h := _ligne(12)
	c[1].add_child(h)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 0)
	h.add_child(t)
	t.add_child(Style.label("%s, %s" % [g["nom"], g["titre"]], 19, Style.TEXTE, true))
	var notes := ["Aime : %s. Déteste : %s." % [_nom_metier(g["aime"]).to_lower(), _nom_metier(g["deteste"]).to_lower()]]
	if not g["logis"]:
		notes.append("Dort dehors.")
	t.add_child(Style.label(" ".join(notes), 15, Style.DOUX))
	if g["captif"] > 0.0:
		t.add_child(Style.label("Retenu ici de force : il s'habitue (%d %%), mais peut s'enfuir la nuit." % roundi((1.0 - g["captif"]) * 100), 15, Style.ROUGE))
	if g["refus"]:
		t.add_child(Style.label("Refuse de travailler aujourd'hui.", 15, Style.ROUGE))
	if g["mission"]:
		h.add_child(Style.label("En expédition", 17, Style.ACCENT))
		return c[0]
	var choix := OptionButton.new()
	choix.focus_mode = Control.FOCUS_NONE
	choix.custom_minimum_size.x = 210
	choix.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var metiers: Array = [""] + v["stats"]["praticables"]
	if not g["tache"] in metiers:
		metiers.append(g["tache"])
	for m: String in metiers:
		choix.add_item("Libre de choisir" if m == "" else _nom_metier(m))
	choix.select(metiers.find(g["tache"]))
	choix.item_selected.connect(func(i: int): _mairie(v).confier_tache.rpc_id(1, g["id"], metiers[i]))
	h.add_child(choix)
	var b := _grave("Laisser partir", "partir_%d" % g["id"], func(): _mairie(v).laisser_partir.rpc_id(1, g["id"]))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return c[0]


func _ouvrier(v: Dictionary, b: Dictionary) -> Control:
	var c := _carte()
	var h := _ligne(8)
	c[1].add_child(h)
	var l := Style.label("%s   niv. %d" % [b["nom"], b["niveau"]], 19, Style.TEXTE, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var metiers: Array = [""] + Societe.CORVEES.filter(func(m): return m in v["stats"]["praticables"])
	if not b["tache"] in metiers:
		metiers.append(b["tache"])
	var choix := OptionButton.new()
	choix.focus_mode = Control.FOCUS_NONE
	choix.custom_minimum_size.x = 230
	for m: String in metiers:
		choix.add_item("Me suivre" if m == "" else _nom_metier(m))
	choix.select(metiers.find(b["tache"] if b["ici"] else ""))
	choix.item_selected.connect(func(i: int): monde.actions.ordonner_blob.rpc_id(1, b["eid"], "suivre" if metiers[i] == "" else "cite:%s:%s" % [v["id"], metiers[i]]))
	h.add_child(choix)
	return c[0]


func _plus_moins(g: Container, n: int, vif: bool, action: Callable, possible := true) -> void:
	var h := _ligne(4)
	g.add_child(h)
	for x: int in [-1, 0, 1]:
		if x == 0:
			var l := Style.label(str(n), 21, Style.ACCENT if vif else Style.TEXTE, true)
			l.custom_minimum_size.x = 32
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			h.add_child(l)
		else:
			var b := Style.bouton("+" if x > 0 else "-", func(): action.call(x))
			b.disabled = (x < 0 and n <= 0) or (x > 0 and not possible)
			h.add_child(b)


func _travail(v: Dictionary) -> void:
	var libres: int = v["ouvriers"].filter(func(b): return b["libre"]).size()
	_corps.add_child(_texte("Mets des habitants ou des blobs à chaque poste : ils se servent tout seuls dans les réserves et y rangent ce qu'ils produisent. Les autres habitants vont aux champs. Blobs libres près de la ville : %d." % libres))
	var h := _ligne(18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corps.add_child(h)
	var c := _carte()
	h.add_child(c[0])
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 5)
	c[1].add_child(g)
	for t: String in ["", "Habitants", "", "Blobs"]:
		g.add_child(Style.label(t, 16, Style.DOUX))
	for m: String in ["fermier"] + Societe.REGLABLES:
		var n: int = v["metiers"][m]
		var fixe: bool = v["voulus"].has(m)
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 0)
		t.custom_minimum_size.x = 200
		t.add_child(Style.label(NOMS_POSTES[m][0] if m != "fermier" else "Fermiers", 18))
		t.add_child(Style.label(NOMS_POSTES[m][1] if m != "fermier" else "sèment, arrosent et récoltent", 13, Style.DOUX))
		g.add_child(t)
		if m == "fermier":
			g.add_child(Style.label("%d, tous les autres" % n, 16))
			g.add_child(Control.new())
		else:
			var but: int = v["voulus"].get(m, n)
			_plus_moins(g, n, fixe, func(x: int): _mairie(v).affecter.rpc_id(1, m, but + x))
			var b := Style.bouton("Auto", func(): _mairie(v).affecter.rpc_id(1, m, -1), 14)
			b.disabled = not fixe
			b.tooltip_text = "Laisser la ville décider"
			g.add_child(b)
		if m in Societe.CORVEES:
			if m in v["stats"]["praticables"]:
				_plus_moins(g, _blobs_a(v, m), true, func(x: int): _mairie(v).affecter_blob.rpc_id(1, m, x > 0), libres > 0)
			else:
				g.add_child(Style.label("il manque le bâtiment", 14, Style.DOUX))
		else:
			g.add_child(Style.label("humains seulement", 14, Style.DOUX))
	c = _carte()
	h.add_child(c[0])
	c[1].add_child(Style.label("La forge fabrique", 22, Style.TEXTE, true))
	c[1].add_child(_texte("Choisis un ou plusieurs objets : elle en fait tant que les réserves ont de quoi." + ("" if v["metiers"]["forgeron"] + _blobs_a(v, "forgeron") > 0 else " Il lui faut au moins un forgeron, humain ou blob."), Style.DOUX, 15))
	var p := _defilant()
	c[1].add_child(p.get_parent())
	_reglage(p, "Ce qui manque à la ville", v["commandes"].is_empty(), v, "commande", "")
	for o: String in Societe.FONTE.keys() + Societe.ATELIER.keys():
		var cout := Societe.facon(o)
		var l := _ligne(8)
		p.add_child(l)
		l.add_child(Style.image(DB.icone(o), 28))
		_reglage(l, DB.nom_objet(o), o in v["commandes"], v, "commande", o)
		var ok: bool = cout.keys().all(func(x): return v["stats"]["stocks"].get(x, 0) >= cout[x])
		l.add_child(Style.label(", ".join(cout.keys().map(func(x): return "%d %s" % [cout[x], DB.nom_objet(x).to_lower()])), 14, Style.VERT if ok else Style.ROUGE))


## Toutes les réserves de la ville d'un coup, et le sac du joueur en face.
func _coffre(v: Dictionary) -> void:
	var ici: bool = _d["ici"] == v["id"]
	_corps.add_child(_texte("Tout ce que possède la ville, d'où que ça vienne. Ce que tu y ranges sert aussitôt aux ateliers, aux chantiers et aux boutiques." if ici else "Va à la mairie, devant le coffre ou le bureau, pour prendre ou ranger des objets.", Style.DOUX if ici else Style.ACCENT))
	var h := _ligne(18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corps.add_child(h)
	for x: Array in [["Dans la ville", v["stats"]["stocks"], "Prendre"], ["Dans ton sac", v["sac"], "Ranger"]]:
		var c := _carte()
		h.add_child(c[0])
		var prendre: bool = x[2] == "Prendre"
		var action := func(o: String, n: int):
			if prendre:
				_mairie(v).prendre_au_coffre.rpc_id(1, o, n)
			else:
				_mairie(v).ranger_au_coffre.rpc_id(1, o, n)
		var haut := _ligne(12)
		c[1].add_child(haut)
		var titre := Style.label(x[0], 22, Style.TEXTE, true)
		titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		haut.add_child(titre)
		if not prendre and ici:
			haut.add_child(Style.bouton("Ranger mes ressources", func(): action.call("", 9999), 15))
		var p := _defilant(x[2])
		c[1].add_child(p.get_parent())
		if x[1].is_empty():
			p.add_child(_texte("Rien pour l'instant."))
		for o: String in DB.OBJETS:
			var n: int = x[1].get(o, 0)
			if n <= 0:
				continue
			var l := _ligne(8)
			p.add_child(l)
			l.add_child(Style.image(DB.icone(o), 30))
			var nom := Style.label("%d  %s" % [n, DB.nom_objet(o)], 17)
			nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nom.clip_text = true
			l.add_child(nom)
			if ici:
				for k: int in [1, 10]:
					if n >= k:
						l.add_child(Style.bouton(str(k), func(): action.call(o, k), 14))
				l.add_child(Style.bouton("Tout", func(): action.call(o, n), 14))


func _reglage(p: Container, texte: String, actif: bool, v: Dictionary, cle: String, valeur: Variant) -> void:
	var b := Style.bouton(texte, func(): _mairie(v).regler.rpc_id(1, cle, valeur), 16)
	b.toggle_mode = true
	b.set_pressed_no_signal(actif)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(b)


func _vivres(v: Dictionary) -> void:
	_chiffres(v)
	var h := _ligne(18)
	_corps.add_child(h)
	var c := _carte()
	h.add_child(c[0])
	c[1].add_child(Style.label("Rations", 24, Style.TEXTE, true))
	c[1].add_child(_texte("Moins de nourriture fait durer les réserves, mais les gens grognent.", Style.TEXTE))
	for i in Societe.PORTIONS.size():
		_reglage(c[1], Societe.PORTIONS[i][0], v["portion"] == i, v, "portion", i)
	c = _carte()
	h.add_child(c[0])
	c[1].add_child(Style.label("Impôts", 24, Style.TEXTE, true))
	c[1].add_child(_texte("Ils paient les gardes (%d %s par garde et par jour) et les travaux." % [Societe.SOLDE, DB.MONNAIE], Style.TEXTE))
	for i in Societe.IMPOTS.size():
		_reglage(c[1], "%s : %d par jour" % [Societe.IMPOTS[i][0], Societe.IMPOTS[i][1] * v["adultes"]], v["impot"] == i, v, "impot", i)
	_corps.add_child(_texte("La ville grandit quand elle a des vivres, des lits libres, peu de peur et des habitants contents. Tu peux déposer des vivres dans les caisses de l'entrepôt.", Style.DOUX))


func _defense(v: Dictionary) -> void:
	_corps.add_child(_texte("Force de défense : %d, dont %d gardes. Le nombre de gardes se règle dans « Travail »." % [v["force"], v["gardes"]], Style.TEXTE, 18))
	var p := _defilant()
	_corps.add_child(p.get_parent())
	for q: String in Societe.DEFENSES:
		var def: Dictionary = Societe.DEFENSES[q]
		var n: int = v["defenses"].get(q, 0)
		if v["niveaux"][q] <= 0:
			continue
		var c := _carte()
		p.add_child(c[0])
		var h := _ligne(16)
		c[1].add_child(h)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		t.add_child(Style.label("%s   %d / %d" % [def["nom"], n, v["niveaux"][q]], 23, Style.TEXTE, true))
		t.add_child(_texte(def["desc"]))
		var cout := []
		for o: String in def["cout"]:
			cout.append("%d %s" % [def["cout"][o], DB.nom_objet(o).to_lower()])
		t.add_child(_texte("Coût : %s, pris dans les réserves, et %d %s du trésor." % [", ".join(cout), def["prix"], DB.MONNAIE], Style.TEXTE, 16))
		var travaux: Dictionary = v["travaux"]
		if travaux.get("quoi", "") == q:
			t.add_child(_barre(travaux["avance"], Style.ACCENT, 300))
			h.add_child(Style.label("En chantier", 18, Style.ACCENT))
		else:
			var b := Style.bouton("Construire" if n < v["niveaux"][q] else "Complet", func(): _mairie(v).construire_defense.rpc_id(1, q))
			b.custom_minimum_size.x = 140
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.disabled = n >= v["niveaux"][q] or not travaux.is_empty() or v["tresor"] < def["prix"] or def["cout"].keys().any(func(o): return v["produits"][o] < def["cout"][o])
			h.add_child(b)
	if v["fondee"] and v["defenses"].get("palissade", 0) == 0:
		p.add_child(_texte("Il faut d'abord une palissade : sans elle, les zombies entrent comme chez eux, et tours et pieux n'ont rien à quoi s'accrocher.", Style.ACCENT))
	p.add_child(_texte("Les maçons construisent pendant la journée : plus ils sont nombreux, plus ça va vite.", Style.DOUX, 16))


# ============================================================ Champs, naissances et chiffres

func _champs(v: Dictionary) -> void:
	var s: Dictionary = v["stats"]
	var bras: float = v["metiers"]["fermier"]
	_corps.add_child(_texte("Les fermiers sèment, arrosent, récoltent et rapportent tout dans les réserves de la ville. Ils s'occupent aussi des potagers et récupérateurs que tu poses en ville.", Style.TEXTE))
	var h := _ligne(14)
	_corps.add_child(h)
	h.add_child(Style.label("%d fermiers, %d blobs aux champs" % [bras, _blobs_a(v, "fermier")], 18, Style.TEXTE if bras + _blobs_a(v, "fermier") > 0 else Style.ROUGE))
	if s["eau_max"] > 0:
		h.add_child(Style.label("Eau en réserve : %d / %d" % [s["eau"], s["eau_max"]], 18))
		h.add_child(_barre(float(s["eau"]) / s["eau_max"], Color(0.35, 0.60, 0.80), 220))
	else:
		h.add_child(Style.label("Aucun récolteur d'eau : les champs n'ont que la pluie.", 18, Style.ACCENT))
	if s["champs"].is_empty():
		_corps.add_child(_texte("Aucun champ. Bâtis-en un : Construction, Ville, Champ.", Style.ACCENT, 18))
		return
	var p := _defilant()
	_corps.add_child(p.get_parent())
	if s["champs"].size() > 1:
		var tous := _ligne(8)
		p.add_child(tous)
		tous.add_child(Style.label("Semer partout :", 17, Style.DOUX))
		for o: String in Societe.PLANTES:
			tous.add_child(Style.bouton(DB.CULTURES[o]["nom"], func(): _mairie(v).choisir_plante.rpc_id(1, "", o), 16))
	for k in s["champs"].size():
		var x: Dictionary = s["champs"][k]
		var c := _carte()
		p.add_child(c[0])
		var l := _ligne(14)
		c[1].add_child(l)
		l.add_child(Style.image(DB.icone(x["plante"]), 40))
		var t := Style.label("Champ %d : %s" % [k + 1, DB.CULTURES[x["plante"]]["nom"].to_lower()], 19, Style.TEXTE, true)
		t.custom_minimum_size.x = 210
		l.add_child(t)
		var e := Style.label("%s, %d %%" % [PHASES[x["phase"]], x["part"]], 17)
		e.custom_minimum_size.x = 150
		l.add_child(e)
		l.add_child(_barre(x["part"] / 100.0, Style.VERT, 130))
		var terre := Style.label("Terre humide" if x["eau"] > 45 else ("Terre sèche" if x["eau"] > 0 else "À sec, rien ne pousse"), 16, Style.TEXTE if x["eau"] > 45 else (Style.ACCENT if x["eau"] > 0 else Style.ROUGE))
		terre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(terre)
		var choix := OptionButton.new()
		choix.focus_mode = Control.FOCUS_NONE
		choix.custom_minimum_size.x = 190
		var plantes: Array = Societe.PLANTES.keys()
		for o: String in plantes:
			choix.add_item("Semer : " + DB.CULTURES[o]["nom"].to_lower())
		choix.select(plantes.find(x["voulue"]))
		choix.item_selected.connect(func(i: int): _mairie(v).choisir_plante.rpc_id(1, x["cle"], plantes[i]))
		l.add_child(choix)
	p.add_child(_texte("Le blé ne se mange pas tel quel : il faut une boulangerie pour en faire du pain. Changer de plante prend effet au prochain semis.", Style.DOUX, 16))


func _blobs_a(v: Dictionary, metier: String) -> int:
	return v["ouvriers"].filter(func(b): return b["ici"] and b["tache"] == metier).size()


func _statistiques(v: Dictionary) -> void:
	var s: Dictionary = v["stats"]
	_chiffres(v)
	var h := _ligne(18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corps.add_child(h)
	# Ce que la ville a et ce qu'elle produit
	var gauche := _defilant()
	h.add_child(gauche.get_parent())
	gauche.add_child(Style.label("Production et réserves", 22, Style.TEXTE, true))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 16)
	gauche.add_child(g)
	for t: String in ["", "", "En réserve", "Hier", "Aujourd'hui"]:
		g.add_child(Style.label(t, 15, Style.DOUX))
	var objets: Array = s["stocks"].keys()
	for o: String in s["hier"].keys() + s["produit"].keys():
		if not o in objets:
			objets.append(o)
	objets.sort_custom(func(a, b): return [s["hier"].get(a, 0) + s["produit"].get(a, 0), s["stocks"].get(a, 0)] > [s["hier"].get(b, 0) + s["produit"].get(b, 0), s["stocks"].get(b, 0)])
	for o: String in objets:
		g.add_child(Style.image(DB.icone(o), 26))
		var n := Style.label(DB.nom_objet(o), 17)
		n.custom_minimum_size.x = 170
		g.add_child(n)
		g.add_child(Style.label(str(s["stocks"].get(o, 0)), 17, Style.TEXTE, true))
		for quand: String in ["hier", "produit"]:
			var p: int = s[quand].get(o, 0)
			g.add_child(Style.label("+%d" % p if p > 0 else "", 17, Style.VERT))
	gauche.add_child(_texte("La ville mange %d repas par jour." % ceili(s["besoin"]), Style.DOUX, 16))
	# Naissances, travail, population
	var droite := _defilant()
	h.add_child(droite.get_parent())
	var c := _carte()
	droite.add_child(c[0])
	c[1].add_child(Style.label("Naissances", 22, Style.TEXTE, true))
	c[1].add_child(_texte("%d couple%s possible%s. " % [s["couples"], "s" if s["couples"] > 1 else "", "s" if s["couples"] > 1 else ""] + (s["non_naissance"] if s["non_naissance"] != "" else "Environ %s naissance par jour." % str(snappedf(s["fecondite"], 0.1)).replace(".", ",")), Style.TEXTE))
	var l := _ligne(6)
	c[1].add_child(l)
	for i in Societe.NAISSANCES.size():
		_reglage(l, Societe.NAISSANCES[i][0], s["naissances"] == i, v, "naissances", i)
	c = _carte()
	droite.add_child(c[0])
	c[1].add_child(Style.label("Qui fait quoi", 22, Style.TEXTE, true))
	var q := GridContainer.new()
	q.columns = 4
	q.add_theme_constant_override("h_separation", 18)
	c[1].add_child(q)
	for m: String in v["metiers"]:
		var blobs := _blobs_a(v, m)
		if v["metiers"][m] + blobs > 0:
			q.add_child(Style.label(PanneauOrdres._metier(m), 16, Style.DOUX))
			q.add_child(Style.label("%d%s" % [v["metiers"][m], " + %d blob%s" % [blobs, "s" if blobs > 1 else ""] if blobs > 0 else ""], 16))
	if v["histoire"].size() > 1:
		c = _carte()
		droite.add_child(c[0])
		c[1].add_child(Style.label("Population, jour après jour", 22, Style.TEXTE, true))
		var barres := _ligne(3)
		barres.custom_minimum_size.y = 80
		c[1].add_child(barres)
		var haut := 1
		for x: Array in v["histoire"]:
			haut = maxi(haut, x[1])
		for x: Array in v["histoire"]:
			var b := Panel.new()
			b.add_theme_stylebox_override("panel", Style.boite(Style.ACCENT, 2))
			b.custom_minimum_size = Vector2(9, maxf(80.0 * x[1] / haut, 2.0))
			b.size_flags_vertical = Control.SIZE_SHRINK_END
			b.tooltip_text = "Jour %d : %d habitants, %.1f jours de vivres" % x
			barres.add_child(b)
