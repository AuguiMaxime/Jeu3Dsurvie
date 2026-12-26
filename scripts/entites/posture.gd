class_name Posture
extends SkeletonModifier3D
## Retouche la pose après l'animation : jambes pliées, buste penché, tête tournée vers le regard.
## Les pieds restent là où l'animation les a posés, ce sont les genoux qui se plient.
## Repère du squelette : X sur le côté, -Y vers l'avant, Z vers le haut, 1 unité = 100 m.

const DESCENTE := 0.0036   # baisse du bassin quand on est complètement accroupi

var bas := 0.0             # 0 debout, 1 accroupi
var avance := 0.0          # inclinaison du corps vers l'avant (radians)
var cote := 0.0            # inclinaison sur le côté
var buste := 0.0           # buste qui suit la visée, vers l'avant
var tete := Vector2.ZERO   # regard : x vers le bas, y sur le côté

var _os := {}


func _ready() -> void:
	var sq := get_skeleton()
	for n in ["Body", "Abdomen", "Torso", "Neck", "Head", "UpperLeg.L", "LowerLeg.L", "Foot.L", "UpperLeg.R", "LowerLeg.R", "Foot.R"]:
		_os[n] = sq.find_bone(n)


func _process_modification_with_delta(_delta: float) -> void:
	var sq := get_skeleton()
	if sq == null or _os.values().has(-1):
		return
	var pieds := {}
	for c: String in ["L", "R"]:
		pieds[c] = sq.get_bone_global_pose(_os["Foot." + c]).origin
	var corps := sq.get_bone_global_pose(_os["Body"])
	corps.basis = Basis(Vector3.RIGHT, avance) * Basis(Vector3.UP, cote) * corps.basis
	corps.origin += Vector3(0, 0.0009, -DESCENTE) * bas
	sq.set_bone_global_pose(_os["Body"], corps)
	for c: String in pieds:
		_plier(sq, c, pieds[c])
	_tourner(sq, "Abdomen", Basis(Vector3.RIGHT, 0.38 * bas + buste * 0.5))
	_tourner(sq, "Torso", Basis(Vector3.RIGHT, 0.22 * bas + buste * 0.5))
	# La tête compense le buste pour continuer à regarder devant
	var cou := -0.5 * bas - avance * 0.7 + tete.x
	_tourner(sq, "Neck", Basis(Vector3.BACK, tete.y * 0.4) * Basis(Vector3.RIGHT, cou * 0.5))
	_tourner(sq, "Head", Basis(Vector3.BACK, tete.y * 0.6) * Basis(Vector3.RIGHT, cou * 0.5))


func _tourner(sq: Skeleton3D, os: String, r: Basis) -> void:
	var p := sq.get_bone_global_pose(_os[os])
	p.basis = r * p.basis
	sq.set_bone_global_pose(_os[os], p)


## Place le genou pour que la jambe relie la hanche au pied.
func _plier(sq: Skeleton3D, c: String, pied: Vector3) -> void:
	var haut: int = _os["UpperLeg." + c]
	var tibia: int = _os["LowerLeg." + c]
	var ph := sq.get_bone_global_pose(haut)
	var hanche := ph.origin
	var genou := sq.get_bone_global_pose(tibia).origin
	var l1 := hanche.distance_to(genou)
	var repos := sq.get_bone_global_rest(tibia).origin
	var l2 := repos.distance_to(sq.get_bone_global_rest(_os["Foot." + c]).origin)
	var vers := pied - hanche
	var d := clampf(vers.length(), absf(l1 - l2) * 1.05, (l1 + l2) * 0.999)
	if d < 0.00001:
		return
	var axe := vers.normalized()
	var devant := (genou - hanche).normalized() + Vector3(0, -0.8, 0) * (0.3 + bas)
	devant = (devant - axe * devant.dot(axe)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var cible := hanche + axe * a + devant * sqrt(maxf(l1 * l1 - a * a, 0.0))
	ph.basis = Basis(Quaternion((genou - hanche).normalized(), (cible - hanche).normalized())) * ph.basis
	sq.set_bone_global_pose(haut, ph)
	var pt := sq.get_bone_global_pose(tibia)
	var fin := hanche + axe * d
	pt.basis = Basis(Quaternion(pt.basis.y.normalized(), (fin - pt.origin).normalized())) * pt.basis
	sq.set_bone_global_pose(tibia, pt)
