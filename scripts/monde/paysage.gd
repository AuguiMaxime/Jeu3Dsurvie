class_name Paysage
extends Node3D
## Ce que le monde d'avant a laissé : maisons isolées, tours, grottes, épaves et caisses.
## Rien n'existe loin des joueurs : tout se construit quand on approche et se retire quand on part.

const PORTEES := {"maison": 850.0, "tour": 1150.0, "grotte": 760.0, "decor": 330.0, "caisse": 120.0, "vehicule": 330.0, "presence": 220.0, "entree": 700.0}
const CHOC := 160.0          # l'hôte n'a besoin des murs que près des autres joueurs

var monde: Monde
var gen: Generateur
var _choses: Array = []      # {genre, pos, d, i}
var _noeuds := {}            # indice -> noeud
var _moules := {}            # maisons identiques : mêmes maillages
var _file: Array = []
var _portes := {}            # indice -> {battants, centre, angle, t}
var _lampes := {}            # indice -> [lumières]
var _roches := {}            # indice de grotte -> maillage et forme déjà taillés
var _t := 0.0
var _t_porte := 0.0
var _occupe := false


func construire(m: Monde) -> void:
	monde = m
	gen = m.gen
	for k in _noeuds.keys():
		_retirer(k)
	_choses.clear()
	for l: Array in [["maison", gen.batiments], ["decor", gen.decors], ["caisse", gen.caisses]]:
		for i in l[1].size():
			if not l[1][i].get("retire", false):
				_ranger(l[0], l[1][i], i)
	if gen is GenerateurMonde:
		for i in gen.tours.size():
			_ranger("tour", gen.tours[i], i)
	for i in gen.grottes.size():
		_ranger("grotte", gen.grottes[i], i)
	for i in gen.entrees.size():
		_ranger("entree", gen.entrees[i], i)
	if monde.edition:            # en jeu, le garage et les présences en font de vrais véhicules et de vraies créatures
		for d in gen.vehicules_poses:
			_ranger("vehicule", d, -1)
		for d in gen.presences:
			_ranger("presence", d, -1)


func _ranger(genre: String, d: Dictionary, i: int) -> void:
	_choses.append({"genre": genre, "pos": d["pos"], "d": d, "i": i})


## Un immeuble ou une falaise se voit de loin, une assiette non.
func _portee(c: Dictionary) -> float:
	if not c.has("portee"):
		c["portee"] = PORTEES[c["genre"]]
		if c["genre"] == "decor" and Catalogue.CHOSES.has(c["d"]["modele"]):
			var g: float = Modeles.maille(c["d"]["modele"]).get_aabb().get_longest_axis_size() * c["d"]["ech"]
			c["portee"] = 90.0 if g < 0.7 else 180.0 if g < 1.6 else 330.0 if g < 8.0 else 850.0
		elif c["genre"] == "decor" and (c["d"]["modele"].begins_with("#l_facade") or c["d"]["modele"] in ["#l_toit", "#l_coin"]):
			c["portee"] = 850.0          # un labo se voit de loin, comme une maison
	return c["portee"]


func _process(delta: float) -> void:
	if gen == null:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		_suivre()
	if not _occupe and not _file.is_empty():
		_avancer()
	_t_porte -= delta
	if _t_porte <= 0.0:
		_t_porte = 0.15
		_ouvrir_devant()
	_battre(delta)


## Points autour desquels les choses doivent exister : [position, tout voir ou seulement les murs].
func _yeux() -> Array:
	var r := []
	var cam := get_viewport().get_camera_3d()
	if cam and not monde.headless:
		r.append([cam.global_position, true])
	if monde.entites:
		for j in monde.entites.joueurs():
			if j.local or multiplayer.is_server():
				r.append([j.global_position, j.local and not monde.headless])
	return r


func _distance(c: Dictionary, yeux: Array) -> float:
	var portee := _portee(c)
	var mieux := INF
	for o: Array in yeux:
		var p := portee * clampf(Reglages.distance_vue(), 0.6, 1.4) if o[1] else minf(portee, CHOC)
		mieux = minf(mieux, Vector2(c["pos"].x - o[0].x, c["pos"].z - o[0].z).length() / p)
	return mieux


func _suivre() -> void:
	var yeux := _yeux()
	if yeux.is_empty():
		return
	_file.clear()
	for k in _choses.size():
		var c: Dictionary = _choses[k]
		if c.is_empty():
			continue
		var d := _distance(c, yeux)
		if d < 1.0:
			if not _noeuds.has(k):
				_file.append([d, k])
		elif d > 1.15 and _noeuds.has(k):
			_retirer(k)
	_file.sort_custom(func(a, b): return a[0] < b[0])


func _retirer(k: int) -> void:
	if _noeuds.has(k):
		_noeuds[k].queue_free()
	_noeuds.erase(k)
	_portes.erase(k)
	_lampes.erase(k)


## Construit ce qui attend, sans jamais retenir l'image : le gros du calcul se fait à côté.
func _avancer() -> void:
	_occupe = true
	var debut := Time.get_ticks_usec()
	var arbre := get_tree()      # on peut quitter la partie pendant le calcul
	while not _file.is_empty() and Time.get_ticks_usec() - debut < 1500:
		var k: int = _file.pop_front()[1]
		if _noeuds.has(k) or _choses[k].is_empty():
			continue
		var c: Dictionary = _choses[k]
		var calcul := _calcul(c)
		if calcul.is_valid():
			var sortie := [null]
			var tache := WorkerThreadPool.add_task(func(): sortie[0] = calcul.call())
			while not WorkerThreadPool.is_task_completed(tache):
				await arbre.process_frame
			WorkerThreadPool.wait_for_task_completion(tache)
			if not is_inside_tree():
				return
			_ranger_moule(c, sortie[0])
			await arbre.process_frame
			if not is_inside_tree():
				return
			debut = Time.get_ticks_usec()
		if not _noeuds.has(k) and not _choses[k].is_empty():
			_creer(k)
	_occupe = false


## Tout construire autour d'un point avant d'y poser quelqu'un.
func preparer(p: Vector3, rayon := 90.0) -> void:
	for k in _choses.size():
		var c: Dictionary = _choses[k]
		if not c.is_empty() and not _noeuds.has(k) and Vector2(c["pos"].x - p.x, c["pos"].z - p.z).length() < minf(rayon, _portee(c)):
			var f := _calcul(c)
			if f.is_valid():
				_ranger_moule(c, f.call())
			_creer(k)


func _cle_moule(c: Dictionary) -> Variant:
	match c["genre"]:
		"maison": return "%s|%d|%s" % [c["d"]["t"]["type"], c["d"]["t"]["graine"], c["d"]["etat"]]
		"tour": return "tour|%d|%d" % [c["d"]["graine"], c["d"]["etages"]]
		"grotte": return "grotte|" + c["d"]["id"]
	return null


## Le calcul lourd à faire d'abord, ou rien si tout est prêt.
func _calcul(c: Dictionary) -> Callable:
	var cle = _cle_moule(c)
	if cle == null or _moules.has(cle):
		return Callable()
	match c["genre"]:
		"maison":
			var t: Dictionary = c["d"]["t"]
			var etat: String = c["d"]["etat"]
			return func():
				var b := Batiment.creer(t)
				var r := b.batir(etat)
				r["plan"] = b
				return r
		"tour":
			var g: int = c["d"]["graine"]
			var e: int = c["d"]["etages"]
			return func(): return Tour.batir(g, e)
	var plan: PlanGrotte = c["d"]["plan"]
	return func():
		var t := plan.tailler()
		var faces := PackedVector3Array()
		faces.resize(t[3].size())
		for i in t[3].size():
			faces[i] = t[0][t[3][i]]
		var forme := ConcavePolygonShape3D.new()
		forme.backface_collision = true
		forme.set_faces(faces)
		return {"tables": t, "forme": forme}


func _ranger_moule(c: Dictionary, r: Variant) -> void:
	var cle = _cle_moule(c)
	if _moules.has(cle):
		return
	if c["genre"] == "grotte":
		if not monde.headless:
			r["maille"] = _roche(r["tables"], c["d"]["plan"])
		r.erase("tables")
	else:
		var formes := []
		for m: String in ["dehors", "dedans"]:
			for b: Array in r[m].boites:
				var f := BoxShape3D.new()
				f.size = b[0]
				formes.append([f, b[1]])
		r["formes"] = formes
		if not monde.headless:
			r["m_dehors"] = r["dehors"].finir()
			r["m_loin"] = r["dehors"].finir_loin()
			r["m_ombre"] = r["dehors"].finir_ombre()
			r["m_dedans"] = null if r["dedans"].vide() else r["dedans"].finir()
			r["m_fonds"] = null if not r.has("fonds") or r["fonds"].vide() else r["fonds"].finir()
		for m in ["dehors", "dedans", "fonds"]:
			r.erase(m)
	_moules[cle] = r


func _roche(t: Array, plan: PlanGrotte) -> ArrayMesh:
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = t[0]
	tab[Mesh.ARRAY_NORMAL] = t[1]
	tab[Mesh.ARRAY_COLOR] = t[2]
	tab[Mesh.ARRAY_INDEX] = t[3]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/roche.gdshader")
	monde.terrain.regler_matiere(mat)
	var teintes := {"neige": [Color(0.80, 1.10, 1.45), 1.0], "desert": [Color(1.35, 0.92, 0.62), 0.0], "marais": [Color(0.72, 0.86, 0.52), 0.6], "ruine": [Color(0.95, 0.93, 0.90), 0.1]}
	var g: Array = teintes.get(plan.milieu, [Color(0.95, 0.92, 0.88), 0.2])
	mat.set_shader_parameter("teinte", Vector3(g[0].r, g[0].g, g[0].b))
	mat.set_shader_parameter("brillant", g[1])
	m.surface_set_material(0, mat)
	return m


func _corps(parent: Node3D) -> StaticBody3D:
	var s := StaticBody3D.new()
	s.collision_layer = 1
	s.collision_mask = 0
	parent.add_child(s)
	return s


func _montrer(parent: Node3D, m: Mesh, couches := 1, de := 0.0, a := 0.0, ombre := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) -> MeshInstance3D:
	if m == null or monde.headless:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.layers = couches
	mi.visibility_range_begin = de
	mi.visibility_range_end = a
	mi.cast_shadow = ombre
	parent.add_child(mi)
	return mi


func _creer(k: int) -> void:
	var c: Dictionary = _choses[k]
	var d: Dictionary = c["d"]
	var n := Node3D.new()
	add_child(n)
	n.position = d["pos"]
	n.rotation.y = d.get("rot", 0.0)
	n.set_meta("chose", k)
	_noeuds[k] = n
	match c["genre"]:
		"maison", "tour": _creer_murs(k, n, c)
		"grotte": _creer_grotte(n, c)
		"decor": _creer_decor(n, d)
		"caisse": _creer_caisse(n, d)
		"entree":
			var porte := _corps(n)
			Structures._habiller(porte, "#entree_" + d["niveau"])
			if not monde.headless:
				porte.add_child(Labo.lueur(Color(1.0, 0.85, 0.6), 9.0, Vector3(0, 3.4, 2.5), 1.2))
		"vehicule", "presence": figurer(n, c["genre"], d)


func _creer_murs(k: int, n: Node3D, c: Dictionary) -> void:
	var r: Dictionary = _moules[_cle_moule(c)]
	var corps := _corps(n)
	for f: Array in r["formes"]:
		var s := CollisionShape3D.new()
		s.shape = f[0]
		s.transform = f[1]
		corps.add_child(s)
	var tour: bool = c["genre"] == "tour"
	if not monde.headless:
		_montrer(n, r["m_dehors"], 1, 0.0, Ville.LOIN)
		_montrer(n, r["m_loin"], 1, Ville.LOIN)
		_montrer(n, r["m_ombre"], 1, 0.0, 220.0, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		_montrer(n, r["m_dedans"], 1 if tour else 3, 0.0, 90.0 if tour else Ville.DEDANS)
		_montrer(n, r["m_fonds"], 1, Ville.DEDANS)
	if tour:
		return
	var b: Batiment = r["plan"]
	for o: Array in r["objets"]:
		if not monde.headless:
			var mi := _montrer(n, Modeles.maille(o[0]), 3, 0.0, 28.0)
			mi.transform = o[1]
			if o.size() > 2 and o[2] > 0.0:
				var boite := mi.mesh.get_aabb()
				mi.scale = Vector3.ONE * o[2] / boite.size[boite.size.max_axis_index()]
				mi.position -= mi.basis * boite.get_center()
	_portes[k] = {"battants": b.battants(n, not monde.headless), "centre": n.global_transform * Vector3(b.porte.x, 0, b.p / 2), "face": n.global_basis.z, "angle": 0.0, "t": 0.0}
	if c["d"]["etat"] == "habitee" and not monde.headless:
		_lampes[k] = []
		for e in b.etages:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.78, 0.52)
			l.omni_range = 9.0
			l.omni_attenuation = 0.7
			l.light_specular = 0.3
			l.light_cull_mask = 2
			l.distance_fade_enabled = true
			l.distance_fade_begin = Ville.DEDANS - 14.0
			l.distance_fade_length = 12.0
			l.position = Vector3(0, b.y_etage(e) + b.haut - 0.7, 0.4)
			n.add_child(l)
			_lampes[k].append(l)


func _creer_grotte(n: Node3D, c: Dictionary) -> void:
	var r: Dictionary = _moules[_cle_moule(c)]
	var plan: PlanGrotte = c["d"]["plan"]
	n.rotation = Vector3.ZERO
	var corps := _corps(n)
	var s := CollisionShape3D.new()
	s.shape = r["forme"]
	corps.add_child(s)
	for o: Array in traces(c["d"]):
		var nom: String = o[0]
		var t: Transform3D = o[1]
		if nom.begins_with("decor/"):
			var f := CollisionShape3D.new()
			f.shape = Modeles.forme(nom)
			f.transform = t
			corps.add_child(f)
		if not monde.headless:
			_montrer(n, Modeles.maille(nom), 1, 0.0, 60.0).transform = t
	if monde.headless:
		return
	_montrer(n, r["maille"], 1, 0.0, 0.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var a := RandomNumberGenerator.new()
	a.seed = plan.graine + 1
	for q: Array in plan.lumieres:
		# Une grappe de cristaux qui éclaire
		var g := Node3D.new()
		n.add_child(g)
		g.position = q[0] - n.position
		var teinte: Color = q[1]
		for i in 5:
			var p := PrismMesh.new()
			var h := a.randf_range(0.4, 1.3)
			p.size = Vector3(0.22, h, 0.2)
			p.material = Modeles.materiau(teinte.lerp(Color(teinte.r * teinte.r, teinte.g * teinte.g, teinte.b * teinte.b), 0.8), 0.75)
			var mi := MeshInstance3D.new()
			mi.mesh = p
			mi.position = Vector3(a.randf_range(-0.5, 0.5), h * 0.4, a.randf_range(-0.5, 0.5))
			mi.rotation = Vector3(a.randf_range(-0.4, 0.4), a.randf() * TAU, a.randf_range(-0.4, 0.4))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 90.0
			g.add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = teinte
		l.light_energy = 2.2
		l.omni_range = 13.0
		l.omni_attenuation = 1.2
		l.position.y = 1.6
		l.distance_fade_enabled = true
		l.distance_fade_begin = 55.0
		l.distance_fade_length = 15.0
		g.add_child(l)


## Traces de ceux qui sont entrés dans une grotte : [modèle, place par rapport à l'entrée]. Toujours les mêmes.
static func traces(d: Dictionary) -> Array:
	var plan: PlanGrotte = d["plan"]
	var a := RandomNumberGenerator.new()
	a.seed = plan.graine
	var antre := plan.antre()
	var r := []
	for i in 14:
		var q := plan.monde((plan.salles[a.randi() % plan.salles.size()][0] as Vector2) + Vector2.from_angle(a.randf() * TAU) * a.randf_range(2.5, 5.5), 0.3)
		var nom: String = ["ressources/stone-chunks-small", "decor/barrel-large", "decor/crates-stacked"][a.randi() % 3]
		var t := Transform3D(Basis(Vector3.UP, a.randf() * TAU).scaled(Vector3.ONE * a.randf_range(0.6, 0.9)), q - d["pos"])
		if q.distance_to(antre) < 13.0:
			nom = "ressources/stone-chunks-small"
		r.append([nom, t])
	return r


func _creer_decor(n: Node3D, d: Dictionary) -> void:
	if Labo.connait(d["modele"]):
		Labo.poser(self, n, d["modele"], d["ech"])
		if d["modele"] in Labo.COULISSANTES:
			_portes[n.get_meta("chose")] = {"battants": Labo.vantaux(n, d["ech"], not monde.headless), "centre": n.global_position, "face": n.global_basis.z, "angle": 0.0, "t": 0.0, "glisse": d["ech"]}
		return
	if MobilierCasino.connait(d["modele"]):
		MobilierCasino.installer(n, d["modele"], d["ech"], monde.headless)
		return
	var corps := _corps(n)
	if d["modele"].begins_with("#"):
		Structures._habiller(corps, d["modele"])
		return
	if not monde.headless:
		var mi := _montrer(corps, Modeles.maille(d["modele"]), 1, 0.0, 0.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		mi.scale = Vector3.ONE * d["ech"]
		if d["modele"].begins_with("maisons/") or d["modele"].begins_with("props/") or d["modele"].begins_with("rue/"):
			mi.material_overlay = monde._patine(d["modele"])
		Catalogue.eclairer(corps, d["modele"], d["ech"])
	if d["solide"]:
		var c := CollisionShape3D.new()
		c.shape = Modeles.forme(d["modele"])
		c.scale = Vector3.ONE * d["ech"]
		corps.add_child(c)
	if d["modele"] == "nature/campfire-stones":
		var f := Effets.flamme(1.3)
		f.position.y = 0.2
		corps.add_child(f)


func _creer_caisse(n: Node3D, d: Dictionary) -> void:
	if monde.headless:
		return
	if d["table"].begins_with("carte_"):
		var carte := _montrer(n, Modeles.maille("acces/" + d["table"]), 1)
		carte.scale = Vector3.ONE * 2.4       # debout au-dessus de l'herbe, pour qu'on la voie
		carte.position.y = 0.55
		carte.rotation.x = PI / 2.0 - 0.25
		n.add_child(Labo.lueur(DB.CARTES_ACCES[d["table"]], 2.2, Vector3(0, 0.5, 0), 0.9))
		return
	var nom: String = "props/chest" if d["table"] in ["chef", "boss", "nid"] else ["ressources/containers-crate-medium-wood", "ressources/containers-crate-large"][int(d["table"] == "camp")]
	var mi := _montrer(n, Modeles.maille(nom), 1, 0.0, 0.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var b := mi.mesh.get_aabb()
	mi.scale = Vector3.ONE * (0.95 if d["table"] != "boss" else 1.4) / maxf(b.size.x, b.size.z)


## Éditeur : montre un véhicule ou des créatures tels qu'ils seront en jeu, immobiles et sous leur nom.
func figurer(n: Node3D, genre: String, d: Dictionary) -> void:
	if monde.headless:
		return
	var corps: Array[Entite] = []
	if genre == "vehicule":
		if DB.VEHICULES.has(d["type"]):
			corps.append(_statue("vehicule", Garage.etat_pose(d["type"], d["etat"]).merged({"type": d["type"], "couleur": 0, "salete": 0.2})))
	else:
		for i in mini(d["nombre"], 6):
			var f := Presences.fiche(monde, d["type"], d["pos"], "")
			if f.is_empty():
				return
			corps.append(_statue(f[0], f[1]))
			corps[-1].position = Presences.ecart(i, false)
	var haut := 0.0
	for e in corps:
		n.add_child(e)
		e.initialiser()
		if e.anim and e.clips.has("repos") and e.anim.has_animation(e.clips["repos"]):
			e.anim.play(e.clips["repos"])
			e.anim.advance(0.3)
		haut = maxf(haut, e.taille)
	if corps.is_empty():
		return
	var l := Label3D.new()
	l.text = corps[0].nom if genre == "vehicule" else Presences.nom_de(d["type"]) + (" × %d" % d["nombre"] if d["nombre"] > 1 else "")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font_size = 26
	l.outline_size = 9
	l.position.y = haut + 0.7
	l.visibility_range_end = 160.0
	l.modulate = {"zombie": Color(1.0, 0.55, 0.45), "humain": Color(1.0, 0.85, 0.5), "animal": Color(0.7, 1.0, 0.65), "blob": Color(0.7, 1.0, 0.65)}.get(d["type"].get_slice("/", 0), Color(0.7, 0.88, 1.0))
	n.add_child(l)


func _statue(genre: String, donnees: Dictionary) -> Entite:
	var e := monde.entites._nouvelle(genre)
	e.monde = monde
	e.genre = genre
	e.donnees = donnees
	e.process_mode = Node.PROCESS_MODE_DISABLED
	return e


# --- Portes : elles s'ouvrent devant tout ce qui passe ---

## Portes de maison, de ville ou de construction à moins de `loin` mètres : [[centre, direction de la sortie], ...]
func portes_pres(p: Vector3, loin: float) -> Array:
	var l := []
	for q: Dictionary in _portes.values():
		l.append([q["centre"], q["face"]])
	for v: Ville in monde.villes.values():
		if v.plan and v.contient(p, 14.0):
			for q in v.portes:
				if q:
					l.append([q["centre"], q["face"]])
	for s: Dictionary in monde.structures.pieces.values():
		if s["type"] == "mur_porte":
			l.append([s["t"].origin, s["t"].basis.z])
	return l.filter(func(x): return x[0].distance_squared_to(p) < loin * loin)


func _ouvrir_devant() -> void:
	for p: Dictionary in _portes.values():
		p["passage"] = false
	for e: Entite in monde.entites.liste.values():
		if e is Sac or e is Vehicule or e.mort or not (e is Joueur or e.is_physics_processing()):
			continue
		for p: Dictionary in _portes.values():
			if e.global_position.distance_squared_to(p["centre"]) < 5.0:
				if p["angle"] == 0.0:
					if not p["passage"]:
						Sons.jouer("porte", p["centre"])
					if not p["passage"] or e is Joueur:
						p["cote"] = Batiment.cote_libre(p, e.global_position)
				p["passage"] = true


func _battre(delta: float) -> void:
	for p: Dictionary in _portes.values():
		p["t"] = 1.5 if p.get("passage", false) else p["t"] - delta
		var voulu := 1.0 if p["t"] > 0.0 else 0.0
		if p["angle"] != voulu:
			p["angle"] = move_toward(p["angle"], voulu, delta * 2.6)
			if p.has("glisse"):
				Labo.glisser(p)
			else:
				Batiment.tourner(p)


# --- Renseignements ---

## 0 dehors, sinon la protection contre le froid : maison habitée, ruine, tour ou grotte.
func abri(p: Vector3) -> float:
	for b in gen.batiments:
		var v: Vector3 = p - b["pos"]
		if absf(v.x) < 11.0 and absf(v.z) < 11.0:
			var q := v.rotated(Vector3.UP, -b["rot"])
			if absf(q.x) < b["t"]["l"] / 2 and absf(q.z) < b["t"]["p"] / 2 and q.y > -1.0 and q.y < b["t"]["etages"] * 4.0:
				return 0.7 if b["etat"] == "habitee" else 0.4
	if monde.casino.dedans(p):
		return 0.7
	return 0.4 if sous_roche(p) or gen is GenerateurMonde and gen.sous_un_toit(p) else 0.0


## Dans une grotte ou une carte souterraine : rien de la surface n'y vient.
func sous_roche(p: Vector3) -> bool:
	return monde.arenes.en(p) or monde.sous_sols.en(p) != null or grotte_en(p) != null


func grotte_en(p: Vector3) -> PlanGrotte:
	for g in gen.grottes:
		if g["plan"].profondeur(p) > 0.5:
			return g["plan"]
	return null


## Distance à la caméra : à quel point on est dans le noir d'une grotte.
func noirceur(p: Vector3) -> float:
	for g in gen.grottes:
		if Vector2(p.x - g["pos"].x, p.z - g["pos"].z).length_squared() < 4200.0:
			return g["plan"].profondeur(p)
	return 0.0


# --- Éditeur ---

func ajouter(genre: String, d: Dictionary, i: int) -> int:
	_ranger(genre, d, i)
	return _choses.size() - 1


## La chose posée le plus près d'un point du sol, ou -1.
func plus_proche(p: Vector3) -> int:
	var r := -1
	var mieux := 1.0
	for k in _choses.size():
		if _choses[k].is_empty() or _choses[k]["genre"] == "grotte":
			continue
		var genre: String = _choses[k]["genre"]
		var v: Vector3 = _choses[k]["pos"] - p
		if genre in ["maison", "tour"] or absf(v.y) < 1.5:       # deux étages d'une maison ne se confondent pas
			v.y = 0.0
		elif genre in ["decor", "caisse"]:                        # un néon se retire en visant le sol dessous
			v.y *= 0.2
		var d: float = v.length() / {"maison": 8.0, "tour": 11.0, "decor": 4.0, "caisse": 2.5, "vehicule": 4.0, "presence": 3.5, "entree": 6.0}[genre]
		if d < mieux:
			mieux = d
			r = k
	return r


func enlever(k: int) -> void:
	_retirer(k)
	_choses[k] = {}


## Oublie ce qu'une ville fondée a remplacé, et remet le reste sur le nouveau sol.
func faire_place() -> void:
	for k in _choses.size():
		if _choses[k].is_empty():
			continue
		if _choses[k]["d"].get("retire", false):
			enlever(k)
		else:
			_choses[k]["pos"] = _choses[k]["d"]["pos"]
	redresser()


## Ce qui est posé dans un rectangle.
func dans(r: Rect2) -> Array:
	return _choses.filter(func(c): return not c.is_empty() and r.has_point(Vector2(c["pos"].x, c["pos"].z)))


func redresser() -> void:
	for k: int in _noeuds:
		_noeuds[k].position = _choses[k]["d"]["pos"]
		_choses[k]["pos"] = _choses[k]["d"]["pos"]
