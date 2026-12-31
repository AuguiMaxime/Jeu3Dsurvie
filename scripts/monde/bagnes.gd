class_name Bagnes
extends Node
## Camps d'esclaves : un par faction, et deux tenus par des pillards. Qui est abattu par des brigands ou des soldats s'y réveille, une pioche en main.
## Il travaille aux ordres des gardes, ou il est battu. Il s'échappe, soulève les autres esclaves ou abat les gardes ;
## ses affaires l'attendent dans une malle, dehors. Un camp vidé se repeuple quelques jours plus tard. L'hôte décide.
## La place des camps est choisie une fois par partie, là où rien n'est posé : la carte et ses numéros ne changent pas.
## Une carte de l'éditeur retient ses propres camps (Retouches.bagnes) : place, propriétaire, et « sans », les pièces enlevées.

const CAMPS := [["libres", "Carrière des Libres", "hauteroche"], ["givre", "Bagne du Givre", "blanchecombe"], ["sables", "Mines des Sables", "ocreval"], ["vase", "Fosse de la Vase", "noiretang"],
	["loups", "La Laisse", "libres_2"], ["veilleurs", "La Veille Blanche", "givre_2"], ["rouges", "La Forge Rouge", "sables_2"], ["brume", "Les Enchaînés", "vase_2"],
	["pillards", "Le Trou", "repaire_0"], ["pillards", "La Casse", "repaire_4"]]
const RAYON := 17.0                      # celui de la palissade
const DEHORS := 19.5                     # au-delà, on est sorti
const GARDES := 5
const ESCLAVES := 6
const APPARAIT := 150.0
const DISPARAIT := 220.0
const RETOUR := [3.0, 5.0]               # jours de jeu avant qu'un camp vidé soit repeuplé
const COUPS := 8                         # coups de pioche avant d'aller porter les pierres
const DELAIS := {"miner": 80.0, "porter": 35.0, "appel": 25.0, "repos": 14.0}      # secondes
const PV_REVEIL := 45.0
const PV_ROSSE := 25.0                   # on ne bat plus celui qui tombe
const VUE := 24.0
const TRAQUE := 85.0                     # plus loin du camp, ils laissent filer
const CHANCE := 0.35                     # qu'un esclave accepte de se révolter

# Dans le repère du camp : x à droite, z vers la porte
const FILONS := [Vector2(-9.5, -9.0), Vector2(-4.8, -12.4), Vector2(0.6, -13.2), Vector2(6.0, -11.8), Vector2(10.4, -7.8), Vector2(12.8, -1.8)]
const TAS := Vector2(4.6, 5.0)
const FEU := Vector2(-1.5, 3.0)
const REVEIL := Vector2(-8.0, -1.0)
const MALLE := Vector2(17.5, 16.0)       # dehors, loin de la porte
const POSTES := [Vector2(-3.4, 15.2), Vector2(3.4, 15.2), Vector2(1.0, -5.0), Vector2(-7.0, -4.5), Vector2(7.4, -1.0)]
const VEILLE := [Vector2(-3.4, 15.2), Vector2(3.4, 15.2), Vector2(1.0, -3.0), Vector2(-3.4, 4.4), Vector2(0.4, 4.6)]      # la nuit, deux d'entre eux dorment près du feu
const DORMEURS := 3                      # à partir de ce rang, on dort la nuit
const PORTE := 0.26                      # demi-ouvertures, en radians
const BRECHE := [-2.35, 0.13]

const PAROLES := ["Ne les regarde pas dans les yeux.", "J'ai arrêté de compter les jours. Puis j'ai arrêté de compter.", "Ils gardent nos affaires dans une malle, dehors, à droite de la porte.",
	"Au fond, il manque un pieu à la palissade. Personne n'a jamais osé.", "La nuit, deux des gardes dorment près du feu.", "Tape sur la pierre, pas trop fort. Il faut tenir longtemps."]
const REFUS := ["Tais-toi. Tu vas nous faire tuer.", "Avec quoi ? Une pioche et du courage ?", "Le dernier qui a essayé est sous le tas de pierres."]
const ACCORDS := ["D'accord. Fais-moi signe et je frappe.", "J'attendais que quelqu'un le dise. J'en suis.", "Plutôt mourir debout. Compte sur moi."]

var monde: Monde
var etats := {}                          # id -> {gardes, esclaves, retour, saisies : joueur -> {cases, tenue}}
var journal := {}                        # éditeur : ce que les camps ont changé (voir defaire)
var _effectifs := {}
var malles := {}                         # id -> joueurs dont les affaires y sont ; connu des invités
var _vifs := {}                          # id -> {g: gardes présents, e: esclaves présents, punis, rebelles, fuyards, dit}
var _agresseurs := {}                    # joueur -> [faction, quand]
var _bruit_ordre := {}                   # joueur -> secondes avant le prochain ordre
var _t := 0.0


# ============================================================ Où (au chargement)

## Choisit la place des camps : terrain plat, loin de tout ce qui est posé, dessiné ou bâti. pris : Vector3(x, z, rayon).
static func choisir(gen: Generateur, pris: Array) -> Array:
	if not gen is GenerateurMonde:
		return []
	var al := RandomNumberGenerator.new()
	al.seed = hash([gen.graine, "bagnes"])
	var genes: Array = pris.duplicate()
	for b: Dictionary in gen.batiments + gen.tours:
		genes.append(Vector3(b["pos"].x, b["pos"].z, 16.0))
	for l: Array in [gen.decors, gen.caisses, gen.presences, gen.vehicules_poses, gen.entrees]:
		for d: Dictionary in l:
			genes.append(Vector3(d["pos"].x, d["pos"].z, 30.0 if d.has("source") else 6.0))
	if gen.retouches:
		for p: Array in gen.retouches.plantes:
			genes.append(Vector3(p[2], p[3], 12.0))
		for c: Vector2i in gen.retouches.arraches:
			genes.append(Vector3(c.x / 4.0, c.y / 4.0, 4.0))
		for c: String in gen.retouches.retires:
			genes.append(Vector3(c.get_slice(":", 1).to_float() / 4.0, c.get_slice(":", 2).to_float() / 4.0, 12.0))
	var cases := {}                      # case de 64 m -> ce qui y gêne
	for q: Vector3 in genes:
		cases.get_or_add(Vector2i(floori(q.x / 64.0), floori(q.y / 64.0)), []).append(q)
	var r := []
	for i in CAMPS.size():
		var c: Array = CAMPS[i]
		var a := Vector3.INF
		for l: Dictionary in gen.lieux:
			if l.get("id", "") == c[2]:
				a = l["pos"]
		if a == Vector3.INF:
			continue
		var p := _site(gen, al, Vector2(a.x, a.z), cases, r)
		if p != Vector3.INF:
			r.append({"id": "bagne_%d" % i, "nom": c[1], "faction": c[0], "pos": p, "rot": al.randf() * TAU})
	return r


static func _site(gen: Generateur, al: RandomNumberGenerator, autour: Vector2, cases: Dictionary, deja: Array) -> Vector3:
	var mieux := Vector3.INF
	var note := 7.0                      # dénivelé le plus fort qu'on accepte
	for essai in 500:
		var p := autour + Vector2.from_angle(al.randf() * TAU) * al.randf_range(170.0, 520.0 + essai)
		if p.length() > gen.demi * 0.85 or deja.any(func(d): return Vector2(d["pos"].x, d["pos"].z).distance_to(p) < 260.0):
			continue
		var bas := gen.hauteur(p.x, p.y)
		var haut := bas
		var libre := gen.route_en(p.x, p.y) < 0.1
		for k in 24:
			var q := p + Vector2.from_angle(k * TAU / 12) * (24.0 if k < 12 else 12.0)
			var h := gen.hauteur(q.x, q.y)
			bas = minf(bas, h)
			haut = maxf(haut, h)
			libre = libre and gen.route_en(q.x, q.y) < 0.1 and not _retouche(gen, q)
		if not libre or bas < 1.0 or haut - bas >= note:
			continue
		if gen.lieux.any(func(l): return Vector2(l["pos"].x, l["pos"].z).distance_to(p) < l["rayon"] + 62.0):
			continue
		var c := Vector2i(floori(p.x / 64.0), floori(p.y / 64.0))
		for z in range(c.y - 1, c.y + 2):
			for x in range(c.x - 1, c.x + 2):
				libre = libre and not cases.get(Vector2i(x, z), []).any(func(g: Vector3): return Vector2(g.x, g.y).distance_to(p) < g.z + 25.0)
		if libre:
			note = haut - bas
			mieux = Vector3(p.x, gen.hauteur(p.x, p.y), p.y)
			if note < 1.5:
				break
	return mieux


## Le relief ou le sol a-t-il été dessiné à la main ici ?
static func _retouche(gen: GenerateurMonde, q: Vector2) -> bool:
	if gen.retouches == null:
		return false
	if gen.peint and gen.peint.en(q.x, q.y) > 0:
		return true
	var x := roundi((q.x + gen.demi) / gen.PAS)
	var z := roundi((q.y + gen.demi) / gen.PAS)
	var t = gen.retouches.relief.get(Vector2i(x / Retouches.BLOC, z / Retouches.BLOC))
	return t != null and absf(t[(z % Retouches.BLOC) * Retouches.BLOC + x % Retouches.BLOC]) > 0.05


## Un camp ajouté à la main.
static func neuf(l: Array, faction: String, p: Vector3, rot: float) -> Dictionary:
	var n := CAMPS.size()
	while l.any(func(b): return b["id"] == "bagne_%d" % n):
		n += 1
	return {"id": "bagne_%d" % n, "nom": "Camp d'esclaves %d" % (n - CAMPS.size() + 1), "faction": faction, "pos": p, "rot": rot}


## Le camp où se trouve ce point, ou rien.
static func autour(gen: Generateur, p: Vector3, marge := 30.0) -> Dictionary:
	var r := {}
	for b: Dictionary in gen.bagnes:
		var d := Vector2(p.x - b["pos"].x, p.z - b["pos"].z).length()
		if d < marge and absf(p.y - b["pos"].y) < 30.0:
			marge = d
			r = b
	return r


## Qui vit dans ce camp : les gardes et esclaves de départ, moins ceux qu'on a enlevés dans l'éditeur, plus ceux qu'on y a posés.
static func gens(gen: Generateur, b: Dictionary) -> Dictionary:
	var sans: Array = b.get("sans", [])
	var r := {"g": [], "e": []}
	for i in GARDES:
		if not "g%d" % i in sans:
			r["g"].append({"piece": "g%d" % i, "rang": i, "chef": i == DORMEURS - 1, "jour": point(gen, b, POSTES[i]), "nuit": point(gen, b, VEILLE[i]), "face": b["rot"] + (0.0 if i < 2 else PI), "dort": i >= DORMEURS})
	for i in ESCLAVES:
		if not "e%d" % i in sans:
			r["e"].append({"piece": "e%d" % i, "rang": i, "jour": point(gen, b, FILONS[i] * 0.76), "face": b["rot"]})
	for d: Dictionary in gen.presences:
		if d["type"].begins_with("bagne/") and not d.has("piece") and is_same(autour(gen, d["pos"]), b):
			var quoi := "e" if d["type"] == "bagne/esclave" else "g"
			for k in d["nombre"]:
				var p: Vector3 = d["pos"]
				if k > 0:
					p += Presences.ecart(k, false)
					p.y = maxf(gen.hauteur(p.x, p.z), p.y if p.y - gen.hauteur(d["pos"].x, d["pos"].z) > 0.3 else -INF)
				r[quoi].append({"rang": 10 + r[quoi].size(), "chef": d["type"] == "bagne/chef", "jour": p, "nuit": p, "face": d["rot"], "dort": false, "pose": true})
	return r


## Chez tout le monde, avant que le sol et la forêt se dessinent : la terre battue, les pieux, et le lieu sur la carte.
## Dans l'éditeur (« montrer »), gardes et esclaves sont posés aussi. Renvoie de quoi tout défaire.
static func appliquer(gen: Generateur, montrer := false) -> Dictionary:
	var journal := {"nature": [], "sol": {}}
	var plantes := {}                    # ce qu'on a planté à la main dans un camp y reste
	if gen is GenerateurMonde and gen.retouches:
		for p: Array in gen.retouches.plantes:
			plantes[Retouches.cle(Vector3(p[2], 0, p[3]))] = true
	for b: Dictionary in gen.bagnes:
		var sans: Array = b.get("sans", [])
		var c := Vector2(b["pos"].x, b["pos"].z)
		var malle := point(gen, b, MALLE)
		for i in gen.nat_pos.size():
			var q := Vector2(gen.nat_pos[i].x, gen.nat_pos[i].z)
			if gen.nat_type[i] != "" and (q.distance_to(c) < RAYON + 2.5 or q.distance_to(Vector2(malle.x, malle.z)) < 2.5) and not plantes.has(Retouches.cle(gen.nat_pos[i])):
				journal["nature"].append([i, gen.nat_type[i], gen.nat_pos[i]])
				gen.nat_type[i] = ""
				gen.nat_pos[i].y = -1000.0
		var masque: PackedByteArray = gen.masque_route
		for z in range(int((c.y - 20.0 + gen.demi) / gen.PAS), int((c.y + 20.0 + gen.demi) / gen.PAS) + 1):
			for x in range(int((c.x - 20.0 + gen.demi) / gen.PAS), int((c.x + 20.0 + gen.demi) / gen.PAS) + 1):
				var d := Vector2(x * gen.PAS - gen.demi, z * gen.PAS - gen.demi).distance_to(c)
				var i := z * gen.points + x
				var v := maxi(masque[i], int(190.0 * (1.0 - smoothstep(13.0, 18.0, d))))
				if v != masque[i]:
					journal["sol"][i] = [journal["sol"].get(i, [masque[i]])[0], v]
					masque[i] = v
		gen.masque_route = masque
		# Chaque pièce a son numéro, dans l'ordre des appels ci-dessous : les cartes de l'éditeur s'en servent. En ajouter seulement à la fin.
		var rang := [0]
		var pose := func(modele: String, p: Vector2, rot := 0.0, ech := 1.0, solide := true, fixe := false) -> void:
			var piece := "d%d" % rang[0]
			rang[0] += 1
			if not piece in sans:
				gen._poser(modele, point(gen, b, p), Vector2.ZERO, b["rot"] + rot, ech, solide)
				gen.decors[-1].merge({"bagne": b["id"], "piece": piece, "fixe": fixe})
		var n := roundi(TAU * RAYON / 3.15)
		for i in n:
			var a := i * TAU / n
			if absf(angle_difference(a, PI / 2)) > PORTE and absf(angle_difference(a, BRECHE[0])) > BRECHE[1]:
				pose.call("#palissade", Vector2.from_angle(a) * RAYON, -a - PI / 2)
		for i in FILONS.size():
			pose.call(["foret/rock-3-a", "foret/rock-3-b", "foret/rock-3-c"][i % 3], FILONS[i], i * 1.7, 1.15, true, true)
			pose.call("ressources/iron-nugget-large", FILONS[i] * 0.86 + Vector2(0.9, 0), i * 2.3, 0.8, false)
		pose.call("ressources/stone-chunks-large", TAS, 0.4, 1.5, true, true)
		pose.call("ressources/pallet-wood", TAS + Vector2(2.4, 0.6), 0.2)
		pose.call("nature/campfire-stones", FEU, 0.0, 1.2, false)
		pose.call("nature/tent-detailed-closed", Vector2(-8.4, 9.0), 2.4)
		pose.call("nature/tent-detailed-open", Vector2(9.4, 9.4), -2.3)
		pose.call("nature/tent-small-open", Vector2(-12.0, 2.0), 1.5)
		pose.call("nature/tent-small-open", Vector2(-12.4, -3.0), 1.7)
		pose.call("decor/barrel-large", Vector2(-10.6, 5.2))
		pose.call("decor/table-medium", Vector2(-3.6, 7.8), 0.3)
		pose.call("decor/banner-red", Vector2(-5.4, 17.6))
		pose.call("decor/banner-red", Vector2(5.4, 17.6))
		gen.lieux.append({"type": "bagne", "id": b["id"], "nom": b["nom"], "pos": b["pos"], "rayon": RAYON + 3.0, "faction": "", "origine": b["pos"], "rot": b["rot"], "milieu": "foret"})
		if montrer:
			var g := gens(gen, b)
			for q: Dictionary in g["g"] + g["e"]:
				if q.has("piece"):
					gen.presences.append({"type": "bagne/esclave" if q["piece"][0] == "e" else "bagne/chef" if q["chef"] else "bagne/garde", "nombre": 1, "pos": q["jour"], "rot": q["face"], "bagne": b["id"], "piece": q["piece"]})
	return journal


## Éditeur : enlève tous les camps, comme s'ils n'avaient jamais été là.
static func defaire(gen: Generateur, journal: Dictionary) -> void:
	for n: Array in journal["nature"]:
		gen.nat_type[n[0]] = n[1]
		gen.nat_pos[n[0]] = Vector3(n[2].x, gen.hauteur(n[2].x, n[2].z) - 0.1, n[2].z)
	battre(gen, journal, false)
	for l: Array in [gen.decors, gen.presences]:
		for k in range(l.size() - 1, -1, -1):
			if l[k].has("bagne"):
				l.remove_at(k)
	for k in range(gen.lieux.size() - 1, -1, -1):
		if gen.lieux[k]["type"] == "bagne":
			gen.lieux.remove_at(k)


## Met ou retire la terre battue des camps, sans toucher à une route dessinée entre-temps.
static func battre(gen: Generateur, journal: Dictionary, oui: bool) -> void:
	for i: int in journal["sol"]:
		var v: Array = journal["sol"][i]
		if gen.masque_route[i] == (v[0] if oui else v[1]):
			gen.masque_route[i] = v[1] if oui else v[0]


## Un point du camp, posé sur le sol.
static func point(gen: Generateur, b: Dictionary, p: Vector2) -> Vector3:
	var r: Vector3 = b["pos"] + Basis(Vector3.UP, b["rot"]) * Vector3(p.x, 0, p.y)
	r.y = gen.hauteur(r.x, r.z)
	return r


func ici(b: Dictionary, p: Vector2) -> Vector3:
	return point(monde.gen, b, p)


## Les malles des affaires saisies, et le nom du camp au-dessus de sa porte.
func construire() -> void:
	for n in get_children():
		n.queue_free()
	_effectifs.clear()
	for b: Dictionary in monde.gen.bagnes:
		etats[b["id"]] = {"gardes": nb(b, "g"), "esclaves": nb(b, "e"), "retour": 0.0, "saisies": {}}
		var m := StaticBody3D.new()
		m.collision_layer = 1
		m.collision_mask = 0
		add_child(m)
		m.position = ici(b, MALLE)
		m.rotation.y = b["rot"]
		Structures._habiller(m, "coffre")
		if not monde.headless:
			_ecrire(m, "Affaires saisies", Vector3(0, 1.25, 0), 30)
			var porte := Node3D.new()
			add_child(porte)
			porte.position = ici(b, Vector2(0, RAYON))
			porte.rotation.y = b["rot"]
			_ecrire(porte, b["nom"], Vector3(0, 3.3, 0), 90)


## Gardes ("g") ou esclaves ("e") de ce camp quand il est au complet.
func effectif(b: Dictionary) -> Dictionary:
	if not _effectifs.has(b["id"]):
		_effectifs[b["id"]] = gens(monde.gen, b)
	return _effectifs[b["id"]]


func nb(b: Dictionary, quoi: String) -> int:
	return effectif(b)[quoi].size()


func _ecrire(parent: Node3D, texte: String, p: Vector3, taille: int) -> void:
	var n := Label3D.new()
	n.text = texte
	n.font = Style.police(700, true)
	n.font_size = taille
	n.pixel_size = 0.0055
	n.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	n.modulate = Color(0.93, 0.86, 0.70)
	n.outline_modulate = Color(0.10, 0.08, 0.06)
	n.outline_size = 14
	n.visibility_range_end = 45.0
	parent.add_child(n)
	n.position = p


func par_id(id: String) -> Dictionary:
	for b: Dictionary in monde.gen.bagnes:
		if b["id"] == id:
			return b
	return {}


func en(p: Vector3, marge := 30.0) -> Dictionary:
	return autour(monde.gen, p, marge)


func _date() -> float:
	return monde.ciel.jour + monde.ciel.heure / 24.0


# ============================================================ Se faire prendre (hôte)

## Retient quels hommes viennent de frapper ce joueur. Les gardes d'une ville, eux, le mettent dans leur prison (voir Actions._geoliers).
func frappe_par(j: Joueur, source: Entite) -> void:
	var f := ""
	if source is Soldat and not source is Voyageur:
		f = source.faction
	if f != "":
		_agresseurs[j.ident] = [f, monde.temps_jeu]
	elif source:
		_agresseurs.erase(j.ident)


## Le camp où il va se réveiller, ou rien si ce ne sont pas des hommes qui l'ont eu.
func preneur(j: Joueur) -> Dictionary:
	var a: Array = _agresseurs.get(j.ident, ["", 0.0])
	_agresseurs.erase(j.ident)
	if j.fiche.get("bagne", "") != "" and tenu(j.fiche["bagne"]):
		return par_id(j.fiche["bagne"])
	if a[0] == "" or monde.temps_jeu - a[1] > 30.0 or j.fiche.get("geole", "") != "":
		return {}
	var p := monde.sous_sols.surface(j)
	var l: Array = monde.gen.bagnes.filter(func(b): return b["faction"] == a[0] and tenu(b["id"]))
	l.sort_custom(func(x, y): return x["pos"].distance_squared_to(p) < y["pos"].distance_squared_to(p))
	return l[0] if not l.is_empty() else {}


## Reste-t-il assez de gardes pour y retenir quelqu'un ?
func tenu(id: String) -> bool:
	return etats.has(id) and etats[id]["gardes"] > 0 and etats[id]["gardes"] >= mini(2, nb(par_id(id), "g"))


## Renvoie où il se réveille.
func capturer(j: Joueur, b: Dictionary) -> Vector3:
	var f := j.fiche
	var e: Dictionary = etats[b["id"]]
	if f.get("bagne", "") != "":           # leur pioche n'est pas à lui
		Inventaire.retirer(f["inv"], "pioche_pierre", 1)
	monde.actions.confisquer(j, e["saisies"])
	_malles.rpc(b["id"], e["saisies"].keys())
	Inventaire.ajouter(f["inv"], "pioche_pierre", 1)
	f["main"] = f["inv"].find_custom(func(c): return c != null and c["id"] == "pioche_pierre")
	f["pv"] = PV_REVEIL
	j.pv = f["pv"]
	f["bagne"] = b["id"]
	var v := _vif(b)
	for k in ["punis", "rebelles", "fuyards"]:
		v[k].erase(j.ident)
	_prendre_corps(b)
	for g: Geolier in _gens(v, "g"):
		g.oublier(j)
	f["ordre"] = {}
	_bruit_ordre[j.ident] = 7.0
	return ici(b, REVEIL)


func accueil(j: Joueur, b: Dictionary) -> void:
	monde.actions.prevenir(j, "Tu es esclave : %s. On t'a donné une pioche. Fais ce qu'on te dit, ou ils te battront." % b["nom"])
	monde.actions.prevenir(j, "Tes affaires sont dans une malle, dehors, à droite de la porte. Parle aux autres esclaves ({interagir}).")


## Il revient dans la partie : il est toujours esclave, si le camp tient encore.
func revenir(j: Joueur) -> void:
	if not tenu(j.fiche["bagne"]):
		_affranchir(j)


func _affranchir(j: Joueur) -> void:
	j.fiche["bagne"] = ""
	j.fiche["ordre"] = {}
	monde.actions.salir(j)


# ============================================================ Gardes et esclaves (hôte)

func _vif(b: Dictionary) -> Dictionary:
	return _vifs.get_or_add(b["id"], {"g": [], "e": [], "punis": {}, "rebelles": {}, "fuyards": {}, "dit": false})


func _gens(v: Dictionary, quoi: String) -> Array:
	v[quoi] = v[quoi].filter(func(i): return monde.entites.liste.has(i) and not monde.entites.liste[i].mort)
	return v[quoi].map(func(i): return monde.entites.liste[i])


func _prendre_corps(b: Dictionary) -> void:
	var v := _vif(b)
	var e: Dictionary = etats[b["id"]]
	if not v["g"].is_empty() or not v["e"].is_empty():
		return
	v["dit"] = false
	for q: Dictionary in effectif(b)["g"].slice(0, e["gardes"]):
		v["g"].append(monde.entites.creer("geolier", donnees_garde(b, q), q["jour"] + Vector3.UP * 0.2, q["face"]).eid)
	for q: Dictionary in effectif(b)["e"].slice(0, e["esclaves"]):
		v["e"].append(monde.entites.creer("esclave", donnees_esclave(b, q), q["jour"] + Vector3.UP * 0.2, randf() * TAU).eid)


## Tenue, couleurs et arme viennent de la faction qui tient le camp.
func donnees_garde(b: Dictionary, q: Dictionary) -> Dictionary:
	var d := {"faction": b["faction"], "bagne": b["id"], "rang": q["rang"], "apparence": Apparence.hasard(), "taille": randf_range(1.86, 1.94) if q["chef"] else randf_range(1.70, 1.88), "chef": q["chef"], "jour": q["jour"], "nuit": q["nuit"], "face": q["face"], "dort": q["dort"], "pose": q.get("pose", false)}
	if b["faction"] != "pillards":
		d["arme"] = Nations.arme(monde.nations.armement(b["faction"]), randi())
	return d


func donnees_esclave(b: Dictionary, q: Dictionary) -> Dictionary:
	var f := Societe.fiche_neuve()
	return {"faction": "voyageurs", "bagne": b["id"], "rang": q["rang"], "fiche": f, "apparence": f["apparence"], "taille": f["taille"], "arme": "pioche_pierre", "jour": q["jour"], "face": q["face"]}


func _physics_process(delta: float) -> void:
	if monde.gen == null or not monde.charge or not multiplayer.is_server() or monde.gen.bagnes.is_empty():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	for b: Dictionary in monde.gen.bagnes:
		_battement(b)


func _battement(b: Dictionary) -> void:
	var e: Dictionary = etats[b["id"]]
	var v := _vif(b)
	var la: bool = not v["g"].is_empty() or not v["e"].is_empty()
	if la:
		var avant: int = e["gardes"]
		e["gardes"] = _gens(v, "g").size()
		e["esclaves"] = _gens(v, "e").filter(func(x): return not x.libre).size()
		if e["gardes"] < nb(b, "g") and e["retour"] == 0.0:
			e["retour"] = _date() + randf_range(RETOUR[0], RETOUR[1])
		if e["gardes"] < avant and e["gardes"] > 0:
			for x: Esclave in _gens(v, "e"):        # un garde vient de tomber : certains reprennent courage
				if x.gagne or randf() < 0.25:
					_soulever(b)
					break
		if e["gardes"] == 0 and avant > 0:
			_liberation(b)
		if not monde.joueur_proche(b["pos"], DISPARAIT):
			for x: Entite in _gens(v, "g") + _gens(v, "e"):
				monde.entites.retirer(x.eid)
			_vifs.erase(b["id"])
			return
	elif monde.joueur_proche(b["pos"], APPARAIT):
		_prendre_corps(b)
	elif e["retour"] > 0.0 and _date() >= e["retour"]:
		e["gardes"] = nb(b, "g")
		e["esclaves"] = nb(b, "e")
		e["retour"] = 0.0
	for j: Joueur in monde.entites.joueurs():
		if j.fiche.get("bagne", "") == b["id"]:
			_mener(j, b, v)
		elif v["fuyards"].has(j.ident) and j.global_position.distance_to(b["pos"]) > TRAQUE:
			v["fuyards"].erase(j.ident)
			monde.actions.prevenir(j, "Tu les as semés.")
		elif v["fuyards"].has(j.ident) and not v["fuyards"][j.ident] and _vu(v, j):
			v["fuyards"][j.ident] = true
			monde.actions.prevenir(j, "Un garde t'a repéré ! Cours !")


## En veut-on à ce joueur, dans ce camp ?
func en_veut(id: String, j: Joueur) -> bool:
	var v: Dictionary = _vifs.get(id, {})
	if v.is_empty() or j.en_cage or j.mort:
		return false
	if v["punis"].has(j.ident) or v["rebelles"].has(j.ident) or v["fuyards"].get(j.ident, false):
		return true
	if j.fiche.get("bagne", "") == id or v["fuyards"].has(j.ident) or j.protege():
		return false
	var f: String = par_id(id)["faction"]
	return f == "pillards" or monde.factions.hostile(j.ident, f)


func puni(id: String, j: Joueur) -> bool:
	return _vifs.has(id) and _vifs[id]["punis"].has(j.ident)


## Il a frappé un garde.
func rebelle(id: String, j: Joueur) -> void:
	var v := _vif(par_id(id))
	if v["rebelles"].has(j.ident):
		return
	v["rebelles"][j.ident] = true
	v["punis"].erase(j.ident)
	if j.fiche.get("bagne", "") == id:
		_ordonner(j, "", "Tu t'es rebellé : bats-toi, ou fuis !")
	for x: Esclave in _gens(v, "e"):
		if x.gagne:
			_soulever(par_id(id))
			return


## Un garde l'aperçoit-il ? Accroupi et dans leur dos, on passe.
func _vu(v: Dictionary, j: Joueur) -> bool:
	var loin := (15.0 if monde.ciel.nuit() else VUE) * j.visibilite()
	for g: Geolier in _gens(v, "g"):
		var d := g.global_position.distance_to(j.global_position)
		if g.assomme <= 0.0 and not g.dort() and d < loin and (d < 2.5 or g.avant().dot((j.global_position - g.global_position).normalized()) > 0.1) and g.voit(j):
			return true
	return false


# ============================================================ Les ordres (hôte)

func _ordonner(j: Joueur, genre: String, texte: String) -> void:
	j.fiche["ordre"] = {"genre": genre, "texte": texte, "n": 0, "nb": COUPS if genre == "miner" else 1, "reste": DELAIS.get(genre, 0.0)}
	monde.actions.salir(j)


func _crier(b: Dictionary, j: Joueur, texte: String) -> void:
	var g := _proche(_vif(b), j)
	if g:
		monde.entites.montrer_action(g, "salut")
	monde.actions.prevenir(j, "%s : « %s »" % [g.nom if g else "Un garde", texte])


func _proche(v: Dictionary, j: Joueur) -> Geolier:
	var r: Geolier = null
	for g: Geolier in _gens(v, "g"):
		if g.assomme <= 0.0 and not g.dort() and (r == null or g.global_position.distance_to(j.global_position) < r.global_position.distance_to(j.global_position)):
			r = g
	return r


func _mener(j: Joueur, b: Dictionary, v: Dictionary) -> void:
	if j.mort:
		return
	if Vector2(j.global_position.x - b["pos"].x, j.global_position.z - b["pos"].z).length() > DEHORS:
		_evader(j, b, v)
		return
	if v["rebelles"].has(j.ident):
		return
	if v["punis"].has(j.ident):
		if j.fiche["pv"] <= PV_ROSSE or v["punis"][j.ident] <= 0:
			_fin_de_rossee(j, b, v)
		return
	if _bruit_ordre.get(j.ident, 0.0) > 0.0:
		_bruit_ordre[j.ident] -= 1.0
		return
	var o: Dictionary = j.fiche.get("ordre", {})
	if o.is_empty() or o.get("genre", "") == "":
		_suite(j, b, "")
		return
	o["reste"] -= 1.0
	match o["genre"]:
		"appel":
			if j.global_position.distance_to(ici(b, FEU)) < 4.5:
				_crier(b, j, "Bien. Toujours là. Au travail.")
				_suite(j, b, "appel")
				return
		"repos":
			if o["reste"] <= 0.0:
				_suite(j, b, "repos")
			return
		"nuit":
			if not monde.ciel.nuit():
				_suite(j, b, "repos")
			return
	if o["reste"] == 15.0:
		_crier(b, j, "Plus vite ! Ou tu vas le regretter.")
	elif o["reste"] <= 0.0:
		_punir(j, b, v)


## Ce qu'on lui demande après « fait ».
func _suite(j: Joueur, b: Dictionary, fait: String) -> void:
	if monde.ciel.nuit():
		_ordonner(j, "nuit", "Il fait nuit : dors, ou profites-en")
		_crier(b, j, "Assez pour aujourd'hui. Que personne ne bouge jusqu'au matin.")
	elif fait == "miner":
		_ordonner(j, "porter", "Porte les pierres au grand tas ({interagir})")
		_crier(b, j, "Porte ça au tas, et vite !")
	elif fait == "porter":
		_ordonner(j, "repos", "Souffle un peu")
	elif fait == "repos" and randf() < 0.3:
		_ordonner(j, "appel", "Va te présenter près du feu")
		_crier(b, j, "Rassemblement près du feu ! Tout de suite !")
	else:
		_ordonner(j, "miner", "Mine un rocher du camp ({frapper})")
		_crier(b, j, "Prends ta pioche et casse-moi ce rocher !")


func _punir(j: Joueur, b: Dictionary, v: Dictionary) -> void:
	if j.fiche["pv"] <= PV_ROSSE:
		_crier(b, j, "Tu tiens à peine debout. Travaille, ou tu ne manges pas.")
		_suite(j, b, "")
		return
	_crier(b, j, "Tu crois que tu as le choix ?")
	v["punis"][j.ident] = 3
	_ordonner(j, "", "Tu as désobéi : ils viennent te frapper")


## Un garde vient de lui porter un coup.
func coup_porte(id: String, j: Joueur) -> void:
	if puni(id, j):
		_vifs[id]["punis"][j.ident] -= 1


func _fin_de_rossee(j: Joueur, b: Dictionary, v: Dictionary) -> void:
	v["punis"].erase(j.ident)
	for g: Geolier in _gens(v, "g"):
		g.oublier(j)
	_crier(b, j, "Maintenant, obéis.")
	_bruit_ordre[j.ident] = 5.0
	j.fiche["ordre"] = {}


## Le coup part vers un rocher du camp : la pierre vole en éclats, et ça compte. Faux s'il vise autre chose.
func coup_de_pioche(j: Joueur, regard: Vector3, arme: Dictionary) -> bool:
	if arme.get("roche", 0) <= 0:
		return false
	var b := en(j.global_position, RAYON)
	if b.is_empty() or (_vifs.has(b["id"]) and _vifs[b["id"]]["rebelles"].has(j.ident)):
		return false
	var plat := Vector3(regard.x, 0, regard.z)
	for f: Vector2 in FILONS:
		var v := ici(b, f) - j.global_position
		v.y = 0.0
		if v.length() < 3.8 and (v.length() < 1.5 or plat.angle_to(v) < 0.8):
			_eclats.rpc(j.global_position + v.normalized() * maxf(v.length() - 1.1, 0.6) + Vector3.UP * 0.9, -v.normalized())
			monde.actions._touche_porte(j, 0.6)
			monde.actions.gagner(j, "recolte", 1.0)
			var o: Dictionary = j.fiche.get("ordre", {})
			if j.fiche.get("bagne", "") == b["id"] and o.get("genre", "") == "miner":
				o["n"] += 1
				if o["n"] >= o["nb"]:
					_suite(j, b, "miner")
				monde.actions.salir(j)
			return true
	return false


@rpc("authority", "call_local", "unreliable")
func _eclats(p: Vector3, vers: Vector3) -> void:
	if monde.headless or not monde.charge:
		return
	monde.effets.eclats(p, Color(0.55, 0.55, 0.55), 9, vers + Vector3.UP * 0.6, Vector3(0.06, 0.05, 0.07))
	monde.effets.nuage(p, Color(0.6, 0.58, 0.54, 0.45), 4, 0.4, vers, 0.8, 0.8)
	Sons.jouer("coup_pierre", p)


# ============================================================ S'évader, se révolter (hôte)

func _evader(j: Joueur, b: Dictionary, v: Dictionary) -> void:
	var vu: bool = _vu(v, j) or v["rebelles"].has(j.ident)
	v["punis"].erase(j.ident)
	v["rebelles"].erase(j.ident)
	v["fuyards"][j.ident] = vu
	_affranchir(j)
	monde.actions.prevenir(j, "Un garde t'a vu sortir ! Cours !" if vu else "Tu es dehors, et personne n'a rien vu.")
	monde.actions.prevenir(j, "Tes affaires sont dans la malle, à droite de la porte. S'ils te reprennent, tu y retournes.")


## Les esclaves convaincus frappent tous ensemble ; quelques autres les suivent.
func _soulever(b: Dictionary) -> void:
	var v := _vif(b)
	var n := 0
	for x: Esclave in _gens(v, "e"):
		if not x.revolte and (x.gagne or randf() < 0.3):
			x.revolte = true
			x._penser = randf_range(0.0, 0.6)
			n += 1
	if n > 0 and not v["dit"]:
		v["dit"] = true
		for j: Joueur in monde.entites.joueurs():
			if j.global_position.distance_to(b["pos"]) < 60.0:
				monde.actions.prevenir(j, "Les esclaves se révoltent !")
				if j.fiche.get("bagne", "") == b["id"]:
					rebelle(b["id"], j)


## Plus un garde debout : tout le monde s'en va. Le camp reste vide quelques jours.
func _liberation(b: Dictionary) -> void:
	var v := _vif(b)
	var partis := _gens(v, "e")
	for x: Esclave in partis:
		x.partir(ici(b, Vector2(randf_range(-12, 12), 75.0)))
	etats[b["id"]]["esclaves"] = 0
	etats[b["id"]]["retour"] = _date() + randf_range(RETOUR[0], RETOUR[1])
	for k in ["punis", "rebelles", "fuyards"]:
		v[k].clear()
	for j: Joueur in monde.entites.joueurs():
		if j.fiche.get("bagne", "") == b["id"]:
			_affranchir(j)
		if j.global_position.distance_to(b["pos"]) > 70.0:
			continue
		var texte := "%s est libre : plus un seul garde." % b["nom"]
		if not partis.is_empty():
			var amis: Array = Factions.FACTIONS.keys().filter(func(f): return f != b["faction"])
			amis.shuffle()
			for f: String in amis.slice(0, mini(partis.size(), 3)):      # ils rentrent chez eux et racontent
				monde.factions.changer(j.ident, f, 5, false)
			texte += " %d esclaves rentrent chez eux ; leurs factions t'en sont reconnaissantes." % partis.size()
		monde.actions.prevenir(j, texte)
		monde.actions.prevenir(j, "Le camp restera vide quelques jours.")


func mort_geolier(g: Geolier, source: Entite) -> void:
	monde.entites._mourir.rpc(g.eid)
	monde.entites._butin(g)
	if Factions.FACTIONS.has(g.faction):
		monde.factions.pertes(g.faction, 1)
	var j := monde.entites._tueur(source)
	if j:
		monde.actions.evenement(j, "tuer", "soldat" if Factions.FACTIONS.has(g.faction) else "bandit", 1)
		if Factions.FACTIONS.has(g.faction) and j.fiche.get("bagne", "") == "":
			monde.factions.changer(j.ident, g.faction, -5)
	monde.entites._aguerrir(source, g)
	monde.entites._enlever_plus_tard(g.eid, 20.0)


func parler(j: Joueur, x: Esclave) -> void:
	if x.mort or x.revolte or x._ennemi != null:
		return
	x.ecouter(j)
	if x.libre:
		monde.actions.montrer_dialogue(j, x.nom, ["Merci. Je n'oublierai pas ton visage."])
		return
	var v := _vif(par_id(x.bagne))
	var choix := []
	if x.gagne:
		choix = [["revolte", "Maintenant ! (%d avec toi)" % _gens(v, "e").filter(func(y): return y.gagne).size()], ["", "Attends mon signal"]]
	else:
		choix = [["convaincre", "Et si on se révoltait ? (%d %%)" % roundi(chance(j, x) * 100.0)], ["", "Tiens bon"]]
	monde.annexes._attente[j.ident] = {"genre": "bagne", "eid": x.eid, "choix": choix.map(func(c): return c[0])}
	monde.actions.montrer_dialogue(j, x.nom, ["Dis-moi quand." if x.gagne else PAROLES[(x.rang + monde.ciel.jour) % PAROLES.size()]], choix.map(func(c): return c[1]))


## Plus il reste peu de gardes et plus ils sont nombreux à y croire, plus ils osent.
func chance(j: Joueur, x: Esclave) -> float:
	var v := _vif(par_id(x.bagne))
	return clampf(CHANCE + 0.15 * (nb(par_id(x.bagne), "g") - _gens(v, "g").size()) + 0.12 * _gens(v, "e").filter(func(y): return y.gagne).size() + (0.2 if j.fiche.get("bagne", "") == "" else 0.0), 0.0, 0.95)


func repondre(j: Joueur, a: Dictionary, i: int) -> void:
	var x = monde.entites.liste.get(a["eid"])
	if not x is Esclave or x.mort or x.libre or x.global_position.distance_to(j.global_position) > 6.0 or i < 0 or i >= a["choix"].size():
		return
	var b := par_id(x.bagne)
	match a["choix"][i]:
		"convaincre":
			if monde.temps_jeu < x.boude:
				monde.actions.montrer_dialogue(j, x.nom, ["J'ai dit non. Laisse-moi tranquille un moment."])
			elif randf() < chance(j, x):
				x.gagne = true
				monde.actions.montrer_dialogue(j, x.nom, [ACCORDS.pick_random(), "Quand on sera assez nombreux, frappe un garde ou reviens me donner le signal."])
			else:
				x.boude = monde.temps_jeu + 60.0
				monde.actions.montrer_dialogue(j, x.nom, [REFUS.pick_random()])
				var v := _vif(b)
				var g := _proche(v, j)
				if g and j.fiche.get("bagne", "") == b["id"] and g.global_position.distance_to(j.global_position) < 6.0 and randf() < 0.5 and not v["punis"].has(j.ident):
					monde.actions.prevenir(j, "Un garde a tout entendu.")
					_punir(j, b, v)
		"revolte":
			if j.fiche.get("bagne", "") == b["id"]:
				rebelle(b["id"], j)
			_soulever(b)


# ============================================================ Ce qu'on peut y faire (affichage chez le joueur)

func cible(p: Vector3, dir: Vector3, j: Joueur) -> Dictionary:
	var b := en(p)
	if b.is_empty():
		return {}
	var devant := func(q: Vector3, loin: float) -> bool:
		var v := (q - p) * Vector3(1, 0, 1)
		return v.length() < loin and (v.length() < 1.3 or dir.angle_to(v) < 0.9)
	if j.ident in malles.get(b["id"], []) and devant.call(ici(b, MALLE), 2.4):
		return {"genre": "bagne", "id": "malle", "texte": "Reprendre tes affaires"}
	if j.fiche.get("bagne", "") == b["id"] and j.fiche.get("ordre", {}).get("genre", "") == "porter" and devant.call(ici(b, TAS), 3.4):
		return {"genre": "bagne", "id": "tas", "texte": "Poser les pierres"}
	return {}


## Chez l'hôte.
func utiliser(j: Joueur, quoi: String) -> void:
	var b := en(j.global_position)
	if b.is_empty():
		return
	if quoi == "malle" and j.global_position.distance_to(ici(b, MALLE)) < 3.8:
		var s: Dictionary = etats[b["id"]]["saisies"]
		if s.has(j.ident):
			monde.actions.restituer(j, s, ici(b, MALLE + Vector2(0, 1.2)))
			_malles.rpc(b["id"], s.keys())
	elif quoi == "tas" and j.fiche.get("bagne", "") == b["id"] and j.fiche.get("ordre", {}).get("genre", "") == "porter" and j.global_position.distance_to(ici(b, TAS)) < 5.0:
		monde.entites.montrer_action(j, "ramasser")
		Sons.jouer("coup_pierre", j.global_position)
		j.fiche["faim"] = minf(j.fiche["faim"] + 12.0, 100.0)
		j.fiche["soif"] = minf(j.fiche["soif"] + 12.0, 100.0)
		_crier(b, j, "Tiens, du pain et de l'eau. Deux minutes, pas plus.")
		_suite(j, b, "porter")


@rpc("authority", "call_local", "reliable")
func _malles(id: String, l: Array) -> void:
	malles[id] = l


func pour_invite() -> Dictionary:
	return malles


func exporter() -> Dictionary:
	return {"places": monde.gen.bagnes, "etats": etats}


func importer(d: Dictionary) -> void:
	for id: String in d.get("etats", {}):
		if etats.has(id):
			etats[id] = d["etats"][id]
			malles[id] = etats[id]["saisies"].keys()
