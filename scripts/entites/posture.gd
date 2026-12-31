class_name Posture
extends SkeletonModifier3D
## Retouche la pose après l'animation : jambes pliées, buste penché, regard, mains guidées, réaction aux coups.
## Les pieds restent là où l'animation les a posés, ce sont les genoux qui se plient.
## Repère du squelette : X à gauche, -Y vers l'avant, Z vers le haut.

const SQUELETTE := {
	"Body": ["Body"], "Abdomen": ["Abdomen"], "Torso": ["Torso"], "Chest": ["Chest", "Torso"], "Neck": ["Neck"], "Head": ["Head"],
	"BrasL": ["UpperArm.L"], "AvantL": ["LowerArm.L"], "MainL": ["Wrist.L", "Palm.L"],
	"BrasR": ["UpperArm.R"], "AvantR": ["LowerArm.R"], "MainR": ["Wrist.R", "Palm.R"],
	"CuisseL": ["UpperLeg.L"], "TibiaL": ["LowerLeg.L"], "PiedL": ["Foot.L"],
	"CuisseR": ["UpperLeg.R"], "TibiaR": ["LowerLeg.R"], "PiedR": ["Foot.R"],
}

const PHALANGES := [0.0, 0.96, 0.9, 0.8]
const PAUME := Vector3(0, 0.128, -0.042)          # milieu du manche tenu, vu du poignet

var bas := 0.0             # 0 debout, 1 accroupi
var avance := 0.0          # inclinaison du corps vers l'avant (radians)
var cote := 0.0            # inclinaison sur le côté
var buste := 0.0           # dos penché vers l'avant
var torsion := 0.0         # épaule droite en avant si positif
var tete := Vector2.ZERO   # regard : x vers le bas, y sur le côté
var penche_tete := 0.0     # tête inclinée sur l'épaule
var jambes := true         # faux : on laisse les jambes à l'animation (nage)

## Mains guidées : {poids, pos, axe, arete}, en mètres dans le repère de Gestes. Vide = animation seule.
var droite := {}
var gauche := {}
var gauche_sur_objet := 0.0        # si > 0, la main gauche tient l'objet à cette distance de la droite
var objet_axe := Vector3(-0.837, -0.547, 0.0)      # axe et tranchant de l'objet, vus de la main droite
var objet_arete := Vector3(-0.547, 0.837, 0.0)
var face_devant := false
var objet_origine := PAUME         # origine du modèle, vue du poignet droit
## Main gauche : "" empoigne le manche, "dessous" soutient un fût, "poignee" prend une seconde poignée, "barre" un arceau en travers.
var appui_mode := ""
var appui_haut := 0.0              # hauteur de l'appui au-dessus de l'axe du modèle
var serre_droite := 0.0            # doigts refermés sur l'objet tenu, de 0 à 1
var serre_gauche := 0.0
var gauche_axe := Vector3.UP
var gauche_arete := Vector3.RIGHT

## Assis sur un véhicule : {bassin, dos, mains: [gauche, droite], pieds: [gauche, droit]}, en mètres dans son repère. Vide = debout.
var conduite := {}

var _os := {}
var _doigts := {"L": [], "R": []}         # [os, pli quand la main est fermée]
var _pouce := {"L": -1, "R": -1}
var _metre := 0.01
var _choc := Vector3.ZERO          # avance, côté, torsion
var _elan := Vector3.ZERO


func _ready() -> void:
	var sq := get_skeleton()
	for n: String in SQUELETTE:
		_os[n] = -1
		for nom: String in SQUELETTE[n]:
			if _os[n] < 0:
				_os[n] = sq.find_bone(nom)
	for c: String in _doigts:
		for n: String in ["Index", "Middle", "Ring", "Pinky"]:
			for k in PHALANGES.size():
				var i := sq.find_bone("%s%d.%s" % [n, k + 1, c])
				if i >= 0:
					_doigts[c].append([i, PHALANGES[k]])
		for k in 2:
			var i := sq.find_bone("Thumb%d.%s" % [k + 2, c])
			if i >= 0:
				_doigts[c].append([i, 0.6])
		_pouce[c] = sq.find_bone("Thumb1." + c)
	active = not _os.values().has(-1)
	if active:
		_metre = sq.get_meta("metre", sq.get_bone_global_rest(_os["Head"]).origin.z / 1.5555)


## Coup reçu : direction de la poussée dans le repère du personnage (z devant, x à gauche).
func cogner(dir: Vector3, force: float) -> void:
	_elan += Vector3(dir.z, dir.x, -dir.x * 0.8 + randf_range(-0.4, 0.4)) * force * 7.0
	_elan = _elan.limit_length(14.0)


func _process_modification_with_delta(delta: float) -> void:
	var sq := get_skeleton()
	if sq == null:
		return
	var dt := minf(delta, 0.03)
	_elan += (-_choc * 130.0 - _elan * 13.0) * dt
	_choc += _elan * dt
	if not conduite.is_empty():
		_asseoir(sq)
		return
	var pieds := {}
	for c: String in ["L", "R"]:
		pieds[c] = sq.get_bone_global_pose(_os["Pied" + c]).origin
	var corps := sq.get_bone_global_pose(_os["Body"])
	corps.basis = Basis(Vector3.RIGHT, avance + _choc.x * 0.25) * Basis(Vector3.UP, cote + _choc.y * 0.3) * corps.basis
	corps.origin += (Vector3(0, 0.09, -0.36) * bas + Vector3(_choc.y, -_choc.x, 0) * 0.12) * _metre
	sq.set_bone_global_pose(_os["Body"], corps)
	if jambes:
		for c: String in pieds:
			_deux_os(sq, "Cuisse" + c, "Tibia" + c, "Pied" + c, pieds[c], Vector3(0, -0.8, 0) * (0.3 + bas), false)
	var dos := 0.6 * bas + buste + _choc.x * 0.7
	var tour := torsion + _choc.z * 0.5
	var flanc := Basis(Vector3.UP, _choc.y * 0.35)
	_tourner(sq, "Abdomen", Basis(Vector3.BACK, tour * 0.45) * flanc * Basis(Vector3.RIGHT, dos * 0.6))
	_tourner(sq, "Torso", Basis(Vector3.BACK, tour * 0.55) * Basis(Vector3.RIGHT, dos * 0.4))
	# La tête compense le buste pour continuer à regarder devant
	var cou := -0.5 * bas - avance * 0.7 - buste * 0.6 + tete.x + _choc.x * 0.5
	var r := Basis(Vector3.BACK, (tete.y - torsion * 0.8) * 0.5) * Basis(Vector3.UP, penche_tete * 0.5) * Basis(Vector3.RIGHT, cou * 0.5)
	_tourner(sq, "Neck", r)
	_tourner(sq, "Head", r)
	_bras(sq)
	if serre_droite > 0.0:
		_fermer(sq, "R", serre_droite)
	var appuie: float = droite.get("poids", 0.0) if gauche_sur_objet > 0.0 else 0.0
	if serre_gauche > 0.0 or appuie > 0.0:
		_fermer(sq, "L", maxf(serre_gauche, appuie * (0.6 if appui_mode == "dessous" else 1.0)))


## Le bassin sur la selle, les mains au guidon, les pieds sur les pédales ou le plancher.
func _asseoir(sq: Skeleton3D) -> void:
	var dos: float = conduite["dos"]
	var corps := sq.get_bone_global_pose(_os["Body"])
	corps.basis = Basis(Vector3.RIGHT, dos * 0.45 + _choc.x * 0.2) * Basis(Vector3.UP, _choc.y * 0.2) * corps.basis
	corps.origin = _vers_os(conduite["bassin"] * Vector3(-1, 1, 1)) * _metre
	sq.set_bone_global_pose(_os["Body"], corps)
	_tourner(sq, "Abdomen", Basis(Vector3.RIGHT, dos * 0.35))
	_tourner(sq, "Torso", Basis(Vector3.RIGHT, dos * 0.2 + _choc.x * 0.4))
	var r := Basis(Vector3.BACK, tete.y * 0.5) * Basis(Vector3.RIGHT, (tete.x - dos * 0.85) * 0.5)
	_tourner(sq, "Neck", r)
	_tourner(sq, "Head", r)
	for i in 2:
		var c := "L" if i == 0 else "R"
		var ext := 1.0 if i == 0 else -1.0
		var pied: Vector3 = _vers_os(conduite["pieds"][i] * Vector3(-1, 1, 1)) * _metre
		_deux_os(sq, "Cuisse" + c, "Tibia" + c, "Pied" + c, pied, Vector3(0.12 * ext, -1.6, 0.5), false)
		var p := sq.get_bone_global_pose(_os["Pied" + c])
		p.origin = pied
		p.basis = sq.get_bone_global_rest(_os["Pied" + c]).basis
		sq.set_bone_global_pose(_os["Pied" + c], p)
		var main: Vector3 = _vers_os(conduite["mains"][i] * Vector3(-1, 1, 1)) * _metre
		_deux_os(sq, "Bras" + c, "Avant" + c, "Main" + c, main, Vector3(0.55 * ext, 0.25, -0.7), true)
		# Paume sur la poignée, doigts refermés dessus
		var m := sq.get_bone_global_pose(_os["Main" + c])
		var y := Vector3(0, -1.0, -0.25).normalized()
		var z := Vector3(0, -0.25, 1.0).normalized()       # la paume regarde vers le bas
		m.basis = Basis(y.cross(z), y, z).scaled_local(m.basis.get_scale())
		sq.set_bone_global_pose(_os["Main" + c], m)
		_fermer(sq, c, 1.0)


## Referme les doigts autour d'un manche posé en travers de la paume, le pouce par-dessus.
## Dans le repère de la main : doigts vers +Y, paume vers -Z, pouce vers -X à droite et +X à gauche.
func _fermer(sq: Skeleton3D, c: String, force: float) -> void:
	for d: Array in _doigts[c]:
		sq.set_bone_pose_rotation(d[0], sq.get_bone_rest(d[0]).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, -d[1] * force))
	var pouce: int = _pouce[c]
	if pouce >= 0:
		var r := Quaternion(Vector3.UP, (-1.15 if c == "R" else 1.15) * force)
		sq.set_bone_pose_rotation(pouce, r * sq.get_bone_rest(pouce).basis.get_rotation_quaternion())


## Où se place un objet dans la main droite : le manche traverse la paume, un canon part dans l'axe du bras.
static func dans_la_main(id: String, mi: MeshInstance3D) -> Transform3D:
	var o: Dictionary = DB.OBJETS[id]
	if o.get("prise", "") == "arc":           # main gauche
		return Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), PAUME)
	if id == "tronconneuse":                  # poignée arrière, tenue comme une valise
		var b := Basis(Vector3.FORWARD, Vector3.DOWN, Vector3.LEFT)
		return Transform3D(b, PAUME - b * Vector3(0, 0.098, -0.19))
	if o.has("prise"):
		return Transform3D(Basis(Vector3.FORWARD, Vector3.LEFT, Vector3.UP), PAUME + Vector3(-0.015, 0, 0))
	if o["type"] in ["outil", "arme"] or id in ["couteau_lancer", "tomahawk", "javelot"]:
		# Pointés vers l'avant et un peu vers le haut
		return Transform3D(Basis(Vector3.BACK, 1.85), PAUME)
	# Le reste se tient par le milieu, le haut du côté du pouce
	var pose := Basis(Vector3.BACK, PI / 2)
	var b := mi.mesh.get_aabb()
	var centre := pose * (mi.basis * b.get_center())
	return Transform3D(pose, Vector3(PAUME.x, PAUME.y, -0.025 - epaisseur(mi)) - centre)


## Demi-épaisseur d'un objet tenu, en mètres.
static func epaisseur(mi: MeshInstance3D) -> float:
	var t := mi.mesh.get_aabb().size * mi.basis.get_scale()
	return clampf(minf(t.x, t.z) * 0.5, 0.012, 0.12)


func _bras(sq: Skeleton3D) -> void:
	if droite.get("poids", 0.0) <= 0.01 and gauche.get("poids", 0.0) <= 0.01:
		return
	# Les gestes suivent le buste : on applique ce qu'il a bougé depuis sa pose neutre
	var torse: int = _os["Chest"]
	var cadre := sq.get_bone_global_pose(torse) * sq.get_bone_global_rest(torse).affine_inverse()
	cadre.basis = cadre.basis.orthonormalized()
	if face_devant:
		# Visée : les mains restent devant même si les épaules sont de profil
		var pivot := sq.get_bone_global_pose(torse).origin
		cadre.basis = Basis(Vector3.BACK, -torsion) * cadre.basis
		cadre.origin = pivot - cadre.basis * sq.get_bone_global_rest(torse).origin
	if droite.get("poids", 0.0) > 0.01:
		_guider(sq, "R", droite, cadre, objet_axe, objet_arete)
		if gauche_sur_objet > 0.0:
			var main := sq.get_bone_global_pose(_os["MainR"])
			var axe := main.basis.orthonormalized() * objet_axe
			var cadre_main := main.basis.orthonormalized()
			var haut := cadre_main * objet_arete
			var epaule := sq.get_bone_global_pose(_os["BrasL"]).origin
			var coude := sq.get_bone_global_pose(_os["AvantL"]).origin
			var portee := (epaule.distance_to(coude) + coude.distance_to(sq.get_bone_global_pose(_os["MainL"]).origin)) * 0.985
			var paume: Basis
			var but: Vector3
			for k in 8:
				var recule := 1.0 - 0.09 * k      # trop loin pour le bras : la main se rapproche de l'autre
				var prise := main.origin + (cadre_main * objet_origine + axe * gauche_sur_objet * recule + haut * appui_haut) * _metre
				paume = _paume_gauche(axe, haut, (prise - epaule).normalized())
				but = prise - paume * PAUME * _metre
				if but.distance_to(epaule) < portee or not appui_mode in ["", "dessous"]:
					break
			var ici := sq.get_bone_global_pose(_os["MainL"])
			_deux_os(sq, "BrasL", "AvantL", "MainL", ici.origin.lerp(but, droite["poids"]), Vector3(0.6, 0.2, -0.9), true)
			var g := sq.get_bone_global_pose(_os["MainL"])
			g.basis = Basis(g.basis.get_rotation_quaternion().slerp(paume.get_rotation_quaternion(), droite["poids"])).scaled_local(g.basis.get_scale())
			sq.set_bone_global_pose(_os["MainL"], g)
	if gauche.get("poids", 0.0) > 0.01:
		_guider(sq, "L", gauche, cadre, gauche_axe, gauche_arete)


## Orientation de la main gauche sur l'objet : pouce vers x, doigts vers y, paume vers -z.
func _paume_gauche(axe: Vector3, haut: Vector3, bras: Vector3) -> Basis:
	var x := axe
	var y := bras                     # par défaut, les doigts prolongent le bras autour du manche
	match appui_mode:
		"dessous":
			y = bras * 0.35 + axe.cross(haut)
		"poignee":
			x = haut
			y = axe - haut.cross(axe) * 0.35
		"barre":
			x = axe.cross(haut)
			y = axe - haut * 0.4
	y = (y - x * y.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _guider(sq: Skeleton3D, c: String, g: Dictionary, cadre: Transform3D, axe: Vector3, arete: Vector3) -> void:
	var poids: float = g["poids"]
	var but := cadre * (_vers_os(g["pos"]) * _metre)
	var main: int = _os["Main" + c]
	var ici := sq.get_bone_global_pose(main)
	var pole := Vector3(0.7 if c == "L" else -0.7, 0.35, -0.7)
	_deux_os(sq, "Bras" + c, "Avant" + c, "Main" + c, ici.origin.lerp(but, poids), pole, true)
	if g.has("axe"):
		var p := sq.get_bone_global_pose(main)
		var ech := p.basis.get_scale()
		var voulu := _repere(cadre.basis * _vers_os(g["axe"]), cadre.basis * _vers_os(g["arete"])) * _repere(axe, arete).transposed()
		var q := p.basis.get_rotation_quaternion().slerp(voulu.get_rotation_quaternion(), poids)
		p.basis = Basis(q).scaled_local(ech)
		sq.set_bone_global_pose(main, p)


static func _vers_os(v: Vector3) -> Vector3:
	return Vector3(-v.x, -v.z, v.y)


## Repère droit dont le premier axe est `a` et le second le plus proche possible de `b`.
static func _repere(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var z := x.cross(b)
	z = z.normalized() if z.length() > 0.001 else x.cross(Vector3(0.3, 0.5, 0.8)).normalized()
	return Basis(x, z.cross(x), z)


func _tourner(sq: Skeleton3D, os: String, r: Basis) -> void:
	var p := sq.get_bone_global_pose(_os[os])
	p.basis = r * p.basis
	sq.set_bone_global_pose(_os[os], p)


## Plie deux os (cuisse et tibia, bras et avant-bras) pour que leur bout atteigne la cible.
func _deux_os(sq: Skeleton3D, haut_: String, bas_: String, bout_: String, cible: Vector3, pole: Vector3, attache: bool) -> void:
	var haut: int = _os[haut_]
	var bas_os: int = _os[bas_]
	var ph := sq.get_bone_global_pose(haut)
	var racine := ph.origin
	var pli := sq.get_bone_global_pose(bas_os).origin
	var l1 := racine.distance_to(pli)
	var l2 := sq.get_bone_global_rest(bas_os).origin.distance_to(sq.get_bone_global_rest(_os[bout_]).origin)
	var vers := cible - racine
	var d := clampf(vers.length(), absf(l1 - l2) * 1.05, (l1 + l2) * 0.999)
	if d < 0.00001:
		return
	var axe := vers.normalized()
	var devant := (pli - racine).normalized() * (0.4 if attache else 1.0) + pole
	devant = (devant - axe * devant.dot(axe)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var but := racine + axe * a + devant * sqrt(maxf(l1 * l1 - a * a, 0.0))
	ph.basis = Basis(Quaternion((pli - racine).normalized(), (but - racine).normalized())) * ph.basis
	sq.set_bone_global_pose(haut, ph)
	var pt := sq.get_bone_global_pose(bas_os)
	var direction := pt.basis.y
	if attache:
		direction = sq.get_bone_global_pose(_os[bout_]).origin - pt.origin
	pt.basis = Basis(Quaternion(direction.normalized(), (racine + axe * d - pt.origin).normalized())) * pt.basis
	sq.set_bone_global_pose(bas_os, pt)
