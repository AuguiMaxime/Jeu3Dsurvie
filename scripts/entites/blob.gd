class_name Blob
extends Entite
## Petit alien gentil et immortel. Il ne sait dire que « blob ».
## Sauvage, il traîne en petits groupes. Capturé, il suit, porte et fait toutes les corvées de la base.

const ETATS_BLOB := ["repos", "marche", "course", "frappe", "cueille", "dort", "assomme", "vole", "filet", "salue"]
const MARCHE := 1.7
const COURSE := 4.6
const COUCHE := 16               # couche physique à part : on ne reste jamais coincé derrière un blob
const PORTEE_TRAVAIL := 45.0
const TAILLE_SAC := 8
const NIVEAU_MAX := 10

var maitre := ""                 # joueur propriétaire, "" = sauvage, "#village" = à vendre là-bas
var ordre := "suivre"            # suivre, rester, ou un métier de DB.METIERS
var poste := Vector3.ZERO
var cite := ""                   # ville où il travaille quand son ordre est « cite »
var tache := ""                  # et ce qu'il y fait (voir Societe.CORVEES)
var niveau := 1
var xp := 0.0
var don := ""                    # métier pour lequel il est doué
var contenu := []                # ce qu'il porte
var prix := 0                    # affiché quand il est à vendre
var charge := 0                  # 0 à 3, pour montrer le baluchon

var corps: CorpsBlob
var _etiquette: Label3D
var _bulle: Label3D
var _t_bulle := 0.0
var _t_bavarde := randf_range(4.0, 20.0)

# Côté hôte
var _penser := randf()
var _but := Vector3.INF
var _t := 0.0
var _panique := 0.0
var _sonne := 0.0
var _t_filet := 0.0
var _chasseur: Joueur
var _curieux: Joueur
var _tache := -1                 # ressource naturelle visée
var _corvee := {}                # tâche d'atelier, de jardin, d'élevage ou d'entretien en cours
var _fait := ""                  # métier exercé en ce moment : son ordre, ou celui que « tout faire » a choisi
var _coup := 0.0
var _galere := 0.0               # temps passé sans réussir à arriver
var _detour := Vector3.INF
var _t_detour := 0.0
var _sieste := 0.0


## Un blob neuf, avec ses particularités tirées au sort.
static func neuf() -> Dictionary:
	return {"nom": LangueBlob.nom(), "teinte": CorpsBlob.COULEURS.keys().pick_random(), "yeux": [1, 1, 2, 2, 3].pick_random(),
		"antennes": randi_range(1, 2), "taille": randf_range(0.88, 1.12), "don": DB.METIERS.keys().filter(func(m): return m != "tout").pick_random()}


func initialiser() -> void:
	nom = donnees["nom"]
	don = donnees.get("don", "bois")
	niveau = donnees.get("niveau", 1)
	xp = donnees.get("xp", 0.0)
	maitre = donnees.get("maitre", "")
	ordre = donnees.get("ordre", "suivre")
	poste = donnees.get("poste", position)
	cite = donnees.get("cite", "")
	tache = donnees.get("tache", "")
	prix = donnees.get("prix", 0)
	contenu = donnees.get("contenu", Inventaire.vide(TAILLE_SAC))
	taille = donnees.get("taille", 1.0)
	collision_layer = COUCHE
	collision_mask = 1 | 2
	corps = CorpsBlob.new()
	add_child(corps)
	corps.construire(donnees.get("teinte", "violet"), donnees.get("yeux", 1), donnees.get("antennes", 1))
	corps.scale = Vector3.ONE * taille
	capsule(0.27, 0.95)
	menager(0.8, 1.2)
	_etiquette = _texte(1.32 * taille, 38, 12.0)
	_bulle = _texte(1.62 * taille, 58, 32.0)
	_bulle.visible = false
	_maj_charge()
	maj_infos()


func _texte(h: float, corps_police: int, portee: float) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = h
	l.font_size = corps_police
	l.outline_size = 12
	l.pixel_size = 0.005
	l.visibility_range_end = portee
	add_child(l)
	return l


func sauvage() -> bool:
	return maitre == ""


func a_vendre() -> bool:
	return maitre.begins_with("#")


func travaille() -> bool:
	return DB.METIERS.has(ordre) and not sauvage() and not a_vendre()


## Étiquette et tenue, chez tout le monde.
func maj_infos() -> void:
	_etiquette.visible = not sauvage()
	if a_vendre():
		_etiquette.text = "%s   %d %s" % [nom, prix, DB.MONNAIE]
		_etiquette.modulate = Color(1.0, 0.85, 0.45)
	else:
		_etiquette.text = "%s  niv. %d" % [nom, niveau]
		_etiquette.modulate = Color(0.80, 0.75, 1.0)
	corps.equiper({"fermier": "cueillette", "bucheron": "bois", "macon": "mine", "ferrailleur": "mine", "forgeron": "atelier"}.get(tache, "") if cite != "" else (ordre if travaille() else ""))


func infos() -> Dictionary:
	return {"nom": nom, "niveau": niveau, "maitre": maitre, "ordre": ordre, "prix": prix, "cite": cite, "tache": tache}


func recevoir_infos(d: Dictionary) -> void:
	nom = d["nom"]
	niveau = d["niveau"]
	maitre = d["maitre"]
	ordre = d["ordre"]
	prix = d["prix"]
	cite = d["cite"]
	tache = d["tache"]
	maj_infos()


## Pour la sauvegarde.
func exporter() -> Dictionary:
	var d := donnees.duplicate()
	d.merge(infos(), true)
	d.merge({"xp": xp, "don": don, "poste": poste, "pos": global_position, "contenu": contenu.duplicate(true)}, true)
	return d


func code_etat() -> int:
	return maxi(ETATS_BLOB.find(etat), 0) | (charge << 4)


func recevoir(p: Vector3, rot: float, e: int) -> void:
	_cible_pos = p
	_cible_rot = rot
	etat = ETATS_BLOB[mini(e & 15, ETATS_BLOB.size() - 1)]
	charge = (e >> 4) & 3


# ============================================================ Affichage

func animer(delta: float) -> void:
	mesurer_vitesse(delta)
	if monde.headless:
		return
	corps.mettre_filet(etat == "filet")
	if not _pose_due(delta):
		return
	delta = minf(_retard, 0.12)
	_retard = 0.0
	corps.animer(delta, etat, Vector2(_vitesse.x, _vitesse.z).length(), charge)
	# Il suit des yeux le joueur tout proche
	corps.regard = Vector2.ZERO
	if monde.local and etat != "dort":
		var v := to_local(monde.local.global_position + Vector3.UP * 1.5) - Vector3.UP * 0.65
		if v.length() < 8.0 and v.z > 0.0:
			corps.regard = Vector2(clampf(v.x / v.z, -1, 1), clampf(v.y / v.z, -1, 1))
	_t_bulle -= delta
	if _bulle.visible:
		_bulle.modulate.a = clampf(_t_bulle * 3.0, 0.0, 1.0)
		_bulle.outline_modulate.a = _bulle.modulate.a
		_bulle.scale = _bulle.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
		_bulle.visible = _t_bulle > 0.0
	_t_bavarde -= delta
	if _t_bavarde < 0.0:
		_t_bavarde = randf_range(9.0, 30.0)
		var humeur: String = {"dort": "dodo", "frappe": "travail", "cueille": "travail", "course": "peur", "assomme": "mal"}.get(etat, "calme")
		dire(LangueBlob.phrase(humeur))


## Fait parler le blob, chez ce joueur seulement. Pour tout le monde : monde.entites.faire_parler().
func dire(texte: String) -> void:
	_bulle.text = texte
	_bulle.visible = true
	_bulle.scale = Vector3.ONE * 0.4
	_t_bulle = 2.2
	corps.parler(0.35 + texte.length() * 0.045)
	Sons.jouer("blob", global_position, 25.0)


func crier(humeur: String) -> void:
	monde.entites.faire_parler(self, LangueBlob.phrase(humeur))


# ============================================================ Boucle de l'hôte

func _physics_process(delta: float) -> void:
	animer(delta)
	if not simule():
		suivre_reseau(delta)
		return
	if ordre != "cite" or _pas >= _chemin.size():      # sur un trajet, il passe : repoussé par un joueur immobile, il n'arriverait jamais
		_s_ecarter(delta)
	if etat == "vole" or _sonne > 0.0:
		_culbute(delta)
		return
	if _t_filet > 0.0:
		_dans_le_filet(delta)
		return
	_panique -= delta
	if _panique > 0.0:
		etat = "course"
		avancer(_but, COURSE, delta)
		if bloque > 0.6 or _arrive(_but, 1.5):
			_but = _point_libre(global_position, 6.0, 12.0)
	elif a_vendre():
		_exposer(delta)
	elif sauvage():
		_vivre(delta)
	elif ordre == "suivre":
		_suivre(delta)
	elif ordre == "rester":
		_au_poste(delta)
	elif ordre == "cite":
		_citadin(delta)
	else:
		_travailler(delta)


## Les joueurs passent à travers les groupes de blobs : ce sont eux qui s'écartent.
func _s_ecarter(delta: float) -> void:
	for j in monde.entites.joueurs():
		var v := global_position - j.global_position
		if absf(v.y) < 1.5:
			v.y = 0.0
			var d := v.length()
			if d < 0.65:
				move_and_collide((v / d if d > 0.05 else Vector3.RIGHT) * (0.65 - d) * minf(delta * 12.0, 1.0))


func _arrive(p: Vector3, d: float) -> bool:
	return Vector2(global_position.x - p.x, global_position.z - p.z).length() < d


func _point_libre(centre: Vector3, rmin: float, rmax: float) -> Vector3:
	for k in 8:
		var p := centre + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(rmin, rmax)
		p.y = monde.gen.hauteur(p.x, p.z)
		if p.y > 0.8:
			return p
	return global_position


## Va jusqu'à un point. S'il se coince, il tente un détour ; en dernier recours il se faufile.
func _aller(p: Vector3, distance: float, vitesse: float, delta: float) -> bool:
	if _arrive(p, distance):
		_galere = 0.0
		_detour = Vector3.INF
		return true
	etat = "course" if vitesse > 3.5 else "marche"
	_t_detour -= delta
	var vers := p
	if _detour != Vector3.INF:
		vers = _detour
		if _t_detour <= 0.0 or _arrive(_detour, 0.8):
			_detour = Vector3.INF
	_enjamber()
	avancer(vers, vitesse, delta)
	if bloque > 1.0:
		bloque = 0.0
		_galere += 1.0
		_detour = _point_libre(global_position, 2.5, 5.0)
		_t_detour = 1.8
		if _galere > 5.0:
			_galere = 0.0
			_detour = Vector3.INF
			var a := (global_position - p) * Vector3(1, 0, 1)
			var q := p + (a.normalized() if a.length() > 0.1 else Vector3.RIGHT) * distance * 0.8
			global_position = Vector3(q.x, maxf(p.y, monde.gen.hauteur(q.x, q.z)) + 0.4, q.z)
	return false


## Un petit bond pour monter sur une fondation ou une marche.
func _enjamber() -> void:
	if bloque > 0.25 and is_on_floor():
		velocity.y = 6.2


func _immobile(delta: float, e := "repos") -> void:
	etat = e
	avancer(global_position, 0.0, delta)


# --- Sauvage ---

func _vivre(delta: float) -> void:
	_penser -= delta
	if _penser <= 0.0:
		_penser = 0.5
		_curieux = null
		for j in monde.entites.joueurs():
			var d := global_position.distance_to(j.global_position)
			if j.mort or d > 11.0:
				continue
			# Le filet, ça, ils ont compris
			if j.objet_main == "filet" and d < 7.0 * j.visibilite():
				if randf() < 0.35:
					fuir(j.global_position, 3.0)
					crier("peur")
					return
			elif j.etat != "course":
				_curieux = j
		if monde.ciel.nuit() and _curieux == null and _but == Vector3.INF:
			_immobile(delta, "dort")
			return
	if etat == "dort" and _curieux == null and monde.ciel.nuit():
		_immobile(delta, "dort")
		return
	if _curieux and is_instance_valid(_curieux) and _t <= 0.0:
		var v := _curieux.global_position - global_position
		if v.length() > 3.2:
			etat = "marche"
			avancer(_curieux.global_position, MARCHE, delta)
		else:
			_immobile(delta)
			tourner_vers(v, delta, 5.0)
			if randf() < delta * 0.08:     # il se lasse et repart
				_t = randf_range(10.0, 25.0)
		return
	_flaner(donnees.get("zone", poste), 14.0, delta)


## Se promène au hasard autour d'un point, avec des pauses et quelques gamelles.
func _flaner(centre: Vector3, rayon: float, delta: float) -> void:
	_t -= delta
	if _but == Vector3.INF:
		if etat != "salue" or _t < 0.0:
			etat = "repos"
		_immobile(delta, etat)
		if randf() < delta * 0.35:
			_but = _point_libre(centre, minf(1.0, rayon * 0.3), rayon)
		return
	etat = "marche"
	avancer(_but, MARCHE * 0.7, delta)
	if _arrive(_but, minf(1.0, rayon * 0.6)) or bloque > 1.2:
		if bloque > 1.2 and randf() < 0.3:
			valser(-avant() * 1.5 + Vector3.UP * 2.0)     # il s'est pris l'arbre
		_but = Vector3.INF


func fuir(de: Vector3, duree: float) -> void:
	_panique = duree
	var v := (global_position - de) * Vector3(1, 0, 1)
	_but = global_position + (v.normalized() if v.length() > 0.1 else Vector3.RIGHT).rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 16.0


func _exposer(delta: float) -> void:
	_flaner(poste, donnees.get("enclos", 0.4), delta)


# --- Coups : il vole, il rebondit, il se relève ---

func blesser(degats: float, source: Entite, _infos := {}) -> void:
	var dir := Vector3.UP
	if source:
		dir = (global_position - source.global_position) * Vector3(1, 0, 1)
		dir = dir.normalized()
	var f := clampf(degats / 26.0, 0.45, 1.9)
	valser(dir * 5.2 * f + Vector3.UP * (2.2 + 2.4 * f))
	monde.entites.montrer_gifle(self, f)
	crier("mal")
	for b: Blob in monde.entites.de_genre("blob"):
		if b != self and b.sauvage() and b._panique <= 0.0 and b.global_position.distance_to(global_position) < 9.0:
			b.fuir(global_position, 2.5)


func valser(v: Vector3) -> void:
	velocity = v
	etat = "vole"
	_sonne = 1.5
	_sieste = 0.0
	_t_filet = 0.0


func _culbute(delta: float) -> void:
	velocity.y -= GRAVITE * 0.8 * delta
	var chute := velocity.y
	var elan := velocity
	move_and_slide()
	if is_on_floor():
		if chute < -3.5:
			velocity = Vector3(elan.x * 0.55, -chute * 0.42, elan.z * 0.55)
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 6.0, 0, 1))
			velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 6.0, 0, 1))
			etat = "assomme"
			_sonne -= delta
			if _sonne <= 0.0:
				etat = "repos"
				_t = 6.0
	elif is_on_wall():
		velocity = Vector3(-elan.x, elan.y, -elan.z) * 0.4
	var sol := monde.gen.hauteur(global_position.x, global_position.z)
	if global_position.y < maxf(sol, -0.9) - 0.5:
		global_position.y = maxf(sol, -0.9) + 0.2
		velocity = Vector3.ZERO
	if global_position.y < -0.8:     # dans l'eau, il flotte
		_sonne = 0.0
		etat = "repos"


# --- Capture au filet ---

func chance_capture(j: Joueur) -> float:
	var c := 0.45 + j.niveau("dressage") * 0.02
	if etat in ["assomme", "dort"]:
		c += 0.35
	elif _panique > 0.0:
		c -= 0.1
	return clampf(c, 0.1, 0.98)


func prendre_au_filet(j: Joueur) -> void:
	_reussite = randf() < chance_capture(j)
	_chasseur = j
	_t_filet = 2.4
	_sonne = 0.0
	_panique = 0.0
	velocity = Vector3.ZERO
	etat = "filet"
	crier("peur")


var _reussite := false
func _dans_le_filet(delta: float) -> void:
	_immobile(delta, "filet")
	_t_filet -= delta
	if _t_filet > (0.0 if _reussite else 0.9):
		return
	_t_filet = 0.0
	etat = "repos"
	if not is_instance_valid(_chasseur) or not sauvage():
		return
	if _reussite:
		monde.actions.capturer_blob(_chasseur, self)
	else:
		monde.actions.prevenir(_chasseur, "%s s'est échappé ! Assomme-le ou attends la nuit pour l'avoir plus facilement." % nom)
		monde.actions.gagner(_chasseur, "dressage", 4.0)
		fuir(_chasseur.global_position, 5.0)
		crier("peur")


func saluer(j: Joueur) -> void:
	if etat in ["vole", "assomme", "filet"]:
		return
	_but = Vector3.INF
	_curieux = null
	_t = 2.0
	etat = "salue"
	rotation.y = atan2(j.global_position.x - global_position.x, j.global_position.z - global_position.z)
	crier("salut")


# --- Au service d'un joueur ---

func _suivre(delta: float) -> void:
	var j := monde.entites.joueur_par_id(maitre)
	if j == null:
		_au_poste(delta)
		return
	var d := global_position.distance_to(j.global_position)
	if d > 55.0 and not j.en_cage:
		global_position = j.global_position - j.avant() * 2.0 + Vector3.UP * 0.4
		d = 2.0
	# Chacun garde sa distance pour former une file plutôt qu'un tas
	var ecart := 2.4 + (eid % 5) * 0.75
	_enjamber()
	if d > ecart + 5.0:
		etat = "course"
		avancer(j.global_position, maxf(COURSE, 6.4 if d > 14.0 else 0.0), delta)
	elif d > ecart:
		etat = "marche"
		avancer(j.global_position, MARCHE * 1.9, delta)
	else:
		_immobile(delta)
		tourner_vers(j.global_position - global_position, delta, 4.0)


func _au_poste(delta: float) -> void:
	if not _arrive(poste, 5.0):
		_aller(poste, 1.5, MARCHE, delta)
		_but = Vector3.INF
	elif monde.ciel.nuit():
		_immobile(delta, "dort")
	else:
		_flaner(poste, 3.0, delta)


func changer_ordre(o: String, p: Vector3) -> void:
	ordre = o
	poste = p
	if o != "cite":
		cite = ""
		tache = ""
	_chemin = PackedVector3Array()
	_pas = 0
	_but = Vector3.INF
	_sieste = 0.0
	oublier_tache()
	monde.entites.synchro_blob(self)


func oublier_tache() -> void:
	_tache = -1
	_corvee = {}
	_t = 0.0
	_galere = 0.0
	_detour = Vector3.INF


# --- En ville ---

var but_ville := {}              # où il va en ville, comme Citoyen.but
var _chemin := PackedVector3Array()
var _pas := 0
var _geste_ville := "repos"

func employer(ville: String, metier: String) -> void:
	changer_ordre("cite", global_position)
	cite = ville
	tache = metier
	monde.entites.synchro_blob(self)


## Ce que son travail rapporte à la ville, comparé à celui d'un habitant.
func force_en_ville() -> float:
	return 0.6 * (1.0 + 0.08 * (niveau - 1))


## Il va d'un poste à l'autre par les rues, comme les habitants, et dort dans un lit s'il en reste.
func _citadin(delta: float) -> void:
	var v: Ville = monde.villes.get(cite)
	if v == null:
		changer_ordre("rester", global_position)
		return
	if _pas < _chemin.size():
		etat = "marche"
		var pas_ := (_chemin[_pas] - global_position) * Vector3(1, 0, 1)
		tourner_vers(pas_, delta, 8.0)
		global_position = global_position.move_toward(_chemin[_pas], MARCHE * 1.35 * delta)
		if global_position.distance_squared_to(_chemin[_pas]) < 0.01:
			_pas += 1
		if _pas >= _chemin.size():
			charge = 0
			rotation.y = but_ville.get("rot", rotation.y)
		return
	_t -= delta
	if _geste_ville == "dort" and but_ville.get("cle", "") != "" and _arrive(but_ville["pos"], 0.3):
		etat = "dort"               # dans son lit : ni gravité ni bousculade
		global_position = but_ville["pos"] + Vector3(0, 0.05, 0)
	else:
		_immobile(delta, _geste_ville)
	if _t > 0.0:
		return
	if not v.contient(global_position):
		_aller(v.plan.monde(v.plan.portes[0]["pos"] * 0.9), 3.0, COURSE, delta)
		if v.contient(global_position):
			_t = 0.2
		return
	var h := monde.ciel.heure
	var jour := h > 7.0 and h < 18.5
	if not jour and _geste_ville == "dort":
		_t = 10.0
		return
	var b := v._au_travail(self, tache) if jour else v.couche(self)
	_t = randf_range(14.0, 26.0) if jour else 5.0
	if b.is_empty():
		_geste_ville = "repos"
		return
	if b.has("porte") or b.has("puise"):
		_t = 4.0
	_geste_ville = "dort" if not jour else ("repos" if b.has("porte") and b["porte"] == "porte" else ("cueille" if tache in ["fermier", "boulanger", "soignant", "aubergiste", "instituteur"] else "frappe"))
	charge = 2 if b.has("porte") else 0
	if _geste_ville != "dort" and global_position.y > v.sol(global_position) + 0.3:       # il descend de son lit
		global_position.y = v.sol(global_position)
	v._reserver(self, b)
	but_ville = b
	_chemin = v.trajet(global_position, v.batiment_a(global_position), b)
	_pas = 0


# --- Travail ---

func rythme() -> float:
	return (1.0 + 0.08 * (niveau - 1)) * (1.4 if don == (_fait if ordre == "tout" else ordre) else 1.0)


func quantite() -> int:
	var n := 0
	for c in contenu:
		if c != null:
			n += c["n"]
	return n


func _maj_charge() -> void:
	var n := quantite()
	charge = 0 if n == 0 else clampi(1 + n / 8, 1, 3)


func _travailler(delta: float) -> void:
	_t -= delta
	if _sieste > 0.0:
		_dormir_au_travail(delta)
		return
	if _tache >= 0:
		_recolter(delta)
	elif not _corvee.is_empty():
		_faire_corvee(delta)
	elif quantite() >= (5 if _fait == "atelier" else 14):
		_livrer(delta)
	elif _t <= 0.0:
		if not _chercher():
			_t = 6.0           # rien à faire : il livre ce qu'il a, puis attend
	elif quantite() > 0:
		_livrer(delta)
	else:
		_au_poste(delta)


## Choisit la prochaine tâche. Renvoie faux s'il n'y a rien à faire.
func _chercher() -> bool:
	if randf() < 0.05:
		_sieste = randf_range(12.0, 25.0)
		crier("dodo")
		return true
	var essais := [ordre]
	if ordre == "tout":
		var dehors := ["bois", "mine", "cueillette"]
		dehors.shuffle()
		essais = ["elevage", "jardin", "entretien", "atelier"] + dehors
	for m: String in essais:
		_fait = m
		match m:
			"atelier": _corvee = _chercher_atelier()
			"entretien": _corvee = _chercher_entretien()
			"jardin": _corvee = _chercher_jardin()
			"elevage": _corvee = _chercher_elevage()
			_: _tache = _chercher_ressource()
		if _tache >= 0 or not _corvee.is_empty():
			return true
	return false


func _collegues() -> Array:
	return monde.entites.de_genre("blob").filter(func(b): return b != self and b.travaille())


func _chercher_ressource() -> int:
	var prises := {}
	for b: Blob in _collegues():
		prises[b._tache] = true
	var meilleur := -1
	var dmin := INF
	for i in monde.nature.autour(poste, PORTEE_TRAVAIL, DB.METIERS[_fait]["sources"]):
		var d := global_position.distance_to(monde.gen.nat_pos[i])
		if d < dmin and not prises.has(i):
			dmin = d
			meilleur = i
	return meilleur


## Ils font semblant de bosser dès que le patron approche.
func _dormir_au_travail(delta: float) -> void:
	_immobile(delta, "dort")
	_sieste -= delta
	for j in monde.entites.joueurs():
		if j.ident == maitre and j.global_position.distance_to(global_position) < 4.0 and not j.accroupi:
			_sieste = 0.0
	if _sieste <= 0.0:
		_sieste = 0.0
		valser(Vector3.UP * 4.0)
		_sonne = 0.05
		crier("travail")


func _recolter(delta: float) -> void:
	if monde.nature.vides.has(_tache):
		_tache = -1
		return
	var def: Dictionary = DB.NATURE[monde.gen.nat_type[_tache]]
	var q := monde.gen.nat_pos[_tache]
	var pres: float = 0.8 if def["outil"] == "main" else def["rayon"] * monde.gen.nat_ech[_tache] + 0.75
	if not _aller(q, pres, MARCHE * 1.3, delta):
		_coup = 0.6
		return
	tourner_vers(q - global_position, delta, 10.0)
	_immobile(delta, "cueille" if def["outil"] == "main" else "frappe")
	_coup -= delta * rythme()
	if _coup > 0.0:
		return
	_coup = 1.09
	var butin := {}
	if def["outil"] == "main":
		_coup = 1.6
		butin = monde.nature.recolter(_tache)
	else:
		butin = monde.nature.frapper(_tache, 7.0, global_position)
		monde.bruit(q, 12.0)
	if not butin.is_empty():
		prendre(butin)
		gagner_xp(1.5)
		_tache = -1


## Range des objets dans son baluchon ; ce qui dépasse tombe au sol.
func prendre(butin: Dictionary) -> void:
	for o: String in butin:
		var reste := Inventaire.ajouter(contenu, o, butin[o])
		if reste > 0:
			var cases := Inventaire.vide(2)
			Inventaire.ajouter(cases, o, reste)
			monde.entites.creer_sac(global_position, cases, "Tombé du baluchon")
	contenu_change()


func contenu_change() -> void:
	monde.actions.conteneur_change("b:%d" % eid)


## Coffre le plus proche du poste où il reste de la place.
func _coffre() -> int:
	var meilleur := -1
	var dmin := INF
	for sid: int in monde.structures.coffres_autour(poste, PORTEE_TRAVAIL):
		var s: Dictionary = monde.structures.pieces[sid]
		var d: float = s["t"].origin.distance_to(global_position)
		if d < dmin and s["contenu"].any(func(c): return c == null):
			dmin = d
			meilleur = sid
	return meilleur


func _livrer(delta: float) -> void:
	var sid := _coffre()
	if sid < 0:
		if randf() < delta * 0.1:
			monde.entites.faire_parler(self, "Blob ? (pas de coffre avec de la place)")
		_au_poste(delta)
		return
	if not _aller(monde.structures.pieces[sid]["t"].origin, 1.7, MARCHE * 1.2, delta):
		return
	for i in contenu.size():
		Inventaire.transferer(contenu, i, monde.structures.pieces[sid]["contenu"])
	contenu_change()
	monde.actions.conteneur_change("s:%d" % sid)
	Sons.jouer("coffre", global_position)
	gagner_xp(3.0)
	_t = 0.0
	if randf() < 0.4:
		crier("fier")


# --- Atelier : transforme ce qu'il y a dans les coffres ---

func _stock(o: String) -> int:
	var n := 0
	for sid: int in monde.structures.coffres_autour(poste):
		n += Inventaire.compter(monde.structures.pieces[sid]["contenu"], o)
	return n


func _chercher_atelier() -> Dictionary:
	for o: String in DB.CORVEES_ATELIER:
		var r: Dictionary = DB.RECETTES[o]
		if _stock(o) >= DB.CORVEES_ATELIER[o]:
			continue
		var possible := true
		for c: String in r["cout"]:
			possible = possible and _stock(c) >= r["cout"][c]
		if not possible:
			continue
		for sid: int in monde.structures.pieces:
			var s: Dictionary = monde.structures.pieces[sid]
			if DB.CONSTRUCTIONS[s["type"]].get("station", "") == r["station"] and Structures.allume(s) and s["t"].origin.distance_to(poste) < DB.RAYON_BASE:
				return {"genre": "recette", "objet": o, "sid": sid, "reste": 4.5}
	return {}


## Ordre de priorité : ramasser les sacs oubliés, puis réparer les murs.
func _chercher_entretien() -> Dictionary:
	var pris := _collegues().map(func(b): return [b._corvee.get("sac", 0), b._corvee.get("sid", 0)])
	for s: Sac in monde.entites.de_genre("sac"):
		if not s.donnees.get("joueur", false) and not Inventaire.est_vide(s.contenu) and s.global_position.distance_to(poste) < PORTEE_TRAVAIL and not pris.any(func(p): return p[0] == s.eid):
			return {"genre": "sac", "sac": s.eid, "reste": 1.0}
	for sid: int in monde.structures.pieces:
		var s: Dictionary = monde.structures.pieces[sid]
		if s["pv"] < DB.CONSTRUCTIONS[s["type"]]["pv"] * 0.98 and s["t"].origin.distance_to(poste) < PORTEE_TRAVAIL and not pris.any(func(p): return p[1] == sid):
			if _stock("bois") > 0:
				return {"genre": "reparer", "sid": sid, "reste": 1.0}
	return {}


## Vrai si un collègue s'occupe déjà de cette construction ou de cette bête.
func _pris(cle: String, id: int) -> bool:
	return _collegues().any(func(b): return b._corvee.get(cle, 0) == id)


func _pieces_de(types: Array) -> Array:
	return monde.structures.pieces.keys().filter(func(sid): return monde.structures.pieces[sid]["type"] in types and monde.structures.pieces[sid]["t"].origin.distance_to(poste) < PORTEE_TRAVAIL)


# --- Jardin ---

## Récolter ce qui est mûr, arroser ce qui sèche, ressemer, puis remplir les gourdes vides des coffres.
func _chercher_jardin() -> Dictionary:
	var potagers := _pieces_de(["potager"]).filter(func(sid): return not _pris("sid", sid))
	potagers.sort_custom(func(a, b): return monde.structures.pieces[a]["t"].origin.distance_squared_to(global_position) < monde.structures.pieces[b]["t"].origin.distance_squared_to(global_position))
	for sid: int in potagers:
		if Cultures.mure(monde.structures.pieces[sid]):
			return {"genre": "moisson", "sid": sid, "reste": 3.0}
	for sid: int in potagers:
		var c: Dictionary = monde.structures.pieces[sid]["culture"]
		if c["plante"] != "" and c["eau"] <= 100.0 - Cultures.ARROSAGE and (monde.cultures.source(sid) >= 0 or _stock("eau_sale") > 0):
			return {"genre": "arroser", "sid": sid, "reste": 2.0}
	for sid: int in potagers:
		if monde.structures.pieces[sid]["culture"]["plante"] == "" and _a_semer(sid) != "":
			return {"genre": "semer", "sid": sid, "reste": 2.5}
	if _stock("gourde_vide") > 0 and _stock("eau_propre") < DB.CORVEES_ATELIER["eau_propre"]:
		for sid: int in _pieces_de(["recuperateur"]):
			if monde.structures.pieces[sid]["eau"] >= DB.OBJETS["eau_propre"]["gorgees"] and not _pris("sid", sid):
				return {"genre": "puiser", "sid": sid, "reste": 2.0}
	return {}


## Ce qu'il sèmera : la même plante qu'avant, sinon n'importe quelles graines. Jamais les baies ou les fleurs sans exemple.
func _a_semer(sid: int) -> String:
	var avant: String = monde.structures.pieces[sid]["culture"].get("avant", "")
	for k: String in ([avant] if avant != "" else []) + DB.CULTURES.keys():
		var g: String = DB.CULTURES[k]["graine"]
		if (k == avant or g.begins_with("graines_")) and _stock(g) + Inventaire.compter(contenu, g) > 0:
			return k
	return ""


# --- Élevage ---

const RATION := 6                # ce qu'il laisse dans une mangeoire pour chaque régime

## Soigner les bêtes blessées, garnir les mangeoires, y ramasser ce qui ne se mange pas.
func _chercher_elevage() -> Dictionary:
	var betes := monde.entites.de_genre("animal").filter(func(a): return not a.sauvage() and not a.mort and a.soin == "" and a.global_position.distance_to(poste) < PORTEE_TRAVAIL)
	if _stock("bandage") > 0:
		for a: Animal in betes:
			if a.maitre == maitre and a.ordre != "suivre" and a.pv < a.pv_max * 0.6 and not _pris("bete", a.eid):
				return {"genre": "soigner", "bete": a.eid, "reste": 2.0}
	for sid: int in _pieces_de(Structures.MANGEOIRES):
		if _pris("sid", sid):
			continue
		var auge: Array = monde.structures.pieces[sid]["contenu"]
		for a: Animal in betes:
			if a.ordre != "elevage" or monde.structures.mangeoire_proche(a.poste, Elevage.RAYON) != sid:
				continue
			var regime: Array = DB.REGIMES[a.def["regime"]]
			var dedans := 0
			for o: String in regime:
				dedans += Inventaire.compter(auge, o)
			var choix := regime.filter(func(o): return _stock(o) > 0 and Inventaire.place(auge, o) > 0)
			if dedans < RATION and not choix.is_empty():      # de ce qu'il y a le plus en réserve
				choix.sort_custom(func(x, y): return _stock(x) > _stock(y))
				return {"genre": "nourrir", "sid": sid, "objet": choix[0], "nb": RATION - dedans, "reste": 2.0}
		if quantite() < 14 and auge.any(func(c): return c != null and not DB.REGIMES.values().any(func(l): return c["id"] in l)):
			return {"genre": "vider_auge", "sid": sid, "reste": 1.5}
	return {}


func _faire_corvee(delta: float) -> void:
	var but := Vector3.INF
	if _corvee.has("sac"):
		var s = monde.entites.liste.get(_corvee["sac"])
		if s is Sac:
			but = s.global_position
	elif _corvee.has("bete"):
		var a = monde.entites.liste.get(_corvee["bete"])
		if a is Animal and not a.mort:
			but = a.global_position
	elif monde.structures.pieces.has(_corvee["sid"]):
		but = monde.structures.pieces[_corvee["sid"]]["t"].origin
	if but == Vector3.INF:
		_corvee = {}
		return
	if not _aller(but, 1.0 if _corvee.has("sac") else 1.9, MARCHE * 1.3, delta):
		return
	tourner_vers(but - global_position, delta, 10.0)
	_immobile(delta, "cueille" if _corvee["genre"] != "reparer" else "frappe")
	_corvee["reste"] -= delta * rythme()
	if _corvee["reste"] > 0.0:
		return
	var c := _corvee
	_corvee = {}
	match c["genre"]:
		"sac":
			var s: Sac = monde.entites.liste[c["sac"]]
			for i in s.contenu.size():
				Inventaire.transferer(s.contenu, i, contenu)
			monde.actions.conteneur_change("e:%d" % s.eid)
			if Inventaire.est_vide(s.contenu):
				monde.entites.retirer(s.eid)
				gagner_xp(1.0)
			else:
				_t = 6.0       # baluchon plein : livrer d'abord
			contenu_change()
		"reparer":
			if _preleve({"bois": 1}):
				if monde.structures.reparer(c["sid"], 60.0):
					_corvee = {"genre": "reparer", "sid": c["sid"], "reste": 1.0}
				gagner_xp(1.0)
		"moisson":
			if Cultures.mure(monde.structures.pieces[c["sid"]]):
				prendre(monde.cultures.cueillir(c["sid"]))
				Sons.jouer("ramasser", global_position)
				gagner_xp(3.0)
		"semer":
			var k := _a_semer(c["sid"])
			if k != "" and monde.structures.pieces[c["sid"]]["culture"]["plante"] == "":
				var g: String = DB.CULTURES[k]["graine"]
				if Inventaire.retirer(contenu, g, 1) == 0 or _preleve({g: 1}):
					monde.cultures.planter(c["sid"], k)
					contenu_change()
					gagner_xp(1.0)
		"arroser":
			if monde.cultures.tirer(monde.cultures.source(c["sid"]), 1.0):
				monde.cultures.mouiller(c["sid"])
			elif _preleve({"eau_sale": 1}):          # toute la gourde y passe
				monde.cultures.mouiller(c["sid"])
				monde.cultures.mouiller(c["sid"])
				prendre({"gourde_vide": 1})
			Sons.jouer("eau", global_position)
			gagner_xp(1.0)
		"puiser":
			var plein: int = DB.OBJETS["eau_propre"]["gorgees"]
			if monde.structures.pieces[c["sid"]]["eau"] >= plein and _preleve({"gourde_vide": 1}):
				monde.cultures.tirer(c["sid"], plein)
				prendre({"eau_propre": 1})
				Sons.jouer("eau", global_position)
				gagner_xp(1.0)
		"soigner":
			var a: Animal = monde.entites.liste[c["bete"]]
			if monde.elevage.usage(a, "bandage") != "" and _preleve({"bandage": 1}):
				monde.elevage.panser(a)
				gagner_xp(2.0)
		"nourrir":
			var auge: Array = monde.structures.pieces[c["sid"]]["contenu"]
			var n := mini(mini(c["nb"], _stock(c["objet"])), Inventaire.place(auge, c["objet"]))
			if n > 0 and _preleve({c["objet"]: n}):
				Inventaire.ajouter(auge, c["objet"], n)
				monde.actions.conteneur_change("s:%d" % c["sid"])
				gagner_xp(1.0)
		"vider_auge":
			var auge: Array = monde.structures.pieces[c["sid"]]["contenu"]
			for i in auge.size():
				if auge[i] != null and not DB.REGIMES.values().any(func(l): return auge[i]["id"] in l):
					Inventaire.transferer(auge, i, contenu)
			monde.actions.conteneur_change("s:%d" % c["sid"])
			contenu_change()
		"recette":
			var r: Dictionary = DB.RECETTES[c["objet"]]
			if _preleve(r["cout"]):
				var fait := {c["objet"]: r.get("nb", 1)}
				for o: String in r.get("rend", {}):
					fait[o] = r["rend"][o]
				prendre(fait)
				gagner_xp(2.0)
				Sons.jouer("fabriquer", global_position)


## Prend des matériaux dans les coffres de la base, tout ou rien.
func _preleve(cout: Dictionary) -> bool:
	for o: String in cout:
		if _stock(o) < cout[o]:
			return false
	for o: String in cout:
		var reste: int = cout[o]
		for sid: int in monde.structures.coffres_autour(poste):
			if reste > 0:
				reste = Inventaire.retirer(monde.structures.pieces[sid]["contenu"], o, reste)
				monde.actions.conteneur_change("s:%d" % sid)
	return true


func gagner_xp(n: float) -> void:
	xp += n
	var besoin := 20.0 * pow(niveau, 1.4)
	if xp >= besoin and niveau < NIVEAU_MAX:
		xp -= besoin
		niveau += 1
		monde.entites.synchro_blob(self)
		crier("fier")
