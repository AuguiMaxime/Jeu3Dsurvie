extends Node
## Images par seconde pendant une horde, en vraie partie. À lancer avec une fenêtre :
##   godot --path . --disable-vsync res://tests/perf.tscn

func _ready() -> void:
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	DirAccess.remove_absolute(Monde.chemin("perf_auto"))
	Reseau.jouer_solo("perf_auto", 42)
	while not (get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null):
		await get_tree().process_frame
	var m: Monde = get_tree().current_scene
	await get_tree().create_timer(3.0).timeout
	print("village, midi : ", await _mesurer(6.0))
	# Au milieu de la grande ville, tous les habitants dehors
	m.actions.teleporter(m.local, m.gen.ville.centre + Vector3(16, 0.3, 13))
	m.local.lacet = 0.85
	m.ciel.heure = 12.5
	await get_tree().create_timer(6.0).timeout
	print("grande ville, midi : ", await _mesurer(6.0))
	m.ciel.heure = 20.5
	await get_tree().create_timer(3.0).timeout
	print("grande ville, soir : ", await _mesurer(6.0))
	m.actions.teleporter(m.local, m.gen.depart + Vector3.UP * 0.3)
	m.ciel.heure = 23.0
	var j := m.local
	for i in 30:
		var p := j.global_position + Vector3(cos(i * TAU / 30.0), 0, sin(i * TAU / 30.0)) * (9.0 + i % 4 * 3.0)
		p.y = m.gen.hauteur(p.x, p.z) + 0.3
		m.entites.creer("zombie", {"type": ["rodeur", "coureur", "brute"][i % 3]}, p)
	j.fiche["pv_max"] = 99999.0
	j.fiche["pv"] = 99999.0
	print("nuit, 30 zombies : ", await _mesurer(8.0))
	DirAccess.remove_absolute(Monde.chemin("perf_auto"))
	get_tree().quit()


func _mesurer(duree: float) -> String:
	var temps: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var avant := t0
	while Time.get_ticks_usec() - t0 < duree * 1e6:
		await get_tree().process_frame
		var ici := Time.get_ticks_usec()
		temps.append((ici - avant) / 1000.0)
		avant = ici
	temps.sort()
	return "%d i/s en moyenne, %d i/s pour le 1 %% le plus lent, pire image %.1f ms" % [roundi(temps.size() / duree), roundi(1000.0 / temps[int(temps.size() * 0.99)]), temps[-1]]
