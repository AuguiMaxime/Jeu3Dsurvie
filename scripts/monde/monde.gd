class_name Monde
extends Node3D
## Racine de la partie : génération, arrivée des joueurs, apparitions, sauvegarde.

const DOSSIER := "user://mondes/"
const GROUPES_BLOBS := 8
# Les appels réseau visent ces noeuds : ils existent dès le départ, même si la carte n'a pas toutes ces villes
const VILLES := ["hauteroche", "blanchecombe", "ocreval", "noiretang"]

var gen := Generateur.new()
var terrain: Terrain
var nature: Nature
var structures: Structures
var entites: Entites
var actions: Actions
var effets: Effets
var commerce: Commerce
var elevage: Elevage
var factions: Factions
var ciel: Ciel
var interface: Interface
var villes := {}                 # id -> Ville, dans l'ordre de gen.villes
var ville: Ville                 # Hauteroche

var local: Joueur
var charge := false
var headless := DisplayServer.get_name() == "headless"
var fiches := {}                 # identifiant -> fiche, pour les joueurs absents aussi
var cages_fermees: Array[bool] = []
var _portes: Array[Node3D] = []
var _t_cage: Array[float] = []
var _contenus := {}              # caisses déjà ouvertes : i -> {jour, cases}
var _camp := {}                  # résidents vivants du camp : type -> nombre
var _jour_camp := 0
var _nuit_raid := 0
var _t := 0.0
var _t_sauve := 0.0
var _t_demande := 0.0
var _genere := false


func _ready() -> void:
	# Mêmes noms partout : les appels réseau visent ces chemins.
	effets = _enfant(Effets.new(), "Effets")
	ciel = _enfant(Ciel.new(), "Ciel")
	terrain = _enfant(Terrain.new(), "Terrain")
	structures = _enfant(Structures.new(), "Structures")
	for id: String in VILLES:
		_enfant(Ville.new(), "Ville_" + id)
	nature = _enfant(Nature.new(), "Nature")
	entites = _enfant(Entites.new(), "Entites")
	actions = _enfant(Actions.new(), "Actions")
	commerce = _enfant(Commerce.new(), "Commerce")
	elevage = _enfant(Elevage.new(), "Elevage")
	factions = _enfant(Factions.new(), "Factions")
	interface = _enfant(Interface.new(), "Interface")
	get_tree().auto_accept_quit = false
	multiplayer.peer_disconnected.connect(_depart)
	if multiplayer.is_server():
		_demarrer_hote()


func _enfant(n: Node, nom: String) -> Variant:
	n.name = nom
	if not n is Ciel:
		n.set("monde", self)
	add_child(n)
	return n


func _exit_tree() -> void:
	get_tree().auto_accept_quit = true


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		enregistrer()
		get_tree().quit()


func quitter() -> void:
	enregistrer()
	Reseau.retour_menu()


func jeu_actif() -> bool:
	return charge and not interface.occupe()


# ============================================================ Démarrage

func _demarrer_hote() -> void:
	var s := _lire(Reseau.sauvegarde)
	var g: int = s.get("graine", Reseau.graine)
	gen.eviter = s["eviter"] if s.has("eviter") else _bases_existantes(s)
	await _construire(g)
	charge = true
	if s.is_empty():
		_peupler()
	else:
		_restaurer(s)
	# Avant les autres villes, la sauvegarde ne connaissait que Hauteroche
	var etats: Dictionary = s.get("villes", {"hauteroche": s["ville"]} if s.has("ville") else {})
	for id: String in villes:
		villes[id].demarrer(etats.get(id, {}))
	_declarer_soigneurs()
	_accueillir(1, Reglages.identifiant, Reglages.pseudo, Reglages.apparence)
	interface.chargement(-1.0)


## Une partie commencée avant l'arrivée de la ville : elle se pose loin de ce que les joueurs ont bâti.
func _bases_existantes(s: Dictionary) -> Array:
	var r := []
	var points := s.get("structures", []).map(func(p): return p["t"].origin) as Array
	for f in s.get("fiches", {}).values():
		if f["pos"] is Vector3:
			points.append(f["pos"])
	for o: Vector3 in points:
		if not r.any(func(q: Vector3): return q.distance_to(o) < 12.0):
			r.append(o)
	return r


func _construire(g: int) -> void:
	interface.chargement(0.05, "Création de l'île...")
	await get_tree().process_frame
	await get_tree().process_frame
	var fil := Thread.new()
	fil.start(gen.generer.bind(g))
	while fil.is_alive():
		await get_tree().process_frame
	fil.wait_to_finish()
	await terrain.construire(gen, func(v: float): interface.chargement(0.3 + v * 0.4, "Sculpture du relief..."))
	interface.chargement(0.75, "Plantation des forêts...")
	await get_tree().process_frame
	await get_tree().process_frame
	nature.construire(self)
	interface.chargement(0.9, "Traces du monde d'avant...")
	await get_tree().process_frame
	_construire_decors()
	for i in gen.villes.size():
		var p := gen.villes[i]
		var v: Ville = get_node("Ville_" + p.id)
		v.plan = p
		villes[p.id] = v
		await v.construire(func(x: float): interface.chargement(0.91 + (i + x) / gen.villes.size() * 0.05, "Construction de %s..." % p.nom))
	ville = villes.get("hauteroche")
	interface.chargement(0.96, "Réveil des créatures...")
	await effets.prechauffer()
	_genere = true


func _construire_decors() -> void:
	for d in gen.decors:
		var corps := StaticBody3D.new()
		corps.collision_layer = 1
		corps.collision_mask = 0
		add_child(corps)
		corps.position = d["pos"]
		corps.rotation.y = d["rot"]
		if d["modele"].begins_with("#"):
			Structures._habiller(corps, d["modele"])
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.maille(d["modele"])
		mi.scale = Vector3.ONE * d["ech"]
		if d["modele"].begins_with("maisons/") or d["modele"].begins_with("props/"):
			mi.material_overlay = _patine(d["modele"])
		corps.add_child(mi)
		if d["solide"]:
			var c := CollisionShape3D.new()
			c.shape = Modeles.forme(d["modele"])
			c.scale = Vector3.ONE * d["ech"]
			corps.add_child(c)
		if d["modele"] == "nature/campfire-stones":
			var f := Effets.flamme(1.3)
			f.position.y = 0.2
			corps.add_child(f)
	for c in gen.caisses:
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.maille("props/chest" if c["table"] == "chef" else ["ressources/containers-crate-medium-wood", "ressources/containers-crate-large"][int(c["table"] == "camp")])
		var b := mi.mesh.get_aabb()
		mi.scale = Vector3.ONE * 0.95 / maxf(b.size.x, b.size.z)
		mi.position = c["pos"]
		mi.rotation.y = c["rot"]
		add_child(mi)
	for p in gen.cages:
		var cage := StaticBody3D.new()
		cage.collision_layer = 1
		cage.collision_mask = 0
		add_child(cage)
		cage.position = p
		cage.rotation.y = -PI / 2
		Structures._habiller(cage, "cage")
		var porte := AnimatableBody3D.new()
		porte.sync_to_physics = false
		porte.collision_layer = 1
		porte.collision_mask = 0
		porte.position = Vector3(-0.72, 0, 1.4)
		Structures._habiller(porte, "cage_porte")
		cage.add_child(porte)
		_portes.append(porte)
		cages_fermees.append(false)
		_t_cage.append(0.0)
		porte.rotation.y = -1.9


## Voile sale posé sur les maisons et voitures pour l'ambiance abandonnée.
func _patine(_modele: String) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.15, 0.10, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	return m


## La ville qui contient ce point, ou null.
func ville_en(p: Vector3, marge := 0.0) -> Ville:
	for v: Ville in villes.values():
		if v.contient(p, marge):
			return v
	return null


func _par_ville(fonction: String) -> Dictionary:
	var r := {}
	for id: String in villes:
		r[id] = villes[id].call(fonction)
	return r


func lieu(type: String) -> Dictionary:
	for l in gen.lieux:
		if l["type"] == type:
			return l
	return {}


# ============================================================ Peuplement (hôte)

func _peupler() -> void:
	_camp = {"rodeur": 9, "coureur": 3, "brute": 1}
	_jour_camp = 1
	_peupler_camp()
	_habitants()
	_peupler_faune()
	_peupler_blobs()
	_ouvrir_marches()


func _peupler_faune() -> void:
	for t: String in DB.ANIMAUX:
		for i in DB.ANIMAUX[t]["nombre"]:
			_animal_sauvage(t)
	# Un chien errant rôde toujours près du village, pour la première rencontre
	var p := _point_autour(lieu("village")["pos"], 42.0, 56.0)
	if p != Vector3.INF:
		entites.creer("animal", {"type": "chien", "zone": p}, p, randf() * TAU)


## Un groupe tout près du village pour la première rencontre, un au camp, les autres au hasard.
func _peupler_blobs() -> void:
	_groupe_blobs(_point_autour(lieu("village")["pos"], 44.0, 58.0))
	var camp: Vector3 = lieu("camp")["pos"]
	_groupe_blobs(camp + Vector3(-3.2, 0.2, 5.0))
	for i in GROUPES_BLOBS - 2:
		_groupe_blobs(_point_autour(Vector3.ZERO, 40.0, 420.0))


func _groupe_blobs(p: Vector3) -> void:
	if p == Vector3.INF:
		return
	for i in randi_range(2, 4):
		var d := Blob.neuf()
		d["zone"] = p
		entites.creer("blob", d, p + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)), randf() * TAU)


func _ouvrir_marches() -> void:
	commerce.creer_marche("village", "Marché du Refuge des Cendres", Commerce.ETAL_VILLAGE, gen.enclos)


func _habitants() -> void:
	var c: Vector3 = lieu("village")["pos"]
	for h: Dictionary in Histoire.HABITANTS:
		var p := c + Vector3(h["pos"].x, 0, h["pos"].y)
		p.y = gen.hauteur(p.x, p.z)
		var d := {"nom": h["nom"], "role": h["role"], "modele": h["modele"]}
		if h.has("soigneur"):
			d["soigneur"] = h["soigneur"]
		if h.get("diplomate", false):
			d["diplomate"] = true
		if h.has("rayon"):
			d.merge({"rayon": h["rayon"], "marche": "village"})
		entites.creer("pnj", d, p, h["rot"])


## Ceux à qui confier un animal inconscient. Connus de tous les joueurs, pour l'invite à l'écran.
func _declarer_soigneurs() -> void:
	var c: Vector3 = lieu("village")["pos"]
	for h: Dictionary in Histoire.HABITANTS:
		if h.has("soigneur"):
			var p := c + Vector3(h["pos"].x, 0, h["pos"].y)
			p.y = gen.hauteur(p.x, p.z)
			elevage.ajouter_soigneur(h["soigneur"], h["nom"], p)
	for id: String in villes:
		elevage.ajouter_soigneur(id, "l'infirmerie", villes[id].devant_infirmerie())


func _peupler_camp() -> void:
	var c: Vector3 = lieu("camp")["pos"]
	for t: String in _camp:
		for i in _camp[t]:
			var p := c + Vector3(-3, 0, -3) if t == "brute" else c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4, 20)
			p.y = gen.hauteur(p.x, p.z) + 0.2
			entites.creer("zombie", {"type": t, "camp": c}, p, randf() * TAU)


func mort_resident(type: String) -> void:
	_camp[type] = maxi(_camp.get(type, 0) - 1, 0)


func _animal_sauvage(type: String) -> void:
	if type == "chien":            # les chiens errants restent près des maisons abandonnées
		var ruines := gen.lieux.filter(func(l): return l["type"] == "ruine")
		var r := _point_autour(ruines.pick_random()["pos"], 14.0, 34.0) if not ruines.is_empty() else Vector3.INF
		if r != Vector3.INF and not joueur_proche(r, 50.0):
			entites.creer("animal", {"type": type, "zone": r}, r, randf() * TAU)
		return
	for essai in 30:
		var p := Vector3(randf_range(-430, 430), 0, randf_range(-430, 430))
		p.y = gen.hauteur(p.x, p.z)
		if p.y < 1.8 or p.y > 34.0 or joueur_proche(p, 50.0) or not gen._libre(p.x, p.z, 45.0):
			continue
		entites.creer("animal", {"type": type, "zone": p}, p + Vector3.UP * 0.3, randf() * TAU)
		return


func joueur_proche(p: Vector3, rayon: float) -> bool:
	for j in entites.joueurs():
		if j.global_position.distance_squared_to(p) < rayon * rayon:
			return true
	return false


## Un bruit attire les zombies alentour.
func bruit(p: Vector3, rayon: float) -> void:
	for z: Zombie in entites.de_genre("zombie"):
		if not z.mort:
			z.entendre(p, rayon)


func _physics_process(delta: float) -> void:
	if not charge:
		if not multiplayer.is_server():
			_demander_monde(delta)
		return
	if local and not headless:
		terrain.maj_herbe(local.global_position)
	if not multiplayer.is_server():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 2.0
		_battement()
	_t_sauve += delta
	if _t_sauve > 120.0:
		_t_sauve = 0.0
		enregistrer()
	for i in cages_fermees.size():
		if cages_fermees[i]:
			_t_cage[i] += delta
			if _t_cage[i] > 75.0:
				ouvrir_cage(i)
				actions.annoncer("La Brute vient chercher son repas... sauve-toi !")
	_pieges(delta)


## Toutes les deux secondes : apparitions, disparitions, repousse, attaques de base.
func _battement() -> void:
	ciel.regler.rpc(ciel.jour, ciel.heure)
	nature.verifier_repousse()
	var nuit := ciel.nuit()
	var zs := entites.de_genre("zombie")
	var village: Vector3 = lieu("village")["pos"]
	for z: Zombie in zs:
		if z.camp == Vector3.INF and not z.mort and not joueur_proche(z.global_position, 70.0 if not nuit else 115.0):
			entites.retirer(z.eid)
	for j in entites.joueurs():
		var autour := 0
		for z: Zombie in zs:
			if not z.mort and z.global_position.distance_to(j.global_position) < 80.0:
				autour += 1
		var voulu := mini(6 + ciel.jour, 14) if nuit else 2
		if autour < voulu and randf() < (0.5 if nuit else 0.12):
			var p := _point_autour(j.global_position, 42.0, 65.0)
			if p != Vector3.INF and p.distance_to(village) > 62.0 and ville_en(p, 40.0) == null:
				entites.creer("zombie", {"type": _type_zombie()}, p)
	# Une horde attaque la base au milieu de la nuit
	if nuit and ciel.heure > 22.0 and _nuit_raid != ciel.jour:
		_nuit_raid = ciel.jour
		_lancer_raid()
	# Faune
	for t: String in DB.ANIMAUX:
		var n := entites.de_genre("animal").filter(func(a): return a.type == t and a.sauvage() and not a.mort).size()
		if n < DB.ANIMAUX[t]["nombre"] and randf() < 0.05:
			_animal_sauvage(t)
	# Les blobs capturés finissent par être remplacés
	if randf() < 0.03 and entites.blobs_de("").size() < GROUPES_BLOBS * 2:
		_groupe_blobs(_point_autour(Vector3.ZERO, 40.0, 420.0))
	commerce.battement()
	elevage.battement()
	factions.battement()
	# Le camp se repeuple tous les deux jours si personne n'est là
	if ciel.jour >= _jour_camp + 2 and not joueur_proche(lieu("camp")["pos"], 120.0):
		_jour_camp = ciel.jour
		for z: Zombie in zs:
			if z.camp != Vector3.INF:
				entites.retirer(z.eid)
		_camp = {"rodeur": 9 + ciel.jour / 2, "coureur": 3 + ciel.jour / 3, "brute": 1}
		_peupler_camp()


func _type_zombie() -> String:
	var r := randf()
	if ciel.jour >= 3 and r < 0.06:
		return "brute"
	return "coureur" if r < 0.2 + minf(ciel.jour * 0.02, 0.2) else "rodeur"


func _point_autour(c: Vector3, rmin: float, rmax: float) -> Vector3:
	for essai in 12:
		var p := c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(rmin, rmax)
		p.y = gen.hauteur(p.x, p.z)
		if p.y > 0.8 and not joueur_proche(p, rmin * 0.8) and absf(p.x) < 480 and absf(p.z) < 480:
			return p + Vector3.UP * 0.2
	return Vector3.INF


func _lancer_raid() -> void:
	for j in entites.joueurs():
		var n := 0
		var centre := Vector3.ZERO
		for s in structures.pieces.values():
			if s["t"].origin.distance_to(j.global_position) < 70.0:
				centre += s["t"].origin
				n += 1
		if n < 5:
			continue
		centre /= n
		var depart := _point_autour(centre, 50.0, 60.0)
		if depart == Vector3.INF:
			continue
		for i in mini(3 + ciel.jour * 2, 16):
			var p := depart + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			p.y = gen.hauteur(p.x, p.z) + 0.2
			entites.creer("zombie", {"type": _type_zombie(), "raid": centre}, p)
		actions.annoncer("Une horde approche de la base !")
		entites._son.rpc("horde", depart)
		return


var _t_pieges := 0.0
func _pieges(delta: float) -> void:
	_t_pieges -= delta
	if _t_pieges > 0.0:
		return
	_t_pieges = 0.6
	for sid: int in structures.pieces.keys():
		if not structures.pieces.has(sid) or structures.pieces[sid]["type"] != "pieux":
			continue
		for z: Zombie in entites.de_genre("zombie"):
			if not z.mort and z.global_position.distance_to(structures.pieces[sid]["t"].origin) < 1.9:
				z.blesser(DB.CONSTRUCTIONS["pieux"]["piege"], null)
				structures.blesser(sid, 3.0)
				break


# ============================================================ Cages

func enfermer(j: Joueur) -> int:
	var k := 0
	for i in cages_fermees.size():
		if not cages_fermees[i]:
			k = i
			break
	j.fiche["prison"] = k
	j.en_cage = true
	_t_cage[k] = 0.0
	_cage.rpc(k, true)
	return k


func ouvrir_cage(k: int) -> void:
	_cage.rpc(k, false)
	bruit(gen.cages[k], 7.0)
	for j in entites.joueurs():
		if j.fiche["prison"] == k:
			j.fiche["prison"] = -1
			j.en_cage = false
			actions.salir(j)


@rpc("authority", "call_local", "reliable")
func _cage(k: int, fermee: bool) -> void:
	if k >= cages_fermees.size():
		return
	cages_fermees[k] = fermee
	if fermee:
		_portes[k].rotation.y = 0.0
	else:
		Sons.jouer("cage", gen.cages[k])
		create_tween().tween_property(_portes[k], "rotation:y", -1.9, 0.4)


# ============================================================ Caisses

func contenu_caisse(i: int) -> Array:
	if not _contenus.has(i) or (ciel.jour >= _contenus[i]["jour"] + 4 and Inventaire.est_vide(_contenus[i]["cases"])):
		var cases := Inventaire.vide(8)
		var nom_table: String = gen.caisses[i]["table"]
		if nom_table == "chef":
			if not _contenus.has(i):
				Inventaire.ajouter(cases, "fusil", 1)
			Inventaire.ajouter(cases, "cartouche", 10)
			Inventaire.ajouter(cases, "lingot_fer", 5)
			Inventaire.ajouter(cases, "antidote", 2)
		else:
			var table: Array = DB.BUTIN_CAISSES[nom_table]
			var total := 0
			for l in table:
				total += l[3]
			for k in randi_range(2, 4):
				var r := randi() % total
				for l in table:
					r -= l[3]
					if r < 0:
						Inventaire.ajouter(cases, l[0], randi_range(l[1], l[2]))
						break
		_contenus[i] = {"jour": ciel.jour, "cases": cases}
	return _contenus[i]["cases"]


# ============================================================ Arrivée et départ des joueurs

func _accueillir(pair: int, id: String, pseudo: String, apparence := {}) -> void:
	while entites.joueur_par_id(id) != null:
		id += "b"      # deux fenêtres sur le même PC
	if not fiches.has(id):
		fiches[id] = Actions.fiche_neuve(id, pseudo)
	var f: Dictionary = fiches[id]
	# L'apparence se choisit une fois par monde ; les anciennes sauvegardes la prennent à la première occasion
	if not f.has("apparence") and not apparence.is_empty():
		f["apparence"] = Apparence.nettoyer(apparence)
	f["nom"] = pseudo
	f["prison"] = -1
	if not f.has("argent"):          # sauvegarde d'avant le commerce
		f["argent"] = DB.ARGENT_DEPART
	if f["pv"] <= 0.0:
		f["pv"] = 40.0
	var p: Vector3 = f["pos"] if f["pos"] is Vector3 else gen.depart + Vector3(entites.joueurs().size() * 1.2, 0, 0)
	p.y = maxf(p.y, gen.hauteur(p.x, p.z)) + 0.3
	var c = f["inv"][f["main"]]
	var j := entites.creer("joueur", {"pair": pair, "id": id, "nom": pseudo, "apparence": f.get("apparence", {}), "main": c["id"] if c != null else ""}, p, 2.6) as Joueur
	j.fiche = f
	j.pv = f["pv"]
	actions.salir(j)
	if pair != 1:
		actions.annoncer("%s a rejoint la partie." % pseudo)


func _depart(pair: int) -> void:
	if not multiplayer.is_server() or not charge:
		return
	var j := entites.joueur_de(pair)
	if j:
		j.fiche["pos"] = j.global_position
		if j.fiche["prison"] >= 0:
			_cage.rpc(j.fiche["prison"], false)
		if j.porte != 0:
			elevage.poser(j)
		actions._ouverts.erase(pair)
		actions._dormeurs.erase(pair)
		actions._sales.erase(pair)
		entites.retirer(j.eid)
		actions.annoncer("%s est parti." % j.nom)


## Côté invité : demande la graine, construit l'île, puis demande l'état du monde.
func _demander_monde(delta: float) -> void:
	_t_demande -= delta
	if _t_demande > 0.0 or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_t_demande = 1.5
	if _genere:
		_demande_etat.rpc_id(1, Reglages.identifiant, Reglages.pseudo, Reglages.apparence)
		_t_demande = 10.0
	elif gen.graine == 0:
		interface.chargement(0.02, "Connexion à la partie...")
		_demande_graine.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _demande_graine() -> void:
	if multiplayer.is_server() and charge:
		_graine.rpc_id(Reseau.expediteur(), gen.graine, gen.eviter)


@rpc("authority", "call_remote", "reliable")
func _graine(g: int, eviter: Array) -> void:
	if gen.graine != 0:
		return
	gen.graine = g
	gen.eviter = eviter
	await _construire(g)
	_t_demande = 0.0


@rpc("any_peer", "call_remote", "reliable")
func _demande_etat(id: String, pseudo: String, apparence: Dictionary) -> void:
	var pair := Reseau.expediteur()
	if not multiplayer.is_server() or not charge or entites.joueur_de(pair):
		return
	_etat.rpc_id(pair, {"jour": ciel.jour, "heure": ciel.heure, "vides": nature.vides, "structures": structures.exporter(false),
		"entites": entites.exporter(), "cages": cages_fermees, "villes": _par_ville("etat_pour_invite")})
	_accueillir(pair, id.left(32), pseudo.left(20), apparence)


@rpc("authority", "call_remote", "reliable")
func _etat(e: Dictionary) -> void:
	charge = true
	ciel.regler(e["jour"], e["heure"])
	nature.charger(e["vides"])
	structures.importer(e["structures"])
	entites.importer(e["entites"])
	for id: String in e["villes"]:
		villes[id].recevoir_etat(e["villes"][id])
	_declarer_soigneurs()
	for i in e["cages"].size():
		_cage(i, e["cages"][i])
	interface.chargement(-1.0)


# ============================================================ Sauvegarde

static func chemin(nom: String) -> String:
	return DOSSIER + nom.validate_filename() + ".monde"


static func mondes() -> Array:
	var r := []
	var d := DirAccess.open(DOSSIER)
	if d:
		for f in d.get_files():
			if f.ends_with(".monde"):
				r.append(f.trim_suffix(".monde"))
	r.sort_custom(func(a, b): return FileAccess.get_modified_time(chemin(a)) > FileAccess.get_modified_time(chemin(b)))
	return r


func _lire(nom: String) -> Dictionary:
	if nom == "" or not FileAccess.file_exists(chemin(nom)):
		return {}
	var f := FileAccess.open(chemin(nom), FileAccess.READ)
	var v = f.get_var() if f else null
	return v if v is Dictionary else {}


func enregistrer() -> void:
	if not charge or not multiplayer.is_server() or Reseau.sauvegarde == "":
		return
	for j in entites.joueurs():
		j.fiche["pos"] = j.global_position
	var sacs := []
	for s: Sac in entites.de_genre("sac"):
		sacs.append({"pos": s.global_position, "nom": s.nom, "joueur": s.donnees.get("joueur", false), "contenu": s.contenu})
	var animaux := []
	for a: Animal in entites.de_genre("animal"):
		if not a.sauvage():
			animaux.append(a.exporter())
	var blobs := []
	for b: Blob in entites.de_genre("blob"):
		if not b.sauvage():
			blobs.append(b.exporter())
	var s := {"version": 1, "graine": gen.graine, "jour": ciel.jour, "heure": ciel.heure, "fiches": fiches,
		"vides": nature.vides, "structures": structures.exporter(true), "sacs": sacs, "animaux": animaux, "blobs": blobs, "commerce": commerce.exporter(),
		"caisses": _contenus, "camp": _camp, "jour_camp": _jour_camp, "nuit_raid": _nuit_raid,
		"eviter": gen.eviter, "villes": _par_ville("exporter"), "factions": factions.exporter()}
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	# On écrit à côté puis on remplace : une coupure ne casse pas la sauvegarde.
	var tmp := chemin(Reseau.sauvegarde) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		actions.annoncer("Échec de la sauvegarde.")
		return
	f.store_var(s)
	f.close()
	DirAccess.rename_absolute(tmp, chemin(Reseau.sauvegarde))
	interface.sauvegarde_faite()


func _restaurer(s: Dictionary) -> void:
	ciel.regler(s["jour"], s["heure"])
	fiches = s["fiches"]
	nature.charger(s["vides"])
	structures.importer(s["structures"])
	_contenus = s["caisses"]
	_camp = s["camp"]
	_jour_camp = s["jour_camp"]
	_nuit_raid = s["nuit_raid"]
	_peupler_camp()
	_habitants()
	_peupler_faune()
	for a: Dictionary in s["animaux"]:
		entites.creer("animal", a, a["pos"] + Vector3.UP * 0.3)
	for b: Dictionary in s["sacs"]:
		entites.creer_sac(b["pos"], b["contenu"], b["nom"], b["joueur"])
	for b: Dictionary in s.get("blobs", []):
		if b.get("maitre", "") == "#ville":      # marché d'avant les autres villes
			b["maitre"] = "#hauteroche"
		entites.creer("blob", b, b["pos"] + Vector3.UP * 0.2)
	commerce.importer(s.get("commerce", {}))
	factions.importer(s.get("factions", {}))
	_peupler_blobs()
	_ouvrir_marches()
