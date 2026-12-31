class_name Animal
extends Entite
## Animal sauvage, ou apprivoisé : il suit, garde, combat, travaille à la base ou vit dans un enclos.
## À zéro vie, un animal apprivoisé tombe inconscient : on le porte jusqu'à un soigneur (voir Elevage).

## Vitesses au sol (m/s) auxquelles la marche et le galop de chaque modèle sont animés
const FOULEES := {"loup": [1.3, 3.2], "cerf": [1.6, 5.0], "biche": [1.6, 4.8], "chien": [1.3, 3.2], "renard": [0.8, 2.1], "tigre": [1.5, 4.8], "puma": [1.2, 3.8],
	"panthere": [1.2, 3.8], "ours": [1.75, 4.9], "ours_blanc": [2.0, 5.5], "sanglier": [1.2, 2.9], "cheval": [1.6, 4.7], "ane": [1.5, 4.7], "vache": [1.1, 3.2], "taureau": [1.15, 3.5], "alpaga": [1.0, 3.5]}
const JEUNE := 0.45           # taille à la naissance
const DRESSAGE := 4.0         # secondes pour passer le collier
const NIVEAU_MAX := 50

var def := {}
var type := ""
var maitre := ""           # identifiant du joueur propriétaire ("" = sauvage)
var ordre := "suivre"      # suivre, rester, base, travailler, elevage
var compagnon := false     # celui qui accompagne le joueur : un seul à la fois
var attitude := "defendre" # voir DB.ATTITUDES
var victoires := 0
var poste := Vector3.ZERO
var niveau := 1
var xp := 0.0
var dompteur: Joueur
var sac := {}              # récolte transportée
# Toutes les dates sont en heures de jeu depuis le début du monde (Elevage.heure)
var sexe := "m"
var race := 0              # rang dans les modèles de l'espèce
var naissance := -1000.0
var gestation := 0.0       # date de la mise bas, 0 = aucune
var a_bord := false        # à l'abri dans le véhicule de son maître : ni vu, ni touché
var _repas := Vector3.INF  # où il est en train d'aller manger
var _a_table := 0.0
var repu := 0.0            # nourri jusqu'à cette date
var soin := ""             # "", inconscient, convalescence
var debut_soin := 0.0
var echeance := 0.0        # mort définitive ou guérison
var production := 0.0      # heures passées nourri à l'enclos depuis la dernière production
var averti := false
var _cible: Entite
var _but := Vector3.INF
var _t := 0.0
var _penser := 0.0
var _attaque := 0.0
var _peur := 0.0
var _canal := 0.0          # secondes de dressage restantes
var _t_jauge := 0.0
var _expres := false       # la cible a été désignée par le joueur
var _xp_envoye := 0.0
var _tache := -1
var _temps_tache := 0.0
var _etiquette: Label3D
var _echelle := Vector3.ONE
var _t_taille := 0.0
var _calme := 0.0          # secondes depuis le dernier coup reçu ou donné
var _alerte := 0.0
var _pv_envoye := 0.0
var _litiere: MeshInstance3D
var _petit := false
var _ecart := Vector3.INF   # où il va pour laisser une porte libre
var _range := false        # rangé à côté d'une porte
var _t_ecart := 0.0
var _riposte := 0.0        # secondes à rendre les coups, même passif ou affaibli
var _t_suivi := 0.0        # voir _rejoindre
var _suivi_de := Vector3.INF
var _fantome := Vector3.INF   # coincé, il y va à travers les murs
var _t_fantome := 0.0
var _dehors := 0.0         # secondes passées à chercher l'entrée de son élevage


func initialiser() -> void:
	type = donnees["type"]
	def = DB.ANIMAUX[type]
	nom = donnees.get("nom", def["nom"])
	niveau = donnees.get("niveau", 1)
	xp = donnees.get("xp", 0.0)
	maitre = donnees.get("maitre", "")
	ordre = donnees.get("ordre", "suivre")
	compagnon = donnees.get("compagnon", false)
	attitude = donnees.get("attitude", "defendre")
	victoires = donnees.get("victoires", 0)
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
	clips = {"repos": "Idle", "marche": "Walk", "course": "Gallop", "mort": "Death", "mange": "Eating", "attaque": "Attack", "touche": "Idle_HitReact_Left"}
	charger_modele(modeles[race], def["longueurs"][race] if def.has("longueurs") else def["longueur"], Vector3.AXIS_Z)
	_echelle = modele.scale
	if anim and not anim.has_animation("Attack"):
		clips["attaque"] = "Attack_Headbutt"         # cerfs, chevaux et bovins donnent de la tête
	capsule(def.get("carrure", 0.4), 1.1)
	pas_cales = true
	foulees = FOULEES[type]
	_etiquette = Label3D.new()
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.position.y = def.get("haut", 1.4) + 0.5
	_etiquette.font_size = 40
	_etiquette.outline_size = 12
	_etiquette.pixel_size = 0.005
	_etiquette.visibility_range_end = 25.0
	add_child(_etiquette)
	menager(maxf(def["longueurs"].max() if def.has("longueurs") else def["longueur"], 2.0), maxf(def.get("haut", 1.4) + 0.4, 2.4))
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


# Ce que l'expérience lui apporte, en plus de la vie
func degats() -> float:
	return def["degats"] * (1.0 + 0.12 * (niveau - 1))


func cadence() -> float:
	return def["cadence"] * maxf(1.0 - 0.015 * (niveau - 1), 0.7)


func armure() -> float:
	return minf(0.01 * (niveau - 1), 0.35)


func allure() -> float:
	return def["course"] * (1.0 + minf(0.01 * (niveau - 1), 0.15))


func xp_requis() -> float:
	return 25.0 * pow(niveau, 1.3)


func adulte() -> bool:
	return monde.elevage.heure() - naissance >= Elevage.CROISSANCE


## Les petits grandissent à vue d'oeil pendant leurs deux premiers jours.
func _grandir() -> void:
	var c := lerpf(JEUNE, 1.0, croissance())
	modele.scale = _echelle * c
	taille = 1.8 * c
	if not adulte() or _petit:       # l'étiquette suit sa croissance
		_petit = not adulte()
		if _etiquette:
			maj_etiquette()


## Part de la croissance déjà faite, de 0 à 1.
func croissance() -> float:
	return clampf((monde.elevage.heure() - naissance) / Elevage.CROISSANCE, 0.0, 1.0)


func maj_etiquette() -> void:
	_etiquette.visible = maitre != ""
	_etiquette.text = "%s  niv. %d" % [nom, niveau]
	_etiquette.modulate = Color(0.65, 1.0, 0.7)
	if a_vendre():
		_etiquette.text = "%s   %d %s" % [nom, Commerce.prix_bete(self), DB.MONNAIE]
		_etiquette.modulate = Color(1.0, 0.85, 0.45)
		return
	if not adulte():
		_etiquette.text = "%s  petit, %d %%" % [nom, int(croissance() * 100.0)]
		_etiquette.modulate = Color(1.0, 0.9, 0.6)
	if soin == "inconscient":
		_etiquette.text = "%s\ninconscient" % nom
		_etiquette.modulate = Color(1.0, 0.5, 0.4)
	elif soin == "convalescence":
		_etiquette.text = "%s\nse remet" % nom
		_etiquette.modulate = Color(0.7, 0.9, 1.0)
	elif soin == "alite":
		_etiquette.text = "%s\nreprend ses esprits" % nom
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
		"soin": soin, "debut_soin": debut_soin, "echeance": echeance, "compagnon": compagnon, "attitude": attitude, "victoires": victoires, "xp": xp}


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


func a_vendre() -> bool:
	return maitre.begins_with("#")


## Le joueur commence à lui passer le collier.
func canaliser(j: Joueur) -> void:
	if _canal > 0.0:
		return
	dompteur = j
	_canal = DRESSAGE
	_t_jauge = 0.0
	monde.entites.montrer_action(j, "utiliser")


func _arreter_dressage() -> void:
	_canal = 0.0
	if is_instance_valid(dompteur):
		monde.actions.progres(dompteur, -1.0)
	dompteur = null


func _physics_process(delta: float) -> void:
	_t_taille -= delta
	if _t_taille <= 0.0:
		_t_taille = 3.0
		_grandir()
	if porteur != 0:
		_sur_les_epaules()
		return
	if _en_voiture(delta):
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
	if a_vendre():
		_au_parc(delta)
		return
	if etourdi(delta):
		return
	_calme += delta
	_alerte -= delta
	_riposte -= delta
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
	if _fantome != Vector3.INF:
		_traverser(delta)
		return
	if sauvage() and apaise(_cible):
		_cible = null
	if _cible and is_instance_valid(_cible) and not _cible.mort:
		_combattre(delta)
	elif not sauvage() and ordre == "travailler":
		_travailler(delta)
	elif not sauvage() and ordre == "suivre":
		_suivre(delta)
	elif not sauvage() and ordre == "elevage":
		_paitre(delta)
	elif not sauvage() and ordre == "base":
		_garder(delta)
	else:
		_errer(delta)


## Renvoie vrai tant que l'animal se laisse passer le collier.
func _maj_capture(delta: float) -> bool:
	if _canal <= 0.0:
		return false
	if not is_instance_valid(dompteur) or dompteur.mort or dompteur.objet_main != "collier" or global_position.distance_to(dompteur.global_position) > 8.0:
		_arreter_dressage()
		return false
	_canal -= delta
	_cible = null
	if _canal <= 0.0:
		var j := dompteur
		_arreter_dressage()
		monde.entites.apprivoiser(self, j)
		return true
	_t_jauge -= delta
	if _t_jauge <= 0.0:
		_t_jauge = 0.1
		monde.actions.progres(dompteur, 1.0 - _canal / DRESSAGE)
	etat = "repos"
	tourner_vers(dompteur.global_position - global_position, delta, 4.0)
	avancer(global_position, 0.0, delta)
	return true


## Un collier à la main, un joueur ne se fait jamais attaquer par une bête sauvage, même en pleine chasse.
static func apaise(e) -> bool:
	return is_instance_valid(e) and e is Joueur and e.objet_main == "collier"


func oublier(j: Joueur) -> void:
	if _cible == j:
		_cible = null


func _reflechir_sauvage() -> void:
	_peur -= 0.3
	if donnees.has("jeu"):
		_cible = monde.jeux.proie_de(self)
		return
	if _cible and (not is_instance_valid(_cible) or _cible.mort or (_cible is Joueur and (_cible.en_cage or _cible.protege())) or global_position.distance_to(_cible.global_position) > 32.0):
		_cible = null
	if _cible:
		return
	for j: Joueur in monde.entites.joueurs():
		if j.mort or j.en_cage or (j.protege() and def["caractere"] == "agressif"):
			continue
		var d := global_position.distance_to(j.global_position)
		# Collier en main et sans courir, on approche même les plus craintifs
		if apaise(j) and (j.etat != "course" or def["caractere"] == "agressif") and def["caractere"] != "familier":
			if d < 8.0:
				_but = Vector3.INF
				_t = 2.0
			continue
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
	if _riposte <= 0.0 and (affaibli() or (attitude == "passif" and not _expres)):
		_cible = null
		return
	var j := monde.entites.joueur_par_id(maitre)
	var avec := compagnon and ordre == "suivre" and j != null
	if _cible and (not is_instance_valid(_cible) or _cible.mort or not (hostile(_cible) or _rival(_cible))):
		_cible = null
	if _cible and (global_position.distance_to(_cible.global_position) > (50.0 if _expres else 30.0) or (avec and not _expres and _cible.global_position.distance_to(j.global_position) > 35.0)):
		_cible = null
	if _cible or attitude == "passif" or affaibli():
		return
	# Celui qui s'en prend au maître d'abord, puis ce qui s'approche trop
	var note := INF
	for z: Entite in monde.entites.liste.values():
		if z.mort or z.captif or not (z is Zombie or z is Soldat or (z is Animal and z.sauvage())):
			continue
		var d := global_position.distance_to(z.global_position)
		var proie := _proie_de(z)
		var menace: bool = (j != null and proie == j and d < 25.0) or (proie == self and d < 12.0)
		if not menace:
			if attitude == "agressif":
				if d > 18.0 or not (z is Zombie or (z is Animal and z.def["caractere"] == "agressif")):
					continue
			elif not z is Zombie or d > 9.0:
				continue
			elif avec and j.accroupi and proie == null:
				continue                  # le maître se cache : il ne va pas donner l'alerte
		if d - (100.0 if menace else 0.0) < note:
			note = d - (100.0 if menace else 0.0)
			_cible = z
			_expres = false


## À qui en veut cette créature.
static func _proie_de(e: Entite) -> Entite:
	var p = e._ennemi if e is Soldat else e.get("_cible")
	return p if is_instance_valid(p) else null


## En PvP, il s'en prend aussi aux autres joueurs et à leurs bêtes, quand son maître se bat.
func _rival(e: Entite) -> bool:
	return monde.combat.rival(e, maitre) and not (e is Joueur and e.protege())


## Ce qu'il accepte de mordre d'habitude : jamais un joueur, ni une bête, un blob ou une recrue.
static func hostile(e: Entite) -> bool:
	return e is Zombie or e is Soldat or e is Citoyen or (e is Animal and e.sauvage())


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


## Appelé quand son maître frappe ou reçoit un coup ; « exprès » si le joueur lui désigne l'ennemi.
func aider(e: Entite, expres := false) -> void:
	if mort or not is_instance_valid(e) or not (hostile(e) or _rival(e)) or affaibli() or (not expres and (attitude == "passif" or (_expres and _cible))):
		return
	_cible = e
	_expres = expres


## On le frappe : il rend les coups, quels que soient son attitude et son état. Il ne lâche que pour un ennemi désigné tout proche.
func _riposter(e: Entite) -> void:
	if mort or not (hostile(e) or _rival(e)):
		return
	_riposte = 4.0
	if _expres and is_instance_valid(_cible) and not _cible.mort and global_position.distance_to(_cible.global_position) < 5.0:
		return
	if e != _cible:
		_cible = e
		_expres = false


func _combattre(delta: float) -> void:
	var d := global_position.distance_to(_cible.global_position)
	if d < 1.5 + def.get("carrure", 0.4) and atteint(_cible):
		etat = "repos"
		avancer(global_position, 0.0, delta)
		tourner_vers(_cible.global_position - global_position, delta, 10.0)
		if _attaque <= 0.0:
			_attaque = cadence()
			monde.entites.montrer_action(self, "attaque")
			recul = avant() * 3.0          # il se jette en avant
			_mordre(_cible)
	else:
		etat = "course"
		_rejoindre(_cible.global_position, allure(), delta)


## La morsure porte un instant après le début du bond, si la proie est toujours là.
func _mordre(proie: Entite) -> void:
	_calme = 0.0
	await get_tree().create_timer(0.22).timeout
	if not is_instance_valid(self) or not is_inside_tree() or mort or not is_instance_valid(proie) or proie.mort or global_position.distance_to(proie.global_position) > 2.4 + def.get("carrure", 0.4) or not atteint(proie):
		return
	if sauvage() and apaise(proie):
		return
	proie.blesser(degats(), self, {})
	if not sauvage():
		gagner_xp(degats() * 0.25)


## À la base : il monte la garde autour de son poste. Loin de tout regard, Elevage lui épargne le trajet.
func _garder(delta: float) -> void:
	if global_position.distance_to(poste) > 14.0:
		etat = "course"
		_rejoindre(poste, def["course"] * 0.8, delta)
		return
	_paitre(delta)


## Dans l'enclos : il flâne et mange autour de la mangeoire.
func _paitre(delta: float) -> void:
	if ordre == "elevage" and _rentrer(delta):
		return
	if _repas != Vector3.INF:
		_manger(delta)
		return
	if _but != Vector3.INF:
		etat = "marche"
		avancer(_but, def["vitesse"] * 0.8, delta)
		if Vector2(global_position.x - _but.x, global_position.z - _but.z).length() < 1.0 or bloque > 1.5:
			_but = Vector3.INF
			_t = randf_range(4.0, 12.0)
		return
	if ordre == "base" and _laisser_passer(global_position, delta):
		return
	_t -= delta
	etat = "mange" if _t > 1.0 and (def["regime"] != "viande" or global_position.distance_to(poste) < 2.5) else "repos"
	avancer(global_position, 0.0, delta)
	if _t <= 0.0 or global_position.distance_to(poste) > 9.0:
		_but = poste + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(1.6, 4.8)


## Elevage vient de le nourrir : il va jusqu'à la nourriture et mange, sous les yeux du joueur.
func attabler(p: Vector3) -> void:
	_repas = p
	_a_table = 0.0
	_but = Vector3.INF


func _manger(delta: float) -> void:
	_a_table += delta
	var loin: bool = Vector2(global_position.x - _repas.x, global_position.z - _repas.z).length() > 1.5 + def.get("carrure", 0.4)
	if loin and _a_table < 12.0 and bloque < 1.5:
		etat = "marche"
		avancer(_repas, def["vitesse"], delta)
		return
	_a_table = maxf(_a_table, 12.0)
	etat = "mange"
	avancer(global_position, 0.0, delta)
	if not loin:
		tourner_vers(_repas - global_position, delta, 5.0)
	if _a_table > 18.0:
		_repas = Vector3.INF


## Vrai tant qu'il n'est pas dans la clôture de son élevage : il passe par l'entrée.
func _rentrer(delta: float) -> bool:
	var sid := monde.structures.plus_proche(poste, 1.0, "elevage")
	if sid < 0:
		return false
	var t: Transform3D = monde.structures.pieces[sid]["t"]
	var p := t.affine_inverse() * global_position
	var d := Structures.DEMI_ELEVAGE
	if absf(p.x) < d - 0.2 and absf(p.z) < d - 0.2:
		_dehors = 0.0
		return false
	_dehors += delta
	var porte := Vector3(1.5, 0, d)
	var but := porte - Vector3(0, 0, 2.5)
	if absf(p.x - porte.x) > 1.0 + (p.z - d) * 0.5:
		but = porte + Vector3(0, 0, 2.0)
		if p.z < d + 1.0 and absf(p.x - porte.x) > 1.0:      # derrière ou sur le côté : il fait le tour
			but = Vector3((d + 2.0) * (1.0 if p.x > 0.0 else -1.0), 0, d + 2.5 if absf(p.x) > d + 0.8 else p.z)
	if _dehors > 25.0 or bloque > 6.0:                       # il ne trouve pas : on ne le laisse pas dehors
		global_position = t * (porte - Vector3(0, -0.4, 2.0))
		velocity = Vector3.ZERO
		return false
	etat = "marche" if global_position.distance_to(poste) < 20.0 else "course"
	avancer(t * but, def["vitesse"] * 1.4 if etat == "marche" else def["course"] * 0.8, delta)
	return true


const COINCE := 1.2           # secondes sans avancer avant de passer à travers les murs

## Avance vers ce point. Apprivoisé et coincé, il traverse ce qui le retient (demandé par Max).
func _rejoindre(p: Vector3, v: float, delta: float, j: Joueur = null) -> void:
	avancer(p, v, delta)
	if sauvage() or entrave > 0.0 or (j and j.en_cage):
		return
	_t_suivi += delta
	if _suivi_de == Vector3.INF or _t_suivi > COINCE * 1.5:        # il vient de se mettre en route
		_suivi_de = global_position
		_t_suivi = 0.0
	elif _t_suivi >= COINCE:
		var fait := Vector2(global_position.x - _suivi_de.x, global_position.z - _suivi_de.z).length()
		_suivi_de = global_position
		_t_suivi = 0.0
		if fait < v * COINCE * 0.35 and global_position.distance_to(p) > 1.5:
			_fantome = _pres_de(j) if j else p
			_t_fantome = 6.0


## En ligne droite, sans s'arrêter aux murs, jusqu'à l'endroit libre qu'il visait.
func _traverser(delta: float) -> void:
	_t_fantome -= delta
	etat = "course"
	velocity = Vector3.ZERO
	bloque = 0.0
	tourner_vers(_fantome - global_position, delta)
	global_position = global_position.move_toward(_fantome, allure() * delta)
	if global_position.distance_to(_fantome) < 0.1 or _t_fantome <= 0.0:
		global_position = _fantome
		_fantome = Vector3.INF
		_suivi_de = Vector3.INF
		_ecart = Vector3.INF


func _suivre(delta: float) -> void:
	var j := monde.entites.joueur_par_id(maitre)
	if j == null:
		_errer(delta)
		return
	var d := global_position.distance_to(j.global_position)
	if d > 60.0:
		if j.en_cage or j.mort or (j.vehicule and j.vehicule.vol):
			etat = "repos"                # il attend de pouvoir le rejoindre
			avancer(global_position, 0.0, delta)
			return
		global_position = _pres_de(j)
		velocity = Vector3.ZERO
	if d < (6.5 if _range else 3.5) and _laisser_passer(j.global_position, delta):
		return
	if d > 6.5:
		_range = false
		_ecart = Vector3.INF
	if _range:
		etat = "repos"
		avancer(global_position, 0.0, delta)
	elif d > 9.0:
		etat = "course"
		_rejoindre(j.global_position, allure(), delta, j)
	elif d > 3.5:
		etat = "marche"
		_rejoindre(j.global_position, def["vitesse"] * 1.4, delta, j)
	else:
		etat = "repos"
		avancer(global_position, 0.0, delta)


const PASSAGE := Vector2(1.5, 2.4)      # de part et d'autre d'une porte, ce qui doit rester libre : demi-largeur, profondeur

func _gene(portes: Array, p: Vector3) -> bool:
	return portes.any(func(q):
		var v: Vector3 = p - q[0]
		var n := absf(v.dot(q[1]))
		return absf(v.y) < 2.0 and n < PASSAGE.y and absf(v.dot(q[1].cross(Vector3.UP))) < PASSAGE.x)


## Arrêté devant une porte, il se range sur le côté. Vrai tant qu'il se déplace.
func _laisser_passer(vers: Vector3, delta: float) -> bool:
	_t_ecart -= delta
	if _ecart != Vector3.INF:
		if Vector2(global_position.x - _ecart.x, global_position.z - _ecart.z).length() > 0.5 and _t_ecart > 0.0:
			etat = "marche"
			avancer(_ecart, def["vitesse"] * 1.4, delta)
			return true
		_ecart = Vector3.INF
		_range = true
		_t_ecart = 0.0
	if _t_ecart > 0.0:
		return false
	_t_ecart = 0.5
	var portes: Array = monde.paysage.portes_pres(global_position, 8.0)
	if not _gene(portes, global_position):
		return false
	portes.sort_custom(func(a, b): return a[0].distance_squared_to(global_position) < b[0].distance_squared_to(global_position))
	var c: Vector3 = portes[0][0]
	var n: Vector3 = portes[0][1]
	var cote: float = n.dot(global_position - c)
	if absf(cote) < 0.8:              # sur le seuil même : du côté de son maître
		cote = n.dot(vers - c)
	n *= 1.0 if cote >= 0.0 else -1.0
	var lateral := n.cross(Vector3.UP)
	var seuil := c + n * 1.2 + Vector3.UP * 0.7
	var mieux := INF
	for k: Array in [[1.2, 2.2], [1.2, -2.2], [2.2, 2.2], [2.2, -2.2], [3.2, 1.6], [3.2, -1.6], [3.4, 0.0], [4.5, 0.0]]:
		var p: Vector3 = c + n * k[0] + lateral * k[1]
		var note := p.distance_to(global_position) + p.distance_to(vers) * 0.3
		if note < mieux and not _gene(portes, p) and _voie_libre(seuil, p + Vector3.UP * 0.7):
			mieux = note
			_ecart = p
	if _ecart == Vector3.INF:
		return false
	_t_ecart = 4.0                    # au bout de ce temps, il renonce
	return true


## Ni mur ni meuble entre ces deux points.
func _voie_libre(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b + (b - a).normalized() * 0.4, 1 | 2)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Son maître monte dans un véhicule : il disparaît, et réapparaît à côté de lui à la descente.
## Chaque joueur le voit de lui-même : rien à envoyer.
func _en_voiture(delta: float) -> bool:
	var j := monde.entites.joueur_par_id(maitre) if compagnon and ordre == "suivre" and soin == "" else null
	var dedans := j != null and (j.vehicule != null or monde.arenes.en(j.global_position) or monde.jeux.en_lice(j.global_position))      # pas de bête dans l'arène
	if dedans != a_bord:
		a_bord = dedans
		visible = not dedans
		collision_layer = 0 if dedans else 8
		_cible = null
		velocity = Vector3.ZERO
		if not dedans and simule():
			j = monde.entites.joueur_par_id(maitre)
			if j:
				placer(_pres_de(j), j.rotation.y)
	if dedans:
		# Au niveau du sol : une partie enregistrée en plein vol ne le laisse pas dans les airs
		global_position = Vector3(j.global_position.x, maxf(monde.gen.hauteur(j.global_position.x, j.global_position.z), 0.0) + 0.2, j.global_position.z)
		if simule():
			_calme += delta
			_cicatriser(delta)
	return dedans


## Une place libre à côté de son maître, jamais derrière un mur.
func _pres_de(j: Joueur) -> Vector3:
	var de := j.global_position + Vector3.UP
	for k in 8:
		var vers := de + (-j.avant()).rotated(Vector3.UP, ceilf(k / 2.0) * (1 if k % 2 else -1) * TAU / 8) * 2.6
		if monde.actions._rayon(de, vers, j).is_empty():
			return Vector3(vers.x, maxf(j.global_position.y, monde.gen.hauteur(vers.x, vers.z)) + 0.3, vers.z)
	return j.global_position + Vector3.UP * 0.3


## Dans l'enclos du marchand : il attend à sa place, broute ou regarde passer les gens.
func _au_parc(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = randf_range(3.0, 8.0)
		etat = "mange" if def["regime"] == "plantes" and randf() < 0.6 else "repos"
	if global_position.distance_to(poste) > 1.0:
		placer(poste, rotation.y)
		velocity = Vector3.ZERO
	avancer(global_position, 0.0, delta)


func _errer(delta: float) -> void:
	if not sauvage() and ordre == "rester":
		if global_position.distance_to(poste) <= 3.0 and _laisser_passer(poste, delta):
			if _ecart != Vector3.INF:
				poste = _ecart        # il attend là, désormais
			return
		if global_position.distance_to(poste) > 3.0:
			etat = "marche"
			_rejoindre(poste, def["vitesse"], delta)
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
		for s: int in monde.structures.coffres_autour(poste, 40.0, maitre):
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
	if niveau >= NIVEAU_MAX:
		return
	xp += n
	var avant_ := niveau
	while xp >= xp_requis() and niveau < NIVEAU_MAX:
		xp -= xp_requis()
		niveau += 1
	if niveau == avant_:
		return
	_calculer_pv()                 # plus de vie possible, mais ses blessures restent
	monde.entites.synchro_animal(self)
	if compagnon:
		monde.entites.prevenir(maitre, "%s passe au niveau %d : plus de vie, de force et de vitesse." % [nom, niveau])


func blesser(coup: float, source: Entite, _infos := {}) -> void:
	if mort or a_bord:
		return
	if not sauvage():
		coup *= 1.0 - armure()
	pv = maxf(pv - coup, pv_max * 0.1 if not sauvage() and monde.jeux.bete_en_lice(self) else 0.0)
	_calme = 0.0
	monde.entites.montrer_coup(self, coup, source)
	if source:
		if sauvage() and def["caractere"] != "agressif":
			if _canal <= 0.0:
				_fuir(source.global_position)
		elif sauvage():
			_cible = source
		elif pv > 0.0:
			_riposter(source)
			gagner_xp(coup * 0.15)       # encaisser aussi endurcit
	if pv <= 0.0:
		mort = true
		etat = "mort"
		collision_layer = 0
		_cible = null
		if _canal > 0.0:
			_arreter_dressage()
		if sauvage():
			monde.entites.mort_animal(self, source)
		else:
			monde.elevage.tomber(self)
	elif not sauvage() and pv < pv_max * 0.25 and pv + coup >= pv_max * 0.25:
		monde.entites.prevenir(maitre, "%s est gravement blessé et se replie. Approche-toi et appuie sur {interagir} pour le soigner." % nom)


## Pour la sauvegarde et les nouveaux venus.
func exporter() -> Dictionary:
	var d := infos()
	d.merge({"type": type, "race": race, "sexe": sexe, "naissance": naissance, "poste": poste, "production": production, "pos": global_position})
	return d
