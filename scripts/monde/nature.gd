class_name Nature
extends Node3D
## Arbres, rochers et plantes. L'hôte décide de ce qui est récolté, tout le monde l'affiche.

const BLOC := 64.0
const CASE := 8.0

const SOLIDE := 2             # blocs autour d'un joueur où les troncs arrêtent vraiment
const LOIN_BLOC := 128.0      # les forêts lointaines se dessinent par carrés plus grands

var monde: Monde
var gen: Generateur
var vides := {}        # identifiant -> jour où ça repousse
var _degats := {}
var _grille := {}      # case -> identifiants
var _blocs := {}       # bloc de 64 m -> identifiants
var _affichage := {}   # identifiant -> [MultiMesh, indice, centre]
var _formes := {}      # identifiant -> CollisionShape3D
var _corps := {}       # bloc -> corps solide
var _groupes := {}     # bloc -> noeuds affichés
var _lointains := {}   # identifiant -> [MultiMesh, indice, centre, hauteur]
var _file: Array[Vector2i] = []
var _ici := Vector2i(99999, 0)
var _t := 0.0


func construire(m: Monde) -> void:
	monde = m
	gen = m.gen
	for i in gen.nat_type.size():
		if gen.nat_type[i] != "":      # sinon une ville a pris sa place
			_ranger(i)
	if not monde.headless:
		_planter_au_loin()


func _ranger(i: int) -> void:
	var p := gen.nat_pos[i]
	var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	if not _grille.has(c):
		_grille[c] = PackedInt32Array()
	_grille[c].append(i)
	var b := _bloc(p)
	if not _blocs.has(b):
		_blocs[b] = PackedInt32Array()
	_blocs[b].append(i)


func _bloc(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / BLOC), floori(p.z / BLOC))


func _process(delta: float) -> void:
	_t -= delta
	if gen == null:
		return
	if _t <= 0.0:
		_t = 0.25
		_solidifier()
		var cam := get_viewport().get_camera_3d()
		if cam and not monde.headless:
			_suivre(cam.global_position)
	# Quelques morceaux de forêt par image, les plus proches d'abord
	for k in mini(3, _file.size()):
		_afficher(_file.pop_front())


## Les troncs et les rochers ne sont solides qu'autour des joueurs.
func _solidifier() -> void:
	var voulus := {}
	for j in monde.entites.joueurs():
		if multiplayer.is_server() or j.local:
			var c := _bloc(j.global_position)
			for z in range(-SOLIDE, SOLIDE + 1):
				for x in range(-SOLIDE, SOLIDE + 1):
					voulus[c + Vector2i(x, z)] = true
	for b: Vector2i in voulus:
		if not _corps.has(b):
			_creer_corps(b)
	for b: Vector2i in _corps.keys():
		if not voulus.has(b):
			if _corps[b]:
				_corps[b].queue_free()
			_corps.erase(b)
			for i in _blocs.get(b, PackedInt32Array()):
				_formes.erase(i)


## Rend tout solide autour d'un point avant d'y poser un joueur.
func preparer(p: Vector3) -> void:
	var c := _bloc(p)
	for z in range(-1, 2):
		for x in range(-1, 2):
			if not _corps.has(c + Vector2i(x, z)):
				_creer_corps(c + Vector2i(x, z))


func _creer_corps(b: Vector2i) -> void:
	_corps[b] = null
	if not _blocs.has(b):
		return
	var corps := StaticBody3D.new()
	corps.collision_layer = 1
	corps.collision_mask = 0
	for i in _blocs[b]:
		_solide(i, corps)
	add_child(corps)
	_corps[b] = corps


func _solide(i: int, corps: Node3D) -> void:
	var def: Dictionary = DB.NATURE[gen.nat_type[i]]
	if not def.has("rayon"):
		return
	var forme := CollisionShape3D.new()
	if def["outil"] == "bois":
		var cyl := CylinderShape3D.new()
		cyl.radius = def["rayon"] * gen.nat_ech[i]
		cyl.height = 6.0
		forme.shape = cyl
		forme.position = gen.nat_pos[i] + Vector3(0, 2.5, 0)
	else:
		var sph := SphereShape3D.new()
		sph.radius = def["rayon"] * gen.nat_ech[i]
		forme.shape = sph
		forme.position = gen.nat_pos[i] + Vector3(0, 0.3, 0)
	forme.disabled = vides.has(i)
	corps.add_child(forme)
	_formes[i] = forme


func portee() -> float:
	return 420.0 * Reglages.distance_vue()


## Tient à jour les blocs dessinés en détail autour de la caméra.
func _suivre(oeil: Vector3) -> void:
	var c := _bloc(oeil)
	if c == _ici:
		return
	_ici = c
	var r := ceili(portee() / BLOC)
	for b: Vector2i in _groupes.keys():
		if Vector2(b - c).length() > r + 1.5:
			_oublier(b)
	_file.clear()
	for z in range(-r, r + 1):
		for x in range(-r, r + 1):
			var b := c + Vector2i(x, z)
			if Vector2(x, z).length() <= r + 0.5 and _blocs.has(b) and not _groupes.has(b):
				_file.append(b)
	_file.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())


## Dessine tout de suite ce qui entoure un point (pendant un chargement).
func tout_afficher(p: Vector3) -> void:
	if monde.headless:
		return
	_ici = Vector2i(99999, 0)
	_suivre(p)
	while not _file.is_empty():
		_afficher(_file.pop_front())


func _oublier(b: Vector2i) -> void:
	for n: Node in _groupes[b]:
		n.queue_free()
	_groupes.erase(b)
	for i in _blocs.get(b, PackedInt32Array()):
		_affichage.erase(i)


func _afficher(b: Vector2i) -> void:
	if _groupes.has(b):
		return
	_groupes[b] = []
	var par_modele := {}
	for i in _blocs.get(b, PackedInt32Array()):
		var n := gen.nat_modele[i]
		if not par_modele.has(n):
			par_modele[n] = PackedInt32Array()
		par_modele[n].append(i)
	for n: String in par_modele:
		_creer_groupe(b, n, par_modele[n])


func _creer_groupe(b: Vector2i, modele: String, ids: PackedInt32Array) -> void:
	var centre := Vector3((b.x + 0.5) * BLOC, 0, (b.y + 0.5) * BLOC)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.maille(modele)
	mm.instance_count = ids.size()
	for k in ids.size():
		_affichage[ids[k]] = [mm, k, centre]
		if vides.has(ids[k]):
			_montrer(ids[k], false)
		else:
			mm.set_instance_transform(k, _transform(ids[k], centre))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = centre
	var grand: bool = DB.NATURE[gen.nat_type[ids[0]]].has("rayon")
	mi.visibility_range_end = portee() if grand else 110.0 * Reglages.distance_vue()
	mi.visibility_range_end_margin = 20.0
	if not grand:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_groupes[b].append(mi)


## Silhouettes des forêts lointaines : très légères, elles couvrent toute la carte.
func _planter_au_loin() -> void:
	var lots := {}
	for i in gen.nat_type.size():
		if gen.nat_type[i] != "arbre" or gen.nat_modele[i].begins_with("nature/"):
			continue
		var p := gen.nat_pos[i]
		var conifere := gen.nat_modele[i].begins_with("foret/tree-4") or gen.nat_modele[i].begins_with("foret/tree-5")
		var cle := [Vector2i(floori(p.x / LOIN_BLOC), floori(p.z / LOIN_BLOC)), conifere]
		if not lots.has(cle):
			lots[cle] = PackedInt32Array()
		lots[cle].append(i)
	for cle: Array in lots:
		var ids: PackedInt32Array = lots[cle]
		var centre := Vector3((cle[0].x + 0.5) * LOIN_BLOC, 0, (cle[0].y + 0.5) * LOIN_BLOC)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Modeles.silhouette(cle[1])
		mm.instance_count = ids.size()
		for k in ids.size():
			var i := ids[k]
			var nom := gen.nat_modele[i]
			var h := Modeles.maille(nom.get_slice("@", 0)).get_aabb().size.y
			_lointains[i] = [mm, k, centre, h]
			mm.set_instance_transform(k, _au_loin(i))
			var c := Color(0.085, 0.135, 0.050) if cle[1] else Color(0.150, 0.190, 0.060)
			if nom.ends_with("@neige"):
				c = Color(0.42, 0.48, 0.50)
			elif nom.ends_with("@marais"):
				c = Color(0.085, 0.100, 0.045)
			mm.set_instance_color(k, c * (0.85 + (i * 7 % 10) * 0.03))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = centre
		mi.visibility_range_begin = portee() * 0.93
		mi.visibility_range_end = 1500.0 * Reglages.distance_vue()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _au_loin(i: int) -> Transform3D:
	var a: Array = _lointains[i]
	return Transform3D(Basis(Vector3.UP, gen.nat_rot[i]).scaled(Vector3.ONE * gen.nat_ech[i] * a[3]), gen.nat_pos[i] - a[2])


# --- Éditeur ---

func ajouter(type: String, modele: String, p: Vector3, rot: float, ech: float) -> int:
	gen.nat_type.append(type)
	gen.nat_modele.append(modele)
	gen.nat_pos.append(p)
	gen.nat_rot.append(rot)
	gen.nat_ech.append(ech)
	var i := gen.nat_type.size() - 1
	_ranger(i)
	return i


## Identifiants des ressources dans un rectangle.
func dans(r: Rect2) -> PackedInt32Array:
	var l := PackedInt32Array()
	for z in range(floori(r.position.y / BLOC), floori(r.end.y / BLOC) + 1):
		for x in range(floori(r.position.x / BLOC), floori(r.end.x / BLOC) + 1):
			for i in _blocs.get(Vector2i(x, z), PackedInt32Array()):
				if r.has_point(Vector2(gen.nat_pos[i].x, gen.nat_pos[i].z)):
					l.append(i)
	return l


## Des ressources ont disparu de la carte : on refait le tri et l'affichage.
func retrier() -> void:
	for b: Vector2i in _groupes.keys():
		_oublier(b)
	for i: int in _lointains:
		if gen.nat_type[i] == "":
			_lointains[i][0].set_instance_transform(_lointains[i][1], Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -90, 0)))
	_grille.clear()
	_blocs.clear()
	for i in gen.nat_type.size():
		if gen.nat_type[i] != "":
			_ranger(i)
	_ici = Vector2i(99999, 0)


## Refait l'affichage des blocs touchés par une retouche.
func redessiner(r: Rect2) -> void:
	for z in range(floori(r.position.y / BLOC), floori(r.end.y / BLOC) + 1):
		for x in range(floori(r.position.x / BLOC), floori(r.end.x / BLOC) + 1):
			var b := Vector2i(x, z)
			if _groupes.has(b):
				_oublier(b)
				_afficher(b)
			for i in _blocs.get(b, PackedInt32Array()):
				if _lointains.has(i):
					_montrer(i, not vides.has(i))


## Le terrain a changé en pleine partie : tri, affichage et troncs solides sont refaits dans cette zone.
func refaire(r: Rect2) -> void:
	retrier()
	redessiner(r)
	for b: Vector2i in _corps.keys():
		if r.intersects(Rect2(Vector2(b) * BLOC, Vector2.ONE * BLOC)):
			if _corps[b]:
				_corps[b].queue_free()
			_corps.erase(b)
			for i in _blocs.get(b, PackedInt32Array()):
				_formes.erase(i)
	_t = 0.0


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
	if randf() < def.get("graines", 0.0):
		butin[["graines_legumes", "graines_ble", "graines_mais", "graines_citrouille"].pick_random()] = 1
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
		if i >= gen.nat_type.size():
			continue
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
	if _lointains.has(i):
		var a: Array = _lointains[i]
		a[0].set_instance_transform(a[1], _au_loin(i) if visible_ else Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -90, 0)))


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
