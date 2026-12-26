class_name Trainee
extends MeshInstance3D
## Voile clair laissé par une arme pendant un coup.

const DUREE := 0.13

var _points := []          # [instant, garde, pointe]
var _t := 0.0


func _ready() -> void:
	top_level = true
	mesh = ImmediateMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat


func ajouter(garde: Vector3, pointe: Vector3) -> void:
	_points.append([_t, garde, pointe])


func _process(delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	if _points.is_empty():
		return
	_t += delta
	while not _points.is_empty() and _t - _points[0][0] > DUREE:
		_points.pop_front()
	var im := mesh as ImmediateMesh
	im.clear_surfaces()
	if _points.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p: Array in _points:
		var a: float = 1.0 - (_t - p[0]) / DUREE
		im.surface_set_color(Color(1, 1, 1, 0.0))
		im.surface_add_vertex(p[1])
		im.surface_set_color(Color(1, 1, 1, 0.38 * a))
		im.surface_add_vertex(p[2])
	im.surface_end()
