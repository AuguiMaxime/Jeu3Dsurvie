class_name Projectile
extends Node3D
## Flèche, carreau, roquette, grenade, couteau, mine... L'hôte décide des dégâts, les autres affichent.

const MASQUE := 1 | 2 | 8 | Blob.COUCHE

var monde: Monde
var num := 0
var objet := ""
var arme := ""
var vitesse := Vector3.ZERO
var chute := 9.0
var tireur := 0
var degats := 0.0
var souffle := 1.0         # chez l'hôte : un lanceur rare fait exploser plus fort
var reprend := false        # se ramasse une fois planté
var dort := false           # posé : ne bouge plus
var _def := {}
var _age := 0.0
var _corps: Node3D
var _tourne := 0.0
var _meche := -1.0          # secondes de mèche, -1 = agit au choc
var _finie := false
var _veille := 0.0
var _trainee: CPUParticles3D


func _ready() -> void:
	_def = DB.OBJETS[objet]
	_meche = _def.get("meche", 0.0)
	if _meche <= 0.0:
		_meche = -1.0
	var mi := Modeles.objet(objet, 0.85 if objet == "fleche" else (0.45 if objet == "carreau" else 0.0))
	_corps = Node3D.new()
	add_child(_corps)
	_corps.add_child(mi)
	if _def["type"] == "jet" and not _def.has("piege"):
		_corps.rotation.x = PI / 2       # ces objets pointent vers le haut, on les couche vers l'avant
	if objet in ["couteau_lancer", "tomahawk"] or (_meche > 0.0 and not _def.has("piege")) or objet == "molotov":
		_tourne = 15.0 if objet in ["couteau_lancer", "tomahawk"] else 8.0
	if monde.headless:
		return
	if objet in ["roquette", "fleche_feu", "molotov", "obus"]:
		_trainee = monde.effets.sillage(objet != "roquette" and objet != "obus")
		add_child(_trainee)


## Déjà en place au chargement (une mine de la sauvegarde).
func endormir() -> void:
	dort = true
	_finie = true
	_age = 10.0


func sauter_dans(delai: float) -> void:
	_finie = false
	_def = _def.duplicate()
	_def.erase("piege")
	_meche = _age + delai


func _physics_process(delta: float) -> void:
	_age += delta
	if _meche > 0.0 and not _finie and _age > _meche:
		_finie = true
		if _def.has("fumee") and not monde.headless:
			monde.effets.fumee(global_position, _def["fumee"][0], _def["fumee"][1])
		if multiplayer.is_server() and not _def.has("piege"):
			monde.combat.meche_finie(self)
	if dort:
		_posee(delta)
		return
	if _age > 8.0 and _meche < 0.0:
		queue_free()
		return
	vitesse.y -= chute * delta
	var fin := global_position + vitesse * delta
	var lui = monde.entites.liste.get(tireur) as Joueur
	var q := PhysicsRayQueryParameters3D.create(global_position, fin, MASQUE | (4 if monde.pvp else 0), [lui.get_rid()] if lui else [])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if vitesse.length() > 0.3 and not _def.has("piege"):
		look_at(global_position + vitesse, Vector3.UP if absf(vitesse.normalized().y) < 0.99 else Vector3.RIGHT, true)
	_corps.rotate_object_local(Vector3.RIGHT, _tourne * delta)
	if r.is_empty():
		global_position = fin
		if global_position.y < -0.1 and monde.gen.hauteur(fin.x, fin.z) < -0.3 and _meche < 0.0 and not _def.has("explosion"):
			monde.effets.pas(global_position, true, 0.8)       # perdu dans l'eau
			queue_free()
		return
	if _meche > 0.0:
		_rebondir(r)
	else:
		_frapper(r)


func _rebondir(r: Dictionary) -> void:
	var n: Vector3 = r["normal"]
	global_position = r["position"] + n * 0.05
	var choc := vitesse.length()
	vitesse = vitesse.bounce(n) * (0.36 if not _def.has("piege") else 0.05)
	_tourne = choc * 0.8
	if choc > 2.0:
		Sons.varier("rebond_" + objet, "rebond", global_position, 25.0)
	if n.y > 0.6 and vitesse.length() < 1.1:
		dort = true
		rotation = Vector3(0, rotation.y, 0)
		_corps.rotation = Vector3(0, 0, 0 if _def.has("piege") or objet == "leurre" else PI / 2)


func _frapper(r: Dictionary) -> void:
	var p: Vector3 = r["position"]
	var e = r["collider"] as Entite
	global_position = p
	if multiplayer.is_server():
		monde.combat.arrivee(self, p, e)
	if _def.has("explosion") or _def.has("brasier"):
		queue_free()
		return
	if not e:
		Sons.varier("planter_" + objet, "fleche_plantee", p, 30.0)
		if not monde.headless:
			monde.effets.impact_balle(p, r["normal"], 0.5)
	if not reprend:
		if e or objet == "pierre":
			queue_free()
			return
	elif e:
		# Tombe au pied de sa victime
		p = e.global_position
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p - Vector3.UP * 3.0, 1 | 2)
		var sol := get_world_3d().direct_space_state.intersect_ray(q)
		global_position = sol["position"] if not sol.is_empty() else p
		look_at(global_position + Vector3(randf_range(-0.6, 0.6), -1.0, randf_range(-0.6, 0.6)), Vector3.RIGHT, true)
	_corps.rotation = Vector3(PI / 2 if _def["type"] == "jet" else 0.0, 0, 0)
	_corps.position.z = -0.12
	dort = true
	_age = 0.0


func _posee(delta: float) -> void:
	_veille -= delta
	if _def.has("leurre") and _finie:
		_corps.rotation.z = sin(_age * 70.0) * 0.12
		if _veille <= 0.0:
			Sons.varier("leurre", "clic", global_position, 60.0)
	if _veille > 0.0:
		return
	_veille = 0.15 if _def.has("piege") else 0.4
	var duree := 90.0 if reprend else 12.0
	if _def.has("leurre"):
		duree = _def["leurre"][1] + _def["meche"]
	elif _def.has("fumee"):
		duree = _def["fumee"][1] + _def["meche"]
	elif _def.has("explosion"):
		duree = INF
	if _age > duree:
		queue_free()
	elif multiplayer.is_server():
		if _def.has("piege") and _finie:
			if monde.combat.declenche_mine(self, _def["piege"]):
				monde.combat.meche_finie(self)
		elif reprend:
			monde.combat.ramasser(self)
