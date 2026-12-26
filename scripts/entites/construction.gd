class_name Construction
extends Node3D
## Mode construction du joueur local : fantôme vert ou rouge, rotation, pose, démolition.

var joueur: Joueur
var type := ""
var demolition := false
var _fantome: MeshInstance3D
var _rot := 0.0
var _pose := {}
var _attente := 0.0
var _vert: StandardMaterial3D
var _rouge: StandardMaterial3D


func _ready() -> void:
	top_level = true
	_vert = _mat(Color(0.3, 1.0, 0.45, 0.45))
	_rouge = _mat(Color(1.0, 0.25, 0.2, 0.45))
	_fantome = MeshInstance3D.new()
	_fantome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantome.visible = false
	add_child(_fantome)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func active() -> bool:
	return type != "" or demolition


func commencer(t: String) -> void:
	if joueur.vehicule:
		joueur.monde.interface.message("Descends d'abord pour construire.")
		return
	type = t
	demolition = false
	_fantome.mesh = Pieces.obtenir(t)["maille"]
	_fantome.visible = true
	joueur.monde.interface.aide_construction(DB.CONSTRUCTIONS[t]["nom"])


func demolir() -> void:
	type = ""
	demolition = true
	_fantome.visible = false
	joueur.monde.interface.aide_construction("Démolition")


func arreter() -> void:
	if not active():
		return
	type = ""
	demolition = false
	_fantome.visible = false
	joueur.monde.interface.aide_construction("")


func maj(delta: float) -> void:
	_attente -= delta
	joueur.monde.interface.invite({})
	if Input.is_action_just_pressed("viser"):
		arreter()
		return
	if demolition:
		_maj_demolition()
		return
	if Input.is_action_just_pressed("tourner"):
		_rot += PI / 2 if DB.CONSTRUCTIONS[type]["accroche"] in ["toit", "escalier", "mur"] else PI / 8
	var cam := joueur.camera
	var de := cam.global_position
	var vers := -cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(de, de + vers * 13.0, 1 | 2, [joueur.get_rid()])
	var r := joueur.get_world_3d().direct_space_state.intersect_ray(q)
	var p: Vector3 = r["position"] if not r.is_empty() else de + vers * 8.0
	if r.is_empty() and DB.CONSTRUCTIONS[type]["accroche"] in ["libre", "fondation"]:
		p.y = joueur.monde.gen.hauteur(p.x, p.z)
	_pose = joueur.monde.structures.accrocher(type, p, joueur.lacet * float(DB.CONSTRUCTIONS[type]["accroche"] in ["libre", "fondation"]) + _rot)
	_fantome.global_transform = _pose["t"]
	_fantome.material_override = _vert if _pose["ok"] else _rouge
	if Input.is_action_pressed("frapper") and _attente <= 0.0:
		_attente = 0.35
		if _pose["ok"]:
			joueur.monde.actions.construire.rpc_id(1, type, _pose["t"])
		else:
			joueur.monde.interface.message("Impossible de poser ici.")


func _maj_demolition() -> void:
	if not Input.is_action_just_pressed("frapper"):
		return
	var cam := joueur.camera
	var de := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(de, de - cam.global_basis.z * 12.0, 1 | 2, [joueur.get_rid()])
	var r := joueur.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and r["collider"].has_meta("sid"):
		joueur.monde.actions.demolir.rpc_id(1, r["collider"].get_meta("sid"))
