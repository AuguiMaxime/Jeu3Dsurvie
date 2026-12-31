extends Control
## Menu d'accueil : jouer seul, héberger, rejoindre.

var _marge: Control
var _contenu: VBoxContainer
var _info: Label


func _ready() -> void:
	theme = Style.theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fond := TextureRect.new()
	fond.texture = load("res://assets/fond_menu.jpg") if ResourceLoader.exists("res://assets/fond_menu.jpg") else null
	fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fond)
	var voile := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.03, 0.04, 0.035, 0.95), Color(0.03, 0.04, 0.035, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	voile.texture = gt
	voile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	voile.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	voile.anchor_right = 0.75
	add_child(voile)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	m.add_theme_constant_override("margin_left", 90)
	m.add_theme_constant_override("margin_top", 90)
	m.add_theme_constant_override("margin_bottom", 60)
	add_child(m)
	_marge = m
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 500
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	v.add_child(Style.label("THE FOREST\nEN MIEUX", 76, Style.TEXTE, true))
	v.add_child(Style.label("Première version jouable", 20, Style.ACCENT))
	var e := Control.new()
	e.custom_minimum_size.y = 20
	v.add_child(e)
	_contenu = VBoxContainer.new()
	_contenu.add_theme_constant_override("separation", 6)
	v.add_child(_contenu)
	_info = Style.label(Reseau.message_menu, 18, Style.ACCENT)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_info)
	Reseau.message_menu = ""
	Reseau.connexion_echouee.connect(func(): _info.text = "Connexion impossible. Vérifie l'adresse et que l'hôte est bien en partie.")
	_accueil()
	if _info.text == "" and not Textes.problemes.is_empty():
		_info.text = "Dialogues : %d à vérifier, voir « A VERIFIER.txt » dans leur dossier." % Textes.problemes.size()


func _bouton(t: String, f: Callable) -> void:
	var b := Style.bouton(t, f, 23)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_contenu.add_child(b)


func _accueil() -> void:
	Style.vider(_contenu)
	var mondes := Monde.mondes()
	if not mondes.is_empty():
		_bouton("Continuer : " + mondes[0], func(): Reseau.jouer_solo(mondes[0], 0))
	_bouton("Jouer seul", func(): _choix_monde(false))
	_bouton("Héberger une partie", func(): _choix_monde(true))
	_bouton("Rejoindre un ami", _rejoindre)
	_bouton("Éditeur de carte", _editeur)
	if Textes.ou() != "":
		_bouton("Modifier les dialogues", _dialogues)
	_bouton("Réglages", _reglages)
	_bouton("Quitter", func(): get_tree().quit())


## Ouvre le dossier où Max écrit ce que disent les personnages (voir Textes).
func _dialogues() -> void:
	OS.shell_open(Textes.ou())
	_info.text = "Le dossier DIALOGUES s'ouvre. Modifie un fichier, enregistre : c'est dans le jeu." if Textes.problemes.is_empty() else "%d chose%s à vérifier dans tes dialogues : ouvre « A VERIFIER.txt »." % [Textes.problemes.size(), "s" if Textes.problemes.size() > 1 else ""]


func _choix_monde(heberge: bool) -> void:
	Style.vider(_contenu)
	_info.text = ""
	_contenu.add_child(Style.label("Héberger" if heberge else "Jouer seul", 32, Style.TEXTE, true))
	if heberge:
		_pseudo()
		_mode()
	_liste_mondes(heberge)
	_contenu.add_child(Style.label("Nouveau monde", 20, Style.DOUX))
	var champ := LineEdit.new()
	champ.text = _nom_libre()
	champ.max_length = 24
	_contenu.add_child(champ)
	var cartes := OptionButton.new()
	cartes.focus_mode = Control.FOCUS_NONE
	var choix: Array[Callable] = []
	var officielle := Retouches.officielle()
	if officielle:
		cartes.add_item("Carte du jeu : " + officielle.nom)
		choix.append(func(): return officielle)
	cartes.add_item("Carte : une nouvelle, au hasard")
	choix.append(func(): return null)
	for c: String in Retouches.cartes():
		cartes.add_item("Carte : " + c)
		choix.append(func(): return Retouches.lire(c))
	_contenu.add_child(cartes)
	_bouton("Créer mon survivant", func():
		var nom := champ.text.strip_edges()
		if nom == "" or nom in Monde.mondes():
			_info.text = "Choisis un nom qui n'existe pas déjà."
			return
		Reseau.carte = choix[maxi(cartes.selected, 0)].call()
		_creer_survivant("Créer ce monde", func(): _lancer(nom, randi_range(1, 2000000000), heberge)))
	_bouton("Retour", _accueil)


## Premier « Monde N » qui n'existe pas encore : après une suppression, compter ne suffit plus.
func _nom_libre() -> String:
	var n := 1
	while "Monde %d" % n in Monde.mondes():
		n += 1
	return "Monde %d" % n


func _liste_mondes(heberge: bool) -> void:
	var mondes := Monde.mondes()
	if mondes.is_empty():
		return
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.custom_minimum_size.y = minf(mondes.size() * 54.0, 270.0)
	_contenu.add_child(defile)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	defile.add_child(v)
	for nom: String in mondes:
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 8)
		v.add_child(ligne)
		var b := Style.bouton("Reprendre : " + nom, func(): _lancer(nom, 0, heberge), 21)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		ligne.add_child(b)
		ligne.add_child(Style.bouton("Supprimer", func(): _confirmer_suppression(nom, heberge), 18))


## Rien ne s'efface au premier clic : cet écran demande une vraie confirmation.
func _confirmer_suppression(nom: String, heberge: bool) -> void:
	Style.vider(_contenu)
	_info.text = ""
	_contenu.add_child(Style.label("Supprimer ce monde ?", 32, Style.TEXTE, true))
	var date := Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(Monde.chemin(nom)) + Time.get_time_zone_from_system()["bias"] * 60)
	var l := Style.label("« %s », joué pour la dernière fois le %02d/%02d/%d à %02d h %02d. Ta base, tes animaux et tes villes de ce monde partent avec lui." % [nom, date["day"], date["month"], date["year"], date["hour"], date["minute"]], 19, Style.DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenu.add_child(l)
	_bouton("Non, le garder", func(): _choix_monde(heberge))
	_bouton("Oui, supprimer « %s »" % nom, func():
		var fait := Monde.supprimer(nom)
		if Monde.mondes().is_empty() and not heberge:
			_accueil()
		else:
			_choix_monde(heberge)
		_info.text = {"corbeille": "« %s » est dans la corbeille de l'ordinateur : tu peux encore l'y récupérer.", "efface": "« %s » est supprimé.", "echec": "Impossible de supprimer « %s »."}[fait] % nom)


func _editeur() -> void:
	Style.vider(_contenu)
	_info.text = ""
	_contenu.add_child(Style.label("Éditeur de carte", 32, Style.TEXTE, true))
	var l := Style.label("Survole le monde, sculpte le relief, peins les sols et les routes, pose des maisons, des véhicules, du loot, des zombies, des humains et des animaux. Le bouton « En faire la carte du jeu » la donne d'office à tes nouveaux mondes.", 18, Style.DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenu.add_child(l)
	_liste_cartes()
	_bouton("Nouvelle carte", func():
		var r := Retouches.new()
		r.generation = 4
		r.graine = randi_range(1, 2000000000)
		var n := 1
		while "Ma carte %d" % n in Retouches.cartes():
			n += 1
		r.nom = "Ma carte %d" % n
		Reseau.editer(r))
	_bouton("Retour", _accueil)


func _liste_cartes() -> void:
	var cartes := Retouches.cartes()
	if cartes.is_empty():
		return
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.custom_minimum_size.y = minf(cartes.size() * 54.0, 270.0)
	_contenu.add_child(defile)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	defile.add_child(v)
	for nom: String in cartes:
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 8)
		v.add_child(ligne)
		var b := Style.bouton("Ouvrir : " + nom, func(): Reseau.editer(Retouches.lire(nom)), 21)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		ligne.add_child(b)
		ligne.add_child(Style.bouton("Supprimer", func(): _supprimer_carte(nom), 18))


func _supprimer_carte(nom: String) -> void:
	Style.vider(_contenu)
	_info.text = ""
	_contenu.add_child(Style.label("Supprimer cette carte ?", 32, Style.TEXTE, true))
	var date := Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(Retouches.chemin(nom)) + Time.get_time_zone_from_system()["bias"] * 60)
	var l := Style.label("« %s », enregistrée le %02d/%02d/%d à %02d h %02d. Ses grottes et sa ville souterraine partent avec elle. Les parties déjà commencées dessus et la carte du jeu ne changent pas." % [nom, date["day"], date["month"], date["year"], date["hour"], date["minute"]], 19, Style.DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenu.add_child(l)
	_bouton("Non, la garder", _editeur)
	_bouton("Oui, supprimer « %s »" % nom, func():
		var fait := Retouches.supprimer(nom)
		_editeur()
		_info.text = {"corbeille": "« %s » est dans la corbeille de l'ordinateur : tu peux encore l'y récupérer.", "efface": "« %s » est supprimée.", "echec": "Impossible de supprimer « %s »."}[fait] % nom)


## Ouvre la création du survivant par-dessus le menu, puis continue avec « suite ».
func _creer_survivant(valider: String, suite: Callable) -> void:
	var c := Creation.new(valider)
	c.valide.connect(suite)
	_marge.visible = false
	c.tree_exited.connect(func(): _marge.visible = true)
	add_child(c)


func _lancer(nom: String, g: int, heberge: bool) -> void:
	if not heberge:
		Reseau.jouer_solo(nom, g)
	elif Reseau.heberger(nom, g) != OK:
		_info.text = "Impossible d'héberger : une partie est peut-être déjà ouverte sur ce PC."


## Coop ou PvP : l'hôte choisit, et peut encore changer dans le menu Échap.
func _mode() -> void:
	var b := Style.bouton("", func(): Reseau.pvp = not Reseau.pvp, 20)
	b.tooltip_text = "En PvP, les joueurs peuvent se blesser, se tuer et se prendre leur sac."
	var maj := func(): b.text = "Mode : " + ("PvP, chacun pour soi" if Reseau.pvp else "coop, entre alliés")
	b.pressed.connect(maj)
	maj.call()
	_contenu.add_child(b)


func _pseudo() -> void:
	_contenu.add_child(Style.label("Ton pseudo", 18, Style.DOUX))
	var p := LineEdit.new()
	p.text = Reglages.pseudo
	p.max_length = 20
	p.text_changed.connect(func(t: String):
		Reglages.pseudo = t.strip_edges() if t.strip_edges() != "" else "Survivant"
		Reglages.enregistrer())
	_contenu.add_child(p)


func _rejoindre() -> void:
	Style.vider(_contenu)
	_info.text = ""
	_contenu.add_child(Style.label("Rejoindre un ami", 32, Style.TEXTE, true))
	_pseudo()
	_contenu.add_child(Style.label("Adresse IP de l'hôte", 18, Style.DOUX))
	var ip := LineEdit.new()
	ip.text = Reglages.derniere_ip
	_contenu.add_child(ip)
	_bouton("Créer mon survivant" if Reglages.apparence.is_empty() else "Modifier mon survivant", func(): _creer_survivant("Garder ce survivant", _rejoindre))
	_bouton("Se connecter", func():
		Reglages.derniere_ip = ip.text.strip_edges()
		Reglages.enregistrer()
		_info.text = "Connexion..."
		if Reseau.rejoindre(Reglages.derniere_ip) != OK:
			_info.text = "Adresse invalide.")
	_bouton("Retour", func():
		Reseau.fermer()
		_accueil())


func _reglages() -> void:
	Style.vider(_contenu)
	_info.text = ""
	_contenu.add_child(Style.label("Réglages", 32, Style.TEXTE, true))
	_contenu.add_child(Reglages_UI.creer())
	_bouton("Retour", _accueil)
