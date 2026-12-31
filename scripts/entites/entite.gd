class_name Entite
extends CharacterBody3D
## Base de tout ce qui bouge. L'hôte simule, les autres joueurs affichent.

const ETATS := ["repos", "marche", "course", "recul", "vise", "mort", "mange", "accroupi", "nage", "assis", "roulade", "dort", "travaille", "porte", "porte_eau"]
const EN_BOUCLE := ["gauche", "droite", "salut"]
const GRAVITE := 22.0
# Vitesse au sol (m/s) pour laquelle les pas des personnages sont animés
const PAS_MARCHE := 1.45
const PAS_COURSE := 3.8

var monde: Monde
var eid := 0
var genre := ""
var donnees := {}
var nom := ""
var pv := 100.0
var pv_max := 100.0
var etat := "repos"
var mort := false

var modele: Node3D
var anim: AnimationPlayer
var clips := {}            # état -> nom de l'animation
var _cible_pos := Vector3.ZERO
var _cible_rot := 0.0
var _anim_action := 0.0
var _clip := ""
var _vitesse := Vector3.ZERO      # déplacement réel, lissé, pour caler les pas
var _avant := Vector3.INF
var taille := 1.8
var foulees := [PAS_MARCHE, PAS_COURSE]
var posture: Posture
var recul := Vector3.ZERO         # poussée reçue, côté hôte
var sonne := 0.0                  # secondes à rester étourdi, côté hôte
var entrave := 0.0                # secondes à avancer au ralenti (barbelés), côté hôte
var assomme := 0.0                # secondes à rester au sol, inconscient (voir Assommades)
var poches = null                 # côté hôte : ce qu'il a sur lui, tiré au sort la première fois qu'on l'assomme
var valeur_poches := 0
var porteur := 0                 # eid du joueur qui le porte
# Prisonnier d'un joueur (voir Captifs) : survivants et zombies seulement
var captif := false
var rancune := ""                # côté hôte : le joueur qui l'a raté en voulant l'assommer ; il se bat contre lui jusqu'à la mort
var noue := false                # ligoté : il ne se libérera pas en reprenant connaissance
var place := -1                  # poteau ou cellule où il est, -1 = nulle part
var eveil := 0.0                 # secondes avant qu'il ne reprenne connaissance, s'il n'est pas ligoté
var pas_cales := false            # vrai si les pas suivent la vitesse réelle


## Appelé juste après la création, chez tout le monde.
func initialiser() -> void:
	pass


func simule() -> bool:
	return multiplayer.is_server()


func charger_modele(chemin: String, dimension: float, axe := Vector3.AXIS_Y) -> void:
	modele = Modeles.scene(chemin)
	add_child(modele)
	var b := Modeles.boite(modele)
	modele.scale *= dimension / maxf(b.size[axe], 0.01)
	anim = modele.find_child("AnimationPlayer", true, false)
	if anim:
		anim.playback_default_blend_time = 0.18
		# Seules les allures tournent en boucle ; un coup ou un geste ne se joue qu'une fois.
		for cle: String in clips:
			if anim.has_animation(clips[cle]):
				var boucle: bool = cle in ETATS and cle != "mort" or cle in EN_BOUCLE
				anim.get_animation(clips[cle]).loop_mode = Animation.LOOP_LINEAR if boucle else Animation.LOOP_NONE


func capsule(rayon: float, hauteur: float) -> void:
	var c := CollisionShape3D.new()
	var f := CapsuleShape3D.new()
	f.radius = rayon
	f.height = maxf(hauteur, rayon * 2.0)
	c.shape = f
	c.position.y = f.height / 2.0
	add_child(c)
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.5


func placer(p: Vector3, rot := 0.0) -> void:
	position = p
	rotation.y = rot
	_cible_pos = p
	_cible_rot = rot


## Reçoit une position du réseau.
func recevoir(p: Vector3, rot: float, e: int) -> void:
	_cible_pos = p
	_cible_rot = rot
	etat = ETATS[e & 15]


## État envoyé sur le réseau : un octet.
func code_etat() -> int:
	return maxi(ETATS.find(etat), 0)


func mesurer_vitesse(delta: float) -> void:
	if _avant != Vector3.INF and delta > 0.0:
		var v := (position - _avant) / delta
		_vitesse = _vitesse.lerp(v if v.length() < 15.0 else Vector3.ZERO, 1.0 - exp(-14.0 * delta))
	_avant = position
	_marquer_pas(delta)


## Poussière ou éclaboussures sous les pieds de tout ce qui court près de la caméra.
var _foulee := 0.0
func _marquer_pas(delta: float) -> void:
	var allure := Vector2(_vitesse.x, _vitesse.z).length()
	var eau := position.y < -0.1
	if monde.headless or mort or allure < 0.4:
		return
	_foulee -= allure * delta
	if _foulee > 0.0:
		return
	_foulee = enjambee(allure)
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position) < 900.0:
		if allure >= 4.0 or (eau and allure > 0.8):
			monde.effets.pas(global_position, eau, 0.25)
		bruit_de_pas(allure)


## Mètres entre deux pas, à cette vitesse.
static func enjambee(allure: float) -> float:
	return 0.55 + allure * 0.2


## Le bruit du pied, selon ce qu'il foule. Les bêtes, les blobs et les véhicules n'en font pas.
func bruit_de_pas(allure: float) -> void:
	if genre in ["animal", "blob", "vehicule", "sac"]:
		return
	Sons.jouer(sol_foule(), global_position, 28.0, -6.0 if allure < 2.2 else (-3.0 if allure < 4.3 else 0.0))


func sol_foule() -> String:
	var p := global_position
	if p.y < -0.1 and p.y > -3.0 and monde.gen.hauteur(p.x, p.z) < -0.1:
		return "pas_eau"
	var ecart := p.y - monde.gen.hauteur(p.x, p.z)
	if ecart > 0.35:              # un plancher, un toit, un pont
		return "pas_bois"
	if ecart < -1.5 or monde.gen.route_en(p.x, p.z) > 0.5:      # une grotte, une route
		return "pas_dur"
	return {"neige": "pas_neige", "desert": "pas_sable", "marais": "pas_boue", "ruine": "pas_dur"}.get(monde.gen.milieu_en(p.x, p.z), "pas")


func suivre_reseau(delta: float) -> void:
	if position.distance_squared_to(_cible_pos) > 100.0:
		position = _cible_pos
	position = position.lerp(_cible_pos, 1.0 - exp(-14.0 * delta))
	rotation.y = lerp_angle(rotation.y, _cible_rot, 1.0 - exp(-14.0 * delta))


func animer(delta: float) -> void:
	if anim == null:
		return
	mesurer_vitesse(delta)
	_anim_action -= delta
	if _anim_action > 0.0 and etat != "mort":
		anim.speed_scale = 1.0
		return
	if pas_cales:
		var ref: float = foulees[1 if etat == "course" else 0]
		var allure := Vector2(_vitesse.x, _vitesse.z).length()
		anim.speed_scale = clampf(allure * 1.8 / (ref * taille), 0.5, 1.8) if etat in ["marche", "course", "porte", "porte_eau"] else 1.0
	var c: String = clips.get(etat, clips.get("repos", ""))
	if c != _clip and anim.has_animation(c):
		_clip = c
		anim.play(c)


## Geste demandé par l'hôte ("attaque", "touche"...). Les personnages en ont de plus fins.
func geste(cle: String, vitesse := 1.0) -> void:
	action(clips.get(cle, ""), vitesse)


## Coup encaissé : le corps part dans le sens de la poussée puis revient.
func encaisser(dir: Vector3, force: float) -> void:
	var d := dir.rotated(Vector3.UP, -rotation.y)
	if posture and posture.active:
		posture.cogner(d, force)
	elif modele:
		var tw := create_tween()
		tw.tween_property(modele, "rotation", Vector3(d.z, 0, -d.x) * 0.16 * force, 0.06)
		tw.tween_property(modele, "rotation", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func creer_posture() -> void:
	var sq: Skeleton3D = modele.find_child("Skeleton3D", true, false)
	if sq:
		posture = Posture.new()
		sq.add_child(posture)


## Animation ponctuelle (attaque, coup reçu...).
func action(clip: String, vitesse := 1.0) -> void:
	if anim and anim.has_animation(clip):
		anim.stop(true)
		anim.play(clip, 0.1, vitesse)
		_clip = ""
		_anim_action = anim.get_animation(clip).length / vitesse


# --- Finesse selon la distance ---

const PORTEE_CORPS := 170.0       # plus loin, le brouillard et la taille le rendent invisible
const PORTEE_OMBRE := 40.0

var _ecran: VisibleOnScreenNotifier3D
var _os: Skeleton3D
var _pieces: Array[GeometryInstance3D] = []
var _ombre := true
var _ombre_corps: MeshInstance3D  # une seule ombre pour tous les morceaux du corps
var _fige := false                # personne ne le voit : son corps n'est plus animé
var _espace_pose := 0.0               # secondes entre deux poses, 0 = à chaque image
var _retard := 0.0


## À partir d'ici, c'est le jeu et non le moteur qui fait avancer l'animation : au loin elle coûte moins.
func menager(largeur: float, hauteur: float) -> void:
	if monde.headless:            # sans image, l'animation reste celle du moteur
		return
	if anim:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_os = modele.find_child("Skeleton3D", true, false) if modele else null
	if _os:
		_os.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	_ecran = VisibleOnScreenNotifier3D.new()
	_ecran.aabb = AABB(Vector3(-largeur, -0.5, -largeur), Vector3(largeur * 2.0, hauteur + 1.0, largeur * 2.0))
	add_child(_ecran)
	if _os:
		_ombre_corps = OmbreCorps.poser(_os)
	for mi: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			_pieces.append(mi)
		if mi.visibility_range_end == 0.0:
			mi.visibility_range_end = PORTEE_CORPS


## Règle la finesse de l'animation et des ombres selon la distance de la caméra (voir Entites).
func detailler(d: float, cache := false) -> void:
	if _ecran == null:
		return
	if modele:
		modele.visible = not cache
	# Un corps à terre finit toujours sa chute : on s'y fie pour le ramasser
	_fige = not mort and (cache or d > PORTEE_CORPS or not _ecran.is_on_screen())
	_espace_pose = 0.0 if d < 25.0 else (0.04 if d < 60.0 else 0.1)
	var o := d < PORTEE_OMBRE
	if o != _ombre:
		_ombre = o
		if _ombre_corps:
			_ombre_corps.visible = o
		for mi in _pieces:
			if is_instance_valid(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if o else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Vrai quand il est temps de recalculer la pose ; `_retard` dit alors combien de temps rattraper.
func _pose_due(delta: float) -> bool:
	_retard = minf(_retard + delta, 0.5)
	return not _fige and _retard >= _espace_pose


func _process(delta: float) -> void:
	if _ecran == null or anim == null or not _pose_due(delta):
		return
	anim.advance(_retard)
	if _os:
		_os.advance(_retard)
	_retard = 0.0


# --- Côté hôte ---

func blesser(_degats: float, _source: Entite, _infos := {}) -> void:
	pass


## Emporté sans corde : il finit par revenir à lui. Côté hôte.
func revenir_a_soi(delta: float) -> void:
	if captif and not noue and eveil > 0.0 and simule():
		eveil -= delta
		if eveil <= 0.0:
			monde.captifs.reveiller(self)


## Chez tout le monde : il s'écroule.
func coucher(duree: float) -> void:
	assomme = duree
	etat = "mort"
	_anim_action = 0.0
	velocity = Vector3.ZERO
	collision_layer = 0


const LACHE := 45.0              # distance à laquelle il renonce à sa rancune

## Celui dont il veut la peau, ou null. Il l'oublie s'il est mort, enfermé ou trop loin.
func adversaire() -> Joueur:
	if rancune == "":
		return null
	var j := monde.entites.joueur_par_id(rancune)
	if j == null or j.mort or j.en_cage or j.protege() or global_position.distance_to(j.global_position) > LACHE:
		rancune = ""
		return null
	return j


## Au sol, inconscient. Vrai tant que ça dure ; à appeler avant toute autre chose dans la simulation.
func gesir(delta: float) -> bool:
	if assomme <= 0.0 or mort:
		return false
	etat = "mort"
	if not simule():
		assomme = maxf(assomme - delta, 0.01)       # c'est l'hôte qui le réveille
		suivre_reseau(delta)
		se_montrer(delta)
		return true
	assomme = maxf(assomme - delta, 0.0)
	avancer(global_position, 0.0, delta)
	se_montrer(delta)
	if assomme <= 0.0:
		monde.assommades.reveiller(self)
	return true


## Son apparence à chaque image.
func se_montrer(delta: float) -> void:
	animer(delta)


## Étourdi : il titube sur place. Vrai tant que ça dure.
func etourdi(delta: float) -> bool:
	if sonne <= 0.0:
		return false
	sonne -= delta
	etat = "repos"
	avancer(global_position, 0.0, delta)
	return true


func tourner_vers(dir: Vector3, delta: float, vitesse := 8.0) -> void:
	if Vector2(dir.x, dir.z).length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(vitesse * delta, 0.0, 1.0))


func avant() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


## Déplacement des créatures : avance, évite les obstacles simples, colle au sol.
var _evite := 0.0
var _t_evite := 0.0
var _contourne := 0.0     # temps pendant lequel on évite aussi les créatures et les rochers bas
var _cote := 1.0
var bloque := 0.0          # secondes passées sans réussir à avancer

func avancer(vers: Vector3, vitesse: float, delta: float) -> void:
	if entrave > 0.0:
		entrave -= delta
		vitesse *= 0.3
	var dir := vers - global_position
	dir.y = 0
	var d := dir.length()
	if d > 0.2 and vitesse > 0.0:
		dir /= d
		_t_evite -= delta
		_contourne -= delta
		if bloque > 0.3 and collision_mask & 8:
			_contourne = 1.2      # une créature immobile ou un rocher bas est pile sur le chemin
		if _t_evite <= 0.0:
			_t_evite = 0.25
			_evite = _angle_libre(dir, minf(d, 2.2))
			if bloque > 0.9 and _peut_contourner():
				# Toujours coincé : un vrai pas de côté, une fois à gauche, une fois à droite
				_t_evite = 0.8
				_cote = -_cote
				_evite = _cote * randf_range(1.2, 2.3)
		dir = dir.rotated(Vector3.UP, _evite)
		tourner_vers(dir, delta)
		velocity.x = dir.x * vitesse
		velocity.z = dir.z * vitesse
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	velocity += recul
	recul *= exp(-7.0 * delta)
	velocity.y -= GRAVITE * delta
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	var ancien := global_position
	move_and_slide()
	if global_position.y < -0.9:       # flotte au lieu de couler
		global_position.y = -0.9
		velocity.y = 0.0
	if global_position.y < monde.gen.hauteur(global_position.x, global_position.z) - 1.5:
		global_position.y = monde.gen.hauteur(global_position.x, global_position.z) + 0.2
	if vitesse > 0.0 and d > 0.6:
		var fait := Vector2(global_position.x - ancien.x, global_position.z - ancien.z).length()
		bloque = bloque + delta if fait < vitesse * delta * 0.3 else maxf(bloque - delta * 2.0, 0.0)
	else:
		bloque = 0.0


func _peut_contourner() -> bool:
	return true


func _angle_libre(dir: Vector3, distance: float) -> float:
	var espace := get_world_3d().direct_space_state
	var de := global_position + Vector3.UP * (0.7 if _contourne <= 0.0 else 0.35)
	var masque := 1 | 2
	var sauf: Array[RID] = []
	if _contourne > 0.0:
		masque |= 8
		sauf.append(get_rid())
		var proie = get("_cible")
		if is_instance_valid(proie):
			sauf.append(proie.get_rid())
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		if signf(a) != signf(_evite) and absf(_evite) > 0.1 and absf(a) > 0.1:
			a = -a     # garde le même côté pour ne pas hésiter
		var q := PhysicsRayQueryParameters3D.create(de, de + dir.rotated(Vector3.UP, a) * distance, masque, sauf)
		var r := espace.intersect_ray(q)
		if r.is_empty() or r["normal"].y > 0.6:
			return a
	return 0.0


## Accroupi, un joueur disparaît derrière un muret ou une caisse.
func voit(cible: Entite) -> bool:
	var haut := 0.7 if cible is Joueur and cible.accroupi else 1.2
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.3, cible.global_position + Vector3.UP * haut, 1 | 2)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Un coup ne traverse ni les murs, ni les portes, ni les planchers.
func atteint(cible: Entite) -> bool:
	if cible.place >= 0 and monde.captifs.au_poteau(cible):       # le poteau dans son dos ne le protège pas
		return true
	if cible is Joueur and cible.vehicule:
		return true
	var haut := 0.6 if cible is Joueur and cible.accroupi else minf(cible.taille * 0.55, 1.0)
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, cible.global_position + Vector3.UP * haut, 1 | 2)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
