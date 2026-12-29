class_name Structures
extends Node3D
## Constructions des joueurs : pose, accroche, solidité, portes et coffres.

const G := Pieces.G
const H := Pieces.H
const MANGEOIRES := ["mangeoire", "elevage"]
const GARAGE_X := 4.0         # la moitié de la largeur d'un garage, puis de sa profondeur
const GARAGE_Z := 3.9
const GARAGE_RAMPE := 2.6     # la rampe, devant
const POSTE_GARAGE := Vector3(2.6, 0, 0.3)      # on se tient là, devant l'établi mécanique
const EN_LIGNE := ["palissade", "cloture", "pieux", "barbeles", "pointes", "alarme"]      # se posent bout à bout
const A_PLAT := ["barbeles", "pointes", "alarme", "machoires", "mine_sol"]                   # suivent la pente du terrain
const DEMI_ELEVAGE := 6.0     # la moitié du côté d'un élevage

var monde: Monde
var pieces := {}      # sid -> {type, t, pv, noeud, contenu?, ouverte?}
var _suivant := 1
var _feux := []       # feux de camp du décor : villages, camps


# --- Recherche ---

func proche(p: Vector3, rayon: float) -> bool:
	for s in pieces.values():
		var r := rayon + (3.0 if s["type"] == "garage" else 0.0)
		if s["t"].origin.distance_squared_to(p) < r * r:
			return true
	return false


func station_proche(p: Vector3, station: String, rayon := 12.0) -> bool:
	for s in pieces.values():
		if DB.CONSTRUCTIONS[s["type"]].get("station", "") == station and allume(s) and s["t"].origin.distance_to(p) < rayon:
			return true
	return station == "feu" and feu_public(p, rayon) != Vector3.INF


## Un feu ou une torchère éteints ne servent plus à rien, jusqu'à ce qu'on les rallume.
static func allume(s: Dictionary) -> bool:
	return not s.get("eteint", false)


## Le feu de village ou de camp le plus proche, ou Vector3.INF.
func feu_public(p: Vector3, rayon: float) -> Vector3:
	if _feux.is_empty():
		for d in monde.gen.decors:
			if d["modele"] == "nature/campfire-stones":
				_feux.append(d["pos"])
	var r := Vector3.INF
	for q: Vector3 in _feux:
		if q.distance_to(p) < minf(rayon, r.distance_to(p)):
			r = q
	for v: Ville in monde.villes.values():
		if v.plan == null or v.plan.centre.distance_to(p) > 40.0:
			continue
		for d in v.plan.decor:
			if d["modele"] == "nature/campfire-stones" and not d.get("retire", false):
				var q := v.plan.monde(Vector2(d["x"], d["z"]))
				if q.distance_to(p) < minf(rayon, r.distance_to(p)):
					r = q
	return r


## La construction utile devant le joueur : il suffit de s'approcher, sans viser juste.
func a_portee(p: Vector3, dir: Vector3, portee: float) -> int:
	var r := -1
	for sid: int in pieces:
		var s: Dictionary = pieces[sid]
		# Une barrière ne répond que si on la regarde : sinon elle gênerait tout le long de l'enclos
		if DB.CONSTRUCTIONS[s["type"]]["cat"] == "Structure" or s["type"] in ["palissade", "pieux", "cloture"]:
			continue
		var v: Vector3 = (s["t"].origin if s["type"] != "garage" else s["t"] * POSTE_GARAGE) - p
		if absf(v.y) > 1.6:
			continue
		v.y = 0.0
		var cone := 0.35 if s["type"] in EN_LIGNE else 0.8      # ne pas gêner tout le long de la ligne
		if v.length() < portee and (v.length() < 0.8 or dir.angle_to(v) < cone):
			portee = v.length()
			r = sid
	return r


## En PvP : bâti par un autre joueur que celui-ci. Côté hôte.
func a_autrui(sid: int, qui: String) -> bool:
	return monde.adversaires(pieces[sid].get("par", ""), qui)


## « qui » : l'identifiant de celui qui s'en sert ; en PvP, les coffres des autres ne comptent pas.
func coffres_autour(p: Vector3, rayon := DB.RAYON_BASE, qui := "") -> Array:
	var r := []
	for sid: int in pieces:
		# Une mangeoire garde la nourriture des animaux : ni le craft ni les récoltes n'y touchent
		if pieces[sid].has("contenu") and not pieces[sid]["type"] in MANGEOIRES and pieces[sid]["t"].origin.distance_to(p) < rayon and not a_autrui(sid, qui):
			r.append(sid)
	return r


## Potagers et garages proches, [repère inverse, demi-taille] : l'herbe n'y pousse pas.
func sans_herbe_en(p: Vector3, rayon: float) -> Array:
	return pieces.values().filter(func(s): return s["type"] in ["potager", "garage"] and Vector2(s["t"].origin.x - p.x, s["t"].origin.z - p.z).length() < rayon + 3.0) \
		.map(func(s): return [s["t"].affine_inverse(), Vector2(1.7, 1.7) if s["type"] == "potager" else Vector2(GARAGE_X + 0.1, GARAGE_Z + 0.1)])


## Le garage où se tient ce joueur, ou -1.
func garage_en(p: Vector3) -> int:
	for sid: int in pieces:
		if pieces[sid]["type"] == "garage":
			var v: Vector3 = pieces[sid]["t"].affine_inverse() * p
			if absf(v.x) < GARAGE_X + 0.8 and v.z > -GARAGE_Z - 0.8 and v.z < GARAGE_Z + GARAGE_RAMPE and absf(v.y) < 2.0:
				return sid
	return -1


## Le terrain sous un garage, [le plus bas, le plus haut].
func _sol_garage(t: Transform3D) -> Vector2:
	var r := Vector2(INF, -INF)
	for x in 5:
		for z in 5:
			var q := t * Vector3((x - 2) * GARAGE_X / 2.0, 0, (z - 2) * GARAGE_Z / 2.0)
			var h := monde.gen.hauteur(q.x, q.z)
			r = Vector2(minf(r.x, h), maxf(r.y, h))
	return r


## Un garage demande un terrain presque plat, sans arbre, ni décor, ni construction, ni véhicule.
func _place_garage(t: Transform3D) -> bool:
	var sol := _sol_garage(t)
	if sol.x < 0.2 or sol.y - sol.x > 0.85 or absf(t.origin.y - sol.y - 0.06) > 0.2:
		return false
	for s in pieces.values():
		var v: Vector3 = t.affine_inverse() * s["t"].origin
		if absf(v.x) < GARAGE_X + 0.4 and v.z > -GARAGE_Z - 0.4 and v.z < GARAGE_Z + GARAGE_RAMPE and absf(v.y) < 3.5:
			return false
	for i in monde.nature.autour(t.origin, 7.5):
		var v := t.affine_inverse() * monde.gen.nat_pos[i]
		if DB.NATURE[monde.gen.nat_type[i]]["outil"] != "main" and absf(v.x) < GARAGE_X + 0.6 and v.z > -GARAGE_Z - 0.6 and v.z < GARAGE_Z + GARAGE_RAMPE:
			return false
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = BoxShape3D.new()
	q.shape.size = Vector3(GARAGE_X * 2.0, 2.6, GARAGE_Z * 2.0)
	q.transform = Transform3D(t.basis, t.origin + Vector3.UP * 1.6)
	q.collision_mask = 1 | 2 | Vehicule.COUCHE
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## La mangeoire la plus proche, seule ou au milieu d'un élevage.
func mangeoire_proche(p: Vector3, rayon: float) -> int:
	var a := plus_proche(p, rayon, "mangeoire")
	var b := plus_proche(p, rayon, "elevage")
	if a < 0 or b < 0:
		return maxi(a, b)
	return a if pieces[a]["t"].origin.distance_to(p) < pieces[b]["t"].origin.distance_to(p) else b


## Les pans de clôture d'un élevage, autour de son milieu. L'entrée est devant, à droite.
static func cloture_elevage() -> Array[Transform3D]:
	var r: Array[Transform3D] = []
	for cote in 4:
		var b := Basis(Vector3.UP, cote * PI / 2)
		for k in 4:
			if cote != 0 or k != 2:
				r.append(Transform3D(b, b * Vector3(k * G - 1.5 * G, 0, DEMI_ELEVAGE)))
	return r


func _cloturer(corps: Node3D, t: Transform3D) -> void:
	var p := Pieces.obtenir("cloture")
	for l in cloture_elevage():
		var q := t * l.origin
		l.origin.y = monde.gen.hauteur(q.x, q.z) - t.origin.y
		var mi := MeshInstance3D.new()
		mi.mesh = p["maille"]
		mi.transform = l
		corps.add_child(mi)
		for b in p["boites"]:
			var c := CollisionShape3D.new()
			c.shape = BoxShape3D.new()
			c.shape.size = b[0]
			c.transform = l * b[1]
			corps.add_child(c)


## Un élevage demande un terrain dégagé et à peu près plat.
func _place_elevage(t: Transform3D) -> bool:
	for x in [-1.0, 0.0, 1.0]:
		for z in [-1.0, 0.0, 1.0]:
			var q := t * Vector3(x * DEMI_ELEVAGE, 0, z * DEMI_ELEVAGE)
			var h := monde.gen.hauteur(q.x, q.z)
			if h < 0.2 or absf(h - t.origin.y) > 1.3:
				return false
	for s in pieces.values():
		var v: Vector3 = t.affine_inverse() * s["t"].origin
		var marge := DEMI_ELEVAGE + (DEMI_ELEVAGE if s["type"] == "elevage" else 0.6)
		if absf(v.x) < marge and absf(v.z) < marge and absf(v.y) < 4.0:
			return false
	return true


## Sans type précis : la construction la plus proche contre laquelle on peut buter.
func plus_proche(p: Vector3, rayon: float, type := "") -> int:
	var meilleur := -1
	var dmin := rayon
	for sid: int in pieces:
		if pieces[sid]["type"] != type if type != "" else Pieges.traversable(pieces[sid]["type"]):
			continue
		var d: float = pieces[sid]["t"].origin.distance_to(p)
		if d < dmin:
			dmin = d
			meilleur = sid
	return meilleur


## Chaleur des feux à proximité (0 à 1).
func chaleur(p: Vector3) -> float:
	var c := 0.0
	for s in pieces.values():
		if s["type"] in ["feu", "four", "torchere"] and allume(s):
			var portee := 7.0 if s["type"] != "torchere" else 2.5
			c = maxf(c, 1.0 - s["t"].origin.distance_to(p) / portee)
	return clampf(c * 2.0, 0.0, 1.0)


# --- Accroche : calcule où la pièce se poserait ---

func accrocher(type: String, point: Vector3, rot: float) -> Dictionary:
	var acc: String = DB.CONSTRUCTIONS[type]["accroche"]
	var candidats: Array[Transform3D] = []
	var quart := snappedf(rot, PI / 2)
	for s in pieces.values():
		var t: Transform3D = s["t"]
		if t.origin.distance_squared_to(point) > 64.0:
			continue
		var genre: String = DB.CONSTRUCTIONS[s["type"]]["accroche"]
		match acc:
			"fondation":
				if genre == "fondation":
					for d in [Vector3(G, 0, 0), Vector3(-G, 0, 0), Vector3(0, 0, G), Vector3(0, 0, -G)]:
						candidats.append(Transform3D(t.basis, t * d))
			"mur":
				if genre == "fondation" or genre == "sol":
					for k in 4:
						var b := t.basis * Basis(Vector3.UP, k * PI / 2)
						candidats.append(Transform3D(b, t.origin + b * Vector3(0, 0, G / 2)))
				elif genre == "mur":
					candidats.append(Transform3D(t.basis, t.origin + Vector3.UP * H))
			"sol", "toit":
				if genre == "mur":
					for c in [1, -1]:
						candidats.append(Transform3D(t.basis, t * Vector3(0, H, c * G / 2)))
				elif genre == "sol" or (acc == "toit" and genre == "toit"):
					var base := t.basis
					for d in [Vector3(G, 0, 0), Vector3(-G, 0, 0), Vector3(0, 0, G), Vector3(0, 0, -G)]:
						candidats.append(Transform3D(base, t * d))
			"escalier":
				if genre == "fondation" or genre == "sol":
					candidats.append(t)
			"libre":
				if type == "potager" and s["type"] == type:
					for d in [Vector3(G, 0, 0), Vector3(-G, 0, 0), Vector3(0, 0, G), Vector3(0, 0, -G)]:
						var b := Transform3D(t.basis, t * d)
						var sol := _sol_dessous(b)
						# Au ras du voisin si le terrain le permet, sinon une marche plus haut
						b.origin.y = maxf(t.origin.y, sol.y) if t.origin.y - sol.x < 0.9 else sol.y
						if sol.y - sol.x < 0.9:
							candidats.append(b)
				if type in EN_LIGNE and s["type"] == type:
					for c in [1, -1]:
						var q: Vector3 = t * Vector3(c * G, 0, 0)
						q.y = monde.gen.hauteur(q.x, q.z)
						candidats.append(_a_plat(type, Transform3D(Basis(Vector3.UP, atan2(-t.basis.x.z, t.basis.x.x)), q)))
	var meilleur := Transform3D.IDENTITY
	var dmin := 1.3 if type in EN_LIGNE else 2.4
	var trouve := false
	for t in candidats:
		# On vise le milieu de la pièce, pas son pied
		var centre := t.origin + (Vector3.UP * H * 0.4 if acc == "mur" else Vector3.ZERO)
		var d := centre.distance_to(point)
		if d < dmin and not _occupe(type, t):
			dmin = d
			meilleur = t
			trouve = true
	if trouve:
		if acc in ["toit", "escalier"]:
			meilleur.basis = meilleur.basis * Basis(Vector3.UP, quart)
		return {"t": meilleur, "ok": true, "accroche": true}
	var libre := Transform3D(Basis(Vector3.UP, rot), point)
	if acc == "fondation":
		var sol := _sol_dessous(libre)
		var haut := sol.y
		var bas := sol.x
		libre.origin.y = haut + 0.2
		return {"t": libre, "ok": haut - bas < 2.6 and bas > 0.2 and not _occupe(type, libre), "accroche": false}
	if acc == "libre":
		var ok := point.y > 0.2 and monde.gen.normale(point.x, point.z).y > 0.7
		if type == "potager" and point.y < monde.gen.hauteur(point.x, point.z) + 0.3:      # à même le sol, pas sur une terrasse
			var sol := _sol_dessous(libre)
			libre.origin.y = sol.y
			ok = ok and sol.y - sol.x < 0.9
		elif type == "garage":          # la dalle rattrape les creux du terrain
			libre.origin.y = _sol_garage(libre).y + 0.06
		return {"t": _a_plat(type, libre), "ok": ok and not _occupe(type, libre), "accroche": false}
	return {"t": libre, "ok": false, "accroche": false}


## Un piège posé au sol épouse la pente.
func _a_plat(type: String, t: Transform3D) -> Transform3D:
	if type in A_PLAT and absf(t.origin.y - monde.gen.hauteur(t.origin.x, t.origin.z)) < 0.3:
		t.basis = Basis(Quaternion(Vector3.UP, monde.gen.normale(t.origin.x, t.origin.z))) * t.basis
	return t


## Le point le plus bas et le plus haut du terrain sous une case.
func _sol_dessous(t: Transform3D) -> Vector2:
	var r := Vector2(INF, -INF)
	for c in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1), Vector3.ZERO]:
		var q: Vector3 = t * (c * G / 2)
		var h := monde.gen.hauteur(q.x, q.z)
		r = Vector2(minf(r.x, h), maxf(r.y, h))
	return r


func _occupe(type: String, t: Transform3D) -> bool:
	if type == "elevage" and not _place_elevage(t):
		return true
	if type == "garage":
		return not _place_garage(t)
	if type == "cellule" and (monde.entites.joueurs().any(func(j): return j.global_position.distance_to(t.origin) < 2.0) or pieces.values().any(func(s): return s["t"].origin.distance_to(t.origin) < (3.0 if s["type"] == type else 1.8) and DB.CONSTRUCTIONS[s["type"]]["cat"] != "Structure")):
		return true              # personne ne se retrouve enfermé en la posant
	var acc: String = DB.CONSTRUCTIONS[type]["accroche"]
	var marge := {"fondation": G * 0.8, "mur": 0.5, "sol": G * 0.6, "toit": G * 0.6, "escalier": 1.0, "libre": 0.8}[acc] as float
	for s in pieces.values():
		var genre: String = DB.CONSTRUCTIONS[s["type"]]["accroche"]
		var meme := genre == acc or (genre in ["sol", "toit"] and acc in ["sol", "toit"])
		if type == "potager" and s["type"] == type:
			var d: Vector3 = s["t"].origin - t.origin
			if Vector2(d.x, d.z).length() < G - 0.1 and absf(d.y) < 1.5:
				return true
		elif "potager" in [type, s["type"]] and genre == "libre" and acc == "libre":      # rien ne se pose sur les semis
			var d: Vector3 = (s["t"].affine_inverse() * t.origin) if s["type"] == "potager" else (t.affine_inverse() * s["t"].origin)
			if maxf(absf(d.x), absf(d.z)) < G / 2 and absf(d.y) < 1.0:
				return true
		elif meme and s["t"].origin.distance_to(t.origin) < marge:
			return true
	return false


# --- Côté hôte ---

func poser(type: String, t: Transform3D, par := "") -> int:
	if type == "garage":           # les touffes et les branches passeraient à travers la dalle
		for i in monde.nature.autour(t.origin, 6.5):
			monde.nature.recolter(i)
	var sid := _suivant
	_suivant += 1
	_ajouter.rpc(sid, type, t, float(DB.CONSTRUCTIONS[type]["pv"]), false)
	pieces[sid]["par"] = par
	return sid


func placement_valide(type: String, t: Transform3D) -> bool:
	if _occupe(type, t):
		return false
	if DB.CONSTRUCTIONS[type]["accroche"] in ["libre", "fondation"]:
		return true
	return _voisins(type, t).size() > 0


## Pièces qui touchent vraiment celle-ci et peuvent la porter.
func _voisins(type: String, t: Transform3D) -> Array:
	var r := []
	var g1: String = DB.CONSTRUCTIONS[type]["accroche"]
	for sid: int in pieces:
		var g2: String = DB.CONSTRUCTIONS[pieces[sid]["type"]]["accroche"]
		if g2 == "libre":
			continue
		var d: Vector3 = pieces[sid]["t"].origin - t.origin
		var plat := Vector2(d.x, d.z).length()
		var dy := absf(d.y)
		var plancher1 := g1 in ["fondation", "sol", "toit"]
		var plancher2 := g2 in ["fondation", "sol", "toit"]
		var lie := false
		if g1 == "mur" and g2 == "mur":
			lie = plat < 0.3 and dy < H + 0.1
		elif (g1 == "mur" and plancher2) or (plancher1 and g2 == "mur"):
			lie = plat < G * 0.55 and (dy < 0.1 or absf(dy - H) < 0.1)
		elif g1 == "escalier" or g2 == "escalier":
			lie = plat < 0.3 and dy < 0.1
		elif g1 != "fondation" and g2 != "fondation":
			lie = plat < G * 1.05 and dy < 0.1
		if lie:
			r.append(sid)
	return r


func blesser(sid: int, degats: float) -> void:
	if not pieces.has(sid):
		return
	pieces[sid]["pv"] -= degats
	if pieces[sid]["pv"] <= 0.0:
		detruire(sid)
	else:
		_maj_pv.rpc(sid, pieces[sid]["pv"])


## Rend de la solidité à une pièce. Renvoie vrai s'il reste à réparer.
func reparer(sid: int, n: float) -> bool:
	if not pieces.has(sid):
		return false
	var plein: float = DB.CONSTRUCTIONS[pieces[sid]["type"]]["pv"]
	pieces[sid]["pv"] = minf(pieces[sid]["pv"] + n, plein)
	_maj_pv.rpc(sid, pieces[sid]["pv"])
	return pieces[sid]["pv"] < plein


## Ce que coûte la remise à neuf : la moitié du prix, selon les dégâts.
func cout_reparation(sid: int) -> Dictionary:
	var def: Dictionary = DB.CONSTRUCTIONS[pieces[sid]["type"]]
	var part: float = 1.0 - pieces[sid]["pv"] / def["pv"]
	var r := {}
	for o: String in def["cout"]:
		var n := roundi(def["cout"][o] * part * 0.5)
		if n > 0:
			r[o] = n
	if r.is_empty() and part > 0.01:
		r[def["cout"].keys()[0]] = 1
	return r


func basculer_flamme(sid: int) -> void:
	if pieces.has(sid) and pieces[sid]["type"] in ["feu", "torchere"]:
		_flamme.rpc(sid, not allume(pieces[sid]))


func detruire(sid: int) -> void:
	if not pieces.has(sid):
		return
	_lacher_contenu(sid)
	monde.captifs.perdre_piece(sid)
	_retirer.rpc(sid)
	_effondrer()


func _lacher_contenu(sid: int) -> void:
	var s: Dictionary = pieces[sid]
	if s.has("contenu") and not Inventaire.est_vide(s["contenu"]):
		monde.entites.creer_sac(s["t"].origin + Vector3.UP * 0.3, s["contenu"], "Restes du coffre")


## Les murs, étages et toits qui ne tiennent plus à une fondation s'écroulent.
func _effondrer() -> void:
	var tenus := {}
	var file := []
	for sid: int in pieces:
		if DB.CONSTRUCTIONS[pieces[sid]["type"]]["accroche"] in ["fondation", "libre"]:
			tenus[sid] = true
			if DB.CONSTRUCTIONS[pieces[sid]["type"]]["accroche"] == "fondation":
				file.append(sid)
	while not file.is_empty():
		var p: Dictionary = pieces[file.pop_back()]
		for v: int in _voisins(p["type"], p["t"]):
			if not tenus.has(v):
				tenus[v] = true
				file.append(v)
	for sid: int in pieces.keys():
		if not tenus.has(sid):
			_lacher_contenu(sid)
			_retirer.rpc(sid)


## La porte s'ouvre à l'opposé de celui qui la pousse.
func basculer_porte(sid: int, qui := Vector3.INF) -> void:
	if pieces.has(sid) and pieces[sid]["type"] == "mur_porte":
		var devant: bool = qui.is_finite() and (pieces[sid]["t"].affine_inverse() * qui).z > 0.0
		_porte.rpc(sid, not pieces[sid]["ouverte"], 1.0 if devant else -1.0)


# --- Chez tout le monde ---

@rpc("authority", "call_local", "reliable")
func _ajouter(sid: int, type: String, t: Transform3D, pv: float, charge: bool) -> void:
	if not monde.charge:
		return
	_suivant = maxi(_suivant, sid + 1)
	var def: Dictionary = DB.CONSTRUCTIONS[type]
	var s := {"type": type, "t": t, "pv": pv}
	if def.get("conteneur", false):
		s["contenu"] = Inventaire.vide(def.get("cases", DB.TAILLE_COFFRE))
	var corps := StaticBody3D.new()
	corps.collision_layer = 2 if not Pieges.traversable(type) else Pieges.COUCHE
	corps.collision_mask = 0
	corps.set_meta("sid", sid)
	_habiller(corps, {"elevage": "#elevage_centre", "machoires": "#machoires_socle", "balancier": "#balancier_portique"}.get(type, type))
	Pieges.installer(s, corps)
	if type == "elevage":
		_cloturer(corps, t)
	if type == "mur_porte":
		s["ouverte"] = false
		var porte := AnimatableBody3D.new()
		porte.sync_to_physics = false
		porte.name = "Porte"
		porte.collision_layer = 2
		porte.collision_mask = 0
		porte.set_meta("sid", sid)
		porte.position = Vector3(-0.58, 0, 0)
		_habiller(porte, "porte")
		corps.add_child(porte)
	match type:
		"feu":
			s["flamme"] = Effets.flamme(1.0)
			s["flamme"].position.y = 0.3
			corps.add_child(s["flamme"])
		"torchere":
			s["flamme"] = Effets.flamme(0.8)
			s["flamme"].position.y = 2.2
			corps.add_child(s["flamme"])
		"four":
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.5, 0.2)
			l.omni_range = 5.0
			l.position = Vector3(0, 0.6, 1.0)
			corps.add_child(l)
		"garage":
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.82, 0.55)
			l.light_energy = 1.3
			l.omni_range = 7.0
			l.position = Vector3(0, 2.75, 0.2)
			l.distance_fade_enabled = true
			corps.add_child(l)
			var nom := Label3D.new()
			nom.text = "GARAGE"
			nom.font = Style.police(700, true)
			nom.font_size = 96
			nom.pixel_size = 0.0042
			nom.outline_size = 0
			nom.modulate = Color(0.86, 0.80, 0.66)
			nom.shaded = true
			nom.position = Vector3(0, 3.27, GARAGE_Z + 0.215)
			nom.visibility_range_end = 90.0
			corps.add_child(nom)
	add_child(corps)
	corps.global_transform = t
	s["noeud"] = corps
	pieces[sid] = s
	if type in ["potager", "recuperateur"]:
		Cultures.installer(s)
		monde.cultures.montrer(s)
		monde.terrain.refaire_herbe(t.origin, 2.5)
	if type == "garage":
		monde.terrain.refaire_herbe(t.origin, 6.0)
	if multiplayer.is_server():
		var v := monde.ville_en(t.origin, 16.0)
		if v:
			v.boucher_piece(type, t)
	if not charge:
		Sons.jouer("construction", t.origin)
		monde.effets.eclats(t.origin + Vector3.UP * 0.5, Color(0.5, 0.36, 0.22), 14)


static func _habiller(corps: Node3D, type: String) -> void:
	var p := Pieces.obtenir(type)
	var mi := MeshInstance3D.new()
	mi.mesh = p["maille"]
	corps.add_child(mi)
	for b in p["boites"]:
		var c := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = b[0]
		c.shape = f
		c.transform = b[1]
		corps.add_child(c)


@rpc("authority", "call_local", "reliable")
func _retirer(sid: int) -> void:
	if not pieces.has(sid):
		return
	var s: Dictionary = pieces[sid]
	monde.effets.eclats(s["t"].origin + Vector3.UP, Color(0.45, 0.32, 0.2), 30)
	Sons.jouer("destruction", s["t"].origin)
	s["noeud"].queue_free()
	pieces.erase(sid)
	if s["type"] in ["potager", "garage"]:
		monde.terrain.refaire_herbe(s["t"].origin, 6.0)
	if s["type"] == "garage":        # la dalle disparaît : ce qui était garé retombe au sol
		for v: Vehicule in monde.garage.vehicules():
			if v.position.distance_to(s["t"].origin) < 9.0:
				v.reveiller()
	if multiplayer.is_server():
		var v := monde.ville_en(s["t"].origin, 16.0)
		if v:
			v.retracer()


@rpc("authority", "call_local", "unreliable")
func _maj_pv(sid: int, pv: float) -> void:
	if pieces.has(sid):
		pieces[sid]["pv"] = pv
		_trembler(pieces[sid]["noeud"])
		monde.effets.eclats(pieces[sid]["t"].origin + Vector3.UP, Color(0.45, 0.32, 0.2), 6)
		Sons.jouer("coup_bois", pieces[sid]["t"].origin)


func _trembler(n: Node3D) -> void:
	if n.has_meta("tremble"):
		return
	n.set_meta("tremble", true)
	var base := n.position
	var tw := n.create_tween()
	for k in 4:
		tw.tween_property(n, "position", base + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.03, 0.04)
	tw.tween_property(n, "position", base, 0.04)
	tw.tween_callback(func(): n.remove_meta("tremble"))


@rpc("authority", "call_local", "reliable")
func _porte(sid: int, ouverte: bool, cote: float) -> void:
	if not pieces.has(sid):
		return
	pieces[sid]["ouverte"] = ouverte
	pieces[sid]["cote"] = cote
	var porte: Node3D = pieces[sid]["noeud"].get_node("Porte")
	Sons.jouer("porte", porte.global_position)
	create_tween().tween_property(porte, "rotation:y", 1.7 * cote if ouverte else 0.0, 0.3)


@rpc("authority", "call_local", "reliable")
func _flamme(sid: int, allumee: bool) -> void:
	if pieces.has(sid) and pieces[sid].has("flamme"):
		pieces[sid]["eteint"] = not allumee
		pieces[sid]["flamme"].visible = allumee


# --- Sauvegarde et arrivée d'un joueur ---

func exporter(avec_contenu: bool) -> Array:
	var r := []
	for sid: int in pieces:
		var s: Dictionary = pieces[sid]
		var e := {"sid": sid, "type": s["type"], "t": s["t"], "pv": s["pv"]}
		if s.has("ouverte"):
			e["ouverte"] = s["ouverte"]
			e["cote"] = s.get("cote", -1.0)
		if not allume(s):
			e["eteint"] = true
		if Pieges.a_retendre(s):
			e["detendu"] = true
		for k in ["culture", "eau"]:
			if s.has(k):
				e[k] = s[k]
		if avec_contenu and s.has("contenu"):
			e["contenu"] = s["contenu"]
		if avec_contenu:                # reste chez l'hôte
			e["par"] = s.get("par", "")
		r.append(e)
	return r


func importer(liste: Array) -> void:
	for e: Dictionary in liste:
		_ajouter(e["sid"], e["type"], e["t"], e["pv"], true)
		pieces[e["sid"]]["par"] = e.get("par", Reglages.identifiant)       # sauvegarde d'avant : à l'hôte
		if e.has("contenu"):
			pieces[e["sid"]]["contenu"] = e["contenu"]
		if e["type"] in ["potager", "recuperateur"]:
			for k in ["culture", "eau"]:
				if e.has(k):
					pieces[e["sid"]][k] = e[k]
			monde.cultures.montrer(pieces[e["sid"]])
		if e.get("ouverte", false):
			_porte(e["sid"], true, e.get("cote", -1.0))
		if e.get("eteint", false):
			_flamme(e["sid"], false)
		if e.get("detendu", false):
			monde.pieges.reprendre(e["sid"])
