class_name RayonCommerce
extends RefCounted
## Rayon « Commerce » d'une ville possédée : ce que les visiteurs peuvent acheter, et ce que ça rapporte.

static func remplir(page: PageRoyaume, corps: VBoxContainer, v: Dictionary) -> void:
	var c: Dictionary = v["commerce"]
	corps.add_child(page._texte("Des gens de villes avec qui tu n'es pas en guerre viennent acheter ce que ta ville a en trop. L'argent va au trésor. Plus tu as de marchands, plus il en vient.", Style.TEXTE))
	corps.add_child(Style.label("Aujourd'hui : +%d %s.   Hier : +%d." % [c["argent"], DB.MONNAIE, c["hier"]], 22, Style.ACCENT, true))
	corps.add_child(page._texte("La ville garde toujours cinq jours de vivres et de quoi construire. Les armes et l'équipement ne partent que si tu choisis « En vente »."))
	var p := page._defilant()
	corps.add_child(p.get_parent())
	if c["etal"].is_empty():
		p.add_child(page._texte("Les réserves sont vides."))
		return
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 6)
	p.add_child(g)
	for o: String in c["etal"]:
		var x: Array = c["etal"][o]           # [en réserve, à vendre, en vente]
		var h := page._ligne(10)
		h.add_child(Style.image(DB.icone(o), 32))
		var t := VBoxContainer.new()
		t.custom_minimum_size.x = 260
		t.add_theme_constant_override("separation", 0)
		var nom := Style.label(DB.nom_objet(o), 17)
		nom.clip_text = true
		t.add_child(nom)
		t.add_child(Style.label("%d en réserve, %d à vendre, %d l'unité" % [x[0], x[1], DB.VALEURS[o]], 14, Style.VERT if x[1] > 0 else Style.DOUX))
		h.add_child(t)
		var b := Style.bouton("En vente" if x[2] else "Gardé", func(): page._mairie(v).mettre_en_vente.rpc_id(1, o, not x[2]), 16)
		b.toggle_mode = true
		b.set_pressed_no_signal(x[2])
		b.custom_minimum_size.x = 100
		h.add_child(b)
		g.add_child(h)
