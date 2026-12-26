class_name Animal
extends Entite
## Animal sauvage, ou apprivoisé : il suit, garde, combat, travaille à la base ou vit dans un enclos.
## À zéro vie, un animal apprivoisé tombe inconscient : on le porte jusqu'à un soigneur (voir Elevage).

## Vitesses au sol (m/s) auxquelles la marche et le galop de chaque modèle sont animés
const FOULEES := {"loup": [1.3, 3.2], "cerf": [1.6, 5.0], "biche": [1.6, 4.8], "chien": [1.3, 3.2]}
const JEUNE := 0.45           # taille à la naissance

var def := {}
var type := ""
var maitre := ""           # identifiant du joueur propriétaire ("" = sauvage)
var ordre := "suivre"      # suivre, rester, travailler, elevage
var poste := Vector3.ZERO
var niveau := 1
var xp := 0.0
var capture := 0.0         # progression de l'apprivoisement (0 à 1)
var dompteur: Joueur
var sac := {}              # récolte transportée
# Toutes les dates sont en heures de jeu depuis le début du monde (Elevage.heure)
var sexe := "m"
var race := 0              # rang dans les modèles de l'espèce
var naissance := -1000.0
var gestation := 0.0       # date de la mise bas, 0 = aucune
var repu := 0.0            # nourri jusqu'à cette date
var soin := ""             # "", inconscient, convalescence
var debut_soin := 0.0
var echeance := 0.0        # mort définitive ou guérison
var porteur := 0           # eid du joueur qui le porte
var production := 0.0      # heures passées nourri à l'enclos depuis la dernière production
var averti := false
var _cible: Entite
var _but := Vector3.INF
var _t := 0.0
var _penser := 0.0
var _attaque := 0.0
var _peur := 0.0
var _canal := 0.0
var _tache := -1
var _temps_tache := 0.0
var _etiquette: Label3D
var _echelle := Vector3.ONE
var _t_taille := 0.0
var _calme := 0.0          # secondes depuis le dernier coup reçu ou donné
var _alerte := 0.0
var _pv_envoye := 0.0
var _litiere: MeshInstance3D


func initialiser() -> void:
	type = donnees["type"]
	def = DB.ANIMAUX[type]
	nom = donnees.get("nom", def["nom"])
	niveau = donnees.get("niveau", 1)
	xp = donnees.get("xp", 0.0)
	maitre = donnees.get("maitre", "")
	ordre = donnees.get("ordre", "suivre")
	poste = donnees.get("poste", position)
	sexe = def.get("sexe", donnees.get("sexe", "m" if eid % 2 else "f"))
	var modeles: Array = def.get("modeles", [def.get("modele", "")])
	race = donnees.get("race", eid / 2) % modeles.size()
	naissance = donnees.get("naissance", naissance)
	gestation = donnees.get("gestation", 0.0)
	repu = donnees.get("repu", 0.0)
	soin = donnees.get("soin", "")
	debut_soin = donnees.get("debut_soin", 0.0)
	echeance = donnees.get("echeance", 0.0)
	porteur = donnees.get("porteur", 0)
	production = donnees.get("production", 0.0)
	_calculer_pv()
	pv = donnees.get("pv", pv_max)
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	var att := "Attack" if type in ["loup", "chien"] else "Attack_Headbutt"
	clips = {"repos": "Idle", "marche": "Walk", "course": "Gallop", "mort": "Death", "mange": "Eating", "attaque": att, "touche": "Idle_HitReact_Left"}
	charger_modele(modeles[race], def["longueurs"][race] if def.has("longueurs") else def["longueur"], Vector3.AXIS_Z)
	_echelle = modele.scale
	capsule(0.4, 1.1)
	pas_cales = true
	foulees = FOULEES[type]
	_etiquette = Label3D.new()
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.position.y = 1.9 if type != "cerf" else 2.7
	_etiquette.font_size = 40
	_etiquette.outline_size = 12
	_etiquette.pixel_size = 0.005
	_etiquette.visibility_range_end = 25.0
	add_child(_etiquette)
	menager(2.0, 2.4)
	_grandir()
	maj_etiquette()
	if soin != "":             # sauvegarde ou nouvel arrivant : déjà à terre
		mort = true
		etat = "mort"
		collision_layer = 0
		if anim and anim.has_animation(clips["mort"]):
			_clip = clips["mort"]
			anim.play(_clip)
			anim.seek(anim.get_animation(_clip).length, true)


func _calculer_pv() -> void:
	pv_max = def["pv"] * (1.0 + 0.12 * (niveau - 1)) * (1.0 if adulte() else 0.5)


func adulte() -> bool:
	return monde.elevage.heure() - naissance >= Elevage.CROISSANCE


## Les petits grandissent à vue d'oeil pendant leurs deux premiers jours.
func _grandir() -> void:
	var c := lerpf(JEUNE, 1.0, clampf((monde.elevage.heure() - naissance) / Elevage.CROISSANCE, 0.0, 1.0))
	modele.scale = _echelle * c
	taille = 1.8 * c


func maj_etiquette() -> void:
	_etiquette.visible = maitre != ""
	_etiquette.text = "%s  niv. %d" % [nom, niveau]
	_etiquette.modulate = Color(0.65, 1.0, 0.7)
	if soin == "inconscient":
		_etiquette.text = "%s\ninconscient" % nom
		_etiquette.modulate = Color(1.0, 0.5, 0.4)
	elif soin == "convalescence":
		_etiquette.text = "%s\nse remet" % nom
		_etiquette.modulate = Color(0.7, 0.9, 1.0)
	var couche := soin == "convalescence"
	if couche and _litiere == null:
		_litiere = MeshInstance3D.new()
		_litiere.mesh = Pieces.obtenir("#litiere")["maille"]
		add_child(_litiere)
		_litiere.position = _milieu() * Vector3(1, 0, 1)
	elif not couche and _litiere:
		_litiere.queue_free()
		_litiere = null


## Ce que tout le monde doit savoir de l'animal.
func infos() -> Dictionary:
	return {"nom": nom, "niveau": niveau, "maitre": maitre, "ordre": ordre, "pv": pv, "pv_max": pv_max, "gestation": gestation, "repu": repu,
		"soin": soin, "debut_soin": debut_soin, "echeance": echeance}


func recevoir_infos(d: Dictionary) -> void:
	for k: String in d:
		set(k, d[k])
	maj_etiquette()


## Milieu du corps vu de l'animal : couché, il n'est plus au-dessus de ses pattes.
func _milieu() -> Vector3:
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	if sq == null or not mort:
		return Vector3.ZERO
	var c := Vector3.ZERO
	for os: String in ["Neck1", "Back"]:
		c += sq.get_bone_global_pose(sq.find_bone(os)).origin / 2.0
	return global_transform.affine_inverse() * (sq.global_transform * c)


## Porté sur les épaules de quelqu'un, en travers.
func _sur_les_epaules() -> void:
	var j = monde.entites.liste.get(porteur)
	if not j is Joueur:
		return
	j.porte = eid
	var assise := EPAULES
	assise.origin.y -= j.posture.bas * 0.4 if j.posture else 0.0
	animer(get_physics_process_delta_time())
	var m := _milieu()
	global_transform = j.global_transform * assise * Transform3D(Basis(), -m)
	_etiquette.visible = false
	if modele and j.vehicule:
		modele.visible = false


const EPAULES := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.58, -0.12))


func sauvage() -> bool:
	return maitre == ""


func canaliser(j: Joueur) -> void:
	dompteur = j
	_canal = 0.5


func _physics_process(delta: float) -> void:
	_t_taille -= delta
	if _t_taille <= 0.0:
		_t_taille = 3.0
		_grandir()
	if porteur != 0:
		_sur_les_epaules()
		return
	animer(delta)
	if not simule():
		suivre_reseau(delta)
		return
	_attaque -= delta
	if mort:
		# Le corps glisse sous le dernier coup, ou retombe si on vient de le poser
		if recul.length() > 0.2 or not is_on_floor():
			avancer(global_position, 0.0, delta)
		return
	if etourdi(delta):
		return
	_calme += delta
	_alerte -= delta
	if not sauvage():
		_cicatriser(delta)
	_penser -= delta
	if _penser <= 0.0:
		_penser = 0.3
		if sauvage():
			_reflechir_sauvage()
		else:
			_reflechir_dompte()
	if _maj_capture(delta):
		return
	if _cible and is_instance_valid(_cible) and not _cible.mort:
		_combattre(delta)
	elif not sauvage() and ordre == "travailler":
		_travailler(delta)
	elif not sauvage() and ordre == "suivre":
		_suivre(delta)
	elif not sauvage() and ordre == "elevage":
		_paitre(delta)
	else:
		_errer(delta)


## Renvoie vrai si l'animal est figé par l'apprivoisement.
func _maj_capture(delta: float) -> bool:
	if _canal > 0.0 and is_instance_valid(dompteur) and sauvage():
		_canal -= delta
		var niv: int = dompteur.fiche["niv"].get("dressage", 0)
		var blessure := 1.0 - pv / pv_max
		var rythme: float = def["difficulte"] * 0.5 + blessure * 0.9 + niv * 0.025
		capture += delta * rythme / 4.0
		if capture >= 1.0:
			monde.entites.apprivoiser(self, dompteur)
			return true
		if def["caractere"] != "agressif":
			etat = "repos"
			tourner_vers(dompteur.global_position - global_position, delta, 4.0)
			avancer(global_position, 0.0, delta)
			return true
		_cible = dompteur
	else:
		capture = maxf(capture - delta * 0.15, 0.0)
	return false


func _reflechir_sauvage() -> void:
	_peur -= 0.3
	if _cible and (not is_instance_valid(_cible) or _cible.mort or (_cible is Joueur and _cible.en_cage) or global_position.distance_to(_cible.global_position) > 32.0):
		_cible = null
	if _cible:
		return
	for j: Joueur in monde.entites.joueurs():
		if j.mort or j.en_cage:
			continue
		var d := global_position.distance_to(j.global_position)
		if d < def["vue"] * j.visibilite():
			if def["caractere"] == "agressif":
				_cible = j
			elif def["caractere"] == "familier":
				_approcher(j, d)
			else:
				_fuir(j.global_position)
			return


func _fuir(de: Vector3) -> void:
	_peur = 5.0
	var dir := (global_position - de)
	dir.y = 0
	_but = global_position + dir.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 30.0
	if monde.gen.hauteur(_but.x, _but.z) < 1.0:
		_but = global_position + dir.normalized().rotated(Vector3.UP, 1.8) * 30.0


## Un chien errant vient voir les gens, à distance prudente.
func _approcher(j: Joueur, d: float) -> void:
	if _peur > 0.0:
		return
	var dir := (global_position - j.global_position) * Vector3(1, 0, 1)
	if d > 4.5:
		_but = j.global_position + dir.normalized() * 3.2
	else:
		_but = Vector3.INF
		_t = 2.0
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 0.5)


## Hors du combat, les blessures se referment lentement ; plus vite le ventre plein.
func _cicatriser(delta: float) -> void:
	if pv >= pv_max or _calme < 10.0:
		return
	pv = minf(pv + pv_max * delta / (400.0 if repu > monde.elevage.heure() else 1200.0), pv_max)
	if pv >= pv_max or pv - _pv_envoye > pv_max * 0.04 or pv < _pv_envoye:
		_pv_envoye = pv
		monde.entites.synchro_pv(self)


## Trop blessé, il décroche et reste derrière son maître.
func affaibli() -> bool:
	return not sauvage() and (pv < pv_max * 0.25 or not adulte())


func _reflechir_dompte() -> void:
	if type == "chien" and _alerte <= 0.0:
		_flairer()
	if affaibli():
		_cible = null
		return
	if _cible and (not is_instance_valid(_cible) or _cible.mort or (_cible is Animal and not _cible.sauvage())):
		_cible = null
	if _cible and global_position.distance_to(_cible.global_position) > 30.0:
		_cible = null
	if _cible == null:
		# Défend ce qui l'entoure
		for z: Entite in monde.entites.de_genre("zombie"):
			if not z.mort and global_position.distance_to(z.global_position) < 9.0:
				_cible = z
				return


## Le chien prévient quand des zombies approchent.
func _flairer() -> void:
	_alerte = 1.0
	for z: Entite in monde.entites.de_genre("zombie"):
		if not z.mort and global_position.distance_to(z.global_position) < 30.0:
			_alerte = 60.0
			if monde.elevage.peut_grogner(maitre):       # une seule alerte pour toute la meute
				monde.entites.crier(self, "chien_alerte")
				monde.entites.prevenir(maitre, "%s grogne : quelque chose approche." % nom)
			return


func aider(e: Entite) -> void:
	if ordre in ["suivre", "rester"] and not mort and e != self and not affaibli():
		_cible = e


func _combattre(delta: float) -> void:
	var d := global_position.distance_to(_cible.global_position)
	if d < 1.9:
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_cible.global_position - global_position, delta, 10.0)
		if _attaque <= 0.0:
			_attaque = def["cadence"]
			monde.entites.montrer_action(self, "attaque")
			recul = avant() * 3.0          # il se jette en avant
			_mordre(_cible)
	else:
		etat = "course"
		avancer(_cible.global_position, def["course"], delta)


## La morsure porte un instant après le début du bond, si la proie est toujours là.
func _mordre(proie: Entite) -> void:
	_calme = 0.0
	await get_tree().create_timer(0.22).timeout
	if not is_instance_valid(self) or not is_inside_tree() or mort or not is_instance_valid(proie) or proie.mort or global_position.distance_to(proie.global_position) > 2.8:
		return
	var degats: float = def["degats"] * (1.0 + 0.12 * (niveau - 1))
	proie.blesser(degats, self, {})
	if not sauvage():
		gagner_xp(degats * 0.25)


## Dans l'enclos : il flâne et mange autour de la mangeoire.
func _paitre(delta: float) -> void:
	if _but != Vector3.INF:
		etat = "marche"
		avancer(_but, def["vitesse"] * 0.8, delta)
		if Vector2(global_position.x - _but.x, global_position.z - _but.z).length() < 1.0 or bloque > 1.5:
			_but = Vector3.INF
			_t = randf_range(4.0, 12.0)
		return
	_t -= delta
	etat = "mange" if _t > 1.0 and (def["regime"] == "plantes" or global_position.distance_to(poste) < 2.5) else "repos"
	avancer(global_position, 0.0, delta)
	if _t <= 0.0 or global_position.distance_to(poste) > 9.0:
		_but = poste + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(1.6, 5.0)


func _suivre(delta: float) -> void:
	var j := monde.entites.joueur_par_id(maitre)
	if j == null:
		_errer(delta)
		return
	var d := global_position.distance_to(j.global_position)
	if d > 60.0 and not j.en_cage:
		global_position = j.global_position + Vector3(2, 0.5, 2)
	if d > 9.0:
		etat = "course"
		avancer(j.global_position, def["course"], delta)
	elif d > 3.5:
		etat = "marche"
		avancer(j.global_position, def["vitesse"] * 1.4, delta)
	else:
		etat = "repos"
		avancer(global_position, 0.0, delta)


func _errer(delta: float) -> void:
	if not sauvage() and ordre == "rester":
		if global_position.distance_to(poste) > 3.0:
			etat = "marche"
			avancer(poste, def["vitesse"], delta)
		else:
			etat = "repos"
			avancer(global_position, 0.0, delta)
		return
	if _but != Vector3.INF:
		var fuite := _peur > 0.0
		etat = "course" if fuite else "marche"
		avancer(_but, def["course"] if fuite else def["vitesse"], delta)
		if Vector2(global_position.x - _but.x, global_position.z - _but.z).length() < 1.5 or bloque > 1.5:
			_but = Vector3.INF
			_t = randf_range(3.0, 9.0)
	else:
		_t -= delta
		etat = "mange" if def["regime"] == "plantes" and _t > 1.0 else "repos"
		avancer(global_position, 0.0, delta)
		if _t <= 0.0:
			var centre: Vector3 = donnees.get("zone", global_position)
			var p := centre + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))
			if monde.gen.hauteur(p.x, p.z) > 1.0:
				_but = p


## Récolte autour de son poste, puis vide son sac dans le coffre le plus proche.
func _travailler(delta: float) -> void:
	var total := 0
	for n in sac.values():
		total += n
	if total >= 10 or (_tache < 0 and total > 0):
		var sid := -1
		for s: int in monde.structures.coffres_autour(poste, 40.0):
			if sid < 0 or monde.structures.pieces[s]["t"].origin.distance_to(global_position) < monde.structures.pieces[sid]["t"].origin.distance_to(global_position):
				sid = s
		if sid < 0:
			_attendre_poste(delta)
			return
		var p: Vector3 = monde.structures.pieces[sid]["t"].origin
		if global_position.distance_to(p) > 2.6 and bloque < 4.0:
			etat = "marche"
			avancer(p, def["vitesse"] * 1.6, delta)
		else:
			for o: String in sac.keys():
				sac[o] = Inventaire.ajouter(monde.structures.pieces[sid]["contenu"], o, sac[o])
				if sac[o] <= 0:
					sac.erase(o)
			bloque = 0.0
			monde.actions.conteneur_change("s:%d" % sid)
			gagner_xp(4.0)
		return
	if _tache < 0 or monde.nature.vides.has(_tache):
		_tache = -1
		_t -= delta
		if _t <= 0.0:
			_t = 2.0
			var dmin := INF
			for i in monde.nature.autour(poste, 45.0, def["travail"]):
				var d := global_position.distance_to(monde.gen.nat_pos[i])
				if d < dmin:
					dmin = d
					_tache = i
			_temps_tache = 0.0
		if _tache < 0:
			_attendre_poste(delta)
		return
	var q := monde.gen.nat_pos[_tache]
	if global_position.distance_to(q) > 1.8 and bloque < 3.0:
		etat = "marche"
		avancer(q, def["vitesse"] * 1.6, delta)
	else:
		etat = "mange"
		avancer(global_position, 0.0, delta)
		_temps_tache += delta
		if _temps_tache > maxf(4.0 - niveau * 0.15, 1.5):
			var butin := monde.nature.recolter(_tache)
			for o: String in butin:
				sac[o] = sac.get(o, 0) + butin[o]
			_tache = -1
			_t = 0.0
			bloque = 0.0


func _attendre_poste(delta: float) -> void:
	if global_position.distance_to(poste) > 4.0:
		etat = "marche"
		avancer(poste, def["vitesse"], delta)
	else:
		etat = "repos"
		avancer(global_position, 0.0, delta)


func gagner_xp(n: float) -> void:
	xp += n
	var besoin := 25.0 * pow(niveau, 1.3)
	if xp >= besoin:
		xp -= besoin
		niveau += 1
		_calculer_pv()
		pv = pv_max
		monde.entites.synchro_animal(self)


func blesser(degats: float, source: Entite, _infos := {}) -> void:
	if mort:
		return
	pv = maxf(pv - degats, 0.0)
	_calme = 0.0
	monde.entites.montrer_coup(self, degats, source)
	if source:
		if sauvage() and def["caractere"] != "agressif":
			if _canal <= 0.0:
				_fuir(source.global_position)
		elif not (source is Joueur and not sauvage()) and not affaibli():
			_cible = source
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		_cible = null
		if sauvage():
			monde.entites.mort_animal(self, source)
		else:
			monde.elevage.tomber(self)
	elif not sauvage() and pv < pv_max * 0.25 and pv + degats >= pv_max * 0.25:
		monde.entites.prevenir(maitre, "%s est gravement blessé et se replie. Soigne-le avec un bandage." % nom)


## Pour la sauvegarde et les nouveaux venus.
func exporter() -> Dictionary:
	var d := infos()
	d.merge({"type": type, "race": race, "sexe": sexe, "naissance": naissance, "xp": xp, "poste": poste, "production": production, "pos": global_position})
	return d
