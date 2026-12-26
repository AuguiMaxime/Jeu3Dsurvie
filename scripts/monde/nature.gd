class_name Nature
extends Node3D
## Arbres, rochers et plantes. L'hôte décide de ce qui est récolté, tout le monde l'affiche.

const BLOC := 64.0
const CASE := 8.0

var monde: Monde
var gen: Generateur
var vides := {}        # identifiant -> jour où ça repousse
var _degats := {}
var _grille := {}      # case -> identifiants
var _affichage := {}   # identifiant -> [MultiMesh, indice]
var _formes := {}      # identifiant -> [CollisionShape3D]


func construire(m: Monde) -> void:
	monde = m
	gen = m.gen
	var groupes := {}
	var corps := {}
	for i in gen.nat_type.size():
		if gen.nat_type[i] == "":
			continue      # la ville a pris sa place
		var p := gen.nat_pos[i]
		var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
		if not _grille.has(c):
			_grille[c] = PackedInt32Array()
		_grille[c].append(i)
		var b := Vector2i(floori(p.x / BLOC), floori(p.z / BLOC))
		var cle := [b, gen.nat_modele[i]]
		if not groupes.has(cle):
			groupes[cle] = PackedInt32Array()
		groupes[cle].append(i)
		var def: Dictionary = DB.NATURE[gen.nat_type[i]]
		if def.has("rayon"):
			if not corps.has(b):
				var nouveau := StaticBody3D.new()
				nouveau.collision_layer = 1
				nouveau.collision_mask = 0
				corps[b] = nouveau
			var forme := CollisionShape3D.new()
			if def["outil"] == "bois":
				var cyl := CylinderShape3D.new()
				cyl.radius = def["rayon"] * gen.nat_ech[i]
				cyl.height = 6.0
				forme.shape = cyl
				forme.position = p + Vector3(0, 2.5, 0)
			else:
				var sph := SphereShape3D.new()
				sph.radius = def["rayon"] * gen.nat_ech[i]
				forme.shape = sph
				forme.position = p + Vector3(0, 0.3, 0)
			corps[b].add_child(forme)
			_formes[i] = forme
	for b in corps:
		add_child(corps[b])
	if DisplayServer.get_name() == "headless":
		return
	for cle in groupes:
		_creer_groupe(cle[0], cle[1], groupes[cle])


func _creer_groupe(b: Vector2i, modele: String, ids: PackedInt32Array) -> void:
	var centre := Vector3((b.x + 0.5) * BLOC, 0, (b.y + 0.5) * BLOC)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.maille(modele)
	mm.instance_count = ids.size()
	for k in ids.size():
		mm.set_instance_transform(k, _transform(ids[k], centre))
		_affichage[ids[k]] = [mm, k, centre]
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = centre
	var grand: bool = DB.NATURE[gen.nat_type[ids[0]]].has("rayon")
	var portee := (420.0 if grand else 110.0) * Reglages.distance_vue()
	mi.visibility_range_end = portee
	mi.visibility_range_end_margin = 20.0
	if not grand:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _transform(i: int, centre: Vector3) -> Transform3D:
	var e := gen.nat_ech[i]
	return Transform3D(Basis(Vector3.UP, gen.nat_rot[i]).scaled(Vector3.ONE * e), gen.nat_pos[i] - centre)


## Ressources disponibles autour d'un point, éventuellement filtrées par types.
func autour(p: Vector3, rayon: float, types := []) -> Array[int]:
	var r: Array[int] = []
	var x0 := floori((p.x - rayon) / CASE)
	var x1 := floori((p.x + rayon) / CASE)
	for z in range(floori((p.z - rayon) / CASE), floori((p.z + rayon) / CASE) + 1):
		for x in range(x0, x1 + 1):
			for i: int in _grille.get(Vector2i(x, z), PackedInt32Array()):
				if vides.has(i) or (not types.is_empty() and not gen.nat_type[i] in types):
					continue
				var q := gen.nat_pos[i]
				if Vector2(q.x - p.x, q.z - p.z).length_squared() < rayon * rayon:
					r.append(i)
	return r


## Meilleure ressource devant le joueur. main = vrai pour ce qui se ramasse.
func visee(p: Vector3, dir: Vector3, portee: float, main: bool) -> int:
	var meilleur := -1
	var note_min := INF
	var d2 := Vector2(dir.x, dir.z).normalized()
	for i in autour(p, portee + 1.6):
		var def: Dictionary = DB.NATURE[gen.nat_type[i]]
		if (def["outil"] == "main") != main:
			continue
		var q := gen.nat_pos[i]
		if absf(q.y - p.y) > 3.0:
			continue
		var v := Vector2(q.x - p.x, q.z - p.z)
		var dist: float = v.length() - def.get("rayon", 0.0) * gen.nat_ech[i]
		var angle := absf(d2.angle_to(v)) if v.length() > 0.7 else 0.0
		if dist > portee or angle > (1.2 if main else 0.8):
			continue
		var note := dist + angle * 1.5
		if note < note_min:
			note_min = note
			meilleur = i
	return meilleur


# --- Côté hôte ---

## Frappe une ressource. Renvoie le butin obtenu (vide si elle tient encore).
func frapper(i: int, puissance: float, origine: Vector3) -> Dictionary:
	if vides.has(i):
		return {}
	_degats[i] = _degats.get(i, 0.0) + puissance
	var def: Dictionary = DB.NATURE[gen.nat_type[i]]
	if _degats[i] < def["pv"] * gen.nat_ech[i]:
		_secouer.rpc(i, origine)
		return {}
	return recolter(i, origine)


func recolter(i: int, origine := Vector3.ZERO) -> Dictionary:
	if vides.has(i):
		return {}
	var def: Dictionary = DB.NATURE[gen.nat_type[i]]
	_degats.erase(i)
	_vider.rpc(i, monde.ciel.jour + monde.ciel.heure / 24.0 + def["repousse"], origine)
	var butin := {}
	for o: String in def["butin"]:
		var n := randi_range(def["butin"][o][0], def["butin"][o][1])
		if n > 0:
			butin[o] = n
	return butin


func verifier_repousse() -> void:
	var t: float = monde.ciel.jour + monde.ciel.heure / 24.0
	var prets := PackedInt32Array()
	for i: int in vides:
		if vides[i] <= t and not monde.structures.proche(gen.nat_pos[i], 5.0) and not monde.joueur_proche(gen.nat_pos[i], 25.0):
			prets.append(i)
	if not prets.is_empty():
		_repousser.rpc(prets)


# --- Affichage chez tout le monde ---

func charger(etat: Dictionary) -> void:
	for i: int in etat:
		vides[i] = etat[i]
		_montrer(i, false)


@rpc("authority", "call_local", "reliable")
func _vider(i: int, retour: float, origine: Vector3) -> void:
	if not monde.charge:
		return
	vides[i] = retour
	_montrer(i, false)
	if monde.headless:
		return
	var type := gen.nat_type[i]
	if type.begins_with("arbre"):
		_chute(i, origine)
	elif DB.NATURE[type]["outil"] == "roche":
		monde.effets.eclats(gen.nat_pos[i] + Vector3.UP * 0.6, Color(0.5, 0.5, 0.5), 24)
		Sons.jouer("roche_cassee", gen.nat_pos[i])


@rpc("authority", "call_local", "reliable")
func _repousser(ids: PackedInt32Array) -> void:
	if not monde.charge:
		return
	for i in ids:
		vides.erase(i)
		_montrer(i, true)


@rpc("authority", "call_local", "unreliable")
func _secouer(i: int, origine: Vector3) -> void:
	if not monde.charge:
		return
	if monde.headless:
		return
	var bois := gen.nat_type[i].begins_with("arbre")
	# Les morceaux sautent de l'endroit touché, vers celui qui frappe
	var vers := origine - gen.nat_pos[i]
	vers.y = 0.0
	vers = vers.normalized()
	var rayon: float = DB.NATURE[gen.nat_type[i]].get("rayon", 0.3) * gen.nat_ech[i]
	var point := gen.nat_pos[i] + vers * (rayon if bois else rayon * 1.3 + 0.1) + Vector3.UP * (1.1 if bois else 0.8)
	var saut := (vers + Vector3.UP * 0.7).normalized()
	if bois:
		monde.effets.eclats(point, Color(0.72, 0.52, 0.3), 11, saut, Vector3(0.05, 0.02, 0.13))
		if gen.nat_type[i] == "arbre":
			monde.effets.nuage(gen.nat_pos[i] + Vector3.UP * 3.6, Color(0.25, 0.38, 0.17, 0.9), 9, 0.13, Vector3.DOWN, 1.4, 1.8)
	else:
		monde.effets.eclats(point, Color(0.55, 0.55, 0.55), 9, saut, Vector3(0.06, 0.05, 0.07))
		monde.effets.eclats(point, Color(1.0, 0.8, 0.4), 5, saut, Vector3(0.015, 0.015, 0.06))
		monde.effets.nuage(point, Color(0.6, 0.58, 0.54, 0.45), 5, 0.4, vers, 0.8, 0.8)
	_vibrer(i, -vers)
	Sons.jouer("coup_bois" if bois else "coup_pierre", gen.nat_pos[i])


## L'arbre ou le rocher frémit sous le coup.
func _vibrer(i: int, dir: Vector3) -> void:
	if not _affichage.has(i):
		return
	var a: Array = _affichage[i]
	var base := _transform(i, a[2])
	var axe := Vector3.UP.cross(dir)
	if axe.length() < 0.1:
		return
	axe = axe.normalized()
	create_tween().tween_method(func(t: float):
		if not vides.has(i):
			var angle := sin(t * 28.0) * 0.022 * (1.0 - t / 0.45)
			a[0].set_instance_transform(a[1], Transform3D(Basis(axe, angle) * base.basis, base.origin)), 0.0, 0.45, 0.45)


func _montrer(i: int, visible_: bool) -> void:
	if _formes.has(i):
		_formes[i].set_deferred("disabled", not visible_)
	if _affichage.has(i):
		var a: Array = _affichage[i]
		var t := _transform(i, a[2])
		if not visible_:
			t.basis = Basis().scaled(Vector3.ONE * 0.0001)
			t.origin.y -= 50.0
		a[0].set_instance_transform(a[1], t)


## L'arbre coupé bascule à l'opposé du bûcheron, puis disparaît.
func _chute(i: int, origine: Vector3) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = gen.nat_pos[i]
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.maille(gen.nat_modele[i])
	mi.rotation.y = gen.nat_rot[i]
	mi.scale = Vector3.ONE * gen.nat_ech[i]
	pivot.add_child(mi)
	var dir := gen.nat_pos[i] - origine
	dir.y = 0
	var axe := Vector3.UP.cross(dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD).normalized()
	Sons.jouer("arbre_tombe", gen.nat_pos[i], 80.0)
	var tw := create_tween()
	tw.tween_method(func(a: float): pivot.basis = Basis(axe, a), 0.0, PI / 2 * 0.95, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		for k in 4:
			monde.effets.nuage(gen.nat_pos[i] + dir.normalized() * (1.2 + k * 1.4) + Vector3.UP * 0.3, Color(0.5, 0.45, 0.34, 0.45), 6, 1.1, Vector3.UP, 1.6, 1.5)
		monde.effets.eclats(gen.nat_pos[i] + dir.normalized() * 4.0 + Vector3.UP * 0.5, Color(0.25, 0.38, 0.17), 30, Vector3.UP, Vector3(0.1, 0.02, 0.1))
		if monde.local:
			monde.local.secouer(0.035 * clampf(1.0 - monde.local.global_position.distance_to(gen.nat_pos[i]) / 25.0, 0.0, 1.0)))
	tw.tween_interval(0.7)
	tw.tween_property(pivot, "position:y", pivot.position.y - 3.0, 1.0)
	tw.tween_callback(pivot.queue_free)
