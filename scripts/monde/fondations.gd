class_name Fondations
extends Node
## Fonder sa propre ville, n'importe où sur la carte. Le sol s'aplanit, une mairie se dresse, et la ville devient
## une ville comme les autres (voir Ville, Societe et Gouvernement) dont le fondateur est le maître.

const NOMS := ["Nouvelle-Aube", "Bel-Espoir", "Le Dernier Feu", "Port-Sauvage", "Les Trois-Chênes", "Haute-Garde", "Les Rescapés", "Clair-Matin", "La Trêve", "Vieux-Loup", "Les Lanternes", "Fort-Blob"]
const MAX_PAR_JOUEUR := 3

var monde: Monde


static func places() -> Array:
	return Monde.VILLES.filter(func(id: String): return id.begins_with("fondee_"))


## Ce qui empêche de fonder ici, ou "". Tourne aussi chez le joueur, pour le fantôme.
func empeche(p: Vector3, quart: int) -> String:
	var non := monde.gen.empeche_fonder(p)
	if non != "":
		return non
	if places().all(func(id: String): return monde.villes.has(id)):
		return "Il y a déjà trop de villes fondées dans ce monde."
	# La base du joueur peut se trouver dans la future ville, mais pas sous la mairie ni sur la place
	var a := quart * PI / 2
	for s: Dictionary in monde.structures.pieces.values():
		var q := Vector2(s["t"].origin.x - p.x, s["t"].origin.z - p.z).rotated(a)
		if Rect2(-13, -26, 32, 38).has_point(q) or (absf(q.y) < 4.5 and absf(q.x) < 60.0):
			return "Une de tes constructions est sur la place ou dans la rue : décale-toi, ou démolis-la."
	return ""


@rpc("any_peer", "call_local", "reliable")
func fonder(p: Vector3, quart: int) -> void:
	var j := monde.actions._joueur()
	if j == null or j.mort or not p.is_finite() or p.distance_to(j.global_position) > 40.0:
		return
	quart = posmod(quart, 4)
	var non := empeche(p, quart)
	if non == "" and monde.gen.fondees.filter(func(f): return f["par"] == j.ident).size() >= MAX_PAR_JOUEUR:
		non = "Tu as déjà fondé %d villes : occupe-toi d'elles." % MAX_PAR_JOUEUR
	if non != "":
		monde.actions.prevenir(j, non)
		return
	var cout: Dictionary = DB.BATISSES["fonder"]["cout"]
	monde.actions._maj_base(j)
	if not Actions.payable(j.fiche, cout):
		monde.actions.prevenir(j, "Il manque des ressources.")
		return
	monde.actions._payer(j, cout)
	var id: String = places().filter(func(x: String): return not monde.villes.has(x))[0]
	var pris := monde.villes.values().map(func(v: Ville): return v.plan.nom)
	var noms := NOMS.filter(func(n: String): return not n in pris)
	var f := {"id": id, "nom": noms.pick_random(), "faction": monde.gen.faction_en(p) if monde.gen.faction_en(p) != "" else "libres", "centre": Vector3(roundf(p.x), monde.gen._niveau(p), roundf(p.z)),
		"quart": quart, "graine": randi() % 1000000, "par": j.ident}
	for e: Entite in monde.entites.liste.values():       # ils visaient peut-être un arbre qui va disparaître
		if e is Blob:
			e.oublier_tache()
		elif e is Animal:
			e._tache = -1
	var bouge := _pieces_a_deplacer(f)
	_fonder.rpc(f, bouge)
	var v: Ville = monde.villes[id]
	v.demarrer({})
	v.mairie.prendre(j.ident, "%s fonde la ville." % j.nom)
	monde.actions.evenement(j, "fonder", id, 1)
	monde.actions.gagner(j, "artisanat", 40.0)
	monde.actions.maj_main(j)
	monde.actions.salir(j)
	monde.actions.prevenir(j, "%s est fondée ! Bâtis des maisons et des champs ({menu}, Construction, Ville), puis fais venir du monde. Son nom se change dans Royaume." % f["nom"])
	monde.enregistrer()


## Chez tout le monde : le terrain, puis la ville elle-même.
@rpc("authority", "call_local", "reliable")
func _fonder(f: Dictionary, bouge: Dictionary) -> void:
	if not monde.charge:          # un nouveau venu la recevra avec le reste du monde
		return
	appliquer(f)
	for sid: int in bouge:
		if monde.structures.pieces.has(sid):
			var s: Dictionary = monde.structures.pieces[sid]
			s["t"].origin.y += bouge[sid]
			s["noeud"].global_transform = s["t"]
	monde.interface.fondu("%s\nVille fondée le jour %d" % [f["nom"], monde.ciel.jour])
	Sons.jouer("objectif")


func appliquer(f: Dictionary) -> void:
	var c: Vector3 = f["centre"]
	var plan := monde.gen.fonder(f)
	var zone := Rect2(c.x - Generateur.BORD_FONDEE, c.z - Generateur.BORD_FONDEE, Generateur.BORD_FONDEE * 2, Generateur.BORD_FONDEE * 2)
	monde.terrain.rafraichir(true, false)
	monde.terrain.refaire_collision(zone)
	monde.terrain.refaire_herbe(c, Generateur.BORD_FONDEE)
	monde.paysage.faire_place()
	monde.nature.refaire(zone)
	# Personne ne reste sous terre ni suspendu en l'air
	for e: Entite in monde.entites.liste.values():
		if (multiplayer.is_server() or (e is Joueur and e.local)) and zone.has_point(Vector2(e.global_position.x, e.global_position.z)):
			e.global_position.y = maxf(monde.gen.hauteur(e.global_position.x, e.global_position.z) + 0.15, e.global_position.y - 1.5)
	var v: Ville = monde.get_node("Ville_" + f["id"])
	v.plan = plan
	monde.villes[f["id"]] = v
	v.construire(Callable())


## Les constructions du joueur suivent le nouveau sol. Une maison bouge d'un bloc : tout ce qui se tient reste ensemble.
func _pieces_a_deplacer(f: Dictionary) -> Dictionary:
	var c: Vector3 = f["centre"]
	var st := monde.structures
	var r := {}
	var groupe := {}             # sid -> déplacement de sa maison
	var gen := monde.gen
	var part := func(p: Vector3) -> float:
		return 1.0 - smoothstep(Generateur.PLAT_FONDEE, Generateur.BORD_FONDEE, Vector2(p.x - c.x, p.z - c.z).length())
	for sid: int in st.pieces:
		if groupe.has(sid) or DB.CONSTRUCTIONS[st.pieces[sid]["type"]]["accroche"] == "libre" or part.call(st.pieces[sid]["t"].origin) <= 0.0:
			continue
		var maison := {sid: true}
		var file := [sid]
		while not file.is_empty():
			var p: Dictionary = st.pieces[file.pop_back()]
			for k: int in st._voisins(p["type"], p["t"]):
				if not maison.has(k):
					maison[k] = true
					file.append(k)
		var dy := -INF
		for k: int in maison:
			var o: Vector3 = st.pieces[k]["t"].origin
			if DB.CONSTRUCTIONS[st.pieces[k]["type"]]["accroche"] == "fondation":
				dy = maxf(dy, lerpf(gen.hauteur(o.x, o.z), c.y, part.call(o)) + 0.2 - o.y)
		for k: int in maison:
			groupe[k] = dy if dy > -INF else 0.0
	for sid: int in st.pieces:
		var o: Vector3 = st.pieces[sid]["t"].origin
		if groupe.has(sid):
			r[sid] = groupe[sid]
		elif DB.CONSTRUCTIONS[st.pieces[sid]["type"]]["accroche"] == "libre" and part.call(o) > 0.0:
			var sol := gen.hauteur(o.x, o.z)
			var dy := (c.y - sol) * float(part.call(o))
			if o.y > sol + 0.12:              # posée sur un plancher : elle suit la maison
				for k: int in groupe:
					if Vector2(st.pieces[k]["t"].origin.x - o.x, st.pieces[k]["t"].origin.z - o.z).length() < Structures.G * 0.75:
						dy = groupe[k]
						break
			r[sid] = dy
	return r
