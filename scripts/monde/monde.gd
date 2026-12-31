class_name Monde
extends Node3D
## Racine de la partie : génération, arrivée des joueurs, apparitions, sauvegarde.

const DOSSIER := "user://mondes/"
# Les appels réseau visent ces noeuds : ils existent dès le départ, même si la carte n'a pas toutes ces villes
const VILLES := ["hauteroche", "blanchecombe", "ocreval", "noiretang", "libres_1", "libres_2", "givre_1", "givre_2", "sables_1", "sables_2", "vase_1", "vase_2",
	"libres_3", "libres_4", "givre_3", "givre_4", "sables_3", "sables_4", "vase_3", "vase_4", "arene", "casino",
	"fondee_1", "fondee_2", "fondee_3", "fondee_4", "fondee_5", "fondee_6", "fondee_7", "fondee_8"]      # celles des joueurs
const RETOUR_BOSS := 7           # jours avant qu'un monstre de grotte ne revienne

var gen: Generateur = Generateur.new()
var terrain: Terrain
var nature: Nature
var paysage: Paysage
var structures: Structures
var entites: Entites
var actions: Actions
var effets: Effets
var commerce: Commerce
var auberges: Auberges
var casino: Casino
var blobage: Blobage
var elevage: Elevage
var cultures: Cultures
var factions: Factions
var nations: Nations
var fondations: Fondations
var recrues: Recrues
var presences: Presences
var annexes: Annexes
var hordes: Hordes
var errants: Errants
var convois: Convois
var negoce: Negoce
var assommades: Assommades
var captifs: Captifs
var bagnes: Bagnes
var crochetage: Crochetage
var prouts: Prouts
var ivresse: Ivresse
var arenes: Arenes
var colisees: Colisees
var jeux: Jeux
var evenements: Evenements
var regrets: Regrets
var ramassage: Ramassage
var garage: Garage
var fouille: Fouille
var combat: Combat
var pieges: Pieges
var pistes: Pistes
var sous_sols: SousSols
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
const RETOUR_LOOT := 3600.0     # une heure de jeu réelle : caisses et épaves ont de nouveau du butin
var pvp := false                 # les joueurs peuvent se blesser ; l'hôte décide, les invités le savent
var illimite := false            # mode essai : fabriquer et construire ne coûte rien (réglage de l'hôte, gardé avec le monde)
var temps_jeu := 0.0             # secondes passées dans ce monde, sauvegardées
var _contenus := {}              # caisses déjà ouvertes : i -> {t: instant du dernier remplissage, cases}
var _camps := {}                 # camps et grottes : id -> {"vivants": {type: nombre}, "jour": dernier repeuplement, "la": déjà en place}
var grand := false               # vrai sur la grande carte, faux sur l'île des premières parties
var edition := false             # l'éditeur de carte est ouvert : personne ne vit ici
var _nuit_raid := 0
var _bagnes_a_choisir := false
var _occupe := []               # ce que les joueurs ont bâti ou laissé, pour poser les camps ailleurs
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
	paysage = _enfant(Paysage.new(), "Paysage")
	entites = _enfant(Entites.new(), "Entites")
	actions = _enfant(Actions.new(), "Actions")
	commerce = _enfant(Commerce.new(), "Commerce")
	auberges = _enfant(Auberges.new(), "Auberges")
	casino = _enfant(Casino.new(), "Casino")
	blobage = _enfant(Blobage.new(), "Blobage")
	elevage = _enfant(Elevage.new(), "Elevage")
	cultures = _enfant(Cultures.new(), "Cultures")
	factions = _enfant(Factions.new(), "Factions")
	nations = _enfant(Nations.new(), "Nations")
	fondations = _enfant(Fondations.new(), "Fondations")
	recrues = _enfant(Recrues.new(), "Recrues")
	annexes = _enfant(Annexes.new(), "Annexes")
	hordes = _enfant(Hordes.new(), "Hordes")
	errants = _enfant(Errants.new(), "Errants")
	convois = _enfant(Convois.new(), "Convois")
	negoce = _enfant(Negoce.new(), "Negoce")
	captifs = _enfant(Captifs.new(), "Captifs")
	bagnes = _enfant(Bagnes.new(), "Bagnes")
	assommades = _enfant(Assommades.new(), "Assommades")
	crochetage = _enfant(Crochetage.new(), "Crochetage")
	prouts = _enfant(Prouts.new(), "Prouts")
	ramassage = _enfant(Ramassage.new(), "Ramassage")
	fouille = _enfant(Fouille.new(), "Fouille")
	garage = _enfant(Garage.new(), "Garage")
	presences = _enfant(Presences.new(), "Presences")
	combat = _enfant(Combat.new(), "Combat")
	pieges = _enfant(Pieges.new(), "Pieges")
	pistes = _enfant(Pistes.new(), "Pistes")
	sous_sols = _enfant(SousSols.new(), "SousSols")
	ivresse = _enfant(Ivresse.new(), "Ivresse")
	arenes = _enfant(Arenes.new(), "Arenes")
	colisees = _enfant(Colisees.new(), "Colisees")
	jeux = _enfant(Jeux.new(), "Jeux")
	regrets = _enfant(Regrets.new(), "Regrets")
	evenements = _enfant(Evenements.new(), "Evenements")
	interface = _enfant(Interface.new(), "Interface")
	get_tree().auto_accept_quit = false
	multiplayer.peer_disconnected.connect(_depart)
	if Reseau.edition != null:
		_demarrer_edition()
	elif multiplayer.is_server():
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
		if edition and not get_node("Editeur").peut_quitter():
			return
		enregistrer()
		get_tree().quit()


func quitter() -> void:
	enregistrer()
	Reseau.retour_menu()


func jeu_actif() -> bool:
	return charge and not interface.occupe()


# ============================================================ Démarrage

func _demarrer_edition() -> void:
	edition = true
	_choisir_carte(Reseau.edition.generation, Reseau.edition)
	if gen is GenerateurMonde:
		gen.remplir = gen.version >= 4      # une vieille carte s'ouvre telle qu'elle a été dessinée
		if Reseau.edition.bourgs != null:
			gen.bourgs = Reseau.edition.bourgs
	await _construire(Reseau.edition.graine)
	if gen is GenerateurMonde and gen.version >= 4:
		gen.retouches.bourgs = gen.bourgs
	var e := Editeur.new()
	_enfant(e, "Editeur")
	interface.chargement(-1.0)


## Les parties commencées avant la grande carte gardent leur île.
func _choisir_carte(version: int, retouches: Retouches) -> void:
	grand = version >= 2
	ciel.grand = grand
	if grand:
		gen = GenerateurMonde.new()
		gen.version = version
		gen.retouches = retouches


func _demarrer_hote() -> void:
	var s := _lire(Reseau.sauvegarde)
	var g: int = s.get("graine", Reseau.graine)
	if s.is_empty():
		_choisir_carte(1 if Reseau.petite_ile else (Reseau.carte.generation if Reseau.carte else 4), Reseau.carte)
		if Reseau.carte and grand:
			g = Reseau.carte.graine
	else:
		_choisir_carte(s.get("carte", 1), Retouches.depuis_paquet(s["retouches"]) if s.has("retouches") else null)
	gen.eviter = s["eviter"] if s.has("eviter") else _bases_existantes(s)
	if grand:
		gen.menagees = s["menagees"] if s.has("menagees") else _terrains_pris(s)
	gen.bagnes = s.get("bagnes", {}).get("places", [])
	_bagnes_a_choisir = not s.has("bagnes")
	_occupe = _terrains_pris(s) if grand and _bagnes_a_choisir else []
	if grand:
		gen.occupes = _terrains_pris(s)
		var places = s["bourgs"] if s.has("bourgs") else (gen.retouches.bourgs if gen.retouches else null)
		gen.bourgs = places.duplicate(true) if places != null else []
	await _construire(g, s.get("fondees", []), s.get("structures", []).map(func(p): return p["t"].origin))
	charge = true
	pvp = Reseau.pvp and Reseau.en_ligne
	if s.is_empty():
		_peupler()
	else:
		_restaurer(s)
	# Avant les autres villes, la sauvegarde ne connaissait que Hauteroche
	var etats: Dictionary = s.get("villes", {"hauteroche": s["ville"]} if s.has("ville") else {})
	for id: String in villes:
		villes[id].demarrer(etats.get(id, {}))
	_declarer_soigneurs()
	if s.has("garage"):
		garage.importer(s["garage"])
	else:
		garage.peupler()
	combat.importer(s.get("mines", []))
	var ici = fiches.get(Reglages.identifiant, {}).get("pos")
	var pres := ville_en(ici, 30.0) if ici is Vector3 else null
	if pres:
		await pres.dresser(func(_v: float): pass)
	sous_sols.importer(s.get("sous_sols", {}))
	_accueillir(1, Reglages.identifiant, Reglages.pseudo, Reglages.apparence)
	interface.chargement(-1.0)
	if Reseau.essai != "":           # « Jouer pour essayer » : la ville souterraine s'ouvre, et on commence là où l'éditeur était
		sous_sols.ouvrir_ville()
		var ou := sous_sols.par_id(Reseau.essai)
		Reseau.essai = ""
		if ou:
			sous_sols.voyager(entites.joueur_par_id(Reglages.identifiant), ou.nom, ou)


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


## Une partie commencée avant le remplissage de la carte : rien de neuf ne se pose sur ce que les joueurs ont bâti ou laissé.
func _terrains_pris(s: Dictionary) -> Array:
	var r := []
	for p: Vector3 in _bases_existantes(s):
		r.append(Vector3(p.x, p.z, 32.0))
	for f: Dictionary in s.get("fondees", []):
		r.append(Vector3(f["centre"].x, f["centre"].z, Generateur.BORD_FONDEE + 10.0))
	for l: Array in [s.get("garage", {}).get("vehicules", []), s.get("sacs", []), s.get("animaux", []), s.get("blobs", []), s.get("recrues", {}).get("gens", [])]:
		for x: Dictionary in l:
			if x.get("pos") is Vector3:
				r.append(Vector3(x["pos"].x, x["pos"].z, 9.0))
	return r


func _construire(g: int, fondees := [], pieces := []) -> void:
	interface.chargement(0.05, "Création du monde...")
	await get_tree().process_frame
	await get_tree().process_frame
	var fil := Thread.new()
	fil.start(gen.generer.bind(g))
	while fil.is_alive():
		await get_tree().process_frame
	fil.wait_to_finish()
	ciel.graine = gen.graine
	sous_sols.construire()
	for f: Dictionary in fondees:
		gen.fonder(f)
	if gen.refuge.is_empty():        # l'invité a déjà reçu le choix de l'hôte
		gen.refuge = Refuge.choisir(gen, pieces)
	Refuge.fermer(gen)
	if not edition:                  # l'éditeur montre la carte telle qu'elle est dessinée
		if _bagnes_a_choisir and grand:
			if gen.retouches and gen.retouches.bagnes != null:
				gen.bagnes = gen.retouches.bagnes.duplicate(true)
				for b: Dictionary in gen.bagnes:
					b["pos"].y = gen.hauteur(b["pos"].x, b["pos"].z)
			else:
				gen.bagnes = Bagnes.choisir(gen, _occupe)
		Bagnes.appliquer(gen)
	elif grand:                      # une carte d'avant les camps les reçoit à l'ouverture, à l'écart de ce qui y est fait
		if gen.retouches.bagnes == null:
			gen.retouches.bagnes = Bagnes.choisir(gen, [])
		gen.bagnes = gen.retouches.bagnes
		bagnes.journal = Bagnes.appliquer(gen, true)
	await terrain.construire(gen, func(v: float): interface.chargement(0.3 + v * 0.4, "Sculpture du relief..."))
	interface.chargement(0.75, "Plantation des forêts...")
	await get_tree().process_frame
	await get_tree().process_frame
	nature.construire(self)
	interface.chargement(0.9, "Traces du monde d'avant...")
	await get_tree().process_frame
	paysage.construire(self)
	_construire_cages()
	_dresser_refuge()
	bagnes.construire()
	colisees.construire()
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
	if not headless:
		var d := gen.depart
		terrain.suivre(d)
		nature.tout_afficher(d)


## Les étals du refuge ajoutés après coup : ils ne sont pas dans la carte, dont les numéros ne doivent pas bouger.
func _dresser_refuge() -> void:
	for h: Dictionary in Histoire.HABITANTS:
		if h.has("etal"):
			var etal := StaticBody3D.new()
			etal.collision_layer = 1
			etal.collision_mask = 0
			add_child(etal)
			etal.rotation.y = gen.refuge[h["role"]][1]
			etal.position = gen.refuge[h["role"]][0] + etal.basis * Vector3(0, 0, 0.9)
			etal.position.y = gen.hauteur(etal.position.x, etal.position.z)
			Structures._habiller(etal, "#etal")
			if not headless:
				Boutiques.ecrire(etal, h["etal"], Transform3D(Basis(), Vector3(0, 2.32, 1.12)))


func _construire_cages() -> void:
	for p in gen.cages:
		var cage := StaticBody3D.new()
		cage.collision_layer = 1
		cage.collision_mask = 0
		add_child(cage)
		cage.position = p
		cage.rotation.y = PI / 2          # la porte donne sur la sortie, dos au feu de camp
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


## Rend solide tout ce qui entoure un point avant d'y poser un joueur.
func preparer(p: Vector3) -> void:
	sous_sols.preparer(p)
	nature.preparer(p)
	paysage.preparer(p)


func lieu_par_id(id: String) -> Dictionary:
	for l in gen.lieux:
		if l.get("id", l["type"]) == id:
			return l
	return {}


func lieu(type: String) -> Dictionary:
	for l in gen.lieux:
		if l["type"] == type:
			return l
	return {}


# ============================================================ Peuplement (hôte)

func _peupler() -> void:
	_habitants()
	_peupler_camps()
	_peupler_faune()
	_ouvrir_marches()


func _peupler_faune() -> void:
	if not grand:
		for t: String in DB.ANIMAUX:
			for i in DB.ANIMAUX[t]["nombre"]:
				_animal_sauvage(t)
	# Un chien errant rôde toujours près du village, pour la première rencontre
	var p := _point_autour(lieu("village")["pos"], 48.0, 62.0)
	if p != Vector3.INF:
		entites.creer("animal", {"type": "chien", "zone": p}, p, randf() * TAU)


func _ouvrir_marches() -> void:
	var cibles := Commerce.ETAL_VILLAGE.duplicate()
	for g: String in ["auberge", "primeur", "boucher"]:
		var a := Boutiques.arrivage(g, "village", "libres", false)
		for o: String in a:
			cibles[o] = maxi(cibles.get(o, 0), a[o])
	commerce.creer_marche("village", "Marché du Refuge des Cendres", cibles)


func _habitants() -> void:
	for h: Dictionary in Histoire.HABITANTS:
		if not regrets.absent("refuge:" + h["role"]):
			habitant(h)


## Installe un habitant du Refuge à sa place.
func habitant(h: Dictionary) -> void:
	var p: Vector3 = gen.refuge[h["role"]][0]
	var d := {"nom": h["nom"], "role": h["role"], "modele": h["modele"], "cle": "refuge:" + h["role"]}
	if h.has("quete"):
		d["quete"] = h["quete"]
	if h.has("soigneur"):
		d["soigneur"] = h["soigneur"]
	if h.get("diplomate", false):
		d["diplomate"] = true
	var rot: float = gen.refuge[h["role"]][1]
	if h.has("rayon"):
		d.merge({"rayon": h["rayon"], "marche": "village", "genre": h.get("genre", "")})
		if h.get("genre", "") == "auberge" and not auberges.comptoir().is_empty():
			p = auberges.comptoir()[0]
			rot = auberges.comptoir()[1]
	entites.creer("pnj", d, p, rot)


## Ceux à qui confier un animal inconscient. Connus de tous les joueurs, pour l'invite à l'écran.
func _declarer_soigneurs() -> void:
	for h: Dictionary in Histoire.HABITANTS:
		if h.has("soigneur"):
			elevage.ajouter_soigneur(h["soigneur"], h["nom"], gen.refuge[h["role"]][0])
	for id: String in villes:
		if villes[id].a_debout("infirmerie"):
			elevage.ajouter_soigneur(id, "l'infirmerie", villes[id].devant_infirmerie())


## Les repaires : camps de zombies et grottes. Sur la grande carte, ils ne prennent vie que près des joueurs.
func _repaires() -> Array:
	return gen.lieux.filter(func(l): return l["type"] in REPAIRES)


const REPAIRES := ["camp", "grotte", "nid", "infeste", "repaire"]
const REPEUPLE := {"camp": 2, "grotte": RETOUR_BOSS, "nid": 4, "infeste": 3, "repaire": 3}      # jours


func _effectif(l: Dictionary) -> Dictionary:
	if l["type"] == "grotte":
		return {"rodeur": 5 + ciel.jour / 4, "coureur": 2 + ciel.jour / 5, l["boss"]: 1}
	if l["type"] == "repaire":
		return {"pillard": mini(4 + ciel.jour / 5, 8), "chef_pillard": 1}
	if l["type"] in ["nid", "infeste"]:       # les rôdeurs y prennent tous les styles de la région (voir _peupler_camp)
		return {"rodeur": mini((12 if l["type"] == "nid" else 10) + ciel.jour / 4, 16), "coureur": mini(4 + ciel.jour / 6, 6), "brute": 1 + ciel.jour / 12}
	return {"rodeur": mini(4 + ciel.jour / 4, 8), "coureur": mini(1 + ciel.jour / 6, 3), "brute": 1}


func _peupler_camps() -> void:
	for l: Dictionary in _repaires():
		var id: String = l.get("id", "camp")
		if not _camps.has(id):
			_camps[id] = {"vivants": _effectif(l), "jour": ciel.jour, "la": false}
		var c: Dictionary = _camps[id]
		if l["type"] == "camp" and not c["la"]:      # parties commencées quand les camps étaient bien plus peuplés
			var voulu := _effectif(l)
			for t: String in c["vivants"]:
				c["vivants"][t] = mini(c["vivants"][t], voulu.get(t, 0))
		var proche := not grand or joueur_proche(l["pos"], 210.0)
		if proche and not c["la"]:
			c["la"] = true
			_peupler_camp(id)
		elif c["la"] and grand and not joueur_proche(l["pos"], 270.0):
			_vider_camp(id)
		# On se repeuple quand personne ne regarde
		if ciel.jour >= c["jour"] + int(REPEUPLE[l["type"]]) and not joueur_proche(l["pos"], 215.0 if l["type"] == "repaire" else 120.0):
			_vider_camp(id)
			c["jour"] = ciel.jour
			c["vivants"] = _effectif(l)


func _vider_camp(id: String) -> void:
	_camps[id]["la"] = false
	for z: Zombie in entites.de_genre("zombie"):
		if z.donnees.get("lieu", "") == id and not z.mort:
			entites.retirer(z.eid)
	for b: Bandit in entites.de_genre("bandit"):
		if b.donnees.get("lieu", "") == id and not b.mort:
			entites.retirer(b.eid)


func _peupler_camp(id := "camp") -> void:
	var l := lieu_par_id(id)
	if l.is_empty():
		return
	var c: Vector3 = l["pos"]
	var vivants: Dictionary = _camps[id]["vivants"]
	var rang := 0
	for t: String in vivants:
		for i in vivants[t]:
			rang += 1
			if l["type"] == "repaire":
				annexes.bandit(_dans_la_rue(c, 4.0, 14.0), t == "chef_pillard", {"lieu": id})
				continue
			var p := c + Vector3(-3, 0, -3) if t == "brute" else c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4, 20)
			var centre := c
			if l.has("plan"):
				var plan: PlanGrotte = l["plan"]
				var salle: Array = plan.salles[i % 3] if l["type"] == "grotte" else plan.salles[rang % plan.salles.size()]
				centre = plan.monde(salle[0])
				p = plan.monde((salle[0] as Vector2) + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 5.0), 0.7)
				if DB.ZOMBIES[t].has("boss"):
					centre = plan.antre()
					p = centre + Vector3.UP * 0.4
			elif l["type"] == "infeste":
				p = _dans_la_rue(c, 3.0, 34.0)
				centre = p.lerp(c, 0.3)
			else:
				while couloir_cages(p):
					p = c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4, 20)
				p.y = gen.hauteur(p.x, p.z) + 0.2
			# Parmi les rôdeurs d'un repaire se cachent d'autres styles ; ils comptent toujours comme rôdeurs
			var style := _type_zombie(p, ["coureur", "brute"]) if t == "rodeur" else t
			entites.creer("zombie", {"type": style, "compte": t, "camp": centre, "lieu": id}, p, randf() * TAU)


## Un point du sol autour d'un lieu, hors des maisons.
func _dans_la_rue(c: Vector3, rmin: float, rmax: float) -> Vector3:
	var p := c
	for essai in 14:
		p = c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(rmin, rmax)
		if not gen.batiments.any(func(b): return absf(b["pos"].x - p.x) < 9.0 and absf(b["pos"].z - p.z) < 9.0 and Vector2(b["pos"].x - p.x, b["pos"].z - p.z).length() < b["t"]["l"] / 2 + 1.5):
			break
	p.y = gen.hauteur(p.x, p.z) + 0.2
	return p


const LOIN_DES_CAGES := 11.0

## Les abords des cages et le passage vers la sortie du camp : ses zombies n'y traînent pas, on peut s'y faufiler.
func couloir_cages(p: Vector3) -> bool:
	return gen.cages.any(func(c): return (p.x > c.x - 4.0 and p.x < c.x + 24.0 and absf(p.z - c.z) < 6.0) or Vector2(p.x - c.x, p.z - c.z).length() < LOIN_DES_CAGES)


func mort_resident(z: Entite) -> void:
	var c: Dictionary = _camps.get(z.donnees.get("lieu", "camp"), {})
	if not c.is_empty() and not z.donnees.has("renfort"):
		var t: String = z.donnees.get("compte", z.type) if z is Zombie else ("chef_pillard" if z.chef else "pillard")
		c["vivants"][t] = maxi(c["vivants"].get(t, 0) - 1, 0)
		c["jour"] = ciel.jour               # le délai avant le retour des siens part du dernier mort


## Le monstre qui garde cette grotte est-il encore debout ?
func boss_vivant(id: String) -> bool:
	var l := lieu_par_id(id)
	return not l.is_empty() and l.has("boss") and _camps.has(id) and _camps[id]["vivants"].get(l["boss"], 0) > 0


## Un endroit où rien de mauvais n'apparaît : villages et villes.
func zone_sure(p: Vector3) -> bool:
	for l in gen.lieux:
		if l["type"] == "village" and Vector2(p.x - l["pos"].x, p.z - l["pos"].z).length() < maxf(62.0, l["rayon"] + 14.0):
			return true
		if l["type"] == "bivouac" and Vector2(p.x - l["pos"].x, p.z - l["pos"].z).length() < 34.0:
			return true
	var v := ville_en(p, 40.0)
	return v != null and (v.plan.modele != "fondee" or v.mairie.palissade())


## Bêtes et blobs de la grande carte : ils vivent autour des joueurs, selon le milieu, et s'effacent au loin.
## Un nom répété apparaît plus souvent.
const FAUNE := {
	"foret": ["cerf", "cerf", "biche", "biche", "biche", "renard", "renard", "sanglier", "sanglier", "loup", "loup", "ours", "cheval", "cheval", "vache"],
	"neige": ["cerf", "cerf", "biche", "renard", "loup", "loup", "ours_blanc", "puma", "alpaga"],
	"desert": ["ane", "ane", "alpaga", "alpaga", "cheval", "chien", "puma", "loup"],
	"marais": ["biche", "biche", "cerf", "vache", "taureau", "sanglier", "sanglier", "tigre", "panthere"],
	"ruine": ["chien", "chien", "chien", "renard", "vache", "ane", "loup", "sanglier"],
}
const DENSITE := {"foret": 13, "neige": 9, "desert": 6, "marais": 10, "ruine": 6}

func _vie_sauvage() -> void:
	var betes := entites.de_genre("animal").filter(func(a): return a.sauvage() and not a.mort)
	for e: Entite in betes:
		if not joueur_proche(e.global_position, 330.0) and e.global_position.distance_to(gen.depart) > 120.0:
			entites.retirer(e.eid)
	for j in entites.joueurs():
		var p := j.global_position
		if paysage.sous_roche(p):
			continue
		var m := gen.milieu_en(p.x, p.z)
		var autour := betes.filter(func(a): return is_instance_valid(a) and a.global_position.distance_to(p) < 220.0).size()
		if autour < DENSITE[m] and randf() < 0.4:
			var q := _point_autour(p, 85.0, 190.0)
			if q != Vector3.INF and not zone_sure(q) and gen.hauteur(q.x, q.z) < 70.0:
				entites.creer("animal", {"type": FAUNE[gen.milieu_en(q.x, q.z)].pick_random(), "zone": q}, q, randf() * TAU)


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


## Un coup de feu ou une explosion. `loin` : jusqu'où des zombies épars se mettent en marche.
## `hordes_loin` et `chance` : jusqu'où une horde peut l'entendre, et si elle vient.
var _echos: Array[Dictionary] = []
func detonation(p: Vector3, rayon: float, loin: float, hordes_loin: float, chance: float) -> void:
	bruit(p, rayon)
	# Une rafale ne compte qu'une fois, sinon toute la carte finirait par venir
	_echos = _echos.filter(func(e): return e["fin"] > temps_jeu)
	if _echos.any(func(e): return e["loin"] >= loin and e["pos"].distance_to(p) < 60.0):
		return
	_echos.append({"pos": p, "loin": loin, "fin": temps_jeu + 25.0})
	errants.appeler(p, loin)
	hordes.appeler(p, hordes_loin, chance)


func _process(delta: float) -> void:
	if headless or not _genere:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		var p := cam.global_position
		terrain.suivre(p)
		terrain.maj_herbe(p)
		var dessous := sous_sols.en(p) if not edition or sous_sols.ouvert_edition != "" else null
		ciel.sous_terre = (dessous != null and not (edition and sous_sols.lumiere)) or arenes.en(p)
		ciel.eclaire = arenes.en(p)
		ciel.chantier = edition and dessous != null
		ciel.ambiance(Vector4.ZERO if dessous else gen.milieux(p.x, p.z), (1.0 if ciel.sous_terre else 0.0) if dessous or ciel.sous_terre else paysage.noirceur(p), p, delta)


func _physics_process(delta: float) -> void:
	if edition:
		return
	if not charge:
		if not multiplayer.is_server():
			_demander_monde(delta)
		return
	temps_jeu += delta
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


## Toutes les deux secondes : apparitions, disparitions, repousse, attaques de base.
func _battement() -> void:
	ciel.regler.rpc(ciel.jour, ciel.heure)
	nature.verifier_repousse()
	var nuit := ciel.nuit()
	var zs := entites.de_genre("zombie")
	for z: Zombie in zs:
		if z.camp == Vector3.INF and not z.mort and not z.captif and z.repu <= 0.0 and not z.donnees.has("ville") and not z.donnees.has("rencontre") and not z.donnees.has("horde") and not z.donnees.has("errant") and not joueur_proche(z.global_position, 70.0 if not nuit else 115.0):
			entites.retirer(z.eid)
	for j in entites.joueurs():
		var autour := 0
		for z: Zombie in zs:
			if not z.mort and not z.captif and z.global_position.distance_to(j.global_position) < 80.0:
				autour += 1
		var voulu := mini(6 + ciel.jour, 14) if nuit else 2
		if grand:
			var ruine := gen.lieu_proche(j.global_position, ["ruine", "metropole", "aerodrome", "isole"])
			if gen.milieu_en(j.global_position.x, j.global_position.z) == "ruine":
				voulu += 5
			elif not ruine.is_empty() and ruine["pos"].distance_to(j.global_position) < ruine["rayon"] + 50.0:
				voulu += 2
			if paysage.sous_roche(j.global_position):
				voulu = 0
		if j.protege():
			voulu = 0
		if autour < voulu and randf() < (0.5 if nuit else 0.12):
			var p := _point_autour(j.global_position, 42.0, 65.0)
			if p != Vector3.INF and not zone_sure(p):
				entites.creer("zombie", {"type": _type_zombie(p)}, p)
	# Une horde attaque la base au milieu de la nuit
	if nuit and ciel.heure > 22.0 and _nuit_raid != ciel.jour:
		_nuit_raid = ciel.jour
		_lancer_raid()
	presences.battement()
	if grand:
		_vie_sauvage()
	else:
		for t: String in DB.ANIMAUX:
			var n := entites.de_genre("animal").filter(func(a): return a.type == t and a.sauvage() and not a.mort).size()
			if n < DB.ANIMAUX[t]["nombre"] and randf() < 0.05:
				_animal_sauvage(t)
	commerce.battement()
	elevage.battement()
	cultures.battement()
	factions.battement()
	nations.battement()
	recrues.battement()
	captifs.battement()
	annexes.battement()
	convois.battement()
	hordes.battement()
	errants.battement()
	negoce.battement()
	_peupler_camps()


## Tire un zombie au sort selon l'endroit et le jour. `sauf` : types à écarter.
func _type_zombie(p := Vector3.INF, sauf := []) -> String:
	var milieu := gen.milieu_en(p.x, p.z) if grand and p != Vector3.INF else "foret"
	var poids := {}
	var total := 0.0
	for t: String in DB.APPARITIONS:
		var a: Array = DB.APPARITIONS[t]
		if ciel.jour < a[1] or t in sauf or (a[2] != "" and a[2] != milieu):
			continue
		poids[t] = float(a[0])
		if t == "coureur":
			poids[t] += minf(ciel.jour, 10.0)
		elif t == "blinde" and milieu == "ruine":
			poids[t] *= 3.0
		total += poids[t]
	var r := randf() * total
	for t: String in poids:
		r -= poids[t]
		if r < 0.0:
			return t
	return "rodeur"


func _point_autour(c: Vector3, rmin: float, rmax: float) -> Vector3:
	for essai in 12:
		var p := c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(rmin, rmax)
		p.y = gen.hauteur(p.x, p.z)
		if p.y > 0.8 and not joueur_proche(p, rmin * 0.8) and absf(p.x) < gen.demi - 32 and absf(p.z) < gen.demi - 32 and not gen.grottes.any(func(g): return p.distance_to(g["pos"]) < PlanGrotte.RAYON):
			return p + Vector3.UP * 0.2
	return Vector3.INF


## Dans une maison achetée en ville : ce n'est pas une base à assiéger.
func _en_maison(p: Vector3) -> bool:
	var v := ville_en(p)
	return v != null and v.maitres.has(v.batiment_a(p))


func _lancer_raid() -> void:
	for j in entites.joueurs():
		var n := 0
		var centre := Vector3.ZERO
		for s in structures.pieces.values():
			if s["t"].origin.distance_to(j.global_position) < 70.0 and not _en_maison(s["t"].origin):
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
			entites.creer("zombie", {"type": _type_zombie(p), "raid": centre}, p)
		actions.annoncer("Une horde approche de la base !")
		entites._son.rpc("horde", depart)
		return


# ============================================================ PvP

## Vrai si ces deux joueurs (identifiants) peuvent s'en prendre l'un à l'autre. Côté hôte.
func adversaires(a: String, b: String) -> bool:
	return pvp and a != "" and b != "" and a != b


@rpc("authority", "call_local", "reliable")
func regler_pvp(oui: bool) -> void:
	if oui != pvp and charge:
		interface.message(TEXTE_PVP if oui else "Partie en coop : les joueurs ne peuvent plus se blesser.")
	pvp = oui
	for j in entites.joueurs():
		j.montrer_nom()


const TEXTE_PVP := "Partie en PvP : les autres joueurs peuvent te tuer et prendre ton sac."


# ============================================================ Cages

## Tombé en ville ou juste à côté, on y est soigné : {pos, nom, hostile}, ou rien si tout est trop loin.
func refuge_de(j: Joueur) -> Dictionary:
	var p := sous_sols.surface(j)
	var v := ville_en(p, PRES_VILLE)
	if v:
		return {"pos": v.reveil(j), "nom": v.plan.nom, "hostile": v.ennemi_public(j)}
	var r := lieu("village")
	if not r.is_empty() and Vector2(p.x - r["pos"].x, p.z - r["pos"].z).length() < r["rayon"] + PRES_VILLE:
		var q: Vector3 = r["pos"] + Vector3(5, 0, 6)
		q.y = gen.hauteur(q.x, q.z)
		return {"pos": q, "nom": r["nom"], "hostile": false}
	return {}


const PRES_VILLE := 45.0       # mètres autour des murs


const LARGE := 90.0            # mètres sans ennemi autour de celui qui se relève : trop loin pour revenir l'attendre

## Personne n'attend un joueur là où il se relève : ses poursuivants l'oublient, les ennemis proches s'en vont pour de bon.
## Ceux d'un camp ou d'un repaire voisin reviendront quand il se repeuplera. Près d'un autre joueur, on les repousse seulement.
func degager(j: Joueur, ou: Vector3) -> void:
	hordes.eloigner(ou, 120.0)
	errants.eloigner(ou, 120.0)
	convois.eloigner(ou, 120.0)
	var temoin := func(p: Vector3) -> bool:
		return entites.joueurs().any(func(x): return x != j and not x.mort and x.global_position.distance_to(p) < 60.0)
	var v := ville_en(ou, 60.0)
	if v and not temoin.call(ou):
		v.mairie.abreger_assaut()          # la bataille s'est finie sans lui
	for e: Entite in entites.liste.values():
		if e.mort or e.captif or not (e is Zombie or e is Soldat or (e is Animal and e.sauvage())):
			continue
		var chasseur: bool = e is Soldat and e.proie == j.ident
		e.oublier(j)
		if e is Zombie and e.alerte() and e._but.distance_to(ou) < 150.0:
			e.oublier()                      # un bruit l'attirait par ici
		if chasseur and not temoin.call(e.global_position):
			entites.retirer(e.eid)            # il a eu ce qu'il voulait
			continue
		if e.global_position.distance_to(ou) > LARGE:
			continue
		if e is Zombie:
			if j.en_cage and not couloir_cages(e.global_position):
				continue                     # les zombies du camp, à bonne distance des cages
			if e.def.has("boss"):
				continue
		elif e is Soldat:
			if not e is Bandit and not factions.hostile(j.ident, e.faction):
				continue
		elif e.def["caractere"] != "agressif":
			continue
		var p := _a_l_ecart(ou, j.en_cage) if j.en_cage or temoin.call(e.global_position) else Vector3.INF
		if p == Vector3.INF:
			entites.retirer(e.eid)
		else:
			e.placer(p, e.rotation.y)


## Où repousser un ennemi : dans son camp mais loin des cages, sinon hors de vue et hors des murs.
func _a_l_ecart(ou: Vector3, cage: bool) -> Vector3:
	for essai in 16:
		var p := _point_autour(ou, 14.0, 24.0) if cage else _point_autour(ou, 50.0, 75.0)
		if p != Vector3.INF and not (cage and couloir_cages(p)) and ville_en(p, 3.0) == null:
			return p
	return Vector3.INF


## Le camp de zombies le plus proche : c'est là qu'on ramène les perdants.
func camp_de(p: Vector3) -> Dictionary:
	return gen.lieu_proche(p, ["camp"])


func enfermer(j: Joueur, camp: Dictionary) -> int:
	var ici := range(gen.cages.size()).filter(func(i): return gen.cages[i].distance_to(camp["pos"]) < 40.0)
	var k: int = ici[0]
	for i: int in ici:
		if not cages_fermees[i]:
			k = i
			break
	j.fiche["prison"] = k
	j.en_cage = true
	_cage.rpc(k, true)
	return k


## Une cage ne s'ouvre jamais seule : le prisonnier crochète la serrure (voir Crochetage).
func ouvrir_cage(k: int, bruyant := true) -> void:
	_cage.rpc(k, false)
	if bruyant:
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

## Le butin revient toutes les heures. Ce qui restait dedans y reste : c'est peut-être à un joueur.
func contenu_caisse(i: int) -> Array:
	if not _contenus.has(i) or temps_jeu >= _contenus[i].get("t", -RETOUR_LOOT) + RETOUR_LOOT:
		var cases: Array = _contenus[i]["cases"] if _contenus.has(i) else Inventaire.vide(8)
		var nom_table: String = gen.caisses[i]["table"]
		if nom_table.begins_with("carte_"):      # une carte d'accès posée dans l'éditeur
			if Inventaire.compter(cases, nom_table) == 0:
				Inventaire.ajouter(cases, nom_table, 1)
		elif nom_table == "boss":
			_tresor(gen.lieu_proche(gen.caisses[i]["pos"], ["grotte"]), cases, not _contenus.has(i))
		elif nom_table == "chef":
			if not _contenus.has(i):
				Inventaire.ajouter(cases, "fusil", 1)
			Inventaire.ajouter(cases, "cartouche", 10)
			Inventaire.ajouter(cases, "grenade", 2)
			Inventaire.ajouter(cases, "mecanisme", 2)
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
			# Chaque région a ses armes et ses trouvailles
			if nom_table in ["ruine", "ville"] and randf() < 0.45:
				var p: Vector3 = gen.caisses[i]["pos"]
				for l: Array in Butin.de_la_region(gen.milieu_en(p.x, p.z)):
					Inventaire.ajouter(cases, l[0], l[1])
		var pres: Joueur = null          # le plan est choisi pour celui qui ouvre
		for j in entites.joueurs():
			if pres == null or j.global_position.distance_to(gen.caisses[i]["pos"]) < pres.global_position.distance_to(gen.caisses[i]["pos"]):
				pres = j
		if pres:
			Rarete.glisser(cases, pres.fiche, "caisse:" + nom_table)
		_contenus[i] = {"t": temps_jeu, "cases": cases}
	return _contenus[i]["cases"]


## Ce que garde le monstre d'une grotte ; son arme n'y est qu'une fois.
func _tresor(l: Dictionary, cases: Array, premier: bool) -> void:
	if premier:
		Inventaire.ajouter(cases, DB.ZOMBIES[l["boss"]]["tresor"], 1)
		Inventaire.ajouter(cases, "armure", 1)
	Inventaire.ajouter(cases, "lingot_fer", randi_range(8, 14))
	Inventaire.ajouter(cases, "cartouche", randi_range(12, 20))
	Inventaire.ajouter(cases, "mecanisme", randi_range(3, 6))
	Inventaire.ajouter(cases, ["fusil_assaut", "fusil_precision", "lance_grenades", "mitrailleuse", "lance_roquettes"].pick_random() if premier else "poudre", 1)
	Inventaire.ajouter(cases, "antidote", 3)
	Inventaire.ajouter(cases, "ferraille", randi_range(10, 18))


## Le coffre d'une grotte reste scellé tant que son gardien est debout. Renvoie son nom, ou rien.
func gardien(i: int) -> String:
	if gen.caisses[i]["table"] != "boss":
		return ""
	var l := gen.lieu_proche(gen.caisses[i]["pos"], ["grotte"])
	return DB.ZOMBIES[l["boss"]]["nom"] if boss_vivant(l["id"]) else ""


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
	for e: String in DB.EMPLACEMENTS:      # sauvegarde d'avant les tenues
		if not DB.OBJETS.has(f.get(e, "")):
			f[e] = ""
	for c: String in DB.COMPETENCES:       # sauvegarde d'avant cette compétence
		if not f["niv"].has(c):
			f["niv"][c] = 0
			f["xp"][c] = 0.0
	if not f.has("argent"):          # sauvegarde d'avant le commerce
		f["argent"] = DB.ARGENT_DEPART
	if f["pv"] <= 0.0:
		f["pv"] = 40.0
	var p: Vector3 = f["pos"] if f["pos"] is Vector3 else gen.depart + Vector3(entites.joueurs().size() * 1.2, 0, 0)
	p.y = maxf(p.y, gen.hauteur(p.x, p.z)) + 0.3
	preparer(p)
	var c = f["inv"][f["main"]]
	var j := entites.creer("joueur", {"pair": pair, "id": id, "nom": pseudo, "apparence": f.get("apparence", {}), "tenue": Tenue.portee(f), "main": c["id"] if c != null else ""}, p, 2.6) as Joueur
	j.fiche = f
	j.pv = f["pv"]
	if f.get("geole", "") != "":     # il purge encore sa peine
		if villes.has(f["geole"]):
			villes[f["geole"]].prison.revenir(j)
		else:
			f["geole"] = ""
	if f.get("bagne", "") != "":
		bagnes.revenir(j)
	if f["pos"] is Vector3:           # il reprend sa partie : le temps de voir où il est
		j.repit = temps_jeu + 15.0
	if pvp:
		j.repit = temps_jeu + Actions.REPIT
		actions.prevenir(j, TEXTE_PVP)
	actions.salir(j)
	if pair != 1:
		actions.annoncer("%s a rejoint la partie." % pseudo)


func _depart(pair: int) -> void:
	if not multiplayer.is_server() or not charge:
		return
	var j := entites.joueur_de(pair)
	if j:
		garage.liberer(j)
		j.fiche["pos"] = arenes.position_sure(j)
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
		_graine.rpc_id(Reseau.expediteur(), gen.graine, gen.eviter, gen.version if grand else 1, gen.retouches.paquet() if gen.retouches else PackedByteArray(), gen.fondees, gen.menagees if grand else [], gen.refuge, gen.bagnes, gen.bourgs)


@rpc("authority", "call_remote", "reliable")
func _graine(g: int, eviter: Array, version: int, retouches: PackedByteArray, fondees: Array, menagees: Array, refuge: Dictionary, camps: Array, bourgs: Array) -> void:
	if gen.graine != 0:
		return
	_choisir_carte(version, Retouches.depuis_paquet(retouches))
	gen.graine = g
	gen.eviter = eviter
	gen.refuge = refuge
	gen.bagnes = camps
	gen.bourgs = bourgs
	if grand:
		gen.menagees = menagees
	await _construire(g, fondees)
	_t_demande = 0.0


@rpc("any_peer", "call_remote", "reliable")
func _demande_etat(id: String, pseudo: String, apparence: Dictionary) -> void:
	var pair := Reseau.expediteur()
	if not multiplayer.is_server() or not charge or entites.joueur_de(pair):
		return
	_etat.rpc_id(pair, {"pvp": pvp, "jour": ciel.jour, "heure": ciel.heure, "vides": nature.vides, "structures": structures.exporter(false),
		"entites": entites.exporter(), "garage": garage.pour_invite(), "fouille": fouille.ouverts, "mines": combat.exporter(), "cages": cages_fermees, "sous_sols": sous_sols.exporter(), "fondees": gen.fondees, "villes": _par_ville("etat_pour_invite"), "blobage": blobage.pour_invite(), "regrets": regrets.publique(), "nations": nations.pour_invite(), "bagnes": bagnes.pour_invite()})
	_accueillir(pair, id.left(32), pseudo.left(20), apparence)


@rpc("authority", "call_remote", "reliable")
func _etat(e: Dictionary) -> void:
	charge = true
	pvp = e["pvp"]
	sous_sols.importer(e["sous_sols"])
	ciel.regler(e["jour"], e["heure"])
	nature.charger(e["vides"])
	structures.importer(e["structures"])
	entites.importer(e["entites"])
	for f: Dictionary in e["fondees"]:         # fondée pendant qu'on chargeait
		if not villes.has(f["id"]):
			fondations.appliquer(f)
	garage.installer(e["garage"])
	fouille.ouverts = e["fouille"]
	combat.importer(e["mines"])
	for id: String in e["villes"]:
		villes[id].recevoir_etat(e["villes"][id])
	blobage.recevoir(e["blobage"])
	nations.recevoir(e["nations"])
	regrets.recevoir(e["regrets"])
	bagnes.malles = e["bagnes"]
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


## Vers la corbeille du système si possible, pour pouvoir se raviser. Renvoie « corbeille », « efface » ou « echec ».
static func supprimer(nom: String) -> String:
	var f := chemin(nom)
	if not FileAccess.file_exists(f):
		return "echec"
	if OS.move_to_trash(ProjectSettings.globalize_path(f)) == OK and not FileAccess.file_exists(f):
		return "corbeille"
	return "efface" if DirAccess.remove_absolute(f) == OK else "echec"


func _lire(nom: String) -> Dictionary:
	if nom == "" or not FileAccess.file_exists(chemin(nom)):
		return {}
	var f := FileAccess.open(chemin(nom), FileAccess.READ)
	var v = f.get_var() if f else null
	if v is Dictionary:
		_sans_filets(v)
		return v
	return {}


## Le filet à blobs n'existe plus : dans une ancienne partie, chacun redevient la corde dont il était fait.
static func _sans_filets(x: Variant) -> void:
	if x is Dictionary:
		if x.get("id") is String and x["id"] == "filet":
			x["id"] = "corde"
			x["n"] = 3 * int(x.get("n", 1))
		x.erase("filet")
	if x is Dictionary or x is Array:
		for v in (x.values() if x is Dictionary else x):
			if v is Dictionary or v is Array:
				_sans_filets(v)


func enregistrer() -> void:
	if not charge or not multiplayer.is_server() or Reseau.sauvegarde == "":
		return
	for j in entites.joueurs():
		j.fiche["pos"] = garage.position_sure(j)
	var sacs := []
	for s: Sac in entites.de_genre("sac"):
		sacs.append({"pos": s.global_position, "nom": s.nom, "joueur": s.donnees.get("joueur", false), "contenu": s.contenu})
	var animaux := []
	for a: Animal in entites.de_genre("animal"):
		if not a.sauvage() and not a.a_vendre():      # ceux des marchands sont dans leur marché
			animaux.append(a.exporter())
	var blobs := []
	for b: Blob in entites.de_genre("blob"):
		if not b.sauvage() and not b.de_ville():
			blobs.append(b.exporter())
	var s := {"version": 1, "graine": gen.graine, "jour": ciel.jour, "heure": ciel.heure, "temps": temps_jeu, "illimite": illimite, "fiches": fiches,
		"vides": nature.vides, "structures": structures.exporter(true), "sacs": sacs, "animaux": animaux, "blobs": blobs, "commerce": commerce.exporter(),
		"caisses": _contenus, "fouille": fouille.exporter(), "camps": _camps, "nuit_raid": _nuit_raid,
		"eviter": gen.eviter, "villes": _par_ville("exporter"), "factions": factions.exporter(), "nations": nations.exporter(), "garage": garage.exporter(), "carte": gen.version if grand else 1,
		"fondees": gen.fondees, "recrues": recrues.exporter(), "captifs": captifs.exporter(), "mines": combat.exporter(), "presences": presences.exporter(), "hordes": hordes.exporter(), "errants": errants.exporter(), "convois": convois.exporter(), "sous_sols": sous_sols.exporter(), "regrets": regrets.exporter()}
	if grand:
		s["menagees"] = gen.menagees
		s["bagnes"] = bagnes.exporter()
		s["bourgs"] = gen.bourgs
		s["annexes"] = annexes.exporter()
	if gen.retouches:
		s["retouches"] = gen.retouches.paquet()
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
	temps_jeu = s.get("temps", 0.0)
	illimite = s.get("illimite", false)
	fiches = s["fiches"]
	nature.charger(s["vides"])
	structures.importer(s["structures"])
	_contenus = s["caisses"]
	fouille.importer(s.get("fouille", {}))
	_camps = s["camps"] if s.has("camps") else {"camp": {"vivants": s["camp"], "jour": s["jour_camp"], "la": false}}
	for c: Dictionary in _camps.values():
		c["la"] = false
	_nuit_raid = s["nuit_raid"]
	_peupler_camps()
	regrets.importer(s.get("regrets", {}))       # avant les habitants : les morts ne reviennent pas seuls
	_habitants()
	_peupler_faune()
	for a: Dictionary in s["animaux"]:
		entites.creer("animal", a, a["pos"] + Vector3.UP * 0.3)
	elevage.normaliser()
	for b: Dictionary in s["sacs"]:
		entites.creer_sac(b["pos"], b["contenu"], b["nom"], b["joueur"])
	for b: Dictionary in s.get("blobs", []):
		if b.get("maitre", "") == "#ville":      # marché d'avant les autres villes
			b["maitre"] = "#hauteroche"
		if b.get("maitre", "") == "#village":    # Zora a fermé boutique : ses blobs sont partis avec elle
			continue
		entites.creer("blob", b, b["pos"] + Vector3.UP * 0.2)
	commerce.importer(s.get("commerce", {}))
	factions.importer(s.get("factions", {}))
	nations.importer(s.get("nations", {}))
	recrues.importer(s.get("recrues", {}))
	captifs.importer(s.get("captifs", []))
	bagnes.importer(s.get("bagnes", {}))
	presences.importer(s.get("presences", {}))
	annexes.importer(s.get("annexes", {}))
	hordes.importer(s.get("hordes", []))
	errants.importer(s.get("errants", {}))
	convois.importer(s.get("convois", []))
	_ouvrir_marches()
