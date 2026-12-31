class_name Entites
extends Node3D
## Registre de tout ce qui vit : création, synchronisation réseau, apparitions, morts.

var monde: Monde
var liste := {}            # eid -> Entite
var _suivant := 1
var _t_snap := 0.0
var _t_tri := 0.0


func _physics_process(delta: float) -> void:
	if not monde.charge or not multiplayer.is_server():
		return
	_t_tri -= delta
	if _t_tri <= 0.0:
		_t_tri = 0.7
		_endormir()
	_t_snap -= delta
	if _t_snap <= 0.0 and Reseau.en_ligne:
		_t_snap = 1.0 / 15.0
		_diffuser()


## Chaque créature n'est animée et dessinée qu'autant qu'on peut la voir. Une sur huit est revue à chaque image.
## Les habitants de la ville sont suivis par Ville, qui sait dans quel bâtiment ils sont.
var _tour := 0
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if monde.headless or cam == null:
		return
	_tour = (_tour + 1) % 8
	var oeil := cam.global_position
	for eid: int in liste:
		if eid % 8 == _tour and not liste[eid] is Citoyen:
			var j = liste.get(liste[eid].porteur) if liste[eid].porteur != 0 else null
			var a_bord: bool = j is Joueur and j.vehicule != null
			liste[eid].detailler(oeil.distance_to(liste[eid].global_position), a_bord)


## Les créatures loin de tout joueur ne sont pas simulées.
func _endormir() -> void:
	var js := joueurs()
	for e: Entite in liste.values():
		if e is Zombie or e is Animal or e is Blob or e is Soldat or e is Survivant or e is Acheteur:
			var pres := false
			var portee := 220.0 if e is Zombie and e.alerte() else 120.0      # un bruit l'a mis en marche
			for j in js:
				if j.global_position.distance_squared_to(e.global_position) < portee * portee:
					pres = true
					break
			if e is Animal and not e.sauvage() and (e.ordre == "travailler" or (e.compagnon and e.ordre == "suivre" and joueur_par_id(e.maitre) != null)):
				pres = true
			if e is Blob and e.travaille():
				pres = true
			e.set_physics_process(pres or e.assomme > 0.0)      # un assommé se réveille à l'heure, même seul


func _diffuser() -> void:
	var ids := PackedInt32Array()
	var pos := PackedVector3Array()
	var rot := PackedFloat32Array()
	var et := PackedByteArray()
	for e: Entite in liste.values():
		if e is Sac or (e is Pnj and not e.en_garde()) or e is Vehicule or not e.is_physics_processing():
			continue
		ids.append(e.eid)
		pos.append(e.global_position)
		rot.append(e.rotation.y)
		et.append(e.code_etat())
		if ids.size() >= 45:
			_etat.rpc(ids, pos, rot, et)
			ids = PackedInt32Array()
			pos = PackedVector3Array()
			rot = PackedFloat32Array()
			et = PackedByteArray()
	if not ids.is_empty():
		_etat.rpc(ids, pos, rot, et)


@rpc("authority", "call_remote", "unreliable")
func _etat(ids: PackedInt32Array, pos: PackedVector3Array, rot: PackedFloat32Array, et: PackedByteArray) -> void:
	for i in ids.size():
		if liste.has(ids[i]):
			liste[ids[i]].recevoir(pos[i], rot[i], et[i])


@rpc("any_peer", "call_remote", "unreliable_ordered")
func envoyer_joueur(p: Vector3, rot: float, e: int, saut: int) -> void:
	if not multiplayer.is_server():
		return
	var j := joueur_de(Reseau.expediteur())
	if j and saut != j.sauts:       # position d'avant un déplacement décidé ici : elle le ramènerait en arrière
		return
	if j and p.is_finite() and e >= 0 and e < 64 and (e & 15) < Entite.ETATS.size():
		j.recevoir(p, rot, e)


## Dernière position d'un villageois rentré chez lui : ensuite, plus rien n'est envoyé.
func replacer(e: Entite) -> void:
	_replacer.rpc(e.eid, e.position, e.rotation.y, e.code_etat())


@rpc("authority", "call_remote", "reliable")
func _replacer(id: int, p: Vector3, rot: float, etat: int) -> void:
	if liste.has(id):
		liste[id].recevoir(p, rot, etat)


# --- Création ---

func creer(genre: String, donnees: Dictionary, p: Vector3, rot := 0.0) -> Entite:
	var id := _suivant
	_suivant += 1
	_apparaitre.rpc(id, genre, donnees, p, rot)
	return liste[id]


@rpc("authority", "call_local", "reliable")
func _apparaitre(id: int, genre: String, donnees: Dictionary, p: Vector3, rot: float) -> void:
	if not monde.charge or liste.has(id):
		return
	var e := _nouvelle(genre)
	e.monde = monde
	e.eid = id
	e.genre = genre
	e.donnees = donnees
	e.name = "E%d" % id
	e.placer(p, rot)
	add_child(e)
	e.initialiser()
	liste[id] = e
	if e is Joueur and e.local:
		monde.local = e
		monde.preparer(p)


func _nouvelle(genre: String) -> Entite:
	match genre:
		"joueur": return Joueur.new()
		"zombie": return Zombie.new()
		"animal": return Animal.new()
		"pnj": return Pnj.new()
		"citoyen": return Citoyen.new()
		"soldat": return Soldat.new()
		"bandit": return Bandit.new()
		"voyageur": return Voyageur.new()
		"geolier": return Geolier.new()
		"esclave": return Esclave.new()
		"gladiateur": return Gladiateur.new()
		"cible_tir": return CibleTir.new()
		"passant": return Passant.new()
		"blob": return Blob.new()
		"survivant": return Survivant.new()
		"acheteur": return Acheteur.new()
		"vehicule": return Vehicule.new()
	return Sac.new()


func retirer(id: int) -> void:
	_disparaitre.rpc(id)


@rpc("authority", "call_local", "reliable")
func _disparaitre(id: int) -> void:
	if liste.has(id):
		liste[id].queue_free()
		liste.erase(id)


## Tout ce qu'un nouveau venu doit créer chez lui.
func exporter() -> Array:
	var r := []
	for e: Entite in liste.values():
		var d := e.donnees.duplicate()
		d["pv"] = e.pv
		if e is Animal:
			d.merge(e.exporter(), true)
			d["porteur"] = e.porteur
		if e is Survivant:
			d.merge(e.exporter(), true)
			d["porteur"] = e.porteur
		if e is Zombie and e.captif:
			d.merge({"captif": true, "noue": e.noue, "place": e.place, "porteur": e.porteur}, true)
		if e.assomme > 0.0:
			d["assomme"] = e.assomme
		if e is Blob:
			d.merge(e.exporter(), true)
			d.erase("contenu")
		if e is Joueur:
			d["main"] = e.objet_main
		if e is Vehicule:
			d.merge(e.exporter(), true)
			d["contenu"] = []
		r.append([e.eid, e.genre, d, e.global_position, e.rotation.y])
	return r


func importer(l: Array) -> void:
	for e: Array in l:
		_apparaitre(e[0], e[1], e[2], e[3], e[4])
		if e[2].has("assomme") and liste.has(e[0]):
			liste[e[0]].coucher(e[2]["assomme"])


# --- Recherche ---

func joueurs() -> Array[Joueur]:
	var r: Array[Joueur] = []
	for e in liste.values():
		if e is Joueur:
			r.append(e)
	return r


func de_genre(g: String) -> Array:
	return liste.values().filter(func(e): return e.genre == g)


func joueur_de(pair: int) -> Joueur:
	for j in joueurs():
		if j.pair == pair:
			return j
	return null


func joueur_par_id(id: String) -> Joueur:
	for j in joueurs():
		if j.ident == id:
			return j
	return null


var _proies: Array[Entite] = []
var _proies_image := -1
## Ce que les zombies attaquent : joueurs, habitants des villes et animaux apprivoisés.
func proies() -> Array[Entite]:
	if _proies_image != Engine.get_physics_frames():
		_proies_image = Engine.get_physics_frames()
		_proies.clear()
		for e: Entite in liste.values():
			if not e.mort and e.assomme <= 0.0 and (e is Joueur or e is Citoyen or e is Soldat or e is Acheteur or (e is Survivant and not e.a_terre()) or (e.place >= 0 and monde.captifs.au_poteau(e)) or (e is Animal and not e.sauvage() and not e.a_vendre())):
				_proies.append(e)
	return _proies


## L'animal qui accompagne ce joueur, ou null.
func compagnon(ident: String) -> Animal:
	for e in liste.values():
		if e is Animal and e.compagnon and e.maitre == ident:
			return e
	return null


func animal_vise(j: Joueur, dir: Vector3, portee := 4.5) -> Animal:
	var meilleur: Animal = null
	var note := INF
	for e in liste.values():
		if e is Animal and e.sauvage() and not e.mort:
			var v: Vector3 = e.global_position - j.global_position
			var d := v.length()
			v.y = 0
			if d < portee and (d < 1.2 or dir.angle_to(v) < 0.8) and d < note:
				note = d
				meilleur = e
	return meilleur


func blobs_de(ident: String) -> Array:
	return liste.values().filter(func(e): return e is Blob and e.maitre == ident)


# --- Blobs ---

func synchro_blob(b: Blob) -> void:
	_blob.rpc(b.eid, b.infos())


@rpc("authority", "call_local", "reliable")
func _blob(id: int, d: Dictionary) -> void:
	if not liste.has(id):
		return
	var b: Blob = liste[id]
	if b.maitre != d["maitre"] and not d["maitre"].begins_with("#"):
		monde.effets.eclats(b.global_position + Vector3.UP * 0.6, Color(0.75, 0.5, 1.0), 30)
		Sons.jouer("blob_capture", b.global_position)
	b.recevoir_infos(d)


func faire_parler(b: Blob, texte: String) -> void:
	_parler_blob.rpc(b.eid, texte)


@rpc("authority", "call_local", "unreliable")
func _parler_blob(id: int, texte: String) -> void:
	if liste.has(id) and not monde.headless:
		liste[id].dire(texte)


func montrer_gifle(b: Blob, force: float) -> void:
	_gifle.rpc(b.eid, force)


@rpc("authority", "call_local", "unreliable")
func _gifle(id: int, force: float) -> void:
	if liste.has(id):
		var b: Blob = liste[id]
		b.corps.gifler(force)
		monde.effets.eclats(b.global_position + Vector3.UP * 0.6, b.corps.couleur.lightened(0.15), 8)
		Sons.jouer("blob_frappe", b.global_position)


# --- Effets synchronisés ---

func montrer_action(e: Entite, cle: String, vitesse := 1.0) -> void:
	_action.rpc(e.eid, cle, vitesse)


@rpc("authority", "call_local", "unreliable")
func _action(id: int, cle: String, vitesse: float) -> void:
	if liste.has(id):
		var e: Entite = liste[id]
		e.geste(cle, vitesse)
		if e is Zombie:
			Sons.jouer("zombie_attaque", e.global_position, 40.0, 0.0, e.voix())
		elif e is Animal:
			Sons.jouer(e.type + "_attaque", e.global_position)
		elif cle == "attaque":
			Sons.jouer("frappe", e.global_position)


func crier(e: Entite, son: String) -> void:
	_son.rpc(son, e.global_position, e.voix() if e is Zombie else 1.0)


@rpc("authority", "call_local", "unreliable")
func _son(son: String, p: Vector3, hauteur := 1.0) -> void:
	Sons.jouer(son, p, 140.0 if son == "horde" else 60.0, 0.0, hauteur)


func montrer_coup(e: Entite, degats: float, source: Entite = null) -> void:
	if e.assomme > 0.0 and e.pv > 0.0:         # la douleur le réveille
		monde.assommades.reveiller(e)
	synchro_pv(e)
	var h := 1.6
	monde.effets.chiffre.rpc(e.global_position + Vector3.UP * h, str(roundi(degats)), Color(1, 0.9, 0.5))
	var dir := pousser(e, degats, source)
	monde.effets.sang.rpc(e.global_position + Vector3.UP * 1.1, Color(0.25, 0.32, 0.08) if e is Zombie else Color(0.5, 0.05, 0.05), dir if dir != Vector3.ZERO else Vector3.UP)


## Le coup repousse la créature à l'opposé de celui qui frappe. Renvoie la direction.
func pousser(e: Entite, degats: float, source: Entite) -> Vector3:
	var dir := Vector3.ZERO
	if source:
		dir = e.global_position - source.global_position
		dir.y = 0.0
		dir = dir.normalized()
	var force := clampf(degats / maxf(e.pv_max, 1.0) * 2.2, 0.15, 1.3)
	if not e is Joueur:
		e.recul = dir * force * 6.0
	_touche.rpc(e.eid, dir, force)
	return dir


@rpc("authority", "call_local", "unreliable")
func _touche(id: int, dir: Vector3, force: float) -> void:
	if liste.has(id):
		var e: Entite = liste[id]
		e.encaisser(dir, force)
		if not e.mort and e.anim and e.clips.get("touche", "") != "" and e._anim_action <= 0.0:
			e.action(e.clips["touche"], 1.4)


func synchro_pv(e: Entite) -> void:
	_pv.rpc(e.eid, e.pv, e.pv_max)


@rpc("authority", "call_remote", "reliable")
func _pv(id: int, pv: float, m: float) -> void:
	if liste.has(id):
		liste[id].pv = pv
		liste[id].pv_max = m


@rpc("authority", "call_local", "reliable")
func _mourir(id: int) -> void:
	if liste.has(id):
		var e: Entite = liste[id]
		e.mort = true
		e.assomme = 0.0
		e.etat = "mort"
		e.collision_layer = 0
		Sons.jouer(e.genre + "_mort", e.global_position, 40.0, 0.0, e.voix() if e is Zombie else 1.0)


func relever(e: Entite) -> void:
	_relever.rpc(e.eid)


@rpc("authority", "call_local", "reliable")
func _relever(id: int) -> void:
	if liste.has(id):
		liste[id].mort = false
		liste[id].etat = "repos"
		liste[id].collision_layer = 8


@rpc("authority", "call_local", "reliable")
func tenir(id: int, objet: String) -> void:
	if liste.has(id):
		liste[id].tenir(objet)


@rpc("authority", "call_local", "reliable")
func vetir(id: int, tenue: Dictionary) -> void:
	if liste.has(id):
		liste[id].vetir(tenue)


func prevenir(ident: String, texte: String) -> void:
	var j := joueur_par_id(ident)
	if j:
		monde.actions.prevenir(j, texte)


# --- Morts et butin ---

func _tueur(source: Entite) -> Joueur:
	if source is Joueur:
		return source
	if source is Animal and not source.sauvage():
		return joueur_par_id(source.maitre)
	return null


## Ce que chacun a sur lui : objet -> [au moins, au plus].
func _table_poches(e: Entite) -> Dictionary:
	if e is Zombie or e is Animal:
		return e.def["butin"]
	if e is Bandit:
		if e.chef:
			return {"antidote": [1, 2], "bandage": [1, 3], e._objet: [1, 1], "mecanisme": [1, 3], "balle_fusil": [6, 16], "cartouche": [4, 10], "grenade": [0, 2]}
		return {"viande_cuite": [0, 1], "bandage": [0, 1], e._objet: [0, 1], "ferraille": [0, 3], "balle_pistolet": [0, 8], "cartouche": [0, 3], "molotov": [0, 1]}
	if e is Passant:
		return {"pain": [0, 1], "tissu": [0, 1], "biere": [0, 1]}
	if e is Voyageur:
		return {"viande_cuite": [0, 2], "bandage": [0, 2], e._objet: [0, 1], "tissu": [0, 3], "corde": [0, 1], "balle_pistolet": [0, 6]}
	if e is Soldat:
		return {"viande_cuite": [0, 2], "bandage": [0, 1], e._objet: [0, 1], "ferraille": [0, 2], "balle_pistolet": [0, 6], "mecanisme": [0, 1]}
	if e is Citoyen:
		if e.metier == "garde":
			return {"viande_cuite": [0, 2], ["lance", "machette", "epee", "sabre"][e.id % 4]: [0, 1], "bandage": [0, 2]}
		return {"baies": [0, 3], "tissu": [0, 2], "bandage": [0, 1]}
	if e is Acheteur:
		return {"tissu": [0, 2], "viande_cuite": [0, 1], "corde": [0, 1]}
	return {"baies": [0, 2], "bandage": [0, 1], "tissu": [0, 1]}


func tirer_poches(e: Entite) -> Array:
	var cases := Inventaire.vide(8)
	var table := _table_poches(e)
	for o: String in table:
		var n := randi_range(table[o][0], table[o][1])
		if n > 0:
			Inventaire.ajouter(cases, o, n)
	return cases


## Il lâche ce qu'il a sur lui ; ce qu'on lui a déjà pris pendant qu'il était assommé n'y est plus.
func _butin(e: Entite) -> void:
	var cases: Array = e.poches if e.poches != null else tirer_poches(e)
	e.poches = null
	if not Inventaire.est_vide(cases):
		creer_sac(e.global_position, cases, "Butin : " + e.nom)


## Une victoire endurcit l'animal ; la moitié quand il se battait aux côtés de son maître.
func _aguerrir(source: Entite, vaincu: Entite) -> void:
	var n := 10.0 + vaincu.pv_max * 0.05
	if source is Animal and not source.sauvage():
		source.victoires += 1
		source.gagner_xp(n)
	elif source is Joueur:
		var a := compagnon(source.ident)
		if a and a._cible == vaincu:
			a.gagner_xp(n * 0.5)


func mort_zombie(z: Zombie, source: Entite) -> void:
	_mourir.rpc(z.eid)
	_butin(z)
	var j := _tueur(source)
	if j:
		monde.actions.evenement(j, "tuer", z.type, 1)
	if z.def.has("boss"):
		monde.actions.annoncer("%s est vaincu !" % z.nom + (" Le coffre au fond de la grotte est ouvert." if not monde.lieu_par_id(z.donnees.get("lieu", "")).is_empty() else ""))
	_aguerrir(source, z)
	if z.camp != Vector3.INF:
		monde.mort_resident(z)
	monde.annexes.mort(z, j)
	monde.convois.secourus(z, j)
	_enlever_plus_tard(z.eid, 12.0)


func mort_bandit(b: Bandit, source: Entite) -> void:
	_mourir.rpc(b.eid)
	_butin(b)
	if b.donnees.has("lieu"):
		monde.mort_resident(b)
	var j := _tueur(source)
	if j:
		monde.actions.evenement(j, "tuer", "bandit", 1)
		var prime := randi_range(60, 110) if b.chef else randi_range(8, 24)
		j.fiche["argent"] += prime
		monde.actions.salir(j)
		monde.actions.prevenir(j, "Dans ses poches : %d %s." % [prime, DB.MONNAIE])
	monde.annexes.mort(b, j)
	monde.convois.secourus(b, j)
	_aguerrir(source, b)
	_enlever_plus_tard(b.eid, 20.0)


func mort_voyageur(v: Voyageur, source: Entite) -> void:
	_mourir.rpc(v.eid)
	if v is Passant:
		monde.evenements.tue(v, _tueur(source) != null)
	_butin(v)
	_aguerrir(source, v)
	_enlever_plus_tard(v.eid, 20.0)


func mort_pnj(p: Pnj, source: Entite) -> void:
	_mourir.rpc(p.eid)
	_butin(p)
	_aguerrir(source, p)
	monde.regrets.mort_pnj(p)
	_enlever_plus_tard(p.eid, 20.0)


func mort_soldat(s: Soldat, source: Entite) -> void:
	_mourir.rpc(s.eid)
	_butin(s)
	monde.factions.pertes(s.faction, 1)
	var j := _tueur(source)
	if j:
		monde.actions.evenement(j, "tuer", "soldat", 1)
		monde.factions.venger(j.ident, s.faction)
	_aguerrir(source, s)
	_enlever_plus_tard(s.eid, 20.0)


func mort_animal(a: Animal, source: Entite) -> void:
	_mourir.rpc(a.eid)
	_butin(a)
	var j := _tueur(source)
	if j:
		monde.actions.evenement(j, "tuer", a.type, 1)
	_aguerrir(source, a)
	_enlever_plus_tard(a.eid, 10.0)


func _enlever_plus_tard(id: int, delai: float) -> void:
	await get_tree().create_timer(delai).timeout
	if is_inside_tree() and liste.has(id):
		retirer(id)


func creer_sac(p: Vector3, cases: Array, titre: String, a_joueur := false) -> Sac:
	p.y = maxf(p.y, monde.gen.hauteur(p.x, p.z))
	var s := creer("sac", {"nom": titre, "joueur": a_joueur}, p) as Sac
	s.contenu = cases.duplicate(true)
	if not a_joueur:
		_enlever_sac_plus_tard(s.eid)
	return s


func _enlever_sac_plus_tard(id: int) -> void:
	await get_tree().create_timer(600.0).timeout
	if is_inside_tree() and liste.has(id):
		retirer(id)


# --- Apprivoisement ---

func apprivoiser(a: Animal, j: Joueur) -> void:
	Inventaire.retirer(j.fiche["inv"], "collier", 1)
	a.maitre = j.ident
	if a.nom == a.def["nom"]:
		a.nom = DB.NOMS_ANIMAUX.pick_random()
	a._cible = null
	a.mort = false
	a.pv = a.pv_max
	a.niveau = 1 + j.niveau("dressage") / 5
	a._calculer_pv()
	a.pv = a.pv_max
	var ancien := compagnon(j.ident)
	if ancien and ancien.soin == "":
		monde.elevage.envoyer_a_la_base(a)
	else:
		monde.elevage.prendre_avec(a)
	synchro_animal(a)
	_feter.rpc(a.global_position)
	monde.actions.gagner(j, "dressage", 25.0)
	monde.actions.maj_main(j)
	if a.compagnon:
		monde.actions.prevenir(j, "%s apprivoisé ! %s te suit. Regarde-le et appuie sur {interagir} pour ses ordres ; {ordre} en visant un ennemi, et il l'attaque." % [a.def["nom"], a.nom])
	else:
		monde.actions.prevenir(j, "%s apprivoisé ! %s t'accompagne déjà, alors %s %s" % [a.def["nom"], ancien.nom, a.nom, "part pour ta base." if monde.elevage.a_une_base(a) else "t'attend ici jusqu'à ce que tu aies une base."])
	monde.actions.evenement(j, "apprivoiser", a.type, 1)


@rpc("authority", "call_local", "unreliable")
func _feter(p: Vector3) -> void:
	monde.effets.eclats(p + Vector3.UP, Color(0.4, 0.9, 1.0), 40)
	Sons.jouer("apprivoise", p)


func synchro_animal(a: Animal) -> void:
	_animal.rpc(a.eid, a.infos())


@rpc("authority", "call_local", "reliable")
func _animal(id: int, d: Dictionary) -> void:
	if not liste.has(id):
		return
	var a: Animal = liste[id]
	a.recevoir_infos(d)
