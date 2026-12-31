extends Node
## Contrôle d'une carte de l'éditeur avant une installation : elle s'ouvre avec les camps d'esclaves, sans rien perdre. N'écrit rien.
## godot --headless --path . res://tests/verifier_carte.tscn -- "C:/chemin/vers/une copie.carte"

func _ready() -> void:
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	var f: String = OS.get_cmdline_user_args()[0]
	var r := Retouches.depuis_paquet(FileAccess.get_file_as_bytes(f))
	if r == null:
		print("ILLISIBLE : ", f)
		get_tree().quit(1)
		return
	var avant := Retouches.depuis_paquet(FileAccess.get_file_as_bytes(f)).exporter()
	print("Carte « %s », générateur %d : %d objets, %d plantes, %d arrachés, %d retirés, %d lieux, relief %d, sols %d, grottes creusées %d, camps %s" % [r.nom, r.generation, r.objets.size(), r.plantes.size(), r.arraches.size(), r.retires.size(), r.lieux.size(), r.relief.size(), r.sols.size(), r.sous_sols.size(), "pas encore" if r.bagnes == null else str(r.bagnes.size())])
	Reseau.editer(r)
	while not (get_tree().current_scene is Monde and get_tree().current_scene.has_node("Editeur")):
		await get_tree().process_frame
	var m: Monde = get_tree().current_scene
	m.get_node("Editeur").rassembler()
	var apres := r.exporter()
	var fautes := 0
	for c: String in avant:
		if c in ["bagnes", "bourgs"]:
			continue
		var pareil := _pareil(avant[c], apres[c])
		fautes += int(not pareil)
		print("  %s %s" % ["ok     " if pareil else "CHANGÉ ", c])
	for b: Dictionary in r.bagnes:
		var pres := INF
		for o in r.objets:
			if o != null:
				pres = minf(pres, Vector2(o["pos"].x - b["pos"].x, o["pos"].z - b["pos"].z).length())
		print("  camp %s (%s) en %d, %d ; objet posé le plus proche : %.0f m" % [b["nom"], b["faction"], b["pos"].x, b["pos"].z, pres])
	for b: Dictionary in r.bourgs:
		if b.get("absent", false):
			print("  bourg %s : pas de place, ou retiré" % b["id"])
			continue
		var x := Bourgs.fiche(b)
		var pres := INF
		var gene := 0
		for o in r.objets:
			if o != null:
				var d := Vector2(o["pos"].x - b["pos"].x, o["pos"].z - b["pos"].z).length()
				pres = minf(pres, d)
				gene += int(d < x["rayon"] + x["bord"])
		print("  bourg %s en %d, %d ; objet posé le plus proche : %.0f m" % [x["nom"], b["pos"].x, b["pos"].z, pres])
		fautes += gene
	print("RIEN N'EST PERDU, %d camps" % r.bagnes.size() if fautes == 0 else "%d DIFFÉRENCE(S)" % fautes)
	get_tree().quit(int(fautes > 0))


## Les nombres se comparent à 2 cm près : le relief est arrondi à l'enregistrement.
func _pareil(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and a.keys().all(func(k): return b.has(k) and _pareil(a[k], b[k]))
	if (a is Array and b is Array) or (a is PackedFloat32Array and b is PackedFloat32Array):
		return a.size() == b.size() and range(a.size()).all(func(i): return _pareil(a[i], b[i]))
	if a is Vector3 and b is Vector3:
		return a.distance_to(b) < 0.02
	if a is float and b is float:
		return absf(a - b) < 0.02
	return typeof(a) == typeof(b) and a == b
