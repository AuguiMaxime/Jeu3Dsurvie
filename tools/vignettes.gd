extends Node
## Fabrique les images de l'éditeur de carte, en l'ouvrant et en photographiant tout ce qu'il propose :
##   godot --path . res://tools/vignettes.tscn
## À relancer après l'ajout de choses à poser. Écrit assets/vignettes/*.webp et scripts/monde/vignettes_donnees.gd.

var vp := SubViewport.new()
var cam := Camera3D.new()


func _ready() -> void:
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	var r := Retouches.new()
	r.graine = 42
	r.nom = "vignettes"
	r.generation = 4
	Reseau.editer(r)
	while not (get_tree().current_scene is Monde and get_tree().current_scene.has_node("Editeur")):
		await get_tree().process_frame
	var m: Monde = get_tree().current_scene
	var e: Editeur = m.get_node("Editeur")
	get_tree().root.disable_3d = true
	_studio()
	var ou := {}
	var planche: Image = null
	var a_part := "casino" in OS.get_cmdline_user_args()          # la planche du casino, seule
	for c: String in ["Casino"] if a_part else Editeur.A_POSER.filter(func(x): return x != "Casino") + ["Nature"]:
		for n: String in e.outils_de(c):
			var cle := e.cle_image(c, n)
			if cle == "" or ou.has(cle) or n == Editeur.CASINO_GARNI:
				continue
			var scene := Node3D.new()
			vp.add_child(scene)
			if c == "Maisons":
				await _maison(e, m, scene, n)
			elif c == "Labos entiers":          # sans toit : on reconnaît le plan
				for q: Array in Labos.pieces(n):
					if not q[0] in Labo.TOITS and not (q[3] == 0 and Labos.PLANS[n].size() > 1 and q[0].begins_with("#l_neon")):
						var mi := MeshInstance3D.new()
						mi.mesh = Pieces.obtenir(q[0])["maille"]
						mi.transform = Transform3D(Basis(Vector3.UP, q[2]), q[1])
						scene.add_child(mi)
			elif c == "Nature":
				_ajouter(scene, Modeles.maille(Editeur.ARBRES[n][1][0]))
			else:
				_chose(e, m, scene, c, n)
			await get_tree().process_frame
			_cadrer(scene, c in Editeur.CREATURES)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(Vignettes.COTE, Vignettes.COTE, Image.INTERPOLATE_LANCZOS)
			var k := ou.size()
			if k % 256 == 0:
				_ecrire(planche, k / 256 - 1)
				planche = Image.create_empty(Vignettes.COTE * 16, Vignettes.COTE * 16, false, Image.FORMAT_RGBA8)
			planche.blit_rect(img, Rect2i(0, 0, Vignettes.COTE, Vignettes.COTE), Vector2i(k % 16, k % 256 / 16) * Vignettes.COTE)
			ou[cle] = k
			scene.free()
		print("VIGNETTES ", c, " ", ou.size())
	if a_part:
		planche.get_region(Rect2i(0, 0, Vignettes.COTE * 16, Vignettes.COTE * ceili(ou.size() / 16.0))).save_webp("res://assets/vignettes/casino.webp", true, 0.86)
		get_tree().quit()
		return
	_ecrire(planche, (ou.size() - 1) / 256)
	var f := FileAccess.open("res://scripts/monde/vignettes_donnees.gd", FileAccess.WRITE)
	f.store_string("class_name VignettesDonnees\n## Écrit par tools/vignettes.gd : ne pas modifier à la main. Image de chaque chose à poser, par numéro.\n\nconst OU := %s\n" % JSON.stringify(ou, "\t", false))
	f.close()
	get_tree().quit()


func _ecrire(planche: Image, k: int) -> void:
	if planche:
		DirAccess.make_dir_recursive_absolute("res://assets/vignettes")
		planche.save_webp("res://assets/vignettes/%d.webp" % k, true, 0.86)


func _studio() -> void:
	vp.size = Vector2i.ONE * Vignettes.COTE * 2
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.75
	vp.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.6, 0)
	l.light_energy = 1.4
	vp.add_child(l)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 900.0
	vp.add_child(cam)
	cam.current = true


func _ajouter(n: Node3D, m: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	n.add_child(mi)


func _chose(e: Editeur, m: Monde, scene: Node3D, c: String, n: String) -> void:
	e.categorie = c
	e.outil = n
	var o := e._choix()
	var genre: String = o.get("genre", "decor")
	if genre in ["vehicule", "presence"]:
		m.paysage.figurer(scene, genre, {"type": o["modele"], "etat": o.get("etat", ""), "nombre": 1, "pos": e.cam.position})
	elif genre == "caisse":
		m.paysage._creer_caisse(scene, {"table": o["modele"]})
	elif genre == "entree":
		_ajouter(scene, Pieces.obtenir("#entree_" + o["modele"])["maille"])
	elif Labo.connait(o["modele"]):
		Labo.poser(m.paysage, scene, o["modele"], 1.0)
		if o["modele"].begins_with("#l_sang"):       # une tache se projette : il lui faut un sol, ou un mur
			var b := MeshInstance3D.new()
			b.mesh = BoxMesh.new()
			b.mesh.size = Vector3(2.4, 0.1, 2.4)
			b.position.y = -0.05
			scene.add_child(b)
	elif o["modele"].begins_with("#"):
		_ajouter(scene, Pieces.obtenir(o["modele"])["maille"])
	else:
		_ajouter(scene, Modeles.maille(o["modele"]))


## Une maison se construit à côté : on la pose, on attend, on en prend une copie.
func _maison(e: Editeur, m: Monde, scene: Node3D, n: String) -> void:
	var p := e.cam.position + Vector3(0, 0, -60)
	p.y = m.gen.hauteur(p.x, p.z)
	e._choisir("Maisons", n)
	e._curseur = p
	e.rot = 0.0
	e._commencer()
	e._poser(p, 0.0)
	e._finir()
	var k := -1
	for q in m.paysage._choses.size():
		if not m.paysage._choses[q].is_empty() and m.paysage._choses[q]["genre"] in ["maison", "tour"] and m.paysage._choses[q]["pos"].distance_to(p) < 1.0:
			k = q
	for i in 600:
		if m.paysage._noeuds.has(k):
			break
		await get_tree().process_frame
	if m.paysage._noeuds.has(k):
		var c: Node3D = m.paysage._noeuds[k].duplicate(0)
		c.transform = Transform3D.IDENTITY
		scene.add_child(c)
	e.annuler()


func _cadrer(scene: Node3D, vivant: bool) -> void:
	var b := AABB()
	for v: Node in scene.find_children("*", "VisualInstance3D", true, false):
		if v is Label3D:
			v.visible = false
		elif v is Light3D:
			v.visible = false
		elif v is GeometryInstance3D:
			v.visibility_range_begin = 0.0 if v.visibility_range_begin < 40.0 else v.visibility_range_begin
			if v.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or v is CPUParticles3D or v.visibility_range_begin > 0.0 or v is MeshInstance3D and v.skin:
				continue
			var a: AABB = v.global_transform * v.get_aabb()
			b = a if b.size == Vector3.ZERO else b.merge(a)
	if vivant or b.size == Vector3.ZERO or not scene.find_children("*", "Skeleton3D", true, false).is_empty():
		for s: Skeleton3D in scene.find_children("*", "Skeleton3D", true, false):
			for i in s.get_bone_count():
				var os := s.get_bone_name(i)
				if os in ["Root", "Bone"] or os.begins_with("Pole") or os.begins_with("PT") or "IK" in os:
					continue
				var q := s.global_transform * s.get_bone_global_pose(i).origin
				b = AABB(q, Vector3.ONE * 0.01) if b.size == Vector3.ZERO else b.expand(q)
		b = b.grow(0.16)
	var d := Vector3(4, 3.2, 6).normalized()
	cam.look_at_from_position(b.get_center() + d * (b.size.length() + 2.0), b.get_center())
	var v := cam.global_transform.affine_inverse() * b
	cam.size = maxf(maxf(v.size.x, v.size.y) * 1.03, 0.05)
