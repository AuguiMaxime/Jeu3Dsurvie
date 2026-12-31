class_name PanneauConstruction
extends PanelContainer
## Le panneau d'actions d'une construction : tout ce qu'on peut y faire, sur place.

## Recettes montrées devant le feu, par usage. Les autres stations listent toutes les leurs.
const FEU := [["Eau", ["eau_propre"]], ["Nourriture", ["viande_cuite", "pain", "soupe"]], ["Remèdes", ["antidote"]]]
const COUTURE := [["Tissu, le plus chaud", ["bonnet", "veste_matelassee", "mitaines", "pantalon_matelasse", "bottes_fourrees"]],
	["Cuir", ["casque_cuir", "veste_cuir", "gants_cuir", "jambieres_cuir", "bottes_cuir"]],
	["Ferraille, la plus solide", ["casque_fer", "armure", "gantelets_fer", "jambieres_fer", "bottes_fer"]]]
const VERBES := {"eau_propre": "Faire bouillir", "viande_cuite": "Cuire", "soupe": "Cuisiner", "pain": "Cuire", "antidote": "Préparer", "lingot_fer": "Fondre"}

const HAUTEUR := 520.0

var monde: Monde
var _large: VBoxContainer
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
var _colonne: VBoxContainer    # onglets de l'établi
var _onglets := {}             # catégorie -> bouton
var _onglet := "Corps à corps" # gardé d'une ouverture à l'autre
var _faisables: Button
var _ordre := []               # recettes de la station, les faisables d'abord


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	theme = Style.theme()
	visible = false
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	_large = v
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
	_defile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var milieu := HBoxContainer.new()
	milieu.add_theme_constant_override("separation", 16)
	v.add_child(milieu)
	_colonne = VBoxContainer.new()
	milieu.add_child(_colonne)
	for c: String in DB.CATEGORIES_CRAFT:
		if DB.RECETTES.keys().any(func(o): return DB.RECETTES[o]["cat"] == c and _a_l_etabli(o)):
			_onglets[c] = Style.onglet(c, DB.icone_categorie(c), _choisir_onglet.bind(c))
			_colonne.add_child(_onglets[c])
	var vide := Control.new()
	vide.custom_minimum_size.y = 10
	_colonne.add_child(vide)
	_faisables = Style.bouton("Seulement le faisable", func(): _choisir_onglet(_onglet), 16)
	_faisables.toggle_mode = true
	_colonne.add_child(_faisables)
	milieu.add_child(_defile)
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
	_colonne.visible = _type == "etabli"
	_large.custom_minimum_size.x = 980 if _type == "etabli" else 720
	_ranger()
	visible = true
	maj()


## À l'établi, on fait aussi tout ce qui se fait à la main : tout est au même endroit.
static func _a_l_etabli(o: String) -> bool:
	return DB.RECETTES[o].get("station", "") in ["", "etabli"]


## Les recettes à montrer, celles qu'on peut payer en premier.
func _ranger() -> void:
	var f := monde.local.fiche
	_ordre = DB.RECETTES.keys().filter(func(o): return _a_l_etabli(o) and DB.RECETTES[o]["cat"] == _onglet if _type == "etabli" else DB.RECETTES[o].get("station", "") == _type)
	var faisables := _ordre.filter(func(o): return Actions.payable(f, DB.RECETTES[o]["cout"]))
	_ordre = faisables + _ordre.filter(func(o): return not o in faisables)
	_defile.scroll_vertical = 0


func _choisir_onglet(c: String) -> void:
	_onglet = c
	_ranger()
	_hash = 0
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
	if _id is int and not monde.structures.pieces.has(_id):      # détruite pendant qu'on la regardait
		return
	var f := monde.local.fiche
	var allume: bool = not _id is int or Structures.allume(monde.structures.pieces[_id])
	var piece: Dictionary = monde.structures.pieces.get(_id, {}) if _id is int else {}
	var sol := Cultures.etat(piece) if _type in ["potager", "recuperateur"] else []
	var h := hash([_id, allume, sol, _troupeau_vu(), _garage_vu(), _captifs_vus(), monde.ciel.nuit(), f["inv"], f.get("stock", {}), f.get("stations", []), ChoixRarete.vu(f)])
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
		"four":
			for o: String in _ordre:
				_recette(o)
		"etabli":
			_etabli()
		"couture":
			for s: Array in COUTURE:
				_section(s[0])
				for o: String in s[1]:
					_recette(o)
		"potager":
			_potager(piece["culture"])
		"recuperateur":
			_recuperateur(piece)
		"elevage":
			_elevage()
		"garage":
			_garage()
		"poteau", "cellule":
			_captifs()
		"lit":
			var nuit := monde.ciel.nuit()
			_action("Dormir jusqu'au matin", "Rend de la vie, à toi et à tes animaux. La faim et la soif baissent un peu." if nuit else "Tu pourras dormir quand il fera nuit.", "Dormir", nuit, func():
				fermer()
				monde.actions.interagir.rpc_id(1, "lit", _id))
	_defile.visible = _corps.get_child_count() > 0
	_defile.custom_minimum_size.y = minf(_corps.get_combined_minimum_size().y, HAUTEUR) if _type != "etabli" else HAUTEUR
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_defile.set_deferred("scroll_vertical", haut)


func _etabli() -> void:
	var f := monde.local.fiche
	for c: String in _onglets:
		_onglets[c].set_pressed_no_signal(c == _onglet)
		Style.compter(_onglets[c], DB.RECETTES.keys().filter(func(o): return DB.RECETTES[o]["cat"] == c and _a_l_etabli(o) and Actions.payable(f, DB.RECETTES[o]["cout"])).size())
	var vus := _ordre.filter(func(o): return not _faisables.button_pressed or Actions.payable(f, DB.RECETTES[o]["cout"]))
	for o: String in vus:
		_recette(o, true)
	if vus.is_empty():
		_corps.add_child(Style.label("Il te manque des ressources pour tout ce qui est ici.", 17, Style.DOUX))


# --- Élevage ---

func _pres(rayon: float) -> Array:
	var p: Vector3 = monde.structures.pieces[_id]["t"].origin
	return monde.entites.de_genre("animal").filter(func(a): return a.maitre == monde.local.ident and a.porteur == 0 and a.global_position.distance_to(p) < rayon)


func _troupeau_vu() -> Array:
	if _type != "elevage":
		return []
	var h := monde.elevage.heure()
	return [int(h * 4.0), monde.structures.pieces[_id].get("contenu", [])] + _pres(45.0).map(func(a): return [a.eid, a.nom, a.ordre, a.soin, a.gestation, a.repu > h])


## Ce qu'il y a à manger. Seul l'hôte connaît le contenu des mangeoires.
func _auge() -> String:
	var aide := "Ils se servent seuls. Viande pour les carnivores, plantes et récoltes pour les herbivores ; ours, sangliers et renards mangent de tout."
	if not monde.multiplayer.is_server():
		return aide
	var l := []
	for o: String in DB.nourritures():
		var n := Inventaire.compter(monde.structures.pieces[_id]["contenu"], o)
		if n > 0:
			l.append("%d %s" % [n, DB.nom_objet(o).to_lower()])
	return ("Vide.  " if l.is_empty() else "Dedans : %s.\n" % ", ".join(l)) + aide


func _elevage() -> void:
	var ici := _pres(Elevage.RAYON).filter(func(a): return a.ordre == "elevage")
	var id: int = _id
	_action("Mangeoire", _auge(), "Remplir", true, func():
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
		l[1].add_child(Style.label("Nourri" if a.repu > monde.elevage.heure() else "A faim : il mange %s" % ", ".join(DB.REGIMES[a.def["regime"]].map(func(o): return DB.nom_objet(o).to_lower())), 15, Style.VERT if a.repu > monde.elevage.heure() else Style.ROUGE))
	var eid := a.eid
	l[0].add_child(Style.bouton(geste, func(): monde.actions.ordonner.rpc_id(1, eid, ordre), 17))


# --- Garage ---

func _garage_vu() -> Array:
	return monde.garage.a_l_atelier(_id).map(func(v): return [v.eid, int(v.pv), int(v.carburant), v.peinture()]) if _type == "garage" else []


func _garage() -> void:
	var sid: int = _id
	var vs := monde.garage.a_l_atelier(sid)
	_section("Réparer et repeindre")
	if vs.is_empty():
		_corps.add_child(Style.label("Aucun véhicule. Gare-le dans le garage ou juste devant.", 17, Style.DOUX))
	for v: Vehicule in vs:
		var eid := v.eid
		var l := _ligne(DB.icone("v_" + v.type), v.nom)
		var etat := "Hors service" if v.pv <= 0.0 else "État : %d %%" % ceili(v.pv / v.pv_max * 100.0)
		if v.def["reservoir"] > 0.0:
			etat += "    Essence : %d / %d L" % [roundi(v.carburant), v.def["reservoir"]]
		l[1].add_child(Style.label(etat, 15, Style.VERT if v.pv > v.pv_max * 0.5 else Style.ROUGE))
		var cout := Garage.cout_reparation(v)
		var possible := not cout.is_empty()
		if possible:
			possible = _prix(l[1], cout) > 0
		var pots := HFlowContainer.new()
		pots.add_theme_constant_override("h_separation", 6)
		l[1].add_child(pots)
		for k in DB.PEINTURES.size():
			pots.add_child(_pot(DB.PEINTURES[k][0], DB.PEINTURES[k][1], v.peinture().is_equal_approx(DB.PEINTURES[k][1]), func(): monde.garage.peindre.rpc_id(1, sid, eid, k)))
		var b := Style.bouton("Réparer" if not cout.is_empty() else "En parfait état", func(): monde.garage.reparer_au_garage.rpc_id(1, sid, eid))
		b.disabled = not possible
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l[0].add_child(b)
	_section("Construire un véhicule")
	for type: String in DB.COUT_VEHICULES:
		var l := _ligne(DB.icone("v_" + type), DB.VEHICULES[type]["nom"])
		var b := Style.bouton("Construire", func(): monde.garage.construire_vehicule.rpc_id(1, sid, type))
		b.disabled = _prix(l[1], DB.COUT_VEHICULES[type]) < 1
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l[0].add_child(b)


# --- Poteau et cellule ---

func _captifs_vus() -> Array:
	if not _type in Captifs.PLACES:
		return []
	return [monde.local.fiche["argent"], int(monde.elevage.heure() * 4.0)] + monde.captifs.occupants(_id).map(func(e): return [e.eid, e.captivite.duplicate() if e is Survivant else {}])


func _captifs() -> void:
	var ici := monde.captifs.occupants(_id)
	_section("Occupants : %d / %d" % [ici.size(), Captifs.PLACES[_type].size()])
	if ici.is_empty():
		_corps.add_child(Style.label("Personne. Assomme quelqu'un par derrière, accroupi, puis maintiens {interagir} pour l'emporter et amène-le ici.".replace("{interagir}", Commandes.texte("{interagir}")), 17, Style.DOUX))
	for e: Entite in ici:
		var l := _ligne(null, e.nom)
		var boutons := HFlowContainer.new()
		if e is Survivant and not e.captivite.is_empty():
			_prisonnier(e, l[1], boutons)
		else:
			l[1].add_child(Style.label("Ses grognements attirent les zombies." if _type == "poteau" else "Il te suit des yeux.", 15, Style.DOUX))
		l[1].add_child(boutons)
		_ordre_captif(boutons, e.eid, "Emporter", "porter")
		_ordre_captif(boutons, e.eid, "Relâcher", "relacher")


func _ordre_captif(ou: Container, eid: int, texte: String, quoi: String, possible := true) -> void:
	var b := Style.bouton(texte, func():
		monde.captifs.agir.rpc_id(1, eid, quoi)
		if quoi == "porter":
			fermer(), 16)
	b.disabled = not possible
	ou.add_child(b)


func _prisonnier(s: Survivant, ou: VBoxContainer, boutons: Container) -> void:
	var c := s.captivite
	var h := monde.elevage.heure()
	var cede: bool = c["volonte"] <= 0.0
	var f: String = s.fiche.get("origine", "")
	ou.add_child(Style.label(Factions.FACTIONS[f]["nom"] if Factions.FACTIONS.has(f) else "Pillard", 15, Style.DOUX))
	ou.add_child(Style.label("A craqué : prêt%s à rejoindre ton équipe" % Captifs._e(s) if cede else "Volonté : %d %%    %s" % [ceili(c["volonte"]), "Nourri, cède plus vite" if c["repas"] > h else "A faim"], 15, Style.VERT if cede else Style.TEXTE))
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(200, 8)
	b.max_value = 100.0
	b.value = c["volonte"]
	ou.add_child(b)
	if c["rancon"] > 0.0:
		ou.add_child(Style.label("Rançon demandée, réponse dans %d h" % maxi(ceili(c["rancon"] - h), 1), 15, Style.ACCENT))
	if cede:
		_ordre_captif(boutons, s.eid, "Recruter", "recruter")
	else:
		_ordre_captif(boutons, s.eid, "Nourrir", "nourrir", c["repas"] <= h)
		_ordre_captif(boutons, s.eid, "Soudoyer (%d %s)" % [Captifs.CADEAU, DB.MONNAIE] if c["cadeau"] <= h else "Soudoyer dans %d h" % ceili(c["cadeau"] - h), "soudoyer", c["cadeau"] <= h and monde.local.fiche["argent"] >= Captifs.CADEAU)
	_ordre_captif(boutons, s.eid, "Rançon (%d %s)" % [c["prix"], DB.MONNAIE] if c["refus"] <= h else "Rançon refusée, attends %d h" % ceili(c["refus"] - h), "rancon", c["refus"] <= h and c["rancon"] <= 0.0)


func _pot(nom: String, c: Color, choisi: bool, faire: Callable) -> Button:
	var b := Style.bouton("", faire)
	b.custom_minimum_size = Vector2(28, 28)
	b.tooltip_text = nom
	var vue := c.lightened(0.1)
	for e: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, Style.boite(vue.lightened(0.15) if e == "hover" else vue, 5, 0, Style.ACCENT if choisi or e == "hover" else Color(1, 1, 1, 0.25)))
	return b


## Ce que ça coûte et ce qu'on a. Renvoie combien de fois on peut payer.
func _prix(ou: VBoxContainer, cout: Dictionary) -> int:
	var f := monde.local.fiche
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 14)
	ou.add_child(ligne)
	var fois := 50
	for c: String in cout:
		var ai: int = Inventaire.compter(f["inv"], c) + f.get("stock", {}).get(c, 0)
		fois = mini(fois, ai / int(cout[c]))
		ligne.add_child(Style.label("%s %d / %d" % [DB.nom_objet(c), ai, cout[c]], 15, Style.VERT if ai >= cout[c] else Style.ROUGE))
	return fois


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


func _recette(o: String, decrire := false) -> void:
	var r: Dictionary = DB.RECETTES[o]
	var l := _ligne(DB.icone(o), DB.nom_objet(o) + ("  x%d" % r["nb"] if r.get("nb", 1) > 1 else ""))
	if decrire:
		var d := Style.label(Commandes.texte(DB.OBJETS[o]["desc"]), 14, Style.DOUX)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l[1].add_child(d)
	var f := monde.local.fiche
	var rang := ChoixRarete.actuel(f, o)
	if Rarete.concerne(o):
		l[1].add_child(ChoixRarete.new(f, o, maj))
		if rang > 0:
			l[1].add_child(Style.label(Rarete.bienfait(o, rang), 14, Rarete.COULEURS[rang].lightened(0.3)))
	var max_ := _prix(l[1], Rarete.cout(o, rang))
	var b := Style.bouton(VERBES.get(o, "Fabriquer"), func(): monde.actions.fabriquer.rpc_id(1, o, 1, rang))
	b.disabled = max_ < 1
	l[0].add_child(b)
	if max_ > 1 and DB.OBJETS[o]["pile"] * r.get("nb", 1) > 1 or (max_ > 1 and o == "eau_propre"):
		l[0].add_child(Style.bouton("Tout (%d)" % max_, func(): monde.actions.fabriquer.rpc_id(1, o, max_)))


func _potager(c: Dictionary) -> void:
	var cultures := monde.cultures
	var humide := "Terre humide à %d %%" % ceili(c["eau"]) if c["eau"] > 0.0 else "La terre est sèche"
	_action(humide, "La pluie l'arrose. Sinon, l'eau vient d'un récupérateur à moins de %d m ou de tes gourdes, même sale." % Cultures.PORTEE_EAU, "Arroser", true, func(): cultures.arroser.rpc_id(1, _id, false))
	if cultures._autour(monde.structures.pieces[_id]["t"].origin, "potager").size() > 1:
		_action("Tous les potagers autour", "Jusqu'à %d m." % Cultures.PORTEE_EAU, "Tout arroser", true, func(): cultures.arroser.rpc_id(1, _id, true))
	if c["plante"] != "":
		var def: Dictionary = DB.CULTURES[c["plante"]]
		var p := monde.structures.pieces[_id]["t"].origin as Vector3
		var froid := monde.gen.milieux(p.x, p.z).x > 0.5
		if c["pousse"] >= 1.0:
			_action(def["nom"], "C'est mûr.", "Récolter", true, func(): cultures.recolter.rpc_id(1, _id))
		else:
			var l := _ligne(DB.icone(def["rend"].keys()[0]), "%s : %d %%" % [def["nom"], floori(c["pousse"] * 100.0)])
			var reste := ceili((1.0 - c["pousse"]) * def["heures"] / (Cultures.FROID if froid else 1.0))
			l[1].add_child(Style.label("Récolte dans environ %d h de jeu%s" % [reste, " (le froid ralentit la pousse)" if froid else ""] if c["eau"] > 0.0 else "Sans eau, ça ne pousse plus. Rien n'est perdu : arrose.", 15, Style.DOUX if c["eau"] > 0.0 else Style.ROUGE))
		return
	_section("Semer")
	var f := monde.local.fiche
	for k: String in DB.CULTURES:
		var def: Dictionary = DB.CULTURES[k]
		var g: String = def["graine"]
		var ai: int = Inventaire.compter(f["inv"], g) + f.get("stock", {}).get(g, 0)
		var l := _ligne(DB.icone(def["rend"].keys()[0]), def["nom"])
		l[1].add_child(Style.label("%s : %d    Mûr en %d h de jeu" % [DB.nom_objet(g), ai, def["heures"]], 15, Style.VERT if ai > 0 else Style.ROUGE))
		var b := Style.bouton("Semer", func(): cultures.semer.rpc_id(1, _id, k))
		b.disabled = ai < 1
		l[0].add_child(b)


func _recuperateur(s: Dictionary) -> void:
	var cultures := monde.cultures
	var gourde: int = DB.OBJETS["eau_propre"]["gorgees"]
	var inv: Array = monde.local.fiche["inv"]
	var entamee := inv.any(func(c): return c != null and c["id"] == "eau_propre" and c.has("g"))
	var vides := Inventaire.compter(inv, "gourde_vide")
	var etat := "Il est sous un toit : la pluie ne tombe pas dedans." if cultures.couvert(s["t"].origin) else ("Il pleut, il se remplit." if monde.ciel.pluie_ici(s["t"].origin, monde.gen) > 0.1 else "Il se remplit quand il pleut.")
	_action("Remplir mes gourdes", "Reste de quoi remplir %d gourdes. %s" % [floori(s["eau"] / gourde), etat], "Remplir", (vides > 0 and s["eau"] >= gourde) or (entamee and s["eau"] >= 1.0), func(): cultures.puiser.rpc_id(1, _id))
	_action("Boire", "Eau potable, sans risque d'infection.", "Boire", s["eau"] >= 1.0, func(): cultures.boire.rpc_id(1, _id))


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
	var d := Style.label(detail, 15, Style.DOUX)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l[1].add_child(d)
	var b := Style.bouton(bouton, faire)
	b.disabled = not possible
	l[0].add_child(b)
