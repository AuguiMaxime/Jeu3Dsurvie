class_name Animal
extends Entite
## Animal sauvage, ou apprivoisé : il suit, garde, combat ou travaille à la base.

## Vitesses au sol (m/s) auxquelles la marche et le galop de chaque modèle sont animés
const FOULEES := {"loup": [1.3, 3.2], "cerf": [1.6, 5.0], "biche": [1.6, 4.8]}

var def := {}
var type := ""
var maitre := ""           # identifiant du joueur propriétaire ("" = sauvage)
var ordre := "suivre"      # suivre, rester, travailler
var poste := Vector3.ZERO
var niveau := 1
var xp := 0.0
var capture := 0.0         # progression de l'apprivoisement (0 à 1)
var dompteur: Joueur
var sac := {}              # récolte transportée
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


func initialiser() -> void:
	type = donnees["type"]
	def = DB.ANIMAUX[type]
	nom = donnees.get("nom", def["nom"])
	niveau = donnees.get("niveau", 1)
	xp = donnees.get("xp", 0.0)
	maitre = donnees.get("maitre", "")
	ordre = donnees.get("ordre", "suivre")
	poste = donnees.get("poste", position)
	_calculer_pv()
	pv = donnees.get("pv", pv_max)
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	var att := "Attack" if type == "loup" else "Attack_Headbutt"
	clips = {"repos": "Idle", "marche": "Walk", "course": "Gallop", "mort": "Death", "mange": "Eating", "attaque": att, "touche": "Idle_HitReact_Left"}
	charger_modele(def["modele"], def["longueur"], Vector3.AXIS_Z)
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
	maj_etiquette()


func _calculer_pv() -> void:
	pv_max = def["pv"] * (1.0 + 0.12 * (niveau - 1))


func maj_etiquette() -> void:
	_etiquette.visible = maitre != ""
	_etiquette.text = "%s  niv. %d" % [nom, niveau]
	_etiquette.modulate = Color(0.65, 1.0, 0.7)


func sauvage() -> bool:
	return maitre == ""


func canaliser(j: Joueur) -> void:
	dompteur = j
	_canal = 0.5


func _physics_process(delta: float) -> void:
	animer(delta)
	if not simule():
		suivre_reseau(delta)
		return
	_attaque -= delta
	if mort:
		if maitre != "":
			_t -= delta
			if _t <= 0.0:
				mort = false
				pv = pv_max * 0.4
				collision_layer = 8
				monde.entites.synchro_pv(self)
				monde.entites.relever(self)
		return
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
		if def["caractere"] == "craintif":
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


func _reflechir_dompte() -> void:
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


func aider(e: Entite) -> void:
	if ordre != "travailler" and not mort and e != self:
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
			var degats: float = def["degats"] * (1.0 + 0.12 * (niveau - 1))
			_cible.blesser(degats, self, {})
			if not sauvage():
				gagner_xp(degats * 0.25)
	else:
		etat = "course"
		avancer(_cible.global_position, def["course"], delta)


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
		etat = "mange" if type != "loup" and _t > 1.0 else "repos"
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
	pv -= degats
	monde.entites.montrer_coup(self, degats, source)
	if source:
		if sauvage() and def["caractere"] == "craintif" and _canal <= 0.0:
			_fuir(source.global_position)
		elif not (source is Joueur and not sauvage()):
			_cible = source
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		_cible = null
		if sauvage():
			monde.entites.mort_animal(self, source)
		else:
			_t = 45.0
			monde.entites.prevenir(maitre, "%s est à terre, il se relèvera bientôt." % nom)


func exporter() -> Dictionary:
	return {"type": type, "nom": nom, "niveau": niveau, "xp": xp, "maitre": maitre, "ordre": ordre, "poste": poste, "pv": maxf(pv, 10.0), "pos": global_position}
