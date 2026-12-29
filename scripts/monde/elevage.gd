class_name Elevage
extends Node
## Vie des animaux apprivoisés, côté hôte : blessures graves, convalescence chez un soigneur,
## repas à la mangeoire, production et naissances. Tout suit l'heure du monde : dormir fait avancer.

# Durées en heures de jeu (une heure de jeu = une minute)
const SURVIE := 48.0             # temps pour ramener un animal inconscient
const CONVALESCENCE := 18.0
const REPAS := 12.0              # ce que tient un animal après avoir mangé
const REPU_MAX := 36.0
const GESTATION := 24.0
const CROISSANCE := 48.0
const RAYON := 16.0              # portée d'une mangeoire
const PAR_ENCLOS := 10
const PORTEE_SOIN := 5.0
const REVEIL_LIT := 1.0         # une minute couché dans un lit, et l'animal inconscient se relève
const AVEC_SOI := 40.0           # les bêtes à cette distance sont soignées avec leur maître

var monde: Monde
var soigneurs := {}              # id -> {nom, pos} : une ville ajoute les siens avec ajouter_soigneur
var _avant := -1.0
var _grognements := {}           # joueur -> instant de la dernière alerte


func heure() -> float:
	return monde.ciel.jour * 24.0 + monde.ciel.heure


## Déclare quelqu'un à qui confier un animal inconscient. Son Pnj porte "soigneur": id dans ses donnees.
func ajouter_soigneur(id: String, nom: String, pos: Vector3) -> void:
	soigneurs[id] = {"nom": nom, "pos": pos}


func peut_grogner(maitre: String) -> bool:
	var t := Time.get_ticks_msec()
	if t - _grognements.get(maitre, -100000) < 45000:
		return false
	_grognements[maitre] = t
	return true


# ============================================================ Le temps qui passe

## Appelé toutes les deux secondes par le monde.
func battement() -> void:
	var h := heure()
	var dt := clampf(h - _avant, 0.0, 12.0) if _avant >= 0.0 else 0.0
	_avant = h
	for a: Animal in monde.entites.de_genre("animal"):
		if a.sauvage() or a.a_vendre():
			continue
		match a.soin:
			"inconscient":
				if a.porteur != 0:
					continue
				if h >= a.echeance:
					_perdre(a)
				elif not a.averti and a.echeance - h < 12.0:
					a.averti = true
					monde.entites.prevenir(a.maitre, "%s s'affaiblit. Ramène-le vite à un soigneur !" % a.nom)
			"convalescence":
				a.pv = a.pv_max * clampf((h - a.debut_soin) / maxf(a.echeance - a.debut_soin, 0.1), 0.02, 1.0)
				if h >= a.echeance:
					_guerir(a)
			"alite":
				if h >= a.echeance:
					_debout(a, 1.0)
					monde.entites.prevenir(a.maitre, "%s se réveille, à bout de forces. Un bandage lui ferait du bien." % a.nom)
			_:
				_vivre(a, h, dt)
				_rapatrier(a)
				if a.xp != a._xp_envoye:
					a._xp_envoye = a.xp
					monde.entites.synchro_animal(a)


func _vivre(a: Animal, h: float, dt: float) -> void:
	var m := a.pv_max
	a._calculer_pv()
	if m != a.pv_max:              # il vient de devenir adulte
		a.pv = a.pv_max * a.pv / m
		if a.pv_max > m * 1.5:
			monde.entites.prevenir(a.maitre, "%s est adulte !" % a.nom)
		monde.entites.synchro_animal(a)
	if a.gestation > 0.0 and h >= a.gestation:
		_mettre_bas(a, h)
	if a.ordre != "suivre" and a.repu <= h + REPAS:
		_se_nourrir(a, h)
	if a.ordre != "elevage":
		return
	var sid := monde.structures.mangeoire_proche(a.poste, RAYON)
	if sid < 0 or a.repu <= h or not a.adulte():
		return
	a.production += dt
	if a.production >= 24.0:
		a.production -= 24.0
		_produire(a, sid)
	if a.sexe == "f" and a.gestation <= 0.0:
		_accoupler(a, h)


## Pourquoi les adultes d'une espèce n'ont pas de petit, ou ce qui se prépare. Pour le panneau de l'élevage.
func naissances(betes: Array) -> Array:
	var r := []
	var h := heure()
	var especes := {}
	for a: Animal in betes:
		especes.get_or_add(a.def["espece"], []).append(a)
	for e: String in especes:
		var l: Array = especes[e]
		var nom: String = l[0].def["nom"]
		var enceinte := l.filter(func(a): return a.gestation > 0.0)
		var adultes := l.filter(func(a): return a.adulte() and a.soin == "")
		if not enceinte.is_empty():
			r.append("%s : %s attend un petit, naissance dans %d h." % [nom, enceinte[0].nom, ceili(maxf(enceinte[0].gestation - h, 0.0))])
		elif not adultes.any(func(a): return a.sexe == "m"):
			r.append("%s : il manque un mâle adulte." % nom)
		elif not adultes.any(func(a): return a.sexe == "f"):
			r.append("%s : il manque une femelle adulte." % nom)
		elif adultes.any(func(a): return a.repu <= h):
			r.append("%s : un couple, mais il a faim. Remplis la mangeoire." % nom)
		elif betes.size() >= PAR_ENCLOS:
			r.append("%s : l'élevage est plein." % nom)
		else:
			r.append("%s : un couple bien nourri, un petit s'annonce bientôt." % nom)
	return r


## Toute bête apprivoisée qui vit près d'un élevage ou d'une mangeoire s'y sert seule, même simple gardienne de la base.
func _se_nourrir(a: Animal, h: float) -> void:
	var ou := a.poste if a.ordre == "elevage" else a.global_position
	for g: Array in _garde_manger(ou):
		var mange := false
		for o: String in DB.REGIMES[a.def["regime"]]:
			while a.repu <= h + REPAS and Inventaire.retirer(g[1], o, 1) == 0:
				a.repu = maxf(a.repu, h) + REPAS
				mange = true
		if mange:
			a.attabler(g[2])
			monde.actions.conteneur_change(g[0])
			monde.entites.synchro_animal(a)
			var s = monde.entites.liste.get(int(g[0].substr(2))) if g[0].begins_with("e:") else null
			if s is Sac and Inventaire.est_vide(s.contenu):
				monde.entites.retirer(s.eid)
		if a.repu > h + REPAS:
			return


## Où manger près d'ici, le plus proche d'abord : mangeoires, et tout coffre ou sac posé dans la clôture d'un élevage.
## Chacun : clé du conteneur, cases, position.
func _garde_manger(p: Vector3) -> Array:
	var r := []
	var clos := []
	var pieces := monde.structures.pieces
	for sid: int in pieces:
		var s: Dictionary = pieces[sid]
		if s["type"] in Structures.MANGEOIRES and s["t"].origin.distance_to(p) < RAYON:
			r.append(["s:%d" % sid, s["contenu"], s["t"].origin])
			if s["type"] == "elevage":
				clos.append(s["t"].affine_inverse())
	r.sort_custom(func(x, y): return x[2].distance_squared_to(p) < y[2].distance_squared_to(p))
	if clos.is_empty():
		return r
	var dedans := func(q: Vector3) -> bool:
		return clos.any(func(t: Transform3D):
			var l := t * q
			return absf(l.x) < Structures.DEMI_ELEVAGE and absf(l.z) < Structures.DEMI_ELEVAGE and absf(l.y) < 3.0)
	for sid: int in pieces:
		if pieces[sid].has("contenu") and not pieces[sid]["type"] in Structures.MANGEOIRES and dedans.call(pieces[sid]["t"].origin):
			r.append(["s:%d" % sid, pieces[sid]["contenu"], pieces[sid]["t"].origin])
	for s: Sac in monde.entites.de_genre("sac"):
		if not s.donnees.get("joueur", false) and dedans.call(s.global_position):
			r.append(["e:%d" % s.eid, s.contenu, s.global_position])
	return r


## Range la production dans le coffre le plus proche, sinon dans la mangeoire.
func _produire(a: Animal, sid: int) -> void:
	var coffres := monde.structures.coffres_autour(a.poste, 40.0, a.maitre)
	coffres.sort_custom(func(x, y): return monde.structures.pieces[x]["t"].origin.distance_squared_to(a.poste) < monde.structures.pieces[y]["t"].origin.distance_squared_to(a.poste))
	coffres.append(sid)
	for o: String in a.def["produit"]:
		var n := randi_range(a.def["produit"][o][0], a.def["produit"][o][1])
		for c: int in coffres:
			if n <= 0:
				break
			n = Inventaire.ajouter(monde.structures.pieces[c]["contenu"], o, n)
			monde.actions.conteneur_change("s:%d" % c)
	a.gagner_xp(4.0)


func _accoupler(femelle: Animal, h: float) -> void:
	var n := 0
	var male: Animal = null
	for x: Animal in monde.entites.de_genre("animal"):
		if x.sauvage() or x.ordre != "elevage" or x.poste.distance_to(femelle.poste) > RAYON:
			continue
		n += 1 + (x.def["petits"][1] if x.gestation > 0.0 else 0)      # les petits à venir comptent
		if x.sexe == "m" and x.def["espece"] == femelle.def["espece"] and x.adulte() and not x.mort and x.repu > h:
			male = x
	if male == null or n + femelle.def["petits"][1] > PAR_ENCLOS:
		return
	femelle.gestation = h + GESTATION
	monde.entites.synchro_animal(femelle)
	monde.entites.prevenir(femelle.maitre, "%s attend des petits !" % femelle.nom)


func _mettre_bas(mere: Animal, h: float) -> void:
	mere.gestation = 0.0
	monde.entites.synchro_animal(mere)
	var types := DB.ANIMAUX.keys().filter(func(t): return DB.ANIMAUX[t]["espece"] == mere.def["espece"])
	var n := randi_range(mere.def["petits"][0], mere.def["petits"][1])
	for i in n:
		var p := mere.global_position + Vector3(randf_range(-1.2, 1.2), 0.3, randf_range(-1.2, 1.2))
		p.y = maxf(p.y, monde.gen.hauteur(p.x, p.z) + 0.2)
		monde.entites.creer("animal", {"type": types.pick_random(), "maitre": mere.maitre, "nom": DB.NOMS_ANIMAUX.pick_random(), "naissance": h, "race": mere.race if randf() < 0.5 else randi() % 8,
			"sexe": ["m", "f"].pick_random(), "niveau": maxi(mere.niveau / 2, 1), "ordre": "elevage" if mere.ordre == "elevage" else "base", "poste": mere.poste, "repu": h + REPAS}, p, randf() * TAU)
	monde.entites.prevenir(mere.maitre, "%s a eu %s !" % [mere.nom, "un petit" if n == 1 else "%d petits" % n])
	var j := monde.entites.joueur_par_id(mere.maitre)
	if j:
		monde.actions.evenement(j, "naissance", "", 1)
		monde.actions.gagner(j, "dressage", 15.0)


# ============================================================ Un seul compagnon, les autres à la base

## Il accompagne son maître. Celui qui le faisait jusque-là, renvoyé à la base, est rendu.
func prendre_avec(a: Animal) -> Animal:
	var ancien: Animal = null
	for x: Animal in monde.entites.de_genre("animal"):
		if x != a and x.compagnon and x.maitre == a.maitre:
			x.compagnon = false
			if x.soin == "":
				envoyer_a_la_base(x)
				ancien = x
			monde.entites.synchro_animal(x)
	a.compagnon = true
	a.ordre = "suivre"
	return ancien


func envoyer_a_la_base(a: Animal) -> void:
	a.compagnon = false
	a.ordre = "base"
	var p := base_de(a.maitre, a.global_position)
	a.poste = p if p != Vector3.INF else a.global_position


func a_une_base(a: Animal) -> bool:
	return monde.fiches.get(a.maitre, {}).has("base") or monde.structures.proche(a.poste, 40.0) or monde.recrues.ville_de(a.maitre) != null


## Un endroit dégagé de la base de ce joueur : celle qu'il a choisie, sinon là où il a le plus construit,
## sinon sa ville. INF s'il n'a rien de tout ça.
func base_de(ident: String, de: Vector3) -> Vector3:
	var f: Dictionary = monde.fiches.get(ident, {})
	if f.has("base"):
		return f["base"]
	var centre := Vector3.INF
	var note := 0.0
	var tout := monde.structures.pieces.values()
	for s: Dictionary in tout:
		if not s["type"] in ["coffre", "lit", "etabli", "couture", "four", "feu", "mangeoire", "elevage"]:
			continue
		var p: Vector3 = s["t"].origin
		var n := 0
		for x: Dictionary in tout:
			n += int(x["t"].origin.distance_squared_to(p) < 400.0)
		var v := n / (1.0 + p.distance_to(de) / 400.0)
		if v > note:
			note = v
			centre = p
	if centre != Vector3.INF:
		return _dehors(centre)
	var v := monde.recrues.ville_de(ident, de)
	return v.devant_infirmerie() if v else Vector3.INF


## Près de ce point, mais à ciel ouvert.
func _dehors(c: Vector3) -> Vector3:
	var espace := monde.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = SphereShape3D.new()
	q.shape.radius = 0.9
	q.collision_mask = 1 | 2
	for r: float in [4.0, 6.0, 8.0, 11.0]:
		for k in 12:
			var p := c + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12) * r
			p.y = monde.gen.hauteur(p.x, p.z)
			q.transform = Transform3D(Basis(), p + Vector3.UP * 1.25)
			if p.y > 0.3 and absf(p.y - c.y) < 3.0 and espace.intersect_shape(q, 1).is_empty() and espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.UP * 12.0, 2)).is_empty():
				return p
	return c + Vector3(2.0, 0.3, 2.0)


## Ceux qui vivent à la base la rejoignent, à pied tant qu'on les voit. Si elle a disparu, ils vont à la nouvelle.
func _rapatrier(a: Animal) -> void:
	if a.ordre == "base" and not monde.fiches.get(a.maitre, {}).has("base") and not monde.structures.proche(a.poste, 40.0):
		var p := base_de(a.maitre, a.global_position)
		if p != Vector3.INF and p.distance_to(a.poste) > 5.0:
			a.poste = p
	if not a.ordre in ["base", "travailler", "elevage"] or a.global_position.distance_to(a.poste) < (60.0 if a.ordre == "travailler" else 25.0):
		return
	for j in monde.entites.joueurs():
		if j.global_position.distance_to(a.global_position) < 45.0:
			return
	a.velocity = Vector3.ZERO
	a.placer(Vector3(a.poste.x, maxf(a.poste.y, monde.gen.hauteur(a.poste.x, a.poste.z)) + 0.3, a.poste.z) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))


## « Ma base est ici » : les animaux qui la gardent y viennent.
@rpc("any_peer", "call_local", "reliable")
func fixer_base() -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	if j == null or j.mort or j.en_cage or j.vehicule:
		return
	j.fiche["base"] = j.global_position
	for a: Animal in monde.entites.de_genre("animal"):
		if a.maitre == j.ident and a.ordre == "base":
			a.poste = j.global_position
	monde.actions.prevenir(j, "Ta base est ici. Les animaux qui ne t'accompagnent pas y vivront.")


## Parties d'avant : plusieurs animaux suivaient. Le plus fort reste, les autres rejoignent la base.
func normaliser() -> void:
	var meneurs := {}
	var suiveurs := monde.entites.de_genre("animal").filter(func(a): return not a.sauvage() and (a.compagnon or a.ordre == "suivre"))
	suiveurs.sort_custom(func(a, b): return a.compagnon if a.compagnon != b.compagnon else a.niveau > b.niveau)
	for a: Animal in suiveurs:
		if not meneurs.has(a.maitre):
			meneurs[a.maitre] = true
			a.compagnon = true
		else:
			a.compagnon = false
			if a.ordre == "suivre":
				a.ordre = "base"
				a.poste = a.global_position      # au premier battement, _rapatrier trouve la base


# ============================================================ Inconscient, porté, soigné

func tomber(a: Animal) -> void:
	a.soin = "inconscient"
	a.debut_soin = heure()
	a.echeance = a.debut_soin + SURVIE
	a.averti = false
	a.sac = {}
	monde.entites._mourir.rpc(a.eid)
	monde.entites.synchro_animal(a)
	monde.entites.prevenir(a.maitre, "%s est inconscient ! Ramasse-le ({interagir}) et couche-le dans un lit, ou porte-le à l'infirmerie d'une ville ou à Nour, au village." % a.nom)


func _perdre(a: Animal) -> void:
	monde.entites.prevenir(a.maitre, "%s n'a pas survécu à ses blessures." % a.nom)
	monde.entites.retirer(a.eid)


func _guerir(a: Animal) -> void:
	a.soin = ""
	a.pv = a.pv_max
	a.ordre = "rester"
	a.poste = a.global_position
	a.repu = maxf(a.repu, heure() + REPAS)
	monde.entites.relever(a)
	monde.entites.synchro_animal(a)
	monde.entites.prevenir(a.maitre, "%s est guéri ! Il t'attend là où tu l'as fait soigner." % a.nom)


func porter(j: Joueur, a: Animal) -> void:
	if a.soin != "inconscient" or a.porteur != 0 or j.porte != 0 or j.mort or j.en_cage:
		return
	monde.entites.montrer_action(j, "ramasser")
	_porter.rpc(a.eid, j.eid)
	monde.actions.prevenir(j, "Tu portes %s. Tu marches moins vite et tu ne peux pas te battre." % a.nom)


@rpc("authority", "call_local", "reliable")
func _porter(id: int, eid_joueur: int) -> void:
	if monde.entites.liste.has(id) and monde.entites.liste.has(eid_joueur):
		var a: Entite = monde.entites.liste[id]
		a.porteur = eid_joueur
		a.process_physics_priority = 1       # se place après le déplacement du porteur
		a.set_physics_process(true)
		monde.entites.liste[eid_joueur].porte = id


## Pose l'animal ou le captif devant le joueur, ou à l'endroit donné.
func poser(j: Joueur, p := Vector3.INF, rot := 0.0) -> void:
	var a = monde.entites.liste.get(j.porte)
	if not (a is Animal or a is Survivant or a is Zombie):
		j.porte = 0
		return
	if p == Vector3.INF:
		p = j.global_position + j.avant() * 0.9 + Vector3.UP * 0.2
		if j.test_move(j.global_transform, j.avant() * 0.9):
			p = j.global_position + Vector3.UP * 0.2       # contre un mur : à ses pieds
		p.y = maxf(p.y, monde.gen.hauteur(p.x, p.z) + 0.1)
		rot = j.rotation.y + PI / 2
	_poser.rpc(a.eid, p, rot)
	if a is Survivant:
		monde.recrues.depose(j, a)


@rpc("authority", "call_local", "reliable")
func _poser(id: int, p: Vector3, rot: float) -> void:
	if not monde.entites.liste.has(id):
		return
	var a: Entite = monde.entites.liste[id]
	var j = monde.entites.liste.get(a.porteur)
	if j is Joueur:
		j.porte = 0
	a.porteur = 0
	a.process_physics_priority = 0
	a.rotation = Vector3.ZERO
	a.velocity = Vector3.ZERO
	a.placer(p, rot)
	a.maj_etiquette()


func soigneur_proche(p: Vector3) -> String:
	for id: String in soigneurs:
		if soigneurs[id]["pos"].distance_to(p) < PORTEE_SOIN:
			return id
	return ""


## Remet sur pattes un animal inconscient. Il reprend sa place auprès de son maître si personne ne l'a prise.
func _debout(a: Animal, vie: float) -> void:
	a.soin = ""
	a.pv = vie
	a.poste = a.global_position
	var autre := monde.entites.compagnon(a.maitre)
	if a.adulte() and (autre == null or autre == a):
		prendre_avec(a)
	else:
		a.ordre = "rester"
	monde.entites.relever(a)
	monde.entites.synchro_animal(a)


# --- Dans un lit ---

## Le lit libre tout proche où coucher un animal, ou -1.
func lit_libre(p: Vector3) -> int:
	var sid := monde.structures.plus_proche(p, 2.8, "lit")
	if sid < 0:
		return -1
	var ou: Vector3 = monde.structures.pieces[sid]["t"].origin
	var pris := monde.entites.de_genre("animal").any(func(a): return a.soin == "alite" and a.porteur == 0 and a.global_position.distance_to(ou) < 1.3)
	return -1 if pris else sid


func coucher(j: Joueur) -> void:
	var a = monde.entites.liste.get(j.porte)
	var sid := lit_libre(j.global_position)
	if sid < 0 or not a is Animal:
		return
	var t: Transform3D = monde.structures.pieces[sid]["t"]
	# Couché sur le flanc, son corps n'est plus au-dessus de ses pattes : on le ramène au milieu du matelas
	var ecart: Vector3 = (a._milieu() * Vector3(1, 0, 1)).limit_length(0.55)
	poser(j, t * (Vector3(0, 0.65, 0) - ecart), t.basis.get_euler().y)
	a.soin = "alite"
	a.debut_soin = heure()
	a.echeance = a.debut_soin + REVEIL_LIT
	monde.entites.montrer_action(j, "utiliser")
	monde.entites.synchro_animal(a)
	monde.actions.prevenir(j, "%s est couché. Il se réveillera dans une minute, encore très faible." % a.nom)
	monde.actions.gagner(j, "dressage", 3.0)


# --- À l'infirmerie ---

## Ses bêtes à soigner : celle qu'il porte, et celles qui sont blessées tout près.
func _betes_a_soigner(j: Joueur) -> Array:
	return monde.entites.de_genre("animal").filter(func(a): return a.maitre == j.ident and (a.soin != "" or a.pv < a.pv_max - 1.0) and (a.eid == j.porte or (a.porteur == 0 and a.global_position.distance_to(j.global_position) < AVEC_SOI)))


func _mal_en_point(j: Joueur) -> bool:
	return j.fiche["pv"] < j.fiche["pv_max"] - 1.0 or j.fiche["infection"] > 5.0


## Vrai s'il y a quelqu'un à soigner, le joueur ou une de ses bêtes. Connu aussi du joueur, pour l'invite à l'écran.
func a_soigner(j: Joueur) -> bool:
	return _mal_en_point(j) or not _betes_a_soigner(j).is_empty()


## L'infirmerie où se tient ce joueur, dedans ou devant la porte, ou "".
func infirmerie_ici(p: Vector3) -> String:
	var v := monde.ville_en(p)
	if v and soigneurs.has(v.plan.id):
		var i := v.batiment_a(p)
		if (i >= 0 and v.plan.terrains[i]["type"] == "infirmerie" and v.etats[i][0] == "habitee") or soigneurs[v.plan.id]["pos"].distance_to(p) < PORTEE_SOIN:
			return v.plan.id
	return ""


## On propose de tout soigner. qui : celui à qui on parle ; refuser, c'est lui parler d'autre chose. Faux si ce n'est pas la peine.
func proposer(j: Joueur, id: String, qui: Entite = null) -> bool:
	if not soigneurs.has(id) or not a_soigner(j) or (monde.villes.has(id) and monde.villes[id].ennemi_public(j)):
		return false
	var betes := _betes_a_soigner(j)
	var noms := " et ".join(betes.slice(0, 2).map(func(a): return a.nom)) if betes.size() < 3 else "tes %d bêtes" % betes.size()
	var texte := "Tu es dans un sale état. Allonge-toi, je m'occupe de toi."
	var oui := "Soigne-moi"
	if _mal_en_point(j) and not betes.is_empty():
		texte = "Vous êtes dans un sale état. Allonge-toi, je m'occupe de toi et de %s." % noms
		oui = "Soigne-nous"
	elif not betes.is_empty():
		texte = "Je m'occupe de %s. Reste à côté, ça rassure." % noms
		oui = "Merci, vas-y"
	monde.annexes._attente[j.ident] = {"genre": "infirmerie", "id": id, "eid": qui.eid if qui else -1, "pos": j.global_position}
	monde.actions.montrer_dialogue(j, qui.nom if qui else soigneurs[id]["nom"].left(1).to_upper() + soigneurs[id]["nom"].substr(1), [texte], [oui, "Parlons d'autre chose" if qui else "Pas maintenant"])
	return true


func repondre(j: Joueur, att: Dictionary, i: int) -> void:
	if i == 0:
		if j.global_position.distance_to(att["pos"]) < 8.0:
			_soigner_tous(j, att["id"])
		return
	var e = monde.entites.liste.get(att["eid"])
	if e is Citoyen and not e.mort:
		if e.ville.societe.proprietaire == j.ident:
			monde.actions.aborder_habitant(e.eid)
		else:
			e.ville.parler(j, e)
	elif e is Pnj:
		monde.actions._parler(j, e)


## L'écran devient noir, et tout le monde se retrouve guéri devant l'infirmerie.
func _soigner_tous(j: Joueur, id: String) -> void:
	j.repit = maxf(j.repit, monde.temps_jeu + 10.0)
	if j.local:
		_ecran_soin()
	elif j.pair in multiplayer.get_peers():
		_ecran_soin.rpc_id(j.pair)
	await get_tree().create_timer(1.2).timeout
	if not is_instance_valid(j) or not j.is_inside_tree() or j.mort or j.en_cage or j.vehicule:
		return
	var betes := _betes_a_soigner(j)
	var la: Vector3 = monde.villes[id].devant_infirmerie() if monde.villes.has(id) else _place_libre(soigneurs[id]["pos"])
	monde.actions.teleporter(j, la)
	for a: Animal in betes:
		if a.soin == "" and not (a.compagnon and a.ordre == "suivre"):      # simplement blessé, il reste à son poste
			a.pv = a.pv_max
			monde.entites.synchro_animal(a)
			continue
		var p := _place_libre(la)
		if a.eid == j.porte:
			poser(j, p, j.rotation.y)
		else:
			_poser.rpc(a.eid, p, j.rotation.y)
		if a.soin != "":
			_debout(a, a.pv_max)
		else:
			a.pv = a.pv_max
			monde.entites.synchro_animal(a)
	j.fiche["pv"] = j.fiche["pv_max"]
	j.pv = j.fiche["pv"]
	j.fiche["infection"] = 0.0
	monde.actions.salir(j)
	monde.actions.prevenir(j, "Te voilà sur pied." if betes.is_empty() else "Tout le monde est sur pied.")


@rpc("authority", "call_remote", "reliable")
func _ecran_soin() -> void:
	monde.interface.ecran_soin("On panse tes blessures...")


## Un coin dégagé près du soigneur, sans autre blessé dessus.
func _place_libre(c: Vector3) -> Vector3:
	var espace := monde.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var f := SphereShape3D.new()
	f.radius = 0.95
	q.shape = f
	q.collision_mask = 1 | 2
	for r: float in [2.2, 3.0, 4.0, 5.5]:
		for k in 12:
			var p := c + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12) * r
			p.y = monde.gen.hauteur(p.x, p.z)
			# Au-dessus du sol, pour ne sentir que les murs et les objets
			q.transform = Transform3D(Basis(), p + Vector3.UP * 1.25)
			if not espace.intersect_shape(q, 1).is_empty() or absf(p.y - c.y) > 1.0:
				continue
			if monde.entites.de_genre("animal").any(func(x): return x.soin != "" and x.porteur == 0 and x.global_position.distance_to(p) < 2.2):
				continue
			if monde.entites.de_genre("pnj").any(func(x): return x.global_position.distance_to(p) < 1.6):
				continue
			return p + Vector3.UP * 0.1
	return c + Vector3(randf_range(-1, 1), 0.1, 1.5)


# ============================================================ Soins et repas donnés à la main

## Ce que cet objet peut faire pour cet animal : "Soigner", "Nourrir" ou "".
func usage(a: Animal, objet: String) -> String:
	if a.mort:
		return ""
	if objet == "bandage":
		return "Soigner" if a.pv < a.pv_max - 1.0 else ""
	if objet in DB.REGIMES[a.def["regime"]] and a.repu < heure() + REPU_MAX - REPAS:
		return "Nourrir"
	return ""


## Un bandage rend la moitié de la vie.
func panser(a: Animal) -> void:
	a.pv = minf(a.pv + a.pv_max * 0.5, a.pv_max)
	monde.entites.synchro_animal(a)


func donner(j: Joueur, a: Animal, objet: String) -> void:
	var quoi := usage(a, objet)
	if quoi == "" or a.maitre != j.ident or a.global_position.distance_to(j.global_position) > 7.0 or Inventaire.compter(j.fiche["inv"], objet) <= 0:
		return
	Inventaire.retirer(j.fiche["inv"], objet, 1)
	if quoi == "Soigner":
		panser(a)
	else:
		a.repu = minf(maxf(a.repu, heure()) + REPAS, heure() + REPU_MAX)
	monde.entites.montrer_action(j, "utiliser")
	monde.entites.synchro_animal(a)
	monde.effets.chiffre.rpc(a.global_position + Vector3.UP * 1.4, "+", Color(0.5, 1.0, 0.55))
	monde.actions.prevenir(j, "%s : %d / %d points de vie." % [a.nom, roundi(a.pv), roundi(a.pv_max)] if quoi == "Soigner" else "%s a bien mangé : sa vie remonte plus vite." % a.nom)
	monde.actions.gagner(j, "dressage", 1.0)
	monde.actions.maj_main(j)
	monde.actions.salir(j)


@rpc("any_peer", "call_local", "reliable")
func demander_soin(eid: int, objet: String) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	var a = monde.entites.liste.get(eid)
	if j and not j.mort and a is Animal:
		donner(j, a, objet)


@rpc("any_peer", "call_local", "reliable")
func renommer(eid: int, nom: String) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	var a = monde.entites.liste.get(eid)
	nom = nom.strip_edges().replace("\n", " ").left(16)
	if j and a is Animal and a.maitre == j.ident and nom != "":
		a.nom = nom
		monde.entites.synchro_animal(a)
