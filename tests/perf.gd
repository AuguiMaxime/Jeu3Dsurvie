extends Node
## Images par seconde pendant une horde, en vraie partie. À lancer avec une fenêtre :
##   godot --path . --disable-vsync res://tests/perf.tscn
## Ajouter « -- ile » pour l'ancienne île, « -- monde » pour faire le tour des milieux de la grande carte.

func _ready() -> void:
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	DirAccess.remove_absolute(Monde.chemin("perf_auto"))
	Reseau.petite_ile = "ile" in OS.get_cmdline_user_args()
	Reseau.jouer_solo("perf_auto", 42)
	while not (get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null):
		await get_tree().process_frame
	var m: Monde = get_tree().current_scene
	await get_tree().create_timer(3.0).timeout
	print("village, midi : ", await _mesurer(6.0))
	if "monde" in OS.get_cmdline_user_args():
		await _tour_du_monde(m)
		DirAccess.remove_absolute(Monde.chemin("perf_auto"))
		get_tree().quit()
		return
	# Au milieu de la grande ville, tous les habitants dehors
	m.actions.teleporter(m.local, m.gen.ville.centre + Vector3(16, 0.3, 13))
	m.local.lacet = 0.85
	m.ciel.heure = 12.5
	await get_tree().create_timer(6.0).timeout
	print("grande ville, midi : ", await _mesurer(6.0))
	m.ciel.heure = 20.5
	await get_tree().create_timer(3.0).timeout
	print("grande ville, soir : ", await _mesurer(6.0))
	# Seize soldats forcent une porte défendue par les gardes et les archers
	m.ciel.heure = 10.0
	m.ville.mairie.prendre(m.local.ident, "Mesure.")
	m.ville.societe.defenses = {"archers": 3, "pieux": 3, "cloche": 1}
	m.ville.mairie.maj()
	var porte := m.ville.mairie.devant(0, 0.0)
	var dehors := (m.ville.mairie.devant(0, 10.0) - porte).normalized()
	m.actions.teleporter(m.local, m.ville.mairie.devant(0, 9.0) + dehors.cross(Vector3.UP) * 9.0 + Vector3.UP * 0.3)
	m.local.lacet = atan2(dehors.x, dehors.z)
	for i in 16:
		m.factions.recruter("vase", m.ville.mairie.devant(0, 16.0 + i / 8 * 2.0) + dehors.cross(Vector3.UP) * (i % 8 * 1.5 - 5.0), {"ville": m.villes.find_key(m.ville), "but": m.ville.registre})
	await get_tree().create_timer(2.0).timeout
	print("attaque de la ville, 16 soldats : ", await _mesurer(8.0))
	for s in m.entites.de_genre("soldat"):
		m.entites.retirer(s.eid)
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


func _tour_du_monde(m: Monde) -> void:
	m.ciel.heure = 11.0
	var antre: PlanGrotte = m.lieu_par_id("grotte_neige")["plan"]
	for q: Array in [["forêt", m.gen.depart + Vector3(260, 0, 180)], ["Clairbois", m.villes["libres_1"].plan.centre + Vector3(9, 0, 9)], ["Blanchecombe (neige)", m.villes["blanchecombe"].plan.centre + Vector3(16, 0, 13)],
			["Ocreval (désert)", m.villes["ocreval"].plan.centre + Vector3(16, 0, 13)], ["Noirétang (marais)", m.villes["noiretang"].plan.centre + Vector3(16, 0, 13)], ["Valmorte (ville en ruine)", m.lieu_par_id("valmorte")["pos"] + Vector3(2, 0, 60)], ["grotte", antre.monde(Vector2(0, 30), 0.4)]]:
		var p: Vector3 = q[1]
		p.y = maxf(p.y, m.gen.hauteur(p.x, p.z)) + 0.4
		m.actions.teleporter(m.local, p)
		m.local.fiche["pv"] = 100.0
		m.local.lacet = 0.6
		await get_tree().create_timer(6.0).timeout
		print("%s : " % q[0], await _mesurer(5.0))


func _mesurer(duree: float) -> String:
	var temps: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var avant := t0
	var vue := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vue, true)
	var sommes := [0.0, 0.0, 0.0, 0.0]
	while Time.get_ticks_usec() - t0 < duree * 1e6:
		await get_tree().process_frame
		var ici := Time.get_ticks_usec()
		temps.append((ici - avant) / 1000.0)
		avant = ici
		sommes[0] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		sommes[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		sommes[2] += RenderingServer.viewport_get_measured_render_time_cpu(vue)
		sommes[3] += RenderingServer.viewport_get_measured_render_time_gpu(vue)
	var n := float(temps.size())
	temps.sort()
	return "%d i/s en moyenne, %d i/s pour le 1 %% le plus lent, pire image %.1f ms (scripts %.1f, physique %.1f, rendu processeur %.1f, carte graphique %.1f ms, %d objets, %d appels)" % [roundi(temps.size() / duree), roundi(1000.0 / temps[int(temps.size() * 0.99)]), temps[-1],
		sommes[0] / n, sommes[1] / n, sommes[2] / n, sommes[3] / n, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
