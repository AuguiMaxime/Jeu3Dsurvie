class_name Combat
extends Node
## Armes à feu, projectiles, explosions, flammes, saignements. L'hôte décide, tout le monde voit.
## Les réglages de chaque arme sont dans DB.OBJETS (voir la légende en haut de db.gd).

const TIC := 0.5
const BRULURE := 5.0             # dégâts par tic
const SAIGNEMENT := 2.5
const TETE := 2.0                # une balle dans la tête
const PORTEE_RAMASSAGE := 1.5
const DECOR := 0
const CHAIR := 1
const RIEN := 2

var monde: Monde
var projectiles := {}            # num -> Projectile, chez tout le monde
var _num := 0
var _maux := {}                  # eid -> {"feu": [secondes, eid du coupable], "saigne": [...]}
var _zones := []                 # {genre, pos, rayon, reste, source}
var _recharges := {}             # pair -> [objet, numéro d'ordre]
var _ordre := 0
var _t := 0.0


# ============================================================ Chargeurs

static func dans_chargeur(f: Dictionary, id: String) -> int:
	return f.get("charge", {}).get(id, 0)


## Munition que l'arme utilise ; un arc garde celle que le joueur a choisie.
static func munition(f: Dictionary, id: String) -> String:
	var a: Dictionary = DB.OBJETS[id]
	var m: String = f.get("traits", {}).get(id, a["munition"])
	if not a.has("munitions"):
		return a["munition"]
	if m in a["munitions"] and Inventaire.compter(f["inv"], m) > 0:
		return m
	for autre: String in a["munitions"]:
		if Inventaire.compter(f["inv"], autre) > 0:
			return autre
	return a["munition"]


## Coups prêts à partir.
static func prets(f: Dictionary, id: String) -> int:
	return dans_chargeur(f, id) if DB.OBJETS[id].has("chargeur") else Inventaire.compter(f["inv"], munition(f, id))


static func user(f: Dictionary, id: String) -> void:
	if DB.OBJETS[id].has("chargeur"):
		f["charge"][id] = dans_chargeur(f, id) - 1
	else:
		Inventaire.retirer(f["inv"], munition(f, id), 1)


func recharge_en_cours(j: Joueur) -> bool:
	return _recharges.has(j.pair) and _recharges[j.pair][0] == j.objet_main


## Le joueur change de chargeur, ou de flèches s'il tient un arc.
@rpc("any_peer", "call_local", "reliable")
func recharger() -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	if j == null or j.mort or j.en_cage or j.vehicule or j.porte != 0 or recharge_en_cours(j):
		return
	var id := j.objet_main
	var a: Dictionary = DB.OBJETS.get(id, {})
	if a.has("munitions"):
		_changer_fleches(j, id, a["munitions"])
		return
	if not a.has("chargeur") or dans_chargeur(j.fiche, id) >= a["chargeur"]:
		return
	if Inventaire.compter(j.fiche["inv"], a["munition"]) <= 0:
		monde.actions.prevenir(j, "Plus de munitions : %s" % DB.nom_objet(a["munition"]))
		return
	_ordre += 1
	var ordre := _ordre
	_recharges[j.pair] = [id, ordre]
	monde.entites.montrer_action(j, "recharger", 1.0 / a["recharge"])
	_son.rpc("recharger_" + id, "recharger", j.global_position, 25.0)
	await get_tree().create_timer(a["recharge"]).timeout
	if not is_instance_valid(j) or not j.is_inside_tree() or _recharges.get(j.pair, ["", 0])[1] != ordre:
		return
	_recharges.erase(j.pair)
	if j.objet_main != id or j.mort:
		return
	if not j.fiche.has("charge"):
		j.fiche["charge"] = {}
	var avant := dans_chargeur(j.fiche, id)
	if a["munition"] == "essence":           # un jerrican fait le plein
		if Inventaire.retirer(j.fiche["inv"], "essence", 1) == 0:
			j.fiche["charge"][id] = a["chargeur"]
	else:
		var manque: int = a["chargeur"] - avant
		j.fiche["charge"][id] = avant + manque - Inventaire.retirer(j.fiche["inv"], a["munition"], manque)
	monde.actions.maj_main(j)
	monde.actions.salir(j)


func _changer_fleches(j: Joueur, id: String, sortes: Array) -> void:
	var ici := sortes.find(munition(j.fiche, id))
	for k in range(1, sortes.size()):
		var m: String = sortes[(ici + k) % sortes.size()]
		if Inventaire.compter(j.fiche["inv"], m) > 0:
			if not j.fiche.has("traits"):
				j.fiche["traits"] = {}
			j.fiche["traits"][id] = m
			monde.actions.prevenir(j, DB.nom_objet(m))
			monde.actions.salir(j)
			return
	monde.actions.prevenir(j, "Tu n'as pas d'autres flèches.")


# ============================================================ Tirer

const COUP_DE_FEU := 50         # bruit à partir duquel un tir s'entend de très loin

func tirer(j: Joueur, id: String, dir: Vector3) -> void:
	var rang := Rarete.en_main(j)
	var a := Rarete.fiche(id, rang)
	if recharge_en_cours(j) or prets(j.fiche, id) <= 0:
		return
	var m := munition(j.fiche, id)
	user(j.fiche, id)
	monde.actions.salir(j)
	if a["bruit"] >= COUP_DE_FEU and not a.has("silence"):
		monde.detonation(j.global_position, a["bruit"] * 1.3, a["bruit"] * 2.0, a["bruit"] * 3.0, 0.25)
	else:
		monde.bruit(j.global_position, a["bruit"])
	if a.has("jet_feu"):
		monde.entites.montrer_action(j, "tir")
		if _cracher(j, a, dir):
			monde.actions.user_arme(j, id)
		return
	var de := j.global_position + Vector3.UP * j.hauteur_tir() + dir * 0.4
	var ecart := dispersion(j, a)
	var force := 1.0 + j.niveau("tir") * 0.02
	if a["vitesse"] > 0.0:
		monde.entites.montrer_action(j, "tir")
		var d := _devier(dir, ecart)
		envoyer(m, id, de, d * a["vitesse"], a.get("chute", 9.0), j, a["degats"] * force, Rarete.FORCE[rang])
		return
	var plombs: int = a.get("plombs", 1)
	var fins := PackedVector3Array()
	var genres := PackedByteArray()
	var touches := {}
	var tetes := {}
	for k in plombs:
		var d := _devier(dir, ecart)
		var fin: Vector3 = de + d * a["porte"]
		var r := monde.actions._rayon(de, fin, j)
		if r.is_empty():
			fins.append(fin)
			genres.append(RIEN)
			continue
		var p: Vector3 = r["position"]
		fins.append(p)
		var e = r["collider"]
		genres.append(CHAIR if e is Entite and not e is Vehicule else DECOR)
		if e is Entite:
			var loin := clampf(1.55 - de.distance_to(p) / a["porte"] * 1.1, 0.4, 1.0)
			var n: float = a["degats"] * force / plombs * loin
			if _a_la_tete(e, p):
				n *= TETE if plombs == 1 else 1.4
				tetes[e] = true
			touches[e] = touches.get(e, 0.0) + n
	_coup_de_feu.rpc(j.eid, id, fins, genres)
	var use := false
	for e: Entite in touches:
		if atteindre(j, e, touches[e], a, a["cadence"]):
			use = use or not e is Blob
			if tetes.has(e) and plombs == 1:
				monde.effets.chiffre.rpc(e.global_position + Vector3.UP * (e.taille + 0.35), "Tête !", Color(1.0, 0.45, 0.2))
	if use:
		monde.actions.user_arme(j, id)


## Plus on bouge, moins on est précis. Viser et s'accroupir aident.
func dispersion(j: Joueur, a: Dictionary) -> float:
	var n: float = a.get("ecart", 0.0) * (1.0 - j.niveau("tir") * 0.008)
	if not j.viser:
		n = n * (1.3 if a.has("plombs") or a.get("prise", "") == "hanche" else 2.0) + 0.006
	if j.etat == "course":
		n *= 1.8
	return n * (0.7 if j.accroupi else 1.0)


static func _devier(dir: Vector3, ecart: float) -> Vector3:
	var cote := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	var a := randf() * TAU
	var r := sqrt(randf()) * ecart
	return (dir + cote * cos(a) * r + cote.cross(dir) * sin(a) * r).normalized()


static func _a_la_tete(e: Entite, p: Vector3) -> bool:
	return (e is Zombie or e is Humain) and p.y - e.global_position.y > e.taille * 0.83


static func epargne(e: Entite) -> bool:
	return e.mort or (e is Pnj and not e.tuable()) or e is Sac or e is Survivant or e is Vehicule or (e is Gladiateur and e.paisible()) or (e is Animal and not e.sauvage())


const PVP := 0.6                 # part des dégâts entre joueurs : les armes sont réglées pour les zombies

## En PvP : un autre joueur, ou la bête d'un autre joueur.
func rival(e: Entite, ident: String) -> bool:
	return (e is Joueur and not e.en_cage and monde.adversaires(ident, e.ident)) or (e is Animal and not e.sauvage() and not e.a_vendre() and monde.adversaires(ident, e.maitre))


## Ce que les coups de ce joueur (ou de personne) épargnent.
func intouchable(e: Entite, j: Joueur) -> bool:
	if not e.mort and j and rival(e, j.ident):
		return false
	return e is Joueur or epargne(e) or (e is Pnj and j == null)      # un donneur de quêtes ne meurt que de la main d'un joueur


static func adouci(e: Entite) -> float:
	return PVP if e is Joueur else 1.0


## En PvP, tirer sur un véhicule occupé : la carrosserie prend, ou son conducteur s'il est à découvert.
func _tirer_sur_vehicule(j: Joueur, v: Vehicule, degats: float) -> bool:
	for o: int in v.occupants:
		var e = monde.entites.liste.get(o)
		if j and e is Joueur and not intouchable(e, j):
			e.blesser(degats * PVP, j)
			return true
	return false


## Un projectile ou une balle touche. Renvoie faux si la cible ne craint rien.
func atteindre(j: Joueur, e: Entite, degats: float, a: Dictionary, cadence := 0.7) -> bool:
	if e is Vehicule:
		return _tirer_sur_vehicule(j, e, degats)
	if intouchable(e, j):
		return false
	if degats > 0.0:
		e.blesser(degats * adouci(e), j)
	infliger(e, a, j)
	if j:
		monde.actions.gagner(j, "tir", (3.0 if not e is Blob else 0.4) * clampf(cadence / 0.7, 0.12, 1.0))
		monde.actions._soutien(j, e)
	return true


## Ce que l'arme laisse en plus de la blessure : saignement, étourdissement, feu, recul.
func infliger(e: Entite, a: Dictionary, source: Entite) -> void:
	if a.has("recule") and not e is Joueur:
		e.recul *= a["recule"] * (0.3 if e is Zombie and e.def.has("boss") else 1.0)
	if e is Blob or e.mort:
		return
	if a.has("saigne"):
		_mal(e, "saigne", a["saigne"], source)
	if a.has("feu"):
		enflammer(e, a["feu"], source)
	if a.has("sonne") and not e is Joueur:
		var n: float = a["sonne"] * (0.25 if e is Zombie and e.def.has("boss") else 1.0)
		e.sonne = maxf(e.sonne, n)
		_etourdi.rpc(e.eid, n)


func enflammer(e: Entite, duree: float, source: Entite) -> void:
	if e is Blob or e.mort:
		return
	var neuf: bool = _maux.get(e.eid, {}).get("feu", [0.0])[0] < 1.0
	_mal(e, "feu", duree, source)
	if neuf:
		_flammes.rpc(e.eid, duree)


func _mal(e: Entite, genre: String, duree: float, source: Entite) -> void:
	if not _maux.has(e.eid):
		_maux[e.eid] = {}
	_maux[e.eid][genre] = [maxf(duree, _maux[e.eid].get(genre, [0.0])[0]), source.eid if source else 0]


## Vrai si un ennemi a pris les flammes.
func _cracher(j: Joueur, a: Dictionary, dir: Vector3) -> bool:
	var touche := false
	for e: Entite in monde.entites.liste.values():
		if intouchable(e, j) or e == j:
			continue
		var v := e.global_position + Vector3.UP * e.taille * 0.5 - (j.global_position + Vector3.UP * j.hauteur_tir())
		if v.length() < a["porte"] and (v.length() < 1.2 or dir.angle_to(v) < 0.26) and j.voit(e):
			touche = (atteindre(j, e, a["degats"], a, a["cadence"]) and not e is Blob) or touche
	return touche


# ============================================================ Projectiles

static func vitesse_lancer(id: String, dir: Vector3) -> Vector3:
	var a: Dictionary = DB.OBJETS[id]
	if a.has("piege"):
		return Vector3(dir.x, 0, dir.z).normalized() * a["vitesse"] * 0.6 + Vector3.UP * 1.5
	return (dir + Vector3.UP * (0.20 if a.has("meche") else 0.05)).normalized() * a["vitesse"]


func lancer(j: Joueur, id: String, dir: Vector3) -> void:
	if Inventaire.compter(j.fiche["inv"], id) <= 0:
		return
	Inventaire.retirer(j.fiche["inv"], id, 1)
	monde.actions.maj_main(j)
	monde.actions.salir(j)
	var a: Dictionary = DB.OBJETS[id]
	monde.bruit(j.global_position, a["bruit"])
	envoyer(id, id, depart(j), vitesse_lancer(id, dir), a["chute"], j, a["degats"] * (1.0 + j.niveau("tir") * 0.02))


static func depart(j: Joueur) -> Vector3:
	return j.global_position + Vector3.UP * (j.hauteur_tir() + 0.2)


func envoyer(objet: String, arme: String, de: Vector3, vitesse: Vector3, chute: float, j: Joueur, degats: float, souffle := 1.0) -> void:
	_num += 1
	var reprend: bool = randf() < DB.OBJETS[objet].get("reprise", 0.0)
	_projectile.rpc(_num, objet, arme, de, vitesse, chute, j.eid if j else 0, degats, reprend)
	if projectiles.has(_num):
		projectiles[_num].souffle = souffle


@rpc("authority", "call_local", "reliable")
func _projectile(num: int, objet: String, arme: String, de: Vector3, vitesse: Vector3, chute: float, tireur: int, degats: float, reprend: bool) -> void:
	if not monde.charge:
		return
	var p := Projectile.new()
	p.monde = monde
	p.num = num
	p.objet = objet
	p.arme = arme
	p.vitesse = vitesse
	p.chute = chute
	p.tireur = tireur
	p.degats = degats
	p.reprend = reprend
	projectiles[num] = p
	p.tree_exiting.connect(func(): projectiles.erase(num))
	monde.effets.add_child(p)
	p.global_position = de
	if arme != objet:
		Sons.varier("tir_" + arme, "arc" if DB.OBJETS[arme].get("prise", "") != "roquette" else "explosion", de, 60.0)
	else:
		Sons.varier("lancer_" + arme, "lancer", de, 25.0)


## Chez l'hôte : le projectile vient de frapper quelque chose.
func arrivee(p: Projectile, ou: Vector3, e: Entite) -> void:
	var d: Dictionary = DB.OBJETS[p.objet]
	var j = monde.entites.liste.get(p.tireur) as Joueur
	var use := false
	if e and (not e is Vehicule or monde.pvp):
		var a: Dictionary = DB.OBJETS[p.arme].duplicate()
		a.merge(d, true)
		var n := p.degats
		if n > 0.0 and _a_la_tete(e, ou):
			n *= TETE
		var touche := atteindre(j, e, n, a)
		use = touche and not e is Blob
		if touche and n > p.degats:
			monde.effets.chiffre.rpc(e.global_position + Vector3.UP * (e.taille + 0.35), "Tête !", Color(1.0, 0.45, 0.2))
	elif p.objet == p.arme or not d.has("explosion"):
		monde.bruit(ou, 6.0)
	if d.has("explosion"):
		use = exploser(ou, d["explosion"][0], d["explosion"][1] * p.souffle, j) or use
	if use and j:
		monde.actions.user_arme(j, p.arme)
	if d.has("brasier"):
		_embraser(ou, d["brasier"][0], d["brasier"][1], j)


## Chez l'hôte : la mèche est arrivée au bout.
func meche_finie(p: Projectile) -> void:
	var d: Dictionary = DB.OBJETS[p.objet]
	var j = monde.entites.liste.get(p.tireur) as Joueur
	if d.has("explosion"):
		retirer_projectile(p.num)
		exploser(p.global_position, d["explosion"][0], d["explosion"][1] * p.souffle, j)
	elif d.has("fumee"):
		_zones.append({"genre": "fumee", "pos": p.global_position, "rayon": d["fumee"][0], "reste": d["fumee"][1], "source": 0})
	elif d.has("leurre"):
		_zones.append({"genre": "leurre", "pos": p.global_position, "rayon": d["leurre"][0], "reste": d["leurre"][1], "source": 0})


func retirer_projectile(num: int) -> void:
	_retirer.rpc(num)


@rpc("authority", "call_local", "reliable")
func _retirer(num: int) -> void:
	if projectiles.has(num) and is_instance_valid(projectiles[num]):
		projectiles[num].queue_free()


## Une flèche, un couteau planté : on le reprend en passant dessus.
func ramasser(p: Projectile) -> void:
	for j in monde.entites.joueurs():
		if not j.mort and not j.en_cage and j.global_position.distance_to(p.global_position) < PORTEE_RAMASSAGE:
			retirer_projectile(p.num)
			monde.actions.donner(j, p.objet, 1, false)
			return


## Qui fait sauter une mine : jamais un joueur, ni ses bêtes, ni un passant. En PvP, les rivaux de celui qui l'a posée.
func declenche_mine(p: Projectile, rayon: float) -> bool:
	var j = monde.entites.liste.get(p.tireur) as Joueur
	for e: Entite in monde.entites.liste.values():
		if not e.mort and not e.captif and (e is Zombie or (e is Soldat and not e.paisible()) or (e is Animal and e.sauvage()) or (j and rival(e, j.ident))) and e.global_position.distance_to(p.global_position) < rayon:
			return true
	return false


# ============================================================ Explosions et feu

## Vrai si un ennemi est pris dedans.
func exploser(ou: Vector3, rayon: float, degats: float, source: Joueur) -> bool:
	var touche := false
	_explosion.rpc(ou, rayon)
	monde.detonation(ou, 300.0, 350.0, 700.0, 0.7)
	var centre := ou + Vector3.UP * 0.4
	for e: Entite in monde.entites.liste.values():
		if not is_instance_valid(e) or e.mort or e is Sac:
			continue
		var milieu := e.global_position + Vector3.UP * minf(e.taille * 0.5, 0.9)
		var d := centre.distance_to(milieu)
		if d > rayon:
			continue
		var n := degats * (1.0 - 0.75 * d / rayon)
		var q := PhysicsRayQueryParameters3D.create(centre, milieu, 1 | 2, [e.get_rid()])
		if not monde.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			n *= 0.3                    # à l'abri derrière un mur ou un tronc
		if e is Joueur:
			if e == source:             # ses propres explosifs lui font mal, pas ceux de ses amis
				monde.actions.blesser_joueur(e, n * 0.4, null, {})
			elif not intouchable(e, source):
				e.blesser(n * PVP, source)
		elif e is Vehicule:
			monde.garage._abimer(e, n * 0.6)
		elif not intouchable(e, source):
			touche = touche or not e is Blob
			e.blesser(n, source)
			e.recul = (milieu - centre).normalized() * Vector3(1, 0, 1) * 15.0 * (1.0 - d / rayon) * (0.3 if e is Zombie and e.def.has("boss") else 1.0)
	for i in monde.nature.autour(ou, rayon * 0.7):
		if DB.NATURE[monde.gen.nat_type[i]]["outil"] == "main":
			continue
		var butin := monde.nature.frapper(i, degats * 0.6, ou)
		for o: String in butin:
			if source:
				monde.actions.donner(source, o, butin[o])
	for sid: int in monde.structures.pieces.keys():
		if monde.structures.pieces.has(sid):
			var d: float = monde.structures.pieces[sid]["t"].origin.distance_to(ou)
			if d < rayon * 0.8:
				monde.structures.blesser(sid, degats * (1.0 - d / rayon))
	# Les autres charges au sol sautent à leur tour
	for p: Projectile in projectiles.values():
		if is_instance_valid(p) and not p.is_queued_for_deletion() and p.dort and DB.OBJETS[p.objet].has("explosion") and p.global_position.distance_to(ou) < rayon:
			p.sauter_dans(0.18)
	return touche


func _embraser(ou: Vector3, rayon: float, duree: float, j: Joueur) -> void:
	_zones.append({"genre": "feu", "pos": ou, "rayon": rayon, "reste": duree, "source": j.eid if j else 0})
	_brasier.rpc(ou, rayon, duree)
	monde.bruit(ou, 25.0)


func dans_fumee(p: Vector3) -> bool:
	return _zones.any(func(z): return z["genre"] == "fumee" and p.distance_to(z["pos"]) < z["rayon"])


func _physics_process(delta: float) -> void:
	if not monde.charge or not multiplayer.is_server():
		return
	_t += delta
	if _t < TIC:
		return
	_t -= TIC
	for z: Dictionary in _zones:
		z["reste"] -= TIC
		match z["genre"]:
			"leurre":
				monde.bruit(z["pos"], z["rayon"])
			"feu":
				var source = monde.entites.liste.get(z["source"])
				for e: Entite in monde.entites.liste.values():
					if absf(e.global_position.y - z["pos"].y) > 2.0 or Vector2(e.global_position.x - z["pos"].x, e.global_position.z - z["pos"].z).length() > z["rayon"]:
						continue
					if e is Joueur:
						if source:
							monde.actions.accuser(e, source)
						monde.actions.blesser_joueur(e, 3.5, null, {})
					elif not intouchable(e, source as Joueur):
						enflammer(e, 3.0, source)
	_zones = _zones.filter(func(z): return z["reste"] > 0.0)
	for id: int in _maux.keys():
		var e = monde.entites.liste.get(id)
		if e == null or e.mort or _maux[id].is_empty():
			_maux.erase(id)
			continue
		for genre: String in _maux[id].keys():
			var mal: Array = _maux[id][genre]
			mal[0] -= TIC
			if mal[0] <= 0.0:
				_maux[id].erase(genre)
			var n := BRULURE if genre == "feu" else SAIGNEMENT
			# Pas de source tant qu'il tient debout : la douleur ne le pousse pas
			e.blesser(n, monde.entites.liste.get(mal[1]) if e.pv <= n else null, {"mal": genre})
			if e.mort:
				break


# ============================================================ Sauvegarde et invités : les mines restent en place

func exporter() -> Array:
	var r := []
	for p: Projectile in projectiles.values():
		if is_instance_valid(p) and p.dort and DB.OBJETS[p.objet].has("piege"):
			r.append([p.num, p.objet, p.global_position])
	return r


func importer(liste: Array) -> void:
	for l: Array in liste:
		_num = maxi(_num, l[0])
		_projectile(l[0], l[1], l[1], l[2], Vector3.ZERO, 0.0, 0, 0.0, false)
		projectiles[l[0]].endormir()


# ============================================================ Ce qu'on voit

@rpc("authority", "call_local", "reliable")
func _son(precis: String, sinon: String, p: Vector3, portee: float) -> void:
	Sons.varier(precis, sinon, p, portee)


@rpc("authority", "call_local", "unreliable")
func _coup_de_feu(eid: int, id: String, fins: PackedVector3Array, genres: PackedByteArray) -> void:
	if not monde.entites.liste.has(eid):
		return
	var j: Joueur = monde.entites.liste[eid]
	var a: Dictionary = DB.OBJETS[id]
	j.geste("tir")
	Sons.varier("tir_" + id, "silencieux" if a.has("silence") else "fusil", j.global_position, a["bruit"] * 2.0)
	if monde.headless:
		return
	var de := j.bouche()
	monde.effets.feu_de_bouche(de, (fins[0] - de).normalized(), 0.35 if a.has("silence") else clampf(a["recul"] * 18.0, 0.55, 1.25), j.arme_en_main())
	if not a.has("pompe") and not a.has("verrou") and id != "revolver" and id != "canon_scie" and id != "fusil_double":
		monde.effets.douille(j.culasse(), j.global_basis.x * -1.0, a["munition"])
	for k in fins.size():
		if a["cadence"] > 0.2 or randf() < 0.5:
			monde.effets.trait_de_balle(de, fins[k])
		if genres[k] == DECOR:
			monde.effets.impact_balle(fins[k], (de - fins[k]).normalized())


@rpc("authority", "call_local", "reliable")
func _explosion(ou: Vector3, rayon: float) -> void:
	Sons.varier("explosion", "roche_cassee", ou, 300.0)
	if monde.headless:
		return
	monde.effets.explosion(ou, rayon)
	if monde.local:
		monde.local.secouer(clampf(0.16 - monde.local.global_position.distance_to(ou) * 0.0032, 0.0, 0.14))


@rpc("authority", "call_local", "reliable")
func _brasier(ou: Vector3, rayon: float, duree: float) -> void:
	Sons.varier("brasier", "feu", ou, 60.0)
	if not monde.headless:
		monde.effets.brasier(ou, rayon, duree)


@rpc("authority", "call_local", "unreliable")
func _flammes(eid: int, duree: float) -> void:
	if monde.entites.liste.has(eid) and not monde.headless:
		var e: Entite = monde.entites.liste[eid]
		if e.has_node("Flammes"):
			return
		var f := Effets.flamme(0.95)
		f.name = "Flammes"
		f.position.y = e.taille * 0.5
		e.add_child(f)
		get_tree().create_timer(duree).timeout.connect(func():
			if is_instance_valid(f):
				f.queue_free())


@rpc("authority", "call_local", "unreliable")
func _etourdi(eid: int, duree: float) -> void:
	if monde.entites.liste.has(eid) and not monde.headless:
		monde.effets.etoiles(monde.entites.liste[eid], duree)
