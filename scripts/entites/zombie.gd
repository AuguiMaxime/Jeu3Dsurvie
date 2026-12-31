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
var _piste := PackedVector3Array()   # chemin en cours, voir Pistes
var _pas := 0
var _piste_vers := Vector3.INF
var _sans_issue := false     # ce chemin s'arrête au plus près, sans atteindre le but
var _t_piste := 0.0
var _t_voie := 0.0
var _droit := true           # rien ne le sépare de son but
var _tenace := 0.0           # secondes à suivre le chemin même si la voie semble libre
var _casse := false          # aucun passage : ce chemin traverse une construction ou une porte
var _coups_porte := 0
var _homme := false          # squelette du « worker », sinon celui des survivants
var _cri := 0.0              # secondes avant de pouvoir hurler encore
var _crachat := 0.0
var repu := 0.0              # secondes sans chasser, après avoir mangé (voir Captifs)
var _hurle := 0.0            # la tête rejetée en arrière, à l'écran


func initialiser() -> void:
	type = donnees["type"]
	def = DB.ZOMBIES[type]
	nom = def["nom"]
	pv_max = def["pv"]
	pv = donnees.get("pv", pv_max)
	camp = donnees.get("camp", Vector3.INF)
	raid = donnees.get("raid", Vector3.INF)
	captif = donnees.get("captif", false)
	noue = donnees.get("noue", false)
	place = donnees.get("place", -1)
	eveil = donnees.get("eveil", 0.0)
	porteur = donnees.get("porteur", 0)
	if porteur != 0:
		process_physics_priority = 1
	collision_layer = 8
	collision_mask = 1 | 2 | 4 | 8
	# Même hasard chez tous les joueurs : chaque zombie garde son allure
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(donnees.get("allure", eid))
	if def.has("blob"):
		_naitre_blob(alea)
		return
	var fichier: String = def["modele"]
	if type == "rodeur" and alea.randf() < 0.65:
		fichier = Apparence.MODELE
	_homme = fichier == "personnages/worker"
	if _homme:
		clips = {"repos": "Man_Idle", "marche": "Man_Walk", "course": "Man_Run", "mort": "Man_Death", "attaque": "Man_Punch", "touche": ""}
	else:
		clips = {"repos": "Idle", "marche": "Walk", "course": "Run", "mort": "Death", "attaque": "Punch_Right", "touche": "HitRecieve"}
	if def.has("rampe"):
		clips["course"] = "Walk"
		clips["mort"] = "Idle_Sword"
	var haut: float = def["hauteur"] * (1.0 if def.has("boss") else alea.randf_range(0.95, 1.05))
	charger_modele(fichier, haut)
	var epee := modele.find_child("Sword", true, false)       # livrée avec le modèle : un zombie frappe à mains nues
	if epee:
		epee.free()
	pas_cales = true
	creer_posture()
	_boite = randf_range(-1.0, 1.0)
	_phase = randf() * 10.0
	taille = haut
	if fichier == Apparence.MODELE:
		_habiller(alea)
	if def.has("largeur"):
		modele.scale.x *= def["largeur"]
		modele.scale.z *= def["largeur"]
	if fichier != Apparence.MODELE:
		_teindre(modele)
	if def.has("rampe"):
		modele.rotation.x = PI / 2
		modele.position = Vector3(0, 0.14, -0.9)
		posture.jambes = false
	capsule(0.35 * def.get("largeur", 1.0), 0.8 if def.has("rampe") else haut)
	menager(1.2, taille)
	_flanc = randf_range(-1.0, 1.0)
	if not monde.headless:
		if def.has("boss"):
			_parer()
		else:
			_marquer()


## Un ancien survivant : ses habits au hasard, salis, et la peau de son espèce.
func _habiller(alea: RandomNumberGenerator) -> void:
	var a := {}
	for cle: String in Apparence.DEFAUT:
		if Apparence.DEFAUT[cle] is int:
			a[cle] = alea.randi() % Apparence.choix(cle)
	if a["visage"] == 1:
		a["barbe"] = 0
	a["sac"] = 1 if alea.randf() < 0.2 else 0
	a["cheveux"] = alea.randi() % 9
	a.merge(def.get("look", {}), true)
	Apparence.habiller(modele, a)
	var peau: Color = def["peau"]
	peau = [peau, peau.darkened(0.15), peau.lerp(Color(0.60, 0.56, 0.48), 0.3)][alea.randi() % 3]
	var nue: Array = ["Skin", "Mains"] + (["Bras"] if a["haut"] == 0 else [])
	for mi: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override:           # cheveux et barbe : ternes, sauf la capuche déjà sombre
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			var n: String = mat.resource_name if mat else (mi.mesh as ArrayMesh).surface_get_name(s)
			var c: BaseMaterial3D = mi.get_active_material(s) as BaseMaterial3D
			if n in nue:
				mi.set_surface_override_material(s, Modeles.materiau(peau))
			elif n == "Eye":
				mi.set_surface_override_material(s, Modeles.materiau(Color(0.80, 0.72, 0.38), 0.25))
			elif c:
				mi.set_surface_override_material(s, Modeles.materiau(c.albedo_color.lerp(def["habits"], 0.55).darkened(0.12)))


## Ce qui fait reconnaître son espèce de loin.
func _marquer() -> void:
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	match type:
		"gonfle":
			var ventre := _sur_l_os(sq, "Abdomen")
			_boule(ventre, Vector3(0, 0.11, 0.07), 0.29, def["peau"]).scale.y = 1.25
			for q: Vector3 in [Vector3(0.14, 0.18, 0.31), Vector3(-0.12, 0.05, 0.33), Vector3(0.02, 0.27, 0.27), Vector3(-0.20, 0.20, 0.24)]:
				_boule(ventre, q, 0.055, Color(0.78, 0.76, 0.25), 0.35)
		"cracheur":
			var tete := _sur_l_os(sq, "Neck")
			_boule(tete, Vector3(0, -0.01, 0.055), 0.105, Effets.ACIDE.darkened(0.15), 0.5)
		"blinde":
			var fer := Color(0.30, 0.32, 0.34)
			var torse := _sur_l_os(sq, "Torso")
			_plaque(torse, Vector3(0, 0.13, 0.13), Vector3(0.30, 0.30, 0.05), fer)
			_plaque(torse, Vector3(0, 0.13, -0.13), Vector3(0.30, 0.32, 0.05), fer)
			var casque := _boule(_sur_l_os(sq, "Head"), Vector3(0, 0.16, 0.0), 0.165, fer)
			var coque := casque.mesh as SphereMesh
			coque.is_hemisphere = true
			coque.height = coque.radius
			for cote in ["UpperArm.R", "UpperArm.L"]:
				_boule(_sur_l_os(sq, cote), Vector3(0, 0.03, 0), 0.105, fer.darkened(0.2))
		"gele":
			for cote in ["UpperArm.R", "UpperArm.L"]:
				var os := _sur_l_os(sq, cote)
				for i in 3:
					_pointe(os, Vector3((i - 1) * 0.06, -0.02, 0), Vector3(PI, 0, (i - 1) * 0.5), 0.16 + 0.09 * (i % 2))
		"noye":
			var os := _sur_l_os(sq, "Head")
			for i in 9:                         # des algues pendent autour du visage
				var a := lerpf(0.75, TAU - 0.75, i / 8.0)
				var long := 0.24 + 0.09 * (i % 3)
				_plaque(os, Vector3(sin(a) * 0.135, 0.14 - long / 2, cos(a) * 0.135), Vector3(0.04, long, 0.012), Color(0.10, 0.26, 0.12)).rotation.y = a


func _boule(parent: Node3D, ou: Vector3, rayon: float, c: Color, lueur := 0.0) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = rayon
	b.height = rayon * 2.0
	b.radial_segments = 14
	b.rings = 7
	return _morceau(parent, b, ou, Modeles.materiau(c, lueur))


func _plaque(parent: Node3D, ou: Vector3, dim: Vector3, c: Color) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = dim
	return _morceau(parent, b, ou, Modeles.materiau(c))


func _morceau(parent: Node3D, m: PrimitiveMesh, ou: Vector3, mat: Material) -> MeshInstance3D:
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = ou
	mi.visibility_range_end = 70.0
	parent.add_child(mi)
	return mi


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
	if _gelee:
		mesurer_vitesse(delta)
		if monde.headless or _fige:
			return
		var inerte := mort or assomme > 0.0 or (captif and etat == "mort")
		_gelee.regard = Vector2.ZERO
		_gelee.animer(delta, "dort" if inerte else ("marche" if etat == "course" and def["blob"].get("lourd", false) else etat), Vector2(_vitesse.x, _vitesse.z).length() / maxf(_gelee.scale.y, 0.6), 0)
		return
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
	var inerte := mort or assomme > 0.0 or (captif and etat == "mort")
	var vivant := 0.0 if inerte else 1.0
	posture.jambes = not inerte and not def.has("rampe")
	var dos := {"rodeur": 0.3, "coureur": 0.38, "brute": 0.2}.get(type, 0.16 if def.has("boss") else 0.3) as float
	posture.cote = sin(_phase) * 0.09 * clampf(allure, 0.0, 1.0) * vivant * (0.5 + absf(_boite))
	posture.penche_tete = lerpf(posture.penche_tete, (_boite * 0.55 + sin(_phase * 0.4) * 0.12) * vivant, 0.1)
	posture.tete = Vector2(0.1, sin(_phase * 0.27) * 0.4 if etat == "repos" else 0.0) * vivant
	posture.torsion = sin(_phase * 0.5) * 0.12 * vivant
	posture.buste = dos * vivant
	_hurle -= delta
	if _hurle > 0.0 and not inerte:
		posture.tete = Vector2(-0.8, sin(_hurle * 22.0) * 0.12)
		posture.buste = -0.15
	posture.droite = {}
	posture.gauche = {}
	if inerte:
		return
	if monde.captifs.au_poteau(self):      # les mains liées derrière lui, il tire sur ses liens
		posture.droite = {"poids": 1.0, "pos": Vector3(0.05, 0.86, -0.2)}
		posture.gauche = {"poids": 1.0, "pos": Vector3(-0.05, 0.86, -0.2)}
		posture.buste = 0.25 + sin(_phase * 1.7) * 0.12
		return
	# Il tend les bras vers sa proie quand il la poursuit
	_bras = move_toward(_bras, 1.0 if etat == "course" else 0.0, delta * 2.5)
	if _geste != "":
		_geste_t += delta
		if _geste_t >= Gestes.duree(_geste):
			_geste = ""
	if def.has("rampe"):
		# Il se tire sur les bras, l'un après l'autre
		posture.buste = -0.4
		posture.tete.x = -1.0
		var t := sin(_phase * 1.6) * (0.3 if allure > 0.1 else 0.03)
		var coup := 0.25 if _geste != "" else 0.0
		posture.droite = {"poids": 0.9, "pos": Vector3(0.26, 1.72 + t + coup, 0.16)}
		posture.gauche = {"poids": 0.9, "pos": Vector3(-0.26, 1.72 - t + coup, 0.16)}
		return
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
	elif _bras > 0.01 and not type in ["coureur", "desseche"]:
		var flotte := sin(_phase * 0.8) * 0.07
		posture.droite = {"poids": _bras * 0.85, "pos": Vector3(0.2, 1.32 + flotte + _boite * 0.12, 0.5)}
		posture.gauche = {"poids": _bras * 0.85, "pos": Vector3(-0.2, 1.32 - flotte - _boite * 0.12, 0.5)}


func geste(cle: String, vitesse := 1.0) -> void:
	if cle == "hurler":
		_hurle = 1.4
	elif _gelee:
		_gelee.gifler(1.0)
		_gelee.parler(0.6)
		if cle == "attaque":         # il se jette en avant de tout son poids
			var tw := create_tween()
			tw.tween_property(modele, "position", Vector3(0, 0.12, 0.45) * _gelee.scale.y, 0.22)
			tw.tween_property(modele, "position", Vector3.ZERO, 0.3)
	elif cle == "attaque" and posture:
		_geste = "griffer" if type == "brute" or def.has("boss") or randf() < 0.45 else "gifler"
		_geste_t = 0.0
	else:
		super(cle, vitesse)


var _pose := Vector3.INF       # où il se tient immobile au sol : plus rien à calculer tant qu'il n'en bouge pas

func entendre(pos: Vector3, rayon: float) -> void:
	if assomme <= 0.0 and not captif and repu <= 0.0 and _cible == null and raid == Vector3.INF and global_position.distance_to(pos) < rayon:
		_but = pos + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		_curieux = clampf(global_position.distance_to(pos) / (def["vitesse"] * 1.4), 14.0, 90.0)      # le temps d'y aller


## Vrai s'il marche vers un bruit.
func alerte() -> bool:
	return _curieux > 0.0 and _but != Vector3.INF


## Porté, attaché ou enfermé : il ne chasse plus.
func _en_captivite(delta: float) -> void:
	if porteur != 0:
		collision_layer = 0
		var j = monde.entites.liste.get(porteur)
		if j is Joueur:
			j.porte = eid
			etat = "repos"
			animer(delta)
			global_transform = j.global_transform * Transform3D(EPAULES, Vector3(0, 1.62 - (j.posture.bas * 0.4 if j.posture else 0.0), -0.10)) * Transform3D(Basis(), Vector3(0, -taille * 0.58, 0))
		revenir_a_soi(delta)
		return
	collision_layer = 8
	animer(delta)
	if not simule():
		suivre_reseau(delta)
		return
	if monde.captifs.au_poteau(self):
		etat = "repos"
		return
	etat = "repos" if monde.captifs.en_cellule(self) else "mort"
	if not is_on_floor():
		avancer(global_position, 0.0, delta)
	if etat == "repos":              # derrière les barreaux, il suit des yeux celui qui passe
		for j in monde.entites.joueurs():
			if j.global_position.distance_to(global_position) < 9.0:
				tourner_vers(j.global_position - global_position, delta, 2.0)
				break
	revenir_a_soi(delta)


## En travers des épaules : tête à droite, le visage vers le sol.
const EPAULES := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))


func maj_etiquette() -> void:
	pass


func _physics_process(delta: float) -> void:
	if captif and not mort:
		_en_captivite(delta)
		return
	if gesir(delta):
		return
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
	if _saut_t >= 0.0:
		_en_l_air(delta)
		return
	if etourdi(delta):
		return
	_attaque -= delta
	_penser -= delta
	_cri -= delta
	_crachat -= delta
	repu -= delta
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
		_aller(_but, def["vitesse"] * (1.4 if _curieux > 0.0 else 0.7), delta)
		if Vector2(global_position.x - _but.x, global_position.z - _but.z).length() < 1.5 or bloque > 2.5 or _au_bout():
			_but = Vector3.INF
		elif _curieux > 0.0:
			_casser_obstacle()
	else:
		etat = "repos"
		if _pose != global_position or recul.length_squared() > 0.01:
			avancer(global_position, 0.0, delta)
			_pose = global_position if donnees.has("errant") and is_on_floor() and get_last_motion().length_squared() < 0.0001 else Vector3.INF
		if donnees.has("ville"):
			_but = _proie_en_ville()
		elif donnees.has("horde"):
			_but = monde.hordes.place(self)
			return
		if _but == Vector3.INF and randf() < delta * 0.15:
			var centre := camp if camp != Vector3.INF else global_position
			_but = centre + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
			if monde.gen.hauteur(_but.x, _but.z) < 0.5 or monde.couloir_cages(_but):
				_but = Vector3.INF


func _reflechir() -> void:
	var duel := adversaire()
	if duel:
		_cible = duel
		_oubli = 0.0
		return
	if _cible and (not is_instance_valid(_cible) or _cible.mort or not _attaquable(_cible)):
		_cible = null
	var nuit := monde.ciel.nuit()
	var vue := (24.0 if nuit else 15.0) if repu <= 0.0 else 3.0
	var meilleur: Entite = null
	var dmin := INF
	for e: Entite in monde.entites.proies():
		if not _attaquable(e):
			continue
		var d := global_position.distance_to(e.global_position)
		var portee := vue
		if e is Joueur:
			portee *= e.visibilite()
		if avant().dot((e.global_position - global_position).normalized()) < CHAMP:
			# Dans son dos, un joueur accroupi passe inaperçu à moins de le toucher
			portee = DOS_ACCROUPI if e is Joueur and e.accroupi else portee * 0.4
		if d < portee and d < dmin and voit(e):
			dmin = d
			meilleur = e
	if meilleur:
		if _cible == null:
			monde.entites.crier(self, "zombie_repere")
			# L'alerte se propage aux zombies tout proches
			monde.bruit(global_position, 9.0)
			if def.has("hurle") and _cri <= 0.0:
				_hurler()
		_cible = meilleur
		_oubli = 0.0
	elif _cible:
		_oubli += 0.35
		if _oubli > (3.0 if _cible is Joueur and _cible.accroupi else 6.0) or global_position.distance_to(_cible.global_position) > 45.0:
			_but = _cible.global_position
			_curieux = 8.0
			_cible = null


const CHAMP := 0.2             # cosinus : il voit à moins de 80 degrés de part et d'autre
const DOS_ACCROUPI := 1.2

## Pour l'affichage chez le joueur : 0 caché, 1 regardé de près, 2 poursuivi.
func menace(j: Joueur) -> int:
	if assomme > 0.0 or captif:
		return 0
	var v := j.global_position - global_position
	var d := v.length()
	var face := avant().dot(v / maxf(d, 0.01))
	if _cible == j or (not simule() and etat == "course" and face > 0.8 and d < 20.0):
		return 2
	return 1 if face > CHAMP and d < (24.0 if monde.ciel.nuit() else 15.0) * j.visibilite() * 1.6 and voit(j) else 0


func _attaquable(e: Entite) -> bool:
	return e != self and not (e is Joueur and (e.en_cage or e.protege()))


## Oublie sa proie, ou seulement ce joueur.
func oublier(j: Joueur = null) -> void:
	if j == null or rancune == j.ident:
		rancune = ""
	if j == null or _cible == j:
		_cible = null
		_but = Vector3.INF
		_curieux = 0.0


## Distance à la cible, ou à la carrosserie si elle est dans un véhicule.
func _ecart(e: Entite) -> float:
	if e is Joueur and e.vehicule:
		return e.vehicule.distance(global_position) + 0.6 + absf(global_position.y - e.global_position.y)
	return global_position.distance_to(e.global_position)


func _poursuivre(delta: float) -> void:
	var d := _ecart(_cible)
	var portee := 1.5 * maxf(def.get("largeur", 1.0), 1.0) + 0.3
	if d < portee and atteint(_cible):
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_cible.global_position - global_position, delta, 10.0)
		_frapper(func():
			if is_instance_valid(_cible) and _ecart(_cible) < portee + 0.7 and atteint(_cible):
				_cible.blesser(def["degats"], self, {"infection": def["infection"], "froid": def.get("froid", 0.0)}))
		return
	if _cible is Joueur and _cible.vehicule == null and _atteindre_perche(delta):
		return
	if def.has("crache") and _crachat <= 0.0 and d > 4.0 and d < def["crache"] and atteint(_cible):
		_cracher()
	etat = "course" if _attaque <= 0.35 else "marche"
	var vers := _cible.global_position
	if d > 5.0 and _droit and _tenace <= 0.0:
		vers += (vers - global_position).normalized().cross(Vector3.UP) * _flanc * 2.5
	var v: float = def["course"] * (1.15 if monde.ciel.nuit() else 1.0)
	_aller(vers, v if _attaque <= 0.35 else 0.5, delta)
	_casser_obstacle()


# ============================================================ Sauter sur une voiture

const SAUT_MIN := 0.6          # hauteur du perchoir, en mètres
const SAUT_MAX := 2.7
const SAUT_LOIN := 3.4
const SAUT_DUREE := 0.55
var _saut_t := -1.0            # secondes depuis le départ du saut, -1 s'il est au sol
var _saut_de := Vector3.ZERO
var _saut_vers := Vector3.ZERO
var _saut_sur: Vehicule        # le véhicule visé, qui peut rouler
var _saut_mobile := false      # le point d'arrivée est dans le repère de ce véhicule

## Sa proie s'est perchée sur une voiture ou un gros objet : il saute dessus, ou griffe d'en bas faute de place. Vrai s'il s'en occupe.
func _atteindre_perche(delta: float) -> bool:
	var v := _cible.global_position - global_position
	var plat := Vector2(v.x, v.z).length()
	if v.y < SAUT_MIN or v.y > SAUT_MAX or plat > SAUT_LOIN or not is_on_floor():
		return false
	var perchoir := _perchoir(_cible.global_position)
	if perchoir == null:
		return false
	var portee := 1.9 * maxf(def.get("largeur", 1.0), 1.0)
	var peut := not def.has("rampe") and not def.has("boss")
	var ou := _place_libre(perchoir) if peut and _attaque <= 0.0 else Vector3.INF
	if ou != Vector3.INF:
		_saut_de = global_position
		_saut_mobile = perchoir is Vehicule
		_saut_sur = perchoir as Vehicule
		_saut_vers = _saut_sur.to_local(ou) if _saut_mobile else ou
		_saut_t = 0.0
		_attaque = SAUT_DUREE + 0.35
		return true
	if plat > portee:
		return false
	etat = "repos"
	avancer(global_position, 0.0, delta)
	tourner_vers(v, delta, 10.0)
	_frapper(func():
		if is_instance_valid(_cible) and Vector2(_cible.global_position.x - global_position.x, _cible.global_position.z - global_position.z).length() < portee + 0.3 and absf(_cible.global_position.y - global_position.y) < SAUT_MAX:
			_cible.blesser(def["degats"], self, {"infection": def["infection"], "froid": def.get("froid", 0.0)}))
	return true


## Ce qui porte sa proie, si c'est une voiture, une épave ou un gros objet posé dehors. Ni le relief, ni une construction, ni une maison.
func _perchoir(p: Vector3) -> Node3D:
	var sauf: Array[RID] = [get_rid()]
	for essai in 4:
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.DOWN * 0.7, 1 | 2 | 8, sauf))
		if r.is_empty():
			return null
		var c: Node3D = r["collider"]
		if c is Vehicule:
			return c
		if c is Entite:
			sauf.append(c.get_rid())
			continue
		if c.has_meta("sid") or c.has_meta("porte_ville") or monde.ville_en(p) != null:
			return null
		var haut: float = r["position"].y - monde.gen.hauteur(p.x, p.z)
		return c if haut > SAUT_MIN and haut < SAUT_MAX else null
	return null


## Un endroit où retomber sur ce perchoir, à côté de sa proie.
func _place_libre(perchoir: Node3D) -> Vector3:
	var c := _cible.global_position
	var espace := get_world_3d().direct_space_state
	var vers := ((global_position - c) * Vector3(1, 0, 1)).normalized()
	for a: float in [0.0, 0.9, -0.9, 1.8, -1.8, PI]:
		for d: float in [1.0, 0.75]:
			var q := c + vers.rotated(Vector3.UP, a) * d
			var r := espace.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.2, q + Vector3.DOWN * 0.9, 1 | 2 | 8, [get_rid(), _cible.get_rid()]))
			if r.is_empty() or r["collider"] != perchoir or r["normal"].y < 0.7:
				continue
			var ou: Vector3 = r["position"] + Vector3.UP * 0.05
			# Rien au-dessus de lui ni sur sa trajectoire
			var haut := global_position + Vector3.UP * (ou.y - global_position.y + 1.2)
			if espace.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, haut, 1 | 2)).is_empty() \
				and espace.intersect_ray(PhysicsRayQueryParameters3D.create(haut, ou + Vector3.UP * 1.2, 1 | 2)).is_empty():
				return ou
	return Vector3.INF


func _en_l_air(delta: float) -> void:
	_saut_t += delta
	if _saut_mobile and not is_instance_valid(_saut_sur):
		_saut_t = -1.0
		return
	var k := minf(_saut_t / SAUT_DUREE, 1.0)
	var fin := _saut_sur.to_global(_saut_vers) if _saut_mobile else _saut_vers
	# Il monte d'abord, puis passe au-dessus du bord
	var p := _saut_de.lerp(fin, smoothstep(0.15, 1.0, k))
	p.y = lerpf(_saut_de.y, fin.y, smoothstep(0.0, 0.55, k)) + sin(k * PI) * 0.45
	etat = "course"
	tourner_vers(fin - _saut_de, delta, 14.0)
	global_position = p
	velocity = Vector3.ZERO
	if k >= 1.0:
		_saut_t = -1.0
		bloque = 0.0
		_piste = PackedVector3Array()


func _assaillir(delta: float) -> void:
	etat = "course"
	_aller(raid, def["course"] * 0.75, delta)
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


## Bloqué contre une construction : il cogne dessus, sauf s'il connaît un passage.
func _casser_obstacle() -> void:
	if raid == Vector3.INF and bloque < (0.5 if _casse else 3.0):
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c and c.has_meta("sid"):
			var sid: int = c.get_meta("sid")
			etat = "repos"
			_frapper(func(): monde.structures.blesser(sid, def["degats"]))
			return
		if c and c.has_meta("porte_ville"):
			var cle: String = c.get_meta("porte_ville")
			etat = "repos"
			_frapper(func(): _cogner_porte(cle))
			return


## Une porte de maison cède au bout de quelques coups.
func _cogner_porte(cle: String) -> void:
	monde.entites.crier(self, "coup_bois")
	_coups_porte += 1
	if _coups_porte >= COUPS_PORTE:
		_coups_porte = 0
		var v: Ville = monde.villes.get(cle.get_slice(":", 0))
		if v:
			v.forcer_porte(int(cle.get_slice(":", 1)), global_position)


const COUPS_PORTE := 4


# ============================================================ Trouver son chemin

## Va tout droit si la voie est libre, sinon demande un chemin et le suit.
func _aller(p: Vector3, v: float, delta: float) -> void:
	_t_voie -= delta
	_t_piste -= delta
	_tenace -= delta
	if _t_voie <= 0.0:
		_t_voie = 0.3
		_droit = _voie_libre(p)
	if bloque > 0.5 and _tenace <= 0.0:
		_tenace = 2.5
		_t_piste = 0.0
	if _droit and _tenace <= 0.0:
		_piste = PackedVector3Array()
		_sans_issue = false
		avancer(p, v, delta)
		_enjamber(p)
		return
	if _t_piste <= 0.0 and (_pas >= _piste.size() or _piste_vers.distance_to(p) > 1.5 or bloque > 1.0):
		_t_piste = randf_range(0.8, 1.2) if not _sans_issue else 2.5
		var loin := p - global_position
		monde.pistes.demander(self, p if loin.length() < 40.0 else global_position + loin.normalized() * 40.0)
	if _pas < _piste.size():
		var q := _piste[_pas]
		# Le chemin évite déjà les murs ; on ne s'en écarte que si un autre zombie gêne
		if bloque < 1.0:
			_evite = 0.0
			_t_evite = 0.3
		# On vise un peu plus loin que l'étape : `avancer` ne mesure pas le blocage quand le but est trop près
		var dir := Vector3(q.x - global_position.x, 0.0, q.z - global_position.z).normalized()
		avancer(q + dir, v, delta)
		_enjamber(q)
		if Vector2(q.x - global_position.x, q.z - global_position.z).length() < 0.4:
			_pas += 1
	elif _sans_issue and _piste_vers.distance_to(p) < 6.0:
		etat = "repos"           # il attend au plus près au lieu de pousser le mur
		avancer(global_position, 0.0, delta)
		tourner_vers(p - global_position, delta, 5.0)
	else:
		avancer(p, v, delta)
		_enjamber(p)


func _au_bout() -> bool:
	return _sans_issue and _pas >= _piste.size() and not _droit


func recevoir_piste(points: PackedVector3Array, vers: Vector3, atteint_: bool, casse: bool) -> void:
	_casse = casse
	_piste = points
	_pas = 0
	_piste_vers = vers
	_sans_issue = not atteint_


## Rien entre lui et ce point, au moins sur les premiers mètres ?
func _voie_libre(p: Vector3) -> bool:
	var dir := p - global_position
	var d := dir.length()
	if d < 0.5:
		return true
	dir = dir / d * minf(d, 9.0)
	var espace := get_world_3d().direct_space_state
	for h: float in [0.5, 1.2]:
		var de := global_position + Vector3.UP * h
		var r := espace.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + dir, 1 | 2))
		if not r.is_empty() and (r["normal"].y < 0.6 or r["position"].y > p.y + 1.2):
			return false
	return true


## Monte une marche ou un petit rebord au lieu de buter dessus.
func _enjamber(p: Vector3) -> void:
	if bloque < 0.12 or not is_on_floor():
		return
	var dir := p - global_position
	dir.y = 0.0
	dir = dir.normalized() * 0.4
	var haut := Vector3.UP * Pistes.MARCHE
	var t := global_transform
	if not test_move(t, haut) and not test_move(t.translated(haut), dir) and test_move(t.translated(haut + dir), -haut * 0.95):
		global_position += haut + dir * 0.5


## Entrée en ville, une horde cherche ses habitants.
func _proie_en_ville() -> Vector3:
	var v: Ville = monde.villes.get(donnees["ville"])
	return v.proie_pour(global_position) if v else Vector3.INF


## Son cri ameute tous les zombies à la ronde.
func _hurler() -> void:
	_cri = 25.0
	_attaque = 1.6           # il s'arrête pour hurler
	monde.entites.montrer_action(self, "hurler")
	monde.entites.crier(self, "zombie_hurlement")
	monde.bruit(global_position, def["hurle"])


const VOL_ACIDE := 0.8        # secondes : le temps de s'écarter
const FLAQUE := 1.4

func _cracher() -> void:
	_crachat = randf_range(3.5, 5.0)
	_attaque = 1.2
	monde.entites.montrer_action(self, "hurler")
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or mort or sonne > 0.0 or assomme > 0.0 or not is_instance_valid(_cible):
		return
	var ou := _cible.global_position
	monde.effets.crachat.rpc(global_position + Vector3.UP * taille * 0.85 + avant() * 0.3, ou, VOL_ACIDE)
	await get_tree().create_timer(VOL_ACIDE).timeout
	if is_inside_tree():
		_asperger(ou, FLAQUE, def["degats"])


## Tout ce qui se trouve près de ce point est brûlé et infecté. Pas à travers les murs.
func _asperger(ou: Vector3, rayon: float, degats: float) -> void:
	var espace := get_world_3d().direct_space_state
	for e: Entite in monde.entites.proies().duplicate():
		if not _attaquable(e) or e.global_position.distance_to(ou) > rayon:
			continue
		var q := PhysicsRayQueryParameters3D.create(ou + Vector3.UP * 0.6, e.global_position + Vector3.UP * 0.6, 1 | 2)
		if espace.intersect_ray(q).is_empty():
			e.blesser(degats, self, {"infection": def["infection"]})


## Gonflé : son corps éclate peu après sa chute.
func _eclater() -> void:
	await get_tree().create_timer(0.7).timeout
	if is_inside_tree():
		monde.effets.eclaboussure.rpc(global_position, def["eclate"])
		_asperger(global_position, def["eclate"], 20.0)


func _frapper(effet: Callable) -> void:
	if _attaque > 0.0:
		return
	_attaque = def["cadence"]
	monde.entites.montrer_action(self, "attaque")
	await get_tree().create_timer(0.4).timeout
	if is_instance_valid(self) and not mort and is_inside_tree() and sonne <= 0.0 and assomme <= 0.0:
		effet.call()


func blesser(degats: float, source: Entite, infos := {}) -> void:
	if mort:
		return
	if def.has("armure") and not infos.has("mal"):      # les petits coups ricochent, les gros passent ; le feu aussi
		degats = maxf(degats - def["armure"], degats * 0.3)
	if def.has("blob"):          # de la gelée : les coups s'y perdent, mais le feu la dévore
		degats *= 3.5 if str(infos.get("mal", "")) == "feu" else 0.6
	var offert := monde.captifs.au_poteau(self)
	pv -= degats * (0.35 if offert and source is Zombie else 1.0)
	repu = 0.0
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
		if source and not _homme and not def.has("rampe"):     # ceux-là tombent à la renverse, les autres s'effondrent en avant
			var face := source.global_position - global_position
			rotation.y = atan2(face.x, face.z)
		collision_layer = 0
		collision_mask = 1
		if offert and source is Zombie:
			monde.captifs.devore(self)
		monde.entites.mort_zombie(self, source)
		if def.has("eclate"):
			_eclater()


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
		if _attaquable(e) and e.global_position.distance_to(ou) < PORTEE_ONDE and absf(e.global_position.y - ou.y) < 2.5 and atteint(e):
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


# ============================================================ Blobs des profondeurs

var _gelee: CorpsBlob

## Même corps que les gentils blobs, en malade : sang, moignons, yeux en trop. Tout vient de def["blob"].
func _naitre_blob(alea: RandomNumberGenerator) -> void:
	var b: Dictionary = def["blob"]
	taille = def["hauteur"] * (1.0 if def.has("boss") else alea.randf_range(0.92, 1.08))
	_phase = randf() * 10.0
	_boite = randf_range(-1.0, 1.0)
	_flanc = randf_range(-1.0, 1.0)
	modele = Node3D.new()
	add_child(modele)
	_gelee = CorpsBlob.new()
	modele.add_child(_gelee)
	_gelee.teinte_libre = def["peau"].lerp(Color(0.2, 0.2, 0.2), alea.randf() * 0.25)
	_gelee.construire("", b.get("yeux", 1), b.get("antennes", 0))
	_gelee.scale = Vector3(b.get("large", 1.0), 1.0, b.get("large", 1.0)) * taille / 0.95
	if not monde.headless:
		Labo.meurtrir(_gelee, b, def["peau"], alea)
		if def.has("boss"):
			add_child(Labo.lueur(def["lueur"], 9.0, Vector3(0, taille * 0.7, taille * 0.5), 2.0))
	capsule(0.28 * taille * b.get("large", 1.0), taille)
	menager(taille * 0.6 * b.get("large", 1.0), taille)
