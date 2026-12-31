class_name ChoixRarete
extends HFlowContainer
## Les quatre raretés d'une recette. Celles dont on n'a pas trouvé le plan sont grisées.

static var _choisis := {}          # objet -> rareté voulue ; vaut pour l'établi comme pour l'onglet Fabrication


static func actuel(f: Dictionary, o: String) -> int:
	return mini(_choisis.get(o, 0), Rarete.connue(f, o))


## Pour savoir quand refaire la page.
static func vu(f: Dictionary) -> Array:
	return [_choisis, f.get("plans", {}), f.get("illimite", false)]


func _init(f: Dictionary, o: String, rappel: Callable) -> void:
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 4)
	var su := Rarete.connue(f, o)
	var choisi := actuel(f, o)
	for r in Rarete.NOMS.size():
		var c: Color = Rarete.COULEURS[r]
		var b := Style.bouton(Rarete.NOMS[r], func():
			_choisis[o] = r
			rappel.call(), 14)
		b.disabled = r > su
		b.tooltip_text = "Plan à trouver en fouillant" if r > su else (Rarete.bienfait(o, r) if r > 0 else "Sans plan")
		for e: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Style.boite(Color(c, 0.55 if r == choisi else (0.3 if e == "hover" else 0.12)), 4, 5, c))
		b.add_theme_stylebox_override("disabled", Style.boite(Color(0, 0, 0, 0.2), 4, 5, Color(c, 0.25)))
		for e: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(e, Color.WHITE if r == choisi else c.lightened(0.35))
		b.add_theme_color_override("font_disabled_color", Color(c.lightened(0.2), 0.45))
		add_child(b)
