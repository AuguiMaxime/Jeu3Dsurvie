class_name Fleche
extends Node3D
## Flèche en vol. L'hôte décide de l'impact, les autres ne font qu'afficher.

var monde: Monde
var vitesse := Vector3.ZERO
var tireur := 0
var degats := 30.0
var _vie := 0.0
var _plantee := false


func _ready() -> void:
	var mi := Modeles.objet("fleche", 0.85)
	add_child(mi)


func _physics_process(delta: float) -> void:
	_vie += delta
	if _vie > 12.0 or (not _plantee and _vie > 5.0):
		queue_free()
	if _plantee:
		return
	vitesse.y -= 9.0 * delta
	var fin := global_position + vitesse * delta
	var j = monde.entites.liste.get(tireur)
	var q := PhysicsRayQueryParameters3D.create(global_position, fin, 1 | 2 | 8 | Blob.COUCHE, [j.get_rid()] if j else [])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	look_at(fin, Vector3.UP if absf(vitesse.normalized().y) < 0.99 else Vector3.RIGHT, true)
	if r.is_empty():
		global_position = fin
		return
	global_position = r["position"]
	_plantee = true
	_vie = 0.0
	var e = r["collider"]
	if e is Entite:
		if multiplayer.is_server() and j:
			monde.actions._impact(j, e, degats)
		queue_free()
	else:
		Sons.jouer("fleche_plantee", global_position)
