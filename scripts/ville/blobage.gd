class_name Blobage
extends Node
## Le métier « blober ». Un blob maquillé se promène en ville ; un habitant l'emporte, s'enferme à clé avec lui,
## puis le paie, et le blob range ses éclats dans le coffre de son maître.
## Règle du jeu : personne ne sait ce que « blober » veut dire. Ni texte, ni image, ni son ne doit l'expliquer
## ou suggérer quoi que ce soit : c'est absurde, et ça le reste. Jamais avec un enfant.

const PORTEE_VILLE := 120.0      # le blob doit être à cette distance d'une ville pour prendre ce métier
const RENCONTRE := 4.5           # distance à laquelle un passant l'attrape
const REPOS := [35.0, 80.0]      # secondes entre deux clients
const DUREE := [20.0, 30.0]      # secondes enfermés
const LOIN := [110.0, 190.0]     # secondes entre deux paies quand aucun joueur n'est en ville
const COFFRE := 60.0             # un coffre à cette distance des murs de la ville convient encore
const OCCUPES := ["garde", "marchand", "soignant", "aubergiste", "maire", "enfant"]
const PAIE := [12, 20]

const ATTRAPE := ["Hmm, j'vais te blober, toi !", "Toi, viens là que je te blobe.", "Ah, un blobeur ! Allez, hop.", "Ça tombe bien, j'ai justement rien blobé cette semaine.", "Blobons, blobons. Par ici !"]
const FINI := ["Voilà. C'est blobé.", "Deux fois à gauche, une fois à droite. Blobé !", "Ma grand-mère blobait plus vite, mais bon.", "Et encore un mardi de blobé.", "Impeccable. Même le plafond est blobé."]
const OCCUPE := ["Oh, y a du monde. On blobera demain.", "Bon, tant pis, la maison est prise."]
const BRUITS := ["Boing !", "Pouet ?", "Gling gling !", "Cot cot !", "Tagada tagada", "Plaf !", "Ding !", "Blob ?!", "Coin !", "Tut tut !", "Blob blob !", "La louche ! Passe la louche !", "Non, l'autre louche !", "Qui a mis un canard ici ?", "Sept ! J'ai dit sept !", "C'est à l'envers !"]

var monde: Monde
var scenes := {}                 # blob -> {c, v, lot, etape} chez tout le monde ; l'hôte y ajoute {t, essais}
var _nuages := {}                # blob -> décor flou, à l'écran
var _dates := {}                 # habitant (son numéro d'entité) -> jour où il a blobé


# ============================================================ L'hôte décide

## La ville où ce blob exerce, d'après son poste.
func ville_de(p: Vector3, marge := 0.0) -> Ville:
	return monde.ville_en(p, marge)


## Il prend le métier. Renvoie la ville, ou rien s'il n'y en a pas à côté.
func embaucher(b: Blob, j: Joueur) -> Ville:
	for p: Vector3 in [b.global_position, j.global_position]:
		var v := ville_de(p, PORTEE_VILLE)
		if v:
			b.changer_ordre("blober", v.plan.centre)
			b.client_dans = randf_range(5.0, 12.0)
			return v
	return null


## Conduit un blob qui a ce métier, à chaque pas de physique.
func agir(b: Blob, delta: float) -> void:
	if scenes.has(b.eid):
		_jouer(b, scenes[b.eid], delta)
		return
	var v := ville_de(b.poste)
	if v == null:                # la ville n'existe plus
		b.changer_ordre("rester", b.global_position)
		return
	b.client_dans -= delta
	if b.a_ranger >= 0:
		_ranger(b, v, delta)
		return
	if not v.contient(b.global_position):
		b._aller(v.plan.monde((v.plan.portes[0]["pos"] as Vector2) * 0.9), 3.0, Blob.COURSE, delta)
		return
	if not v._eveillee:          # personne pour regarder : seule la paie compte
		b._immobile(delta, "repos")
		if b.client_dans <= 0.0 and _ouvert():
			b.client_dans = randf_range(LOIN[0], LOIN[1])
			_payer(b)
		return
	if b.client_dans <= 0.0 and _ouvert() and b._pas > 0:
		b.client_dans = 1.0
		if _chercher_client(b, v):
			return
	if b.suivre_chemin(delta):
		return
	b._t -= delta
	b._immobile(delta, "dort" if not _ouvert() else ("salue" if fmod(b._t, 4.0) < 1.6 else "repos"))
	if b._t > 0.0 or v._budget <= 0:
		return
	v._budget -= 1
	b._t = randf_range(3.0, 7.0) if _ouvert() else 40.0
	b.prendre_chemin(v.trajet(b.global_position, _flanerie(v)))


func _ouvert() -> bool:
	return monde.ciel.heure > 7.5 and monde.ciel.heure < 20.0


## Un coin de rue où il y a du passage.
func _flanerie(v: Ville) -> Dictionary:
	var q: Vector2 = v.plan.groupes.pick_random() if not v.plan.groupes.is_empty() else Vector2.ZERO
	return v._point(q + Vector2.from_angle(randf() * TAU) * randf_range(1.8, 4.0), randf() * TAU, "repos")


func _chercher_client(b: Blob, v: Ville) -> bool:
	if v.batiment_a(b.global_position) >= 0:
		return false
	for c: Citoyen in v._corps.values():
		if not convient(c, v) or c.global_position.distance_to(b.global_position) > RENCONTRE or not v._voie_libre(c.global_position, b.global_position):
			continue
		var i := _maison(v, c)
		if i < 0:
			continue
		_dates[c.eid] = monde.ciel.jour
		c.sort = "blobe"
		c.chemin = PackedVector3Array()
		c.pas = 0
		v._liberer(c)
		scenes[b.eid] = {"c": c.eid, "v": v.plan.id, "lot": i, "etape": "approche", "t": 0.0, "essais": 0}
		_etape.rpc(b.eid, c.eid, v.plan.id, i, "approche")
		_dire.rpc(c.eid, ATTRAPE.pick_random())
		return true
	return false


## Un adulte qui se promène dehors, sans rien d'important à faire.
func convient(c: Citoyen, v: Ville) -> bool:
	return not c.enfant() and not c.metier in OCCUPES and not c.mort and c.assomme <= 0.0 and c.sort == "routine" and c.is_physics_processing() \
		and not c.etat in ["dort", "assis", "porte", "porte_eau"] and c.id != v.prison.gardien and _dates.get(c.eid, -1) != monde.ciel.jour \
		and v.batiment_a(c.global_position) < 0


## Une maison où il n'y a personne : la sienne si possible, sinon la plus proche.
func _maison(v: Ville, c: Citoyen) -> int:
	var chez: int = v.societe.qui(c.id).get("logis", -1)
	var mieux := -1
	var court := INF
	for i in v.plan.terrains.size():
		var t: Dictionary = v.plan.terrains[i]
		if not t["logement"] or t["type"] == "dortoir" or v.etats[i][0] != "habitee" or v.portes[i] == null or not libre(v, i, c):
			continue
		var d: float = v.portes[i]["centre"].distance_to(c.global_position) - (25.0 if i == chez else 0.0)
		if d < court:
			court = d
			mieux = i
	return mieux


## Personne dans cette maison, ni en chemin pour y entrer ?
func libre(v: Ville, i: int, sauf: Citoyen = null) -> bool:
	if v.verrous.has(i) or scenes.values().any(func(s): return s["v"] == v.plan.id and s["lot"] == i and s["c"] != (sauf.eid if sauf else -1)):
		return false
	for x: Citoyen in v._corps.values():
		if x != sauf and not x.mort and (x.lieu == i or x.but.get("lieu", -1) == i or v.batiment_a(x.global_position) == i):
			return false
	return not monde.entites.joueurs().any(func(j): return v.batiment_a(j.global_position) == i)


func _jouer(b: Blob, s: Dictionary, delta: float) -> void:
	var c := monde.entites.liste.get(s["c"]) as Citoyen
	var v: Ville = monde.villes.get(s["v"])
	if v and not v._eveillee:                      # les joueurs sont partis : l'affaire se finit sans témoin
		_finir(b, s, true)
		return
	if c == null or v == null or c.mort or c.assomme > 0.0 or c.sort != "blobe":
		_finir(b, s, false)
		return
	s["t"] += delta
	b.velocity = Vector3.ZERO
	match s["etape"]:
		"approche":
			var vers := (b.global_position - c.global_position) * Vector3(1, 0, 1)
			c.tourner_vers(vers, delta, 8.0)
			b.tourner_vers(-vers, delta, 8.0)
			b.etat = "repos"
			c.etat = "marche" if vers.length() > 0.8 else "repos"
			if vers.length() > 0.8:
				c.global_position += vers.normalized() * 1.3 * delta
			elif s["t"] > 1.8:
				_partir(b, c, v, s)
		"porte":
			_dans_les_bras(b, c)
			if c.pas < c.chemin.size():
				if s["t"] > 120.0:
					_finir(b, s, false)
			elif v.batiment_a(c.global_position) == s["lot"]:
				if not libre(v, s["lot"], c):
					_dire.rpc(c.eid, OCCUPE.pick_random())
					_finir(b, s, false)
					return
				s["t"] = 0.0
				s["fin"] = randf_range(DUREE[0], DUREE[1])
				_etape.rpc(b.eid, c.eid, s["v"], s["lot"], "dedans")
			elif s["essais"] < 3:
				_partir(b, c, v, s)
			else:
				_finir(b, s, false)
		"dedans":
			c.etat = "repos"
			b.etat = "repos"
			if v.portes[s["lot"]] == null or v.portes[s["lot"]]["ouverte"]:       # on a forcé la porte
				_finir(b, s, false)
			elif s["t"] > s["fin"]:
				_dire.rpc(c.eid, FINI.pick_random())
				_finir(b, s, true)


func _partir(b: Blob, c: Citoyen, v: Ville, s: Dictionary) -> void:
	var but := _coin(v, s["lot"])
	if but.is_empty():
		_finir(b, s, false)
		return
	s["essais"] += 1
	if s["etape"] != "porte":
		_etape.rpc(b.eid, c.eid, s["v"], s["lot"], "porte")
		b.crier("salut")
	c.aller(but, v.trajet(c.global_position, but))


## Au rez-de-chaussée, la place la plus proche de la façade : on doit pouvoir regarder par la fenêtre, pour rien.
func _coin(v: Ville, i: int) -> Dictionary:
	var mieux := -1
	for k in v._plans[i].places.size():
		var p: Dictionary = v._plans[i].places[k]
		if p["genre"] in ["travail", "debout", "assis"] and p["pos"].y < 1.0 and (mieux < 0 or p["pos"].z > v._plans[i].places[mieux]["pos"].z):
			mieux = k
	return {} if mieux < 0 else v._but(i, mieux).merged({"etat": "repos", "cle": ""}, true)


## Porté bien droit devant, il salue les passants.
func _dans_les_bras(b: Blob, c: Citoyen) -> void:
	b.global_position = c.global_position + c.avant() * 0.46 + Vector3.UP * c.taille * 0.40
	b.rotation.y = c.rotation.y
	b.etat = "salue"


func _finir(b: Blob, s: Dictionary, paye: bool) -> void:
	var c := monde.entites.liste.get(s["c"]) as Citoyen
	var v: Ville = monde.villes.get(s["v"])
	_etape.rpc(b.eid, s["c"], s["v"], s["lot"], "")
	b.client_dans = randf_range(REPOS[0], REPOS[1])
	b.prendre_chemin(PackedVector3Array())
	b._t = 1.5
	if v:
		var i := v.batiment_a(b.global_position)
		var p: Vector3 = v._entree(i, b.global_position)[0] if i >= 0 else b.global_position
		b.placer(Vector3(p.x, v.sol(p) + 0.05, p.z), b.rotation.y)
	if c and not c.mort and c.sort == "blobe":
		c.sort = "routine"
		v.reprendre(c)
		c.attente = 2.5
	if paye:
		_payer(b)
		b.gagner_xp(3.0)
		b.crier("fier")


## Un coup, une explosion : on n'emporte plus personne. Faux s'il est enfermé, hors d'atteinte.
func rompre(b: Blob) -> bool:
	if not scenes.has(b.eid):
		return true
	if scenes[b.eid]["etape"] == "dedans":
		return false
	var c := monde.entites.liste.get(scenes[b.eid]["c"]) as Citoyen
	_etape.rpc(b.eid, scenes[b.eid]["c"], scenes[b.eid]["v"], scenes[b.eid]["lot"], "")
	b.client_dans = REPOS[0]
	if c and c.sort == "blobe":
		c.sort = "routine"
		c.ville.reprendre(c)
	return true


# --- La paie ---

func _payer(b: Blob) -> void:
	b.prendre({"eclats": randi_range(PAIE[0], PAIE[1]) + b.niveau})
	var v := ville_de(b.poste)
	b.a_ranger = _coffre(b, v) if v else -1
	if b.a_ranger < 0:
		var j := monde.entites.joueur_par_id(b.maitre)
		if j and b.coffre_absent != monde.ciel.jour:
			b.coffre_absent = monde.ciel.jour
			monde.actions.prevenir(j, "%s n'a pas de coffre où ranger ses éclats. Il les garde dans son baluchon." % b.nom)


## Le coffre de joueur le plus proche, en ville ou juste à côté, où il reste de la place.
func _coffre(b: Blob, v: Ville) -> int:
	var mieux := -1
	var court := INF
	for sid: int in monde.structures.coffres_autour(v.plan.centre, 400.0):
		var p: Vector3 = monde.structures.pieces[sid]["t"].origin
		if v.contient(p, COFFRE) and p.distance_to(b.global_position) < court and Inventaire.place(monde.structures.pieces[sid]["contenu"], "eclats") > 0:
			court = p.distance_to(b.global_position)
			mieux = sid
	return mieux


func _ranger(b: Blob, v: Ville, delta: float) -> void:
	if not monde.structures.pieces.has(b.a_ranger):
		b.a_ranger = _coffre(b, v)
		return
	if v._eveillee and b.suivre_chemin(delta):
		return
	var p: Vector3 = monde.structures.pieces[b.a_ranger]["t"].origin
	if v._eveillee and not b.route_faite and v.contient(b.global_position):      # par les rues, jusqu'au coffre ou jusqu'à la porte de la ville
		if v._budget > 0:
			v._budget -= 1
			b.prendre_chemin(v.trajet(b.global_position, {"lieu": v.batiment_a(p), "pos": Vector3(p.x, v.sol(p), p.z)} if v.contient(p) else v._point((_porte_vers(v, p)) * 0.95, 0.0)))
			b.route_faite = true
		return
	if v._eveillee and not b._aller(p, 1.9, Blob.MARCHE * 1.4, delta):
		return
	var dedans: Array = monde.structures.pieces[b.a_ranger]["contenu"]
	var avant := Inventaire.compter(b.contenu, "eclats")
	for i in b.contenu.size():
		if b.contenu[i] != null and b.contenu[i]["id"] == "eclats":
			Inventaire.transferer(b.contenu, i, dedans)
	var n := avant - Inventaire.compter(b.contenu, "eclats")
	b.contenu_change()
	monde.actions.conteneur_change("s:%d" % b.a_ranger)
	b.a_ranger = -1
	b.route_faite = false
	b._t = 2.0
	b.crier("fier")
	var j := monde.entites.joueur_par_id(b.maitre)
	if j and n > 0:
		monde.actions.prevenir(j, "%s a rangé %d %s dans ton coffre." % [b.nom, n, DB.MONNAIE])


func _porte_vers(v: Ville, p: Vector3) -> Vector2:
	var q := v.plan.local(p)
	var l: Array = v.plan.portes.map(func(x): return x["pos"])
	l.sort_custom(func(x, y): return x.distance_squared_to(q) < y.distance_squared_to(q))
	return l[0]


# ============================================================ Chez tout le monde

@rpc("authority", "call_local", "reliable")
func _etape(eid: int, qui: int, ville: String, lot: int, etape: String) -> void:
	var s: Dictionary = scenes.get(eid, {"t": 0.0, "essais": 0})
	s.merge({"c": qui, "v": ville, "lot": lot, "etape": etape}, true)
	var c := monde.entites.liste.get(qui) as Citoyen
	var b := monde.entites.liste.get(eid) as Blob
	var v: Ville = monde.villes.get(ville)
	if etape == "":
		scenes.erase(eid)
	else:
		scenes[eid] = s
	if c:
		c.porte_blob = etape == "porte"
		c.visible = etape != "dedans"
	if b:
		b.visible = etape != "dedans"
		b._etiquette.visible = etape != "porte"        # pas deux noms l'un sur l'autre
	if v:
		v.verrouiller(lot, etape == "dedans")
	if _nuages.has(eid):
		_nuages[eid].queue_free()
		_nuages.erase(eid)
	if etape == "dedans" and v and b and not monde.headless:
		_nuages[eid] = Nuage.creer(monde, b, v, lot)


@rpc("authority", "call_local", "reliable")
func _dire(eid: int, texte: String) -> void:
	var c := monde.entites.liste.get(eid) as Citoyen
	if c and not monde.headless:
		bulle(c, texte, c.taille + 0.62, 3.5)


## Quelques mots qui montent et s'effacent.
static func bulle(parent: Node3D, texte: String, haut: float, duree: float, portee := 22.0) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 46
	l.outline_size = 12
	l.pixel_size = 0.005
	l.visibility_range_end = portee
	l.position.y = haut
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", haut + 0.25, duree)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(duree - 0.5)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.5).set_delay(duree - 0.5)
	t.tween_callback(l.queue_free)
	return l


func pour_invite() -> Array:
	return scenes.keys().map(func(e): return [e, scenes[e]["c"], scenes[e]["v"], scenes[e]["lot"], scenes[e]["etape"]])


func recevoir(l: Array) -> void:
	for e: Array in l:
		_etape(e[0], e[1], e[2], e[3], e[4])


## Le brouillard derrière la fenêtre. Les deux corps ne sont même pas dessinés : seules des boules de couleur
## s'agitent là-dedans, si bien qu'il n'y a vraiment rien à voir.
class Nuage extends Node3D:
	const RAYON := 0.95
	var _boules: Array[MeshInstance3D] = []
	var _t := randf() * 50.0
	var _bruit := 0.8
	var _porte: Node3D

	static func creer(monde: Monde, b: Blob, v: Ville, lot: int) -> Nuage:
		var n := Nuage.new()
		var plan := v.batiment(lot)
		var repere := v.plan.repere(v.plan.terrains[lot])
		var q := repere.affine_inverse() * b.global_position
		var mx := maxf(plan.l / 2 - RAYON - 0.35, 0.0)
		var mz := maxf(plan.p / 2 - RAYON - 0.35, 0.0)
		monde.add_child(n)
		n.global_position = repere * Vector3(clampf(q.x, -mx, mx), Batiment.SOL + RAYON * 1.12, clampf(q.z, -mz, mz))
		var teintes := [b.corps.couleur, b.corps.couleur.lightened(0.3), Color(0.85, 0.25, 0.18), Color(0.20, 0.45, 0.70), Color(0.90, 0.75, 0.25), Color(0.85, 0.82, 0.75), Color(0.30, 0.55, 0.30)]
		for k in teintes.size():
			var mi := MeshInstance3D.new()
			mi.mesh = CorpsBlob._boule(0.13 + 0.03 * (k % 3))
			mi.material_override = Modeles.materiau(teintes[k], 0.35)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(mi)
			n._boules.append(mi)
		var boule := SphereMesh.new()
		boule.radius = RAYON
		boule.height = RAYON * 2.0
		var brume := MeshInstance3D.new()
		brume.mesh = boule
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/flou.gdshader")
		m.set_shader_parameter("graine", randf() * 6.0)
		m.render_priority = 4
		brume.material_override = m
		brume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(brume)
		# Les bruits sortent par la porte
		n._porte = Node3D.new()
		n.add_child(n._porte)
		n._porte.global_position = repere * Vector3(plan.porte.x, 0, plan.p / 2 + 0.5)
		return n

	func _process(delta: float) -> void:
		_t += delta
		for k in _boules.size():
			var f := 1.3 + k * 0.47
			_boules[k].position = Vector3(sin(_t * f + k) * cos(_t * 0.7 * f), sin(_t * (f + 0.9) + k * 2.0) * 0.9, cos(_t * f * 1.1 + k * 1.7)) * 0.62
		_bruit -= delta
		if _bruit < 0.0:
			_bruit = randf_range(1.6, 3.4)
			Blobage.bulle(_porte, Blobage.BRUITS.pick_random(), randf_range(2.5, 2.9), 1.8, 30.0)
			Sons.jouer(["blob", "coup_bois", "rebond", "sonnette", "blobage"].pick_random(), _porte.global_position, 25.0)
