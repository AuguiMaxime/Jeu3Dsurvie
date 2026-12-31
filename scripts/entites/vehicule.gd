class_name Vehicule
extends Entite
## Vélo, scooter, moto, voiture, pick-up, avion ou hélicoptère.
## Celui qui conduit le déplace sur sa machine ; l'hôte garde l'essence, l'état, les places et le coffre (voir Garage).

const COUCHE := 64               # couche physique à part, en plus de celle des créatures
const PESANTEUR := 17.0
const PLAFOND := 260.0           # altitude maximale
const PORTEE_VUE := {"deux_roues": 260.0, "voiture": 420.0, "avion": 900.0, "helico": 900.0}

var type := ""
var def := {}
var vol := false                 # avion ou hélicoptère
var carburant := 0.0
var contenu := []
var occupants: Array[int] = []   # eid par place, 0 = libre ; la première conduit
var proprio := ""                # dernier à l'avoir conduit : il le retrouve sur sa carte
var phares := false

var vitesse := 0.0               # m/s vers l'avant
var volant := 0.0                # -1 à droite, 1 à gauche
var gaz := 0.0                   # avion : manette ; hélicoptère : régime du rotor ; ailleurs : effort du moteur
var en_air := false
var frein := false
var forcer := {}                 # commandes imposées par les essais
var arrete := false              # posé, personne dedans : plus rien à calculer

var _glisse := 0.0               # dérapage de côté
var _vy := 0.0
var _tangage := 0.0
var _roulis := 0.0
var _envoi := 0.0
var _choc := 0.0                 # délai avant de compter un nouveau choc
var _pose_t := 0.0
var _corps: Node3D
var _roues := {}                 # nom -> noeud
var _peints: Array[BaseMaterial3D] = []
var _salete: StandardMaterial3D
var _guidon: Node3D
var _pedalier: Node3D
var _helices := []               # [noeud, axe, disque flou]
var _tour_pedales := 0.0
var _lumieres: Array[SpotLight3D] = []
var _son: AudioStreamPlayer3D
var _fumee := 0.0
var _recu := {}                  # dernier état venu du réseau


func initialiser() -> void:
	type = donnees["type"]
	def = DB.VEHICULES[type]
	nom = def["nom"]
	vol = def["genre"] in ["avion", "helico"]
	pv_max = def["pv"]
	taille = def["garde"] + def["boite"].y
	occupants.resize(places())
	occupants.fill(0)
	contenu = donnees.get("contenu", Inventaire.vide(def["coffre"]))
	recevoir_infos(donnees)
	collision_layer = 8 | COUCHE
	collision_mask = 1 | 2 | COUCHE
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_boite(def["boite"], Vector3(0, def["garde"] + def["boite"].y / 2, def.get("boite_z", 0.0)))
	if def.has("ailes"):
		_boite(def["ailes"], def["ailes_ou"])
	if def.has("queue"):
		_boite(Vector3(0.5, 0.6, 4.6), Vector3(0, 1.9, -2.4))
	_vetir()
	rotation.x = donnees.get("tangage", 0.0)
	_tangage = rotation.x


func _boite(dim: Vector3, ou: Vector3) -> void:
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = dim
	c.shape = f
	c.position = ou
	add_child(c)


func _vetir() -> void:
	modele = Node3D.new()
	add_child(modele)
	if monde.headless:
		return
	var s := Modeles.scene("vehicules/" + type)
	modele.add_child(s)
	_corps = s.find_child("corps", true, false)
	_guidon = s.find_child("guidon", true, false)
	_pedalier = s.find_child("pedalier", true, false)
	var salete := StandardMaterial3D.new()
	_salete = salete
	salete.albedo_color = Color(0.17, 0.14, 0.09, donnees.get("salete", 0.25))
	salete.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	salete.roughness = 1.0
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = PORTEE_VUE[def["genre"]]
		if mi.name.begins_with("roue"):
			_roues[String(mi.name)] = mi
		elif not mi.name.begins_with("rotor") and mi.name != "helice":
			mi.material_overlay = salete
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
			if m and m.resource_name == "paint":
				var neuf: BaseMaterial3D = m.duplicate()
				neuf.albedo_color = peinture()
				_peints.append(neuf)
				mi.set_surface_override_material(k, neuf)
	for h: Array in [["helice", Vector3.BACK, 0.95], ["rotor", Vector3.UP, 4.95], ["rotor_queue", Vector3.RIGHT, 0.8]]:
		var n := s.find_child(h[0], true, false) as Node3D
		if n:
			_helices.append([n, h[1], _disque(n, h[1], h[2])])
	for p: Vector3 in def.get("phares", []):
		var l := SpotLight3D.new()
		l.position = p
		l.rotation = Vector3(-0.07, PI, 0)
		l.spot_range = 48.0
		l.spot_angle = 34.0
		l.light_energy = 9.0
		l.light_color = Color(1.0, 0.94, 0.80)
		l.shadow_enabled = _lumieres.is_empty()
		l.distance_fade_enabled = true
		l.distance_fade_begin = 140.0
		l.visible = false
		modele.add_child(l)
		_lumieres.append(l)
	_son = AudioStreamPlayer3D.new()
	_son.stream = Sons.boucle("moteur_" + type)
	_son.max_distance = maxf(def["bruit"], 20.0) * 1.6
	_son.unit_size = 9.0
	add_child(_son)


## Pales qui tournent trop vite pour l'œil : un disque à peine visible les remplace.
func _disque(parent: Node3D, axe: Vector3, rayon: float) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rayon
	c.bottom_radius = rayon
	c.height = 0.01
	c.radial_segments = 32
	c.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.09, 0.10, 0.20)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if axe != Vector3.UP:
		mi.basis = Basis(Quaternion(Vector3.UP, axe))
	mi.visible = false
	parent.add_child(mi)
	return mi


# ============================================================ Renseignements

func places() -> int:
	return def.get("nb_places", def.get("places", [0]).size())


func ferme() -> bool:
	return def.get("ferme", false)


func pilote() -> Joueur:
	return monde.entites.liste.get(occupants[0]) as Joueur if occupants[0] != 0 else null


func pilote_local() -> bool:
	return monde.local != null and occupants[0] == monde.local.eid


## Qui calcule le mouvement : le conducteur, ou l'hôte quand personne ne conduit.
func simule() -> bool:
	return pilote_local() if occupants[0] != 0 else multiplayer.is_server()


func marche() -> bool:
	return pv > 0.0 and (def["reservoir"] <= 0.0 or carburant > 0.0)


func occupe() -> bool:
	return occupants.any(func(o): return o != 0)


## Distance d'un point à la carrosserie.
func distance(p: Vector3) -> float:
	var q := to_local(p)
	var demi: Vector3 = def["boite"] / 2.0
	q.z -= def.get("boite_z", 0.0)
	return Vector2(maxf(absf(q.x) - demi.x, 0.0), maxf(absf(q.z) - demi.z, 0.0)).length()


## Le point est-il du côté du coffre (ou du panier) ?
func cote_coffre(p: Vector3) -> bool:
	if def["coffre"] == 0:
		return false
	var z: float = to_local(p).z - def.get("boite_z", 0.0)
	return z > def["boite"].z * 0.32 if def.get("coffre_devant", false) else z < -def["boite"].z * 0.32


## La couleur choisie au garage, sinon celle d'origine.
func peinture() -> Color:
	return donnees["peinture"] if donnees.has("peinture") else def["couleurs"][int(donnees.get("couleur", 0)) % def["couleurs"].size()]


func repeindre(c: Color) -> void:
	donnees["peinture"] = c
	donnees["salete"] = 0.04       # lavé avant d'être peint
	for m in _peints:
		m.albedo_color = c
	if _salete:
		_salete.albedo_color.a = 0.04


func infos() -> Dictionary:
	return {"pv": pv, "carburant": carburant, "proprio": proprio, "phares": phares, "occupants": occupants.duplicate()}


func recevoir_infos(d: Dictionary) -> void:
	pv = d.get("pv", pv_max)
	carburant = d.get("carburant", 0.0)
	proprio = d.get("proprio", "")
	phares = d.get("phares", false)


func exporter() -> Dictionary:
	var r := {"type": type, "couleur": donnees.get("couleur", 0), "salete": donnees.get("salete", 0.25), "pv": pv, "carburant": carburant,
		"proprio": proprio, "contenu": contenu, "pos": global_position, "rot": rotation.y, "tangage": rotation.x}
	if donnees.has("peinture"):
		r["peinture"] = donnees["peinture"]
	return r


# ============================================================ Boucle

func _physics_process(delta: float) -> void:
	_choc -= delta
	if simule():
		if not arrete:
			_simuler(delta)
		if pilote_local():
			_envoi -= delta
			if _envoi <= 0.0 and not multiplayer.is_server():
				_envoi = 0.05
				monde.garage.conduire.rpc_id(1, eid, position, quaternion, etat_conduite())
	else:
		_suivre(delta)
	for i in occupants.size():
		var j = monde.entites.liste.get(occupants[i])
		if j is Joueur:
			j.global_transform = global_transform
	if not monde.headless:
		_montrer(delta)


func etat_conduite() -> PackedFloat32Array:
	return PackedFloat32Array([vitesse, volant, gaz, float(en_air), float(frein)])


func recevoir_conduite(p: Vector3, q: Quaternion, e: PackedFloat32Array) -> void:
	_recu = {"pos": p, "rot": q}
	vitesse = e[0]
	volant = e[1]
	gaz = e[2]
	en_air = e[3] > 0.5
	frein = e[4] > 0.5
	arrete = false


func _suivre(delta: float) -> void:
	if _recu.is_empty():
		return
	# On avance à la vitesse connue entre deux nouvelles : le mouvement reste lisse
	_recu["pos"] += global_basis.z * vitesse * delta * (1.0 if not (vol and def["genre"] == "helico") else 0.0)
	if position.distance_to(_recu["pos"]) > 25.0:
		position = _recu["pos"]
	position = position.lerp(_recu["pos"], 1.0 - exp(-12.0 * delta))
	quaternion = quaternion.slerp(_recu["rot"], 1.0 - exp(-12.0 * delta)).normalized()


func _commandes() -> Dictionary:
	if not forcer.is_empty():
		return forcer
	if not pilote_local() or not monde.jeu_actif() or monde.local.mort:
		return {}
	return {"gaz": Input.get_action_strength("avant") - Input.get_action_strength("arriere"), "dir": Input.get_action_strength("gauche") - Input.get_action_strength("droite"),
		"haut": Input.get_action_strength("sauter") - Input.get_action_strength("accroupi"), "sprint": Input.is_action_pressed("courir")}


func _simuler(delta: float) -> void:
	var c := _commandes()
	var g: float = c.get("gaz", 0.0)
	var d: float = c.get("dir", 0.0)
	var h: float = c.get("haut", 0.0)
	match def["genre"]:
		"helico": _voler_helico(delta, g, d, h)
		"avion": _voler_avion(delta, g, d, h)
		_: _rouler(delta, g, d, h > 0.5, c.get("sprint", false))
	_borner()
	# Garé : une fois immobile, il ne coûte plus rien
	if not occupe() and not en_air and absf(vitesse) < 0.05 and absf(_glisse) < 0.05 and gaz < 0.02:
		_pose_t += delta
		arrete = _pose_t > 0.8
	else:
		_pose_t = 0.0


func reveiller() -> void:
	arrete = false
	_pose_t = 0.0


## Le bord du monde et le ciel ont une limite.
func _borner() -> void:
	var m := monde.gen.demi - 20.0
	position.x = clampf(position.x, -m, m)
	position.z = clampf(position.z, -m, m)
	position.y = minf(position.y, PLAFOND)
	var sol := monde.gen.hauteur(position.x, position.z)
	if position.y < sol - 2.0:       # passé sous le terrain
		position.y = sol + 0.3
		_vy = 0.0


# ============================================================ Au sol

## Hauteur du sol sous un point du véhicule : terrain, route, plancher ou ponton.
func _sol(ou: Vector3) -> float:
	var p := global_transform * ou
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 1.6, 1 | 2)
	q.hit_from_inside = false
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var bas := monde.gen.hauteur(p.x, p.z)
	return maxf(r["position"].y, bas - 0.05) if not r.is_empty() and r["normal"].y > 0.35 else bas


## Où les roues touchent : [hauteur moyenne, pente vers l'avant, pente vers la gauche].
func _appuis() -> Array:
	var av: float = def["essieux"][0]
	var ar: float = def["essieux"][1]
	var v: float = def["voie"] / 2.0
	if v <= 0.0:
		var a := _sol(Vector3(0, 0, av))
		var b := _sol(Vector3(0, 0, ar))
		return [lerpf(b, a, -ar / (av - ar)), (a - b) / (av - ar), 0.0]
	var ag := _sol(Vector3(v, 0, av))
	var ad := _sol(Vector3(-v, 0, av))
	var bg := _sol(Vector3(v, 0, ar))
	var bd := _sol(Vector3(-v, 0, ar))
	var devant := (ag + ad) / 2.0
	var derriere := (bg + bd) / 2.0
	return [lerpf(derriere, devant, -ar / (av - ar)), (devant - derriere) / (av - ar), (ag + bg - ad - bd) / 2.0 / def["voie"]]


func _rouler(delta: float, g: float, d: float, main: bool, sprint: bool) -> void:
	var a := _appuis()
	var au_sol: bool = position.y < a[0] + 0.30
	volant = move_toward(volant, d, delta * (3.2 if absf(d) > 0.01 else 4.5))
	frein = main or (g < 0.0 and vitesse > 0.5)
	if au_sol:
		_propulser(delta, g, main, sprint, a[1])
	else:
		vitesse *= exp(-0.02 * delta)
	_avancer_au_sol(delta, a, au_sol, main)
	gaz = move_toward(gaz, clampf(absf(g) * 0.5 + absf(vitesse) / def["vitesse"] * 0.6, 0.0, 1.0) if occupants[0] != 0 and marche() else 0.0, delta * 2.5)


func _propulser(delta: float, g: float, main: bool, sprint: bool, pente: float) -> void:
	var maxi_: float = def["vitesse"]
	if def.has("sprint"):
		var j := pilote()
		if sprint and g > 0.0 and j and not j._essouffle:
			maxi_ = def["sprint"]
			j.souffle = maxf(j.souffle - delta * 9.0, 0.0)
			j._essouffle = j.souffle <= 0.0
	var route := monde.gen.route_en(position.x, position.z) if position.y < monde.gen.hauteur(position.x, position.z) + 0.6 else 1.0
	maxi_ *= lerpf(def["hors_route"], 1.0, clampf(route * 1.6, 0.0, 1.0))
	if monde.ville_en(position):
		maxi_ = maxf(maxi_, def["vitesse"] * 0.7)       # les pavés d'une ville roulent bien
	var a: float = def["accel"]
	if g > 0.0 and marche():
		if vitesse < 0.0:
			vitesse = move_toward(vitesse, 0.0, def["frein"] * g * delta)
		elif vitesse < maxi_:
			vitesse += a * g * maxf(1.0 - pow(vitesse / maxi_, 2.0), 0.0) * delta
	elif g < 0.0:
		if vitesse > 0.3:
			vitesse = move_toward(vitesse, 0.0, -def["frein"] * g * delta)
		elif marche():
			vitesse = move_toward(vitesse, minf(maxi_ * 0.3, 6.0) * g, a * 0.7 * delta)
	else:
		vitesse = move_toward(vitesse, 0.0, (0.9 if occupants[0] != 0 else 5.0) * delta)
	if vitesse > maxi_:              # la terre meuble freine
		vitesse = maxf(vitesse - (vitesse - maxi_) * 1.6 * delta - 1.5 * delta, maxi_)
	if main:
		vitesse = move_toward(vitesse, 0.0, def["frein"] * 0.55 * delta)
	# Les côtes ralentissent, les descentes lancent. À l'arrêt, le frein tient tout seul.
	var force := -PESANTEUR * 0.55 * sin(atan(pente))
	if absf(vitesse) > 0.4 or absf(pente) > 0.75:
		vitesse += force * delta
	elif g == 0.0:
		vitesse = 0.0


func _avancer_au_sol(delta: float, a: Array, au_sol: bool, main: bool) -> void:
	var empattement: float = def["essieux"][0] - def["essieux"][1]
	var tourne := 0.0
	if au_sol:
		# Plus on va vite, moins le guidon tourne : le virage reste tenable
		var angle: float = volant * def["braque"] / (1.0 + pow(absf(vitesse) / 9.0, 1.5))
		tourne = vitesse / empattement * tan(angle)
	var avant_ := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var lancee := avant_ * vitesse + Vector3(avant_.z, 0, -avant_.x) * _glisse
	rotation.y += tourne * delta
	avant_ = Vector3(sin(rotation.y), 0, cos(rotation.y))
	var gauche := Vector3(avant_.z, 0, -avant_.x)
	vitesse = lancee.dot(avant_)
	_glisse = lancee.dot(gauche) * exp(-(1.1 if main else def["adherence"]) * delta * (1.0 if au_sol else 0.0))
	# L'eau profonde arrête tout ce qui roule
	var devant: Vector3 = position + avant_ * (signf(vitesse) * (def["boite"].z / 2.0 + 0.3) + vitesse * delta)
	var fond := monde.gen.hauteur(devant.x, devant.z)
	if fond < -0.55 and fond < monde.gen.hauteur(position.x, position.z) and absf(vitesse) > 0.1:
		if pilote_local() and absf(vitesse) > 1.0:
			monde.interface.message("Trop profond : %s ne passera pas." % nom.to_lower())
		vitesse = 0.0
		_glisse = 0.0
	var v := avant_ * vitesse + gauche * _glisse
	if au_sol:
		var monte: float = v.dot(avant_) * a[1] + v.dot(gauche) * a[2]
		_vy = maxf(monte + (a[0] - position.y) * 14.0, _vy - PESANTEUR * delta)
	else:
		_vy -= PESANTEUR * delta
	v.y = _vy
	velocity = v
	var chute := _vy
	move_and_slide()
	if au_sol and position.y < a[0]:
		position.y = a[0]
	var mur := _heurter(v)
	if mur:
		vitesse = velocity.dot(avant_)
		_glisse = velocity.dot(gauche)
	if not au_sol and position.y < a[0] + 0.05 and chute < -8.0:
		_encaisser_choc(-chute - 2.0)
	en_air = not au_sol
	# Assiette : le véhicule épouse le sol, un deux-roues se penche dans le virage
	var penche := 0.0
	if def["genre"] == "deux_roues":
		penche = -clampf(atan(vitesse * tourne / 9.8), -0.62, 0.62) if occupants[0] != 0 else 0.16
	var vif := 1.0 - exp(-13.0 * delta)
	if au_sol:
		_tangage = lerp_angle(_tangage, -atan(a[1]), vif)
		_roulis = lerp_angle(_roulis, atan(a[2]) + penche, 1.0 - exp(-7.0 * delta))
	rotation = Vector3(_tangage, rotation.y, _roulis)


## Chocs contre un arbre, un mur, une autre voiture. Renvoie vrai si quelque chose a arrêté le véhicule.
func _heurter(lance: Vector3) -> bool:
	var pire := 0.0
	var mur := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		if n.y > 0.6:
			continue
		mur = true
		pire = maxf(pire, -lance.dot(n))
	if pire > 4.5:
		_encaisser_choc(pire)
	return mur


func _encaisser_choc(force: float) -> void:
	if _choc > 0.0:
		return
	_choc = 0.5
	if pilote_local():
		monde.local.secouer(clampf(force * 0.006, 0.01, 0.08))
	if multiplayer.is_server():
		monde.garage.subir_choc(self, force)
	else:
		monde.garage.choc.rpc_id(1, eid, force)


# ============================================================ En l'air

func _voler_helico(delta: float, g: float, d: float, h: float) -> void:
	var a := _appuis()
	var haut: float = position.y - a[0]
	var pose: bool = haut < 0.12
	var tourne := occupants[0] != 0 and marche()
	gaz = move_toward(gaz, 1.0 if tourne else 0.0, delta * (0.28 if tourne else 0.16))
	var porte := gaz > 0.85
	volant = move_toward(volant, d, delta * 3.0)
	var avant_ := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var gauche := Vector3(avant_.z, 0, -avant_.x)
	if pose and (h <= 0.0 or not porte):
		en_air = false
		vitesse = move_toward(vitesse, 0.0, 9.0 * delta)
		_glisse = move_toward(_glisse, 0.0, 9.0 * delta)
		_vy = 0.0
		_tangage = lerp_angle(_tangage, -atan(a[1]), 1.0 - exp(-6.0 * delta))
		_roulis = lerp_angle(_roulis, atan(a[2]), 1.0 - exp(-6.0 * delta))
	else:
		en_air = true
		if porte and gaz > 0.95:
			rotation.y += volant * 1.25 * delta
			vitesse += (g * def["vitesse"] * (1.0 if g > 0.0 else 0.35) - vitesse) * (1.0 - exp(-0.55 * delta))
			_vy = lerpf(_vy, h * (7.0 if h > 0.0 else 6.0) - (0.0 if position.y < PLAFOND - 1.0 else 2.0), 1.0 - exp(-1.8 * delta))
		else:
			# Panne : le rotor lancé freine encore la chute, on peut viser une clairière
			rotation.y += volant * 0.7 * delta
			vitesse += (g * 14.0 - vitesse) * (1.0 - exp(-0.35 * delta))
			_vy = move_toward(_vy, -lerpf(15.0, 6.5, clampf(gaz * 1.4, 0.0, 1.0)), PESANTEUR * 0.6 * delta)
		_glisse = move_toward(_glisse, 0.0, 3.0 * delta)
		_tangage = lerpf(_tangage, clampf((g * def["vitesse"] - vitesse) * 0.012 + vitesse * 0.006, -0.3, 0.34), 1.0 - exp(-2.2 * delta))
		_roulis = lerpf(_roulis, -volant * clampf(absf(vitesse) / 14.0, 0.1, 1.0) * 0.38, 1.0 - exp(-2.5 * delta))
	var v := avant_ * vitesse + gauche * _glisse + Vector3.UP * _vy
	velocity = v
	move_and_slide()
	rotation = Vector3(_tangage, rotation.y, _roulis)
	if _heurter(v):
		vitesse = velocity.dot(avant_) * 0.4
		_glisse = velocity.dot(gauche)
	if a[0] < -0.5 and position.y < 0.1:
		_couler()
		return
	if position.y <= a[0] + 0.02:
		position.y = a[0]
		if en_air and _vy < -4.0:
			_encaisser_choc(-_vy * 1.6)
		_vy = maxf(_vy, 0.0)
	elif not en_air:
		position.y = move_toward(position.y, a[0], 2.0 * delta)


func _voler_avion(delta: float, g: float, d: float, h: float) -> void:
	var tourne := occupants[0] != 0 and marche()
	if tourne:
		gaz = clampf(gaz + g * 0.6 * delta, 0.0, 1.0)
	else:
		gaz = move_toward(gaz, 0.0, delta * 0.7)
	volant = move_toward(volant, d, delta * 2.6)
	var pousse: float = def["accel"] * gaz * maxf(1.0 - pow(maxf(vitesse, 0.0) / def["vitesse"], 2.0), 0.0) if tourne else 0.0
	var a := _appuis()
	if not en_air:
		var au_sol: bool = position.y < a[0] + 0.35
		frein = g < 0.0 and gaz <= 0.01 or occupants[0] == 0
		vitesse += pousse * delta
		vitesse = move_toward(vitesse, 0.0, (def["frein"] if frein else 0.35 + vitesse * 0.02) * delta)
		_avancer_au_sol(delta, a, au_sol, false)
		en_air = false
		if vitesse > def["decollage"] and (h > 0.0 or vitesse > def["decollage"] * 1.45):
			en_air = true
			_tangage = -0.14          # le nez se lève, l'avion quitte la piste
			position.y += 0.06
			if multiplayer.is_server():
				monde.garage.decolle(self)
			else:
				monde.garage.decollage.rpc_id(1, eid)
		return
	# En vol : l'avion se remet à plat tout seul quand on lâche les commandes
	var decroche: float = def["decollage"] * 0.78
	var lent := clampf((decroche - vitesse) / 5.0, 0.0, 1.0)
	_roulis = lerpf(_roulis, -volant * 0.85, 1.0 - exp(-2.2 * delta))
	var vise := -h * 0.42 + lent * 0.45
	if position.y > PLAFOND - 15.0:
		vise = maxf(vise, 0.05)
	_tangage = lerpf(_tangage, vise, 1.0 - exp(-1.9 * delta))
	rotation.y -= tan(_roulis) * 9.8 / maxf(vitesse, 12.0) * 1.5 * delta
	vitesse += (pousse + PESANTEUR * 0.5 * sin(_tangage) - vitesse * vitesse * 0.0011 - 0.5) * delta
	vitesse = clampf(vitesse, 6.0, def["vitesse"] * 1.25)
	rotation = Vector3(_tangage, rotation.y, _roulis)
	var v := global_basis.z * vitesse
	v.y -= lent * 7.0
	# Près du sol, l'air sous les ailes amortit la descente si l'avion est à plat
	var reste: float = position.y - maxf(a[0], 0.0)
	if reste < 9.0 and h > -0.4 and absf(_roulis) < 0.35:
		v.y = maxf(v.y, -1.4 - reste * 0.7)
	velocity = v
	_vy = v.y
	move_and_slide()
	if _heurter(v):          # l'arbre a gagné : il tombe
		vitesse *= 0.25
		en_air = false
		return
	a = _appuis()
	var eau: bool = a[0] < -0.5
	a[0] = maxf(a[0], 0.0)
	if position.y <= a[0] + 0.05 and (v.y <= a[1] * vitesse + 0.02 or eau):
		position.y = a[0]
		var dur: float = -v.y - (2.2 if absf(_roulis) < 0.35 else 0.0) + a[1] * vitesse
		_vy = 0.0
		en_air = false
		if absf(_roulis) > 0.55 or _tangage > 0.42:
			dur += 9.0
		if eau:
			vitesse = 0.0
			_couler()
			return
		if dur > 2.8:
			_encaisser_choc(3.0 + dur * 1.5)


## Tombé à l'eau : l'hôte le ramène sur la rive, hors service.
func _couler() -> void:
	vitesse = 0.0
	gaz = 0.0
	_vy = 0.0
	en_air = false
	if multiplayer.is_server():
		monde.garage.repecher(self)
	elif _choc <= 0.0:
		_choc = 1.0
		monde.garage.naufrage.rpc_id(1, eid)


# ============================================================ Apparence

func _montrer(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var loin := cam.global_position.distance_to(global_position) if cam else 0.0
	var actif := occupants[0] != 0
	for l in _lumieres:
		l.visible = phares and loin < 180.0
	_sonner(actif or gaz > 0.05, delta)
	if arrete or loin > 300.0 and not vol:
		return
	# Roues, guidon, pédales
	var tour: float = vitesse / def["rayon"] * delta
	for n: String in _roues:
		var r: Node3D = _roues[n]
		if _guidon == null and n.begins_with("roue_av"):
			r.rotation.y = volant * 0.5 / (1.0 + absf(vitesse) / 14.0)
		if not (frein and n.begins_with("roue_ar") and absf(vitesse) > 3.0):
			r.rotate_object_local(Vector3.RIGHT, tour)
	if _guidon:
		_guidon.rotation.y = volant * 0.55 / (1.0 + absf(vitesse) / 5.0)
	if _pedalier and actif and gaz > 0.3 and vitesse > 0.2:
		_tour_pedales = fposmod(_tour_pedales + vitesse / def["rayon"] * 0.42 * delta, TAU)
		_pedalier.rotation.x = _tour_pedales
	for h: Array in _helices:
		var regime := gaz if def["genre"] == "helico" else (0.35 + gaz * 0.65 if actif and marche() else gaz)
		h[0].rotate_object_local(h[1], regime * 31.0 * delta)
		h[2].visible = regime > 0.55
	# La caisse plonge au freinage et se penche en virage
	if _corps and def["genre"] == "voiture":
		_corps.rotation.x = lerpf(_corps.rotation.x, 0.022 if frein and vitesse > 2.0 else 0.0, delta * 6.0)
		_corps.rotation.z = lerpf(_corps.rotation.z, volant * clampf(vitesse / 20.0, 0.0, 1.0) * 0.03, delta * 5.0)
	_fumee -= delta
	if _fumee <= 0.0 and loin < 90.0:
		_fumee = 0.13
		_souffler()


func _souffler() -> void:
	var allure := absf(vitesse)
	if pv <= pv_max * 0.28 and (occupe() or pv > 0.0):
		var p := Vector3(0, def["garde"] + def["boite"].y * 0.6, def["boite"].z * 0.38 + def.get("boite_z", 0.0)) if def["genre"] != "deux_roues" else Vector3(0, 0.6, 0)
		monde.effets.nuage(global_transform * p, Color(0.10, 0.10, 0.10, 0.5), 2, 0.8, Vector3.UP, 1.6, 1.6)
	if en_air or position.y < -0.1:
		if vol and gaz > 0.8:
			# Le souffle du rotor soulève la poussière près du sol
			var bas := monde.gen.hauteur(position.x, position.z)
			if def["genre"] == "helico" and position.y - bas < 9.0:
				var angle := randf() * TAU
				var q := global_transform * Vector3(0, 0, 3.05) + Vector3(cos(angle), 0, sin(angle)) * randf_range(3.0, 6.0)
				q.y = maxf(monde.gen.hauteur(q.x, q.z), 0.0) + 0.15
				monde.effets.nuage(q, Color(0.55, 0.49, 0.38, 0.28), 3, 1.3, Vector3(cos(angle), 0.25, sin(angle)), 4.0, 1.0)
		elif position.y < -0.1 and allure > 1.5:
			monde.effets.pas(Vector3(position.x, 0.0, position.z), true, 0.5)
		return
	var route := monde.gen.route_en(position.x, position.z)
	if allure > 4.0 and (route < 0.5 or absf(_glisse) > 1.5 or frein and allure > 8.0):
		var m := monde.gen.milieux(position.x, position.z)
		var c := Color(0.46, 0.39, 0.28).lerp(Color(0.92, 0.95, 1.0), m.x).lerp(Color(0.78, 0.62, 0.40), m.y)
		if route >= 0.5:
			c = Color(0.62, 0.62, 0.62)
		c.a = clampf(allure / 26.0, 0.12, 0.42)
		monde.effets.nuage(global_transform * Vector3(0, 0.12, def["essieux"][1]), c, 3, 0.5 + allure * 0.035, -global_basis.z + Vector3.UP * 0.7, 1.4, 1.1)


## Ralenti, montée en régime, passage des vitesses.
func _regime() -> float:
	if def["genre"] in ["avion", "helico"]:
		return 0.55 + gaz * 0.5
	var allure := clampf(absf(vitesse) / def["vitesse"], 0.0, 1.2)
	if type in ["velo", "scooter"]:
		return maxf(allure, 0.05) * 1.6 if type == "velo" else 0.55 + allure * 0.9 + gaz * 0.15
	var k := allure * 4.0
	var rapport := minf(floorf(k), 3.0)
	return 0.5 + (0.55 if rapport > 0.0 else 0.35) * (k - rapport) + rapport * 0.14 + gaz * 0.2


var _crisse := 0.0
func _sonner(tourne: bool, delta: float) -> void:
	_crisse -= delta
	if _crisse <= 0.0 and not en_air and def["genre"] == "voiture" and absf(vitesse) > 5.0 and (absf(_glisse) > 3.0 or frein and absf(vitesse) > 14.0) and monde.gen.route_en(position.x, position.z) > 0.5:
		_crisse = 1.4
		Sons.jouer("derapage", global_position, 70.0)
	if _son == null or _son.stream == null:
		return
	if type == "velo":            # la roue libre ne cliquette qu'en roulant
		tourne = tourne and absf(vitesse) > 0.6
	if tourne and marche() and not _son.playing:
		if def["genre"] == "voiture":
			Sons.jouer("demarreur", global_position, 40.0)
		_son.pitch_scale = _regime()
		_son.play()
	elif not (tourne and marche()) and _son.playing:
		_son.stop()
	_son.pitch_scale = lerpf(_son.pitch_scale, _regime(), 1.0 - exp(-7.0 * delta))
	_son.volume_db = -14.0 + 6.0 * gaz


## Posture d'un occupant sur un véhicule ouvert, en mètres dans le repère du véhicule.
func posture_de(place: int) -> Dictionary:
	if ferme() or place >= def["places"].size():
		return {}
	var p: Dictionary = def["places"][place]
	var r := {"bassin": p["bassin"], "dos": p["dos"], "mains": [], "pieds": []}
	var braque := volant * 0.55 / (1.0 + absf(vitesse) / 5.0) if place == 0 else 0.0
	for c: float in [1.0, -1.0]:
		var m: Vector3 = p["mains"] * Vector3(c, 1, 1)
		if place == 0:       # les mains suivent le guidon
			var axe := Vector3(0, m.y, def["essieux"][0] - 0.12)
			m = axe + (m - axe).rotated(Vector3.UP, braque)
		r["mains"].append(m + Vector3(0, 0.045, -0.07))       # le poignet est derrière la poignée
		var pied: Vector3 = p["pieds"] * Vector3(c, 1, 1)
		if type == "velo":       # les pieds suivent les pédales : la gauche est en haut au repos
			var t := _tour_pedales
			pied = Vector3(0.12 * c, 0.30, -0.05) + Vector3(0, cos(t), sin(t)) * 0.15 * c + Vector3(0, 0.10, -0.04)
		elif absf(vitesse) < 1.2 and place == 0 and c > 0.0:
			pied = Vector3(0.36, 0.10, p["pieds"].z)       # à l'arrêt, un pied à terre
		r["pieds"].append(pied)
	return r
