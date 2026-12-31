class_name PageRegrets
extends VBoxContainer
## Onglet « Regrets » : les donneurs de quêtes tués, et un bouton pour les faire revenir (voir Regrets).

const TITRES := {"principale": "Quêtes principales", "annexe": "Quêtes secondaires"}
const PICTOS := {"principale": "quete", "annexe": "annexe"}

var monde: Monde
var _liste: VBoxContainer


func _init(m: Monde) -> void:
	monde = m


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	add_child(Style.label("Ils avaient une quête à donner, et tu les as tués. Ressuscite-les pour pouvoir la faire quand même.", 18, Style.DOUX))
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(defile)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 8)
	defile.add_child(_liste)


## Appelée à l'ouverture et quand la liste change.
func maj() -> void:
	Style.vider(_liste)
	if monde.regrets.liste.is_empty():
		_liste.add_child(Style.label("Plus aucun regret : tout le monde est revenu.", 20))
	for genre: String in TITRES:
		var l := monde.regrets.liste.filter(func(r): return r["genre"] == genre)
		if l.is_empty():
			continue
		_liste.add_child(Style.label("%s (%d)" % [TITRES[genre], l.size()], 24, Style.TEXTE, true))
		for r: Dictionary in l:
			_liste.add_child(_ligne(r))


func _ligne(r: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.FOND2, 8, 14))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var i := Style.image_picto(PICTOS[r["genre"]], 40)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(i)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 3)
	h.add_child(t)
	t.add_child(Style.label(r["nom"], 20, Style.TEXTE, true))
	var quete := Style.label("%s%s" % [{"principale": "Quête principale", "annexe": "Quête secondaire"}[r["genre"]], " : " + r["titre"] if r["titre"] != "" else ""], 17)
	quete.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(quete)
	t.add_child(Style.label("%s, jour %d" % [r["lieu"], r["jour"]], 15, Style.DOUX))
	var cle: String = r["cle"]
	var b := Style.bouton("Ressusciter", func(): monde.regrets.ressusciter.rpc_id(1, cle), 18)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return p
