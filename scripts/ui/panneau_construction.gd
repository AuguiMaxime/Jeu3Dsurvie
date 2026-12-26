class_name PanneauConstruction
extends PanelContainer
## Le panneau d'actions d'une construction : tout ce qu'on peut y faire, sur place.

## Recettes montrées devant le feu, par usage. Les autres stations listent toutes les leurs.
const FEU := [["Eau", ["eau_propre"]], ["Nourriture", ["viande_cuite", "soupe"]], ["Remèdes", ["antidote"]]]
const VERBES := {"eau_propre": "Faire bouillir", "viande_cuite": "Cuire", "soupe": "Cuisiner", "antidote": "Préparer", "lingot_fer": "Fondre"}

var monde: Monde
var _id: Variant = -1          # numéro de la construction, ou place d'un feu de village
var _type := ""
var _icone: TextureRect
var _titre: Label
var _desc: Label
var _defile: ScrollContainer
var _corps: VBoxContainer
var _etat: EtatConstruction
var _fermer: Button
var _hash := 0
var _ordre := []               # recettes de la station, les faisables d'abord


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	theme = Style.theme()
	visible = false
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 720
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 14)
	v.add_child(tete)
	_icone = Style.image(null, 64)
	tete.add_child(_icone)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	tete.add_child(t)
	_titre = Style.label("", 28, Style.ACCENT, true)
	t.add_child(_titre)
	_desc = Style.label("", 16, Style.DOUX)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.x = 480
	t.add_child(_desc)
	_fermer = Style.bouton("", fermer)
	_fermer.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tete.add_child(_fermer)
	_defile = ScrollContainer.new()
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_defile)
	_corps = VBoxContainer.new()
	_corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corps.add_theme_constant_override("separation", 8)
	_defile.add_child(_corps)
	_etat = EtatConstruction.new(monde)
	v.add_child(_etat)


func montrer(id: Variant) -> void:
	if monde.local == null or monde.local.mort or monde.local.fiche.is_empty():
		return
	if id is int and not monde.structures.pieces.has(id):
		return
	_id = id
	_type = monde.structures.pieces[id]["type"] if id is int else "feu"
	var def: Dictionary = DB.CONSTRUCTIONS[_type]
	_icone.texture = DB.icone("c_" + _type)
	_titre.text = def["nom"]
	_desc.text = Commandes.texte(def["desc"]) if _type != "feu" else "Fais bouillir ton eau, cuis ta viande, prépare des remèdes. Il réchauffe et éclaire aussi."
	_fermer.text = Commandes.texte("Fermer ({interagir})")
	_etat.montrer(id if id is int else -1)
	_hash = 0
	var f := monde.local.fiche
	_ordre = DB.RECETTES.keys().filter(func(o): return DB.RECETTES[o].get("station", "") == _type)
	var faisables := _ordre.filter(func(o): return Actions.payable(f, DB.RECETTES[o]["cout"]))
	_ordre = faisables + _ordre.filter(func(o): return not o in faisables)
	_defile.scroll_vertical = 0
	visible = true
	maj()


func fermer() -> void:
	visible = false


func _process(_d: float) -> void:
	if not visible:
		return
	if monde.local == null or monde.local.mort or (_id is int and not monde.structures.pieces.has(_id)):
		fermer()
		return
	maj()


## Refait la page quand le sac, les coffres, l'heure ou la flamme ont changé.
func maj() -> void:
	var f := monde.local.fiche
	var allume: bool = not _id is int or Structures.allume(monde.structures.pieces[_id])
	var h := hash([_id, allume, _troupeau_vu(), monde.ciel.nuit(), f["inv"], f.get("stock", {}), f.get("stations", [])])
	if h == _hash:
		return
	_hash = h
	var haut := _defile.scroll_vertical
	Style.vider(_corps)
	match _type:
		"feu":
			if allume:
				for s: Array in FEU:
					_section(s[0])
					for o: String in s[1]:
						_recette(o)
				_consommer()
			_flamme(allume)
		"torchere":
			_flamme(allume)
		"etabli", "four":
			for o: String in _ordre:
				_recette(o)
		"elevage":
			_elevage()
		"lit":
			var nuit := monde.ciel.nuit()
			_action("Dormir jusqu'au matin", "Rend de la vie, à toi et à tes animaux. La faim et la soif baissent un peu." if nuit else "Tu pourras dormir quand il fera nuit.", "Dormir", nuit, func():
				fermer()
				monde.actions.interagir.rpc_id(1, "lit", _id))
	_defile.visible = _corps.get_child_count() > 0
	_defile.custom_minimum_size.y = minf(_corps.get_combined_minimum_size().y, 520.0)
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_defile.set_deferred("scroll_vertical", haut)


# --- Élevage ---

func _pres(rayon: float) -> Array:
	var p: Vector3 = monde.structures.pieces[_id]["t"].origin
	return monde.entites.de_genre("animal").filter(func(a): return a.maitre == monde.local.ident and a.porteur == 0 and a.global_position.distance_to(p) < rayon)


func _troupeau_vu() -> Array:
	if _type != "elevage":
		return []
	var h := monde.elevage.heure()
	return [int(h * 4.0)] + _pres(45.0).map(func(a): return [a.eid, a.nom, a.ordre, a.soin, a.gestation, a.repu > h])


func _elevage() -> void:
	var ici := _pres(Elevage.RAYON).filter(func(a): return a.ordre == "elevage")
	var id: int = _id
	_action("Mangeoire", "Viande pour les carnivores ; baies, champignons, fibre ou fleurs pour les autres.", "Remplir", true, func():
		fermer()
		monde.actions.interagir.rpc_id(1, "conteneur", "s:%d" % id))
	_section("À l'élevage : %d / %d" % [ici.size(), Elevage.PAR_ENCLOS])
	for t: String in monde.elevage.naissances(ici):
		_corps.add_child(Style.label(t, 17, Style.TEXTE))
	if ici.is_empty():
		_corps.add_child(Style.label("Personne. Installe un mâle et une femelle de la même espèce.", 17, Style.DOUX))
	for a: Animal in ici:
		_bete(a, "Reprendre", "suivre")
	var autres := _pres(45.0).filter(func(a): return a.ordre != "elevage" and a.soin == "")
	if not autres.is_empty():
		_section("Tes autres animaux, tout près")
	for a: Animal in autres:
		_bete(a, "Installer", "elevage")


func _bete(a: Animal, geste: String, ordre: String) -> void:
	var l := _ligne(null, "%s   %s %s" % [a.nom, a.def["nom"].to_lower(), "mâle" if a.sexe == "m" else "femelle"])
	var c := a.croissance()
	if c < 1.0:
		l[1].add_child(Style.label("Petit : adulte dans %d h" % ceili((1.0 - c) * Elevage.CROISSANCE), 15, Style.ACCENT))
		var b := ProgressBar.new()
		b.show_percentage = false
		b.custom_minimum_size = Vector2(200, 8)
		b.max_value = 1.0
		b.step = 0.001
		b.value = c
		l[1].add_child(b)
	elif a.ordre == "elevage":
		l[1].add_child(Style.label("Nourri" if a.repu > monde.elevage.heure() else "A faim", 15, Style.VERT if a.repu > monde.elevage.heure() else Style.ROUGE))
	var eid := a.eid
	l[0].add_child(Style.bouton(geste, func(): monde.actions.ordonner.rpc_id(1, eid, ordre), 17))


func _section(titre: String) -> void:
	_corps.add_child(Style.label(titre, 20, Style.ACCENT, true))


func _ligne(icone: Texture2D, titre: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 6, 8))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	if icone:
		h.add_child(Style.image(icone, 46))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.add_child(Style.label(titre, 19))
	h.add_child(v)
	_corps.add_child(p)
	return [h, v]


func _recette(o: String) -> void:
	var r: Dictionary = DB.RECETTES[o]
	var f := monde.local.fiche
	var l := _ligne(DB.icone(o), DB.nom_objet(o) + ("  x%d" % r["nb"] if r.get("nb", 1) > 1 else ""))
	var cout := HBoxContainer.new()
	cout.add_theme_constant_override("separation", 14)
	l[1].add_child(cout)
	var max_ := 50
	for c: String in r["cout"]:
		var ai: int = Inventaire.compter(f["inv"], c) + f.get("stock", {}).get(c, 0)
		max_ = mini(max_, ai / int(r["cout"][c]))
		cout.add_child(Style.label("%s %d / %d" % [DB.nom_objet(c), ai, r["cout"][c]], 15, Style.VERT if ai >= r["cout"][c] else Style.ROUGE))
	var b := Style.bouton(VERBES.get(o, "Fabriquer"), func(): monde.actions.fabriquer.rpc_id(1, o, 1))
	b.disabled = max_ < 1
	l[0].add_child(b)
	if max_ > 1 and DB.OBJETS[o]["pile"] * r.get("nb", 1) > 1 or (max_ > 1 and o == "eau_propre"):
		l[0].add_child(Style.bouton("Tout (%d)" % max_, func(): monde.actions.fabriquer.rpc_id(1, o, max_)))


## Boire et manger sur place ce qu'on a dans son sac.
func _consommer() -> void:
	var inv: Array = monde.local.fiche["inv"]
	var vus := {}
	for i in inv.size():
		if inv[i] == null or vus.has(inv[i]["id"]):
			continue
		var id: String = inv[i]["id"]
		var o: Dictionary = DB.OBJETS[id]
		if o["type"] != "conso" or not (o.has("faim") or o.has("soif")):
			continue
		if vus.is_empty():
			_section("Dans ton sac")
		vus[id] = true
		var l := _ligne(DB.icone(id), DB.nom_objet(id))
		var infos := []
		if o.has("gorgees"):
			infos.append("encore %d fois" % Inventaire.gorgees(inv[i]))
		else:
			infos.append("x%d" % Inventaire.compter(inv, id))
		for k: Array in [["faim", "faim"], ["soif", "soif"], ["chaleur", "chaleur"], ["pv", "vie"], ["infection", "infection"]]:
			if o.has(k[0]):
				infos.append("%s %+d" % [k[1], o[k[0]]])
		l[1].add_child(Style.label(",  ".join(infos), 15, Style.DOUX))
		l[0].add_child(Style.bouton("Boire" if o.has("gorgees") else "Manger", func(): monde.actions.utiliser.rpc_id(1, i)))


func _flamme(allume: bool) -> void:
	if not _id is int:
		return
	_action("Le feu brûle" if allume else "Le feu est éteint", "Éteint, il ne chauffe plus et n'éclaire plus." if allume else "Rallume-le pour t'en servir.", "Éteindre" if allume else "Allumer", true,
		func(): monde.actions.basculer_flamme.rpc_id(1, _id))


func _action(titre: String, detail: String, bouton: String, possible: bool, faire: Callable) -> void:
	var l := _ligne(null, titre)
	l[1].add_child(Style.label(detail, 15, Style.DOUX))
	var b := Style.bouton(bouton, faire)
	b.disabled = not possible
	l[0].add_child(b)
