class_name Pieges
extends Node
## Les pièges de la base : l'hôte surveille ce qui marche dedans, tout le monde voit le mécanisme.
## Réglages : clé "piege" de DB.CONSTRUCTIONS. Un piège n'attrape jamais un joueur, ses bêtes ou un habitant.
## Une construction "detendu" a servi : elle attend qu'un joueur la retende.

const TIC := 0.1
const COUCHE := 128              # couche physique à part : on marche dessus, seule la démolition la vise
const SOLIDES := ["pieux", "balancier", "fougasse"]
const LEVE := -1.75              # angle du tronc prêt à tomber
const FERME := 1.25              # angle des mâchoires refermées

var monde: Monde
var _t := 0.0
var _repos := {}                 # sid -> secondes avant de pouvoir agir à nouveau
var _partis := {}                # sid -> vrai : déclenché, l'effet arrive


## Vrai si les créatures passent dessus au lieu de buter contre.
static func traversable(type: String) -> bool:
	return DB.CONSTRUCTIONS[type].has("piege") and not type in SOLIDES


static func a_retendre(s: Dictionary) -> bool:
	return s.get("detendu", false)


## Pièces mobiles, ajoutées au socle fixe.
static func installer(s: Dictionary, corps: Node3D) -> void:
	match s["type"]:
		"machoires":
			for k in 2:
				var m := _mobile("#machoire", corps, "Machoire%d" % k)
				m.rotation.y = k * PI
		"balancier":
			var t := _mobile("#balancier_tronc", corps, "Tronc")
			t.position.y = Pieces.PIVOT
			t.rotation.x = LEVE


static func _mobile(piece: String, corps: Node3D, nom: String) -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = Pieces.obtenir(piece)["maille"]
	m.name = nom
	corps.add_child(m)
	return m


# ============================================================ Côté hôte

func _physics_process(delta: float) -> void:
	if not monde.charge or not multiplayer.is_server():
		return
	_t += delta
	if _t < TIC:
		return
	var passe := _t
	_t = 0.0
	var proies: Array[Entite] = []
	var pieces := monde.structures.pieces
	for sid: int in pieces.keys():
		if not pieces.has(sid):
			_repos.erase(sid)
			continue
		var s: Dictionary = pieces[sid]
		var def: Dictionary = DB.CONSTRUCTIONS[s["type"]].get("piege", {})
		if def.is_empty() or a_retendre(s) or _partis.has(sid):
			continue
		if proies.is_empty():
			proies = _proies()
			if proies.is_empty():
				return
		var pret: float = _repos.get(sid, 0.0) - passe
		_repos[sid] = pret
		if pret > 0.0 and not def.has("entrave"):
			continue
		var pris := _dedans(s["t"], def, proies, s.get("par", ""))
		if pris.is_empty():
			continue
		if def.has("entrave"):
			for e in pris:
				e.entrave = maxf(e.entrave, 0.35)
			if pret > 0.0:
				continue
		_repos[sid] = def.get("tic", def.get("repos", 0.0))
		if def.has("delai"):
			_partir(sid, def)
		else:
			_agir(sid, def, pris)


## Tout ce qu'un piège peut prendre. Les bêtes sauvages ne déclenchent que les pièges faits pour elles.
func _proies() -> Array[Entite]:
	var r: Array[Entite] = []
	for e: Entite in monde.entites.liste.values():
		if not e.mort and not e.captif and (e is Zombie or (e is Soldat and not e.paisible()) or (e is Animal and e.sauvage()) or (monde.pvp and e is Joueur and not e.en_cage and e.vehicule == null)):
			r.append(e)
	return r


func _dedans(t: Transform3D, def: Dictionary, proies: Array[Entite], par: String) -> Array[Entite]:
	var r: Array[Entite] = []
	var inverse := t.affine_inverse()
	for e in proies:
		if e.mort or e.global_position.distance_squared_to(t.origin) > 16.0 or (e is Animal and not def.has("betes")) or (e is Joueur and not monde.adversaires(par, e.ident)):
			continue
		var v := inverse * e.global_position
		if absf(v.y) > 1.3:
			continue
		if def.has("rayon"):
			if v.length() < def["rayon"]:
				r.append(e)
		elif absf(v.x) < def["zone"].x and absf(v.z) < def["zone"].y:
			r.append(e)
	return r


## Le mécanisme part, l'effet arrive un instant plus tard sur ce qui s'y trouve encore.
func _partir(sid: int, def: Dictionary) -> void:
	_partis[sid] = true
	if def.has("une_fois"):
		_bouger.rpc(sid, true, false)
	else:
		_declic.rpc(monde.structures.pieces[sid]["t"].origin)
	await get_tree().create_timer(def["delai"]).timeout
	_partis.erase(sid)
	if not is_inside_tree() or not monde.structures.pieces.has(sid):
		return
	var t: Transform3D = monde.structures.pieces[sid]["t"]
	if def.has("unique"):
		var poseur := monde.entites.joueur_par_id(monde.structures.pieces[sid].get("par", "")) if monde.pvp else null
		monde.structures.detruire(sid)
		if def.has("explosion"):
			monde.combat.exploser(t.origin, def["explosion"][0], def["explosion"][1], poseur)
		if def.has("brasier"):
			monde.combat._embraser(t.origin, def["brasier"][0], def["brasier"][1], poseur)
		return
	_agir(sid, def, _dedans(t, def, _proies(), monde.structures.pieces[sid].get("par", "")))


func _agir(sid: int, def: Dictionary, pris: Array[Entite]) -> void:
	var t: Transform3D = monde.structures.pieces[sid]["t"]
	if def.has("alarme"):
		_alerter(t.origin, def["alarme"], monde.structures.pieces[sid].get("par", ""))
		return
	if def.has("retient"):
		pris = [pris[0]]             # une seule jambe
	if def.has("une_fois") and not def.has("delai"):
		_bouger.rpc(sid, true, false)
	for e in pris:
		var boss: bool = e is Zombie and e.def.has("boss")
		var poseur := monde.entites.joueur_par_id(monde.structures.pieces[sid].get("par", ""))
		if e is Joueur and poseur:
			monde.actions.accuser(e, poseur)
		e.blesser(def["degats"] * Combat.adouci(e), null)
		if not is_instance_valid(e) or e.mort:
			continue
		monde.combat.infliger(e, def, null)
		if def.has("retient"):
			e.sonne = maxf(e.sonne, def["retient"] * (0.25 if boss else 1.0))
		if def.has("pousse"):
			e.recul = -t.basis.z.normalized() * def["pousse"] * (0.2 if boss else 1.0)
	if def.has("une_fois"):
		monde.bruit(t.origin, 14.0)
	var usure: float = def["usure"] * (1 if pris.is_empty() or def.has("une_fois") else pris.size())
	monde.structures.blesser(sid, usure)


func _alerter(ou: Vector3, portee: float, par: String) -> void:
	_sonner.rpc(ou)
	for j in monde.entites.joueurs():
		var v := ou - j.global_position
		if v.length() < portee and not monde.adversaires(par, j.ident):
			var cote: String = ["au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest"][posmod(roundi(atan2(v.x, -v.z) / (PI / 4)), 8)]
			monde.actions.prevenir(j, "Une alarme sonne %s, à %d m !" % [cote, roundi(v.length())])


## Un joueur remet le piège en état de servir.
func retendre(sid: int) -> void:
	if monde.structures.pieces.has(sid) and a_retendre(monde.structures.pieces[sid]):
		_repos[sid] = 1.0
		_bouger.rpc(sid, false, false)


# ============================================================ Chez tout le monde

@rpc("authority", "call_local", "reliable")
func _bouger(sid: int, detendu: bool, vite: bool) -> void:
	if not monde.structures.pieces.has(sid):
		return
	var s: Dictionary = monde.structures.pieces[sid]
	s["detendu"] = detendu
	var corps: Node3D = s["noeud"]
	if not vite:
		Sons.varier("piege_" + s["type"] if detendu else "piege_tendu", "coup_bois", s["t"].origin, 45.0)
	match s["type"]:
		"machoires":
			for k in 2:
				_tourner(corps.get_node("Machoire%d" % k), "rotation:z", FERME if detendu else 0.0, 0.0 if vite else (0.07 if detendu else 0.6))
		"balancier":
			var tronc: Node3D = corps.get_node("Tronc")
			if vite or not detendu:
				_tourner(tronc, "rotation:x", 0.0 if detendu else LEVE, 0.0 if vite else 0.8)
				return
			# Il tombe, dépasse, revient, et finit par pendre au milieu
			var tw := tronc.create_tween()
			tw.tween_property(tronc, "rotation:x", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			var a := 1.15
			for k in 5:
				tw.tween_property(tronc, "rotation:x", a, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_property(tronc, "rotation:x", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				a *= -0.62


func _tourner(n: Node3D, quoi: String, angle: float, duree: float) -> void:
	if duree <= 0.0:
		n.set_indexed(quoi, angle)
	else:
		n.create_tween().tween_property(n, quoi, angle, duree).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


@rpc("authority", "call_local", "unreliable")
func _declic(ou: Vector3) -> void:
	Sons.varier("piege_declic", "coup_bois", ou, 30.0)


@rpc("authority", "call_local", "reliable")
func _sonner(ou: Vector3) -> void:
	Sons.varier("alarme", "coup_pierre", ou, 120.0)
	var sid := monde.structures.plus_proche(ou, 0.5, "alarme")
	if sid >= 0:
		monde.structures._trembler(monde.structures.pieces[sid]["noeud"])


## Les pièges déjà déclenchés, à l'arrivée d'un joueur ou au chargement.
func reprendre(sid: int) -> void:
	_bouger(sid, true, true)
