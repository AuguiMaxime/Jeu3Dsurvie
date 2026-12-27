class_name Cultures
extends Node
## Potagers et eau de pluie. L'hôte fait pousser, sécher et remplir ; tout le monde affiche.
## Tout suit l'heure du monde : dormir fait avancer. Les plantes sont dans DB.CULTURES.

const PORTEE_EAU := 15.0         # un récupérateur arrose les potagers jusque-là
const CUVE := 40.0               # utilisations de gourde dans un récupérateur plein : dix gourdes
const PLUIE_CUVE := 5.0          # utilisations gagnées par heure de forte pluie
const ROSEE := 0.1               # par heure, même par temps sec
const PLUIE_TERRE := 40.0        # % d'eau gagnés par la terre par heure de forte pluie
const SECHE := 100.0 / 24.0      # % d'eau perdus par heure : une journée de réserve
const ARROSAGE := 50.0           # % rendus par une utilisation d'eau
const FROID := 0.5               # vitesse de pousse dans la neige

var monde: Monde
var _h := -1.0
var _envoye := {}                # sid -> dernier état connu des invités


func heure() -> float:
	return monde.ciel.jour * 24.0 + monde.ciel.heure


## Potagers et récupérateurs gardent leur état dans leur fiche de construction.
static func installer(s: Dictionary) -> void:
	match s["type"]:
		"potager": s["culture"] = {"plante": "", "pousse": 0.0, "eau": 50.0, "avant": ""}
		"recuperateur": s["eau"] = 0.0


static func mure(s: Dictionary) -> bool:
	return s.has("culture") and s["culture"]["plante"] != "" and s["culture"]["pousse"] >= 1.0


## Un plancher ou un toit posé au-dessus arrête la pluie.
func couvert(p: Vector3) -> bool:
	for s in monde.structures.pieces.values():
		if DB.CONSTRUCTIONS[s["type"]]["accroche"] in ["sol", "toit"]:
			var d: Vector3 = s["t"].origin - p
			if d.y > 0.5 and Vector2(d.x, d.z).length() < Pieces.G * 0.6:
				return true
	return false


# ============================================================ Côté hôte

## Appelé toutes les deux secondes. Une nuit de sommeil est rattrapée par petits pas.
func battement() -> void:
	var h := heure()
	if _h < 0.0 or h < _h:
		_h = h
	var sids := monde.structures.pieces.keys().filter(func(sid): return monde.structures.pieces[sid]["type"] in ["potager", "recuperateur"])
	var lieux := {}
	for sid: int in sids:
		var p: Vector3 = monde.structures.pieces[sid]["t"].origin
		lieux[sid] = [monde.gen.milieux(p.x, p.z), couvert(p)]
	while h - _h > 0.0001:
		var pas := minf(h - _h, 0.5)
		for sid: int in sids:
			_avancer(monde.structures.pieces[sid], lieux[sid][0], 0.0 if lieux[sid][1] else monde.ciel.pluie_a(_h + pas * 0.5, lieux[sid][0]), pas)
		_h = h if pas < 0.5 else _h + pas
	_synchro(sids)


func _avancer(s: Dictionary, m: Vector4, pluie: float, dt: float) -> void:
	if s["type"] == "recuperateur":
		s["eau"] = minf(s["eau"] + (PLUIE_CUVE * pluie + ROSEE) * dt, CUVE)
		return
	var c: Dictionary = s["culture"]
	if c["plante"] != "" and c["eau"] > 0.0:
		c["pousse"] = minf(c["pousse"] + dt / DB.CULTURES[c["plante"]]["heures"] * (FROID if m.x > 0.5 else 1.0), 1.0)
	c["eau"] = clampf(c["eau"] + (PLUIE_TERRE * pluie - SECHE * (1.0 + m.y)) * dt, 0.0, 100.0)


## N'envoie que ce qui a bougé d'au moins un pour cent.
func _synchro(sids: Array) -> void:
	var d := {}
	for sid: int in sids:
		var e := etat(monde.structures.pieces[sid])
		if _envoye.get(sid) != e:
			_envoye[sid] = e
			d[sid] = e
	for sid: int in _envoye.keys():
		if not monde.structures.pieces.has(sid):
			_envoye.erase(sid)
	if not d.is_empty():
		_etats.rpc(d)


## État arrondi, pour l'envoi : [plante, pousse %, eau %] ou [eau].
static func etat(s: Dictionary) -> Array:
	if s["type"] == "recuperateur":
		return [snappedf(s["eau"], 0.1)]
	var c: Dictionary = s["culture"]
	return [c["plante"], floori(c["pousse"] * 100.0), ceili(c["eau"])]


func _joueur_devant(sid: int, type: String) -> Joueur:
	var j := monde.actions._joueur()
	if j == null or j.mort or not monde.actions._structure_proche(sid, j.global_position) or monde.structures.pieces[sid]["type"] != type:
		return null
	return j


@rpc("any_peer", "call_local", "reliable")
func semer(sid: int, plante: String) -> void:
	var j := _joueur_devant(sid, "potager")
	if j == null or not DB.CULTURES.has(plante) or monde.structures.pieces[sid]["culture"]["plante"] != "":
		return
	var cout := {DB.CULTURES[plante]["graine"]: 1}
	monde.actions._maj_base(j)
	if not Actions.payable(j.fiche, cout):
		monde.actions.prevenir(j, "Il te faut : %s." % DB.nom_objet(DB.CULTURES[plante]["graine"]))
		return
	monde.actions._payer(j, cout)
	planter(sid, plante)
	_geste(j, "ramasser")


## « avant » retient ce qu'on y cultive : un blob jardinier ressème la même chose.
func planter(sid: int, plante: String) -> void:
	var c: Dictionary = monde.structures.pieces[sid]["culture"]
	c["plante"] = plante
	c["avant"] = plante
	c["pousse"] = 0.0
	_synchro([sid])


## Vide un potager mûr et renvoie ce qu'il a donné.
func cueillir(sid: int) -> Dictionary:
	var c: Dictionary = monde.structures.pieces[sid]["culture"]
	var rend: Dictionary = DB.CULTURES[c["plante"]]["rend"]
	c["avant"] = c["plante"]
	c["plante"] = ""
	c["pousse"] = 0.0
	var butin := {}
	for o: String in rend:
		butin[o] = randi_range(rend[o][0], rend[o][1])
	_synchro([sid])
	return butin


## Le récupérateur qui peut arroser ce potager, ou -1.
func source(sid: int) -> int:
	for r: int in _autour(monde.structures.pieces[sid]["t"].origin, "recuperateur"):
		if monde.structures.pieces[r]["eau"] >= 1.0:
			return r
	return -1


func mouiller(sid: int) -> void:
	var c: Dictionary = monde.structures.pieces[sid]["culture"]
	c["eau"] = minf(c["eau"] + ARROSAGE, 100.0)
	_synchro([sid])


## Tire de l'eau d'un récupérateur. Faux s'il n'en reste pas assez.
func tirer(sid: int, n: float) -> bool:
	if sid < 0 or monde.structures.pieces[sid]["eau"] < n:
		return false
	monde.structures.pieces[sid]["eau"] -= n
	_synchro([sid])
	return true


@rpc("any_peer", "call_local", "reliable")
func recolter(sid: int) -> void:
	var j := _joueur_devant(sid, "potager")
	if j == null or not mure(monde.structures.pieces[sid]):
		return
	var butin := cueillir(sid)
	for o: String in butin:
		monde.actions.donner(j, o, butin[o])
	monde.actions.gagner(j, "recolte", 4.0)
	_geste(j, "ramasser")


## Arrose un potager, ou tous ceux des environs. L'eau vient des récupérateurs proches, puis des gourdes du sac.
@rpc("any_peer", "call_local", "reliable")
func arroser(sid: int, tous: bool) -> void:
	var j := _joueur_devant(sid, "potager")
	if j == null:
		return
	var origine: Vector3 = monde.structures.pieces[sid]["t"].origin
	var cibles := [sid]
	if tous:
		cibles.append_array(_autour(origine, "potager").filter(func(s): return s != sid))
	var touches := cibles.duplicate()
	var verse := 0
	var a_sec := false
	for k: int in cibles:
		var c: Dictionary = monde.structures.pieces[k]["culture"]
		while c["eau"] <= 100.0 - ARROSAGE * 0.5 and not a_sec:
			var source := _prendre_eau(j, monde.structures.pieces[k]["t"].origin)
			if source < 0:
				a_sec = true
				break
			if source > 0:
				touches.append(source)
			c["eau"] = minf(c["eau"] + ARROSAGE, 100.0)
			verse += 1
	if a_sec:
		monde.actions.prevenir(j, "Plus d'eau : remplis une gourde ou construis un récupérateur à moins de %d m." % PORTEE_EAU)
	elif verse == 0:
		monde.actions.prevenir(j, "La terre est déjà bien humide.")
	if verse > 0:
		_geste(j, "eau")
	_synchro(touches)


func _autour(p: Vector3, type: String) -> Array:
	return monde.structures.pieces.keys().filter(func(sid): return monde.structures.pieces[sid]["type"] == type and monde.structures.pieces[sid]["t"].origin.distance_to(p) < PORTEE_EAU)


## Une utilisation d'eau. Renvoie le récupérateur qui l'a donnée, 0 si c'est une gourde, -1 s'il n'y en a plus.
func _prendre_eau(j: Joueur, p: Vector3) -> int:
	if monde.illimite:
		return 0
	for sid: int in _autour(p, "recuperateur"):
		if monde.structures.pieces[sid]["eau"] >= 1.0:
			monde.structures.pieces[sid]["eau"] -= 1.0
			return sid
	for o in ["eau_sale", "eau_propre"]:
		for i in j.fiche["inv"].size():
			var c = j.fiche["inv"][i]
			if c != null and c["id"] == o:
				monde.actions.vider_gorgee(j, i)
				return 0
	return -1


## Remplit d'eau potable les gourdes vides ou entamées du sac.
@rpc("any_peer", "call_local", "reliable")
func puiser(sid: int) -> void:
	var j := _joueur_devant(sid, "recuperateur")
	if j == null:
		return
	var s: Dictionary = monde.structures.pieces[sid]
	var pleine: int = DB.OBJETS["eau_propre"]["gorgees"]
	var verse := 0
	for c in j.fiche["inv"]:          # d'abord finir celles qui sont entamées
		if c != null and c["id"] == "eau_propre" and c.has("g"):
			var n := mini(pleine - Inventaire.gorgees(c), floori(s["eau"]))
			s["eau"] -= n
			verse += n
			c["g"] = Inventaire.gorgees(c) + n
			if c["g"] >= pleine:
				c.erase("g")
	while s["eau"] >= pleine and Inventaire.compter(j.fiche["inv"], "gourde_vide") > 0:
		Inventaire.retirer(j.fiche["inv"], "gourde_vide", 1)
		s["eau"] -= pleine
		verse += pleine
		monde.actions.donner(j, "eau_propre", 1)
	if verse == 0:
		monde.actions.prevenir(j, "Pas de gourde à remplir." if s["eau"] >= pleine else "Pas assez d'eau pour remplir une gourde.")
		return
	_geste(j, "eau")
	_synchro([sid])


@rpc("any_peer", "call_local", "reliable")
func boire(sid: int) -> void:
	var j := _joueur_devant(sid, "recuperateur")
	if j == null:
		return
	var s: Dictionary = monde.structures.pieces[sid]
	if s["eau"] < 1.0:
		monde.actions.prevenir(j, "Il est vide. Attends la pluie.")
	elif j.fiche["soif"] >= 97.0:
		monde.actions.prevenir(j, "Tu n'as pas soif.")
	else:
		s["eau"] -= 1.0
		j.fiche["soif"] = minf(j.fiche["soif"] + DB.OBJETS["eau_propre"]["soif"], 100.0)
		_geste(j, "boire")
		_synchro([sid])


func _geste(j: Joueur, son: String) -> void:
	monde.entites.montrer_action(j, "manger" if son == "boire" else "ramasser")
	Sons.jouer(son, j.global_position)
	monde.actions.maj_main(j)
	monde.actions.salir(j)


# ============================================================ Chez tout le monde

@rpc("authority", "call_local", "reliable")
func _etats(d: Dictionary) -> void:
	for sid: int in d:
		if not monde.structures.pieces.has(sid):
			continue
		var s: Dictionary = monde.structures.pieces[sid]
		if not multiplayer.is_server():          # l'hôte garde ses valeurs exactes
			if s["type"] == "recuperateur":
				s["eau"] = d[sid][0]
			else:
				s["culture"] = {"plante": d[sid][0], "pousse": d[sid][1] / 100.0, "eau": float(d[sid][2])}
		montrer(s)


## Étape visible d'une plante : 0 semis, 1 jeune pousse, 2 presque prête, 3 mûre.
static func stade(pousse: float) -> int:
	return 3 if pousse >= 1.0 else mini(int(pousse * 3.0), 2)


## Terre sèche ou humide, plantes à leur taille, niveau d'eau.
func montrer(s: Dictionary) -> void:
	var n: Node3D = s["noeud"]
	if s["type"] == "recuperateur":
		var eau: MeshInstance3D = n.get_node_or_null("Eau")
		if eau == null:
			eau = MeshInstance3D.new()
			eau.name = "Eau"
			var d := CylinderMesh.new()
			d.top_radius = 0.4
			d.bottom_radius = 0.4
			d.height = 0.02
			d.radial_segments = 14
			d.rings = 1
			eau.mesh = d
			eau.material_override = Modeles.materiau(Color(0.12, 0.24, 0.30), 0.9)
			eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(eau)
		eau.visible = s["eau"] >= 0.5
		eau.position.y = lerpf(0.16, 0.98, s["eau"] / CUVE)
		return
	var c: Dictionary = s["culture"]
	var cle := [c["plante"], stade(c["pousse"]), c["eau"] > 0.0]
	if n.get_meta("culture", []) == cle:
		return
	n.set_meta("culture", cle)
	var vieux := n.get_node_or_null("Culture")
	if vieux:
		vieux.name = "Vieux"
		vieux.queue_free()
	var tout := Node3D.new()
	tout.name = "Culture"
	n.add_child(tout)
	var terre := MeshInstance3D.new()
	terre.mesh = Pieces.obtenir("#terre")["maille"]
	terre.material_override = Modeles.materiau(Color(0.17, 0.11, 0.07) if cle[2] else Color(0.40, 0.31, 0.21))
	tout.add_child(terre)
	if c["plante"] == "":
		return
	var def: Dictionary = DB.CULTURES[c["plante"]]
	var etape: Array = def["etapes"][cle[1]]
	var rang: int = def["rang"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.maille(etape[0])
	mm.instance_count = rang * rang
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(c["plante"])
	for i in rang * rang:
		var ou := Vector3(((i % rang) + 0.5) / rang - 0.5, 0, ((i / rang) + 0.5) / rang - 0.5) * 2.6
		ou += Vector3(alea.randf_range(-0.06, 0.06), 0.14, alea.randf_range(-0.06, 0.06))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, alea.randf() * TAU).scaled(Vector3.ONE * etape[1] * alea.randf_range(0.88, 1.1)), ou))
	var plantes := MultiMeshInstance3D.new()
	plantes.multimesh = mm
	if etape.size() > 2:
		plantes.material_overlay = Modeles._voile(etape[2])
	plantes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cle[1] > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tout.add_child(plantes)
