class_name Zombie
extends Entite
## Zombie. Voit mal, entend bien, frappe tout ce qui bloque son chemin.

var def := {}
var type := ""
var camp := Vector3.INF     # résident d'un camp : il y retourne
var raid := Vector3.INF     # but d'une attaque de base
var _cible: Entite
var _but := Vector3.INF
var _curieux := 0.0
var _penser := 0.0
var _attaque := 0.0
var _oubli := 0.0
var _flanc := 0.0


func initialiser() -> void:
	type = donnees["type"]
	def = DB.ZOMBIES[type]
	nom = def["nom"]
	pv_max = def["pv"]
	pv = donnees.get("pv", pv_max)
	camp = donnees.get("camp", Vector3.INF)
	raid = donnees.get("raid", Vector3.INF)
	collision_layer = 8
	collision_mask = 1 | 2 | 4 | 8
	var homme: bool = def["modele"] == "personnages/worker"
	if homme:
		clips = {"repos": "Man_Idle", "marche": "Man_Walk", "course": "Man_Run", "mort": "Man_Death", "attaque": "Man_Punch", "touche": ""}
	else:
		clips = {"repos": "Idle", "marche": "Walk", "course": "Run", "mort": "Death", "attaque": "Punch_Right", "touche": "HitRecieve"}
	charger_modele(def["modele"], def["hauteur"])
	pas_cales = true
	creer_posture()
	_boite = randf_range(-1.0, 1.0)
	_phase = randf() * 10.0
	taille = def["hauteur"]
	if def.has("largeur"):
		modele.scale.x *= def["largeur"]
		modele.scale.z *= def["largeur"]
	_teindre(modele)
	capsule(0.35 * def.get("largeur", 1.0), def["hauteur"])
	menager(1.2, taille)
	_flanc = randf_range(-1.0, 1.0)
	if def.has("boss") and not monde.headless:
		_parer()


## Le monstre porte l'arme qu'il garde, et une lueur le précède dans le noir.
func _parer() -> void:
	var l := OmniLight3D.new()
	l.light_color = (def["lueur"] as Color).lerp(Color.WHITE, 0.35)
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.position = Vector3(0.6, taille * 0.85, 2.0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 10.0
	add_child(l)
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	var main := ""
	for i in sq.get_bone_count():
		var n := sq.get_bone_name(i)
		if n in ["Wrist.R", "Palm.R"]:
			main = n
	var arme := Modeles.objet(def["tresor"])
	arme.basis = Basis(Vector3.BACK, 2.15).scaled(arme.scale)
	arme.position = Vector3(0, 0.09, 0.02)
	_sur_l_os(sq, main).add_child(arme)
	# Une couronne d'éclats et des pointes aux épaules, de la couleur de sa grotte
	var tete := _sur_l_os(sq, "Head")
	for i in 7:
		var a := i * TAU / 7
		_pointe(tete, Vector3(sin(a) * 0.12, 0.27, cos(a) * 0.12), Vector3(cos(a) * 0.35, 0, -sin(a) * 0.35), 0.20 + 0.10 * (i % 2))
	for cote in ["UpperArm.R", "UpperArm.L"]:
		var os := _sur_l_os(sq, cote)
		for i in 3:
			_pointe(os, Vector3((i - 1) * 0.07, -0.06, 0), Vector3(PI, 0, (i - 1) * 0.5), 0.22 + 0.10 * (i % 2))


func _sur_l_os(sq: Skeleton3D, os: String) -> Node3D:
	var attache := BoneAttachment3D.new()
	sq.add_child(attache)
	attache.bone_name = os
	var support := Node3D.new()
	attache.add_child(support)
	support.scale = Vector3.ONE * taille / 1.8 / maxf(sq.global_basis.get_scale().y, 0.0001)
	return support


func _pointe(parent: Node3D, ou: Vector3, angle: Vector3, longueur: float) -> void:
	var p := CylinderMesh.new()
	p.top_radius = 0.0
	p.bottom_radius = 0.035
	p.height = longueur
	p.radial_segments = 5
	p.rings = 1
	p.material = Modeles.materiau((def["lueur"] as Color).darkened(0.25), 0.6)
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.rotation = angle
	mi.position = ou + mi.basis.y * longueur * 0.4
	parent.add_child(mi)


func _teindre(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for s in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(s)
			if m is BaseMaterial3D:
				var nom_m := m.resource_name.to_lower()
				var c: Color = def["habits"]
				if nom_m.contains("skin"):
					c = def["peau"]
				elif nom_m.contains("eye") and not nom_m.contains("brow"):
					# Sur l'homme, cette matière sert aussi aux chaussures : elle reste sombre
					n.set_surface_override_material(s, Modeles.materiau(Color(0.80, 0.72, 0.38), 0.25) if def["modele"] != "personnages/worker" else Modeles.materiau(Color(0.10, 0.09, 0.08)))
					continue
				elif nom_m.contains("hair") or nom_m.contains("black"):
					c = Color(0.09, 0.08, 0.07)
				elif nom_m.contains("pants") or nom_m.contains("brown"):
					c = c.darkened(0.35)
				n.set_surface_override_material(s, Modeles.materiau(c))
	for e in n.get_children():
		_teindre(e)


var _boite := 0.0          # chacun boite à sa façon
var _phase := 0.0
var _geste := ""
var _geste_t := 0.0
var _bras := 0.0
var _voir := 0.0
func animer(delta: float) -> void:
	super(delta)
	if posture == null:
		return
	_voir -= delta
	if _voir <= 0.0:
		_voir = 0.4
		var cam := get_viewport().get_camera_3d()
		posture.active = cam == null or cam.global_position.distance_squared_to(global_position) < 2500.0
	if not posture.active:
		return
	var allure := Vector2(_vitesse.x, _vitesse.z).length()
	_phase += delta * (1.2 + allure * 1.6)
	var vivant := 0.0 if mort else 1.0
	posture.jambes = not mort
	var dos := {"rodeur": 0.3, "coureur": 0.38, "brute": 0.2}.get(type, 0.16 if def.has("boss") else 0.3) as float
	posture.cote = sin(_phase) * 0.09 * clampf(allure, 0.0, 1.0) * vivant * (0.5 + absf(_boite))
	posture.penche_tete = lerpf(posture.penche_tete, (_boite * 0.55 + sin(_phase * 0.4) * 0.12) * vivant, 0.1)
	posture.tete = Vector2(0.1, sin(_phase * 0.27) * 0.4 if etat == "repos" else 0.0) * vivant
	posture.torsion = sin(_phase * 0.5) * 0.12 * vivant
	posture.buste = dos * vivant
	posture.droite = {}
	posture.gauche = {}
	if mort:
		return
	# Il tend les bras vers sa proie quand il la poursuit
	_bras = move_toward(_bras, 1.0 if etat == "course" else 0.0, delta * 2.5)
	if _geste != "":
		_geste_t += delta
		if _geste_t >= Gestes.duree(_geste):
			_geste = ""
	if _geste != "":
		var p := Gestes.pose(_geste, _geste_t)
		posture.droite = {"poids": p["poids"], "pos": p["pos"]}
		posture.torsion = p["torsion"] * (signf(_boite) if not Gestes.TOUS[_geste].has("miroir") else 1.0)
		posture.buste += p["penche"]
		if Gestes.TOUS[_geste].has("miroir"):
			posture.gauche = {"poids": p["poids"], "pos": (p["pos"] as Vector3) * Vector3(-1, 1, 1)}
		elif _boite < 0.0:
			posture.gauche = {"poids": p["poids"], "pos": (p["pos"] as Vector3) * Vector3(-1, 1, 1)}
			posture.droite = {}
	elif _bras > 0.01 and type != "coureur":
		var flotte := sin(_phase * 0.8) * 0.07
		posture.droite = {"poids": _bras * 0.85, "pos": Vector3(0.2, 1.32 + flotte + _boite * 0.12, 0.5)}
		posture.gauche = {"poids": _bras * 0.85, "pos": Vector3(-0.2, 1.32 - flotte - _boite * 0.12, 0.5)}


func geste(cle: String, vitesse := 1.0) -> void:
	if cle == "attaque" and posture:
		_geste = "griffer" if type == "brute" or def.has("boss") or randf() < 0.45 else "gifler"
		_geste_t = 0.0
	else:
		super(cle, vitesse)


func entendre(pos: Vector3, rayon: float) -> void:
	if _cible == null and raid == Vector3.INF and global_position.distance_to(pos) < rayon:
		_but = pos + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		_curieux = 14.0


func _physics_process(delta: float) -> void:
	if not simule():
		suivre_reseau(delta)
		animer(delta)
		return
	animer(delta)
	if mort:
		# Le corps glisse sous la force du dernier coup
		if recul.length() > 0.2 or not is_on_floor():
			avancer(global_position, 0.0, delta)
		return
	if etourdi(delta):
		return
	_attaque -= delta
	_penser -= delta
	if _penser <= 0.0:
		_penser = 0.35
		_reflechir()
	if def.has("boss"):
		_regner(delta)
	if _cible:
		_poursuivre(delta)
	elif raid != Vector3.INF:
		_assaillir(delta)
	elif _but != Vector3.INF:
		_curieux -= delta
		etat = "marche"
		avancer(_but, def["vitesse"] * (1.4 if _curieux > 0.0 else 0.7), delta)
		if Vector2(global_position.x - _but.x, global_position.z - _but.z).length() < 1.5 or bloque > 2.5:
			_but = Vector3.INF
	else:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		if randf() < delta * 0.15:
			var centre := camp if camp != Vector3.INF else global_position
			_but = centre + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
			if monde.gen.hauteur(_but.x, _but.z) < 0.5:
				_but = Vector3.INF


func _reflechir() -> void:
	if _cible and (not is_instance_valid(_cible) or _cible.mort or not _attaquable(_cible)):
		_cible = null
	var nuit := monde.ciel.nuit()
	var vue := 24.0 if nuit else 15.0
	var meilleur: Entite = null
	var dmin := INF
	for e: Entite in monde.entites.proies():
		if not _attaquable(e):
			continue
		var d := global_position.distance_to(e.global_position)
		var portee := vue
		if e is Joueur:
			portee *= e.visibilite()
		if avant().dot((e.global_position - global_position).normalized()) < 0.1:
			portee *= 0.4
		if d < portee and d < dmin and (d < 3.0 or voit(e)):
			dmin = d
			meilleur = e
	if meilleur:
		if _cible == null:
			monde.entites.crier(self, "zombie_repere")
			# L'alerte se propage aux zombies tout proches
			monde.bruit(global_position, 9.0)
		_cible = meilleur
		_oubli = 0.0
	elif _cible:
		_oubli += 0.35
		if _oubli > 6.0 or global_position.distance_to(_cible.global_position) > 45.0:
			_but = _cible.global_position
			_curieux = 8.0
			_cible = null


func _attaquable(e: Entite) -> bool:
	return not (e is Joueur and e.en_cage)


func oublier() -> void:
	_cible = null
	_but = Vector3.INF


## Distance à la cible, ou à la carrosserie si elle est dans un véhicule.
func _ecart(e: Entite) -> float:
	if e is Joueur and e.vehicule:
		return e.vehicule.distance(global_position) + 0.6 + absf(global_position.y - e.global_position.y)
	return global_position.distance_to(e.global_position)


func _poursuivre(delta: float) -> void:
	var d := _ecart(_cible)
	var portee := 1.5 * maxf(def.get("largeur", 1.0), 1.0) + 0.3
	if d < portee:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_cible.global_position - global_position, delta, 10.0)
		_frapper(func():
			if is_instance_valid(_cible) and _ecart(_cible) < portee + 0.7:
				_cible.blesser(def["degats"], self, {"infection": def["infection"]}))
		return
	etat = "course" if _attaque <= 0.35 else "marche"
	var vers := _cible.global_position
	if d > 5.0:
		vers += (vers - global_position).normalized().cross(Vector3.UP) * _flanc * 2.5
	var v: float = def["course"] * (1.15 if monde.ciel.nuit() else 1.0)
	avancer(vers, v if _attaque <= 0.35 else 0.5, delta)
	_casser_obstacle()


func _assaillir(delta: float) -> void:
	etat = "course"
	avancer(raid, def["course"] * 0.75, delta)
	_casser_obstacle()
	if global_position.distance_to(raid) < 4.0 or bloque > 1.0:
		var sid := monde.structures.plus_proche(global_position, 14.0)
		if sid < 0:
			raid = Vector3.INF
		else:
			raid = monde.structures.pieces[sid]["t"].origin


## Contre un mur de la base, il cogne au lieu de chercher un passage.
func _peut_contourner() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c and c.has_meta("sid"):
			return false
	return true


## Bloqué contre une construction : il cogne dessus.
func _casser_obstacle() -> void:
	if bloque < 0.5 and raid == Vector3.INF:
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c and c.has_meta("sid"):
			var sid: int = c.get_meta("sid")
			etat = "repos"
			_frapper(func(): monde.structures.blesser(sid, def["degats"]))
			return


func _frapper(effet: Callable) -> void:
	if _attaque > 0.0:
		return
	_attaque = def["cadence"]
	monde.entites.montrer_action(self, "attaque")
	await get_tree().create_timer(0.4).timeout
	if is_instance_valid(self) and not mort and is_inside_tree() and sonne <= 0.0:
		effet.call()


func blesser(degats: float, source: Entite, infos := {}) -> void:
	if mort:
		return
	pv -= degats
	if def.has("boss"):
		_paliers()
	monde.entites.montrer_coup(self, degats, source)
	if source and _attaquable(source):
		_cible = source
		_oubli = 0.0
	if type != "brute" and not def.has("boss") and not infos.has("mal"):
		_attaque = maxf(_attaque, 0.45)
	if pv <= 0.0:
		mort = true
		etat = "mort"
		if source and type == "coureur":     # lui tombe à la renverse, les autres s'effondrent en avant
			var face := source.global_position - global_position
			rotation.y = atan2(face.x, face.z)
		collision_layer = 0
		collision_mask = 1
		monde.entites.mort_zombie(self, source)


# ============================================================ Monstres des grottes

const PORTEE_ONDE := 6.5
var _onde := 4.0
var _palier := 0

## Il ne quitte pas son antre, frappe le sol à intervalles et se soigne si on l'abandonne.
func _regner(delta: float) -> void:
	if _cible and Vector2(_cible.global_position.x - camp.x, _cible.global_position.z - camp.z).length() > 21.0:
		oublier()
	if _cible == null:
		_onde = 4.0
		if global_position.distance_to(camp) > 6.0:
			_but = camp
		if pv < pv_max and not monde.joueur_proche(camp, 45.0):
			pv = pv_max
			_palier = 0
			monde.entites.synchro_pv(self)
		return
	_onde -= delta
	if _onde <= 0.0 and global_position.distance_to(_cible.global_position) < 9.0:
		_onde = 7.5 if pv > pv_max * 0.33 else 4.5
		_frapper_le_sol()


## Un cercle s'allume au sol, puis tout ce qui s'y trouve encore est frappé.
func _frapper_le_sol() -> void:
	_attaque = 2.0
	var ou := global_position
	monde.effets.menace.rpc(ou, PORTEE_ONDE, 1.1, def["lueur"])
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree() or mort:
		return
	monde.entites.montrer_action(self, "attaque")
	await get_tree().create_timer(0.4).timeout
	if not is_inside_tree() or mort:
		return
	for e: Entite in monde.entites.proies():
		if _attaquable(e) and e.global_position.distance_to(ou) < PORTEE_ONDE and absf(e.global_position.y - ou.y) < 2.5:
			e.blesser(def["degats"] * 1.3, self, {"infection": def["infection"]})


## Aux deux tiers puis au tiers de sa vie, il appelle les siens.
func _paliers() -> void:
	var voulu := 2 if pv < pv_max * 0.33 else (1 if pv < pv_max * 0.66 else 0)
	while _palier < voulu:
		_palier += 1
		monde.entites.crier(self, "horde")
		for i in 3:
			var p := camp + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(7.0, 11.0) + Vector3.UP * 0.4
			monde.entites.creer("zombie", {"type": def["renforts"], "camp": camp, "lieu": donnees.get("lieu", ""), "renfort": true}, p)
