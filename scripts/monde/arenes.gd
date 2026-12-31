class_name Arenes
extends Node3D
## Les petites arènes clandestines des villes : on y est emmené pour un combat, et ramené à sa place ensuite.
## Elles sont rangées loin à l'ouest du monde, une par combat en cours, bâties à la demande. L'hôte décide.
## On n'y meurt pas : le perdant est ramené en ville, un peu cabossé.

const LOIN := 600.0              # au-delà du bord du monde, tout est arène
const SOL := 40.0
const ECART := 90.0
const RAYON := 9.0               # la piste
const MUR := 2.4
const FOND := 15.0               # le mur derrière les gradins
const HAUT := 8.0
const COTES := 16
const DUREE := 200.0             # secondes avant que tout le monde s'ennuie
const REVEIL := 25.0             # vie minimale rendue au perdant
const ARMES := ["batte", "poele", "tuyau", "couteau", "machette", "massue", "pelle", "fourche", "epee", "katana", "hache_guerre", "pied_de_biche", "poing_americain", ""]

var monde: Monde
var combats := {}                # joueur -> {k, genre, arme, gain, nb, retour, etat, t, ids, adversaire}
var _baties := {}                # numéro -> son noeud


func en(p: Vector3) -> bool:
	return p.x < -monde.gen.demi - LOIN


func centre(k: int) -> Vector3:
	return Vector3(-monde.gen.demi - LOIN - 300.0, SOL, (k - 2) * ECART)


## Où enregistrer ce joueur : jamais dans l'arène, qui n'existe plus quand on reprend la partie.
func position_sure(j: Joueur) -> Vector3:
	return combats[j.ident]["retour"] if combats.has(j.ident) else j.global_position


## Dans l'arène, on se bat avec ce qu'on nous donne.
func arme_imposee(j: Joueur, id: String) -> String:
	if not combats.has(j.ident):
		return id
	return monde.jeux.arme_permise(combats[j.ident], id) if combats[j.ident].has("jeu") else combats[j.ident]["arme"]


# ============================================================ Combats (hôte)

## genre : « ivrogne » (contre ce passant, à mains nues) ou « zombies ». Faux si ce joueur ne peut pas y aller.
func lancer(j: Joueur, genre: String, gain: int, arme := "", nb := 0, adversaire: Passant = null) -> bool:
	if combats.has(j.ident) or j.mort or j.en_cage or j.vehicule or j.porte != 0:
		return false
	var k := 0
	while combats.values().any(func(c): return c["k"] == k):
		k += 1
	combats[j.ident] = {"k": k, "genre": genre, "arme": arme, "gain": gain, "nb": nb, "retour": j.global_position, "etat": "trajet", "t": 0.0, "ids": [], "adversaire": adversaire.eid if adversaire else 0}
	_batir.rpc(k)
	monde.actions.maj_main(j)
	monde.sous_sols.voyager(j, "L'arène", null, centre(k) + Vector3(0, 0.15, 6.0))
	return true


func _physics_process(delta: float) -> void:
	if not monde.charge or monde.edition or not multiplayer.is_server():
		return
	for ident: String in combats.keys():
		var c: Dictionary = combats[ident]
		if c.has("jeu"):              # un défi de gladiateur : voir Jeux
			continue
		var j := monde.entites.joueur_par_id(ident)
		if j == null:
			_vider(c)
			combats.erase(ident)
			continue
		c["t"] += delta
		match c["etat"]:
			"trajet":
				if j.global_position.distance_to(centre(c["k"])) < 30.0 and c["t"] > 1.2:
					_annoncer(j, c)
				elif c["t"] > 12.0:              # il n'est jamais arrivé
					_vider(c)
					combats.erase(ident)
					monde.actions.maj_main(j)
			"annonce":
				if c["t"] > 3.5:
					_commencer(j, c)
			"combat":
				_suivre(j, c)
			"fini":
				if c["t"] > 3.5:
					c["etat"] = "retour"
					_ramener(j, c)


func _etape(c: Dictionary, etat: String) -> void:
	c["etat"] = etat
	c["t"] = 0.0


func _annoncer(j: Joueur, c: Dictionary) -> void:
	_etape(c, "annonce")
	monde.entites._son.rpc("arene", centre(c["k"]))
	if c["genre"] == "ivrogne":
		var e = monde.entites.liste.get(c["adversaire"])
		if e is Passant and not e.mort:
			var p := centre(c["k"]) + Vector3(0, 0.15, -5.0)
			e.donnees["garde"] = p
			e.suivre(p)
			e.placer(p, 0.0)
			monde.entites.replacer(e)
			e.pv = 70.0
			e.a_terre_a = 8.0
			c["ids"] = [e.eid]
		monde.actions.prevenir(j, "À mains nues ! Le premier qui tombe a perdu.")
	else:
		var arme: String = c["arme"]
		monde.actions.prevenir(j, "%d zombies. Ton arme : %s. Les portes s'ouvrent..." % [c["nb"], DB.nom_objet(arme).to_lower() if arme != "" else "tes poings"])


func _commencer(j: Joueur, c: Dictionary) -> void:
	_etape(c, "combat")
	if c["genre"] == "ivrogne":
		for i: int in c["ids"]:
			if monde.entites.liste.has(i):
				monde.entites.liste[i].coleres[j.ident] = Voyageur.PATIENCE
	else:
		var sortes := ["rodeur", "rodeur", "rampant", "coureur"]
		for i in c["nb"]:
			var a: float = PI + (i - (c["nb"] - 1) / 2.0) * 0.32
			var p := centre(c["k"]) + Vector3(sin(a), 0, cos(a)) * 7.4 + Vector3.UP * 0.15
			var type: String = "brute" if i == 0 and c["nb"] >= 6 else sortes.pick_random()
			var z := monde.entites.creer("zombie", {"type": type, "rencontre": true}, p, a + PI) as Zombie
			z.poches = Inventaire.vide(1)       # rien à ramasser ici
			c["ids"].append(z.eid)
	monde.actions.prevenir(j, "Battez-vous !")


func _suivre(j: Joueur, c: Dictionary) -> void:
	var debout := []
	for i: int in c["ids"]:
		var e = monde.entites.liste.get(i)
		if e is Entite and not e.mort and e.assomme <= 0.0 and not e.captif and not (e is Passant and e.vaincu):
			debout.append(e)
	if debout.is_empty():
		_etape(c, "fini")
		c["gagne"] = true
		for i: int in c["ids"]:
			var e = monde.entites.liste.get(i)
			if e is Passant and not e.mort and e.assomme <= 0.0:
				monde.assommades.assommer(e)
		monde.entites._son.rpc("arene", centre(c["k"]))
		monde.actions.prevenir(j, "Victoire ! La foule hurle ton nom. Enfin, un nom.")
		return
	if c["t"] > DUREE:
		_etape(c, "fini")
		_vider(c)
		monde.actions.prevenir(j, "Trop long ! Le public s'en va, le combat est arrêté.")
		return
	for e: Entite in debout:                     # dans un si petit endroit, ils le sentent toujours
		if e is Zombie and e._cible == null:
			e.entendre(j.global_position, 40.0)


## Ce joueur tombe à zéro. Vrai s'il était en arène : il a perdu son combat, rien de plus.
func perdre(j: Joueur) -> bool:
	var c: Dictionary = combats.get(j.ident, {})
	if c.is_empty():
		return false
	j.fiche["pv"] = REVEIL
	j.fiche["infection"] = minf(j.fiche["infection"], 45.0)
	j.pv = REVEIL
	j.repit = monde.temps_jeu + 12.0
	if c.has("jeu"):
		monde.jeux.perdre(j, c)
	elif c["etat"] in ["annonce", "combat"]:
		_etape(c, "fini")
		_vider(c)
		monde.actions.prevenir(j, "Tu es au tapis ! On te traîne dehors sous les rires.")
	monde.actions.salir(j)
	return true


func _vider(c: Dictionary) -> void:
	for i: int in c["ids"] + ([c["adversaire"]] if c["adversaire"] != 0 else []):
		if monde.entites.liste.has(i):
			monde.entites.retirer(i)
	c["ids"] = []


func _ramener(j: Joueur, c: Dictionary) -> void:
	await monde.sous_sols.voyager(j, "Retour en ville", null, c["retour"] + Vector3.UP * 0.15)
	_vider(c)
	combats.erase(j.ident if is_instance_valid(j) else combats.find_key(c))
	if not is_instance_valid(j) or not j.is_inside_tree():
		return
	monde.actions.maj_main(j)
	if c.get("gagne", false):
		j.fiche["argent"] += c["gain"]
		monde.actions.prevenir(j, "Tes gains : +%d %s." % [c["gain"], DB.MONNAIE])
	monde.actions.salir(j)


# ============================================================ Le lieu

@rpc("authority", "call_local", "reliable")
func _batir(k: int) -> void:
	if _baties.has(k):
		return
	var n := StaticBody3D.new()
	n.name = "Arene%d" % k
	n.collision_layer = 1
	n.collision_mask = 0
	add_child(n)
	n.position = centre(k)
	_baties[k] = n
	var m := Maillage.new()
	var planches := ["planches", Color(0.80, 0.68, 0.54)]
	var sable := ["terre_cuite", Color(0.66, 0.52, 0.34)]
	var brique := ["brique", Color(0.75, 0.70, 0.66)]
	var fer := ["metal", Color(0.30, 0.31, 0.32)]
	var pas := TAU / COTES
	m.boites.append([Vector3(40, 1.0, 40), Transform3D(Basis(), Vector3(0, -0.5, 0))])
	for i in COTES:
		var u := Vector3(sin(i * pas), 0, cos(i * pas))
		var v := Vector3(sin((i + 1) * pas), 0, cos((i + 1) * pas))
		var h := Vector3.UP
		m.polygone(sable, [Vector3.ZERO, u * RAYON, v * RAYON])
		# La palissade de la piste, puis deux gradins, le mur du fond et le plafond
		m.polygone(planches, [v * RAYON, u * RAYON, u * RAYON + h * MUR, v * RAYON + h * MUR])
		var r := RAYON
		var y := MUR
		for g in 3:
			var r2: float = [RAYON + 1.8, RAYON + 3.6, FOND][g]
			m.polygone(planches, [u * r + h * y, u * r2 + h * y, v * r2 + h * y, v * r + h * y])
			if g < 2:
				m.polygone(planches, [v * r2 + h * y, u * r2 + h * y, u * r2 + h * (y + 0.55), v * r2 + h * (y + 0.55)])
				y += 0.55
			r = r2
		m.polygone(brique, [v * FOND, u * FOND, u * FOND + h * HAUT, v * FOND + h * HAUT])
		m.polygone(Meubles.BOIS_FONCE, [h * (HAUT + 1.5), v * FOND + h * HAUT, u * FOND + h * HAUT])
		var a := (i + 0.5) * pas
		var large := 2.0 * RAYON * tan(pas / 2.0)
		var b := Basis(Vector3.UP, a)
		m.boites.append([Vector3(large + 0.6, HAUT, 0.6), Transform3D(b, b * Vector3(0, HAUT / 2.0, RAYON * cos(pas / 2.0) - 0.15))])     # personne ne sort de la piste, et la caméra reste devant les grilles
		m.boite(Meubles.BOIS_FONCE, Vector3(0.16, MUR + 0.9, 0.16), u * (RAYON - 0.02) + h * (MUR + 0.9) / 2.0, Vector3(0, i * pas, 0))
		m.boite(fer, Vector3(large, 0.05, 0.05), b * Vector3(0, MUR + 0.8, RAYON * cos(pas / 2.0)), Vector3(0, a, 0))
	# Deux grilles face à face : l'une laisse entrer le combattant, l'autre le reste
	for c in [-1, 1]:
		for i in 9:
			m.cylindre(fer, 0.035, 2.2, Vector3((i - 4) * 0.27, 0, c * (RAYON * cos(pas / 2.0) - 0.28)), false, 6)
		m.boite(fer, Vector3(2.4, 0.12, 0.1), Vector3(0, 2.2, c * (RAYON * cos(pas / 2.0) - 0.28)))
	m.solidifier(n)
	if monde.headless:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = m.finir()
	n.add_child(mi)
	for i in 5:
		var q := Vector3(0, 5.6, 0) if i == 4 else Vector3(sin(i * PI / 2 + 0.8), 0, cos(i * PI / 2 + 0.8)) * 7.0 + Vector3.UP * 4.6
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.82, 0.58)
		l.light_energy = 5.5 if i == 4 else 3.6
		l.omni_range = 17.0
		l.shadow_enabled = i == 4
		n.add_child(l)
		l.position = q
	var alea := RandomNumberGenerator.new()
	alea.seed = k + 7
	for i in 14:                                 # le public
		var a := (i + alea.randf_range(-0.3, 0.3)) * TAU / 14.0
		var haut := i % 2
		_spectateur(n, Vector3(sin(a), 0, cos(a)) * (RAYON + 1.0 + haut * 1.8) + Vector3.UP * (MUR + haut * 0.55), a + PI, alea)


func _spectateur(n: Node3D, p: Vector3, rot: float, alea: RandomNumberGenerator) -> void:
	var s := Modeles.scene(Apparence.MODELE)
	n.add_child(s)
	s.scale *= alea.randf_range(1.62, 1.86) / maxf(Modeles.boite(s).size.y, 0.01)
	s.position = p
	s.rotation.y = rot
	Apparence.habiller(s, Apparence.hasard())
	var anim: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
	if anim == null:
		return
	var suite := func(_nom := ""):
		anim.play(["Wave", "Punch_Right", "Idle_Neutral", "Wave"].pick_random(), 0.25, randf_range(0.8, 1.3))
	anim.animation_finished.connect(suite)
	suite.call()
	anim.advance(alea.randf() * 1.5)
