class_name PanneauOrdres
extends PanelContainer
## Ordres à un seul des nôtres : animal, blob, recrue ou habitant de notre ville.
## S'ouvre avec la touche « utiliser » devant lui ou en le visant (voir Joueur._actions), ou depuis le cadre de l'animal.

const LARGEUR := 620.0
const HAUTEUR := 520.0         # au-delà, la liste des ordres défile

var monde: Monde
var qui: Entite
var _infos := {}             # fiche d'un habitant, envoyée par l'hôte
var _titre: Label
var _renommer: Button
var _nom: LineEdit
var _defile: ScrollContainer
var _pret := 0              # images à attendre avant de se montrer : le temps que tout prenne sa place
var _sous_titre: Label
var _vie: ProgressBar
var _xp: ProgressBar
var _chiffres: Label
var _corps: VBoxContainer
var _hash := 0
var _t := 0.0


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	_titre = Style.label("", 28, Style.ACCENT, true)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_titre)
	_nom = LineEdit.new()
	_nom.max_length = 16
	_nom.placeholder_text = "Son nouveau nom"
	_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nom.add_theme_font_size_override("font_size", 22)
	_nom.visible = false
	_nom.text_submitted.connect(func(_x): _nommer())
	_nom.focus_exited.connect(_nommer)
	h.add_child(_nom)
	_renommer = Style.bouton("Renommer", _saisir, 16)
	h.add_child(_renommer)
	h.add_child(Style.bouton("Fermer", fermer, 16))
	_sous_titre = _texte("", Style.DOUX)
	v.add_child(_sous_titre)
	_vie = _barre(v, Style.VERT, 14)
	_xp = _barre(v, Color(0.62, 0.55, 0.90), 6)
	_chiffres = _texte("", Style.TEXTE)
	v.add_child(_chiffres)
	_corps = VBoxContainer.new()
	_corps.add_theme_constant_override("separation", 8)
	_corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defile = ScrollContainer.new()
	_defile.custom_minimum_size.x = LARGEUR
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defile.add_child(_corps)
	v.add_child(_defile)


func _texte(t: String, c: Color) -> Label:
	var l := Style.label(t, 16, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = LARGEUR - 14.0
	return l


func _barre(parent: Control, c: Color, h: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = h
	b.step = 0.01
	b.add_theme_stylebox_override("fill", Style.plein(c))
	parent.add_child(b)
	return b


func ouvrir(e: Entite, infos := {}) -> void:
	if not is_instance_valid(e):
		return
	qui = e
	_infos = infos
	_hash = 0
	_nom.visible = false
	_defile.scroll_vertical = 0
	_pret = 3
	modulate.a = 0.0
	visible = true
	if e is Blob:
		monde.actions.ville_du_blob.rpc_id(1, e.eid)
	_maj()


## La ville où ce blob peut travailler, envoyée par l'hôte.
func recevoir_ville(eid: int, d: Dictionary) -> void:
	if visible and is_instance_valid(qui) and qui.eid == eid:
		_infos = d
		_maj()


func fermer() -> void:
	visible = false
	qui = null
	_nom.visible = false


## Vrai pendant qu'on tape un nom : les touches ne sont plus des raccourcis.
func en_saisie() -> bool:
	return visible and _nom.has_focus()


func _saisir() -> void:
	_nom.text = qui.nom
	_nom.visible = true
	_titre.visible = false
	_renommer.visible = false
	_nom.grab_focus()
	_nom.select_all()


func _nommer() -> void:
	if not _nom.visible:
		return
	_nom.visible = false
	var n := _nom.text.strip_edges()
	if qui is Animal and n != "" and n != qui.nom:
		monde.elevage.renommer.rpc_id(1, qui.eid, n)


func _placer() -> void:
	_defile.custom_minimum_size.y = minf(_corps.get_combined_minimum_size().y, HAUTEUR)
	Style.centrer(self)
	if _pret > 0:
		_pret -= 1
		if _pret == 0:
			modulate.a = 1.0


func _process(delta: float) -> void:
	if visible:
		_placer()
	_t -= delta
	if visible and _t <= 0.0:
		_t = 0.2
		_maj()


func _maj() -> void:
	if not is_instance_valid(qui) or (qui.mort and not qui is Animal) or monde.local.mort or (not qui is Citoyen and qui.get("maitre") != monde.local.ident):
		fermer()
		return
	_vie.visible = not qui is Blob
	_vie.max_value = qui.pv_max
	_vie.value = qui.pv
	_titre.visible = not _nom.visible
	_renommer.visible = qui is Animal and not _nom.visible
	_xp.visible = qui is Animal
	_chiffres.visible = qui is Animal
	# Les boutons ne sont refaits que si quelque chose change : un clic n'est jamais perdu
	var h := hash(_etat())
	var refaire := h != _hash
	_hash = h
	if refaire:
		Style.vider(_corps)
	if qui is Animal:
		_animal(qui, refaire)
	elif qui is Blob:
		_blob(qui, refaire)
	elif qui is Survivant:
		_recrue(qui, refaire)
	elif qui is Citoyen:
		_habitant(refaire)


func _etat() -> Array:
	var e := [qui.eid, qui.get("ordre"), _infos.hash()]
	if qui is Animal:
		e.append_array([qui.attitude, qui.compagnon, qui.soin, qui.adulte(), _soins(qui)])
	elif qui is Blob:
		e.append_array([qui.cite, qui.tache, qui.global_position.distance_to(monde.local.global_position) < 8.0])
	return e


# ============================================================ Animal

func _animal(a: Animal, refaire: bool) -> void:
	_titre.text = "%s   niveau %d" % [a.nom, a.niveau]
	_sous_titre.text = "%s %s.  %s" % [a.def["nom"], "mâle" if a.sexe == "m" else "femelle", CadreAnimal.etat_court(a, monde)]
	_xp.max_value = a.xp_requis()
	_xp.value = a.xp
	_chiffres.text = "Vie %d     Morsure %d     Vitesse %s m/s     Armure %d %%\nVictoires : %d     Expérience : %d / %d" % [roundi(a.pv_max), roundi(a.degats()), str(snappedf(a.allure(), 0.1)).replace(".", ","), roundi(a.armure() * 100.0), a.victoires, a.xp, a.xp_requis()]
	if not refaire:
		return
	if a.soin != "":
		_corps.add_child(_texte("Il ne peut pas t'obéir pour l'instant. Couche-le une minute dans un lit, ou porte-le à l'infirmerie d'une ville ou à Nour, au village." if a.soin == "inconscient" else "Il se réveillera dans quelques instants." if a.soin == "alite" else "Laisse-le se reposer. Dormir fait passer le temps.", Style.TEXTE))
		return
	if a.compagnon and a.adulte():
		var att := Style.bouton("Attaquer l'ennemi le plus proche", func():
			monde.actions.attaquer_proche.rpc_id(1)
			fermer(), 18)
		_corps.add_child(att)
	var choix := {"suivre": ["Me suivre", "Il t'accompagne et te défend. Un seul à la fois : l'actuel rejoint la base."], "rester": ["Attendre ici", "Il garde cet endroit."], "base": ["Aller à la base", "Il garde ta base."],
		"travailler": ["Récolter ici", "Il ramasse autour de toi et remplit le coffre."], "elevage": ["Vivre à l'enclos", "Il lui faut un élevage ou une mangeoire tout proche : production et petits."]}
	_groupe("Ordres", choix, a.ordre, func(o: String):
		monde.actions.ordonner.rpc_id(1, a.eid, o)
		fermer())
	_groupe("Attitude", DB.ATTITUDES, a.attitude, func(o: String): monde.actions.changer_attitude.rpc_id(1, a.eid, o))
	var soins := _soins(a)
	_corps.add_child(Style.label("Soins", 18, Style.TEXTE, true))
	if soins.is_empty():
		_corps.add_child(_texte("Rien à lui donner : approche-toi avec un bandage ou de quoi le nourrir (%s)." % ", ".join(DB.REGIMES[a.def["regime"]].map(func(o): return DB.nom_objet(o).to_lower())), Style.DOUX))
		return
	var f := HFlowContainer.new()
	_corps.add_child(f)
	for o: String in soins:
		var quoi := monde.elevage.usage(a, o)
		var b := Style.bouton("%s : %s (%d)" % [quoi, DB.nom_objet(o).to_lower(), soins[o]], func(): monde.elevage.demander_soin.rpc_id(1, a.eid, o), 16)
		b.tooltip_text = "Rend la moitié de sa vie" if quoi == "Soigner" else "Le ventre plein, sa vie remonte trois fois plus vite"
		f.add_child(b)


## Ce qui lui serait utile dans le sac : objet -> quantité. Vide s'il est trop loin.
func _soins(a: Animal) -> Dictionary:
	var r := {}
	if a.global_position.distance_to(monde.local.global_position) < 7.0:
		for o: String in ["bandage"] + DB.REGIMES[a.def["regime"]]:
			var n := Inventaire.compter(monde.local.fiche["inv"], o)
			if n > 0 and monde.elevage.usage(a, o) != "":
				r[o] = n
	return r


# ============================================================ Blob, recrue, habitant

func _blob(b: Blob, refaire: bool) -> void:
	_titre.text = "%s   niveau %d" % [b.nom, b.niveau]
	_sous_titre.text = "Doué pour : %s." % DB.METIERS[b.don]["nom"].to_lower()
	if b.cite != "" and monde.villes.has(b.cite):
		_sous_titre.text += "  Employé à %s." % monde.villes[b.cite].plan.nom
	if not refaire:
		return
	var donner := func(o: String):
		monde.actions.ordonner_blob.rpc_id(1, b.eid, o)
		fermer()
	_groupe("Ordres", {"suivre": ["Me suivre", "Il te suit et porte tes affaires."], "rester": ["Attendre ici", ""]}, b.ordre, donner)
	var metiers := {}
	for m: String in DB.METIERS:
		metiers[m] = [DB.METIERS[m]["nom"], "Il " + DB.METIERS[m]["desc"]]
	_groupe("Travailler ici", metiers, b.ordre, donner)
	if not _infos.is_empty():
		var en_ville := {}
		for m: String in _infos["possibles"]:
			en_ville[m] = [_metier(m), ""]
		_groupe("Travailler pour %s" % _infos["nom"], en_ville, b.tache if b.cite == _infos["ville"] else "", func(m: String):
			monde.actions.ordonner_blob.rpc_id(1, b.eid, "cite:%s:%s" % [_infos["ville"], m])
			fermer())
	var f := HFlowContainer.new()
	_corps.add_child(f)
	if b.global_position.distance_to(monde.local.global_position) < 8.0:
		f.add_child(Style.bouton("Ouvrir son baluchon", func():
			fermer()
			monde.actions.baluchon.rpc_id(1, b.eid), 16))
	if b.ordre == "blober" and b.global_position.distance_to(monde.local.global_position) < 6.0:
		f.add_child(Style.bouton("Aller blober", func():
			fermer()
			monde.actions.interagir.rpc_id(1, "blob", b.eid), 16))
	f.add_child(Style.bouton("Tous mes blobs", func(): monde.interface.ouvrir_menu("Blobs"), 16))


func _recrue(s: Survivant, refaire: bool) -> void:
	_titre.text = s.nom
	_sous_titre.text = "T'accompagne. Dans une ville à toi, tu pourras lui confier un métier."
	if refaire:
		_groupe("Ordres", {"suivre": ["Me suivre", ""], "rester": ["Attendre ici", ""], "ville": ["Rejoindre ma ville", "S'installe dans ta ville la plus proche."]}, s.ordre, func(o: String):
			monde.recrues.ordonner.rpc_id(1, s.eid, o)
			fermer())
		_congedier(func(): monde.recrues.ordonner.rpc_id(1, s.eid, "partir"))


func _habitant(refaire: bool) -> void:
	_titre.text = qui.nom
	_sous_titre.text = "%s à %s.  Aime : %s.  Déteste : %s." % [_infos["titre"].left(1).to_upper() + _infos["titre"].substr(1), monde.villes[_infos["ville"]].plan.nom, Societe.METIERS[_infos["aime"]][0], Societe.METIERS[_infos["deteste"]][0]]
	if not refaire:
		return
	var taches := {"": ["Libre de choisir", "Il fait ce dont la ville a besoin."]}
	for m: String in _infos["possibles"]:
		taches[m] = [_metier(m), "Le métier qu'il préfère : il y travaille mieux." if m == _infos["aime"] else ("Il déteste ça : il traînera les pieds." if m == _infos["deteste"] else "")]
	_groupe("Métier", taches, _infos["tache"], func(m: String):
		monde.villes[_infos["ville"]].mairie.confier_tache.rpc_id(1, _infos["id"], m)
		fermer())
	if not _infos["manque"].is_empty():
		_corps.add_child(_texte("Pour d'autres métiers, bâtis : %s." % ", ".join(_infos["manque"].map(func(x): return x[1])), Style.DOUX))
	if not _infos["lit"]:
		_corps.add_child(_texte("Cette personne dort dehors : il manque des lits. Bâtis une maison ou un dortoir.", Style.ROUGE))
	var eid := qui.eid
	_corps.add_child(Style.bouton("Acheter et vendre" if _infos["marche"] else ("Diriger la ville" if qui.metier == "maire" else "Discuter"), func():
		fermer()
		monde.actions.interagir.rpc_id(1, "discuter", eid), 16))
	_congedier(func(): monde.villes[_infos["ville"]].mairie.laisser_partir.rpc_id(1, _infos["id"]))


static func _metier(m: String) -> String:
	var n: String = Societe.METIERS[m][0]
	return n.left(1).to_upper() + n.substr(1)


## « Va-t'en » : un second clic confirme.
func _congedier(action: Callable) -> void:
	var b := Style.bouton("Va-t'en", func(): pass, 16)
	b.tooltip_text = "Il quitte ton groupe ou ta ville pour de bon."
	b.pressed.connect(func():
		if b.has_meta("sur"):
			action.call()
			fermer()
		else:
			b.set_meta("sur", true)
			b.text = "Sûr ? Clique encore pour qu'il s'en aille")
	_corps.add_child(b)


## Une rangée de boutons : clé -> [nom, explication].
func _groupe(titre: String, choix: Dictionary, actuel: String, action: Callable) -> void:
	_corps.add_child(Style.label(titre, 18, Style.TEXTE, true))
	var f := HFlowContainer.new()
	_corps.add_child(f)
	for o: String in choix:
		var b := Style.bouton(choix[o][0], func(): action.call(o), 16)
		b.toggle_mode = true
		b.set_pressed_no_signal(o == actuel)
		b.tooltip_text = choix[o][1]
		f.add_child(b)
