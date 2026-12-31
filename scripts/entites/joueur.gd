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
var repit := 0.0            # côté hôte : instant (Monde.temps_jeu) jusqu'où personne ne s'en prend à lui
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
var _tension := 0.0        # corde de l'arc
var _recul_tir := 0.0
var _roule := 0.0
var _dir_roule := Vector3.ZERO
var _phase := 0.0
var _attache_g: BoneAttachment3D
var _fleche: Node3D
var _trainee: Trainee
var _etiquette: Label3D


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
	vetir(donnees.get("tenue", {}))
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
		_etiquette = l
		montrer_nom()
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
		_tenu = null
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


func bruit_de_pas(allure: float) -> void:
	if not local:                # les siens partent de ses propres mouvements, plus bas
		super(allure)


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
	_arbre["parameters/visee/blend_amount"] = _visee if DB.OBJETS.get(objet_main, {}).get("type", "") == "tir" else 0.0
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
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	_recul_tir = move_toward(_recul_tir, 0.0, delta * 4.5)
	_tire_depuis += delta
	_leve = move_toward(_leve, 1.0 if (viser or _tire_depuis < 0.8) and arme.get("type", "") == "tir" else 0.0, delta * 8.0)
	_tension = move_toward(_tension, 1.0 if viser and arme.get("prise", "") == "arc" else 0.0, delta * (1.7 if viser else 6.0))
	_cracher(delta)
	posture.face_devant = false
	posture.droite = {}
	posture.gauche = {}
	posture.gauche_sur_objet = 0.0
	posture.torsion = 0.0
	var tient := _mi_main != null and _mi_main.visible and not mort
	var corde: bool = arme.get("prise", "") == "arc"
	posture.serre_droite = 0.0 if not tient else (_leve if corde and _cache_fleche <= 0.0 else (0.2 if corde else _serre))
	posture.serre_gauche = 1.0 if tient and corde else 0.0
	_penche_geste = 0.0
	if mort or en_cage or etat == "roulade":
		_geste = ""
		return
	if _geste != "":
		if _arret <= 0.0:
			_geste_t += delta * _allant
		if _geste_t >= Gestes.duree(_geste):
			_geste = ""
	if _geste != "":
		var p := Gestes.pose(_geste, _geste_t)
		posture.droite = p
		posture.torsion = p["torsion"]
		_penche_geste = p["penche"]
		posture.gauche_sur_objet = Gestes.TOUS[_geste].get("deux_mains", 0.0)
		if _geste == "lancer" and _mi_main:
			_mi_main.visible = _geste_t < Gestes.PORTE
		if _geste in Gestes.TRANCHANTS:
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
		# Crawl : l'un après l'autre, les bras tirent sous le corps et reviennent devant par-dessus
		for c: String in ["droite", "gauche"]:
			var a := _phase * 0.6 + (0.0 if c == "droite" else PI)
			posture.set(c, {"poids": 0.9, "pos": Vector3(0.24 if c == "droite" else -0.24, 1.5 + cos(a) * 0.5, 0.15 + sin(a) * 0.4)})
		return
	if arme.has("prise"):
		_tenir_arme(arme, delta)
	elif arme.get("type", "") == "jet" and viser:
		# Bras armé derrière l'épaule, l'autre main montre la cible
		posture.torsion = -0.6 * _visee
		posture.face_devant = true
		posture.droite = {"poids": _visee, "pos": Vector3(0.36, 1.66, -0.14), "axe": Vector3(-0.05, 0.12, 1.0) if objet_main == "javelot" else Vector3(0.1, 0.75, -0.5), "arete": Vector3(0.0, 0.8, 0.6)}
		posture.gauche = {"poids": _visee * 0.8, "pos": Vector3(-0.1, 1.42, 0.52)}
	elif DB.OBJETS.get(objet_main, {}).get("lumiere", false):
		posture.droite = {"poids": 0.85, "pos": Vector3(0.3, 1.32, 0.34), "axe": Vector3(0.05, 1.0, 0.25), "arete": Vector3(-0.15, -0.25, 1.0)}
	if _fleche:
		_fleche.visible = _leve > 0.3 and _cache_fleche <= 0.0 and (not local or fiche.is_empty() or Combat.prets(fiche, objet_main) > 0)
		if local and not fiche.is_empty() and Combat.munition(fiche, objet_main) != _munition:
			_encocher(Combat.munition(fiche, objet_main))
		_fleche.position.x = 0.24 - 0.34 * _tension
	_cache_fleche -= delta


## Le corps autour de l'arme : au repos, en joue, au tir et pendant qu'on recharge.
func _tenir_arme(arme: Dictionary, delta: float) -> void:
	var prise: String = arme["prise"]
	var f := smoothstep(0.0, 1.0, _leve)
	if prise == "arc":
		if f < 0.01:
			return
		posture.torsion = -1.0 * f
		posture.face_devant = true
		posture.gauche = {"poids": f, "pos": Vector3(-0.06, 1.43, 0.6), "axe": Vector3(0.14, 1.0, 0.0), "arete": Vector3.BACK}
		posture.droite = {"poids": f, "pos": Vector3(0.02, 1.45, lerpf(0.42, 0.08, _tension)), "axe": Vector3.UP, "arete": Vector3(-0.25, 0, 1)}
		return
	var repos: Array      # [position, direction]
	var joue: Array
	match prise:
		"poing":
			repos = [Vector3(0.24, 0.98, 0.22), Vector3(-0.15, -0.35, 0.9)]
			joue = [Vector3(0.06, 1.43, 0.47), Vector3(0.0, 0.0, 1.0)]
		"hanche":
			repos = [Vector3(0.24, 0.98, 0.12), Vector3(-0.35, 0.02, 0.95)]
			joue = [Vector3(0.22, 1.08, 0.16), Vector3(-0.04, 0.0, 1.0)]
			if arme.has("moteur"):       # tenue plus haut et plus près, pour que les deux mains l'atteignent
				repos = [Vector3(0.2, 1.14, -0.04), Vector3(-0.28, 0.02, 0.96)]
				joue = repos
		"roquette":
			repos = [Vector3(0.2, 1.3, 0.2), Vector3(-0.1, 0.35, 0.95)]
			joue = [Vector3(0.2, 1.42, 0.24), Vector3(0.0, 0.0, 1.0)]
		_:
			repos = [Vector3(0.2, 1.08, 0.12), Vector3(-0.62, 0.25, 0.74)]
			joue = [Vector3(0.13, 1.38, 0.2), Vector3(0.0, 0.0, 1.0)]
	var pos := (repos[0] as Vector3).lerp(joue[0], f)
	var axe := (repos[1] as Vector3).lerp(joue[1], f)
	var arete := Vector3.UP
	var poids := 1.0 if prise != "poing" else maxf(f, 0.6)
	var appui: float = arme.get("appui", 0.0)
	posture.torsion = -0.3 * f if prise == "epaule" else 0.0
	posture.face_devant = true
	pos += Vector3(0, 0.015, -0.075) * _recul_tir
	axe += Vector3.UP * _recul_tir * (0.26 if prise == "poing" else 0.10)
	if arme.has("moteur"):
		_moteur = maxf(_moteur - delta, 0.0)
		var pousse := clampf(_moteur * 5.0, 0.0, 1.0)
		pos += Vector3(-0.04, 0.05, 0.1) * pousse + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (0.002 + 0.006 * pousse)
		_penche_geste = 0.18 * pousse
	# Pompe ou verrou : on réarme juste après le tir
	if (arme.has("pompe") or arme.has("verrou")) and _tire_depuis > 0.28 and _tire_depuis < 0.75:
		var c := sin((_tire_depuis - 0.28) / 0.47 * PI)
		if arme.has("pompe"):
			appui -= 0.1 * c
		else:
			arete = arete.lerp(Vector3(0.6, 0.8, 0.0), c)
			pos += Vector3(0.02, -0.03, -0.03) * c
		if _a_ejecter and _tire_depuis > 0.45:
			_a_ejecter = false
			monde.effets.douille(culasse(), -global_basis.x, arme["munition"])
	posture.gauche_sur_objet = appui
	if _rech_t < _rech_d:
		_rech_t += delta
		var t := clampf(_rech_t / _rech_d, 0.0, 1.0)
		var ici := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.86, 1.0, t))
		pos = pos.lerp(Vector3(0.17, 1.2, 0.26), ici)
		axe = axe.lerp(Vector3(-0.35, 0.42, 0.85), ici)
		arete = arete.lerp(Vector3(0.65, 0.75, 0.0), ici)
		poids = lerpf(poids, 1.0, ici)
		# La main gauche fait l'aller-retour entre la ceinture et l'arme : une fois par cartouche, ou une par chargeur
		var tours: int = clampi(arme["chargeur"], 1, 6) if arme.has("pompe") or arme.has("verrou") or objet_main == "revolver" else (2 if arme.has("plombs") else 1)
		var va := 0.5 + 0.5 * cos(t * tours * TAU)
		posture.gauche = {"poids": ici, "pos": Vector3(-0.2, 0.96, 0.16).lerp(pos + axe.normalized() * minf(appui, 0.12) + Vector3(-0.03, -0.08, 0.0), va)}
		posture.serre_gauche = 0.7 * ici
		posture.tete = posture.tete.lerp(Vector2(0.25, 0.1), ici * 0.3)
	elif prise == "poing":
		posture.gauche = {"poids": f * (0.0 if arme.has("plombs") and appui == 0.0 and not viser else 1.0), "pos": pos + Vector3(-0.12, -0.012, 0.045), "axe": Vector3.UP, "arete": Vector3(0.5, 0.0, 0.87)}
		posture.serre_gauche = 0.7 * posture.gauche["poids"]
	posture.droite = {"poids": poids, "pos": pos, "axe": axe, "arete": arete}


## Où est la bouche du canon.
func bouche() -> Vector3:
	var modele_arme: String = DB.OBJETS.get(objet_main, {}).get("modele", "")
	if _mi_main == null or not Armurerie.bouches.has(modele_arme):
		return global_position + Vector3.UP * hauteur_tir() + avant() * 0.5
	return (_mi_main.get_child(0) as Node3D).global_transform * Armurerie.bouches[modele_arme]


## L'arme elle-même, pour y accrocher l'éclair du tir.
func arme_en_main() -> Node3D:
	return _mi_main.get_child(0) as Node3D if _mi_main else null


## Où sautent les douilles.
func culasse() -> Vector3:
	return _mi_main.global_position.lerp(bouche(), 0.2) if _mi_main else global_position + Vector3.UP * 1.3


func hauteur_tir() -> float:
	return 0.98 if accroupi else 1.42


## Jet du lance-flammes, tant qu'on appuie.
func _cracher(delta: float) -> void:
	_crache -= delta
	if _jet and not _crache > 0.0:
		_jet.emitting = false
		_jet_lumiere.visible = false
	elif _jet:
		_jet.global_position = bouche()
		var d := (bouche() - _mi_main.global_position).normalized()
		_jet.direction = d + Vector3.UP * 0.06
		_jet_lumiere.global_position = bouche() + d * 3.0


func _allumer_jet() -> void:
	if monde.headless:
		return
	if _jet == null:
		_jet = Effets.lance_flammes()
		add_child(_jet)
		_jet.top_level = true
		_jet_lumiere = OmniLight3D.new()
		_jet_lumiere.light_color = Color(1.0, 0.55, 0.2)
		_jet_lumiere.light_energy = 3.5
		_jet_lumiere.omni_range = 9.0
		_jet_lumiere.top_level = true
		add_child(_jet_lumiere)
	if _crache <= 0.0:
		Sons.varier("tir_lance_flammes", "feu", global_position, 60.0)
	_crache = 0.25
	_jet.emitting = true
	_jet_lumiere.visible = true


var _allant := 1.0          # vitesse du geste en cours
var _leve := 0.0            # 1 = arme en joue
var _tire_depuis := 10.0
var _a_ejecter := false
var _moteur := 0.0
var _crache := 0.0
var _jet: CPUParticles3D
var _jet_lumiere: OmniLight3D
var _rech_t := 0.0
var _rech_d := 0.0
var _munition := ""
var _serre := 1.0           # doigts de la main droite
var _coups := 0
var _cache_fleche := 0.0
func _bout_objet() -> Vector3:
	var mi := _mi_main.get_child(0) as MeshInstance3D
	var b := mi.mesh.get_aabb()
	return mi.global_transform * Vector3(b.get_center().x, b.end.y, b.get_center().z)


## Gestes demandés par l'hôte.
func geste(cle: String, vitesse := 1.0) -> void:
	match cle:
		"attaque":
			if objet_main == "poing_americain":
				super("poing", vitesse)
				return
			_coups += 1
			_lancer(Gestes.coup(objet_main, _coups), DB.OBJETS.get(objet_main, {}).get("rythme", 1.0))
		"manger":
			_lancer("avaler")
		"ramasser", "utiliser":
			_lancer(cle)
		"tir":
			var a: Dictionary = DB.OBJETS.get(objet_main, {})
			_tire_depuis = 0.0
			_geste = ""
			_a_ejecter = a.has("pompe") or a.has("verrou")
			_recul_tir = clampf(a.get("recul", 0.02) * 20.0, 0.12, 1.0)
			_tension = 0.0
			_cache_fleche = 0.45
			if a.has("jet_feu"):
				_allumer_jet()
		"recharger":
			_rech_d = 1.0 / vitesse
			_rech_t = 0.0
			_geste = ""
		"moteur":
			if _moteur <= 0.0:
				Sons.varier("tronconneuse", "frappe", global_position, 60.0)
			_moteur = 0.3
			_geste = ""
		"touche":
			pass          # la posture encaisse déjà le choc
		_:
			super(cle, vitesse)


func _lancer(nom_: String, allant := 1.0) -> void:
	_geste = nom_
	_allant = allant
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
## tenue : {emplacement: objet}. Gardée dans les données pour ceux qui arrivent plus tard.
func vetir(tenue: Dictionary) -> void:
	donnees["tenue"] = tenue
	Apparence.habiller(modele, donnees.get("apparence", {}), tenue)


func tenir(id: String) -> void:
	if id != objet_main:
		_rech_t = _rech_d
		_tire_depuis = 10.0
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
		_leve = 0.0
	_ancien_objet = id
	_mi_main = Node3D.new()
	var prise: String = DB.OBJETS[id].get("prise", "")
	# L'arc se tient de la main gauche, la droite tire la corde
	(_attache_g if prise == "arc" else _attache).add_child(_mi_main)
	var mi := Modeles.objet(id)
	# L'os de la main garde l'échelle du modèle : on la compense.
	var sq := _attache.get_parent() as Node3D
	var ech := sq.global_basis.get_scale().x if is_inside_tree() else 1.0
	_mi_main.scale = Vector3.ONE / maxf(ech, 0.0001)
	var place := Posture.dans_la_main(id, mi)
	var pose := place.basis
	if prise == "arc":
		posture.gauche_axe = pose * Vector3.BACK
		posture.gauche_arete = pose * Vector3.RIGHT
		posture.objet_axe = Vector3.LEFT         # la main droite pince la corde, pouce en haut
		posture.objet_arete = Vector3.UP
	else:
		posture.gauche_axe = Vector3.RIGHT
		posture.gauche_arete = Vector3.UP
		posture.objet_axe = pose * (Vector3.BACK if prise != "" else Vector3.UP)
		posture.objet_arete = pose * (Vector3.UP if prise != "" else Vector3.RIGHT)
	posture.objet_origine = place.origin
	posture.appui_mode = DB.OBJETS[id].get("appui_mode", "dessous" if prise in ["epaule", "roquette", "hanche"] else "")
	posture.appui_haut = DB.OBJETS[id].get("appui_haut", 0.045 if prise == "epaule" else 0.0)
	# Un gros objet se tient la main plus ouverte
	_serre = 1.0 if place.origin.is_equal_approx(Posture.PAUME) or prise != "" else clampf(1.15 - (Posture.epaisseur(mi) - 0.015) * 11.0, 0.3, 1.0)
	var tour := Basis.IDENTITY
	if id == "arc_long":
		tour = Basis(Vector3.UP, PI / 2)       # ce modèle est couché dans l'autre sens
	elif id == "fronde":
		tour = Basis(Vector3.BACK, Vector3.DOWN, Vector3.RIGHT)
	mi.basis = pose * tour * Basis.from_scale(mi.scale)
	mi.position = place.origin
	_mi_main.add_child(mi)
	if prise == "arc":
		_fleche = Node3D.new()
		_fleche.visible = false
		var support := Node3D.new()
		support.transform = Transform3D(pose, mi.position)
		support.add_child(_fleche)
		_mi_main.add_child(support)
		_encocher(DB.OBJETS[id]["munition"])
	if DB.OBJETS[id].get("lumiere", false):
		var f := Effets.flamme(0.55)
		f.position = mi.position + pose * Vector3(0, 0.38, 0)
		# La torche porte plus loin que sa petite flamme : c'est elle qui fait voir la nuit et sous terre
		for l in f.find_children("*", "OmniLight3D", true, false):
			l.light_energy = 3.6
			l.omni_range = 15.0
			l.omni_attenuation = 1.1
		_mi_main.add_child(f)
		_flamme = f


## Change la flèche posée sur la corde.
func _encocher(id: String) -> void:
	_munition = id
	Style.vider(_fleche)
	var fl := Modeles.objet(id, 0.8 if id != "pierre" else 0.05)
	fl.basis = Basis(Vector3.UP, PI / 2).scaled(fl.scale)
	_fleche.add_child(fl)


func niveau(comp: String) -> int:
	return fiche.get("niv", {}).get(comp, 0)


## Facteur de repérage par les ennemis.
## Il vient de se relever : aucun ennemi ne s'en prend à lui.
## En PvP, le nom ne se lit que de près, jamais à travers un mur.
func montrer_nom() -> void:
	if _etiquette:
		_etiquette.no_depth_test = not monde.pvp
		_etiquette.visibility_range_end = 20.0 if monde.pvp else 0.0


func protege() -> bool:
	return monde.temps_jeu < repit


func visibilite() -> float:
	var v := 1.0
	if etat == "accroupi" or accroupi:
		v = 0.45 - niveau("discretion") * 0.005
	elif etat == "course":
		v = 1.25
	if monde.ciel.nuit() and objet_main == "torche":
		v *= 1.4
	if monde.combat.dans_fumee(global_position):
		v *= 0.08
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
			monde.entites.envoyer_joueur.rpc_id(1, position, rotation.y, code_etat(), sauts)


var sauts := 0             # nombre de fois où l'hôte a déplacé ce joueur d'un coup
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
	viser = libre and Input.is_action_pressed("viser") and arme.get("type", "") in ["tir", "jet"] and porte == 0 and not construction.active() and _roule <= 0.0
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
		v = minf(v, 1.9)
	v *= arme.get("lourd", 1.0)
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
		_pas = enjambee(allure)
		Sons.jouer(sol_foule(), global_position, 28.0, -11.0 if accroupi else (-4.0 if allure < 4.3 else 0.0))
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
	# Un clic donné un peu trop tôt compte quand même
	_clic = 0.2 if Input.is_action_just_pressed("frapper") else _clic - delta
	if Input.is_action_just_pressed("tourner") and porte == 0:
		_recharger()
	if porte != 0:
		if Input.is_action_just_pressed("frapper"):
			monde.interface.message("Tu as les mains prises : pose-le d'abord ({interagir}).")
	elif Input.is_action_pressed("frapper") or _clic > 0.0:
		if objet_main == "collier":
			if Input.is_action_just_pressed("frapper"):
				_dresser()
		elif type == "conso" and Input.is_action_just_pressed("frapper"):
			monde.actions.utiliser.rpc_id(1, fiche["main"])
		elif _cadence <= 0.0 and souffle > 5.0 and type != "conso":
			_attaquer(type)
	if Input.is_action_just_released("frapper"):
		monde.interface.jauge(-1.0)
	cible = monde.ramassage.grouper(self, monde.actions.trouver_cible(self))
	if cible.get("genre", "") == "":
		var au_loin := _cible_ordres(delta)
		if not au_loin.is_empty():
			cible = au_loin
	if monde.interface.vient_de_parler():
		cible = {}
	monde.interface.invite(cible)
	if cible.has("detruire"):
		if appui_long(cible, delta) and cible["genre"] != "":
			monde.actions.interagir.rpc_id(1, cible["genre"], cible["id"])
	elif cible.has("tenir"):         # un appui court fait une chose, un appui long une autre
		if Input.is_action_just_pressed("interagir"):
			maintien = 0.001
		elif Input.is_action_pressed("interagir") and maintien > 0.0:
			maintien += delta
			if maintien > APPUI_COURT:
				monde.interface.jauge((maintien - APPUI_COURT) / 0.8, "Soulever...")
			if maintien > APPUI_COURT + 0.8:
				maintien = 0.0
				monde.interface.jauge(-1.0)
				monde.actions.interagir.rpc_id(1, cible["tenir"][0], cible["tenir"][1])
		elif maintien > 0.0:
			if maintien < APPUI_COURT:
				monde.actions.interagir.rpc_id(1, cible["genre"], cible["id"])
			maintien = 0.0
			monde.interface.jauge(-1.0)
	elif cible.has("maintenir"):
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
	elif Input.is_action_just_pressed("interagir") and cible.get("genre", "") == "ordres":
		monde.interface.ordres.ouvrir(monde.entites.liste[cible["id"]])
	elif Input.is_action_just_pressed("interagir") and not cible.is_empty():
		monde.actions.interagir.rpc_id(1, cible["genre"], cible["id"])
	_commander()
	if Input.is_action_just_pressed("jeter"):
		monde.actions.jeter.rpc_id(1, "inv", fiche["main"])


const APPUI_COURT := 0.35
var _tenu: Variant = null      # ce que l'appui en cours détruira ; il faut relâcher entre deux

## Touche d'action sur une construction : tenue, elle détruit ; relâchée vite, renvoie vrai.
func appui_long(c: Dictionary, delta: float) -> bool:
	if Input.is_action_just_pressed("interagir"):
		_tenu = c.get("detruire")
		maintien = 0.0
	if _tenu == null:
		return false
	if typeof(_tenu) != typeof(c.get("detruire")) or _tenu != c["detruire"]:
		_tenu = null
		maintien = 0.0
		monde.interface.jauge(-1.0)
		return false
	if not Input.is_action_pressed("interagir"):
		var court := maintien < APPUI_COURT
		_tenu = null
		maintien = 0.0
		monde.interface.jauge(-1.0)
		return court
	maintien += delta
	var duree := 3.0 if _tenu is Array else 1.5      # un bâtiment entier demande d'insister
	if maintien > APPUI_COURT:
		monde.interface.jauge((maintien - APPUI_COURT) / (duree - APPUI_COURT), "Détruire...")
	if maintien >= duree:
		if _tenu is Array:
			monde.villes[_tenu[0]].chantiers.demolir.rpc_id(1, _tenu[1], _tenu[2])
		else:
			monde.actions.demolir.rpc_id(1, _tenu)
		_tenu = null
		maintien = 0.0
		monde.interface.jauge(-1.0)
	return false


## Ordre rapide : le compagnon attaque l'ennemi visé ; sinon, celui qu'on regarde attend ou suit.
func _commander() -> void:
	if Input.is_action_just_pressed("ordre"):
		monde.actions.ordre_rapide.rpc_id(1, _ennemi_vise(), _subalterne_vise())


## Rien à portée de main : celui des nôtres qu'on vise de loin.
var _t_vise := 0.0
var _vise := 0
func _cible_ordres(delta: float) -> Dictionary:
	_t_vise -= delta
	if _t_vise <= 0.0:
		_t_vise = 0.15
		_vise = _subalterne_vise()
	var e = monde.entites.liste.get(_vise)
	if e == null or porte != 0 or objet_main == "collier":
		return {}
	return {"genre": "ordres", "id": _vise, "texte": "Donner un ordre à " + e.nom}


func _a_moi(e: Entite) -> bool:
	return (e is Animal or e is Blob or (e is Survivant and not e.a_terre() and not e.mort)) and e.maitre == ident


## Animal, blob ou recrue au centre de l'écran. 0 = personne.
func _subalterne_vise() -> int:
	var de := camera.global_position
	var axe := -camera.global_basis.z
	var meilleur := 0
	var note := INF
	for e: Entite in monde.entites.liste.values():
		if not _a_moi(e) or (e is Animal and e.a_bord) or e.global_position.distance_to(global_position) > 20.0:
			continue
		var v := e.global_position + Vector3.UP * (1.2 if e is Humain else 0.6) - de
		var ecart := axe.angle_to(v)
		if ecart < 0.05 + 0.8 / v.length() and ecart < note and (e.mort or voit(e)):
			note = ecart
			meilleur = e.eid
	return meilleur


## La créature hostile au centre de l'écran, pour y envoyer ses animaux. 0 = aucune.
func _ennemi_vise() -> int:
	var de := camera.global_position
	var axe := -camera.global_basis.z
	var meilleur := 0
	var note := INF
	for e: Entite in monde.entites.liste.values():
		if e.mort or e.captif or not (e is Zombie or (e is Soldat and not e.paisible()) or (e is Animal and e.sauvage())) or e.global_position.distance_to(global_position) > 40.0:
			continue
		var v := e.global_position + Vector3.UP * 0.9 - de
		var ecart := axe.angle_to(v)
		if ecart < 0.06 + 0.7 / v.length() and ecart < note and voit(e):
			note = ecart
			meilleur = e.eid
	return meilleur


func _attaquer(type: String) -> void:
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	if _rech_t < _rech_d or (arme.has("chargeur") and not arme.has("auto") and not arme.has("moteur") and _clic <= 0.0):
		return
	if arme.has("munition") and Combat.prets(fiche, objet_main) <= 0:
		_clic = 0.0
		_cadence = 0.5
		if arme.has("chargeur") and Inventaire.compter(fiche["inv"], arme["munition"]) > 0:
			_recharger()
		else:
			Sons.varier("vide", "clic")
			monde.interface.message("Plus de munitions : %s" % DB.nom_objet(arme["munition"]))
		return
	_clic = 0.0
	var recul: float = arme.get("recul", 0.0)
	if type == "tir":
		_face = 0.8
		_secousse = maxf(_secousse, 0.008 + recul * 0.5)
		_releve += recul
		tangage = minf(tangage + recul, 1.1)
		lacet += randf_range(-0.35, 0.35) * recul
		_ouverture = minf(_ouverture + recul * 9.0, 1.2)
	elif arme.has("moteur"):
		_face = 0.3
		_secousse = maxf(_secousse, 0.006)
	else:
		souffle -= 5.0
		_face = 0.6
	_cadence = arme.get("cadence", 0.6)
	var but := point_vise(maxf(200.0, arme.get("porte", 0.0)))
	var depart := global_position + Vector3.UP * hauteur_tir()
	monde.actions.attaquer.rpc_id(1, (but - depart).normalized(), -camera.global_basis.z)
	if not multiplayer.is_server() and arme.has("chargeur"):
		Combat.user(fiche, objet_main)       # l'hôte confirmera
		monde.interface.fiche_changee()


func _recharger() -> void:
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	if arme.has("munitions") or (arme.has("chargeur") and _rech_t >= _rech_d):
		monde.combat.recharger.rpc_id(1)


var _clic := 0.0
var _releve := 0.0          # recul que la main ramène
var _ouverture := 0.0       # le viseur s'écarte
var _trajet: MeshInstance3D

## Écart du viseur à l'écran, de 0 à 1 et plus.
func imprecision() -> float:
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	if arme.get("type", "") != "tir" or arme.has("jet_feu"):
		return -1.0
	return monde.combat.dispersion(self, arme) * 12.0 + _ouverture


func dans_lunette() -> bool:
	return viser and _visee > 0.85 and DB.OBJETS.get(objet_main, {}).has("lunette") and _rech_t >= _rech_d


## Montre où tombera ce qu'on s'apprête à lancer.
func _montrer_trajet() -> void:
	var montre: bool = viser and DB.OBJETS.get(objet_main, {}).get("type", "") == "jet"
	if _trajet == null:
		if not montre:
			return
		_trajet = Effets.pointilles()
		add_child(_trajet)
	_trajet.visible = montre
	if not montre:
		return
	var p := Combat.depart(self)
	var v := Combat.vitesse_lancer(objet_main, (point_vise(200.0) - global_position - Vector3.UP * hauteur_tir()).normalized())
	var im := _trajet.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 90:
		v.y -= DB.OBJETS[objet_main]["chute"] / 30.0
		var suite := p + v / 30.0
		var r := monde.actions._rayon(p, suite, self)
		if not r.is_empty():
			Effets.anneau(im, r["position"] + r["normal"] * 0.03, r["normal"], 0.22)
			break
		if k > 2 and k % 2 == 0:
			var cote := (suite - p).normalized().cross(camera.global_basis.z).normalized() * 0.014
			for q: Vector3 in [p - cote, p + cote, suite + cote, p - cote, suite + cote, suite - cote]:
				im.surface_add_vertex(q)
		p = suite
	im.surface_end()


func _dresser() -> void:
	_face = 0.3
	var a := monde.entites.animal_vise(self, avant_camera())
	if a:
		monde.actions.interagir.rpc_id(1, "dresser", a.eid)
	else:
		monde.interface.message("Approche-toi d'un animal sauvage et regarde-le.")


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
		var s := 0.0023 * Reglages.sensibilite * (minf(camera.fov / 48.0, 1.0) * 0.55 if viser else 1.0)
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
	_ouverture = maxf(_ouverture - delta * 2.2, 0.0)
	var ramene := _releve * (1.0 - exp(-7.0 * delta))
	_releve -= ramene
	tangage -= ramene * 0.7
	_montrer_trajet()
	var oeil := dans_lunette()
	modele.visible = not oeil
	cam_pivot.rotation = Vector3(tangage + randf_range(-1, 1) * _secousse, lacet + randf_range(-1, 1) * _secousse, 0)
	var arme: Dictionary = DB.OBJETS.get(objet_main, {})
	var champ: float = (58.0 if arme.get("type", "") == "jet" else (minf(arme.get("zoom", 48.0), 48.0) if oeil or not arme.has("lunette") else 40.0)) if viser else (77.0 if etat == "course" else 72.0)
	camera.fov = champ if oeil else lerpf(camera.fov, champ, 1.0 - exp(-12.0 * delta))
	bras.spring_length = 0.0 if oeil else lerpf(bras.spring_length, 2.0 if viser else 3.4, 1.0 - exp(-12.0 * delta))
	if oeil:
		bras.position.x = 0.0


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
