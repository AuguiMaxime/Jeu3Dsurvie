class_name Prison
extends Node3D
## La prison d'une ville et ses boîtes aux lettres. Un nœud « Prison » par Ville.
## Celui que les gardes abattent s'y réveille sans ses affaires ; elles l'attendent dans le coffre devant la grille.
## L'hôte décide ; les invités reçoivent la place, la porte et la liste de ceux qui ont des affaires au coffre.

const TAILLE := Vector2(5.4, 5.4)        # la même dans PlanVille.TAILLES
const GRILLE := 0.9                      # la grille coupe la prison en deux : cellule derrière, auvent devant
const COFFRE := Vector3(1.9, 0.05, 1.75)
const CELLULE := Vector3(0.0, 0.1, -0.9)
const ENTEND := 22.0                     # le gardien en ronde entend un crochetage raté
const VU := 13.0                         # un garde tourné vers la grille voit la serrure céder d'aussi loin
const AMENDE := 60                       # le moins qu'on paie pour sortir
const ACOMPTE := 100                     # ce qu'on peut verser d'avance dans la boîte aux lettres
const RANCON := 150                      # quand la dette ne compte pas : ville d'un joueur ou guerre
const BOITE_LOIN := 17.0                 # mètres devant la porte de la ville
const TREVE := 7.0                       # personne ne frappe celui qui vient payer
const SAUF_CONDUIT := 90.0               # secondes de tranquillité après avoir payé
const OUVERTE := -1.9                    # la porte de la cellule, grande ouverte
const PIERRE := ["brique", Color(0.60, 0.57, 0.52)]

var ville: Ville
var saisies := {}                        # joueur -> {cases, tenue}
var affaires: Array = []                 # joueurs dont les affaires sont au coffre
var recherches: Array = []               # joueurs que la ville pourchasse
var fermee := false
var gardien := -1                        # habitant de garde devant la cellule, tant qu'elle sert et qu'il fait jour
var boites: Array[Vector3] = []
var _place := {}                         # {x, z, rot}, en mètres autour du centre de la ville
var _racine: Node3D
var _porte: AnimatableBody3D
var _sans_treve := {}                    # joueur -> temps de jeu où la trêve revient
var _ronde := false
var _t := 0.0
var _nuit := false


# ============================================================ Où (hôte)

## Garde la place d'avant si rien n'a été bâti dessus, sinon en cherche une autre.
func demarrer(d: Dictionary) -> void:
	saisies = d.get("saisies", {})
	var p: Dictionary = d.get("place", {})
	ville.plan.prison = Rect2()
	if p.is_empty() or not _convient(p):
		p = _chercher()
	_installer.rpc(p, saisies.keys())


func exporter() -> Dictionary:
	return {"place": _place, "saisies": saisies}


func etat_pour_invite() -> Dictionary:
	return {"place": _place, "affaires": affaires, "fermee": fermee, "recherches": recherches}


func recevoir_etat(d: Dictionary) -> void:
	_installer(d["place"], d["affaires"])
	recherches = d["recherches"]
	if d["fermee"]:
		_fermer(true)


## Pas trop loin d'une porte de la ville : une fois dehors, il faut pouvoir filer.
func _chercher() -> Dictionary:
	var plan := ville.plan
	var choix := []
	for z in range(-int(plan.dz) + 6, int(plan.dz) - 5, 2):
		for x in range(-int(plan.dx) + 6, int(plan.dx) - 5, 2):
			var q := Vector2(x, z)
			choix.append([plan.portes.map(func(g): return absf(q.distance_to(g["pos"]) - 16.0)).min(), q])
	choix.sort_custom(func(a, b): return a[0] < b[0])
	for c: Array in choix:
		for k in 4:
			var p := {"x": c[1].x, "z": c[1].y, "rot": k * PI / 2}
			if _convient(p):
				return p
	return {}


func _convient(p: Dictionary) -> bool:
	var plan := ville.plan
	var habites := ville.etats.map(func(_e): return ["habitee", 1.0])
	if plan.empeche("prison", p["x"], p["z"], p["rot"], habites) != "":
		return false
	var r := PlanVille.rect_de("prison", p["x"], p["z"], p["rot"])
	var large := r.grow(0.5).merge(PlanVille.seuil(r, p["rot"], 2.6))
	for d in plan.decor:
		if d["solide"] and not d.get("retire", false) and large.grow(0.7).has_point(Vector2(d["x"], d["z"])):
			return false
	for g in plan.portes:
		if g["pos"].distance_to(r.get_center()) < 10.0:
			return false
	for c in plan.champs + [plan.cimetiere, plan.halle]:
		if c.has_area() and c.intersects(large):
			return false
	for q in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		var h := plan.monde(q)
		if absf(ville.monde.gen.hauteur(h.x, h.z) - h.y) > 0.5:
			return false
	for s: Dictionary in ville.monde.structures.pieces.values():
		if large.grow(1.6).has_point(plan.local(s["t"].origin)) and absf(s["t"].origin.y - plan.centre.y) < 4.0:
			return false
	return true


func existe() -> bool:
	return not _place.is_empty()


func _repere() -> Transform3D:
	return ville.plan.repere(_place)


func dans_cellule(p: Vector3) -> bool:
	if not existe():
		return false
	var q := _repere().affine_inverse() * p
	return absf(q.x) < TAILLE.x / 2 and q.z > -TAILLE.y / 2 and q.z < GRILLE and q.y > -1.0 and q.y < 3.0


## Ce que les habitants doivent contourner.
func emprises() -> Array[Rect2]:
	var r: Array[Rect2] = []
	if existe():
		var t := Transform2D(-_place["rot"], Vector2(_place["x"], _place["z"]))
		r.append(t * Rect2(-TAILLE.x / 2, -TAILLE.y / 2, TAILLE.x, TAILLE.y / 2 + GRILLE + 0.2))
	return r


# ============================================================ Construction (chez tout le monde)

@rpc("authority", "call_local", "reliable")
func _installer(p: Dictionary, a: Array) -> void:
	if ville.plan == null:
		return
	affaires = a
	_place = p
	ville.plan.prison = PlanVille.rect_de("prison", p["x"], p["z"], p["rot"]) if existe() else Rect2()
	if _racine:
		_racine.queue_free()
	_racine = Node3D.new()
	add_child(_racine)
	_porte = null
	if existe():
		_batir()
		# De la terre battue dessous : l'herbe n'y pousse pas
		if ville.plan._masque:
			ville.plan._remplir_sous(ville.plan._masque, ville.plan.prison.grow(1.0), Color(0, 1, 0))
			if ville._tex_sol:
				ville._tex_sol.update(ville.plan._masque)
		if not ville.monde.headless:
			ville.monde.terrain.refaire_herbe(_repere().origin, 6.0)
	_poser_boites()


func _batir() -> void:
	var corps := Node3D.new()
	_racine.add_child(corps)
	corps.global_transform = _repere()
	var m := Maillage.new()
	m.dehors = 1.0
	var l := TAILLE.x / 2
	var fond := -TAILLE.y / 2
	var prof := GRILLE - fond
	m.boite(["beton", Color(0.50, 0.47, 0.42)], Vector3(TAILLE.x, 0.12, TAILLE.y), Vector3(0, 0, 0), Vector3.ZERO, true)
	m.boite(PIERRE, Vector3(TAILLE.x, 2.9, 0.3), Vector3(0, 1.45, fond + 0.15), Vector3.ZERO, true)
	for c in [-1, 1]:
		m.boite(PIERRE, Vector3(0.3, 2.9, prof), Vector3(c * (l - 0.15), 1.45, fond + prof / 2), Vector3.ZERO, true)
		m.boite(Meubles.BOIS_FONCE, Vector3(0.18, 2.6, 0.18), Vector3(c * (l - 0.15), 1.3, TAILLE.y / 2 - 0.15), Vector3.ZERO, true)
	m.boite(["tuiles", Color(0.26, 0.24, 0.24), 0.3], Vector3(TAILLE.x + 0.5, 0.14, TAILLE.y + 0.5), Vector3(0, 2.92, 0), Vector3(deg_to_rad(4.0), 0, 0), true)
	m.boite(Meubles.BOIS_FONCE, Vector3(TAILLE.x, 0.2, 0.18), Vector3(0, 2.62, TAILLE.y / 2 - 0.15))
	# La grille, de chaque côté de la porte
	m.boite(Meubles.FER, Vector3(TAILLE.x - 0.6, 0.1, 0.08), Vector3(0, 2.45, GRILLE - 0.05))
	m.boite(PIERRE, Vector3(TAILLE.x - 0.6, 0.45, 0.2), Vector3(0, 2.7, GRILLE - 0.05), Vector3.ZERO, true)
	for c in [-1, 1]:
		for y in [0.3, 1.3]:
			m.boite(Meubles.FER, Vector3(l - 1.0, 0.06, 0.06), Vector3(c * (0.65 + (l - 0.95) / 2), y, GRILLE - 0.05))
		var x := 0.66
		while x < l - 0.3:
			m.cylindre(Meubles.FER, 0.028, 2.45, Vector3(c * x, 0.05, GRILLE - 0.05), true, 6)
			x += 0.2
	# Une paillasse, un seau, et le coffre des affaires saisies
	m.boite(Meubles.BOIS_FONCE, Vector3(2.0, 0.3, 0.85), Vector3(-1.25, 0.2, fond + 0.8), Vector3.ZERO, true)
	m.boite(["tissu", Color(0.42, 0.38, 0.28)], Vector3(1.9, 0.12, 0.78), Vector3(-1.25, 0.4, fond + 0.8))
	m.boite(["tissu", Color(0.50, 0.47, 0.40)], Vector3(0.35, 0.12, 0.6), Vector3(-1.95, 0.5, fond + 0.8))
	m.cylindre(Meubles.FER, 0.16, 0.32, Vector3(2.0, 0.06, fond + 0.7), false, 10, 0.2)
	m.boite(Meubles.BOIS, Vector3(1.0, 0.5, 0.6), COFFRE + Vector3(0, 0.25, 0), Vector3.ZERO, true)
	m.boite(Meubles.BOIS_FONCE, Vector3(1.06, 0.14, 0.66), COFFRE + Vector3(0, 0.56, 0))
	for x in [-0.32, 0.32]:
		m.boite(Meubles.FER, Vector3(0.07, 0.66, 0.68), COFFRE + Vector3(x, 0.31, 0))
	m.boite(Meubles.BOIS, Vector3(2.0, 0.5, 0.06), Vector3(0, 2.36, TAILLE.y / 2 - 0.03))
	ville._ajouter(m, corps)
	_porte = AnimatableBody3D.new()
	_porte.sync_to_physics = false
	_porte.collision_layer = 1
	_porte.collision_mask = 0
	corps.add_child(_porte)
	_porte.position = Vector3(-0.58, 0, GRILLE - 0.05)
	var b := Maillage.new()
	for k in 6:
		b.cylindre(Meubles.FER, 0.028, 2.3, Vector3(0.05 + k * 0.212, 0.08, 0), true, 6)
	for y in [0.3, 1.2, 2.2]:
		b.boite(Meubles.FER, Vector3(1.14, 0.07, 0.07), Vector3(0.58, y, 0))
	b.boite(Meubles.ACIER, Vector3(0.16, 0.24, 0.1), Vector3(1.03, 1.2, 0))
	b.solidifier(_porte)
	_porte.rotation.y = 0.0 if fermee else OUVERTE
	if ville.monde.headless:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = b.finir()
	mi.visibility_range_end = 90.0
	_porte.add_child(mi)
	_ecrire(corps, "PRISON", Vector3(0, 2.38, TAILLE.y / 2 + 0.02), 90)
	_ecrire(corps, "Affaires saisies", COFFRE + Vector3(0, 0.33, 0.36), 26)
	var f := Effets.flamme(0.5)
	corps.add_child(f)
	f.position = Vector3(-1.9, 1.95, GRILLE + 0.25)
	var lampe := OmniLight3D.new()
	lampe.light_color = Color(1.0, 0.72, 0.42)
	lampe.omni_range = 7.0
	lampe.light_energy = 1.3
	lampe.distance_fade_enabled = true
	lampe.distance_fade_begin = 35.0
	lampe.distance_fade_length = 12.0
	corps.add_child(lampe)
	lampe.position = Vector3(-1.6, 2.2, GRILLE + 0.5)


func _ecrire(parent: Node3D, texte: String, p: Vector3, taille: int, rot := 0.0) -> void:
	var n := Label3D.new()
	n.text = texte
	n.font = Style.police(700, true)
	n.font_size = taille
	n.pixel_size = 0.0045
	n.modulate = Color(0.93, 0.86, 0.70)
	n.outline_modulate = Color(0.10, 0.08, 0.06)
	n.outline_size = 12
	n.visibility_range_end = 50.0
	parent.add_child(n)
	n.position = p
	n.rotation.y = rot


## Une boîte sur le bord de la route, devant chaque porte, hors de portée des gardes.
func _poser_boites() -> void:
	boites.clear()
	var gen := ville.monde.gen
	for g in ville.plan.portes:
		var dehors := Vector2(sin(g["rot"]), cos(g["rot"]))
		var cote := Vector2(dehors.y, -dehors.x)
		var p := Vector3.INF
		for d: float in [BOITE_LOIN, 13.0, 9.0]:
			var q: Vector3 = ville.plan.monde(g["pos"] + dehors * d + cote * (ville.plan.ouverture / 2 + 0.8))
			q.y = gen.hauteur(q.x, q.z)
			if q.y > 0.4:
				p = q
				break
		if p == Vector3.INF:
			continue
		boites.append(p)
		var t := Transform3D(Basis(Vector3.UP, g["rot"]), p)
		var corps := Node3D.new()
		_racine.add_child(corps)
		corps.global_transform = t
		var m := Maillage.new()
		m.dehors = 1.0
		m.boite(Meubles.BOIS_FONCE, Vector3(0.14, 1.5, 0.14), Vector3(0, 0.55, 0), Vector3.ZERO, true)
		m.boite(["metal", Color(0.50, 0.12, 0.09)], Vector3(0.62, 0.5, 0.42), Vector3(0, 1.45, 0), Vector3.ZERO, true)
		m.boite(["metal", Color(0.36, 0.08, 0.06)], Vector3(0.70, 0.07, 0.50), Vector3(0, 1.73, 0))
		m.boite(["uni", Color(0.03, 0.03, 0.03)], Vector3(0.40, 0.05, 0.02), Vector3(0, 1.57, 0.212))
		m.boite(Meubles.BOIS, Vector3(1.7, 0.36, 0.05), Vector3(0, 2.05, 0))
		m.boite(Meubles.BOIS_FONCE, Vector3(0.10, 0.7, 0.08), Vector3(0, 1.95, -0.05))
		ville._ajouter(m, corps)
		if not ville.monde.headless:
			_ecrire(corps, "Payer la faction", Vector3(0, 2.05, 0.03), 36)
			_ecrire(corps, "Payer la faction", Vector3(0, 2.05, -0.10), 36, PI)


# ============================================================ Ce qu'on peut y faire (affichage chez le joueur)

func cible(p: Vector3, dir: Vector3, j: Joueur) -> Dictionary:
	if existe():
		if fermee and j.fiche.get("geole", "") == ville.plan.id:
			if (_repere().affine_inverse() * p).z > GRILLE - 1.5:
				return ville.monde.crochetage.usage(j, "serrure", ville.plan.id, "la serrure", "cellule")
			return {"genre": "geole", "id": ville.plan.id, "texte": "Payer ou attendre la nuit"}
		if j.ident in affaires:
			var v := _repere() * COFFRE - p
			v.y = 0
			if v.length() < 2.2 and (v.length() < 1.2 or dir.angle_to(v) < 0.9):
				return {"genre": "saisie", "id": ville.plan.id, "texte": "Reprendre tes affaires"}
	for b in boites:
		var v := b - p
		v.y = 0
		if v.length() < 2.6 and (v.length() < 1.2 or dir.angle_to(v) < 0.9):
			return {"genre": "offrande", "id": ville.plan.id, "texte": "Boîte aux lettres de %s" % ville.plan.nom}
	return {}


func a_la_boite(p: Vector3, loin := 4.0) -> bool:
	return boites.any(func(b: Vector3): return b.distance_to(p) < loin)


## Chez l'hôte.
func utiliser(j: Joueur, genre: String) -> void:
	var p := j.global_position
	match genre:
		"serrure":
			if detenu(j) and dans_cellule(p):
				_forcer(j)
		"geole":
			if detenu(j):
				_proposer(j)
		"saisie":
			if saisies.has(j.ident) and p.distance_to(_repere() * COFFRE) < 3.5:
				rendre(j)
		"offrande":
			if a_la_boite(p):
				_offrande(j)


# ============================================================ Enfermer et sortir (hôte)

func detenu(j: Joueur) -> bool:
	return fermee and j.fiche.get("geole", "") == ville.plan.id


func detenus() -> Array:
	return ville.monde.entites.joueurs().filter(detenu)


## Renvoie où il se réveille.
func enfermer(j: Joueur) -> Vector3:
	var f := j.fiche
	_saisir(j)
	f["geole"] = ville.plan.id
	j.en_cage = true
	if not fermee:
		_fermer.rpc(true)
	_nuit = ville.monde.ciel.nuit()
	_ronde = false
	_t = 0.0
	return _repere() * CELLULE


## Tout ce qu'il a, sur le dos compris, sauf sa bourse : elle peut payer sa sortie.
func _saisir(j: Joueur) -> void:
	var f := j.fiche
	var tenue := Tenue.portee(f)
	if Inventaire.est_vide(f["inv"]) and tenue.is_empty():
		return
	var s: Dictionary = saisies.get_or_add(j.ident, {"cases": [], "tenue": {}})
	s["cases"].append_array(f["inv"].filter(func(c): return c != null))
	for e: String in tenue:
		if s["tenue"].has(e):
			s["cases"].append({"id": tenue[e], "n": 1})
		else:
			s["tenue"][e] = tenue[e]
		f[e] = ""
	f["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	ville.monde.actions.maj_tenue(j)
	_affaires.rpc(saisies.keys())


## Il remet ce qu'il portait ; ce qui ne tient plus dans son sac est posé à côté.
func rendre(j: Joueur) -> void:
	var s: Dictionary = saisies[j.ident]
	saisies.erase(j.ident)
	_affaires.rpc(saisies.keys())
	var f := j.fiche
	var cases: Array = s["cases"]
	for e: String in s["tenue"]:
		if f[e] == "":
			f[e] = s["tenue"][e]
		else:
			cases.append({"id": s["tenue"][e], "n": 1})
	var trop := []
	for c: Dictionary in cases:
		var libre: int = f["inv"].find(null)
		if libre >= 0:
			f["inv"][libre] = c
		else:
			trop.append(c)
	if not trop.is_empty():
		ville.monde.entites.creer_sac(_repere() * Vector3(0, 0.1, 2.2), trop, "Sac de " + j.nom, true)
	var a := ville.monde.actions
	a.maj_tenue(j)
	a.maj_main(j)
	a.salir(j)
	a.prevenir(j, "Tu as repris tes affaires." if trop.is_empty() else "Tu as repris tes affaires. Ce qui ne tenait plus est dans un sac, à tes pieds.")


func _liberer(j: Joueur) -> void:
	j.fiche["geole"] = ""
	j.en_cage = false
	ville.monde.actions.salir(j)


## Si la serrure cède, la porte s'ouvre pour tous ceux qui sont dedans. Un garde qui regarde par là donne l'alerte.
func _forcer(j: Joueur) -> void:
	var temoin: Citoyen = null
	for c: Citoyen in ville._corps.values():
		if c.metier == "garde" and not c.mort and c.assomme <= 0.0 and c.etat != "dort" and c.global_position.distance_to(j.global_position) < VU and (c.sort == "combat" or c.fait_face(j)) and c.voit(j):
			temoin = c
	if not ville.monde.crochetage.tenter(j, "cellule", j.global_position):
		var g: Citoyen = ville._corps.get(gardien)
		if g and (temoin or g.global_position.distance_to(j.global_position) < ENTEND):       # il revient se planter devant
			ville.monde.actions.prevenir(j, "Le gardien a entendu, il te surveille de plus près. Attends sa prochaine ronde.")
			_ronde = false
			_t = 26.0
			if g.sort == "routine":
				ville.reprendre(g)
				g.attente = 0.0
		return
	var evades := detenus()
	for k: Joueur in evades:
		_liberer(k)
	_fermer.rpc(false)
	gardien = -1
	for k: Joueur in evades:
		if temoin:
			ville.monde.actions.prevenir(k, "%s t'a vu t'évader ! Cours !" % temoin.nom)
			ville._declarer_ennemi(k)
		else:
			ville.monde.actions.prevenir(k, "La serrure cède. Tes affaires sont dans le coffre, juste devant.")
			ville.monde.actions.prevenir(k, "Puis file accroupi ({accroupi}) : dans leur dos, les gardes ne te voient pas.")
	if temoin:
		ville._alerter(j.global_position, j)
		ville._appeler_gardes(j)


## Ce qu'il faut verser pour que la ville oublie.
func prix(j: Joueur) -> int:
	var s := ville.societe
	var f := ville.monde.factions
	if s.proprietaire != "" or f.en_guerre(j.ident, s.faction):
		return RANCON
	var d := f.dette(j.ident, s.faction)
	var r := f.relation(j.ident, s.faction)
	return maxi(maxi(d, ceili((Factions.HOSTILE + 1 - r) * Factions.DON) if d == 0 else 0), AMENDE)


## L'argent va à la faction, ou au trésor si la ville a un maître.
func _regler(j: Joueur) -> bool:
	var n := prix(j)
	if j.fiche["argent"] < n:
		ville.monde.actions.prevenir(j, "Il te manque %d %s." % [n - j.fiche["argent"], DB.MONNAIE])
		return false
	var s := ville.societe
	var f := ville.monde.factions
	ville.monde.commerce._payer(j, -n)
	s.tresor += n
	if s.proprietaire == "" and not f.en_guerre(j.ident, s.faction):
		f._recevoir(j, s.faction, n)
	ville.ennemis.erase(j.ident)
	ville._torts.erase(j.ident)
	Sons.jouer("vente", j.global_position)
	return true


func _proposer(j: Joueur) -> void:
	var a := ville.monde.actions
	var nuit := ville.monde.ciel.nuit()
	var choix := ["Payer %d %s et sortir (tu en as %d)" % [prix(j), DB.MONNAIE, j.fiche["argent"]]]
	if not nuit:
		choix.append("Dormir jusqu'à la nuit")
	choix.append("Rester là")
	ville.monde.annexes._attente[j.ident] = {"genre": "geole", "ville": ville.plan.id, "nuit": nuit}
	a.montrer_dialogue(j, "Prison de " + ville.plan.nom, ["La nuit, plus personne ne garde la cellule : la serrure se crochète sans témoin." if not nuit else "Il fait nuit, plus personne ne garde la cellule. C'est le moment de crocheter la serrure."], choix)


func repondre(j: Joueur, att: Dictionary, i: int) -> void:
	if not detenu(j):
		return
	if i == 0:
		if _regler(j):
			_liberer(j)
			_fermer.rpc(not detenus().is_empty())
			if fermee:             # un autre reste enfermé : lui seul passe la grille
				ville.monde.actions.teleporter(j, _repere() * Vector3(0, 0.2, 2.0))
			j.repit = ville.monde.temps_jeu + SAUF_CONDUIT
			ville.monde.actions.prevenir(j, "Tu es libre. Tes affaires sont dans le coffre, devant la grille." + (" La guerre continue : tu as %d secondes pour quitter la ville." % SAUF_CONDUIT if ville.ennemi_public(j) else ""))
	elif i == 1 and not att["nuit"]:
		_dormir(j)


## Le temps ne saute que si personne d'autre n'est debout.
func _dormir(j: Joueur) -> void:
	var monde := ville.monde
	if monde.ciel.nuit():
		return
	if monde.entites.joueurs().any(func(k: Joueur): return k.fiche.get("geole", "") == ""):
		monde.actions.prevenir(j, "Tes compagnons sont debout : le temps ne peut pas filer. Attends la nuit, paie, ou profite des rondes du gardien.")
		return
	monde.ciel.heure = Ciel.CREPUSCULE + 0.6
	monde.ciel.regler.rpc(monde.ciel.jour, monde.ciel.heure)
	for k in monde.entites.joueurs():
		k.fiche["pv"] = minf(k.fiche["pv"] + 60.0, k.fiche["pv_max"])
		k.pv = k.fiche["pv"]
		monde.actions.salir(k)
	_fondu.rpc()
	monde.enregistrer()


@rpc("authority", "call_local", "reliable")
func _fondu() -> void:
	ville.monde.interface.fondu("La nuit tombe...")


@rpc("authority", "call_local", "reliable")
func _fermer(oui: bool) -> void:
	if fermee == oui:
		return
	fermee = oui
	if _porte == null:
		return
	if oui:
		_porte.rotation.y = 0.0
	else:
		Sons.jouer("cage", _porte.global_position)
		create_tween().tween_property(_porte, "rotation:y", OUVERTE, 0.5)


@rpc("authority", "call_local", "reliable")
func _affaires(l: Array) -> void:
	affaires = l


@rpc("authority", "call_local", "reliable")
func _recherches(l: Array) -> void:
	recherches = l


## Il reprend la partie là où il l'avait laissée : dans sa cellule.
func revenir(j: Joueur) -> void:
	if not existe():
		_liberer(j)
		return
	j.en_cage = true
	if not fermee:
		_fermer.rpc(true)


# ============================================================ Le gardien (hôte)

## Une fois par seconde.
func battement() -> void:
	var l := ville.monde.entites.joueurs().filter(func(k): return ville.ennemi_public(k)).map(func(k): return k.ident)
	if l != recherches:
		_recherches.rpc(l)
	if not fermee:
		gardien = -1
		return
	var dedans := detenus()
	if dedans.is_empty():          # parti en pleine peine
		_fermer.rpc(false)
		return
	for j: Joueur in dedans:       # on lui donne du pain et de l'eau
		j.fiche["faim"] = maxf(j.fiche["faim"], 38.0)
		j.fiche["soif"] = maxf(j.fiche["soif"], 38.0)
	var nuit := ville.monde.ciel.nuit()
	if nuit and not _nuit:
		_dire("La nuit tombe, le gardien s'en va. Crochète la serrure, personne ne regarde.")
	elif _nuit and not nuit:
		_dire("Le jour se lève, un gardien revient devant la cellule.")
	_nuit = nuit
	if nuit:
		_relacher()
		return
	var g: Citoyen = ville._corps.get(gardien)
	if g == null or g.mort or g.assomme > 0.0:
		_relacher()
		_designer()
		return
	if g.sort != "routine":
		return
	_t -= 1.0
	if _t <= 0.0:
		_ronde = not _ronde
		_t = 20.0 if _ronde else 26.0
		if _ronde:
			_dire("Le gardien part faire sa ronde : c'est le moment.")
		ville.reprendre(g)
		g.attente = 0.0


func _dire(texte: String) -> void:
	for j: Joueur in detenus():
		ville.monde.actions.prevenir(j, texte)


func _relacher() -> void:
	if ville._corps.has(gardien):
		ville._corps[gardien].attente = 0.0
	gardien = -1


func _designer() -> void:
	var ici := _repere().origin
	var libres := ville._corps.values().filter(func(c): return c.metier == "garde" and not c.mort and c.assomme <= 0.0 and c.sort == "routine")
	if libres.is_empty():
		return
	libres.sort_custom(func(a, b): return a.global_position.distance_squared_to(ici) < b.global_position.distance_squared_to(ici))
	gardien = libres[0].id
	_ronde = false
	_t = 40.0
	ville.reprendre(libres[0])
	libres[0].attente = 0.0


## Où il se tient : devant la grille, ou plus loin, le dos tourné.
func poste() -> Dictionary:
	var q := Vector2(_place["x"], _place["z"])
	var devant := Vector2(sin(_place["rot"]), cos(_place["rot"]))
	if not _ronde:
		return ville._point(q + devant * 4.2, _place["rot"] + PI, "repos", 200.0)
	var loin: Array = ville.plan.rondes.duplicate()
	loin.sort_custom(func(a, b): return absf(a.distance_to(q) - 24.0) < absf(b.distance_to(q) - 24.0))
	var vers: Vector2 = loin[0]
	var dir := vers - q
	return ville._point(vers, atan2(dir.x, dir.y), "repos", 200.0)


# ============================================================ Boîte aux lettres (hôte)

## Elle ne sert qu'à payer : être pardonné, acheter la paix, ou se faire mieux voir de la faction.
func _offrande(j: Joueur) -> void:
	var s := ville.societe
	var a := ville.monde.actions
	var f := ville.monde.factions
	if s.proprietaire == j.ident:
		a.prevenir(j, "La boîte aux lettres de ta ville. Les étrangers y paient pour se faire pardonner ; l'argent va au trésor.")
		return
	var texte := ""
	var offres := []             # {quoi, n, texte}
	if s.proprietaire != "":
		if not ville.ennemi_public(j):
			a.prevenir(j, "Personne ne t'en veut ici.")
			return
		texte = "Cette ville a un maître. Paie son trésor, et les gardes oublieront ton visage."
		offres = [{"quoi": "pardon", "n": prix(j), "texte": "Payer %d : être pardonné"}]
	else:
		var r := f.relation(j.ident, s.faction)
		texte = "%s. Relation : %+d (%s)." % [Factions.FACTIONS[s.faction]["nom"], r, f.statut(j.ident, s.faction)]
		if f.en_guerre(j.ident, s.faction):
			texte += "\nVous êtes en guerre. Paie, et ils poseront les armes."
			offres = [{"quoi": "paix", "n": f.prix_paix(j.ident, s.faction), "texte": "Payer %d : faire la paix"}]
		elif ville.ennemi_public(j) or f.dette(j.ident, s.faction) > 0:
			var n := prix(j)
			texte += "\nPaie ce que tu leur dois, et ils te laisseront tranquille."
			offres = [{"quoi": "pardon", "n": n, "texte": "Payer %d : ne plus être hostile" if ville.ennemi_public(j) else "Payer %d : effacer ma dette"}]
			if n > ACOMPTE:
				offres.append({"quoi": "don", "n": ACOMPTE, "texte": "Payer %d d'avance"})
		elif r >= 100:
			a.prevenir(j, "%s : ils ne peuvent pas t'aimer davantage." % Factions.FACTIONS[s.faction]["nom"])
			return
		else:
			for p: int in [5, 10, 25]:
				offres.append({"quoi": "don", "n": int(p * Factions.DON), "texte": "Payer %d : relation +" + str(p)})
	texte += "\nTu as %d %s." % [j.fiche["argent"], DB.MONNAIE]
	ville.monde.annexes._attente[j.ident] = {"genre": "boite", "ville": ville.plan.id, "offres": offres}
	a.montrer_dialogue(j, "Boîte aux lettres de " + ville.plan.nom, [texte], offres.map(func(o): return o["texte"] % o["n"]) + ["Partir"])


func repondre_boite(j: Joueur, offres: Array, i: int) -> void:
	if i < 0 or i >= offres.size() or not a_la_boite(j.global_position):
		return
	var o: Dictionary = offres[i]
	var a := ville.monde.actions
	var f := ville.monde.factions
	var s := ville.societe
	if j.fiche["argent"] < o["n"]:
		a.prevenir(j, "Il te manque %d %s." % [o["n"] - j.fiche["argent"], DB.MONNAIE])
		return
	match o["quoi"]:
		"pardon":
			if prix(j) != o["n"]:          # le prix a changé entre-temps
				_offrande(j)
			elif _regler(j):
				a.prevenir(j, "%s te pardonne." % ville.plan.nom)
		"paix":
			if f.en_guerre(j.ident, s.faction) and f.payer_la_paix(j, s.faction):
				s.tresor += o["n"]
				ville.ennemis.erase(j.ident)
				ville._torts.erase(j.ident)
				Sons.jouer("vente", j.global_position)
		"don":
			if s.proprietaire != "":
				return
			ville.monde.commerce._payer(j, -o["n"])
			s.tresor += o["n"]
			f._recevoir(j, s.faction, o["n"])
			Sons.jouer("vente", j.global_position)
			var reste := f.dette(j.ident, s.faction)
			a.prevenir(j, "Il reste %d %s à payer." % [reste, DB.MONNAIE] if reste > 0 else "%s : relation %+d." % [Factions.FACTIONS[s.faction]["nom"], f.relation(j.ident, s.faction)])


## Près de la boîte, on ne frappe pas celui qui ne frappe pas.
func treve(j: Joueur) -> bool:
	return a_la_boite(j.global_position, TREVE) and ville.monde.temps_jeu >= _sans_treve.get(j.ident, 0.0)


func rompre_treve(j: Joueur) -> void:
	_sans_treve[j.ident] = ville.monde.temps_jeu + 90.0
