class_name Garage
extends Node
## Tout ce qui touche aux véhicules côté hôte : places, essence, chocs, réparations, épaves à fouiller, sauvegarde.
## Le conducteur déplace son véhicule chez lui et l'envoie ; l'hôte vérifie et prévient les autres.

const PORTEE := 2.4              # distance à la carrosserie pour monter, remplir, réparer
const EPAVES := ["props/sedan", "props/van", "props/truck", "props/police_car", "rue/car-"]
const REPARATION := 0.45         # part de l'état rendue par une trousse à outils
const CASE := 16.0

var monde: Monde
var epaves := {}                 # numéro de décor -> instant (Monde.temps_jeu) où on l'a fouillée
var _grille := {}                # case -> numéros des décors qui sont des épaves
var _t_envoi := 0.0
var _t_plein := 0.0
var _heurtes := {}               # eid -> instant où on peut de nouveau être renversé
var _panne := {}                 # eid du véhicule -> panne déjà annoncée


func vehicules() -> Array:
	return monde.entites.liste.values().filter(func(e): return e is Vehicule)


func _physics_process(delta: float) -> void:
	if monde == null or not monde.charge or not multiplayer.is_server() or monde.edition:
		return
	var vs := vehicules()
	for v: Vehicule in vs:
		if not v.arrete and absf(v.vitesse) > 2.5:
			_renverser(v)
	_t_plein -= delta
	if _t_plein <= 0.0:
		_t_plein = 0.5
		for v: Vehicule in vs:
			_consommer(v, 0.5)
	_t_envoi -= delta
	if _t_envoi <= 0.0 and Reseau.en_ligne:
		_t_envoi = 0.06
		for v: Vehicule in vs:
			if not v.arrete:
				_position.rpc(v.eid, v.position, v.quaternion, v.etat_conduite())


# ============================================================ Mouvement partagé

@rpc("authority", "call_remote", "unreliable_ordered")
func _position(id: int, p: Vector3, q: Quaternion, e: PackedFloat32Array) -> void:
	var v = monde.entites.liste.get(id)
	if v is Vehicule and not v.pilote_local():
		v.recevoir_conduite(p, q, e)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func conduire(id: int, p: Vector3, q: Quaternion, e: PackedFloat32Array) -> void:
	var v := _conduit_par_expediteur(id)
	if v == null or not p.is_finite() or not q.is_finite() or e.size() != 5 or p.distance_to(v.position) > 40.0:
		return
	for x in e:
		if not is_finite(x):
			return
	e[0] = clampf(e[0], -v.def["vitesse"], v.def["vitesse"] * 1.4)
	v.recevoir_conduite(p, q.normalized(), e)


func _conduit_par_expediteur(id: int) -> Vehicule:
	var j := monde.entites.joueur_de(Reseau.expediteur()) if multiplayer.is_server() else null
	var v = monde.entites.liste.get(id)
	return v if j and v is Vehicule and v.occupants[0] == j.eid else null


@rpc("any_peer", "call_remote", "reliable")
func choc(id: int, force: float) -> void:
	var v := _conduit_par_expediteur(id)
	if v and is_finite(force):
		subir_choc(v, clampf(force, 0.0, 70.0))


@rpc("any_peer", "call_remote", "reliable")
func decollage(id: int) -> void:
	var v := _conduit_par_expediteur(id)
	if v:
		decolle(v)


@rpc("any_peer", "call_remote", "reliable")
func naufrage(id: int) -> void:
	var v := _conduit_par_expediteur(id)
	if v:
		repecher(v)


## Un appareil tombé à l'eau finit échoué sur la rive la plus proche, à réparer.
func repecher(v: Vehicule) -> void:
	var rive := v.position
	for i in range(1, 2400):
		var q := v.position + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i) * 13.0
		if absf(q.x) < monde.gen.demi - 40.0 and absf(q.z) < monde.gen.demi - 40.0 and monde.gen.hauteur(q.x, q.z) > 0.5 and monde.gen.normale(q.x, q.z).y > 0.9 and monde.nature.autour(q, 5.0).filter(func(n): return DB.NATURE[monde.gen.nat_type[n]]["outil"] != "main").is_empty():
			rive = q
			break
	rive.y = monde.gen.hauteur(rive.x, rive.z) + 0.1
	var a_bord := v.occupants.duplicate()
	_echouer.rpc(v.eid, rive)
	_abimer(v, v.pv_max)
	for o: int in a_bord:
		var j = monde.entites.liste.get(o)
		if j is Joueur:
			monde.preparer(rive)
			liberer(j)
			monde.actions.prevenir(j, "Tu as nagé jusqu'à la rive. L'appareil s'est échoué à côté, hors service.")
			monde.actions.blesser_joueur(j, 25.0, null, {})


@rpc("authority", "call_local", "reliable")
func _echouer(id: int, p: Vector3) -> void:
	var v = monde.entites.liste.get(id)
	if v is Vehicule:
		if monde.local and monde.local.vehicule == v:
			monde.preparer(p)
		v.position = p
		v.rotation = Vector3(0, v.rotation.y, 0)
		v.velocity = Vector3.ZERO
		v.recevoir_conduite(p, v.quaternion, PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0]))


func decolle(v: Vehicule) -> void:
	if v.pilote():
		monde.actions.evenement(v.pilote(), "voler", v.type, 1)


@rpc("any_peer", "call_local", "reliable")
func klaxonner() -> void:
	var v := _celui_de_l_expediteur()
	if v and v.def["genre"] != "deux_roues" or v and v.type != "velo":
		_son.rpc("klaxon", v.position)
		monde.bruit(v.position, 75.0)
	elif v:
		_son.rpc("sonnette", v.position)
		monde.bruit(v.position, 18.0)


@rpc("any_peer", "call_local", "reliable")
func allumer() -> void:
	var v := _celui_de_l_expediteur()
	if v and v.def.has("phares"):
		v.phares = not v.phares
		synchro(v)


func _celui_de_l_expediteur() -> Vehicule:
	if not multiplayer.is_server():
		return null
	var j := monde.entites.joueur_de(Reseau.expediteur())
	return j.vehicule if j and j.siege == 0 else null


@rpc("authority", "call_local", "unreliable")
func _son(nom: String, p: Vector3) -> void:
	Sons.jouer(nom, p, 90.0)


# ============================================================ Monter et descendre

func monter(j: Joueur, v: Vehicule) -> void:
	if j.vehicule or j.en_cage or v.distance(j.global_position) > PORTEE + 0.8:
		return
	if j.porte != 0 and not v.ferme():
		monde.actions.prevenir(j, "Il faut une voiture fermée pour emmener %s." % monde.entites.liste[j.porte].nom)
		return
	var place := v.occupants.find(0)
	if place < 0:
		monde.actions.prevenir(j, "Il n'y a plus de place.")
		return
	v.occupants[place] = j.eid
	if place == 0:
		v.proprio = j.ident
		monde.actions.evenement(j, "conduire", v.type, 1)
		if v.pv <= 0.0:
			monde.actions.prevenir(j, "%s ne démarre pas : il faut une trousse à outils." % v.nom)
		elif v.def["reservoir"] > 0.0 and v.carburant <= 0.0:
			monde.actions.prevenir(j, "Réservoir vide. Verse un jerrican d'essence : les épaves en cachent souvent.")
	if j.construction:
		j.construction.arreter()
	_places.rpc(v.eid, v.occupants, {})
	synchro(v)


func descendre(j: Joueur) -> void:
	var v := j.vehicule
	if v == null:
		return
	if v.en_air and v.position.y - monde.gen.hauteur(v.position.x, v.position.z) > 2.5:
		monde.actions.prevenir(j, "Pose-toi d'abord !")
	elif absf(v.vitesse) > 6.0:
		monde.actions.prevenir(j, "Ralentis avant de descendre.")
	else:
		liberer(j)


## Fait sortir un joueur, quoi qu'il arrive : descente, mort, départ, téléportation.
func liberer(j: Joueur) -> void:
	var v := j.vehicule
	if v == null:
		return
	var p := sortie(v, j.siege)
	v.occupants[j.siege] = 0
	_places.rpc(v.eid, v.occupants, {j.eid: p})
	synchro(v)
	# Les compagnons qui n'ont pas pu suivre le rejoignent
	for e: Entite in monde.entites.liste.values():
		if (e is Animal or e is Blob) and e.maitre == j.ident and e.ordre == "suivre" and not e.mort and e.global_position.distance_to(p) > 30.0 and e.get("porteur") in [0, null]:
			if e is Animal and e.soin != "":
				continue
			var q := p + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 2.5
			q.y = maxf(monde.gen.hauteur(q.x, q.z), p.y) + 0.3
			e.placer(q)
			e.velocity = Vector3.ZERO
			e.set_physics_process(true)


@rpc("authority", "call_local", "reliable")
func _places(id: int, occupants: Array, sorties: Dictionary) -> void:
	var v = monde.entites.liste.get(id)
	if not v is Vehicule:
		return
	v.occupants.assign(occupants)
	v.reveiller()
	for eid: int in sorties:
		var j = monde.entites.liste.get(eid)
		if j is Joueur:
			j.quitter_vehicule(sorties[eid])
	for i in occupants.size():
		var j = monde.entites.liste.get(occupants[i])
		if j is Joueur and j.vehicule != v:
			j.prendre_place(v, i)
	Sons.jouer("portiere" if v.ferme() else "enfourcher", v.position)


## Un endroit libre à côté du véhicule : d'abord de son côté, puis tout autour.
func sortie(v: Vehicule, place := 0) -> Vector3:
	var demi: Vector3 = v.def["boite"] / 2.0
	var cote := 1.0 if place % 2 == 0 else -1.0
	var l := demi.x + 0.6
	var z0: float = v.def.get("boite_z", 0.0)
	var forme := CapsuleShape3D.new()
	forme.radius = 0.32
	forme.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.collision_mask = 1 | 2 | Vehicule.COUCHE
	var a_plat := Basis(Vector3.UP, v.rotation.y)
	for d: Vector3 in [Vector3(l * cote, 0, z0 + 0.2), Vector3(-l * cote, 0, z0 + 0.2), Vector3(l * cote, 0, z0 - demi.z), Vector3(-l * cote, 0, z0 - demi.z), Vector3(0, 0, z0 - demi.z - 0.7), Vector3(0, 0, z0 + demi.z + 0.7)]:
		var p := v.position + a_plat * d
		var sol := monde.gen.hauteur(p.x, p.z)
		var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 3.0, 1 | 2)
		var touche := v.get_world_3d().direct_space_state.intersect_ray(r)
		p.y = maxf(touche["position"].y, sol) if not touche.is_empty() else sol
		q.transform = Transform3D(Basis(), p + Vector3.UP * 1.05)
		if v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return p + Vector3.UP * 0.12
	var h := v.position + Vector3.UP * v.taille          # coincé de partout : sur le toit
	h.y = maxf(h.y, monde.gen.hauteur(h.x, h.z)) if not v.en_air else monde.gen.hauteur(h.x, h.z) + 0.2
	return h


## Position à enregistrer pour un joueur : jamais en plein ciel.
func position_sure(j: Joueur) -> Vector3:
	return sortie(j.vehicule, j.siege) if j.vehicule else monde.arenes.position_sure(j)


# ============================================================ Essence, état, réparation

func synchro(v: Vehicule) -> void:
	_infos.rpc(v.eid, v.infos())


@rpc("authority", "call_remote", "reliable")
func _infos(id: int, d: Dictionary) -> void:
	var v = monde.entites.liste.get(id)
	if v is Vehicule:
		v.recevoir_infos(d)


func _consommer(v: Vehicule, dt: float) -> void:
	if v.occupants[0] == 0:
		if v.phares and not v.occupe():
			v.phares = false          # la batterie n'est pas éternelle
			synchro(v)
		return
	if v.def["bruit"] > 0.0 and v.marche():
		monde.bruit(v.position, v.def["bruit"] * (0.45 + 0.55 * v.gaz))
	if v.type == "velo" and v.pilote() and absf(v.vitesse) > 3.0:
		monde.actions.gagner(v.pilote(), "endurance", dt * 0.4)
	if v.def["reservoir"] <= 0.0 or not v.marche():
		return
	v.carburant = maxf(v.carburant - absf(v.vitesse) * dt / 1000.0 * v.def["conso"] - v.def.get("conso_h", 0.05) * dt / 60.0, 0.0)
	if v.carburant <= 0.0:
		monde.actions.prevenir(v.pilote(), "Panne sèche !" + (" Garde ton calme et vise un endroit plat." if v.en_air else ""))
	synchro(v)


## Ce que l'objet tenu permet de faire sur ce véhicule.
func soin(v: Vehicule, objet: String) -> Dictionary:
	if objet == "essence" and v.def["reservoir"] > 0.0 and v.carburant < v.def["reservoir"] - 0.5:
		return {"genre": "plein", "id": v.eid, "texte": "Verser l'essence (%d / %d L)" % [roundi(v.carburant), v.def["reservoir"]], "maintenir": 1.6}
	if objet == "trousse_outils" and v.pv < v.pv_max - 1.0:
		return {"genre": "reparer", "id": v.eid, "texte": "Réparer (état %d %%)" % roundi(v.pv / v.pv_max * 100.0), "maintenir": 3.0}
	return {}


func remplir(j: Joueur, v: Vehicule) -> void:
	if j.objet_main != "essence" or soin(v, "essence").is_empty() or v.distance(j.global_position) > PORTEE + 0.8:
		return
	Inventaire.retirer(j.fiche["inv"], "essence", 1)
	v.carburant = minf(v.carburant + DB.LITRES_JERRICAN, v.def["reservoir"])
	monde.entites.montrer_action(j, "utiliser")
	_son.rpc("essence", v.position)
	monde.actions.maj_main(j)
	monde.actions.salir(j)
	synchro(v)


func reparer(j: Joueur, v: Vehicule) -> void:
	if j.objet_main != "trousse_outils" or soin(v, "trousse_outils").is_empty() or v.distance(j.global_position) > PORTEE + 0.8:
		return
	Inventaire.retirer(j.fiche["inv"], "trousse_outils", 1)
	v.pv = minf(v.pv + v.pv_max * REPARATION, v.pv_max)
	monde.entites.montrer_action(j, "utiliser")
	monde.actions.gagner(j, "artisanat", 8.0)
	_son.rpc("reparer", v.position)
	monde.actions.maj_main(j)
	monde.actions.salir(j)
	synchro(v)


## Coup reçu d'une créature. Faux si la carrosserie ne protège plus.
func frapper(v: Vehicule, degats: float, source: Entite) -> bool:
	if not v.ferme() or v.pv <= 0.0:
		return false
	_abimer(v, degats * 0.6)
	_fracas.rpc(v.eid, 3.0, v.position.lerp(source.global_position, 0.55) + Vector3.UP * 0.9, false)
	return true


func _abimer(v: Vehicule, n: float) -> void:
	var avant := v.pv
	v.pv = maxf(v.pv - n, 0.0)
	if v.pv <= 0.0 and avant > 0.0:
		_fracas.rpc(v.eid, 12.0, v.position + Vector3.UP * v.def["garde"], true)
		for o in v.occupants:
			var j = monde.entites.liste.get(o)
			if j is Joueur:
				monde.actions.prevenir(j, "%s est hors service. Une trousse à outils le remettra en marche." % v.nom)
	synchro(v)


## Choc contre le décor : le véhicule s'abîme, et ceux qui sont dedans aussi.
func subir_choc(v: Vehicule, force: float) -> void:
	_abimer(v, pow(maxf(force - 3.5, 0.0), 1.4) * (3.5 if v.vol else 2.6))
	_fracas.rpc(v.eid, force, v.to_global(Vector3(0, v.def["garde"] + 0.4, v.def["boite"].z / 2.0 * signf(v.vitesse + 0.01) + v.def.get("boite_z", 0.0))), false)
	monde.bruit(v.position, 20.0 + force * 3.0)
	var mal := (force - 9.0) * 1.7 if v.ferme() else (force - 5.0) * 2.4
	for o: int in v.occupants.duplicate():
		var j = monde.entites.liste.get(o)
		if not j is Joueur:
			continue
		# On passe par-dessus le guidon
		if v.def["genre"] == "deux_roues" and force > 9.0:
			liberer(j)
		if mal > 0.0:
			monde.actions.blesser_joueur(j, mal, null, {})


@rpc("authority", "call_local", "unreliable")
func _fracas(id: int, force: float, p: Vector3, panne: bool) -> void:
	var v = monde.entites.liste.get(id)
	Sons.jouer("choc_vehicule", p, 70.0)
	if monde.local and v is Vehicule and monde.local.vehicule == v:
		monde.local.secouer(clampf(force * 0.005, 0.01, 0.08))
	if monde.headless:
		return
	monde.effets.eclats(p, Color(1.0, 0.72, 0.30), clampi(int(force * 1.4), 3, 22), Vector3.UP, Vector3(0.03, 0.03, 0.10))
	if force > 8.0:
		monde.effets.eclats(p + Vector3.UP * 0.3, Color(0.75, 0.85, 0.88), 14, Vector3.UP, Vector3(0.05, 0.05, 0.01))
		monde.effets.nuage(p, Color(0.35, 0.33, 0.30, 0.5), 8, 0.9, Vector3.UP, 1.4, 1.2)
	if panne:
		monde.effets.nuage(p, Color(0.06, 0.06, 0.06, 0.7), 16, 1.6, Vector3.UP, 2.2, 2.6)


# ============================================================ Renverser

func _renverser(v: Vehicule) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var allure := absf(v.vitesse)
	var sens := v.global_basis.z * signf(v.vitesse)
	for e: Entite in monde.entites.liste.values():
		if e.mort or e.porteur != 0 or not (e is Zombie or e is Soldat or e is Citoyen or e is Blob or (e is Animal and e.sauvage()) or (e is Joueur and e.vehicule == null and v.pilote() and monde.adversaires(v.pilote().ident, e.ident))):
			continue
		var ecart := e.global_position - v.position
		if absf(ecart.y) > 2.2 or absf(ecart.x) > 8.0 or absf(ecart.z) > 8.0 or sens.dot(ecart) < 0.0 or _heurtes.get(e.eid, 0.0) > t or v.distance(e.global_position) > 0.55:
			continue
		_heurtes[e.eid] = t + 0.6
		var masse: float = v.def["masse"]
		e.blesser(pow(allure, 1.5) * masse, v.pilote() if v.pilote() else v)
		e.recul = sens * minf(allure * 0.7, 9.0) * minf(masse, 1.0)
		_fracas.rpc(v.eid, 2.0 + allure * 0.3, e.global_position + Vector3.UP * 0.8, false)
		var lourd := 1.0 if e.taille < 2.2 else 2.2
		_ralentir(v, clampf(1.0 - 0.13 * lourd / maxf(masse, 0.3), 0.35, 0.95))
		if allure > 5.0:
			_abimer(v, allure * 0.35 * lourd)
	if _heurtes.size() > 200:
		_heurtes.clear()


func _ralentir(v: Vehicule, f: float) -> void:
	var j := v.pilote()
	if j == null or j.local:
		v.vitesse *= f
	else:
		_ralenti.rpc_id(j.pair, v.eid, f)


@rpc("authority", "call_remote", "reliable")
func _ralenti(id: int, f: float) -> void:
	var v = monde.entites.liste.get(id)
	if v is Vehicule:
		v.vitesse *= f


# ============================================================ Épaves à fouiller

func est_epave(modele: String) -> bool:
	return EPAVES.any(func(m: String): return modele.begins_with(m))


func _ranger() -> void:
	_grille.clear()
	for i in monde.gen.decors.size():
		if est_epave(monde.gen.decors[i]["modele"]):
			var p: Vector3 = monde.gen.decors[i]["pos"]
			var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
			if not _grille.has(c):
				_grille[c] = []
			_grille[c].append(i)


## Épave à portée devant soi, ou -1.
func epave_proche(p: Vector3, dir: Vector3) -> int:
	if _grille.is_empty():
		_ranger()
	var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	for z in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			for i: int in _grille.get(Vector2i(x, z), []):
				var q: Vector3 = monde.gen.decors[i]["pos"]
				# La carrosserie fait environ 4,5 m sur 2 : on mesure à ses flancs
				var ici := (p - q).rotated(Vector3.UP, -monde.gen.decors[i]["rot"])
				var d := Vector2(maxf(absf(ici.x) - 1.0, 0.0), maxf(absf(ici.z) - 2.2, 0.0)).length()
				var v := Vector3(q.x - p.x, 0, q.z - p.z)
				if d < 1.5 and absf(ici.y) < 2.5 and dir.angle_to(v) < 1.3:
					return i
	return -1


func vide(i: int) -> bool:
	return epaves.has(i) and monde.temps_jeu < epaves[i] + Monde.RETOUR_LOOT


func fouiller(j: Joueur, i: int) -> void:
	if i < 0 or i >= monde.gen.decors.size() or not est_epave(monde.gen.decors[i]["modele"]) or vide(i) or monde.gen.decors[i]["pos"].distance_to(j.global_position) > 6.5:
		return
	_fouillee.rpc(i, monde.temps_jeu)
	monde.entites.montrer_action(j, "ramasser")
	_son.rpc("siphon", j.global_position)
	monde.bruit(j.global_position, 14.0)
	var n: int = [0, 1, 1, 1, 2][randi() % 5]
	if j.fiche["quete"] < DB.QUETES.size() and DB.QUETES[j.fiche["quete"]]["evt"] == "siphonner":
		n = maxi(n, 1)
	if n > 0:
		monde.actions.donner(j, "essence", n)
	monde.actions.donner(j, "ferraille", randi_range(1, 3))
	if randf() < 0.14:
		monde.actions.donner(j, "trousse_outils", 1)
	if randf() < 0.6:
		monde.actions.donner(j, "pieces_moteur", 1)
	# Dans l'habitacle et le coffre : selon le véhicule et la région
	var p: Vector3 = monde.gen.decors[i]["pos"]
	var lots := Butin.tirer(Butin.epave(monde.gen.decors[i]["modele"]), monde.gen.milieu_en(p.x, p.z))
	for l: Array in lots:
		monde.actions.donner(j, l[0], l[1])
	var suite := "" if lots.is_empty() else " Et dans la voiture : %s." % ", ".join(lots.map(func(l): return DB.nom_objet(l[0]).to_lower()))
	monde.actions.prevenir(j, ("Il restait de l'essence au fond du réservoir." if n > 0 else "Réservoir sec.") + suite)
	monde.actions.evenement(j, "siphonner", "", 1)


@rpc("authority", "call_local", "reliable")
func _fouillee(i: int, instant: float) -> void:
	epaves[i] = instant


# ============================================================ Atelier : la construction « garage »

const RAYON_ATELIER := 19.0      # jusqu'où un véhicule posé près du garage peut y être soigné


## Les véhicules dont ce garage peut s'occuper, les plus proches d'abord.
func a_l_atelier(sid: int) -> Array:
	var c: Vector3 = monde.structures.pieces[sid]["t"].origin
	var r := vehicules().filter(func(v): return v.global_position.distance_to(c) < RAYON_ATELIER and not v.en_air and absf(v.vitesse) < 1.0)
	r.sort_custom(func(a, b): return a.global_position.distance_squared_to(c) < b.global_position.distance_squared_to(c))
	return r


## Réparer coûte au plus un tiers des matériaux du véhicule neuf. Vide s'il n'y a rien à faire.
static func cout_reparation(v: Vehicule) -> Dictionary:
	var manque := 1.0 - v.pv / v.pv_max
	if manque < 0.01:
		return {}
	var neuf: Dictionary = DB.COUT_VEHICULES[v.type]
	var r := {"ferraille": ceili(neuf["ferraille"] * manque * 0.33)}
	if manque > 0.3:
		r["lingot_fer"] = ceili(neuf["lingot_fer"] * manque * 0.25)
	if v.pv <= 0.0 and neuf.has("pieces_moteur"):
		r["pieces_moteur"] = 1
	return r


## Le joueur qui demande, s'il est bien à son garage et vivant.
func _client(sid: int) -> Joueur:
	var j := monde.actions._joueur()
	if j == null or j.mort or not monde.actions._structure_proche(sid, j.global_position) or monde.structures.pieces[sid]["type"] != "garage":
		return null
	return j


func _regler(j: Joueur, cout: Dictionary) -> bool:
	monde.actions._maj_base(j)
	if not Actions.payable(j.fiche, cout):
		monde.actions.prevenir(j, "Il manque des ressources.")
		return false
	monde.actions._payer(j, cout)
	monde.actions.maj_main(j)
	return true


@rpc("any_peer", "call_local", "reliable")
func reparer_au_garage(sid: int, id: int) -> void:
	var j := _client(sid)
	var v := monde.entites.liste.get(id) as Vehicule
	if j == null or v == null or not v in a_l_atelier(sid) or cout_reparation(v).is_empty() or not _regler(j, cout_reparation(v)):
		return
	v.pv = v.pv_max
	monde.entites.montrer_action(j, "utiliser")
	monde.actions.gagner(j, "artisanat", 8.0)
	_son.rpc("reparer", v.position)
	monde.actions.salir(j)
	synchro(v)


@rpc("any_peer", "call_local", "reliable")
func peindre(sid: int, id: int, teinte: int) -> void:
	var j := _client(sid)
	var v := monde.entites.liste.get(id) as Vehicule
	if j == null or v == null or not v in a_l_atelier(sid) or teinte < 0 or teinte >= DB.PEINTURES.size():
		return
	monde.entites.montrer_action(j, "utiliser")
	_repeint.rpc(id, DB.PEINTURES[teinte][1])


@rpc("authority", "call_local", "reliable")
func _repeint(id: int, c: Color) -> void:
	var v := monde.entites.liste.get(id) as Vehicule
	if v:
		v.repeindre(c)
		monde.effets.eclats(v.position + Vector3.UP * (v.def["garde"] + 0.5), c, 18)


@rpc("any_peer", "call_local", "reliable")
func construire_vehicule(sid: int, type: String) -> void:
	var j := _client(sid)
	if j == null or not DB.COUT_VEHICULES.has(type):
		return
	var place := place_libre(sid, type)
	if place == Vector3.INF:
		monde.actions.prevenir(j, "Pas de place. Dégage le terrain devant le garage." if DB.VEHICULES[type]["genre"] in ["avion", "helico"] else "Pas de place. Sors un véhicule du garage.")
		return
	if not _regler(j, DB.COUT_VEHICULES[type]):
		return
	creer(type, place + Vector3.UP * 0.05, monde.structures.pieces[sid]["t"].basis.get_euler().y, {"proprio": j.ident, "salete": 0.04})
	monde.entites.montrer_action(j, "utiliser")
	monde.actions.gagner(j, "artisanat", 20.0)
	monde.actions.evenement(j, "construire_vehicule", type, 1)
	_son.rpc("reparer", place)
	monde.actions.prevenir(j, "%s : c'est prêt.%s" % [DB.VEHICULES[type]["nom"], " Le réservoir est vide." if DB.VEHICULES[type]["reservoir"] > 0.0 else ""])
	monde.actions.salir(j)


## Où sortir un véhicule neuf : sous le toit d'abord, sinon devant.
func place_libre(sid: int, type: String) -> Vector3:
	var t: Transform3D = monde.structures.pieces[sid]["t"]
	var def: Dictionary = DB.VEHICULES[type]
	var vol: bool = def["genre"] in ["avion", "helico"]
	var dim: Vector3 = def["boite"] + Vector3(0.3, 0, 0.3)
	var z0: float = def.get("boite_z", 0.0)
	if vol:                          # ailes, queue et rotor compris
		dim = Vector3(11.2, 2.4, 10.4)
		z0 = 0.8
	var essais: Array[Vector3] = []
	if not vol:
		for x: float in ([-2.5, 0.2] if dim.x > 1.0 else [-3.2, -1.9, -0.6, 0.7]):
			essais.append(Vector3(x, 0, -0.4))
	var devant := Structures.GARAGE_Z + 3.0 + dim.z / 2.0
	for z: float in [devant, devant + 5.0]:
		for x: float in [0.0, -4.0, 4.0, -8.0, 8.0]:
			essais.append(Vector3(x, 0, z - z0))
	var forme := BoxShape3D.new()
	forme.size = dim
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.collision_mask = 1 | 2 | 4 | 8 | Vehicule.COUCHE
	for e in essais:
		var p := t * e
		var dehors := e.z > 1.0
		if dehors:
			var bas := INF
			var haut := -INF
			for x: float in [-0.5, 0.0, 0.5]:
				for z: float in [-0.5, 0.0, 0.5]:
					var c := t * (e + Vector3(x * dim.x, 0, z0 + z * dim.z))
					var h := monde.gen.hauteur(c.x, c.z)
					bas = minf(bas, h)
					haut = maxf(haut, h)
			p.y = monde.gen.hauteur(p.x, p.z)
			if bas < 0.2 or haut - bas > (1.6 if vol else 1.2):
				continue
			q.transform = Transform3D(t.basis, Vector3(p.x, haut + 0.25 + dim.y / 2.0, p.z) + t.basis.z * z0)
		else:
			q.transform = Transform3D(t.basis, p + Vector3.UP * (def["garde"] + dim.y / 2.0) + t.basis.z * z0)
		if monde.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return p
	return Vector3.INF


# ============================================================ Premiers véhicules du monde

func creer(type: String, p: Vector3, rot: float, etat := {}) -> Vehicule:
	var d := {"type": type, "couleur": randi() % 8, "pv": DB.VEHICULES[type]["pv"], "carburant": 0.0, "salete": randf_range(0.12, 0.45)}
	d.merge(etat, true)
	return monde.entites.creer("vehicule", d, p, rot) as Vehicule


## Véhicule posé dans l'éditeur : « bon », « use » ou « panne » (à remplir et à réparer).
static func etat_pose(type: String, etat: String) -> Dictionary:
	var c: Array = {"bon": [1.0, 0.9], "use": [0.55, 0.3], "panne": [0.0, 0.0]}.get(etat, [1.0, 0.9])
	return {"pv": DB.VEHICULES[type]["pv"] * c[0], "carburant": DB.VEHICULES[type]["reservoir"] * c[1]}


func _etat(a: RandomNumberGenerator, type: String, pv: Vector2, essence: Vector2) -> Dictionary:
	var def: Dictionary = DB.VEHICULES[type]
	return {"couleur": a.randi() % 8, "pv": def["pv"] * a.randf_range(pv.x, pv.y), "carburant": def["reservoir"] * a.randf_range(essence.x, essence.y)}


func peupler() -> void:
	var a := RandomNumberGenerator.new()
	a.seed = hash([monde.gen.graine, "garage"])
	var village: Vector3 = monde.lieu("village")["pos"]
	for d in monde.gen.vehicules_poses:        # d'abord ceux de l'éditeur : les autres se garent ailleurs
		if DB.VEHICULES.has(d["type"]):
			creer(d["type"], d["pos"] + Vector3.UP * 0.05, d["rot"], etat_pose(d["type"], d["etat"]))
	_garer(a, "velo", village, 9.0, 24.0, Vector2(0.8, 1.0), Vector2.ZERO)
	_garer(a, "scooter", village, 30.0, 62.0, Vector2(0.35, 0.5), Vector2(0.35, 0.5))
	if not monde.grand:
		for l: Dictionary in monde.gen.lieux.filter(func(l): return l["type"] == "ruine"):
			_garer(a, ["voiture", "velo", "moto", "pickup"][a.randi() % 4], l["pos"], 5.0, 34.0, Vector2(0.2, 0.7), Vector2(0.0, 0.3))
		if monde.ville:
			_garer(a, "voiture", monde.ville.plan.centre, 95.0, 150.0, Vector2(0.5, 0.8), Vector2(0.1, 0.3))
		_garer(a, "helico", village, 60.0, 420.0, Vector2(0.6, 0.8), Vector2(0.2, 0.3))
		_garer(a, "avion", village, 90.0, 460.0, Vector2(0.6, 0.8), Vector2(0.2, 0.3))
		return
	var hameaux := monde.gen.lieux.filter(func(l): return l["type"] == "ruine")
	hameaux.sort_custom(func(x, y): return x["pos"].distance_to(village) < y["pos"].distance_to(village))
	for i in hameaux.size():
		if i == 0:      # la première voiture, à retaper
			_garer(a, "voiture", hameaux[i]["pos"], 4.0, 42.0, Vector2(0.3, 0.4), Vector2(0.12, 0.2))
		elif a.randf() < 0.55:
			_garer(a, ["voiture", "voiture", "pickup", "moto", "scooter", "velo"][a.randi() % 6], hameaux[i]["pos"], 4.0, 42.0, Vector2(0.2, 0.9), Vector2(0.0, 0.35))
	for p: PlanVille in monde.gen.villes:
		var r: float = PlanVille.RAYON if p.modele != "village" else PlanVille.RAYON_VILLAGE
		_garer(a, ["voiture", "pickup", "moto", "scooter"][a.randi() % 4], p.centre, r + 6.0, r + 45.0, Vector2(0.5, 1.0), Vector2(0.1, 0.4))
	var morte := monde.lieu_par_id("valmorte")
	if not morte.is_empty():
		for t: String in ["voiture", "moto", "pickup", "voiture"]:
			_garer(a, t, morte["pos"], 25.0, 165.0, Vector2(0.2, 0.6), Vector2(0.0, 0.3))
	var pistes := monde.gen.lieux.filter(func(l): return l["type"] == "aerodrome")
	for l: Dictionary in pistes:
		var b := Basis(Vector3.UP, l["axe"])
		for t: Array in [["avion", Vector3(19, 0, -42), 0.5], ["helico", Vector3(23, 0, 34), -0.4]]:
			var p: Vector3 = l["pos"] + b * t[1]
			p.y = monde.gen.hauteur(p.x, p.z)
			creer(t[0], p, l["axe"] + t[2], _etat(a, t[0], Vector2(0.55, 0.85), Vector2(0.15, 0.3)))
	if pistes.is_empty():       # partie commencée avant les aérodromes
		_garer(a, "avion", village, 90.0, 900.0, Vector2(0.6, 0.8), Vector2(0.2, 0.3), true)
		_garer(a, "helico", village, 90.0, 900.0, Vector2(0.6, 0.8), Vector2(0.2, 0.3))
	if not morte.is_empty():
		_garer(a, "helico", morte["pos"], 190.0, 300.0, Vector2(0.4, 0.6), Vector2(0.1, 0.2))


## Pose un véhicule sur un terrain plat et dégagé, au bord de la route si possible.
func _garer(a: RandomNumberGenerator, type: String, c: Vector3, rmin: float, rmax: float, pv: Vector2, essence: Vector2, route := false) -> void:
	var def: Dictionary = DB.VEHICULES[type]
	var place: float = 6.5 if def["genre"] in ["avion", "helico"] else def["boite"].z / 2.0 + 0.7
	var autour := _obstacles(c, rmax + 16.0)
	var mieux := Vector3.INF
	var note_min := INF
	for essai in 90:
		var angle := a.randf() * TAU
		var p := c + Vector3(cos(angle), 0, sin(angle)) * sqrt(lerpf(rmin * rmin, rmax * rmax, a.randf()))
		if absf(p.x) > monde.gen.demi - 60.0 or absf(p.z) > monde.gen.demi - 60.0:
			continue
		p.y = monde.gen.hauteur(p.x, p.z)
		var n := monde.gen.normale(p.x, p.z)
		if p.y < 0.9 or n.y < 0.93 or not _degage(p, place, autour):
			continue
		var bord := monde.gen.route_en(p.x, p.z)
		var note := (1.0 - n.y) * 40.0 + (1.0 - bord) * (30.0 if route else 1.0) + p.distance_to(c) / rmax * 0.6
		if note < note_min:
			note_min = note
			mieux = p
	if mieux != Vector3.INF:
		creer(type, mieux, _le_long(mieux, a), _etat(a, type, pv, essence))


## Direction de la route la plus proche, sinon au hasard.
func _le_long(p: Vector3, a: RandomNumberGenerator) -> float:
	var mieux := 20.0
	var rot := a.randf() * TAU
	for r in monde.gen.routes:
		for i in range(1, r.size(), 3):
			var d := Vector2(r[i].x - p.x, r[i].z - p.z).length()
			if d < mieux:
				mieux = d
				rot = atan2(r[i].x - r[i - 1].x, r[i].z - r[i - 1].z) + a.randf_range(-0.12, 0.12)
	return rot


## Tout ce qui gêne autour d'un lieu : [position, rayon].
func _obstacles(c: Vector3, rayon: float) -> Array:
	var r := []
	for b in monde.gen.batiments:
		r.append([b["pos"], 1.5 + Vector2(b["t"]["l"], b["t"]["p"]).length() / 2.0])
	if monde.grand:
		for t in monde.gen.tours:
			r.append([t["pos"], 13.0])
	for d in monde.gen.decors:
		r.append([d["pos"], 7.0 if d["modele"].begins_with("maisons/") or d["modele"].begins_with("#") else 2.6])
	for k in monde.gen.caisses:
		r.append([k["pos"], 1.0])
	for k in monde.gen.cages:
		r.append([k, 4.0])
	for g in monde.gen.grottes:
		r.append([g["pos"], PlanGrotte.RAYON])
	for v in monde.gen.villes:
		r.append([v.centre, (PlanVille.RAYON_VILLAGE if v.modele == "village" else PlanVille.RAYON) - 4.0])
	for s in monde.structures.pieces.values():
		r.append([s["t"].origin, 4.0])
	for v: Vehicule in vehicules():
		r.append([v.position, 5.0])
	return r.filter(func(o): return Vector2(o[0].x - c.x, o[0].z - c.z).length() < rayon + o[1])


func _degage(p: Vector3, r: float, obstacles: Array) -> bool:
	for o: Array in obstacles:
		if Vector2(o[0].x - p.x, o[0].z - p.z).length() < r + o[1]:
			return false
	for i in monde.nature.autour(p, r + 1.0):
		if DB.NATURE[monde.gen.nat_type[i]]["outil"] != "main":
			return false
	return true


# ============================================================ Sauvegarde et invités

func exporter() -> Dictionary:
	var l := []
	for v: Vehicule in vehicules():
		var d := v.exporter()
		if v.en_air:            # en vol au moment de la sauvegarde : on le retrouve posé dessous
			d["pos"].y = monde.gen.hauteur(d["pos"].x, d["pos"].z)
			d["tangage"] = 0.0
		l.append(d)
	return {"vehicules": l, "epaves": epaves}


func importer(d: Dictionary) -> void:
	epaves = d.get("epaves", {})
	for v: Dictionary in d["vehicules"]:
		if DB.VEHICULES.has(v["type"]):
			monde.entites.creer("vehicule", v, v["pos"] + Vector3.UP * 0.05, v["rot"])


## Un invité vient d'arriver : ceux qui roulent déjà sont à leur place.
func installer(e: Dictionary) -> void:
	monde.temps_jeu = e["temps"]
	epaves = e["epaves"]
	for id: int in e["places"]:
		_places(id, e["places"][id], {})


func pour_invite() -> Dictionary:
	var places := {}
	for v: Vehicule in vehicules():
		if v.occupe():
			places[v.eid] = v.occupants
	return {"epaves": epaves, "places": places, "temps": monde.temps_jeu}
