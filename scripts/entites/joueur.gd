class_name Joueur
extends Entite
## Personnage d'un joueur. Son propriétaire le déplace, l'hôte gère sa vie et son sac.

const MARCHE := 3.3
const COURSE := 5.9
const ACCROUPI := 1.7
const SAUT := 7.2
const LOCO := ["repos", "marche", "course", "recul", "vise", "mort", "accroupi", "nage"]

var pair := 1
var ident := ""
var fiche := {}            # inventaire, vie, compétences... (complet chez l'hôte et chez son joueur)
var local := false
var accroupi := false
var en_cage := false
var objet_main := ""

var souffle := 100.0
var souffle_max := 100.0
var _essouffle := false
var cam_pivot: Node3D
var bras: SpringArm3D
var camera: Camera3D
var lacet := 0.0
var tangage := -0.15
var viser := false
var _cadence := 0.0
var _envoi := 0.0
var _arbre: AnimationTree
var _loco := ""
var _attache: BoneAttachment3D
var _mi_main: Node3D
var _flamme: Node3D
var _face := 0.0
var _secousse := 0.0
var construction: Construction
var cible := {}            # ce que le joueur peut utiliser avec E
var maintien := 0.0
var _pas := 0.0


func initialiser() -> void:
	pair = donnees["pair"]
	ident = donnees["id"]
	nom = donnees["nom"]
	local = pair == multiplayer.get_unique_id()
	collision_layer = 4
	collision_mask = 1 | 2 | 8
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "recul": "Run_Back", "vise": "Idle_Gun_Pointing", "mort": "Death", "accroupi": "Walk", "nage": "Walk",
		"attaque": "Sword_Slash", "poing": "Punch_Right", "tir": "Gun_Shoot", "prendre": "Interact", "touche": "HitRecieve"}
	charger_modele(donnees.get("modele", "personnages/adventurer"), 1.8)
	capsule(0.34, 1.75)
	_creer_arbre()
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	_attache = BoneAttachment3D.new()
	sq.add_child(_attache)
	for i in sq.get_bone_count():
		var n := sq.get_bone_name(i)
		if n.begins_with("Wrist") and n.ends_with("R"):
			_attache.bone_name = n
	if local:
		_creer_camera()
		construction = Construction.new()
		construction.joueur = self
		add_child(construction)
	else:
		var l := Label3D.new()
		l.text = nom
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position.y = 2.15
		l.font_size = 44
		l.outline_size = 12
		l.pixel_size = 0.005
		l.no_depth_test = true
		add_child(l)
	tenir(donnees.get("main", ""))


## Animations : les jambes marchent pendant que le haut du corps frappe.
func _creer_arbre() -> void:
	if anim == null:
		return
	var bt := AnimationNodeBlendTree.new()
	var tr := AnimationNodeTransition.new()
	tr.input_count = LOCO.size()
	tr.xfade_time = 0.18
	bt.add_node("loco", tr)
	for i in LOCO.size():
		tr.set_input_name(i, LOCO[i])
		var a := AnimationNodeAnimation.new()
		a.animation = clips[LOCO[i]]
		bt.add_node("a_" + LOCO[i], a)
		bt.connect_node("loco", i, "a_" + LOCO[i])
	var act := AnimationNodeAnimation.new()
	act.animation = clips["attaque"]
	bt.add_node("act", act)
	bt.add_node("vit", AnimationNodeTimeScale.new())
	bt.connect_node("vit", 0, "act")
	var os := AnimationNodeOneShot.new()
	os.fadein_time = 0.08
	os.fadeout_time = 0.15
	os.filter_enabled = true
	var modele_anim := anim.get_animation(clips["attaque"])
	for t in modele_anim.get_track_count():
		var ch := modele_anim.track_get_path(t)
		var os_nom := str(ch).get_slice(":", 1)
		for prefixe in ["Abdomen", "Torso", "Chest", "Neck", "Head", "Shoulder", "UpperArm", "LowerArm", "Wrist", "Index", "Middle", "Ring", "Pinky", "Thumb"]:
			if os_nom.begins_with(prefixe):
				os.set_filter_path(ch, true)
	bt.add_node("tir", os)
	bt.connect_node("tir", 0, "loco")
	bt.connect_node("tir", 1, "vit")
	bt.connect_node("output", 0, "tir")
	_arbre = AnimationTree.new()
	_arbre.tree_root = bt
	modele.add_child(_arbre)
	_arbre.anim_player = _arbre.get_path_to(anim)
	_arbre.active = true


func animer(_delta: float) -> void:
	if _flamme:
		_flamme.global_rotation = Vector3.ZERO     # les flammes montent toujours
	if _arbre == null:
		return
	var e := etat if etat in LOCO else "repos"
	if e != _loco:
		_loco = e
		_arbre["parameters/loco/transition_request"] = e
	# Accroupi : on abaisse simplement le corps
	modele.position.y = lerpf(modele.position.y, -0.28 if etat == "accroupi" else 0.0, 0.2)


func action(clip: String, vitesse := 1.0) -> void:
	if _arbre == null or not anim.has_animation(clip):
		return
	((_arbre.tree_root as AnimationNodeBlendTree).get_node("act") as AnimationNodeAnimation).animation = clip
	_arbre["parameters/vit/scale"] = vitesse
	_arbre["parameters/tir/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


func tenir(id: String) -> void:
	objet_main = id
	_flamme = null
	if _mi_main:
		_mi_main.queue_free()
		_mi_main = null
	if id == "" or not DB.OBJETS.has(id):
		return
	_mi_main = Node3D.new()
	_attache.add_child(_mi_main)
	var mi := Modeles.objet(id)
	# L'os de la main garde l'échelle du modèle : on la compense.
	var sq := _attache.get_parent() as Node3D
	var ech := sq.global_basis.get_scale().x if is_inside_tree() else 1.0
	_mi_main.scale = Vector3.ONE / maxf(ech, 0.0001)
	var type: String = DB.OBJETS[id]["type"]
	var pose := Basis.IDENTITY
	match id:
		"torche":
			pose = Basis(Vector3.BACK, 2.7)
		"arc":
			pose = Basis.from_euler(Vector3(0, PI / 2, PI / 2))
		"fusil":
			pose = Basis.from_euler(Vector3(-PI / 2, 0, 0))
		_:
			# Outils et armes : pointés vers l'avant et un peu vers le haut
			pose = Basis(Vector3.BACK, 2.15) if type in ["outil", "arme"] else Basis.IDENTITY
	mi.basis = pose.scaled(mi.scale)
	mi.position = Vector3(0, 0.09, 0.02)
	_mi_main.add_child(mi)
	if DB.OBJETS[id].get("lumiere", false):
		var f := Effets.flamme(0.55)
		f.position = mi.position + pose * Vector3(0, 0.38, 0)
		_mi_main.add_child(f)
		_flamme = f


func niveau(comp: String) -> int:
	return fiche.get("niv", {}).get(comp, 0)


## Facteur de repérage par les ennemis.
func visibilite() -> float:
	var v := 1.0
	if etat == "accroupi" or accroupi:
		v = 0.55 - niveau("discretion") * 0.006
	elif etat == "course":
		v = 1.25
	if monde.ciel.nuit() and objet_main == "torche":
		v *= 1.4
	return v


# --- Boucle ---

func _physics_process(delta: float) -> void:
	animer(delta)
	if not local:
		suivre_reseau(delta)
		return
	_bouger(delta)
	_envoi -= delta
	if _envoi <= 0.0:
		_envoi = 0.05
		if not simule():
			monde.entites.envoyer_joueur.rpc_id(1, position, rotation.y, ETATS.find(etat))


func recevoir(p: Vector3, rot: float, e: int) -> void:
	if not local:
		super(p, rot, e)


func _bouger(delta: float) -> void:
	_cadence -= delta
	var libre := monde.jeu_actif() and not mort
	var entree := Input.get_vector("gauche", "droite", "avant", "arriere") if libre else Vector2.ZERO
	var dir := Vector3(entree.x, 0, entree.y).rotated(Vector3.UP, lacet)
	if libre and Input.is_action_just_pressed("accroupi"):
		accroupi = not accroupi
	souffle_max = 100.0 + niveau("endurance") * 3.0
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	viser = libre and Input.is_action_pressed("viser") and arme.get("type", "") == "tir" and not construction.active()
	var eau := position.y < -0.55 and monde.gen.hauteur(position.x, position.z) < -0.9
	var veut_courir := libre and Input.is_action_pressed("courir") and entree.length() > 0.2 and not viser and not eau
	if _essouffle and souffle > 25.0:
		_essouffle = false
	var court := veut_courir and not _essouffle
	if court:
		accroupi = false
		souffle -= delta * 11.0
		if souffle <= 0.0:
			_essouffle = true
	else:
		souffle += delta * (16.0 if entree.length() < 0.1 else 10.0) * (0.4 if fiche.get("faim", 100.0) < 10.0 or fiche.get("soif", 100.0) < 10.0 else 1.0)
	souffle = clampf(souffle, 0.0, souffle_max)
	var v := COURSE * (1.0 + niveau("endurance") * 0.006) if court else MARCHE
	if accroupi:
		v = ACCROUPI
	if viser:
		v = 1.9
	if eau:
		v = 2.0
	var accel := 12.0 if is_on_floor() or eau else 3.0
	velocity.x = lerpf(velocity.x, dir.x * v, clampf(accel * delta, 0, 1))
	velocity.z = lerpf(velocity.z, dir.z * v, clampf(accel * delta, 0, 1))
	velocity.y -= GRAVITE * delta
	if eau:
		velocity.y = (-0.95 - position.y) * 4.0
	elif libre and Input.is_action_just_pressed("sauter") and is_on_floor() and souffle > 8.0:
		velocity.y = SAUT
		souffle -= 8.0
		accroupi = false
	move_and_slide()
	var sol := monde.gen.hauteur(position.x, position.z)
	if position.y < sol - 1.0:
		position.y = sol + 0.3
		velocity.y = 0.0
	# Orientation
	_face -= delta
	if viser or _face > 0.0:
		rotation.y = lerp_angle(rotation.y, lacet + PI, clampf(16.0 * delta, 0, 1))
	elif dir.length() > 0.1:
		tourner_vers(dir, delta, 12.0)
	var allure := Vector2(velocity.x, velocity.z).length()
	if mort:
		etat = "mort"
	elif eau:
		etat = "nage"
	elif viser:
		etat = "vise" if allure < 0.5 else "marche"
	elif accroupi:
		etat = "accroupi" if allure > 0.4 else "repos"
	elif allure > 4.3:
		etat = "course"
	elif allure > 0.4:
		etat = "marche"
	else:
		etat = "repos"
	_pas -= allure * delta
	if _pas < 0.0 and is_on_floor():
		_pas = 1.9
		Sons.jouer("pas", global_position)
	if libre:
		_actions(delta)


func _actions(delta: float) -> void:
	for i in DB.TAILLE_BARRE:
		if Input.is_action_just_pressed("case_%d" % (i + 1)):
			construction.arreter()
			monde.actions.choisir.rpc_id(1, i)
	if construction.active():
		construction.maj(delta)
		return
	var type: String = DB.OBJETS.get(objet_main, {}).get("type", "")
	if Input.is_action_pressed("frapper"):
		if objet_main == "collier":
			_dresser(delta)
		elif type == "conso" and Input.is_action_just_pressed("frapper"):
			monde.actions.utiliser.rpc_id(1, fiche["main"])
		elif _cadence <= 0.0 and souffle > 5.0 and type != "conso":
			_attaquer(type)
	if Input.is_action_just_released("frapper"):
		monde.interface.jauge(-1.0)
	cible = monde.actions.trouver_cible(self)
	monde.interface.invite(cible)
	if cible.has("maintenir"):
		if Input.is_action_pressed("interagir"):
			maintien += delta
			monde.interface.jauge(maintien / cible["maintenir"])
			if maintien >= cible["maintenir"]:
				maintien = 0.0
				monde.interface.jauge(-1.0)
				monde.actions.interagir.rpc_id(1, cible["genre"], cible["id"])
		elif maintien > 0.0:
			maintien = 0.0
			monde.interface.jauge(-1.0)
	elif Input.is_action_just_pressed("interagir") and not cible.is_empty():
		monde.actions.interagir.rpc_id(1, cible["genre"], cible["id"])
	if Input.is_action_just_pressed("ordre"):
		monde.actions.ordre_rapide.rpc_id(1)
	if Input.is_action_just_pressed("jeter"):
		monde.actions.jeter.rpc_id(1, "inv", fiche["main"])


func _attaquer(type: String) -> void:
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	if type == "tir":
		if Inventaire.compter(fiche["inv"], arme["munition"]) <= 0:
			monde.interface.message("Plus de munitions : %s" % DB.nom_objet(arme["munition"]))
			_cadence = 0.6
			return
		_face = 0.7
		_secousse = 0.05 if objet_main == "fusil" else 0.012
	else:
		souffle -= 5.0
		_face = 0.6
	_cadence = arme.get("cadence", 0.6)
	var but := point_vise(200.0)
	var bouche := global_position + Vector3.UP * 1.42
	monde.actions.attaquer.rpc_id(1, (but - bouche).normalized(), -camera.global_basis.z)


var _ping := 0.0
func _dresser(delta: float) -> void:
	_face = 0.3
	_ping -= delta
	if _ping <= 0.0:
		_ping = 0.2
		var a := monde.entites.animal_vise(self, avant_camera())
		if a:
			monde.actions.dresser.rpc_id(1, a.eid)
		else:
			monde.interface.message("Approche-toi d'un animal sauvage et regarde-le.")
			_ping = 1.5


# --- Caméra ---

func _creer_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.top_level = true
	add_child(cam_pivot)
	bras = SpringArm3D.new()
	bras.spring_length = 3.4
	bras.margin = 0.15
	bras.collision_mask = 1 | 2
	var f := SphereShape3D.new()
	f.radius = 0.18
	bras.shape = f
	bras.position = Vector3(0.55, 0, 0)
	bras.add_excluded_object(get_rid())
	cam_pivot.add_child(bras)
	camera = Camera3D.new()
	camera.fov = 72
	camera.far = 1600.0
	bras.add_child(camera)
	camera.make_current()
	lacet = rotation.y + PI


func avant_camera() -> Vector3:
	return Vector3(-sin(lacet), 0, -cos(lacet))


func point_vise(portee: float, masque := 1 | 2 | 8) -> Vector3:
	var de := camera.global_position
	var vers := -camera.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(de + vers * bras.get_hit_length(), de + vers * portee, masque, [get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r["position"] if not r.is_empty() else de + vers * portee


func _unhandled_input(ev: InputEvent) -> void:
	if not local or not monde.jeu_actif():
		return
	if ev is InputEventMouseMotion:
		var s := 0.0023 * Reglages.sensibilite * (0.55 if viser else 1.0)
		lacet -= ev.relative.x * s
		tangage = clampf(tangage - ev.relative.y * s, -1.25, 1.1)
	elif ev is InputEventMouseButton and ev.pressed and not construction.active():
		var sens := 0
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			sens = 1
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			sens = -1
		if sens != 0 and not fiche.is_empty():
			monde.actions.choisir.rpc_id(1, posmod(fiche["main"] + sens, DB.TAILLE_BARRE))


func secouer(f: float) -> void:
	_secousse = maxf(_secousse, f)


func _process(delta: float) -> void:
	if not local:
		return
	var h := 1.62 if etat != "accroupi" else 1.25
	cam_pivot.global_position = cam_pivot.global_position.lerp(global_position + Vector3.UP * h, 1.0 - exp(-22.0 * delta))
	if cam_pivot.global_position.distance_to(global_position) > 8.0:
		cam_pivot.global_position = global_position + Vector3.UP * h
	_secousse = maxf(_secousse - delta * 0.12, 0.0)
	cam_pivot.rotation = Vector3(tangage + randf_range(-1, 1) * _secousse, lacet + randf_range(-1, 1) * _secousse, 0)
	camera.fov = lerpf(camera.fov, 48.0 if viser else 72.0, 1.0 - exp(-12.0 * delta))
	bras.spring_length = lerpf(bras.spring_length, 2.0 if viser else 3.4, 1.0 - exp(-12.0 * delta))


# --- Hôte ---

func blesser(degats: float, source: Entite, infos := {}) -> void:
	monde.actions.blesser_joueur(self, degats, source, infos)
