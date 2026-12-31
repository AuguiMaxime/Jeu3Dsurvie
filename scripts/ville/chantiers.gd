class_name Chantiers
extends Node3D
## Ce que le propriétaire bâtit dans sa ville : maisons, ateliers, champs et étals. Un par Ville, nommé « Chantiers ».
## L'hôte vérifie et décide ; chacun construit la même chose chez soi à partir de la même fiche.

const PORTEE := 26.0             # distance maximale pour poser
const PRES := 2.6                # distance d'un mur pour aider au chantier
const MAX_BATIMENTS := 40
const MAX_PARCELLES := 24

var ville: Ville
var ajouts: Array = []           # bâtiments ajoutés, dans l'ordre : {type, x, z, rot, g}
var parcelles: Array = []        # champs et étals : {pid, genre, x, z, rot}
var _noeuds := {}                # pid -> ce qu'on voit
var _suivant := 1
var _aides := {}                 # joueur -> instant du dernier coup de main


## Bâtiment, champ ou étal : son nom dans le plan.
static func genre_de(type: String) -> String:
	return DB.BATISSES[type].get("plan", type)


# ============================================================ Demandes du joueur

@rpc("any_peer", "call_local", "reliable")
func batir(type: String, x: float, z: float, quart: int) -> void:
	var a := ville.monde.actions
	var j := a._joueur()
	if j == null or j.mort or ville.plan == null or not DB.BATISSES.has(type) or type == "fonder" or not is_finite(x) or not is_finite(z):
		return
	var non := empeche(type, x, z, quart, j)
	if non == "" and ville.plan.monde(Vector2(x, z)).distance_to(j.global_position) > PORTEE + 6.0:
		non = "C'est trop loin."
	if non != "":
		a.prevenir(j, non)
		return
	var cout: Dictionary = DB.BATISSES[type]["cout"]
	a._maj_base(j)
	if not Actions.payable(j.fiche, cout):
		a.prevenir(j, "Il manque des ressources.")
		return
	a._payer(j, cout)
	var genre := genre_de(type)
	x = snappedf(x, 0.5)
	z = snappedf(z, 0.5)
	if PlanVille.TAILLES.has(genre):
		_ajouter_parcelle.rpc({"pid": _suivant, "genre": genre, "x": x, "z": z, "rot": quart * PI / 2})
	else:
		var r := PlanVille.rect_de(genre, x, z, quart * PI / 2)
		for i in ville.societe.lots.size():        # un vieux terrain à bâtir laisse la place
			if ville.etats[i][0] == "libre" and ville.plan._emprise(ville.plan.terrains[i]).grow(0.9).intersects(r):
				_raser_lot(i)
		_ajouter_batiment.rpc({"type": genre, "x": x, "z": z, "rot": quart * PI / 2, "g": randi() % 1000000})
		a.prevenir(j, "Le chantier est ouvert. Approche-toi et maintiens {interagir} pour aider ; les maçons et les blobs avancent aussi.")
	a.gagner(j, "artisanat", 8.0)
	a.evenement(j, "batir_ville", genre, 1)
	a.salir(j)
	ville.monde.entites.montrer_action(j, "utiliser")


## Tout ce qui interdit de bâtir là, ou "". Tourne aussi chez le joueur, qui ne sait pas toujours à qui est la ville.
func empeche(type: String, x: float, z: float, quart: int, j: Joueur) -> String:
	if ville.societe and not ville.est_chez_lui(j):
		return "Tu ne peux bâtir que dans une ville à toi."
	var genre := genre_de(type)
	if PlanVille.TAILLES.has(genre):
		if parcelles.size() >= MAX_PARCELLES:
			return "La ville n'a plus de bras pour une parcelle de plus."
	elif ajouts.size() >= MAX_BATIMENTS:
		return "La ville est pleine : démolis d'abord un bâtiment."
	var rot := quart * PI / 2
	var non := ville.plan.empeche(genre, x, z, rot, ville.etats)
	if non != "":
		return non
	var r := PlanVille.rect_de(genre, x, z, rot).grow(0.4)
	for s: Dictionary in ville.monde.structures.pieces.values():
		var q := ville.plan.local(s["t"].origin)
		if r.grow(0.8).has_point(q):
			return "Une construction gêne : démolis-la d'abord."
	for c in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center()]:
		var p := ville.plan.monde(c)
		if absf(ville.monde.gen.hauteur(p.x, p.z) - p.y) > 0.4:
			return "Le terrain n'est pas assez plat ici."
	return ""


## Bâtiment en chantier contre lequel se tient ce point, ou -1.
func a_cote(p: Vector3) -> int:
	var q := ville.plan.local(p)
	for i in ville.etats.size():
		if ville.etats[i][0] == "chantier" and ville.plan._emprise(ville.plan.terrains[i]).grow(PRES).has_point(q):
			return i
	return -1


## Un coup de main : chacun peut aider, même dans une ville qui n'est pas la sienne.
func aider(j: Joueur, i: int) -> void:
	var s := ville.societe
	if i < 0 or i >= s.lots.size() or s.lots[i]["etat"] != "chantier" or not ville.plan._emprise(ville.plan.terrains[i]).grow(PRES + 1.5).has_point(ville.plan.local(j.global_position)):
		return
	var t := Time.get_ticks_msec() / 1000.0
	if t - _aides.get(j.ident, -10.0) < 1.6:
		return
	_aides[j.ident] = t
	s.batir_un_peu(i, 1.0 if ville.monde.illimite else 0.2 * (1.0 + j.niveau("artisanat") * 0.02), ville.monde.ciel.jour)
	ville.monde.entites.montrer_action(j, "attaque")
	_coup.rpc(j.global_position + j.avant())
	ville.monde.actions.gagner(j, "artisanat", 6.0)
	j.fiche["faim"] = maxf(j.fiche["faim"] - 1.0, 0.0)
	j.fiche["soif"] = maxf(j.fiche["soif"] - 1.5, 0.0)
	if not ville.est_chez_lui(j) and s.proprietaire == "":
		ville.monde.factions.changer(j.ident, s.faction, 1)
	ville._appliquer()
	if s.lots[i]["etat"] == "habitee":
		ville.monde.actions.prevenir(j, "%s : c'est terminé !" % ville.plan.terrains[i]["nom"])
	ville.monde.actions.salir(j)


@rpc("authority", "call_local", "unreliable")
func _coup(p: Vector3) -> void:
	if ville.plan and ville.monde.charge:
		ville.monde.effets.eclats(p + Vector3.UP, Color(0.5, 0.36, 0.22), 12)
		Sons.jouer("construction", p)


# ============================================================ Démolir

## Ce que vise le joueur dans la ville : {genre: "lot" ou "parcelle", id, nom}, ou rien.
func vise(p: Vector3) -> Dictionary:
	if ville.plan == null or not ville.contient(p):
		return {}
	var q := ville.plan.local(p)
	for x: Dictionary in parcelles:
		if PlanVille.rect_de(x["genre"], x["x"], x["z"], x["rot"]).grow(0.3).has_point(q):
			return {"genre": "parcelle", "id": x["pid"], "nom": {"champ": "Le champ", "citerne": "Le récolteur d'eau"}.get(x["genre"], "L'étal")}
	for i in ville.etats.size():
		if ville.etats[i][0] != "rien" and ville.plan._emprise(ville.plan.terrains[i]).grow(0.5).has_point(q):
			return {"genre": "lot", "id": i, "nom": ville.plan.terrains[i]["nom"]}
	return {}


@rpc("any_peer", "call_local", "reliable")
func demolir(genre: String, id: int) -> void:
	var a := ville.monde.actions
	var j := a._joueur()
	if j == null or j.mort or ville.plan == null or not ville.contient(j.global_position, 10.0):
		return
	if ville.societe.proprietaire != j.ident:
		a.prevenir(j, "Seul le maître de la ville peut démolir ses bâtiments.")
		return
	var type := ""
	if genre == "parcelle":
		for x: Dictionary in parcelles:
			if x["pid"] == id:
				type = x["genre"]
		if type == "":
			return
		_retirer_parcelle.rpc(id)
	else:
		if id < 0 or id >= ville.societe.lots.size() or ville.etats[id][0] == "rien":
			return
		type = ville.plan.terrains[id]["type"]
		if type == "mairie":
			a.prevenir(j, "La mairie ne se démolit pas : sans elle, plus de ville.")
			return
		if ville.maitres.has(id) and ville.maitres[id][0] != j.ident:
			a.prevenir(j, "Cette maison est à %s." % ville.maitres[id][1])
			return
		if ville.batiment_a(j.global_position) == id:
			a.prevenir(j, "Sors d'abord du bâtiment.")
			return
		var etat: String = ville.etats[id][0]
		if type == "entrepot" and not _vider_grenier(id):
			a.prevenir(j, "C'est le grenier d'origine : la ville garde tout là-dedans.")
			return
		_raser_lot(id)
		ville._appliquer()
		ville.societe._loger()
		if etat == "libre":
			return
	a.prevenir(j, "C'est démoli. Tu récupères la moitié des matériaux.")
	var cout: Dictionary = DB.BATISSES[type]["cout"]
	for o: String in cout:
		if cout[o] / 2 > 0:
			var reste := ville.societe.deposer(o, cout[o] / 2)
			if reste > 0:
				a.donner(j, o, reste, false)


## Avant de raser un grenier ajouté, son contenu rejoint les autres réserves ; le trop-plein reste par terre.
func _vider_grenier(i: int) -> bool:
	var rang := 0
	for k in i:
		rang += int(ville.plan.terrains[k]["type"] == "entrepot")
	if not ville.societe.fondee:
		rang -= 1
	if rang < 0:
		return false
	var perdu := []
	for k in range(Societe.COFFRES + rang * 5, Societe.COFFRES + rang * 5 + 5):
		perdu += ville.societe.coffres[k].filter(func(o): return o != null)
		ville.societe.coffres[k] = []
	var reste := Inventaire.vide(120)
	for o: Dictionary in perdu:
		if Inventaire.singuliere(o):    # une pièce usée ne redevient pas neuve, une rare reste rare
			Inventaire.transferer([o], 0, reste)
			continue
		var n := ville.societe.deposer(o["id"], o["n"])
		if n > 0:
			Inventaire.ajouter(reste, o["id"], n)
	if not Inventaire.est_vide(reste):
		ville.monde.entites.creer_sac(ville.plan.repere(ville.plan.terrains[i]) * Vector3(0, 0.3, ville._plans[i].p / 2 + 2.0), reste, "Réserves du grenier")
	return true


func _raser_lot(i: int) -> void:
	var l: Dictionary = ville.societe.lots[i]
	l["etat"] = "rien"
	l["avance"] = 0.0
	ville.societe.changes.append(i)
	for k: String in ville._places.keys():
		if k.begins_with("%d:" % i):
			ville._places.erase(k)
	for c: Citoyen in ville._corps.values():
		if c.lieu == i or c.but.get("lieu", -1) == i:
			c.etat = "repos"
			c.lieu = -1
			c.but = {}
			c.chemin = PackedVector3Array()
			c.position.y = ville.plan.centre.y + 0.03
	ville.monde.effets.eclats.call_deferred(ville.plan.monde(ville.plan._emprise(ville.plan.terrains[i]).get_center(), 1.5), Color(0.6, 0.55, 0.5), 60)
	ville.retracer()


# ============================================================ Chez tout le monde

@rpc("authority", "call_local", "reliable")
func _ajouter_batiment(a: Dictionary) -> void:
	if ville.plan and ville.monde.charge:
		_poser_batiment(a)
		if ville.societe:
			ville.societe.ajouter_lot(ville.plan.terrains[-1])
			ville.societe.agrandir_reserves(ville.plan.terrains)
			ville.retracer()


func _poser_batiment(a: Dictionary) -> void:
	ajouts.append(a)
	var i := ville.plan.ajouter_terrain(a["type"], a["x"], a["z"], a["rot"], a["g"])
	ville._plans.append(Batiment.creer(ville.plan.terrains[i]))
	ville._batis.append(null)
	ville.portes.append(null)
	ville.etats.append(["chantier", 0.0])
	if ville.dressee == 2:
		ville._poser(i)
	_apres_travaux(ville.plan._emprise(ville.plan.terrains[i]))


func _apres_travaux(r: Rect2) -> void:
	ville.debarrasser()
	if ville._tex_sol:
		ville._tex_sol.update(ville.plan.image_sol())
	if not ville.monde.headless and ville.monde.charge:
		ville.monde.terrain.refaire_herbe(ville.plan.monde(r.get_center()), r.size.length() / 2 + 3.0)


@rpc("authority", "call_local", "reliable")
func _ajouter_parcelle(x: Dictionary) -> void:
	if ville.plan and ville.monde.charge:
		parcelles.append(x)
		_suivant = maxi(_suivant, x["pid"] + 1)
		_regler()
		_montrer(x)
		_apres_travaux(PlanVille.rect_de(x["genre"], x["x"], x["z"], x["rot"]))


@rpc("authority", "call_local", "reliable")
func _retirer_parcelle(pid: int) -> void:
	for x: Dictionary in parcelles:
		if x["pid"] == pid:
			var r := PlanVille.rect_de(x["genre"], x["x"], x["z"], x["rot"])
			parcelles.erase(x)
			if _noeuds.has(pid):
				_noeuds[pid].queue_free()
				_noeuds.erase(pid)
			if x["genre"] == "champ":
				ville.plan.rendre_a_la_terre(r)
				ville.oublier_champ("p%d" % pid)
			_regler()
			_apres_travaux(r)
			return


## Le plan, les étals du marché et les bras nécessaires suivent les parcelles.
func _regler() -> void:
	ville.plan.regler_parcelles(parcelles)
	ville.etals.clear()
	for e in ville.plan.etals:
		ville.etals.append(Transform3D(Basis(Vector3.UP, e["rot"]), ville.plan.monde(e["pos"], 0.04)))
	if ville.societe:
		ville.societe.compter_parcelles(parcelles)
		ville.societe.reprendre_comptoirs(ville.plan)
		ville.societe._tenir_comptoirs()
		ville.retracer()
	# Un étal en moins décale les suivants : leur marchandise change
	for x: Dictionary in parcelles:
		if x["genre"] == "etal" and _noeuds.has(x["pid"]) and _noeuds[x["pid"]].get_meta("commerce", "") != _commerce(x):
			_noeuds[x["pid"]].queue_free()
			_montrer(x)


## Ce qui se vend à cet étal.
func _commerce(x: Dictionary) -> String:
	for b in ville.plan.boutiques():
		if b["pos"].distance_to(Vector2(x["x"], x["z"])) < 0.1:
			return b["genre"]
	return Boutiques.ETALS[0]


func _montrer(x: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	_noeuds[x["pid"]] = n
	if x["genre"] == "etal":
		var m := Maillage.new()
		m.dehors = 1.0
		var t := Transform3D(Basis(Vector3.UP, x["rot"]), ville.plan.monde(Vector2(x["x"], x["z"]), 0.04)).translated_local(Vector3(0, 0, -0.45))
		n.set_meta("commerce", _commerce(x))
		ville._etal(m, n, t, _commerce(x))
		# Une toile tendue : l'étal est en plein air
		for q: Vector3 in [Vector3(-1.3, 2.5, 1.6), Vector3(1.3, 2.5, 1.6), Vector3(-1.3, 2.1, -0.6), Vector3(1.3, 2.1, -0.6)]:
			m.boite(Meubles.BOIS_FONCE, Vector3(0.09, q.y, 0.09), Vector3(q.x, q.y / 2, q.z), Vector3.ZERO, false, t)
		m.boite(["tissu", [Color(0.55, 0.20, 0.14), Color(0.25, 0.36, 0.38), Color(0.55, 0.45, 0.22)][x["pid"] % 3]], Vector3(2.8, 0.04, 2.55), Vector3(0, 2.33, 0.5), Vector3(-0.18, 0, 0), false, t)
		ville._ajouter(m, n)
		return
	if x["genre"] == "citerne":
		var m := Maillage.new()
		m.dehors = 1.0
		_citerne(m, Transform3D(Basis(Vector3.UP, x["rot"]), ville.plan.monde(Vector2(x["x"], x["z"]), 0.03)))
		ville._ajouter(m, n)
		return
	ville.planter("p%d" % x["pid"], PlanVille.rect_de("champ", x["x"], x["z"], x["rot"]))


## Récolteur d'eau : une grande cuve de bois sous un entonnoir de toile, et un robinet.
static func _citerne(m: Maillage, t: Transform3D) -> void:
	for a: float in [-0.9, 0.9]:
		for b: float in [-0.9, 0.9]:
			m.boite(Meubles.BOIS_FONCE, Vector3(0.12, 2.7, 0.12), Vector3(a * 1.35, 1.35, b * 1.35), Vector3.ZERO, false, t)
	m.cylindre(Meubles.BOIS, 0.95, 1.35, t * Vector3(0, 0.25, 0), true, 16, 0.88)
	m.cylindre(["uni", Color(0.13, 0.25, 0.30)], 0.8, 0.02, t * Vector3(0, 1.5, 0), false, 16)
	for y: float in [0.45, 1.3]:
		m.cylindre(["metal", Color(0.22, 0.20, 0.18)], 0.975, 0.08, t * Vector3(0, y, 0), false, 16)
	m.cylindre(Meubles.BOIS_FONCE, 1.0, 0.25, t * Vector3(0, 0, 0), false, 8)
	m.boite(["metal", Color(0.45, 0.36, 0.16)], Vector3(0.07, 0.07, 0.25), Vector3(0, 0.55, 1.0), Vector3.ZERO, false, t)
	for k in 4:
		var b := t * Transform3D(Basis(Vector3.UP, k * PI / 2), Vector3.ZERO)
		var coins := [b * Vector3(-1.25, 2.7, 1.25), b * Vector3(1.25, 2.7, 1.25), b * Vector3(0.12, 1.85, 0.12), b * Vector3(-0.12, 1.85, 0.12)]
		m.polygone(["tissu", Color(0.42, 0.47, 0.44)], coins)
		coins.reverse()
		m.polygone(["tissu", Color(0.36, 0.40, 0.38)], coins)


# ============================================================ Sauvegarde et arrivée d'un joueur

func exporter() -> Dictionary:
	return {"ajouts": ajouts.duplicate(true), "parcelles": parcelles.duplicate(true)}


func importer(d: Dictionary) -> void:
	for a: Dictionary in d.get("ajouts", []):
		_poser_batiment(a)
		if ville.societe:
			ville.societe.decrire_lot(ville.plan.terrains[-1])
	parcelles = d.get("parcelles", []).duplicate(true)
	for x: Dictionary in parcelles:
		_suivant = maxi(_suivant, x["pid"] + 1)
		_montrer(x)
		if x["genre"] == "champ":
			ville.plan._debarrasser(PlanVille.rect_de("champ", x["x"], x["z"], x["rot"]))
	_regler()
	ville.debarrasser()
