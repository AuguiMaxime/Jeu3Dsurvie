extends Node
## Prend des images du jeu pour vérifier l'apparence :
##   godot --path . res://tests/captures.tscn -- <dossier> [noms...]

var m: Monde
var dossier := "/tmp"
var voulues := []


func _ready() -> void:
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	dossier = a[0]
	voulues = a.slice(1)
	DirAccess.remove_absolute(Monde.chemin("captures"))
	Reseau.petite_ile = not voulues.any(func(n): return n.begins_with("grand_") or n.begins_with("vie_"))
	Reseau.jouer_solo("captures", 42)
	RenderingServer.render_loop_enabled = false      # rien à montrer pendant le chargement
	while not (get_tree().current_scene is Monde and get_tree().current_scene.charge):
		await get_tree().process_frame
	m = get_tree().current_scene
	RenderingServer.render_loop_enabled = true
	seed(5)
	for nom in ["village", "foret", "camp", "base", "nuit", "zombies", "animaux", "mer", "hud", "sac", "tenue", "craft", "construction", "carte", "dialogue", "main", "portraits", "fond", "boussole", "postures", "gestes", "armes", "mains", "feu", "morts", "impacts", "marche", "blobs", "travail", "commerce", "boutiques", "chien", "ordres", "porter", "enclos", "ville", "interieurs", "ville_nuit", "registre", "logis", "gestion", "royaume", "nations", "siege", "fonder", "ville_vivante", "captif",
			"regrets", "assommer", "captifs", "styles", "epouvante", "nage", "panneaux", "autour", "fuite", "perche", "competences", "potager",
			"plans", "grand_obscur", "arene", "blober", "blobs_ville", "coffre", "prison", "vie_convoi", "etabli", "pieges", "garage", "negoce", "especes", "elevage", "menu_mondes", "detruire", "grand_fouille", "grand_plan", "grand_foret", "grand_neige", "grand_desert", "grand_marais", "grand_ruine", "grand_tour", "grand_village", "grand_porte", "grand_grotte", "grand_boss", "grand_route", "grand_hameau", "grand_carte", "grand_refuge", "vehicules", "conduite", "grand_aerodrome", "vie_infeste", "vie_nid", "vie_repaire", "vie_bivouac", "vie_village", "vie_isoles", "vie_piege", "vie_service", "vie_carte", "vie_bagne", "grand_arenes", "grand_defis", "grand_casino", "grand_jeux"]:
		if (voulues.is_empty() and not m.grand) or nom in voulues:
			await call("_" + nom)
	DirAccess.remove_absolute(Monde.chemin("captures"))
	get_tree().quit()


func aller(p: Vector3, vers: Vector3, tangage := -0.12) -> void:
	p.y = m.gen.hauteur(p.x, p.z) + 0.1
	m.actions.teleporter(m.local, p)
	m.local.lacet = atan2(-(vers.x - p.x), -(vers.z - p.z))
	m.local.rotation.y = m.local.lacet + PI
	m.local.tangage = tangage
	m.local.cam_pivot.global_position = p + Vector3.UP * 1.62


func photo(nom: String, images := 6) -> void:
	for i in images:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dossier, nom], 0.9)
	print("photo ", nom)


func donner(o: Dictionary) -> void:
	for id in o:
		m.actions.donner(m.local, id, o[id], false)


# --- La grande carte ---

## Caméra libre placée près d'un lieu, une fois tout construit.
func _vue(de: Vector3, vers: Vector3, haut: float, nom: String, heure := 10.0) -> void:
	m.ciel.heure = heure
	aller(de, vers)
	m.local.en_cage = true
	m.local.visible = false
	de.y = maxf(m.gen.hauteur(de.x, de.z), 0.0) + haut
	if nom in ["grand_neige", "grand_foret"]:
		de.y += 14.0      # au-dessus des arbres
	var c := _cam(de, vers)
	c.far = 1600.0
	m.nature.tout_afficher(de)
	m.paysage.preparer(de, 700.0)
	m.terrain._dernier = Vector3.INF
	RenderingServer.render_loop_enabled = false
	for v: Ville in m.villes.values():
		if v.plan.centre.distance_to(de) < 620.0 and v.dressee == 0:
			await v.dresser(func(_x: float): pass)
	for i in 130:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await photo(nom, 5)
	c.queue_free()


func _milieu_vue(id: String, nom: String, heure := 10.0, recul := 150.0) -> void:
	var p: Vector3 = m.lieu_par_id(id)["pos"]
	var a := hash(id) % 628 / 100.0
	var d := p + Vector3(cos(a), 0, sin(a)) * recul
	await _vue(d, p + Vector3.UP * 6.0, 9.0, nom, heure)


func _grand_foret() -> void: await _milieu_vue("libres_1", "grand_foret", 17.0, 190.0)
func _grand_neige() -> void: await _milieu_vue("blanchecombe", "grand_neige", 10.0, 230.0)
func _grand_desert() -> void: await _milieu_vue("sables_1", "grand_desert", 11.0, 190.0)
func _grand_marais() -> void: await _milieu_vue("vase_1", "grand_marais", 8.0, 170.0)
func _grand_ruine() -> void: await _milieu_vue("valmorte", "grand_ruine", 16.0, 235.0)


func _grand_tour() -> void:
	var c: Vector3 = m.lieu_par_id("valmorte")["pos"]
	await _vue(c + Vector3(2, 0, 100), c + Vector3(0, 9, 0), 2.2, "grand_tour", 17.0)
	await _vue(c + Vector3(-70, 0, 60), c + Vector3(0, 6, 0), 26.0, "grand_toits", 10.0)


func _grand_village() -> void:
	var p: Vector3 = m.lieu_par_id("libres_1")["pos"]
	await _vue(p + Vector3(16, 0, 14), p + Vector3(0, 2, -6), 5.0, "grand_village", 10.0)


func _grand_porte() -> void:
	var v: Ville = m.villes["libres_1"]
	await v.dresser(func(_x: float): pass)
	v.societe.defenses = {"archers": 1, "pieux": 1}
	v.mairie.maj()
	await _vue(v.mairie.devant(0, 15.0) + v.plan.centre.direction_to(v.mairie.devant(0)).cross(Vector3.UP) * 5.0, v.mairie.devant(0, 0.0) + Vector3.UP * 2.0, 2.4, "grand_porte", 10.0)


func _grand_refuge() -> void:
	var p: Vector3 = m.lieu_par_id("refuge")["pos"]
	await _vue(p + Vector3(14, 0, 17), p + Vector3(0, 1, -4), 4.0, "grand_refuge", 10.0)


func _grand_hameau() -> void:
	var l: Dictionary = m.gen.lieux.filter(func(q): return q["type"] == "ruine")[0]
	var b := {"pos": l["pos"]}
	await _vue(b["pos"] + Vector3(6, 0, 34), b["pos"] + Vector3(0, 2, 0), 4.5, "grand_hameau", 15.0)


func _grand_route() -> void:
	var r: PackedVector3Array = m.gen.routes[2]
	var i := r.size() / 3
	await _vue(r[i], r[i + 14] + Vector3.UP * 2.0, 3.0, "grand_route", 15.0)


func _grand_grotte() -> void:
	for id in ["grotte_foret", "grotte_neige"]:
		var g: PlanGrotte = m.lieu_par_id(id)["plan"]
		await _vue(g.monde(Vector2(8, 84)), g.monde(Vector2(0, 40), 7.0), 3.0, id, 10.0)
		await _vue(g.monde(g.salles[0][0] + Vector2(0, 5)), g.monde(g.salles[0][0] + Vector2(0, -20), 2.0), 2.2, id + "_dedans", 10.0)


## La nuit et sous terre, sans puis avec la torche.
func _grand_obscur() -> void:
	var g: PlanGrotte = m.lieu_par_id("grotte_foret")["plan"]
	var dehors: Vector3 = m.lieu_par_id("libres_1")["pos"]
	for k in 3000:
		dehors = m.lieu_par_id("libres_1")["pos"] + Vector3(randf_range(-500, 500), 0, randf_range(-500, 500))
		if m.gen.hauteur(dehors.x, dehors.z) > 3.0 and m.gen.normale(dehors.x, dehors.z).y > 0.99 and m.gen._libre(dehors.x, dehors.z, 60):
			break
	var s: SousSol = m.gen.sous_sols[0]
	var lieux := {"nuit": [dehors, dehors + Vector3(20, 0, 5)], "grotte": [g.monde(g.salles[0][0] + Vector2(0, 5)), g.monde(g.salles[0][0] + Vector2(0, -20))], "souterrain": [s.arrivee(), s.arrivee() * 2.0 - s.porte()]}
	# LIEU=nuit : une seule vue, pour lancer plusieurs copies à la fois
	for nom: String in OS.get_environment("LIEU").split(",") if OS.has_environment("LIEU") else PackedStringArray(lieux.keys()):
		if nom == "ville":
			await _grand_village_nuit()
			continue
		var de: Vector3 = lieux[nom][0]
		var vers: Vector3 = lieux[nom][1]
		m.ciel.heure = 0.5
		RenderingServer.render_loop_enabled = false
		aller(de, vers)
		if nom == "souterrain":
			m.actions.teleporter(m.local, de)
		await get_tree().create_timer(2.0).timeout
		m.entites.set_physics_process(false)
		for e: Entite in m.entites.liste.values():
			if e is Zombie:
				m.entites.retirer(e.eid)
		var z := m.entites.creer("zombie", {"type": "rodeur"}, m.local.global_position + Vector3(vers.x - de.x, 0, vers.z - de.z).normalized() * 7.0 + Vector3(1.5, 0.2, 0), 0.0) as Zombie
		z.set_physics_process(false)
		for torche in [false, true]:
			m.local.fiche["inv"][0] = {"id": "torche", "n": 1} if torche else null
			m.actions.choisir(0)
			RenderingServer.render_loop_enabled = false
			await get_tree().create_timer(2.0).timeout
			m.ciel.heure = 0.5
			RenderingServer.render_loop_enabled = true
			await photo("%s_%s" % [nom, "torche" if torche else "sans"], 3)
		m.entites.retirer(z.eid)


func _grand_village_nuit() -> void:
	var p: Vector3 = m.lieu_par_id("libres_1")["pos"]
	await _vue(p + Vector3(16, 0, 14), p + Vector3(0, 2, -6), 5.0, "village_nuit", 21.8)


func _grand_boss() -> void:
	for id in ["grotte_foret", "grotte_neige"]:
		var g: PlanGrotte = m.lieu_par_id(id)["plan"]
		var de := g.monde(g.antre_local() + Vector2(-2.5, 8))
		aller(de, g.antre())
		await get_tree().create_timer(4.0).timeout
		for e: Entite in m.entites.liste.values():
			if e is Zombie and e.def.has("boss") and e.global_position.distance_to(de) < 40.0:
				e.set_physics_process(false)
				e.global_position = g.antre()
				e.rotation.y = atan2(de.x - g.antre().x, de.z - g.antre().z) + 0.35
		await _vue(g.monde(g.antre_local() + Vector2(-2.5, 8)), g.antre() + Vector3.UP * 1.7, 1.9, "boss_" + id.trim_prefix("grotte_"), 10.0)


func _grand_carte() -> void:
	for l in m.gen.lieux.size():
		m.interface.carte.decouverts[l] = true
	m.interface.ouvrir_menu("Carte")
	await _laisser(4.0)
	m.interface.carte.zoom = 1.0
	m.interface.carte.milieu = Vector2.ZERO
	await photo("grand_carte", 5)
	m.interface.fermer_menu()


func _service_essai(ou: Vector3) -> Dictionary:
	return {"donneur": "bivouac_0", "genre": "nettoyer", "cible": "camp", "gain": 60, "nom": "Anselme", "titre": "Nettoyer Villemorte", "court": "Villemorte", "ou": ou, "n": 3, "nb": 12, "fini": false}


## La carte seule, avec un service, un marqueur et des villes de tous bords : de près puis en entier.
func _grand_plan() -> void:
	get_viewport().disable_3d = true
	var c := m.interface.carte
	var f: Dictionary = m.local.fiche
	f["relations"] = {"sables": -80, "givre": 80}
	f["annexes"] = [_service_essai(m.lieu_par_id("camp")["pos"])]
	f["principales"] = [{"ou": m.lieu_par_id("hauteroche")["pos"], "titre": "Quête principale d'essai", "court": "Essai"}]
	for i in m.gen.lieux.size():
		c.decouverts[i] = true
	c.marquer(m.local.global_position + Vector3(420, 0, -260))
	m.interface.ouvrir_menu("Carte")
	while c._tex == null:
		await get_tree().process_frame
	await photo("grand_plan_pres", 5)
	c.zoom = 1.0
	c.milieu = Vector2.ZERO
	await photo("grand_plan_loin", 5)
	c.marquer(null)
	f["annexes"] = []
	f["principales"] = []
	m.interface.fermer_menu()
	get_viewport().disable_3d = false


## L'écran de jeu complet : service, marqueur, soif, arme à feu et chien.
func _hud() -> void:
	m.ciel.heure = 9.0
	var p := _clairiere()
	aller(p, p + Vector3(0, 0, 6), -0.12)
	donner({"fusil": 1, "cartouche": 24, "hache_pierre": 1, "bandage": 4, "eau_propre": 1, "bois": 34})
	var f: Dictionary = m.local.fiche
	f.merge({"main": 4, "pv": 71.0, "faim": 64.0, "soif": 15.0, "infection": 22.0}, true)
	f["annexes"] = [_service_essai(p + Vector3(-120, 0, 300))]
	m.interface.carte.marquer(p + Vector3(130, 0, 260))
	var a := _bete("chien", p + Vector3(1.6, 0, 4.0), PI, {"race": 0, "nom": "Rex", "niveau": 6})
	m.actions.ordonner(a.eid, "suivre")
	await _laisser(1.5)
	m.interface.fiche_changee()
	await photo("hud", 5)
	m.interface.carte.marquer(null)
	f["annexes"] = []


# --- Lieux et rencontres (voir Remplissage et Annexes) ---

## Vue de ce lieu depuis l'avant, à cette distance.
func _vue_lieu(id: String, dist: float, haut: float, nom: String, heure := 10.0) -> void:
	var l := m.lieu_par_id(id)
	var de: Vector3 = l["pos"] + Vector3(sin(l.get("rot", 0.0) + 0.5), 0, cos(l.get("rot", 0.0) + 0.5)) * dist
	aller(de, l["pos"])
	await _laisser(3.0)
	await _vue(de, l["pos"] + Vector3.UP * 1.5, haut, nom, heure)


func _vie_infeste() -> void:
	for id in ["infeste_0", "infeste_4", "infeste_7"]:
		await _vue_lieu(id, 40.0, 9.0, "vie_" + id, 17.5)


func _vie_nid() -> void:
	var g: PlanGrotte = m.lieu_par_id("nid_0")["plan"]
	aller(g.monde(Vector2(0, 60)), g.monde(Vector2.ZERO))
	await _laisser(3.0)
	await _vue(g.monde(Vector2(8, 84)), g.monde(Vector2(0, 40), 7.0), 3.0, "vie_nid", 10.0)
	await _vue(g.monde(g.salles[0][0] + Vector2(0, 6)), g.monde(g.salles[0][0] + Vector2(0, -20), 1.0), 2.2, "vie_nid_dedans", 10.0)


func _vie_repaire() -> void:
	await _vue_lieu("repaire_0", 24.0, 6.0, "vie_repaire")


func _vie_bivouac() -> void:
	await _vue_lieu("bivouac_0", 11.0, 3.0, "vie_bivouac", 18.6)


func _vie_village() -> void:
	await _vue_lieu("sables_3", 60.0, 16.0, "vie_village")


func _vie_isoles() -> void:
	var vus := {}
	for l: Dictionary in m.gen.lieux:
		var genre: String = l["nom"].get_slice(" ", 0) + l.get("milieu", "")
		if l["type"] == "isole" and not vus.has(genre):
			vus[genre] = true
			await _vue_lieu(l["id"], 20.0, 5.0, "vie_%s_%s" % [l["id"], genre.to_lower()])


func _vie_service() -> void:
	m.ciel.heure = 9.0
	var l := m.lieu_par_id("bivouac_0")
	aller(l["pos"] + Vector3(3, 0, 3), l["pos"])
	await _laisser(3.0)
	var p: Pnj = m.entites.liste[m.annexes._presents["bivouac_0"][0]]
	aller(p.global_position + p.avant() * 2.4, p.global_position, -0.08)
	await _laisser(1.0)
	m.actions._parler(m.local, p)
	for k in 6:
		if not m.interface._dialogue_choix.visible:
			m.interface._dialogue_suivant()
	await photo("vie_service", 9)
	m.interface._repondre(0)
	await _laisser(2.5)
	await photo("vie_service_pris", 5)


## Des voyageurs sur un chemin, puis une horde qui leur tombe dessus.
func _vie_convoi() -> void:
	m.ciel.heure = 9.5
	m.hordes.maximum = 0
	m.hordes.liste.clear()
	m.convois._remplie = true
	m.convois.liste.clear()
	m.errants.actifs = false
	var i := 0
	while m.gen.routes[i].size() < 180:
		i += 1
	var r: PackedVector3Array = m.gen.routes[i]
	var k := r.size() / 2
	var c := m.convois.ajouter("voyageurs", i, k, 1, 5)
	aller(r[k + 12], r[k])
	await _laisser(6.0)
	await photo("vie_convoi", 5)
	var h := m.hordes.ajouter(c["pos"] + (r[k + 1] - r[k]).cross(Vector3.UP).normalized() * 22.0, 10)
	await _laisser(9.0)
	aller(c["pos"] + (r[k + 1] - r[k]).normalized() * 13.0, c["pos"])
	m.local.en_cage = true
	await _laisser(0.5)
	await photo("vie_convoi_horde", 5)
	print(h["n"], " zombies, ", m.convois._gens(c).size(), " voyageurs")


func _vie_carte() -> void:
	get_viewport().disable_3d = true       # seule la carte compte
	await _grand_carte()
	get_viewport().disable_3d = false


func _village() -> void:
	m.ciel.heure = 9.5
	var v: Vector3 = m.lieu("village")["pos"]
	aller(v + Vector3(9, 0, 13), v, -0.1)
	await photo("village", 9)


func _foret() -> void:
	m.ciel.heure = 16.0
	var mieux := Vector3.ZERO
	var n := 0
	for k in 300:
		var p := Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		var c := m.nature.autour(p, 18.0, ["arbre"]).size()
		if c > n and m.nature.autour(p, 3.0).is_empty():
			n = c
			mieux = p
	aller(mieux, mieux + Vector3(10, 0, 4), -0.05)
	await photo("foret", 9)


func _camp() -> void:
	m.ciel.heure = 18.6
	var c: Vector3 = m.lieu("camp")["pos"]
	aller(c + Vector3(24, 0, 1), c, -0.12)
	m.local.en_cage = true
	await photo("camp", 9)
	m.local.en_cage = false


func _base() -> void:
	m.ciel.heure = 11.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var v: Vector3 = m.lieu("village")["pos"]
	var p := v + Vector3(0, 0, 50)
	for k in 500:
		p = Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		var h := m.gen.hauteur(p.x, p.z)
		if h > 3 and h < 20 and m.gen.normale(p.x, p.z).y > 0.997 and m.gen._libre(p.x, p.z, 40):
			break
	for i in m.nature.autour(p, 13.0):
		m.nature.recolter(i)
	p.y = m.gen.hauteur(p.x, p.z) + 0.3
	var s := m.structures
	var t := Transform3D(Basis(), p)
	for d in [Vector3.ZERO, Vector3(3, 0, 0)]:
		s.poser("fondation", t.translated(d))
	for w in [["mur_porte", 0, 1.5, 0], ["mur_fenetre", 3, 1.5, 0], ["mur", 0, -1.5, 0], ["mur", 3, -1.5, 0], ["mur", -1.5, 0, 1], ["mur_fenetre", 4.5, 0, 1]]:
		s.poser(w[0], Transform3D(Basis(Vector3.UP, w[3] * PI / 2), p + Vector3(w[1], 0, w[2])))
	s.poser("toit", t.translated(Vector3(0, 2.8, 0)))
	s.poser("etage", t.translated(Vector3(3, 2.8, 0)))
	var k := 0
	for q in [["feu", 0, 5], ["etabli", -4, 3], ["four", 7.5, 3], ["coffre", -4, 0], ["torchere", 2, 4.5], ["lit", 7.5, -1], ["escalier", 4, 6.5]]:
		var o := Vector3(p.x + q[1], 0, p.z + q[2])
		o.y = m.gen.hauteur(o.x, o.z)
		s.poser(q[0], Transform3D(Basis(), o))
	for i in 3:
		for piece in [["palissade", -8.0], ["pieux", -10.0]]:
			var o := Vector3(p.x + piece[1], 0, p.z - 3 + i * 3)
			o.y = m.gen.hauteur(o.x, o.z)
			s.poser(piece[0], Transform3D(Basis(Vector3.UP, -PI / 2), o))
	aller(p + Vector3(-3, 0, 5), p + Vector3(1, 0, 0), -0.1)
	await get_tree().create_timer(2.0).timeout
	await photo("base", 8)


func _nuit() -> void:
	m.ciel.heure = 23.5
	donner({"torche": 1})
	for i in 8:
		if m.local.fiche["inv"][i] != null and m.local.fiche["inv"][i]["id"] == "torche":
			m.actions.choisir(i)
	await photo("nuit", 9)


func _zombies() -> void:
	m.ciel.heure = 13.0
	var p := m.local.global_position
	var f := m.local.avant_camera()
	var i := 0
	for t in ["rodeur", "coureur", "brute"]:
		var q := p + f * 4.5 + f.cross(Vector3.UP) * (i - 0.6) * 1.9
		q.y = m.gen.hauteur(q.x, q.z) + 0.1
		var z := m.entites.creer("zombie", {"type": t}, q, m.local.lacet)
		z.set_physics_process(false)
		z.action(z.clips["marche"], 1.0)
		i += 1
	m.local.en_cage = true
	await photo("zombies", 9)


func _animaux() -> void:
	m.ciel.heure = 13.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var p := m.local.global_position
	var f := m.local.avant_camera()
	var i := 0
	for t in ["loup", "cerf", "biche"]:
		var q := p + f * 5.0 + f.cross(Vector3.UP) * (i - 0.8) * 2.4
		q.y = m.gen.hauteur(q.x, q.z) + 0.1
		var a := m.entites.creer("animal", {"type": t, "maitre": m.local.ident, "ordre": "rester", "poste": q}, q, m.local.lacet + 0.9)
		a.poste = q
		i += 1
	await photo("animaux", 9)


func _bete(t: String, p: Vector3, rot: float, d := {}) -> Animal:
	p.y = m.gen.hauteur(p.x, p.z) + 0.1
	var x := {"type": t, "maitre": m.local.ident, "ordre": "rester", "poste": p, "nom": DB.NOMS_ANIMAUX.pick_random()}
	x.merge(d, true)
	return m.entites.creer("animal", x, p, rot)


func _clairiere() -> Vector3:
	for k in 900:
		var p := Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		if m.gen.hauteur(p.x, p.z) > 3 and m.gen.normale(p.x, p.z).y > 0.995 and m.gen._libre(p.x, p.z, 40) and m.nature.autour(p, 8.0).is_empty():
			p.y = m.gen.hauteur(p.x, p.z)
			return p
	return m.local.global_position


## Les deux chiens, dont un qui mord un zombie.
func _chien() -> void:
	m.ciel.heure = 10.0
	var p := _clairiere()
	aller(p, p + Vector3(0, 0, 6), -0.15)
	var f := Vector3(0, 0, 1)
	_bete("chien", p + f * 3.4 + Vector3(1.3, 0, 0), PI + 0.7, {"race": 0})
	_bete("chien", p + f * 3.0 + Vector3(0.1, 0, 0), PI - 0.2, {"race": 1})
	var c0 := _cam(p + f * 0.6 + Vector3(0.9, 1.1, 0), p + f * 3.2 + Vector3(0.7, 0.45, 0))
	await photo("chien", 9)
	c0.queue_free()
	var d := _bete("chien", p + f * 5.0 + Vector3(-3.0, 0, 0), -PI / 2, {"race": 0, "ordre": "suivre"})
	var z := m.entites.creer("zombie", {"type": "rodeur"}, d.global_position + Vector3(-1.6, 0, 0), PI / 2)
	d.aider(z)
	await get_tree().create_timer(0.25).timeout
	var c := _cam(d.global_position + Vector3(0, 1.3, -3.6), d.global_position + Vector3(-0.7, 0.8, 0))
	await photo("combat_chien", 2)
	c.queue_free()
	m.entites.retirer(z.eid)


## Le cadre de l'animal au-dessus de la vie du joueur, l'invite du collier et le panneau d'ordres.
func _ordres() -> void:
	m.ciel.heure = 10.0
	var p := _clairiere()
	aller(p, p + Vector3(0, 0, 6), -0.15)
	var f := Vector3(0, 0, 1)
	donner({"bandage": 3, "viande_cuite": 2, "collier": 1})
	var a := _bete("chien", p + f * 3.2 + Vector3(1.0, 0, 0), PI + 0.7, {"race": 0, "nom": "Rex", "niveau": 6, "xp": 120.0, "victoires": 14})
	m.actions.ordonner(a.eid, "suivre")
	a.pv = a.pv_max * 0.6
	await get_tree().create_timer(1.0).timeout
	await photo("ordres_cadre", 6)
	m.interface.ordres.ouvrir(a)
	await get_tree().create_timer(0.6).timeout
	await photo("ordres_panneau", 6)
	var b := m.entites.creer("blob", Blob.neuf().merged({"maitre": m.local.ident}), p + f * 3.0, PI) as Blob
	m.interface.ordres.ouvrir(b)
	await get_tree().create_timer(0.6).timeout
	await photo("ordres_blob", 6)
	m.interface.ordres.fermer()
	var amis := []
	for k in 3:
		amis.append(m.recrues.apparaitre(p + f * 3.0 + Vector3(k * 1.2 - 1.2, 0.1, 0), ""))
		amis[k].maitre = m.local.ident
	m.interface.dialogue(amis[0].nom, ["Merci. Sans toi, je n'aurais pas passé la nuit. Dis-moi ce que je peux faire."])
	await photo("ordres_dialogue", 6)
	m.interface._dialogue.visible = false
	m.interface.ordres.ouvrir(amis[1])
	await get_tree().create_timer(0.4).timeout
	await photo("ordres_recrue", 6)
	m.interface.ordres.fermer()
	m.recrues.ordonner(amis[2].eid, "rester")
	var ma: Ville = m.villes.values()[0]
	ma.societe.proprietaire = m.local.ident
	m.interface.ouvrir_menu("Survivants")
	await get_tree().create_timer(1.0).timeout
	await photo("ordres_survivants", 6)
	m.interface.fermer_menu()
	ma.societe.proprietaire = ""
	for s in amis:
		m.entites.retirer(s.eid)
	m.entites.retirer(b.eid)
	for i in m.local.fiche["inv"].size():
		if m.local.fiche["inv"][i] != null and m.local.fiche["inv"][i]["id"] == "collier":
			Inventaire.deplacer(m.local.fiche["inv"], i, m.local.fiche["inv"], 0)
	m.actions.choisir(0)
	var c := m.entites.creer("animal", {"type": "cerf"}, p + f * 3.4 + Vector3(-0.6, 0.1, 0), PI / 2) as Animal
	await get_tree().create_timer(0.5).timeout
	m.actions.dresser(c.eid)
	await get_tree().create_timer(2.0).timeout
	await photo("ordres_collier", 6)
	m.entites.retirer(c.eid)
	m.interface.ouvrir_menu("Animaux")
	await get_tree().create_timer(0.4).timeout
	await photo("ordres_page", 6)
	m.interface.fermer_menu()
	m.entites.retirer(a.eid)


## Les nouvelles bêtes côte à côte, en trois photos.
func _especes() -> void:
	m.ciel.heure = 10.0
	for z in m.entites.de_genre("zombie") + m.entites.de_genre("animal"):
		m.entites.retirer(z.eid)
	var p := _clairiere()
	aller(p + Vector3(0, 0, -9), p, -0.15)
	m.local.visible = false
	var n := 0
	for groupe: Array in [["tigre", "puma", "panthere", "renard"], ["ours", "ours_blanc", "sanglier", "taureau"], ["cheval", "ane", "vache", "alpaga"]]:
		var l := []
		for i in 4:
			var a := _bete(groupe[i], p + Vector3(4.2 - i * 2.8, 0, 0.6 * (i % 2)), PI + 0.75, {"race": n % 2, "nom": DB.ANIMAUX[groupe[i]]["nom"]})
			l.append(a)
		var c := _cam(p + Vector3(0, 2.2, -10.5), p + Vector3(0, 0.7, 0))
		await get_tree().create_timer(1.2).timeout
		n += 1
		await photo("especes_%d" % n, 6)
		c.queue_free()
		for a: Animal in l:
			m.entites.retirer(a.eid)
	m.local.visible = true
	m.local.camera.make_current()


func _garage() -> void:
	m.ciel.heure = 11.0
	for z in m.entites.de_genre("zombie") + m.entites.de_genre("animal"):
		m.entites.retirer(z.eid)
	var p := _clairiere()
	for k in 400:
		p.y = m.structures._sol_garage(Transform3D(Basis(), p)).y + 0.06
		if m.structures.placement_valide("garage", Transform3D(Basis(), p)):
			break
		p = _clairiere()
	var sid := m.structures.poser("garage", Transform3D(Basis(), p))
	m.illimite = true
	aller(p + Structures.POSTE_GARAGE, p + Vector3(9, 0, 0.3), -0.1)
	for x: Array in [["voiture", 6], ["moto", 1], ["pickup", 11]]:
		m.garage.construire_vehicule(sid, x[0])
		await get_tree().physics_frame
		await get_tree().physics_frame
		for v: Vehicule in m.garage.a_l_atelier(sid):
			if v.type == x[0]:
				m.garage.peindre(sid, v.eid, x[1])
	var c := _cam(p + Vector3(5.5, 3.2, 13.5), p + Vector3(-0.3, 1.3, 0))
	m.interface._hud.visible = false
	await get_tree().create_timer(1.5).timeout
	await photo("garage", 6)
	c.queue_free()
	c = _cam(p + Vector3(-2.6, 1.9, 5.2), p + Vector3(2.6, 1.0, -0.8))
	await photo("garage_dedans", 6)
	c.queue_free()
	m.interface._hud.visible = true
	m.local.camera.make_current()
	m.garage.a_l_atelier(sid)[0].pv *= 0.4
	m.actions.interagir("panneau", sid)
	await get_tree().create_timer(0.6).timeout
	await photo("garage_panneau", 6)
	m.interface.panneau.fermer()


func _elevage() -> void:
	m.ciel.heure = 11.0
	for z in m.entites.de_genre("zombie") + m.entites.de_genre("animal"):
		m.entites.retirer(z.eid)
	var p := _clairiere()
	for k in 200:
		p.y = m.gen.hauteur(p.x, p.z)
		if m.structures.placement_valide("elevage", Transform3D(Basis(), p)):
			break
		p = _clairiere()
	var sid := m.structures.poser("elevage", Transform3D(Basis(), p))
	Inventaire.ajouter(m.structures.pieces[sid]["contenu"], "viande_crue", 30)
	var h := m.elevage.heure()
	var o := {"ordre": "elevage", "poste": p, "repu": h + 8}
	_bete("ours", p + Vector3(-2.6, 0, 1.0), 0.9, o.merged({"sexe": "m", "nom": "Titan"}))
	_bete("ours", p + Vector3(2.7, 0, 0.2), -0.8, o.merged({"sexe": "f", "nom": "Ronce", "gestation": h + 15}))
	_bete("ours", p + Vector3(0.7, 0, 2.6), -0.4, o.merged({"sexe": "f", "nom": "Miette", "naissance": h - 6}))
	_bete("ours", p + Vector3(-1.2, 0, 3.4), 0.5, o.merged({"sexe": "m", "nom": "Biscuit", "naissance": h - 30}))
	for a in m.entites.de_genre("animal"):
		a._t = 9.0
	aller(p + Vector3(1.5, 0, 11.0), p, -0.15)
	var c := _cam(p + Vector3(3.5, 4.2, 12.5), p + Vector3(0, 0.3, 0))
	await get_tree().create_timer(1.0).timeout
	await photo("elevage", 6)
	c.queue_free()
	m.local.camera.make_current()
	aller(p + Vector3(0, 0, 1.8), p, -0.2)
	m.interface.panneau.montrer(sid)
	await get_tree().create_timer(0.5).timeout
	await photo("elevage_panneau", 6)
	m.interface.panneau.fermer()
	var s := m.recrues.apparaitre(p + Vector3(9, 0.2, 2.0), "")
	s.maitre = m.local.ident
	aller(p + Vector3(9, 0, 5.0), p + Vector3(9, 0, 0), -0.1)
	m.interface.ordres.ouvrir(s)
	await get_tree().create_timer(0.6).timeout
	await photo("ordres_recrue", 6)
	m.interface.ordres.fermer()
	m.entites.retirer(s.eid)


## Porter un chien inconscient, puis le confier à Nour.
func _porter() -> void:
	m.ciel.heure = 14.0
	var nour: Pnj = m.entites.de_genre("pnj").filter(func(x): return x.donnees.has("soigneur"))[0]
	var p := nour.global_position + Vector3(-4.5, 0, 1.0)
	aller(p, p + Vector3(-5, 0, -1), -0.15)
	var a := _bete("chien", p + Vector3(1, 0, 0), 0.0, {"race": 0})
	a.blesser(9999.0, null)
	await get_tree().create_timer(1.2).timeout
	var c := _cam(a.global_position + Vector3(1.6, 1.5, 2.2), a.global_position + Vector3(0, 0.2, 0))
	await photo("inconscient", 4)
	c.queue_free()
	m.elevage.porter(m.local, a)
	await get_tree().create_timer(1.0).timeout
	var av := m.local.avant()
	for v: Array in [["porter_face", av * 2.8 + av.cross(Vector3.UP) * 1.2], ["porter_dos", -av * 2.8 + av.cross(Vector3.UP) * 1.4]]:
		c = _cam(m.local.global_position + v[1] + Vector3.UP * 1.8, m.local.global_position + Vector3.UP * 1.1)
		await photo(v[0], 4)
		c.queue_free()
	m.local.fiche["pv"] = 35.0
	m.elevage.proposer(m.local, "village", nour)
	await photo("soin_offre", 5)
	m.interface._repondre(0)
	await get_tree().create_timer(2.2).timeout
	await photo("soin_noir", 3)
	await get_tree().create_timer(3.0).timeout
	await photo("soin_apres", 5)
	a.blesser(9999.0, null)
	var q := _clairiere()
	m.structures.poser("lit", Transform3D(Basis(Vector3.UP, 0.4), q))
	m.elevage._poser(a.eid, q + Vector3(0, 0.3, 1.5), 0.0)
	aller(q + Vector3(1.5, 0, 1.0), q, -0.3)
	m.elevage.porter(m.local, a)
	await get_tree().create_timer(0.5).timeout
	m.elevage.coucher(m.local)
	await get_tree().create_timer(1.5).timeout
	c = _cam(q + Vector3(2.0, 2.0, 2.6), q + Vector3(0, 0.5, 0))
	await photo("alite", 5)
	c.queue_free()


func _enclos() -> void:
	m.ciel.heure = 9.5
	var p := _clairiere()
	p.y = m.gen.hauteur(p.x, p.z)
	m.structures.poser("mangeoire", Transform3D(Basis(Vector3.UP, 0.2), p))
	for k in 4:
		for i in [-1, 0, 1]:
			var b := Basis(Vector3.UP, k * PI / 2)
			var q := p + b * Vector3(i * 3.0, 0, -4.5)
			q.y = m.gen.hauteur(q.x, q.z)
			if k != 2 or i != 0:
				m.structures.poser("cloture", Transform3D(b, q))
	var h := m.elevage.heure()
	_bete("cerf", p + Vector3(-2.2, 0, -0.6), 1.2, {"ordre": "elevage", "repu": h + 8})
	_bete("biche", p + Vector3(1.9, 0, -0.9), -1.4, {"ordre": "elevage", "gestation": h + 15, "repu": h + 8})
	_bete("cerf", p + Vector3(1.2, 0, 1.4), 2.4, {"ordre": "elevage", "naissance": h - 2, "repu": h + 8})
	_bete("biche", p + Vector3(-1.0, 0, 1.7), 2.9, {"ordre": "elevage", "naissance": h - 20, "repu": h + 8})
	for a in m.entites.de_genre("animal"):
		a._t = 9.0
	aller(p + Vector3(1.0, 0, 8.0), p, -0.2)
	var c := _cam(p + Vector3(1.5, 2.6, 6.2), p + Vector3(0, 0.4, 0))
	await photo("enclos", 9)
	c.queue_free()
	var x := _bete("chien", p + Vector3(9, 0, 6), 0.0, {"pv": 30.0, "niveau": 4})
	x.maj_etiquette()
	_bete("loup", p + Vector3(7, 0, 9), 0.0, {}).blesser(9999.0, null)
	donner({"bandage": 3, "baies": 5, "viande_crue": 2})
	await get_tree().create_timer(0.4).timeout
	m.interface.ouvrir_menu("Animaux")
	await photo("page_animaux", 6)
	m.interface.fermer_menu()


func _mer() -> void:
	m.ciel.heure = 7.2
	for k in 4000:
		var p := Vector3(randf_range(-450, 450), 0, randf_range(-450, 450))
		if absf(m.gen.hauteur(p.x, p.z) - 1.2) < 0.2 and p.length() > 380 and m.gen.hauteur(p.x * 1.05, p.z * 1.05) < -2.0:
			aller(p, p * 1.3, -0.1)
			break
	await photo("mer", 9)


func _remplir() -> void:
	donner({"bois": 34, "pierre": 21, "fibre": 18, "branche": 12, "hache_pierre": 1, "pioche_pierre": 1, "machette": 1, "arc": 1, "fleche": 30, "fusil": 1, "cartouche": 8, "viande_cuite": 3, "eau_propre": 1, "antidote": 1, "collier": 2, "cuir": 6, "ferraille": 9, "lingot_fer": 4, "manteau": 1, "tissu": 3, "champignon": 5, "fleur": 4, "planche": 10, "corde": 5})


## Le vestiaire rempli, la machine à coudre et ses recettes.
func _tenue() -> void:
	m.local.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	donner({"machette": 1, "arc": 1, "fleche": 30, "bandage": 4, "cuir": 12, "tissu": 9, "ferraille": 30, "corde": 6, "lingot_fer": 3, "fibre": 20})
	for id in ["casque_fer", "armure", "gantelets_fer", "jambieres_fer", "bottes_fer", "manteau"]:
		donner({id: 1})
		m.actions.equiper("inv", m.local.fiche["inv"].find_custom(func(c): return c != null and c["id"] == id))
	donner({"casque_cuir": 1, "veste_cuir": 1, "gants_cuir": 1, "jambieres_cuir": 1, "bottes_cuir": 1, "bonnet": 1, "veste_matelassee": 1})
	var p := _clairiere()
	p.y = m.gen.hauteur(p.x, p.z)
	var sid := m.structures.poser("couture", Transform3D(Basis(), p))
	aller(p + Vector3(0, 0, 2.6), p)
	m.ciel.heure = 11.0
	await get_tree().create_timer(0.8).timeout
	var c := _cam(p + Vector3(2.4, 1.7, 3.6), p + Vector3(0.2, 0.7, 0.8))
	await photo("tenue_atelier")
	c.queue_free()
	m.local.camera.make_current()
	m.actions.interagir("panneau", sid)
	await photo("tenue_panneau")
	m.interface.panneau.fermer()
	m.local.fiche["usure"] = {"tete": 260.0, "gants": 1080.0, "pieds": 700.0}
	m.local.fiche["inv"][0]["u"] = 90
	m.local.fiche["inv"][1]["u"] = 130
	m.interface.ouvrir_menu("Sac")
	m.interface._montrer_objet({"id": "casque_cuir", "n": 1, "u": 260.0})
	await photo("tenue_vestiaire", 10)
	m.interface.fermer_menu()
	var coffre := m.structures.poser("coffre", Transform3D(Basis(), p + Vector3(2, 0, 1)))
	m.actions._ouvrir(m.local, "s:%d" % coffre)
	await photo("tenue_coffre")
	m.interface.fermer_menu()


func _sac() -> void:
	_remplir()
	await get_tree().create_timer(0.5).timeout
	m.interface.ouvrir_menu("Sac")
	m.interface._montrer_objet({"id": "machette", "n": 1})
	await photo("sac")


## Panneaux d'actions : à lancer après « base ».
func _panneaux() -> void:
	m.local.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	donner({"eau_sale": 2, "eau_propre": 1, "viande_crue": 6, "champignon": 3, "baies": 7, "bois": 20, "pierre": 12})
	m.local.fiche["inv"][2]["g"] = 4
	m.local.fiche["soif"] = 40.0
	for t: String in ["feu", "etabli", "lit", "coffre"]:
		var sid := m.structures.plus_proche(m.local.global_position, 40.0, t)
		if t == "etabli":
			m.structures.blesser(sid, 60.0)
		var q: Vector3 = m.structures.pieces[sid]["t"].origin
		aller(q + Vector3(0, 0, 2.2), q)
		await get_tree().create_timer(0.8).timeout
		m.actions.interagir("conteneur" if t == "coffre" else "panneau", "s:%d" % sid if t == "coffre" else sid)
		await photo("panneau_" + t)
		m.interface.panneau.fermer()
		m.interface.fermer_menu()


## Laisse passer du temps sans rien dessiner : bien plus rapide sans carte graphique.
## Demande --fixed-fps ; à retirer si le jeu utilise un jour des particules GPU.
func _patienter(duree: float) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(duree).timeout
	RenderingServer.render_loop_enabled = true


## Les onglets de l'établi et de la défense.
func _etabli() -> void:
	m.local.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	donner({"branche": 20, "corde": 6, "ferraille": 18, "lingot_fer": 6, "poudre": 9, "planche": 12, "cuir": 3, "bois": 20})
	var q := m.local.global_position + Vector3(3, 0, 0)
	q.y = m.gen.hauteur(q.x, q.z)
	var sid := m.structures.poser("etabli", Transform3D(Basis(), q))
	aller(q + Vector3(0, 0, 2.2), q)
	await _patienter(1.2)
	for c: String in ["Corps à corps", "Munitions", "Armes à feu"]:
		m.interface.panneau.montrer(sid)
		m.interface.panneau._choisir_onglet(c)
		await photo("etabli_" + c.to_lower().replace(" ", "_").replace("à", "a"))
	m.interface.panneau.fermer()
	for l: Array in [["Fabrication", "Arcs et arbalètes"], ["Construction", "Défense"]]:
		m.interface._cat[l[0]] = l[1]
		m.interface.ouvrir_menu(l[0])
		await photo("onglet_" + l[0].to_lower())
	m.interface.fermer_menu()


## Les raretés à l'établi, dans le sac et dans l'onglet Fabrication.
func _plans() -> void:
	var f := m.local.fiche
	f["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	donner({"lingot_fer": 40, "cuir": 12, "planche": 20, "branche": 20, "ferraille": 20})
	f["plans"] = {"epee": 3, "machette": 1, "sabre": 2, "couteau": 1}
	var q := m.local.global_position + Vector3(3, 0, 0)
	q.y = m.gen.hauteur(q.x, q.z)
	var sid := m.structures.poser("etabli", Transform3D(Basis(), q))
	aller(q + Vector3(0, 0, 2.2), q)
	await _patienter(1.2)
	ChoixRarete._choisis = {"epee": 3, "machette": 1}
	m.interface.panneau.montrer(sid)
	m.interface.panneau._choisir_onglet("Corps à corps")
	await photo("plans_etabli")
	m.interface.panneau.fermer()
	for k in 4:
		f["inv"][8 + k] = {"id": ["machette", "arc", "sabre", "epee"][k], "n": 1, "r": k, "u": 30 * k}
	f["inv"][12] = {"id": "plan", "n": 1, "p": "couteau", "r": 1}
	Actions._porter(f, "armure", {"id": "armure", "n": 1, "r": 2})
	m.actions.salir(m.local)
	m.interface._cat["Fabrication"] = "Corps à corps"
	m.interface._choix["Fabrication"] = "epee"
	m.interface.ouvrir_menu("Fabrication")
	await photo("plans_fabrication")
	m.interface.ouvrir_menu("Sac")
	m.interface._montrer_objet(f["inv"][11])
	await photo("plans_sac")
	m.interface.fermer_menu()


## Chaque piège prêt, puis en action.
func _pieges() -> void:
	m.ciel.heure = 10.0
	var p := m.local.global_position
	for k in 3000:
		p = Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		var h := m.gen.hauteur(p.x, p.z)
		if h > 4 and h < 20 and m.gen.normale(p.x, p.z).y > 0.997 and m.gen._libre(p.x, p.z, 40):
			break
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	for i in m.nature.autour(p, 12.0):
		m.nature.recolter(i)
	aller(p + Vector3(0, 0, 14), p)
	m.interface._hud.visible = false
	m.interface.panneau.fermer()
	var c := _cam(p, p + Vector3.FORWARD)
	var x := 0
	for type: String in ["barbeles", "pointes", "machoires", "balancier", "alarme", "fougasse", "mine_sol"]:
		var q := p + Vector3((x % 4) * 4.6 - 7.0, 0, -4.0 * (x / 4))
		x += 1
		q.y = m.gen.hauteur(q.x, q.z)
		var sid := m.structures.poser(type, m.structures._a_plat(type, Transform3D(Basis(), q)))
		c.look_at_from_position(q + (Vector3(1.6, 1.6, 2.6) if type != "balancier" else Vector3(2.6, 2.4, 5.5)) * (0.62 if type in ["machoires", "mine_sol"] else 1.0), q + Vector3.UP * (0.25 if type != "balancier" else 1.5))
		await _patienter(0.8)
		await photo("piege_" + type)
		if type in ["alarme"]:
			continue
		var z := m.entites.creer("zombie", {"type": "rodeur"}, q + Vector3(0, 0.2, -0.1) + (Vector3(1.4, 0, 0) if type == "fougasse" else Vector3.ZERO)) as Zombie
		z._penser = 1000.0
		z.pv = 400.0
		c.look_at_from_position(q + Vector3(2.8, 1.9, 4.2), q + Vector3.UP * 0.9)
		await _patienter(0.55)
		await photo("action_" + type, 2)
		await _patienter(0.6)
		m.entites.retirer(z.eid)
		if m.structures.pieces.has(sid):
			m.structures.detruire(sid)
	c.queue_free()
	m.interface._hud.visible = true


## Un jardin complet au soleil, puis sous la pluie, et les deux panneaux.
func _potager() -> void:
	var p := m.local.global_position
	for k in 3000:
		p = Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		var h := m.gen.hauteur(p.x, p.z)
		if h > 4 and h < 20 and m.gen.normale(p.x, p.z).y > 0.997 and m.gen._libre(p.x, p.z, 40):
			break
	for i in m.nature.autour(p, 12.0):
		m.nature.recolter(i)
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var x := 0
	var premier := 0
	for plante: String in DB.CULTURES:
		for e in 2:
			var q := m.structures.accrocher("potager", p + Vector3((x % 4) * 3.0 - 4.5, 0, (x / 4) * 3.0 - 3.0), 0.0)["t"] as Transform3D
			var sid := m.structures.poser("potager", q)
			m.structures.pieces[sid]["culture"] = {"plante": plante, "pousse": 1.0 if e == 1 else [0.1, 0.5, 0.8][x / 2 % 3], "eau": 90.0 if x != 4 else 0.0}
			m.cultures.montrer(m.structures.pieces[sid])
			premier = sid if premier == 0 else premier
			x += 1
	p.y = m.gen.hauteur(p.x, p.z)
	var r := p + Vector3(7.6, 0, 0)
	r.y = m.gen.hauteur(r.x, r.z)
	var cuve := m.structures.poser("recuperateur", Transform3D(Basis(Vector3.UP, 0.3), r))
	m.structures.pieces[cuve]["eau"] = 30.0
	m.cultures.montrer(m.structures.pieces[cuve])
	aller(p + Vector3(5.5, 0, 4.2), r)
	for mouille in [false, true]:
		for h in range(34, 2400):
			if h % 24 >= 10 and h % 24 <= 15 and (m.ciel.pluie_a(h) > 0.95 and m.ciel.pluie_a(h + 0.5) > 0.95 if mouille else m.ciel.pluie_a(h) == 0.0 and m.ciel.pluie_a(h + 0.5) == 0.0):
				m.ciel.regler(h / 24, h % 24)
				m.cultures._h = -1.0
				break
		m.ciel._pluie = 1.0 if mouille else 0.0
		m.interface._hud.visible = false
		var c := _cam(p + Vector3(5, 5.5, 11), p + Vector3(0.8, 0, 0))
		await get_tree().create_timer(1.5).timeout
		await photo("potager_pluie" if mouille else "potager")
		c.look_at_from_position(r + Vector3(1.8, 2.6, 3.2), r + Vector3(0, 1.0, 0))
		await photo("recuperateur_pluie" if mouille else "recuperateur")
		c.queue_free()
		m.interface._hud.visible = true
		m.local.camera.make_current()
	vider()
	donner({"graines_legumes": 3, "graines_ble": 2, "baies": 6, "gourde_vide": 1, "eau_propre": 1})
	await get_tree().create_timer(0.6).timeout
	await photo("jeu_pluie")
	m.actions.interagir("panneau", cuve)
	await photo("panneau_recuperateur")
	m.interface.panneau.fermer()
	m.structures.pieces[premier]["culture"]["plante"] = ""
	m.cultures.montrer(m.structures.pieces[premier])
	aller(m.structures.pieces[premier]["t"].origin + Vector3(-2, 0, 0), m.structures.pieces[premier]["t"].origin)
	await get_tree().create_timer(0.8).timeout
	m.actions.interagir("panneau", premier)
	await photo("panneau_potager")
	m.interface.panneau.fermer()


func vider() -> void:
	m.local.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)


func _autour() -> void:
	var p := m.local.global_position
	for i in m.gen.nat_type.size():
		if m.gen.nat_type[i] == "branche" and m.ramassage._nature(m.gen.nat_pos[i]).size() > 5:
			p = m.gen.nat_pos[i]
			break
	aller(p + Vector3(0, 0, 1), p)
	var c := Inventaire.vide(4)
	Inventaire.ajouter(c, "tissu", 3)
	Inventaire.ajouter(c, "cartouche", 12)
	m.entites.creer_sac(p + Vector3(1, 0, 0), c, "Objets au sol")
	await get_tree().create_timer(1.5).timeout
	await photo("autour_invite")
	m.actions.interagir("autour", 0)
	await photo("autour_liste")
	m.interface.tas.fermer()


## La liste des mondes et la confirmation, sur le vrai menu.
func _menu_mondes() -> void:
	m.enregistrer()
	var menu: Control = load("res://scenes/menu_principal.tscn").instantiate()
	var c := CanvasLayer.new()
	c.layer = 100
	add_child(c)
	c.add_child(menu)
	menu._choix_monde(false)
	await photo("menu_mondes")
	menu._confirmer_suppression("captures", false)
	await photo("menu_supprimer")
	c.queue_free()


## Dans une maison abandonnée de chaque région, devant un meuble.
func _grand_fouille() -> void:
	m.ciel.heure = 12.0
	var vus := {}
	for b: Dictionary in m.gen.batiments:
		var region: String = m.gen.milieu_en(b["pos"].x, b["pos"].z)
		var bat := Batiment.connu(b["t"])
		if vus.size() >= 3 or vus.has(b["t"]["type"]) or b["etat"] != "abandonnee":
			continue
		for k: int in bat.presents("abandonnee"):
			if bat.meubles[k]["nom"] in ["armoire", "cuisine", "commode", "bibliotheque", "rayonnage"]:
				vus[b["t"]["type"]] = true
				var t: Transform3D = Fouille._repere(b) * (bat.meubles[k]["t"] as Transform3D)
				m.paysage.preparer(b["pos"])
				aller(t * Vector3(0.3, 0, 1.6), t.origin, -0.15)
				RenderingServer.render_loop_enabled = false
				await get_tree().create_timer(1.5).timeout
				RenderingServer.render_loop_enabled = true
				await photo("fouille_%s_%s" % [region, b["t"]["type"]])
				if vus.size() == 1 and m.local.cible.has("id"):
					m.actions.interagir(m.local.cible["genre"], m.local.cible["id"])
					await photo("fouille_ouvert")
					m.interface.fermer_menu()
				break


## Appui long devant un établi : l'invite, puis la jauge.
func _detruire() -> void:
	m.ciel.heure = 12.0
	var p := m.local.global_position + Vector3(0, 0, -2.4)
	p.y = m.gen.hauteur(p.x, p.z)
	m.structures.poser("etabli", Transform3D(Basis(), p))
	aller(m.local.global_position, p, -0.25)
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(1.0).timeout
	RenderingServer.render_loop_enabled = true
	await photo("detruire_invite", 4)
	Input.action_press("interagir")
	await get_tree().physics_frame
	await get_tree().physics_frame
	m.local.maintien = 0.8
	await photo("detruire_jauge", 2)
	Input.action_release("interagir")


func _craft() -> void:
	m.interface.ouvrir_menu("Fabrication")
	m.interface._cat["Fabrication"] = "Armes"
	m.interface._maj_page()
	await photo("craft")


func _construction() -> void:
	m.interface.ouvrir_menu("Construction")
	await photo("construction")


func _regrets() -> void:
	var mado: Entite = m.entites.de_genre("pnj")[0]
	aller(mado.global_position + mado.avant() * 2.2, mado.global_position, -0.2)
	mado.blesser(999.0, m.local)
	m.regrets._ajouter({"cle": "bivouac:x", "nom": "Ansel", "genre": "annexe", "titre": "les services du bivouac", "lieu": "Bivouac du Vieux Pont", "jour": 3})
	m.regrets._ajouter({"cle": "demandeur:9", "nom": "Lucie", "genre": "annexe", "titre": "Apporter : Bois (10)", "lieu": "Sur les routes", "jour": 4})
	await get_tree().create_timer(1.2).timeout
	await photo("regrets_mort")
	m.interface.ouvrir_menu("Regrets")
	await photo("regrets")
	m.interface.fermer_menu()


func _carte() -> void:
	m.interface.ouvrir_menu("Carte")
	await photo("carte")
	m.interface.fermer_menu()


func _dialogue() -> void:
	m.ciel.heure = 9.0
	var mado: Entite = m.entites.de_genre("pnj")[0]
	aller(mado.global_position + mado.avant() * 2.2, mado.global_position, -0.08)
	m.actions._parler(m.local, mado)
	await photo("dialogue", 9)
	m.interface._dialogue.visible = false


## Gros plans pour vérifier les mains et les créatures.
func _cam(de: Vector3, vers: Vector3) -> Camera3D:
	var c := Camera3D.new()
	c.fov = 45
	m.add_child(c)
	c.look_at_from_position(de, vers)
	c.make_current()
	return c


func _main() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	var c := _cam(j.global_position + j.avant() * 2.4 + Vector3.UP * 1.3 - j.avant().cross(Vector3.UP) * -1.4, j.global_position + Vector3.UP * 1.0)
	j.set_physics_process(false)
	for id in ["hache_pierre", "torche", "arc", "fusil", "machette", "lance"]:
		j.tenir(id)
		j.viser = id in ["arc", "fusil"]
		for k in 20:
			j.animer(0.1)
		await photo("main_" + id, 5)
	c.queue_free()
	m.interface._hud.visible = true


func _portraits() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var p := m.local.global_position + Vector3(0, 0, 8)
	var i := 0
	for t in ["rodeur", "coureur", "brute", "loup"]:
		var q := p + Vector3(i * 1.7, 0, 0)
		q.y = m.gen.hauteur(q.x, q.z)
		var e := m.entites.creer("zombie" if t != "loup" else "animal", {"type": t}, q, 0.0)
		e.set_physics_process(false)
		e.action(e.clips["marche" if i % 2 == 0 else "attaque"], 1.0)
		i += 1
	_cam(p + Vector3(2.6, 2.0, 6.2), p + Vector3(2.6, 1.0, 0))
	await photo("portraits", 8)


## Image du menu principal (à faire après "base") : copier fond.jpg dans assets/fond_menu.jpg
func _fond() -> void:
	m.ciel.heure = 19.35
	m.interface._hud.visible = false
	var p := m.local.global_position
	m.local.lacet += 0.0
	var a := m.local.avant_camera()
	var c := _cam(p - a * 3.4 - a.cross(Vector3.UP) * 4.2 + Vector3.UP * 1.7, p + a * 6.0 - a.cross(Vector3.UP) * 3.4 + Vector3.UP * 1.9)
	c.fov = 62
	await photo("fond", 12)
	c.queue_free()


## Le camp et le village dans la même direction : leurs noms ne doivent pas se superposer.
func _boussole() -> void:
	m.ciel.heure = 10.0
	for i in m.gen.lieux.size():
		m.interface.carte.decouverts[i] = true
	var v: Vector3 = m.lieu("village")["pos"]
	var c: Vector3 = m.lieu("camp")["pos"]
	aller(v + (v - c).normalized() * 60.0, v, -0.1)
	await photo("boussole", 9)


## Une même vue de côté pour chaque posture du joueur.
func _postures() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	var p := j.global_position
	j.set_physics_process(false)
	j.tenir("hache_pierre")
	j.rotation.y = PI / 2
	j.lacet = j.rotation.y - PI
	var c := _cam(p + Vector3(0.8, 1.1, 3.0), p + Vector3(0, 0.85, 0))
	for cas: Array in [["debout", 0.0, false, ""], ["accroupi", 0.0, true, ""], ["accroupi_marche", 1.7, true, ""], ["marche", 1.9, false, ""], ["trot", 3.3, false, ""], ["course", 5.9, false, ""], ["recul", -1.9, false, ""], ["coup1", 0.0, false, "attaque"], ["coup2", 0.0, false, "-"], ["coup_fini", 0.0, false, "-"]]:
		j.accroupi = cas[2]
		if cas[3] == "attaque":
			j.action(j.clips["attaque"], 1.25)
		# Rien n'est dessiné pendant l'attente : lancer avec --fixed-fps 60 pour garder la bonne durée.
		RenderingServer.render_loop_enabled = false
		for k in 24 if cas[3] == "" else (9 if cas[0] != "coup_fini" else 60):
			j._avant = j.position - j.avant() * cas[1] / 60.0
			j.animer(1.0 / 60.0)
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await photo("p_" + cas[0], 1)
	c.queue_free()
	j.set_physics_process(true)
	m.interface._hud.visible = true


func _terrain_plat() -> Vector3:
	var mieux := Vector3.ZERO
	var note_min := INF
	for k in 6000:
		var p := Vector3(randf_range(-330, 330), 0, randf_range(-330, 330))
		if m.gen.hauteur(p.x, p.z) < 2.5 or not m.gen._libre(p.x, p.z, 20.0):
			continue
		var note := 0.0
		for a in 8:
			for r: float in [4.0, 12.0]:
				note += 1.0 - m.gen.normale(p.x + cos(a * TAU / 8) * r, p.z + sin(a * TAU / 8) * r).y
		if note < note_min:
			note_min = note
			mieux = p
	for i in m.nature.autour(mieux, 22.0):
		m.nature.recolter(i)
	return mieux


## Chaque véhicule de profil et de trois quarts, avec son conducteur.
func _vehicules() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var p := _terrain_plat()
	for type: String in DB.VEHICULES if not "deux_roues" in voulues else (["velo"] if "velo" in voulues else ["velo", "scooter", "moto"]):
		p.y = m.gen.hauteur(p.x, p.z)
		var v := m.garage.creer(type, p + Vector3.UP * 0.05, 0.0, {"couleur": 0, "carburant": 5.0})
		m.actions.teleporter(m.local, p + Vector3(v.def["boite"].x / 2.0 + 0.7, 0.2, 0))
		m.garage.monter(m.local, v)
		var r: float = maxf(v.def["boite"].z * 0.95, 2.0)
		var milieu := v.global_position + Vector3(0, v.taille * (0.55 if v.ferme() else 0.8), v.def.get("boite_z", 0.0))
		for vue: Array in [["profil", Vector3(-1.6, 0.25, 0.0)], ["quart", Vector3(1.0, 0.45, 1.25)]]:
			var c := _cam(milieu + (vue[1] as Vector3) * r, milieu)
			v.forcer = {"gaz": 0.0} if vue[0] == "quart" else {"gaz": 0.0, "dir": 0.6}
			RenderingServer.render_loop_enabled = false
			for k in 25:
				await get_tree().physics_frame
			RenderingServer.render_loop_enabled = true
			await photo("veh_%s_%s" % [type, vue[0]], 2)
			c.queue_free()
		m.garage.liberer(m.local)
		m.entites.retirer(v.eid)
	m.interface._hud.visible = true


## En route, vu par la caméra du joueur.
func _conduite() -> void:
	m.ciel.heure = 17.5
	var p := _terrain_plat()
	for type: String in ["velo", "moto", "voiture", "helico"]:
		if "un" in voulues and not type in voulues:
			continue
		p.y = m.gen.hauteur(p.x, p.z)
		var v := m.garage.creer(type, p + Vector3.UP * 0.05, 0.6, {"couleur": 0, "carburant": 5.0})
		for i in m.nature.autour(p, 14.0) + m.nature.autour(p + v.global_basis.z * 20.0, 14.0):
			m.nature.recolter(i)
		m.actions.teleporter(m.local, p + Vector3(v.def["boite"].x / 2.0 + 0.7, 0.2, 0))
		m.garage.monter(m.local, v)
		v.phares = true
		v.forcer = {"gaz": 1.0, "dir": 0.25} if type != "helico" else {"haut": 1.0, "gaz": 0.4}
		RenderingServer.render_loop_enabled = false
		for k in 110 if type != "helico" else 420:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		await photo("route_" + type, 3)
		m.garage.liberer(m.local)
		m.entites.retirer(v.eid)


func _grand_aerodrome() -> void:
	var l := m.lieu_par_id("aerodrome_1")
	var b := Basis(Vector3.UP, l["axe"])
	await _vue(l["pos"] + b * Vector3(-22, 0, -95), l["pos"] + b * Vector3(12, 2, 0), 16.0, "grand_aerodrome", 10.0)
	await _vue(l["pos"] + b * Vector3(8, 0, -58), l["pos"] + b * Vector3(22, 1.6, -34), 2.6, "grand_aero_avion", 10.0)
	await _vue(l["pos"] + b * Vector3(12, 0, 16), l["pos"] + b * Vector3(24, 1.6, 36), 2.6, "grand_aero_helico", 10.0)


## Déroulé des gestes : une image à chaque temps fort.
func _gestes() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	var p := j.global_position
	j.set_physics_process(false)
	j.rotation.y = PI / 2
	j.lacet = j.rotation.y - PI
	var c := _cam(p + Vector3(1.9, 1.35, 2.9), p + Vector3(0.1, 1.0, 0))
	for cas: Array in [["hache_pierre", "attaque"], ["pioche_pierre", "attaque"], ["lance", "attaque"], ["machette", "attaque"], ["machette", "attaque"], ["eau_propre", "manger"], ["torche", "ramasser"], ["fusil", "vise"], ["arc", "vise"], ["", "nage"], ["", "roulade"]]:
		j.tenir(cas[0])
		await _avancer(j, 0.6)
		var i := 0
		if cas[1] in ["vise", "nage", "roulade"]:
			j.viser = cas[1] == "vise"
			j.etat = cas[1] if cas[1] != "vise" else "repos"
		else:
			j.geste(cas[1])
		var nom := "%s_%s%s" % [cas[0], cas[1], "_b" if j._geste == "revers" else ""]
		for t: float in [0.17, 0.11, 0.07, 0.2]:
			await _avancer(j, t if cas[1] != "vise" else 0.3)
			await photo("g_%s_%d" % [nom, i], 1)
			i += 1
		j.viser = false
		j.etat = "repos"
	c.queue_free()
	j.set_physics_process(true)
	m.interface._hud.visible = true


func _avancer(e: Entite, duree: float) -> void:
	RenderingServer.render_loop_enabled = false     # à lancer avec --fixed-fps 60
	for k in roundi(duree * 60.0):
		e.animer(1.0 / 60.0)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


## Chaque arme en main, au repos, en joue, au tir et en rechargement.
func _armes() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	var p := j.global_position
	j.set_physics_process(false)
	j.rotation.y = PI / 2
	j.lacet = j.rotation.y - PI
	var c := _cam(p + Vector3(1.6, 1.35, 2.5), p + Vector3(0.25, 1.1, 0))
	var ids := DB.OBJETS.keys().filter(func(x): return DB.OBJETS[x]["type"] in ["tir", "jet", "arme"])
	var lot := OS.get_environment("LOT").split("/")       # LOT=0/3 : un tiers des armes, pour lancer trois copies à la fois
	for i in ids.size():
		if lot.size() == 2 and i % lot[1].to_int() != lot[0].to_int():
			continue
		var id: String = ids[i]
		var o: Dictionary = DB.OBJETS[id]
		if OS.has_environment("GENRE") and not o["type"] in OS.get_environment("GENRE").split(","):
			continue
		j.tenir(id)
		await _avancer(j, 0.6)
		await photo("a_%s_repos" % id, 1)
		if o["type"] == "arme" and not o.has("moteur"):
			j.geste("attaque")
			await _avancer(j, 0.17 / o.get("rythme", 1.0))
			await photo("a_%s_arme" % id, 1)
			await _avancer(j, 0.11 / o.get("rythme", 1.0))
			await photo("a_%s_coup" % id, 1)
			await _avancer(j, 0.6)
			continue
		j.viser = true
		await _avancer(j, 0.35)
		await photo("a_%s_joue" % id, 1)
		if o["type"] == "tir":
			if o.has("vitesse") and o["vitesse"] == 0.0 and not o.has("jet_feu"):
				m.combat._coup_de_feu(j.eid, id, PackedVector3Array([j.global_position + j.avant() * 30.0 + Vector3.UP]), PackedByteArray([2]))
			else:
				j.geste("tir")
			await _avancer(j, 0.03 if not o.has("jet_feu") else 0.2)
			await photo("a_%s_tir" % id, 1)
			j.viser = false
			if o.has("chargeur"):
				j.geste("recharger", 1.0)
				await _avancer(j, 0.5)
				await photo("a_%s_recharge" % id, 1)
				await _avancer(j, 0.6)
		elif o.has("moteur"):
			j.geste("moteur")
			await _avancer(j, 0.12)
			await photo("a_%s_moteur" % id, 1)
		j.viser = false
	c.queue_free()
	j.set_physics_process(true)
	m.interface._hud.visible = true


## Explosion, flammes, fumée, viseur et lunette, vus par le joueur.
func _feu() -> void:
	m.ciel.heure = 11.0
	var j := m.local
	var p := j.global_position + j.avant_camera().rotated(Vector3.UP, 0.25) * 11.0
	p.y = m.gen.hauteur(p.x, p.z)
	m.effets.explosion(p, 6.5)
	for k in 4:
		await _laisser([0.05, 0.15, 0.4, 0.8][k])
		await photo("f_explosion_%d" % k, 2)
	m.effets.brasier(p, 3.6, 3.0)
	await _laisser(1.2)
	await photo("f_molotov", 2)
	m.effets.fumee(p + j.avant_camera().cross(Vector3.UP) * 6.0, 6.0, 6.0)
	await _laisser(2.0)
	await photo("f_fumee", 2)
	donner({"grenade": 3, "fusil_precision": 1, "balle_fusil": 20, "fusil_assaut": 1})
	for id: String in ["grenade", "fusil_assaut", "fusil_precision"]:
		for k in DB.TAILLE_INVENTAIRE:
			if j.fiche["inv"][k] != null and j.fiche["inv"][k]["id"] == id:
				var tmp = j.fiche["inv"][0]
				j.fiche["inv"][0] = j.fiche["inv"][k]
				j.fiche["inv"][k] = tmp
		m.actions.choisir(0)
		Input.action_press("viser")
		await _laisser(1.5)
		await photo("f_vise_" + id, 2)
		Input.action_release("viser")
		await _laisser(0.5)


## Laisse le jeu tourner sans dessiner (à lancer avec --fixed-fps 60).
func _laisser(duree: float) -> void:
	RenderingServer.render_loop_enabled = false
	for k in roundi(duree * 60.0):
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


## Gros plan des deux mains, vues de chaque côté. IDS=fusil,lance pour choisir.
func _mains() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	j.set_physics_process(false)
	j.rotation.y = PI / 2
	j.lacet = j.rotation.y - PI
	var ids := OS.get_environment("IDS").split(",") if OS.has_environment("IDS") else PackedStringArray(["machette", "hache_fer", "torche", "lance", "eau_propre", "grenade", "arc", "pistolet", "fusil", "fusil_assaut", "mitrailleuse", "tronconneuse"])
	var c := _cam(j.global_position + Vector3(1, 1, 1), j.global_position)
	c.fov = 34
	var haut := func(): return DB.OBJETS[j.objet_main]["type"] in ["tir", "jet"]
	for id in ids:
		j.tenir(id)
		for pose: String in ["repos", "joue"]:
			j.viser = pose == "joue" and haut.call()
			if pose == "joue" and not haut.call():
				j.geste("moteur" if DB.OBJETS[id].has("moteur") else "attaque")
			await _avancer(j, 1.0 if j.viser or pose == "repos" else 0.26)
			var p: Vector3 = (j._attache.global_position + (j._attache_g.global_position if j.viser else j._attache.global_position)) / 2.0
			for cote: float in [1.0, -1.0]:
				c.look_at_from_position(p + Vector3(0.45, 0.25, 1.15 * cote), p + Vector3(0.1, 0, 0))
				await photo("m_%s_%s_%s" % [id, pose, "d" if cote > 0.0 else "g"], 1)
			await _avancer(j, 0.8 if not j.viser else 0.0)
	c.queue_free()
	j.set_physics_process(true)
	m.interface._hud.visible = true


## Zombies en chasse, qui frappent, encaissent et tombent.
func _morts() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	m.entites.set_physics_process(false)      # sinon l'IA est réveillée près du joueur
	m.entites.set_process(false)
	var p := m.local.global_position + Vector3(0, 0, 10)
	var zs := []
	var i := 0
	for t in ["rodeur", "coureur", "brute"]:
		var q := p + Vector3(i * 2.0, 0, 0)
		q.y = m.gen.hauteur(q.x, q.z)
		var z := m.entites.creer("zombie", {"type": t}, q, 0.5) as Zombie
		z.set_physics_process(false)
		zs.append(z)
		i += 1
	var c := _cam(p + Vector3(2.0, 2.0, 7.0), p + Vector3(2.0, 1.0, 0))
	for cas: Array in [["repos", 0.5], ["course", 0.6], ["frappe", 0.27], ["frappe2", 0.13], ["touche", 0.08], ["mort", 0.5], ["mort2", 0.9]]:
		RenderingServer.render_loop_enabled = false
		for z: Zombie in zs:
			z.etat = {"course": "course", "mort": "mort", "mort2": "mort"}.get(cas[0], "repos")
			z.mort = z.etat == "mort"
			if cas[0] == "frappe":
				z.geste("attaque")
			if cas[0] == "touche":
				z.encaisser(-z.avant(), 1.0)
				m.effets.sang(z.global_position + Vector3.UP * 1.1, Color(0.25, 0.32, 0.08), -z.avant())
		for k in roundi(cas[1] * 60.0):
			for z: Zombie in zs:
				if cas[0] == "course":
					z._avant = z.position - z.avant() * z.def["course"] / 60.0
				z.animer(1.0 / 60.0)
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await photo("z_" + cas[0], 2)
	c.queue_free()
	for z: Zombie in zs:
		m.entites.retirer(z.eid)
	m.entites.set_physics_process(true)
	m.entites.set_process(true)
	m.interface._hud.visible = true


## Un coup dans un arbre, un rocher, un zombie, et une course dans l'eau.
func _impacts() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	for cas: Array in [["arbre", "hache_pierre"], ["rocher", "pioche_pierre"]]:
		var choisi := -1
		for i in m.gen.nat_type.size():
			if m.gen.nat_type[i] == cas[0] and m.gen.nat_pos[i].y > 2.0 and m.nature.autour(m.gen.nat_pos[i], 7.0, ["arbre", "rocher", "buisson"]).size() == 1:
				choisi = i
				break
		if choisi < 0:
			continue
		var a := m.gen.nat_pos[choisi]
		aller(a + Vector3(-1.5, 0, 0), a)
		j.set_physics_process(false)
		j.tenir(cas[1])
		var c := _cam(a + Vector3(-0.7, 1.9, 4.6), a + Vector3(-0.5, 1.2, 0))
		await _avancer(j, 0.6)
		j.geste("attaque")
		await _avancer(j, 0.28)
		m.nature._secouer(choisi, j.global_position)
		for k in 5:
			j.animer(1.0 / 60.0)
			await get_tree().process_frame
		await photo("i_" + cas[0], 1)
		if cas[0] == "arbre":
			m.nature.recolter(choisi, j.global_position)
			c.look_at_from_position(a + Vector3(2.0, 2.4, 9.0), a + Vector3(2.0, 1.5, 0))
			for k in 105:
				await get_tree().process_frame
			await photo("i_chute", 1)
		c.queue_free()
		j.set_physics_process(true)
	m.interface._hud.visible = true


## Vue libre dans la ville : heure, caméra et point visé en mètres autour du centre.
func _vue_ville(nom: String, heure: float, de: Vector3, vers: Vector3, attente := 8) -> void:
	m.ciel.heure = heure
	var c := _cam(m.gen.ville.centre + de, m.gen.ville.centre + vers)
	c.fov = 62
	await photo("v_" + nom, attente)
	c.queue_free()


func _entrer_en_ville(heure: float) -> void:
	m.ciel.heure = heure
	m.interface._hud.visible = false
	aller(m.gen.ville.centre + Vector3(0, 0, 18), m.gen.ville.centre)
	m.local.modele.visible = false
	m.local.en_cage = true
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(1.6).timeout
	RenderingServer.render_loop_enabled = true


func _ville() -> void:
	await _entrer_en_ville(9.5)
	await _vue_ville("haut", 9.5, Vector3(95, 62, 105), Vector3(0, 0, 5))
	await _vue_ville("loin", 9.5, Vector3(125, 95, 150), Vector3(0, 0, 5))
	await _vue_ville("place", 9.6, Vector3(16, 1.8, 13), Vector3(-6, 3.0, -8))
	await _vue_ville("gens", 9.8, Vector3(-4, 1.7, -14.5), Vector3(-10, 1.0, -7))
	await _vue_ville("rue", 9.7, Vector3(66, 1.8, 1.5), Vector3(20, 3.0, -1))
	await _vue_ville("halle", 10.0, Vector3(-2.5, 1.8, 9.5), Vector3(-14, 1.4, 7))
	await _vue_ville("porte", 16.0, Vector3(1.5, 2.0, 77), Vector3(-0.5, 3.6, 40))
	await _vue_ville("ruelle", 16.0, Vector3(-12, 1.8, 34), Vector3(-60, 3.0, 33))
	await _vue_ville("champs", 16.2, Vector3(-34, 4.0, 60), Vector3(-56, 0, 44))


func _interieurs() -> void:
	await _entrer_en_ville(9.5)
	var vus := {}
	for t in m.gen.ville.terrains:
		var i := m.gen.ville.terrains.find(t)
		if vus.has(t["type"]) or m.ville.etats[i][0] != "habitee":
			continue
		vus[t["type"]] = true
		var b := m.ville._plans[i]
		var r := m.gen.ville.repere(t)
		var z := b.p / 2 - 0.75
		if t["etages"] > 1 and t["type"] in ["maison", "immeuble", "taverne"]:
			await _vue_ville("e_" + t["type"], 11.0, r * Vector3(-b.l / 2 + 1.0, b.y_etage(1) + 1.9, z) - m.gen.ville.centre, r * Vector3(b.l / 4, b.y_etage(1) + 0.5, -b.p / 4) - m.gen.ville.centre, 8)
		await _vue_ville("i_" + t["type"], 11.0, r * Vector3(-b.l / 2 + 0.8, 2.0, z) - m.gen.ville.centre, r * Vector3(b.l / 4, 0.6, -b.p / 4) - m.gen.ville.centre, 8)


func _ville_nuit() -> void:
	await _entrer_en_ville(20.5)
	await _vue_ville("nuit_place", 20.5, Vector3(16, 1.8, 13), Vector3(-6, 3.0, -8))
	await _vue_ville("nuit_rue", 20.6, Vector3(66, 1.8, 1.5), Vector3(20, 3.0, -1))


## Une maison à vendre, puis achetée et meublée.
func _logis() -> void:
	await _entrer_en_ville(11.0)
	var v := m.ville
	var i: int = range(v.etats.size()).filter(func(x): return v.etats[x][0] == "vente" and v.plan.terrains[x]["type"] == "petite_maison")[0]
	var b: Batiment = v._plans[i]
	var r := v.plan.repere(v.plan.terrains[i])
	m.interface._hud.visible = true
	m.local.fiche["argent"] = 2500
	m.actions.teleporter(m.local, r * Vector3(b.porte.x + 0.4, 0.2, b.p / 2 + 1.9))
	var face := r * Vector3(b.porte.x, 0, 0)
	m.local.lacet = atan2(-(face.x - m.local.global_position.x), -(face.z - m.local.global_position.z))
	m.local.rotation.y = m.local.lacet + PI
	await get_tree().create_timer(2.0).timeout
	await photo("logis_vente", 9)
	v.acheter_maison(m.local, i)
	await get_tree().create_timer(1.0).timeout
	m.actions.teleporter(m.local, r * (v._pied_panneau(b) + Vector3(-0.7, 0.2, 1.1)))
	await get_tree().create_timer(1.0).timeout
	await photo("logis_achete", 9)
	v.ouvrir_panneau(m.local, i)
	m.interface.ecriteau._champ.text = "Chez Max, défense d'entrer sans blob"
	await photo("logis_saisie", 9)
	m.interface.ecriteau._finir()
	await photo("logis_panneau", 9)
	m.local.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	var k := 0
	for o: String in ["bois", "pierre", "planche", "fibre", "corde", "ferraille", "branche"]:
		m.local.fiche["inv"][k] = {"id": o, "n": 200}
		k += 1
	m.actions.teleporter(m.local, r * Vector3(b.porte.x, 0.2, b.p / 2 - 1.6))
	for x: Array in [["lit", -9, -9, 0.0], ["coffre", 9, -9, 0.0], ["etabli", 1, -9, 0.0], ["couture", 9, 0.5, -PI / 2]]:
		m.actions.construire(x[0], v.caler(i, x[0], r * Transform3D(Basis(Vector3.UP, x[3]), Vector3(x[1], 0, x[2]))))
	await _vue_ville("logis_dedans", 11.0, r * Vector3(-b.l / 2 + 0.7, 2.2, b.p / 2 - 0.7) - m.gen.ville.centre, r * Vector3(b.l / 4, 0.4, -b.p / 4) - m.gen.ville.centre, 8)


## Le coffre de la mairie, les postes de travail et les boutiques d'une ville à soi.
func _gestion() -> void:
	await _entrer_en_ville(10.0)
	var v := m.ville
	m.local.en_cage = false
	v.mairie.prendre(m.local.ident, "Essai.")
	for k in 5:
		var d := Blob.neuf()
		d.merge({"maitre": m.local.ident, "ordre": "suivre"})
		m.entites.creer("blob", d, m.local.global_position + Vector3(k - 2, 0.3, 2))
	for x in ["forgeron", "forgeron", "marchand", "fermier"]:
		v.mairie.affecter_blob(x, true)
	v.societe.deposer("minerai_cuivre", 60)
	v.societe.deposer("lingot_cuivre", 24)
	v.mairie.regler("commande", "lingot_cuivre")
	var i: int = range(v.plan.terrains.size()).filter(func(x): return v.plan.terrains[x]["type"] == "mairie")[0]
	var r := v.plan.repere(v.plan.terrains[i])
	var ou := v._place_coffre(v._plans[i])
	m.interface._hud.visible = true
	m.actions.teleporter(m.local, r * (ou + Vector3(-0.5, 0.1, -1.3)))
	var vers := r * ou - m.local.global_position
	m.local.lacet = atan2(-vers.x, -vers.z)
	m.local.rotation.y = m.local.lacet + PI
	await get_tree().create_timer(1.0).timeout
	await photo("gestion_mairie", 9)
	v.ouvrir_coffre(m.local)
	for x in ["Coffre", "Travail", "Commerce", "Vue d'ensemble"]:
		m.interface.page_royaume._rayon = x
		m.interface.page_royaume._hash = 0
		await photo("gestion_" + x.left(3).to_lower(), 9)
	m.interface.fermer_menu()


func _registre() -> void:
	await _entrer_en_ville(10.0)
	m.interface._hud.visible = true
	m.interface.montrer_registre(m.ville.societe.resume())
	await photo("v_registre", 9)
	m.interface._registre.visible = false


## Le coin du marché, avec Léonie et Gustave.
func _marche() -> void:
	m.ciel.heure = 10.5
	var v: Vector3 = m.lieu("village")["pos"]
	aller(v + Vector3(3.5, 0, -3.5), v + Vector3(4.2, 0, -12), -0.1)
	await get_tree().create_timer(1.5).timeout
	await photo("marche", 6)
	m.interface._hud.visible = false
	var c := _cam(v + Vector3(6, 26, -4), v + Vector3(3, 0, -9))
	await photo("marche_dessus", 4)
	c.queue_free()
	m.interface._hud.visible = true


func _exemple(t: String, yeux: int, p: Vector3, d := {}) -> Blob:
	p.y = m.gen.hauteur(p.x, p.z) + 0.1
	var x := {"nom": LangueBlob.nom(), "teinte": t, "yeux": yeux, "antennes": 1 + yeux % 2, "taille": 1.0, "don": "bois", "zone": p}
	x.merge(d, true)
	return m.entites.creer("blob", x, p, m.local.lacet)


## Un groupe de blobs, sous tous les angles.
func _blobs() -> void:
	m.ciel.heure = 15.5
	var p := m.local.global_position
	for k in 600:
		p = Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		if m.gen.hauteur(p.x, p.z) > 3 and m.gen.normale(p.x, p.z).y > 0.99 and m.gen._libre(p.x, p.z, 40) and m.nature.autour(p, 9.0, ["arbre", "rocher"]).is_empty():
			break
	aller(p, p + Vector3(4, 0, 6), -0.16)
	var f := m.local.avant_camera()
	var d := f.cross(Vector3.UP)
	var i := 0
	for x: Array in [["violet", 1], ["vert", 2], ["orange", 3], ["bleu", 1], ["rose", 2]]:
		var b := _exemple(x[0], x[1], p + f * (3.0 + (i % 2) * 0.9) + d * (i - 1.6) * 1.05)
		b.changer_ordre("suivre", b.global_position)
		b.set_physics_process(false)
		b.etat = ["repos", "salue", "repos", "course", "assomme"][i]
		b.rotation.y = m.local.lacet + randf_range(-0.4, 0.4)
		for k in 60:
			b.corps.animer(1.0 / 60.0, b.etat, 3.0, 0)
		if i in [0, 1]:
			b.dire(["Blob ?", "Blob blob !"][i])
			b.corps.animer(0.1, b.etat, 0.0, 0)
			b._bulle.scale = Vector3.ONE
		i += 1
	await photo("blobs", 6)


## Chacun son métier, en gros plan.
func _travail() -> void:
	m.ciel.heure = 11.0
	for b in m.entites.de_genre("blob"):
		if b.global_position.distance_to(m.local.global_position) < 40.0:
			m.entites.retirer(b.eid)
	var p := m.local.global_position + m.local.avant_camera() * 5.0
	var i := 0
	for x: Array in [["orange", 1, "bois", "frappe", 0], ["bleu", 2, "mine", "frappe", 0], ["jaune", 3, "cueillette", "cueille", 1], ["gris", 1, "atelier", "repos", 0], ["vert", 2, "entretien", "salue", 2], ["violet", 1, "jardin", "cueille", 1], ["rose", 2, "elevage", "repos", 0], ["orange", 3, "tout", "repos", 0]]:
		var b := _exemple(x[0], x[1], p + Vector3((i - 3.5) * 1.1, 0, 0.4 * (i % 2)), {"maitre": m.local.ident, "ordre": x[2]})
		b.set_physics_process(false)
		b.rotation.y = 0.5 - i * 0.14
		for k in 70:
			b.corps.animer(1.0 / 60.0, x[3], 1.4, x[4])
		i += 1
	m.interface._hud.visible = false
	var c := _cam(p + Vector3(0, 1.7, 7.0), p + Vector3(0, 0.6, 0))
	await photo("travail", 6)
	c.queue_free()
	m.interface._hud.visible = true
	m.interface.ouvrir_menu("Blobs")
	await photo("page_blobs", 5)
	m.interface.fermer_menu()
	m.interface.ordres.ouvrir(m.entites.blobs_de(m.local.ident)[0])
	await photo("ordres_blob", 5)
	m.interface.ordres.fermer()


## La boutique de blobs, l'enclos d'animaux, les étals et l'auberge de Hauteroche.
func _boutiques() -> void:
	await _entrer_en_ville(10.0)
	m.ville._placer_tous()
	await get_tree().create_timer(2.5).timeout
	var o := m.gen.ville.centre
	var b := m.ville.repere_boutique()
	var p := m.ville.repere_parc()
	await _vue_ville("boutique", 10.0, b * Vector3(1.8, 1.9, 6.5) - o, b * Vector3(-0.2, 1.3, -0.5) - o)
	await _vue_ville("cages", 10.0, b * Vector3(1.0, 1.6, 2.0) - o, b * Vector3(-0.4, 1.0, -1.7) - o)
	await _vue_ville("parc", 10.0, p * Vector3(-5.5, 2.4, 6.5) - o, p * Vector3(0.3, 0.8, 0) - o)
	await _vue_ville("boutique_dos", 10.0, b * Vector3(-3.0, 2.0, -8.0) - o, b * Vector3(0, 1.5, 0) - o)
	await _vue_ville("etals", 10.0, Vector3(-2.5, 1.9, 9.5), Vector3(-14, 1.4, 7))
	await _vue_ville("etals_haut", 10.0, Vector3(-2, 9, 18), Vector3(-10, 1.0, 4))
	await _vue_ville("place_commerces", 10.0, Vector3(4, 7, 26), Vector3(6, 1.0, 4))
	for i in m.gen.ville.terrains.size():
		if m.gen.ville.terrains[i]["type"] == "taverne":
			var t: Batiment = m.ville.batiment(i)
			var r := m.gen.ville.repere(m.gen.ville.terrains[i])
			var c: Dictionary = t.places.filter(func(x): return x["meuble"] == "comptoir")[0]
			var face := Basis(Vector3.UP, c["rot"]) * Vector3.BACK
			await _vue_ville("aubergiste", 10.0, r * (c["pos"] + face * 3.2 + Vector3.UP * 1.7) - o, r * (c["pos"] + Vector3.UP * 1.1) - o)
			await _vue_ville("chambres", 10.0, r * Vector3(-t.l / 2 + 1.0, t.y_etage(1) + 1.9, t.p / 2 - 0.75) - o, r * Vector3(t.l / 4, t.y_etage(1) + 0.5, -t.p / 4) - o)
			break
	m.interface._hud.visible = true
	m.local.fiche["argent"] = 640
	_remplir()
	for x: Citoyen in m.entites.de_genre("citoyen"):
		var g := m.ville.commerce_de(x)
		if g in ["armes", "blobs", "animaux", "auberge"]:
			m.actions.teleporter(m.local, x.global_position + x.avant() * 1.6)
			await get_tree().create_timer(0.4).timeout
			m.commerce.ouvrir(m.local, m.gen.ville.id, "", g, x.nom)
			await photo("ui_" + g, 6)
			if g == "auberge":
				m.interface.commerce._rayon = "Passer la nuit"
				m.interface.commerce._afficher()
				await photo("ui_chambres", 6)
			m.interface.commerce.fermer()


## Le métier « blober » : le maquillage, le client, et la fenêtre où il n'y a rien à voir.
func _blober() -> void:
	await _entrer_en_ville(10.0)
	m.ville._placer_tous()
	await get_tree().create_timer(1.0).timeout
	var o := m.gen.ville.centre
	var b := _exemple("vert", 2, o + Vector3(0, 0.3, 14), {"maitre": m.local.ident, "niveau": 2})
	m.actions.ordonner_blob(b.eid, "blober")
	b.client_dans = 900.0
	b._t = 900.0
	await get_tree().create_timer(0.5).timeout
	b.rotation.y = 0.0
	await _vue_ville("clown", 10.0, b.global_position + Vector3(0.5, 1.0, 1.7) - o, b.global_position + Vector3(0, 0.55, 0) - o)
	await _vue_ville("clown_cote", 10.0, b.global_position + Vector3(1.6, 1.0, 0.3) - o, b.global_position + Vector3(0, 0.55, 0) - o)
	b._t = 0.0
	b.client_dans = 0.0
	while not m.blobage.scenes.has(b.eid):
		await get_tree().process_frame
	var s: Dictionary = m.blobage.scenes[b.eid]
	var c: Citoyen = m.entites.liste[s["c"]]
	await get_tree().create_timer(0.7).timeout
	var cote := (b.global_position - c.global_position).normalized().rotated(Vector3.UP, PI / 2)
	await _vue_ville("attrape", 10.0, c.global_position + cote * 3.4 + Vector3.UP * 1.6 - o, c.global_position + Vector3.UP * 1.3 - o, 2)
	while s["etape"] == "approche":
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	await _vue_ville("porte", 10.0, c.global_position + c.avant().rotated(Vector3.UP, 0.7) * 3.4 + Vector3.UP * 1.6 - o, c.global_position + Vector3.UP * 1.1 - o, 2)
	c.placer_au_but(c.but)
	c.pas = c.chemin.size()
	while s["etape"] != "dedans":
		await get_tree().process_frame
	s["fin"] = 9000.0
	var i: int = s["lot"]
	var t := m.gen.ville.repere(m.gen.ville.terrains[i])
	var plan: Batiment = m.ville.batiment(i)
	var n: Vector3 = m.blobage._nuages[b.eid].global_position
	var q := t.affine_inverse() * n
	var nuage: Node3D = m.blobage._nuages[b.eid]
	await get_tree().create_timer(2.0).timeout
	while nuage._porte.get_child_count() == 0:
		await get_tree().process_frame
	await _vue_ville("maison", 10.0, t * Vector3(plan.porte.x + 2.0, 2.0, plan.p / 2 + 7.5) - o, t * Vector3(0, 1.8, plan.p / 2) - o)
	for w: Dictionary in plan.murs:
		if w["ext"] and w["y"] < 1.0:
			var u: Vector2 = (w["b"] - w["a"]).normalized()
			for f: Dictionary in w["ouv"]:
				if f["genre"] == "fenetre":
					var x: Vector2 = w["a"] + u * (f["x"] if f["x"] < f["l"] else f["x"])
					var p := Vector3(x.x, 1.65, x.y)
					if Vector2(p.x - q.x, p.z - q.z).length() < 3.0:
						var de := p + (p - Vector3(q.x, 1.65, q.z)).normalized() * 0.9
						await _vue_ville("fenetre_%d" % int(f["x"] * 10), 10.0, t * de - o, n - o)
	await _vue_ville("dedans", 10.0, t * (q + Vector3(1.9 if q.x < 0 else -1.9, 0.6, -1.2)) - o, n - o)


## Les blobs qui vivent en ville, et le dialogue quand on va blober.
func _blobs_ville() -> void:
	await _entrer_en_ville(10.0)
	m.ville._placer_tous()
	await get_tree().create_timer(12.0).timeout
	await _vue_ville("blobs_place", 10.0, Vector3(4, 5, 24), Vector3(0, 0.5, 4))
	await _vue_ville("blobs_rue", 10.0, Vector3(16, 1.8, 13), Vector3(-6, 1.0, -4))
	while m.blobage.scenes.is_empty():
		await get_tree().process_frame
	var eid: int = m.blobage.scenes.keys()[0]
	var c: Citoyen = m.entites.liste[m.blobage.scenes[eid]["c"]]
	var b: Blob = m.entites.liste[eid]
	await get_tree().create_timer(3.0).timeout
	var o := m.gen.ville.centre
	var cote := (b.global_position - c.global_position).normalized().rotated(Vector3.UP, PI / 2)
	await _vue_ville("blobs_dialogue", 10.0, c.global_position + cote * 3.2 + Vector3.UP * 1.6 - o, c.global_position + Vector3.UP * 1.3 - o, 2)
	b = m.entites.blobs_de("@" + m.ville.plan.id).filter(func(x): return x.ordre == "blober" and not m.blobage.scenes.has(x.eid))[0]
	b.prendre_chemin(PackedVector3Array())
	b.client_dans = 90.0
	m.local.en_cage = false
	m.actions.teleporter(m.local, b.global_position + Vector3(0, 0.1, 1.6))
	m.local.lacet = 0.0
	await get_tree().create_timer(0.5).timeout
	m.actions.interagir("blob", b.eid)
	m.interface._dialogue_suivant()
	await photo("blober_joueur", 6)
	m.interface._repondre(0)
	m.interface._dialogue_suivant()
	await photo("blober_choix", 6)
	m.interface._repondre(2)
	await get_tree().create_timer(3.0).timeout
	await photo("blober_flou", 2)


func _commerce() -> void:
	m.local.fiche["argent"] = 640
	_remplir()
	var b: Pnj = m.entites.de_genre("pnj").filter(func(x): return x.donnees.get("genre", "") == "primeur")[0]
	aller(b.global_position + Vector3(0, 0, 2.8), b.global_position)
	_exemple("rose", 2, b.global_position + Vector3(-1.5, 0, 3.5), {"maitre": m.local.ident, "niveau": 3})
	await get_tree().create_timer(0.4).timeout
	m.commerce.ouvrir(m.local, "village", "Ressources")
	await photo("commerce", 5)
	m.interface.commerce.fermer()


## Les pages de l'onglet Royaume.
func _vie_bagne() -> void:
	m.ciel.heure = 10.0
	var c := m.bagnes
	var b: Dictionary = m.gen.bagnes[0]
	aller(c.ici(b, Vector2(9, 36)), b["pos"], -0.1)
	await _sans_dessin(5.0)
	await photo("b_dehors", 12)
	c.capturer(m.local, b)
	m.actions.maj_main(m.local)
	aller(c.ici(b, Vector2(-1.0, 1.0)), c.ici(b, Vector2(1, -13)), -0.08)
	await _sans_dessin(9.0)
	await photo("b_dedans", 12)
	aller(c.ici(b, Vector2(-1.0, -4.0)), c.ici(b, Vector2(0, 17)), -0.05)
	await _sans_dessin(1.0)
	await photo("b_porte", 12)
	m.interface.ouvrir_menu("Carte")
	await photo("b_carte", 12)
	m.interface.fermer_menu()


func _nations() -> void:
	m.ciel.heure = 10.0
	var n := m.nations
	await _sans_dessin(3.0)
	n.declarer("libres", "vase")
	for k in 8:
		n.commercer("hauteroche", 600)
	m.factions.envoyer(m.local, "factions")
	m.interface.page_royaume._faction = "libres"
	m.interface.page_royaume._hash = 0
	await photo("n_faction", 9)
	m.interface.fermer_menu()
	var p := m.ville.plan.monde(Vector2(0, 62), 0.2)
	p.y = m.gen.hauteur(p.x, p.z) + 0.2
	aller(p + Vector3(0.9, 0, 2.6), p, -0.05)
	m.local.modele.visible = false
	var k := 0
	for a: String in ["mitraillette", "carabine", "pistolet"]:
		var s := m.factions.recruter("givre", p + Vector3(k * 1.5 - 1.5, 0, 0), {"arme": a})
		s._penser = 1000.0
		s.rotation.y = 0.9
		s._epaule = 1000.0
		k += 1
	await _sans_dessin(0.6)
	await photo("n_soldats", 12)


func _royaume() -> void:
	m.ciel.heure = 10.0
	var f := m.local.fiche
	f["argent"] = 6400
	f["relations"] = {"libres": 58, "givre": 24, "sables": -12, "vase": -55}
	f["dettes"] = {"vase": 390}
	donner({"bandage": 6, "planche": 20, "ferraille": 14})
	var sacha: Entite = m.entites.de_genre("pnj").filter(func(e): return e.donnees.get("diplomate", false))[0]
	aller(sacha.global_position + sacha.global_basis.z * 2.2, sacha.global_position)
	await get_tree().create_timer(1.0).timeout
	await photo("r_sacha", 9)
	m.factions.envoyer(m.local, "factions")
	await photo("r_factions", 9)
	var p := m.interface.page_royaume
	p._faction = "vase"
	p._hash = 0
	await photo("r_dette", 9)
	m.interface.fermer_menu()
	m.actions.teleporter(m.local, m.ville.registre + Vector3(0, 0.2, 0))
	await get_tree().create_timer(1.0).timeout
	m.factions.envoyer(m.local, "hauteroche")
	await photo("r_acheter", 9)
	m.ville.mairie.acheter()
	m.ville.societe.defenses = {"archers": 1}
	m.ville.societe.batir_defense("pieux")
	m.ville.societe.travaux["avance"] = 0.45
	m.ville.societe._finances(1)
	m.factions.declarer_guerre("vase")
	for r: String in PageRoyaume.RAYONS:
		p._vue = "hauteroche"
		p._rayon = r
		m.factions.envoyer(m.local)
		p._hash = 0
		await photo("r_ville_%d" % PageRoyaume.RAYONS.find(r), 9)
	p._vue = "factions"
	p._hash = 0
	await photo("r_guerre", 9)
	m.interface.fermer_menu()


## Une porte de la ville fortifiée, et des soldats qui attaquent.
func _siege() -> void:
	m.ville.mairie.prendre(m.local.ident, "Essai.")
	m.ville.societe.defenses = {"archers": 3, "pieux": 3, "cloche": 1}
	m.ville.mairie.maj()
	await _entrer_en_ville(10.0)
	var g := m.ville.mairie
	var k := 0
	var centre := m.gen.ville.centre
	await _vue_ville("mairie_drapeau", 10.0, m.ville.registre - centre + Vector3(9, 3.0, 26), m.ville.registre - centre + Vector3(0, 3, 0))
	await _vue_ville("porte_fortifiee", 10.0, g.devant(k, 24.0) - centre + Vector3(4, 3, 0), g.devant(k, 0.0) - centre + Vector3.UP * 3.5)
	var d := (g.devant(k, 10.0) - g.devant(k, 0.0)).normalized()
	var c := d.cross(Vector3.UP)
	var i := 0
	for f: String in Factions.FACTIONS:
		for n in 2:
			var s := m.factions.recruter(f, g.devant(k, 13.0) + c * (i * 1.5 - 5.0), {"ville": "hauteroche"})
			s.set_physics_process(false)
			s.rotation.y = atan2(d.x, d.z)
			i += 1
	await get_tree().create_timer(0.5).timeout
	await _vue_ville("soldats", 10.0, g.devant(k, 20.0) - centre + Vector3.UP * 1.9, g.devant(k, 0.0) - centre + Vector3.UP * 1.6)
	for s in m.entites.de_genre("soldat"):
		m.entites.retirer(s.eid)


## Fonder sa ville : l'aperçu, la ville neuve, puis peuplée.
func _fonder() -> void:
	m.ciel.heure = 10.0
	m.local.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	var k_ := 0
	for o: String in ["bois", "pierre", "planche", "fibre", "tissu", "ferraille"]:
		m.local.fiche["inv"][k_] = {"id": o, "n": 900}
		k_ += 1
	var p := Vector3.INF
	for essai in 4000:
		p = Vector3(randf_range(-330, 330), 0, randf_range(-330, 330))
		if m.gen.empeche_fonder(p) == "":
			break
	aller(p + Vector3(0, 0, 14), p, -0.25)
	await get_tree().create_timer(1.5).timeout
	m.interface.ouvrir_menu("Construction")
	m.interface._cat["Construction"] = "Ville"
	m.interface._maj_page()
	await photo("f_menu", 9)
	m.interface.fermer_menu()
	m.local.construction.commencer("fonder")
	await photo("f_apercu", 12)
	m.local.construction.arreter()
	RenderingServer.render_loop_enabled = false      # inutile de dessiner pendant les travaux
	aller(p, p + Vector3(0, 0, -5))
	p.y = m.gen.hauteur(p.x, p.z)
	m.fondations.fonder(p, 0)
	m.interface._noir.modulate.a = 0.0
	var v: Ville = m.villes["fondee_1"]
	await v.dresser(func(_x: float): pass)
	var centre := v.plan.centre
	await _vue_libre("f_neuve", centre + Vector3(34, 20, 40), centre + Vector3(0, 0, -4))
	# On bâtit
	var plan := [["petite_maison", -26.0, -18.0, 0], ["maison", 24.0, -18.0, 0], ["maison", -26.0, 16.0, 2], ["etal", -7.0, 4.0, 0], ["champ", 26.0, 22.0, 0], ["entrepot", 8.0, 24.0, 2], ["caserne", -12.0, 24.0, 2]]
	for x: Array in plan:
		var non := v.chantiers.empeche(x[0], x[1], x[2], x[3], m.local)
		if non != "":
			print("  %s : %s" % [x[0], non])
			for r in range(8, 38):
				var trouve := false
				for k in 48:
					var q := Vector2.from_angle(k * TAU / 48) * r
					if v.chantiers.empeche(x[0], roundf(q.x), roundf(q.y), x[3], m.local) == "":
						x[1] = roundf(q.x)
						x[2] = roundf(q.y)
						trouve = true
						break
				if trouve:
					break
		aller(v.plan.monde(Vector2(x[1], x[2])), centre)
		v.chantiers.batir(x[0], x[1], x[2], x[3])
		if not PlanVille.TAILLES.has(x[0]) and x[0] != "caserne":
			v.societe.batir_un_peu(v.plan.terrains.size() - 1, 9.0, 1)
	v.societe.batir_un_peu(v.plan.terrains.size() - 1, 0.7, 1)
	for k in 14:
		v.societe.accueillir(Societe.fiche_neuve(), 1, k == 3)
	v._appliquer()
	for k in 3:
		var d := Blob.neuf()
		d.merge({"maitre": m.local.ident})
		var b := m.entites.creer("blob", d, centre + Vector3(k * 1.5, 0.3, 4)) as Blob
		b.employer("fondee_1", Societe.CORVEES[k])
	aller(centre + Vector3(0, 0, 6), centre)
	for i in 60:
		await get_tree().process_frame
	v._placer_tous()
	await _vue_libre("f_peuplee", centre + Vector3(30, 19, 42), centre + Vector3(0, 0, -4))
	await _vue_libre("f_place", centre + Vector3(9, 2.0, 11), centre + Vector3(-1, 1.6, -4))
	v.societe.defenses["palissade"] = 1
	v.mairie.maj()
	for i in 20:
		await get_tree().process_frame
	await _vue_libre("f_palissade", centre + Vector3(66, 14, 26), centre)
	var page := m.interface.page_royaume
	m.interface.ouvrir_menu("Royaume")
	m.factions.envoyer(m.local, "fondee_1")
	page._rayon = "Habitants"
	page._hash = 0
	RenderingServer.render_loop_enabled = true
	await photo("f_habitants", 5)
	RenderingServer.render_loop_enabled = false
	m.interface.fermer_menu()
	RenderingServer.render_loop_enabled = true


## Une ville qui tourne : champs à plusieurs stades, dortoir, bureau et pages de la mairie.
func _ville_vivante() -> void:
	var v: Ville = m.villes["fondee_1"]
	var centre := v.plan.centre
	var s := v.societe
	RenderingServer.render_loop_enabled = false
	for x: Array in [["champ", 0], ["champ", 0], ["citerne", 0], ["dortoir", 0], ["ecole", 0]]:
		for r in range(10, 38):
			var trouve := false
			for k in 48:
				var q := Vector2.from_angle(k * TAU / 48) * r
				if v.chantiers.empeche(x[0], roundf(q.x), roundf(q.y), 0, m.local) == "":
					aller(v.plan.monde(q), centre)
					v.chantiers.batir(x[0], q.x, q.y, 0)
					trouve = true
					break
			if trouve:
				break
		if not PlanVille.TAILLES.has(x[0]):
			s.batir_un_peu(v.plan.terrains.size() - 1, 9.0, 1)
	s._loger()
	v._presente = false
	for id: int in v._corps:
		m.entites.retirer(v._corps[id].eid)
	v._corps.clear()
	for o: String in ["legumes", "pain", "bois", "ble"]:
		s.deposer(o, 60)
	m.ciel.heure = 10.0
	s.fait = m.ciel.jour * 24.0 + 10.0
	var k := 0
	for cle: String in s.cultures:
		s.cultures[cle].merge([{"plante": "ble", "phase": "recolte", "avance": 0.4}, {"plante": "mais", "phase": "pousse", "pousse": 0.7, "eau": 30.0}, {"plante": "citrouille", "phase": "semer", "avance": 0.6}][k % 3], true)
		k += 1
	s.eau = 70.0
	s.produit_hier = {"legumes": 26, "bois": 14, "pierre": 6, "pain": 8}
	s.produit = {"ble": 12, "bois": 4}
	for g: Dictionary in s.gens.values().slice(0, 6):
		s.confier(g["id"], "fermier")
	s.bras("fermier")
	for i in 90:
		await get_tree().process_frame
	v._placer_tous()
	for i in 1200:
		await get_tree().process_frame
	var portent := v._corps.values().filter(func(c): return c.etat in ["porte", "porte_eau"])
	for i in 2400:
		if not portent.is_empty():
			break
		await get_tree().process_frame
		portent = v._corps.values().filter(func(c): return c.etat in ["porte", "porte_eau"])
	if not portent.is_empty():
		var c: Citoyen = portent[0]
		await _vue_libre("v_hotte", c.global_position - c.global_basis.z * 2.6 + Vector3(1.2, 1.7, 0), c.global_position + Vector3(0, 1, 0))
	m.ciel.heure = 17.0
	s.fait = m.ciel.jour * 24.0 + 17.0
	v._placer_tous()
	for i in 200:
		await get_tree().process_frame
	var c0 := v.plan.monde(v.plan.champs[0].get_center())
	await _vue_libre("v_champ", c0 + Vector3(9, 5, 10), c0)
	var c1 := v.plan.monde(v.plan.champs[1].get_center())
	await _vue_libre("v_champ2", c1 + Vector3(10, 6, 11), c1)
	var cit := v.plan.monde(v.plan.citernes[0])
	await _vue_libre("v_citerne", cit + Vector3(4, 2.5, 5), cit + Vector3(0, 1, 0))
	aller(v.bureaux[0], v.bureaux[0] + Vector3(0, 0, -1))
	RenderingServer.render_loop_enabled = true
	await photo("v_bureau", 30)
	var page := m.interface.page_royaume
	m.interface.ouvrir_menu("Royaume")
	for r: String in ["Vue d'ensemble", "Habitants", "Champs et eau", "Statistiques"]:
		m.factions.envoyer(m.local, "fondee_1")
		page._rayon = r
		page._hash = 0
		await photo("v_page_%d" % PageRoyaume.RAYONS.find(r), 6)
	m.interface.fermer_menu()
	m.actions.aborder_habitant(v._corps.values()[0].eid)
	await photo("v_ordres", 12)
	m.interface.ordres.fermer()


## Un rescapé, puis un captif sur les épaules.
func _captif() -> void:
	var p := m.gen.depart + Vector3(0, 0, -70)
	aller(p, p + Vector3(0, 0, -5))
	var o := m.local.global_position
	var s := m.recrues.apparaitre(Vector3(o.x, m.gen.hauteur(o.x, o.z - 2.4) + 0.1, o.z - 2.4), "blessure")
	s.rotation.y = 0.3
	await get_tree().create_timer(1.0).timeout
	await _vue_libre("f_rescape", o + Vector3(1.6, 1.5, 0.2), s.global_position + Vector3.UP * 0.6)
	s.besoin = ""
	s.captif = true
	m.recrues.synchro(s)
	m.recrues.porter(m.local, s)
	await get_tree().create_timer(0.8).timeout
	o = m.local.global_position
	print("  porteur : %s, porté : %s" % [o, s.global_position])
	await _vue_libre("f_porter", o + Vector3(1.8, 1.7, -2.6), o + Vector3.UP * 1.2)
	await _vue_libre("f_porter_dos", o + Vector3(-1.4, 1.9, 2.8), o + Vector3.UP * 1.2)
	RenderingServer.render_loop_enabled = true


func _vue_libre(nom: String, de: Vector3, vers: Vector3) -> void:
	var c := _cam(de, vers)
	for i in 40:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await photo(nom, 4)
	RenderingServer.render_loop_enabled = false
	c.queue_free()


## Sorti de la cage, accroupi : le camp derrière, la sortie devant.
func _fuite() -> void:
	m.ciel.heure = 17.0
	m._peupler_camps()
	var c: Vector3 = m.gen.cages[1]
	aller(c + Vector3(-9, 0, 3), c + Vector3(10, 0, 0))
	m.local.accroupi = true
	for i in 40:
		await get_tree().physics_frame
	await photo("fuite_camp", 3)
	aller(c + Vector3(3.5, 0, 1), c + Vector3(20, 0, -1))
	m.local.accroupi = true
	for i in 40:
		await get_tree().physics_frame
	await photo("fuite_sortie", 3)


## Des zombies qui arrivent, de tout près, au crépuscule.
func _epouvante() -> void:
	m.interface._hud.visible = false
	m.ciel.heure = 18.6
	m.entites.set_physics_process(false)
	m.entites.set_process(false)
	var p := _clairiere()
	p.y = m.gen.hauteur(p.x, p.z)
	m.local.visible = false
	var types := ["hurleur", "rodeur", "cracheur", "noye", "coureur", "rodeur", "brute", "blinde"]
	for i in types.size():
		var q := p + Vector3([-0.95, 0.1, 1.05, -2.0, 2.1, -0.6, 0.9, -2.9][i], 0, [0.0, 0.5, -0.1, -1.1, -1.2, -1.9, -2.6, -2.4][i])
		q.y = m.gen.hauteur(q.x, q.z)
		var z := m.entites.creer("zombie", {"type": types[i], "allure": i + 11}, q, 0.0) as Zombie
		z.set_physics_process(false)
		z.etat = "marche"
		for k in 12 + i * 5:
			z.animer(0.033)
		z.set_process(false)
	for i in m.nature.autour(p, 6.0):
		m.nature.recolter(i)
	var c := _cam(p + Vector3(0.1, 1.55, 3.0), p + Vector3(0.0, 1.35, -0.5))
	c.fov = 50
	var l := OmniLight3D.new()       # la lampe de celui qui regarde
	l.light_color = Color(1.0, 0.86, 0.66)
	l.light_energy = 2.2
	l.omni_range = 9.0
	l.position = p + Vector3(0.7, 2.0, 3.0)
	m.add_child(l)
	await photo("epouvante", 9)
	l.queue_free()
	c.queue_free()
	m.interface._hud.visible = true


## Tous les styles de zombies côte à côte, de face puis de près.
## Une horde en marche, dont les premiers ont sauté sur la voiture où l'on se croyait à l'abri.
func _competences() -> void:
	m.interface.ouvrir_menu("Compétences")
	await get_tree().create_timer(0.8).timeout
	await photo("competences", 6)
	m.interface.fermer_menu()


func _perche() -> void:
	m.ciel.heure = 17.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var p := Vector3.ZERO
	for k in 3000:
		p = Vector3(randf_range(-350, 350), 0, randf_range(-350, 350))
		var h := m.gen.hauteur(p.x, p.z)
		if h > 3.0 and h < 25.0 and m.gen._libre(p.x, p.z, 40.0) and absf(m.gen.hauteur(p.x + 6, p.z) - h) < 0.5 and absf(m.gen.hauteur(p.x, p.z + 6) - h) < 0.5:
			break
	for i in m.nature.autour(p, 14.0):
		m.nature.recolter(i)
	p.y = m.gen.hauteur(p.x, p.z)
	var v := m.garage.creer("voiture", p + Vector3.UP * 0.05, 0.9)
	m.actions.teleporter(m.local, p + Vector3.UP * 2.2)
	m.local.fiche["pv"] = 100.0
	var c := _cam(p + Vector3(-6.5, 3.0, 5.5), p + Vector3(0.5, 1.4, 0))
	await get_tree().create_timer(1.0).timeout
	for i in 9:
		var q := p + Vector3(5.0 + 1.3 * (i / 3), 0, (i % 3 - 1) * 1.8)
		q.y = m.gen.hauteur(q.x, q.z) + 0.2
		var z := m.entites.creer("zombie", {"type": ["rodeur", "coureur", "gele", "cracheur", "rodeur", "blinde", "rodeur", "brute", "hurleur"][i]}, q, -PI / 2) as Zombie
		z._cible = m.local
	RenderingServer.render_loop_enabled = false      # rien à montrer pendant qu'ils arrivent
	for i in 900:
		await get_tree().physics_frame
		m.local.fiche["pv"] = 60.0
		if m.entites.de_genre("zombie").filter(func(z): return z.global_position.y > p.y + 1.0 or z._saut_t > 0.25).size() >= 2:
			break
	RenderingServer.render_loop_enabled = true
	await photo("perche", 3)
	m.entites.retirer(v.eid)
	c.queue_free()


func _assommer() -> void:
	m.ciel.heure = 16.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var p := Vector3.ZERO
	for k in 3000:
		p = Vector3(randf_range(-350, 350), 0, randf_range(-350, 350))
		var h := m.gen.hauteur(p.x, p.z)
		if h > 3.0 and h < 25.0 and m.gen._libre(p.x, p.z, 30.0) and absf(m.gen.hauteur(p.x + 4, p.z) - h) < 0.3 and absf(m.gen.hauteur(p.x, p.z + 4) - h) < 0.3:
			break
	for i in m.nature.autour(p, 9.0):
		m.nature.recolter(i)
	p.y = m.gen.hauteur(p.x, p.z)
	m.actions.teleporter(m.local, p + Vector3.UP * 0.1)
	m.local.fiche["pv"] = 100.0
	m.local.accroupi = true
	m.local.lacet = 0.0
	m.local.rotation.y = PI
	await get_tree().create_timer(1.0).timeout
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(0.25, 0.1, -1.4), PI) as Zombie
	var b: Bandit = m.annexes.bandit(p + Vector3(-1.9, 0.1, -2.2))
	b.rotation.y = PI
	b.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(0.6).timeout
	await photo("assommer_avant", 3)
	b.process_mode = Node.PROCESS_MODE_INHERIT
	m.assommades.assommer(z)
	m.assommades.assommer(b)
	await get_tree().create_timer(2.5).timeout
	await photo("assommer_apres", 3)
	m.actions.interagir("conteneur", "e:%d" % z.eid)
	await get_tree().create_timer(0.5).timeout
	await photo("assommer_fouille", 3)


func _captifs() -> void:
	m.ciel.heure = 15.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var p := Vector3.ZERO
	for k in 5000:
		p = Vector3(randf_range(-350, 350), 0, randf_range(-350, 350))
		var h := m.gen.hauteur(p.x, p.z)
		if h > 3.0 and h < 25.0 and m.gen._libre(p.x, p.z, 30.0) and absf(m.gen.hauteur(p.x + 6, p.z) - h) < 0.3 and absf(m.gen.hauteur(p.x - 6, p.z) - h) < 0.3 and absf(m.gen.hauteur(p.x, p.z + 5) - h) < 0.3:
			break
	for i in m.nature.autour(p, 14.0):
		m.nature.recolter(i)
	var sol := func(x: float, z: float) -> Vector3: return Vector3(p.x + x, m.gen.hauteur(p.x + x, p.z + z), p.z + z)
	m.actions.teleporter(m.local, sol.call(0.0, 1.6) + Vector3.UP * 0.1)
	m.local.fiche["pv"] = 100.0
	m.local.fiche["argent"] = 200
	await get_tree().create_timer(1.0).timeout
	var cellule := m.structures.poser("cellule", Transform3D(Basis(), sol.call(-3.4, -1.0)))
	var poteau := m.structures.poser("poteau", Transform3D(Basis(), sol.call(3.4, -1.0)))
	var poteau2 := m.structures.poser("poteau", Transform3D(Basis(), sol.call(6.0, -1.6)))
	for x: Array in [["b", cellule], ["b", cellule], ["z", cellule], ["b", poteau], ["z", poteau2], ["b", -1]]:
		var ici: Vector3 = sol.call(0.0, 0.6) + Vector3.UP * 0.1
		var e: Entite = m.annexes.bandit(ici) if x[0] == "b" else m.entites.creer("zombie", {"type": "rodeur"}, ici)
		m.assommades.assommer(e)
		Inventaire.ajouter(m.local.fiche["inv"], "corde", 1)
		m.captifs.emporter(m.local, e)
		if x[1] >= 0:
			var d: Vector3 = m.structures.pieces[x[1]]["t"] * Vector3(0, 0.1, 2.4)
			m.actions.teleporter(m.local, d)
			m.captifs.installer(m.local, x[1])
			m.actions.teleporter(m.local, sol.call(0.0, 1.6) + Vector3.UP * 0.1)
	for s in m.entites.de_genre("sac"):
		m.entites.retirer(s.eid)
	m.local.rotation.y = 0.4
	for k in 3:
		var z := m.entites.creer("zombie", {"type": ["rodeur", "coureur", "rodeur"][k]}, sol.call(2.4 + k * 0.9, 0.9 + 0.3 * (k % 2)) + Vector3.UP * 0.1, PI) as Zombie
		z.set_physics_process(false)
	p.y = m.gen.hauteur(p.x, p.z)
	var c := _cam(p + Vector3(1.0, 2.6, 6.6), p + Vector3(1.0, 0.9, -1.0))
	for l in m.interface.find_children("*", "Label", true, false):
		if "cellule" in l.text or "sous clé" in l.text or "attaché" in l.text:
			l.visible = false
	await get_tree().create_timer(2.0).timeout
	await photo("captifs", 4)
	c.queue_free()
	m.elevage.poser(m.local)
	m.actions.teleporter(m.local, m.structures.pieces[cellule]["t"] * Vector3(0, 0.1, 2.6))
	m.local.camera.current = true
	m.interface.montrer_panneau(cellule)
	await get_tree().create_timer(0.5).timeout
	await photo("captifs_panneau", 3)


func _styles() -> void:
	m.ciel.heure = 13.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	m.local.en_cage = true
	m.local.visible = false
	var p := m.local.global_position + Vector3.UP * 25.0        # sur un plateau en l'air : rien ne les cache
	var f := Vector3(0, 0, -1)
	var sol := MeshInstance3D.new()
	sol.mesh = BoxMesh.new()
	sol.mesh.size = Vector3(40, 1, 40)
	sol.mesh.material = Modeles.materiau(Color(0.36, 0.38, 0.33))
	sol.position = p + Vector3(0, -0.5, 0)
	m.add_child(sol)
	var d := f.cross(Vector3.UP)
	var types := ["rodeur", "rodeur", "coureur", "rampant", "hurleur", "gonfle", "cracheur", "blinde", "gele", "noye", "desseche", "brute",
			"matriarche", "roi_gele", "ecorcheur", "noyeur", "contremaitre", "brute"]
	var rangs := {}
	for i in types.size():
		var q := p + f * (6.0 + 2.4 * (i / 6)) + d * ((i % 6) - 2.5) * (1.3 if i < 12 else 1.9)
		var z := m.entites.creer("zombie", {"type": types[i]}, q, atan2(-f.x, -f.z)) as Zombie
		z.global_position = q
		rangs[z] = i / 6
		z.etat = "marche"
		for k in 20:
			z.animer(0.03)
	m.entites.process_mode = Node.PROCESS_MODE_DISABLED      # ils tiennent la pose
	for i in 12:
		await get_tree().process_frame
	var c := _cam(p + Vector3.UP * 0.2, p + f * 7.0)
	for r in 3:
		c.global_position = p + f * ((-0.8 if r < 2 else -2.5) + 2.4 * r) + Vector3.UP * 1.9
		c.look_at(p + f * (6.0 + 2.4 * r) + Vector3.UP * 0.9)
		for z in m.entites.de_genre("zombie"):
			z.visible = rangs[z] == r
		await photo("styles_%d" % (r + 1), 5)
	m.entites.process_mode = Node.PROCESS_MODE_INHERIT
	sol.queue_free()
	c.queue_free()


## Un visiteur à l'étal, et le rayon Commerce de la ville.
func _negoce() -> void:
	m.ciel.heure = 10.0
	var v := m.ville
	v.mairie.prendre(m.local.ident, "Essai.")
	for o: Array in [["legumes", 500], ["bois", 200], ["machette", 3], ["pain", 60]]:
		v.societe.deposer(o[0], o[1])
	aller(v.plan.centre + Vector3(0, 0, 9), v.plan.centre)
	await get_tree().create_timer(1.5).timeout
	var a := m.negoce.envoyer(v, {"ville": "Blanchecombe", "faction": "givre"})
	var p: Vector3 = a.donnees["place"]
	a.placer(p, a.donnees["place_rot"])
	var dos := Vector3(sin(a.donnees["place_rot"]), 0, cos(a.donnees["place_rot"]))
	aller(p - dos * 3.4 + dos.cross(Vector3.UP) * 1.6, p, -0.1)
	await get_tree().create_timer(1.0).timeout
	await photo("n_etal", 9)
	m.negoce.acheter(v, a.donnees["origine"])
	m.factions.envoyer(m.local, "hauteroche")
	await photo("n_ouvre", 4)
	m.interface.page_royaume._rayon = "Commerce"
	m.interface.page_royaume._hash = 0
	await photo("n_commerce", 9)
	m.interface.fermer_menu()


## La prison, la cellule, une prison de village, et la boîte aux lettres.
func _coffre() -> void:
	m.ciel.heure = 11.0
	var v := m.ville
	var n := 0
	for i in v.plan.terrains.size():
		var b := v.batiment(i)
		if n == 2 or v.etats[i][0] != "habitee" or b.meubles[-1]["nom"] != "coffre":
			continue
		var t: Transform3D = v.plan.repere(v.plan.terrains[i]) * (b.meubles[-1]["t"] as Transform3D)
		aller(t * Vector3(0, 0, 1.5), t.origin, -0.45)
		m.actions.teleporter(m.local, t * Vector3(0, 0.1, 1.5))
		await _sans_dessin(2.0)
		n += 1
		await photo("coffre_%d" % n, 9)


func _prison() -> void:
	m.ciel.heure = 11.0
	var v := m.ville
	var p := v.prison
	var t := p._repere()
	aller(t * Vector3(3.2, 0, 9.0), t.origin, -0.08)
	await _sans_dessin(2.0)
	await photo("p_dehors", 9)
	m.actions.donner(m.local, "bois", 5)
	m.actions.frappe_par(m.local, v)
	m.actions.blesser_joueur(m.local, 999.0, null, {})
	await _sans_dessin(12.0)
	m.local.lacet = t.basis.get_euler().y + PI
	m.local.tangage = -0.05
	await photo("p_cellule", 9)
	m.actions.interagir("geole", "hauteroche")
	await photo("p_choix", 9)
	m.annexes.repondre(1)
	m.interface._dialogue.visible = false
	await _sans_dessin(5.0)
	aller(t * Vector3(0.0, 0, 0.0), t * Vector3(0, 0, 9), -0.05)
	m.crochetage.imposee = 1.0
	m.actions.interagir("serrure", "hauteroche")
	await _sans_dessin(1.5)
	aller(t * Vector3(0.6, 0, 4.6), t * Prison.COFFRE, -0.12)
	await photo("p_coffre", 9)
	m.ciel.heure = 11.0
	var b: Vector3 = p.boites[0]
	var g: Dictionary = v.plan.portes[0]
	var d := Vector3(sin(g["rot"]), 0, cos(g["rot"]))
	aller(b + d * 3.4 - d.cross(Vector3.UP) * 0.8, b - d * 6.0, -0.02)
	await _sans_dessin(1.0)
	await photo("p_boite", 9)
	m.factions.crime(m.local, v.societe.faction, "vol", 60)
	m.actions.teleporter(m.local, b + d * 1.3 + Vector3.UP * 0.2)
	await _sans_dessin(0.5)
	m.actions.interagir("offrande", "hauteroche")
	await photo("p_boite_payer", 9)


## Attendre sans dessiner : bien plus rapide sans carte graphique.
func _sans_dessin(s: float) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(s).timeout
	RenderingServer.render_loop_enabled = true


## L'arène, puis la vue de quelqu'un qui a trop bu.
func _arene() -> void:
	var v: Ville = m.ville
	m.ciel.heure = 17.0
	aller(v.plan.monde(Vector2(0, 9)), v.plan.monde(Vector2(0, -20)))
	await _sans_dessin(6.0)
	await photo("arene_sobre", 9)
	m.local.fiche["ivresse"] = 0.9
	await _sans_dessin(1.0)
	await photo("arene_ivre", 9)
	m.ivresse.vomir(m.local, 0.0)
	await photo("arene_vomi", 6)
	m.local.fiche["ivresse"] = 0.0
	m.arenes.lancer(m.local, "zombies", 100, "katana", 4)
	var c: Dictionary = m.arenes.combats[m.local.ident]
	for i in 40:
		await _sans_dessin(0.3)
		if c["etat"] == "combat":
			break
	await photo("arene_combat", 9)


## La ville du casino, dehors et dedans.
func _grand_casino() -> void:
	var p: Vector3 = m.lieu_par_id("casino")["pos"]
	await m.villes["casino"].dresser(func(_x: float): pass)
	await _vue(p + Vector3(1.5, 0, 25), p + Vector3(0, 9, -26), 3.2, "grand_casino_nuit", 21.5)
	await _vue(p + Vector3(58, 0, 66), p + Vector3(0, 0, -6), 40.0, "grand_casino_ville", 10.0)
	await _vue(p + Vector3(0.6, 0, -15), p + Vector3(-2.5, 1.6, -30), 2.6, "grand_casino_salle", 21.0)
	await _vue(p + Vector3(-2.5, 0, -19), p + Vector3(-13, 0.8, -30), 2.7, "grand_casino_tables", 21.0)


## L'écran de chaque jeu.
## Seulement certains : -- <dossier> grand_jeux roue keno
func _grand_jeux() -> void:
	await m.villes["casino"].dresser(func(_x: float): pass)
	m.ciel.heure = 21.0
	m.local.fiche["argent"] = 2400
	var c := m.casino
	var ui := m.interface.casino
	for jeu: String in PartieCasino.JEUX:
		if voulues.size() > 1 and not jeu in voulues:
			continue
		RenderingServer.render_loop_enabled = false
		var t: Dictionary = c.tables().filter(func(x): return x["jeu"] == jeu)[0]
		m.actions.teleporter(m.local, t["inverse"].affine_inverse() * Vector3(0, 0.1, t["demi"].y + 0.7))
		m.casino.utiliser(m.local, t["pos"])
		var p: PartieCasino = c._parties[m.local.pair]["partie"]
		p.alea.seed = 11
		ui.jeton = 25
		RenderingServer.render_loop_enabled = true
		for z: String in {"roulette": ["rouge", "n17", "d2", "n32"], "baccara": ["joueur"], "craps": ["passe", "champ"], "sic_bo": ["petit", "f3", "s9"], "roue": ["2", "blob"], "keno": ["7", "12", "21", "33"], "course": ["2"]}.get(jeu, []):
			ui.cliquer(z, false)
		if jeu == "roulette":
			ui.t = 99.0
			await photo("jeu_roulette_mises", 3)
		ui.demander("miser", ui.mises if jeu in CasinoUI.TAPIS else [25, ui.coches] if jeu == "keno" else [25, 2] if jeu == "course" else 25)
		if jeu == "poker":
			ui.t = 99.0
			ui._process(0.0)
			ui.demander("suivre")
		if jeu == "course":
			ui.t = 2.6
			await photo("jeu_course_depart", 2)
		ui.t = 50.0
		await photo("jeu_" + jeu, 3)
		ui.fermer()


## Le crawl, huit images d'un même tour de bras, vu de côté.
func _nage() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	j.set_physics_process(false)
	j.global_position.y += 6.0
	j.rotation.y = PI / 2
	j.tenir("")
	var c := _cam(j.global_position + Vector3(0.9, 1.4, 3.2), j.global_position + Vector3(0.0, 0.6, 0.0))
	c.fov = 45
	await _avancer(j, 1.0)
	for k in 8:
		for i in 8:
			j.etat = "nage"
			j.animer(TAU / (7.0 * 0.6) / 64.0)
		await photo("nage_%d" % k, 1)
	c.queue_free()
	j.etat = "repos"
	j.set_physics_process(true)
	m.interface._hud.visible = true


func _grand_arenes() -> void:
	m.interface.visible = false
	var c := m.colisees
	var p: Vector3 = c.lieux["arene"]["pos"]
	await _vue(p + Vector3(30, 0, 62), p + Vector3(0, 4, 0), 16.0, "arene_ville", 16.0)
	await _vue(p + Vector3(1, 0, 60), p + Vector3(1, 5, 28), 2.4, "arene_entree", 10.0)
	await _dormir(2.0)
	await _vue(c.point("arene", 0.25, 14.0), c.point("arene", PI, 17.0, 4.5), 2.0, "arene_piste", 11.0)
	await _vue(c.point("arene", 1.2, 26.0), c.point("arene", 1.2 + PI, 14.0, 0.0), 9.5, "arene_gradins", 18.6)
	p = c.lieux["arene_hauteroche"]["pos"]
	await _vue(c.point("arene_hauteroche", 0.5, 46.0), p + Vector3(0, 3, 0), 9.0, "arene_petite", 15.0)


func _grand_defis() -> void:
	var c := m.colisees
	for x: Array in [["melee", "arene"], ["tir", "arene"], ["course", "arene"]]:
		var q := c.comptoir(x[1]) + Vector3(0, 0, 2.2)
		aller(q, c.comptoir(x[1]))
		await _dormir(1.5)
		m.local.fiche["arene"] = {"gloire": 10, "jours": {"poings": 1}, "record": 4}
		m.local.fiche["argent"] = 340
		if x[0] == "melee":
			m.jeux.ouvrir(m.local, "arene")
			await _dormir(0.5)
			await photo("arene_panneau")
			m.interface.arene.fermer()
		m.jeux.choisir("arene", x[0])
		await _dormir(7.5)
		await photo("arene_" + x[0])
		print(x[0], " ", m.jeux.parties.values().map(func(c): return [c["etat"], c["score"], c["ids"].size()]), " pv ", m.local.fiche["pv"])
		m.jeux.abandonner(m.local)
		await _dormir(6.0)
		m.interface.arene.fermer()


## Le jeu avance sans dessiner : bien plus rapide sans carte graphique (à lancer avec --fixed-fps 60).
func _dormir(s: float) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(s).timeout
	RenderingServer.render_loop_enabled = true
