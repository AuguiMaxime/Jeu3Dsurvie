class_name Assise
extends Posture
## Posture d'un habitant : la même que tout le monde, plus la position assise.

var assis := 0.0           # 0 debout, 1 assis
var grosse_tete := 1.0     # un enfant n'est pas un adulte en petit


func _process_modification_with_delta(delta: float) -> void:
	var sq := get_skeleton()
	if sq and grosse_tete != 1.0:
		sq.set_bone_pose_scale(_os["Head"], Vector3.ONE * grosse_tete)
	# Rien à corriger pour qui marche ou se tient droit : une ville entière doit rester légère
	if sq == null or (assis < 0.01 and droite.is_empty() and tete.length() < 0.01 and _elan.length() < 0.02 and _choc.length() < 0.01):
		return
	super(delta)
	if assis < 0.01:
		return
	var corps := sq.get_bone_global_pose(_os["Body"])
	corps.origin += Vector3(0, 0.04, -0.43) * assis * _metre
	sq.set_bone_global_pose(_os["Body"], corps)
	for c: String in ["L", "R"]:
		var pose := sq.get_bone_global_rest(_os["Pied" + c])
		pose.origin += Vector3(0, -0.40, 0) * _metre
		var pied := sq.get_bone_global_pose(_os["Pied" + c]).interpolate_with(pose, assis)
		_deux_os(sq, "Cuisse" + c, "Tibia" + c, "Pied" + c, pied.origin, Vector3(0, -0.8, 0.5), false)
		sq.set_bone_global_pose(_os["Pied" + c], pied)
	_tourner(sq, "Abdomen", Basis(Vector3.RIGHT, 0.1 * assis))
