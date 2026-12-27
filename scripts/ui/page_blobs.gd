class_name PageBlobs
extends VBoxContainer
## Onglet « Blobs » : un métier pour chacun, en un clic.

var monde: Monde
var _hash := 0
var _liste: VBoxContainer
var _tous: HBoxContainer


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	_tous = HBoxContainer.new()
	add_child(_tous)
	var d := ScrollContainer.new()
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(d)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 6)
	d.add_child(_liste)


func oublier() -> void:
	_hash = 0


## Le plus proche en premier : celui à qui on vient de parler.
func maj() -> void:
	var moi := monde.local.global_position
	var miens := monde.entites.blobs_de(monde.local.ident)
	var h := hash(miens.map(func(b): return [b.eid, b.ordre, b.niveau, b.cite]))
	if h == _hash:
		return
	_hash = h
	miens.sort_custom(func(a, b): return a.global_position.distance_squared_to(moi) < b.global_position.distance_squared_to(moi))
	Style.vider(_liste)
	Style.vider(_tous)
	if miens.is_empty():
		var l := Style.label(Commandes.texte("Aucun blob pour l'instant.\nFabrique un filet (Fabrication, Outils), prends-le en main, approche-toi d'un blob et fais « {frapper} ». Accroupi, il te voit moins venir.\nTu peux aussi en acheter à Zora, au village."), 18)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_liste.add_child(l)
		return
	var suiveurs := miens.filter(func(b): return b.ordre == "suivre")
	if suiveurs.size() > 1:
		_tous.add_child(_texte("Tous ceux qui me suivent (%d)" % suiveurs.size(), 340, 18, Style.DOUX))
		_ordres(_tous, "", suiveurs)
	for b: Blob in miens:
		_liste.add_child(_ligne(b, moi))


func _texte(t: String, largeur: float, taille: int, c: Color) -> Label:
	var l := Style.label(t, taille, c)
	l.custom_minimum_size.x = largeur
	return l


func _ligne(b: Blob, moi: Vector3) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 6, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	var pastille := Panel.new()
	pastille.add_theme_stylebox_override("panel", Style.boite(CorpsBlob.COULEURS[b.donnees["teinte"]], 13))
	pastille.custom_minimum_size = Vector2(26, 36)
	pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pastille)
	var t := VBoxContainer.new()
	t.custom_minimum_size.x = 294
	t.add_theme_constant_override("separation", 0)
	t.add_child(Style.label("%s   niv. %d" % [b.nom, b.niveau], 20, Style.TEXTE, true))
	if b.cite != "" and monde.villes.has(b.cite):
		t.add_child(Style.label("Employé à %s" % monde.villes[b.cite].plan.nom, 15, Style.ACCENT))
	else:
		t.add_child(Style.label("Doué pour : %s   à %d m" % [DB.METIERS[b.don]["nom"].to_lower(), b.global_position.distance_to(moi)], 15, Style.DOUX))
	h.add_child(t)
	_ordres(h, b.ordre, [b])
	if b.global_position.distance_to(moi) < 8.0:
		h.add_child(Style.bouton("Baluchon", func(): monde.actions.baluchon.rpc_id(1, b.eid), 16))
	return p


func _ordres(boite: Container, actuel: String, blobs: Array) -> void:
	var parent := HFlowContainer.new()
	parent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boite.add_child(parent)
	var choix := {"suivre": "Suivre", "rester": "Rester"}
	for k: String in DB.METIERS:
		choix[k] = DB.METIERS[k]["nom"]
	for o: String in choix:
		var b := Style.bouton(choix[o], func():
			for x in blobs:
				if is_instance_valid(x):
					monde.actions.ordonner_blob.rpc_id(1, x.eid, o), 16)
		b.toggle_mode = true
		b.set_pressed_no_signal(o == actuel)
		if DB.METIERS.has(o):
			b.tooltip_text = "%s : %s" % [choix[o], DB.METIERS[o]["desc"]]
		parent.add_child(b)
