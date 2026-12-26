class_name Joueur
extends Entite
## Personnage d'un joueur. Son propriétaire le déplace, l'hôte gère sa vie et son sac.

const MARCHE := 3.3
const COURSE := 5.9
const ACCROUPI := 1.7
const SAUT := 7.2
const LOCO := ["repos", "marche", "course", "recul", "gauche", "droite", "mort", "nage", "roulade"]
const DEBOUT := 1.75
const BAISSE := 1.15

var pair := 1
var ident := ""
var fiche := {}            # inventaire, vie, compétences... (complet chez l'hôte et chez son joueur)
var local := false
var accroupi := false
var en_cage := false
var objet_main := ""
var porte := 0             # eid de l'animal porté sur les épaules
var vehicule: Vehicule     # celui où il est assis
var siege := 0             # 0 = il conduit
var _sans_souris := 0.0    # secondes depuis le dernier regard autour de soi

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
var _forme: CapsuleShape3D
var _gauche := false       # alterne les poings
var _tasse := 0.0          # jambes qui amortissent une chute
var _arret := 0.0          # bref arrêt du bras quand le coup porte
var _balance := 0.0
var _visee := 0.0
var _geste := ""
var _geste_t := 0.0
var _revers := false
var _tension := 0.0        # corde de l'arc
var _recul_tir := 0.0
var _roule := 0.0
var _dir_roule := Vector3.ZERO
var _phase := 0.0
var _attache_g: BoneAttachment3D
var _fleche: Node3D
var _trainee: Trainee


func initialiser() -> void:
	pair = donnees["pair"]
	ident = donnees["id"]
	nom = donnees["nom"]
	local = pair == multiplayer.get_unique_id()
	collision_layer = 4
	collision_mask = 1 | 2 | 8
	clips = {"repos": "Idle_Neutral", "marche": "Walk", "course": "Run", "recul": "Run_Back", "vise": "Idle_Gun_Pointing", "mort": "Death", "gauche": "Run_Left", "droite": "Run_Right", "nage": "Walk", "roulade": "Roll",
		"attaque": "Sword_Slash", "poing": "Punch_Right", "poing_g": "Punch_Left", "tir": "Gun_Shoot", "prendre": "Interact", "touche": "HitRecieve"}
	charger_modele(Apparence.MODELE, 1.8)
	Apparence.habiller(modele, donnees.get("apparence", {}))
	capsule(0.34, DEBOUT)
	_forme = (get_child(get_child_count() - 1) as CollisionShape3D).shape
	_creer_arbre()
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	creer_posture()
	_attache = BoneAttachment3D.new()
	sq.add_child(_attache)
	_attache_g = BoneAttachment3D.new()
	sq.add_child(_attache_g)
	_trainee = Trainee.new()
	add_child(_trainee)
	for i in sq.get_bone_count():
		var n := sq.get_bone_name(i)
		if n.begins_with("Wrist") and n.ends_with("R"):
			_attache.bone_name = n
		elif n.begins_with("Wrist") and n.ends_with("L"):
			_attache_g.bone_name = n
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
	# Les pas suivent la vitesse réelle, et les bras gardent la visée en marchant
	bt.add_node("pas", AnimationNodeTimeScale.new())
	bt.connect_node("pas", 0, "loco")
	var pointe := AnimationNodeAnimation.new()
	pointe.animation = clips["vise"]
	bt.add_node("a_vise", pointe)
	var visee := AnimationNodeBlend2.new()
	visee.filter_enabled = true
	bt.add_node("visee", visee)
	bt.connect_node("visee", 0, "pas")
	bt.connect_node("visee", 1, "a_vise")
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
				visee.set_filter_path(ch, true)
	bt.add_node("tir", os)
	bt.connect_node("tir", 0, "visee")
	bt.connect_node("tir", 1, "vit")
	bt.connect_node("output", 0, "tir")
	_arbre = AnimationTree.new()
	_arbre.tree_root = bt
	modele.add_child(_arbre)
	_arbre.anim_player = _arbre.get_path_to(anim)
	_arbre.active = true


# --- En véhicule ---

func prendre_place(v: Vehicule, place: int) -> void:
	if vehicule:
		quitter_vehicule(position)
	vehicule = v
	siege = place
	collision_layer = 0
	velocity = Vector3.ZERO
	accroupi = false
	viser = false
	_ajuster_capsule()
	modele.visible = not v.ferme()
	if local:
		bras.add_excluded_object(v.get_rid())
		lacet = v.rotation.y + PI
		tangage = -0.2
		_sans_souris = 2.0
		cible = {}
		maintien = 0.0
		monde.interface.jauge(-1.0)
		monde.interface.tableau_de_bord(v)


func quitter_vehicule(p: Vector3) -> void:
	var v := vehicule
	vehicule = null
	siege = 0
	rotation = Vector3.ZERO
	placer(p, v.rotation.y if is_instance_valid(v) else 0.0)
	velocity = Vector3.ZERO
	_vitesse = Vector3.ZERO
	_avant = Vector3.INF
	collision_layer = 0 if mort else 4
	etat = "mort" if mort else "repos"
	modele.visible = true
	posture.conduite = {}
	if _mi_main:
		_mi_main.visible = true
	if local:
		if is_instance_valid(v):
			bras.remove_excluded_object(v.get_rid())
		monde.interface.tableau_de_bord(null)


func _en_vehicule(delta: float) -> void:
	if not is_instance_valid(vehicule):
		quitter_vehicule(position)
		return
	etat = "mort" if mort else "assis"
	if not local:
		return
	if vehicule.type != "velo" or siege != 0 or not Input.is_action_pressed("courir"):
		souffle = minf(souffle + delta * 9.0, souffle_max)
		if souffle > 25.0:
			_essouffle = false
	_sans_souris += delta
	if not monde.jeu_actif() or mort:
		return
	for i in DB.TAILLE_BARRE:
		if Input.is_action_just_pressed("case_%d" % (i + 1)):
			monde.actions.choisir.rpc_id(1, i)
	monde.interface.invite({})
	if Input.is_action_just_pressed("interagir"):
		monde.actions.interagir.rpc_id(1, "descendre", 0)
	if siege == 0:
		if Input.is_action_just_pressed("frapper"):
			monde.garage.klaxonner.rpc_id(1)
		if Input.is_action_just_pressed("ordre"):
			monde.garage.allumer.rpc_id(1)


## Assis : le bassin, les mains et les pieds suivent le véhicule, la tête regarde où l'on va.
func _animer_conduite(delta: float) -> void:
	posture.conduite = vehicule.posture_de(siege)
	if posture.conduite.is_empty():
		return
	if _loco != "repos":
		_loco = "repos"
		_arbre["parameters/loco/transition_request"] = "repos"
	_arbre["parameters/pas/scale"] = 1.0
	_visee = 0.0
	_arbre["parameters/visee/blend_amount"] = 0.0
	_geste = ""
	_tasse = 0.0
	if _mi_main:
		_mi_main.visible = false
	posture.droite = {}
	posture.gauche = {}
	posture.gauche_sur_objet = 0.0
	posture.torsion = 0.0
	posture.bas = 0.0
	posture.avance = 0.0
	posture.cote = 0.0
	posture.buste = 0.0
	posture.jambes = false
	modele.rotation = Vector3.ZERO
	modele.position = Vector3.ZERO
	var regard := Vector2(0.0, vehicule.volant * 0.45)
	if local:
		regard = Vector2(clampf(-tangage - 0.15, -0.5, 0.5) * 0.5, clampf(angle_difference(rotation.y, lacet + PI), -1.0, 1.0))
	posture.tete = posture.tete.lerp(regard, 1.0 - exp(-8.0 * delta))


func animer(delta: float) -> void:
	if vehicule and _arbre:
		_animer_conduite(delta)
		return
	mesurer_vitesse(delta)
	if _flamme:
		_flamme.global_rotation = Vector3.ZERO     # les flammes montent toujours
	_ajuster_capsule()
	if _arbre == null:
		return
	# Vitesse vue par le personnage : z devant lui, x à sa gauche
	var v := Vector3(_vitesse.x, 0, _vitesse.z).rotated(Vector3.UP, -rotation.y)
	var allure := v.length()
	var en_air := local and not is_on_floor() and not etat in ["nage", "roulade"] and not mort
	var e := "repos"
	var rythme := 1.0
	if etat in ["mort", "nage", "roulade"]:
		e = etat
		rythme = 1.66 if etat == "roulade" else 1.0
	elif allure > 0.35:
		if v.z < -0.5 * allure:
			e = "recul"
		elif absf(v.x) > 0.8 * allure:
			e = "gauche" if v.x > 0.0 else "droite"
		else:
			e = "course" if allure > 2.5 else "marche"
		rythme = clampf(allure / (PAS_MARCHE if e == "marche" else PAS_COURSE), 0.4, 1.8)
	if en_air:
		rythme = 0.12
	if e != _loco:
		_loco = e
		_arbre["parameters/loco/transition_request"] = e
	_arbre["parameters/pas/scale"] = rythme
	_visee = move_toward(_visee, 1.0 if viser and not mort else 0.0, delta * 7.0)
	_arbre["parameters/visee/blend_amount"] = _visee
	_arret -= delta
	_arbre["parameters/vit/scale"] = 0.05 if _arret > 0.0 else _vitesse_geste
	# Pose du corps
	var doux := 1.0 - exp(-11.0 * delta)
	_tasse = maxf(_tasse - delta * 2.6, 0.0)
	var actif := not mort and not etat in ["nage", "roulade"]
	_animer_gestes(delta)
	var g: Dictionary = Gestes.TOUS.get(_geste, {})
	var plie: float = g.get("bas", 0.0) * posture.droite.get("poids", 0.0)
	posture.bas = lerpf(posture.bas, clampf(maxf(1.0 if accroupi else 0.0, plie) + _tasse, 0.0, 1.0) if actif else 0.0, 1.0 - exp(-14.0 * delta))
	posture.avance = lerpf(posture.avance, clampf(v.z * absf(v.z) * 0.0075, -0.06, 0.27) if actif else 0.0, doux)
	posture.cote = lerpf(posture.cote, clampf(v.x * 0.03, -0.12, 0.12) if actif else 0.0, doux)
	var regard := Vector2.ZERO
	if local and actif:
		var ecart := angle_difference(rotation.y, lacet + PI)
		if absf(ecart) < 2.0:
			regard = Vector2(clampf(-tangage, -0.6, 0.6) * 0.5, clampf(ecart, -1.0, 1.0))
	# À bout de souffle, le buste se soulève
	var fatigue := clampf(1.0 - souffle / 45.0, 0.0, 1.0) if local and actif else 0.0
	_phase += delta * (7.0 if etat == "nage" else 6.0)
	posture.buste = _penche_geste + clampf(-tangage, -0.8, 0.8) * _visee - _recul_tir * 0.16 + fatigue * (0.12 + sin(_phase) * 0.06)
	posture.jambes = actif
	var couche := 1.0 if etat == "nage" else 0.0
	modele.rotation.x = lerpf(modele.rotation.x, couche * 1.15, doux)
	modele.position = modele.position.lerp(Vector3(0, 0.5, -0.85) * couche, doux)
	posture.tete = posture.tete.lerp(regard * (1.0 - _visee), doux)


var _penche_geste := 0.0
func _animer_gestes(delta: float) -> void:
	var tir: bool = DB.OBJETS.get(objet_main, {}).get("type", "") == "tir"
	_recul_tir = move_toward(_recul_tir, 0.0, delta * 4.5)
	_tension = move_toward(_tension, 1.0 if viser and objet_main == "arc" else 0.0, delta * (1.7 if viser else 6.0))
	posture.face_devant = false
	posture.droite = {}
	posture.gauche = {}
	posture.gauche_sur_objet = 0.0
	posture.torsion = 0.0
	_penche_geste = 0.0
	if mort or en_cage or etat == "roulade":
		_geste = ""
		return
	if _geste != "":
		if _arret <= 0.0:
			_geste_t += delta
		if _geste_t >= Gestes.duree(_geste):
			_geste = ""
	if _geste != "":
		var p := Gestes.pose(_geste, _geste_t)
		posture.droite = p
		posture.torsion = p["torsion"]
		_penche_geste = p["penche"]
		posture.gauche_sur_objet = Gestes.TOUS[_geste].get("deux_mains", 0.0)
		if _geste in Gestes.COUPS.values() or _geste == "revers":
			if _geste_t > 0.17 and _geste_t < 0.36 and _mi_main:
				_trainee.ajouter(_mi_main.global_position, _bout_objet())
		return
	if _mi_main:
		_mi_main.visible = porte == 0
	if porte != 0:
		# Une main sur les pattes avant, l'autre sur les pattes arrière
		posture.droite = {"poids": 1.0, "pos": Vector3(0.27, 1.38, 0.24)}
		posture.gauche = {"poids": 1.0, "pos": Vector3(-0.27, 1.38, 0.24)}
		_penche_geste = 0.2
		return
	if etat == "nage":
		# Crawl : les bras tournent l'un après l'autre
		for c: String in ["droite", "gauche"]:
			var a := _phase * 0.6 + (0.0 if c == "droite" else PI)
			posture.set(c, {"poids": 0.9, "pos": Vector3(0.24 if c == "droite" else -0.24, 1.5 + cos(a) * 0.5, 0.15 - sin(a) * 0.4)})
		return
	if objet_main == "fusil":
		var bas_ := {"pos": Vector3(0.2, 1.08, 0.2), "axe": Vector3(-0.62, 0.25, 0.74)}
		var haut := {"pos": Vector3(0.15, 1.38, 0.3), "axe": Vector3(0.0, 0.0, 1.0)}
		var f := _visee
		var axe: Vector3 = (bas_["axe"] as Vector3).lerp(haut["axe"], f) + Vector3.UP * _recul_tir * 0.3
		posture.droite = {"poids": 1.0, "pos": (bas_["pos"] as Vector3).lerp(haut["pos"], f) + Vector3(0, 0.03, -0.13) * _recul_tir, "axe": axe, "arete": Vector3.UP}
		posture.torsion = -0.3 * f
		posture.face_devant = true
		posture.gauche_sur_objet = 0.3
	elif objet_main == "arc" and _visee > 0.01:
		posture.torsion = -1.0 * _visee
		posture.face_devant = true
		posture.gauche = {"poids": _visee, "pos": Vector3(-0.06, 1.43, 0.6), "axe": Vector3(0.14, 1.0, 0.0), "arete": Vector3.BACK}
		posture.droite = {"poids": _visee, "pos": Vector3(0.02, 1.45, lerpf(0.42, 0.08, _tension))}
	elif DB.OBJETS.get(objet_main, {}).get("lumiere", false):
		posture.droite = {"poids": 0.85, "pos": Vector3(0.3, 1.32, 0.34), "axe": Vector3(0.12, 1.0, 0.2), "arete": Vector3.RIGHT}
	if _fleche:
		_fleche.visible = tir and _visee > 0.3 and _cache_fleche <= 0.0
		_fleche.position.x = 0.24 - 0.34 * _tension
	_cache_fleche -= delta


var _cache_fleche := 0.0
func _bout_objet() -> Vector3:
	var mi := _mi_main.get_child(0) as MeshInstance3D
	var b := mi.mesh.get_aabb()
	return mi.global_transform * Vector3(b.get_center().x, b.end.y, b.get_center().z)


## Gestes demandés par l'hôte.
func geste(cle: String, vitesse := 1.0) -> void:
	match cle:
		"attaque":
			var g: String = Gestes.COUPS.get(objet_main, "tranche")
			_revers = not _revers
			if g == "tranche" and _revers:
				g = "revers"
			_lancer(g)
		"manger":
			_lancer("avaler")
		"ramasser", "utiliser":
			_lancer(cle)
		"tir":
			_recul_tir = 1.0 if objet_main == "fusil" else 0.35
			_tension = 0.0
			_cache_fleche = 0.45
		"touche":
			pass          # la posture encaisse déjà le choc
		_:
			super(cle, vitesse)


func _lancer(nom_: String) -> void:
	_geste = nom_
	_geste_t = 0.0


func _ajuster_capsule() -> void:
	var h := BAISSE if accroupi else DEBOUT
	if _forme.height != h:
		_forme.height = h
		for c in get_children():
			if c is CollisionShape3D:
				c.position.y = h / 2.0


## Vrai s'il y a la place de se relever.
func _peut_se_lever() -> bool:
	return not accroupi or not test_move(global_transform, Vector3.UP * (DEBOUT - BAISSE))


func code_etat() -> int:
	return super() | (16 if accroupi else 0) | (32 if viser else 0)


var _vitesse_geste := 1.0
func action(clip: String, vitesse := 1.0) -> void:
	if clip == clips["poing"]:
		_gauche = not _gauche
		if _gauche:
			clip = clips["poing_g"]
	if _arbre == null or not anim.has_animation(clip):
		return
	((_arbre.tree_root as AnimationNodeBlendTree).get_node("act") as AnimationNodeAnimation).animation = clip
	_vitesse_geste = vitesse
	_arbre["parameters/vit/scale"] = vitesse
	_arbre["parameters/tir/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


## Le coup vient de toucher quelque chose.
func impact(force: float) -> void:
	_arret = 0.07 * force
	secouer(0.018 * force)


var _ancien_objet := ""
func tenir(id: String) -> void:
	objet_main = id
	_flamme = null
	_fleche = null
	if _mi_main:
		_mi_main.queue_free()
		_mi_main = null
	if id == "" or not DB.OBJETS.has(id):
		return
	if id != _ancien_objet and posture:
		_lancer("sortir")
	_ancien_objet = id
	_mi_main = Node3D.new()
	# L'arc se tient de la main gauche, la droite tire la corde
	(_attache_g if id == "arc" else _attache).add_child(_mi_main)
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
			posture.gauche_axe = pose * Vector3.BACK
			posture.gauche_arete = pose * Vector3.RIGHT
		"fusil":
			pose = Basis.from_euler(Vector3(-PI / 2, 0, 0))
		_:
			# Outils et armes : pointés vers l'avant et un peu vers le haut
			pose = Basis(Vector3.BACK, 2.15) if type in ["outil", "arme"] else Basis.IDENTITY
	posture.objet_axe = pose * (Vector3.BACK if id == "fusil" else Vector3.UP)
	posture.objet_arete = pose * (Vector3.UP if id == "fusil" else Vector3.RIGHT)
	mi.basis = pose.scaled(mi.scale)
	mi.position = Vector3(0, 0.09, 0.02)
	_mi_main.add_child(mi)
	if id == "arc":
		_fleche = Node3D.new()
		var fl := Modeles.objet("fleche", 0.8)
		fl.basis = Basis(Vector3.UP, PI / 2).scaled(fl.scale)
		_fleche.add_child(fl)
		_fleche.visible = false
		var support := Node3D.new()
		support.transform = Transform3D(pose, mi.position)
		support.add_child(_fleche)
		_mi_main.add_child(support)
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
	if vehicule:
		_en_vehicule(delta)
		return
	if not local:
		suivre_reseau(delta)
		return
	_bouger(delta)
	_envoi -= delta
	if _envoi <= 0.0:
		_envoi = 0.05
		if not simule():
			monde.entites.envoyer_joueur.rpc_id(1, position, rotation.y, code_etat())


func recevoir(p: Vector3, rot: float, e: int) -> void:
	if not local and vehicule == null:
		super(p, rot, e)
		accroupi = e & 16 != 0
		viser = e & 32 != 0


func _bouger(delta: float) -> void:
	_cadence -= delta
	var libre := monde.jeu_actif() and not mort
	var entree := Input.get_vector("gauche", "droite", "avant", "arriere") if libre else Vector2.ZERO
	var dir := Vector3(entree.x, 0, entree.y).rotated(Vector3.UP, lacet)
	if libre and Input.is_action_just_pressed("accroupi"):
		if _peut_se_lever():
			accroupi = not accroupi
		else:
			monde.interface.message("Pas la place de se relever ici.")
	souffle_max = 100.0 + niveau("endurance") * 3.0
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	viser = libre and Input.is_action_pressed("viser") and arme.get("type", "") == "tir" and not construction.active()
	var eau := position.y < -0.55 and monde.gen.hauteur(position.x, position.z) < -0.9
	var veut_courir := libre and Input.is_action_pressed("courir") and entree.length() > 0.2 and not viser and not eau and _peut_se_lever()
	if _essouffle and souffle > 25.0:
		_essouffle = false
	var court := veut_courir and not _essouffle and porte == 0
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
	if porte != 0:
		v *= 0.75
	if viser:
		v = 1.9
	_roule -= delta
	if libre and Input.is_action_just_pressed("esquive") and _roule < -0.25 and porte == 0 and is_on_floor() and not eau and souffle > 18.0:
		souffle -= 18.0
		_roule = 0.8
		accroupi = false
		_dir_roule = dir.normalized() if dir.length() > 0.1 else avant()
		monde.interface.jauge(-1.0)
	if eau:
		v = 2.0
	var accel := 12.0 if is_on_floor() or eau else 3.0
	velocity.x = lerpf(velocity.x, dir.x * v, clampf(accel * delta, 0, 1))
	velocity.z = lerpf(velocity.z, dir.z * v, clampf(accel * delta, 0, 1))
	if _roule > 0.0:
		var elan := 6.4 * clampf(_roule / 0.3, 0.35, 1.0)
		velocity.x = _dir_roule.x * elan
		velocity.z = _dir_roule.z * elan
	velocity.y -= GRAVITE * delta
	if eau:
		velocity.y = (-0.95 - position.y) * 4.0
	elif libre and Input.is_action_just_pressed("sauter") and porte == 0 and is_on_floor() and souffle > 8.0 and _peut_se_lever():
		velocity.y = SAUT
		souffle -= 8.0
		accroupi = false
	var vertical := velocity.y
	var au_sol := is_on_floor()
	move_and_slide()
	if is_on_floor() and not au_sol and vertical < -4.0:
		_tasse = clampf(-vertical * 0.07, 0.0, 1.0)
		monde.effets.pas(global_position, position.y < 0.0, clampf(-vertical * 0.08, 0.0, 1.0))
		secouer(minf(-vertical * 0.0012, 0.02))
	var sol := monde.gen.hauteur(position.x, position.z)
	if position.y < sol - 1.0:
		position.y = sol + 0.3
		velocity.y = 0.0
	# Orientation
	_face -= delta
	if _roule > 0.0:
		tourner_vers(_dir_roule, delta, 25.0)
	elif viser or _face > 0.0:
		rotation.y = lerp_angle(rotation.y, lacet + PI, clampf(16.0 * delta, 0, 1))
	elif dir.length() > 0.1:
		tourner_vers(dir, delta, 12.0)
	var allure := Vector2(velocity.x, velocity.z).length()
	if mort:
		etat = "mort"
	elif eau:
		etat = "nage"
	elif _roule > 0.0:
		etat = "roulade"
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
	if libre and _roule <= 0.0:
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
	if porte != 0:
		if Input.is_action_just_pressed("frapper"):
			monde.interface.message("Tu as les mains prises : pose-le d'abord ({interagir}).")
	elif Input.is_action_pressed("frapper"):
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
		monde.actions.ordre_rapide.rpc_id(1, _ennemi_vise())
	if Input.is_action_just_pressed("jeter"):
		monde.actions.jeter.rpc_id(1, "inv", fiche["main"])


## La créature hostile au centre de l'écran, pour y envoyer ses animaux. 0 = aucune.
func _ennemi_vise() -> int:
	var de := camera.global_position
	var axe := -camera.global_basis.z
	var meilleur := 0
	var note := INF
	for e: Entite in monde.entites.liste.values():
		if e.mort or not (e is Zombie or e is Soldat or (e is Animal and e.sauvage())) or e.global_position.distance_to(global_position) > 40.0:
			continue
		var v := e.global_position + Vector3.UP * 0.9 - de
		var ecart := axe.angle_to(v)
		if ecart < 0.06 + 0.7 / v.length() and ecart < note and voit(e):
			note = ecart
			meilleur = e.eid
	return meilleur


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


func point_vise(portee: float, masque := 1 | 2 | 8 | Blob.COUCHE) -> Vector3:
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
		_sans_souris = 0.0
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
	if vehicule:
		_camera_vehicule(delta)
		return
	bras.position.x = lerpf(bras.position.x, 0.55, 1.0 - exp(-8.0 * delta))
	var h := 1.12 if accroupi else 1.62
	h -= _tasse * 0.18
	var allure := Vector2(_vitesse.x, _vitesse.z).length()
	if is_on_floor() and allure > 0.5:
		_balance += delta * allure * 2.4
		h += sin(_balance) * 0.006 * minf(allure, 6.0)
	cam_pivot.global_position = cam_pivot.global_position.lerp(global_position + Vector3.UP * h, 1.0 - exp(-22.0 * delta))
	if cam_pivot.global_position.distance_to(global_position) > 8.0:
		cam_pivot.global_position = global_position + Vector3.UP * h
	_secousse = maxf(_secousse - delta * 0.12, 0.0)
	cam_pivot.rotation = Vector3(tangage + randf_range(-1, 1) * _secousse, lacet + randf_range(-1, 1) * _secousse, 0)
	camera.fov = lerpf(camera.fov, 48.0 if viser else (77.0 if etat == "course" else 72.0), 1.0 - exp(-12.0 * delta))
	bras.spring_length = lerpf(bras.spring_length, 2.0 if viser else 3.4, 1.0 - exp(-12.0 * delta))


## Plus loin et centrée ; elle revient derrière le véhicule quand on lâche la souris.
func _camera_vehicule(delta: float) -> void:
	var v := vehicule
	var allure := absf(v.vitesse)
	cam_pivot.global_position = v.global_position + Vector3.UP * (v.taille * 0.72 + 0.25)
	if _sans_souris > 1.2 and allure > 1.5:
		lacet = lerp_angle(lacet, v.rotation.y + PI, 1.0 - exp(-2.6 * delta))
		tangage = lerpf(tangage, -0.17 if not v.vol else -0.22 - v.rotation.x * 0.5, 1.0 - exp(-1.6 * delta))
	# Les cailloux du chemin se sentent, le moteur aussi
	var secoue := _secousse
	if not v.en_air and allure > 5.0 and monde.gen.route_en(v.position.x, v.position.z) < 0.4:
		secoue = maxf(secoue, allure * 0.00016)
	_secousse = maxf(_secousse - delta * 0.12, 0.0)
	cam_pivot.rotation = Vector3(tangage + randf_range(-1, 1) * secoue, lacet + randf_range(-1, 1) * secoue, 0)
	bras.position.x = lerpf(bras.position.x, 0.0, 1.0 - exp(-8.0 * delta))
	bras.spring_length = lerpf(bras.spring_length, v.def["camera"], 1.0 - exp(-6.0 * delta))
	camera.fov = lerpf(camera.fov, 72.0 + minf(allure * 0.45, 14.0), 1.0 - exp(-3.0 * delta))


# --- Hôte ---

func blesser(degats: float, source: Entite, infos := {}) -> void:
	monde.actions.blesser_joueur(self, degats, source, infos)
