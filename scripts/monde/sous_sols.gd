class_name SousSols
extends Node3D
## Les cartes souterraines : on y entre par une porte posée dans l'éditeur, avec la bonne carte d'accès.
## Chacune ne se charge que lorsqu'un joueur y entre, et s'efface quand tout le monde est sorti. L'hôte décide.

const PORTEE := 4.2

var monde: Monde
var ouverts := {}                # cartes d'accès déjà validées dans ce monde : id -> vrai
var ville_ouverte := false       # la ville souterraine reste fermée tant que l'histoire ne l'ouvre pas
var ouvert_edition := ""         # carte souterraine ouverte dans l'éditeur
var lumiere := true              # éditeur : lumière de travail
var _la := {}                    # id -> {noeud, blocs}
var _mats := {}
var _t := 0.0


func construire() -> void:
	monde.gen.sous_sols = SousSol.toutes(monde.gen.demi, monde.gen.retouches)


func par_id(id: String) -> SousSol:
	for s in monde.gen.sous_sols:
		if s.id == id:
			return s
	return null


func en(p: Vector3) -> SousSol:
	return monde.gen.sous_sol_en(p.x, p.z)


# ============================================================ Chargement

func _physics_process(delta: float) -> void:
	if monde.gen == null or monde.gen.sous_sols.is_empty():
		return
	if monde.local and not monde.edition:          # une partie reprise au fond d'une grotte
		var s := en(monde.local.global_position)
		if s and not _la.has(s.id):
			charger(s)
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var utiles := {}
	if monde.edition:
		utiles[ouvert_edition] = true
	else:
		for j in monde.entites.joueurs():
			var s := en(j.global_position)
			if s and (j.local or multiplayer.is_server()):
				utiles[s.id] = true
				if not _la.has(s.id):
					charger(s)
	for id: String in _la.keys():
		if not utiles.has(id):
			_la[id]["noeud"].queue_free()
			_la.erase(id)


## Appelé avant de poser quelqu'un quelque part.
func preparer(p: Vector3) -> void:
	var s := en(p)
	if s:
		charger(s)


func charger(s: SousSol) -> void:
	if _la.has(s.id):
		return
	s.preparer()
	var n := Node3D.new()
	n.name = "SousSol_" + s.id
	add_child(n)
	n.position = s.centre
	_la[s.id] = {"noeud": n, "blocs": {}}
	for bz in s.morceaux():
		for bx in s.morceaux():
			_bloc(s, Vector2i(bx, bz))
	if monde.edition:            # vu d'en haut, la roche pleine est noire
		var fond := MeshInstance3D.new()
		var plan := PlaneMesh.new()
		plan.size = Vector2.ONE * 2600.0
		var noir := StandardMaterial3D.new()
		noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		noir.albedo_color = Color(0.012, 0.013, 0.016)
		plan.material = noir
		fond.mesh = plan
		n.add_child(fond)
		fond.position.y = 3.0 - s.centre.y
	# La porte de sortie, face au fond de la grotte
	var porte := StaticBody3D.new()
	porte.collision_layer = 1
	porte.collision_mask = 0
	n.add_child(porte)
	porte.position = s.porte() - s.centre
	porte.rotation.y = PI
	Structures._habiller(porte, "#entree_" + s.id)
	if not monde.headless:
		porte.add_child(Labo.lueur(Color(1.0, 0.85, 0.6), 14.0, Vector3(0, 3.4, 2.5), 1.6))


## Refait les morceaux touchés par une zone (éditeur).
func refaire(s: SousSol, zone: Rect2) -> void:
	if not _la.has(s.id):
		return
	var o := Vector2(s.centre.x - s.demi, s.centre.z - s.demi)
	var a := Vector2i(((zone.position - o) / s.pas - Vector2.ONE * 2).floor()) / SousSol.BLOC
	var b := Vector2i(((zone.end - o) / s.pas + Vector2.ONE * 2).ceil()) / SousSol.BLOC
	for bz in range(maxi(a.y, 0), mini(b.y, s.morceaux() - 1) + 1):
		for bx in range(maxi(a.x, 0), mini(b.x, s.morceaux() - 1) + 1):
			_bloc(s, Vector2i(bx, bz))


func _bloc(s: SousSol, c: Vector2i) -> void:
	var blocs: Dictionary = _la[s.id]["blocs"]
	if blocs.has(c):
		blocs[c].queue_free()
		blocs.erase(c)
	var t := s.tailler(c.x, c.y)
	if t.is_empty():
		return
	var corps := StaticBody3D.new()
	corps.collision_layer = 1
	corps.collision_mask = 0
	_la[s.id]["noeud"].add_child(corps)
	blocs[c] = corps
	var faces := PackedVector3Array()
	for k in (1 if monde.edition else 2):         # l'éditeur regarde à travers la voûte
		for i: int in t[k][3]:
			faces.append(t[k][0][i])
	if not faces.is_empty():
		var forme := ConcavePolygonShape3D.new()
		forme.backface_collision = true
		forme.set_faces(faces)
		var f := CollisionShape3D.new()
		f.shape = forme
		corps.add_child(f)
	if monde.headless:
		return
	for k in 2:
		if t[k][3].is_empty():
			continue
		var tab := []
		tab.resize(Mesh.ARRAY_MAX)
		tab[Mesh.ARRAY_VERTEX] = t[k][0]
		tab[Mesh.ARRAY_NORMAL] = t[k][1]
		tab[Mesh.ARRAY_COLOR] = t[k][2]
		tab[Mesh.ARRAY_INDEX] = t[k][3]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
		m.surface_set_material(0, _matiere(s.id))
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k == 1 and monde.edition else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		corps.add_child(mi)


## La roche des grottes, visible seulement du bon côté : vue d'en haut, la voûte ne cache rien.
func _matiere(id: String) -> ShaderMaterial:
	if not _mats.has(id):
		var sh := Shader.new()
		sh.code = (load("res://assets/shaders/roche.gdshader") as Shader).code.replace("cull_disabled", "cull_back")
		var mat := ShaderMaterial.new()
		mat.shader = sh
		monde.terrain.regler_matiere(mat)
		var c: Color = SousSol.PLANS[id]["teinte"]
		mat.set_shader_parameter("teinte", Vector3(c.r, c.g, c.b))
		mat.set_shader_parameter("brillant", SousSol.PLANS[id]["brillant"])
		par_id(id).peint.montrer(mat)
		_mats[id] = mat
	return _mats[id]


func rafraichir_sol(s: SousSol) -> void:
	if not monde.headless:
		s.peint.montrer(_matiere(s.id))


# ============================================================ Portes et cartes d'accès

func _porte_proche(p: Vector3, dir: Vector3) -> int:
	for i in monde.gen.entrees.size():
		var e: Dictionary = monde.gen.entrees[i]
		if _devant(e["pos"], e["rot"], p, dir):
			return i
	return -1


func _devant(ou: Vector3, rot: float, p: Vector3, dir: Vector3) -> bool:
	var v := ou + Vector3(0, 0, 1.2).rotated(Vector3.UP, rot) - p
	return absf(v.y) < 3.5 and Vector2(v.x, v.z).length() < PORTEE and (dir * Vector3(1, 0, 1)).angle_to(v * Vector3(1, 0, 1)) < 1.3


## Ce que le joueur peut faire devant une porte, ou rien.
func cible(p: Vector3, dir: Vector3, j: Joueur) -> Dictionary:
	var ici := en(p)
	if ici and _devant(ici.porte(), PI, p, dir):
		return {"genre": "sortie_grotte", "id": 0, "texte": "Remonter à la surface"}
	var i := _porte_proche(p, dir)
	if i < 0:
		return {}
	var s := par_id(monde.gen.entrees[i]["niveau"])
	if s == null:
		return {}
	if s.id == "ville" and not ville_ouverte:
		return {"genre": "", "id": i, "texte": "Porte scellée. Rien ne l'ouvre."}
	if ouverts.has(s.id):
		return {"genre": "entree_grotte", "id": i, "texte": "Entrer : " + s.nom}
	var nom: String = DB.OBJETS[s.carte]["nom"]
	if Inventaire.compter(j.fiche.get("inv", []), s.carte) > 0:
		return {"genre": "entree_grotte", "id": i, "texte": "Valider : " + nom}
	return {"genre": "", "id": i, "texte": "%s : verrouillée. Il faut : %s" % [s.nom, nom]}


## Côté hôte : première pression, la carte est validée ; deuxième, on entre.
func utiliser(j: Joueur, i: Variant) -> void:
	if not i is int or i < 0 or i >= monde.gen.entrees.size() or monde.gen.entrees[i]["pos"].distance_to(j.global_position) > PORTEE + 3.0:
		return
	var s := par_id(monde.gen.entrees[i]["niveau"])
	if s == null or (s.id == "ville" and not ville_ouverte):
		return
	if not ouverts.has(s.id):
		if Inventaire.compter(j.fiche["inv"], s.carte) > 0:
			_etat.rpc(ouverts.merged({s.id: true}), ville_ouverte)
			Sons.jouer("ramasser", j.global_position)
			monde.actions.prevenir(j, "Carte acceptée : %s. {interagir} pour entrer." % s.nom)
		return
	j.fiche["surface"] = monde.gen.entrees[i]["pos"] + Vector3(0, 0.3, 4.0).rotated(Vector3.UP, monde.gen.entrees[i]["rot"])
	voyager(j, s.nom, s)


func sortir(j: Joueur) -> void:
	var s := en(j.global_position)
	if s and s.porte().distance_to(j.global_position) < PORTEE + 3.0:
		var p := surface(j)
		p.y = maxf(p.y, monde.gen.hauteur(p.x, p.z) + 0.3)
		voyager(j, "Retour à la surface", null, p)


func voyager(j: Joueur, titre: String, s: SousSol, vers := Vector3.ZERO) -> void:
	_ecran.rpc_id(j.pair, titre)
	await get_tree().create_timer(0.25).timeout      # l'écran de chargement d'abord
	if not is_instance_valid(j) or not j.is_inside_tree() or j.mort:
		return
	if s:
		charger(s)
		vers = s.arrivee() + Vector3.UP * 0.3
	monde.actions.teleporter(j, vers)


@rpc("authority", "call_local", "reliable")
func _ecran(titre: String) -> void:
	var de := monde.local.global_position if monde.local else Vector3.ZERO
	monde.interface.chargement(0.4, titre + "...")
	var t := 0.0
	while t < 6.0 and is_inside_tree() and (monde.local == null or monde.local.global_position.distance_to(de) < 100.0):
		await get_tree().process_frame
		t += get_process_delta_time()
	if not is_inside_tree():
		return
	monde.interface.chargement(0.9, titre + "...")
	await get_tree().create_timer(0.4).timeout
	if is_inside_tree():
		monde.interface.chargement(-1.0)


@rpc("authority", "call_local", "reliable")
func _etat(o: Dictionary, v: bool) -> void:
	ouverts = o
	ville_ouverte = v


## À appeler quand l'histoire ouvrira la ville souterraine. Côté hôte.
func ouvrir_ville() -> void:
	_etat.rpc(ouverts, true)


## L'endroit de la surface qui correspond à un joueur : le sien, ou la porte par laquelle il est descendu.
func surface(j: Joueur) -> Vector3:
	var s := en(j.global_position)
	if s == null:
		return j.global_position
	if j.fiche.get("surface") is Vector3 and en(j.fiche["surface"]) == null:
		return j.fiche["surface"]
	for e in monde.gen.entrees:
		if e["niveau"] == s.id:
			return e["pos"] + Vector3(0, 0.3, 4.0).rotated(Vector3.UP, e["rot"])
	return monde.gen.depart


func exporter() -> Dictionary:
	return {"ouverts": ouverts, "ville": ville_ouverte}


func importer(d: Dictionary) -> void:
	ouverts = d.get("ouverts", {})
	ville_ouverte = d.get("ville", false)
