extends Node
## Essais automatiques du jeu, sans fenêtre :
##   godot --headless --path . res://tests/essai.tscn
## Un seul groupe : ajouter par exemple "-- animaux" (voir GROUPES).
## Code de sortie 0 si tout passe.

const NOM := "essai_auto"
const GROUPES := {
	"generation": [],
	"base": ["_sol", "_bouger", "_recolte", "_craft", "_construction", "_conteneurs", "_commandes"],
	"combat": ["_zombie", "_capture", "_tir"],
	"animaux": ["_construction", "_conteneurs", "_dressage", "_travail", "_sauvegarde"],
	"economie": [],
	"ville": ["_ville_passages", "_ville_vie", "_ville_reserves", "_ville_violence", "_ville_sauvegarde"],
}
const SANS_MONDE := ["generation", "economie"]
var echecs := 0
var m: Monde


func _ready() -> void:
	# On survit au changement de scène
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	var choix := OS.get_cmdline_user_args()
	if choix.is_empty():
		choix = PackedStringArray(GROUPES.keys())
	if FileAccess.file_exists(Monde.chemin(NOM)):
		DirAccess.remove_absolute(Monde.chemin(NOM))
	if "generation" in choix:
		await _generation()
	if "economie" in choix:
		_economie()
	if Array(choix).any(func(g): return not g in SANS_MONDE):
		await _lancer()
		if m == null or m.local == null:
			print("Le monde ne se charge pas, arrêt.")
			get_tree().quit(1)
			return
		for g in choix:
			for f: String in GROUPES[g]:
				await call(f)
	DirAccess.remove_absolute(Monde.chemin(NOM))
	print("\n%s" % ("TOUT EST BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs))
	get_tree().quit(mini(echecs, 1))


func ok(cond: bool, quoi: String) -> void:
	print(("  ok     " if cond else "  ÉCHEC  ") + quoi)
	if not cond:
		echecs += 1


func attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func jusqua(f: Callable, max_s: float) -> bool:
	var t := 0.0
	while t < max_s:
		if f.call():
			return true
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	return false


func j() -> Joueur:
	return m.local


func donner(id: String, n: int) -> void:
	m.actions.donner(j(), id, n, false)


func en_main(id: String) -> void:
	var inv: Array = j().fiche["inv"]
	for i in inv.size():
		if inv[i] != null and inv[i]["id"] == id:
			Inventaire.deplacer(inv, i, inv, 0)
			break
	m.actions.choisir(0)


func vider_sac() -> void:
	j().fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	m.actions.maj_main(j())


func aller(p: Vector3) -> void:
	p.y = m.gen.hauteur(p.x, p.z) + 0.3
	m.actions.teleporter(j(), p)


func sans_zombies() -> void:
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)


## Terrain à peu près plat et dégagé, loin de tout.
func plat() -> Vector3:
	for k in 4000:
		var p := Vector3(randf_range(-350, 350), 0, randf_range(-350, 350))
		var h := m.gen.hauteur(p.x, p.z)
		if h < 3.0 or h > 25.0 or not m.gen._libre(p.x, p.z, 60.0):
			continue
		var plat_ := true
		for a in 8:
			var q := p + Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 8) * 7.0
			plat_ = plat_ and absf(m.gen.hauteur(q.x, q.z) - h) < 0.9
		if plat_:
			for i in m.nature.autour(p, 9.0):
				m.nature.recolter(i)
			p.y = h
			return p
	return Vector3.ZERO


func _generation() -> void:
	print("Génération")
	for g in [1, 42, 987654321]:
		var a := Generateur.new()
		var t := Time.get_ticks_msec()
		a.generer(g)
		print("    graine %d : %d ms, %d ressources" % [g, Time.get_ticks_msec() - t, a.nat_type.size()])
		var v: Vector3 = a.lieux[0]["pos"]
		var c: Vector3 = a.lieux[1]["pos"]
		ok(v.y > 2.0 and c.y > 2.0 and v.distance_to(c) > 200.0, "village et camp hors de l'eau et éloignés (%d m)" % v.distance_to(c))
		ok(a.nat_type.count("arbre") > 2500 and a.nat_type.count("filon_fer") > 60, "assez d'arbres (%d) et de fer (%d)" % [a.nat_type.count("arbre"), a.nat_type.count("filon_fer")])
		_plan_ville(a)
		if g == 42:
			# Une ancienne partie dont la base est justement là où irait la ville
			var c2 := Generateur.new()
			c2.eviter = [a.ville.centre + Vector3(20, 0, 10)]
			c2.generer(g)
			ok(c2.ville.centre.distance_to(c2.eviter[0]) > 120.0 and c2.nat_type.size() == a.nat_type.size(), "la ville évite une base existante (%d m)" % c2.ville.centre.distance_to(c2.eviter[0]))
			ok(absf(c2.hauteur(c2.eviter[0].x, c2.eviter[0].z) - _sans_ville(g).hauteur(c2.eviter[0].x, c2.eviter[0].z)) < 0.01, "le sol de la base n'a pas bougé")
			var b := Generateur.new()
			b.generer(g)
			ok(a.hauteurs == b.hauteurs and a.nat_pos == b.nat_pos, "même graine, même île")
		await get_tree().process_frame


func _lancer() -> void:
	print("Démarrage")
	Reseau.jouer_solo(NOM, 42)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	ok(m.charge and m.local != null, "monde chargé avec un joueur")
	ok(m.entites.de_genre("zombie").size() >= 13, "camp de zombies peuplé")
	ok(m.entites.de_genre("animal").size() >= 30, "faune présente")
	ok(m.entites.de_genre("pnj").size() == 3, "habitants au village")
	await attendre(1.0)
	ok(j().is_on_floor(), "le joueur touche le sol")


func _sol() -> void:
	var pire := 0.0
	var espace := m.get_world_3d().direct_space_state
	for k in 400:
		var x := randf_range(-400, 400)
		var z := randf_range(-400, 400)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 200, z), Vector3(x, -50, z), 1)
		var r := espace.intersect_ray(q)
		if not r.is_empty() and r["collider"].name == "Sol":
			pire = maxf(pire, absf(r["position"].y - m.gen.hauteur(x, z)))
	ok(pire < 0.05, "relief affiché et collision identiques (écart max %.3f m)" % pire)


func _bouger() -> void:
	print("Déplacement")
	sans_zombies()
	aller(plat())
	await attendre(0.5)
	var p := j().global_position
	Input.action_press("avant")
	Input.action_press("courir")
	await attendre(1.5)
	ok(j().etat == "course", "court")
	Input.action_release("avant")
	Input.action_release("courir")
	ok(j().global_position.distance_to(p) > 5.0, "avance de %.1f m" % j().global_position.distance_to(p))
	ok(j().souffle < 100.0, "le souffle baisse")
	await attendre(0.6)
	ok(j().fiche["xp"]["endurance"] > 0.0, "l'endurance progresse")


func _recolte() -> void:
	print("Récolte")
	sans_zombies()
	vider_sac()
	donner("hache_pierre", 1)
	en_main("hache_pierre")
	var arbre := -1
	for i in m.gen.nat_type.size():
		if m.gen.nat_type[i] == "arbre" and not m.nature.vides.has(i) and m.nature.autour(m.gen.nat_pos[i], 4.0).size() == 1:
			arbre = i
			break
	var a := m.gen.nat_pos[arbre]
	aller(a + Vector3(1.4, 0, 0))
	await attendre(0.3)
	for k in 12:
		m.actions.attaquer(Vector3.LEFT, Vector3.LEFT)
		await attendre(0.75)
		if m.nature.vides.has(arbre):
			break
	await attendre(0.4)
	ok(m.nature.vides.has(arbre), "l'arbre tombe")
	ok(Inventaire.compter(j().fiche["inv"], "bois") >= 4, "bois reçu : %d" % Inventaire.compter(j().fiche["inv"], "bois"))
	var b := m.gen.nat_type.find("branche")
	aller(m.gen.nat_pos[b])
	await attendre(0.2)
	m.actions.interagir("nature", b)
	ok(m.nature.vides.has(b) and Inventaire.compter(j().fiche["inv"], "branche") >= 1, "ramassage au sol")
	m.nature._repousser([b])
	ok(not m.nature.vides.has(b), "repousse")


func _craft() -> void:
	print("Fabrication")
	vider_sac()
	donner("branche", 3)
	donner("pierre", 3)
	donner("fibre", 2)
	m.actions.fabriquer("hache_pierre", 1)
	ok(Inventaire.compter(j().fiche["inv"], "hache_pierre") == 1 and Inventaire.compter(j().fiche["inv"], "pierre") == 0, "hache fabriquée, matériaux dépensés")
	m.actions.fabriquer("hache_pierre", 1)
	ok(Inventaire.compter(j().fiche["inv"], "hache_pierre") == 1, "refusé sans matériaux")
	donner("bois", 5)
	m.actions.fabriquer("planche", 1)
	ok(Inventaire.compter(j().fiche["inv"], "planche") == 0, "refusé sans établi")
	for o in DB.RECETTES:
		for c in DB.RECETTES[o]["cout"]:
			if not DB.OBJETS.has(c):
				ok(false, "recette %s : objet inconnu %s" % [o, c])


var base := Vector3.ZERO
func _construction() -> void:
	print("Construction")
	sans_zombies()
	base = plat()
	aller(base + Vector3(0, 0, 6))
	vider_sac()
	donner("bois", 150)
	donner("fibre", 50)
	donner("pierre", 50)
	var s := m.structures
	var f := s.accrocher("fondation", base, 0.3)
	ok(f["ok"], "fondation posable sur terrain plat")
	m.actions.construire("fondation", f["t"])
	var t1: Transform3D = f["t"]
	var f2 := s.accrocher("fondation", t1 * Vector3(2.6, 0, 0.2), 0.0)
	ok(f2["accroche"] and f2["t"].origin.distance_to(t1 * Vector3(3, 0, 0)) < 0.01, "la deuxième s'aligne sur la première")
	m.actions.construire("fondation", f2["t"])
	for d in [Vector3(0, 1.1, 1.5), Vector3(0, 1.1, -1.5), Vector3(-1.5, 1.1, 0)]:
		var w := s.accrocher("mur", t1 * d, 0.0)
		ok(w["ok"] and w["t"].origin.distance_to(t1 * Vector3(d.x, 0, d.z)) < 0.05, "mur accroché au bord")
		m.actions.construire("mur" if d.z <= 0 else "mur_porte", w["t"])
	var e := s.accrocher("toit", t1 * Vector3(0, 2.8, 0), 0.0)
	ok(e["ok"] and absf(e["t"].origin.y - t1.origin.y - 2.8) < 0.01, "toit accroché en haut des murs")
	m.actions.construire("toit", e["t"])
	ok(s.pieces.size() == 6, "6 pièces posées (%d)" % s.pieces.size())
	ok(not s.accrocher("mur", t1 * Vector3(0, 1.1, -1.5), 0.0)["t"].origin.is_equal_approx(t1 * Vector3(0, 0, -1.5)), "pas deux murs au même endroit")
	var porte := s.plus_proche(t1 * Vector3(0, 0, 1.5), 1.0, "mur_porte")
	m.structures.basculer_porte(porte)
	ok(s.pieces[porte]["ouverte"], "la porte s'ouvre")
	# On casse la première fondation : tout ce qu'elle portait tombe, pas le reste
	var sid := s.plus_proche(t1.origin, 0.5, "fondation")
	s.detruire(sid)
	ok(s.pieces.size() < 5 and s.plus_proche(f2["t"].origin, 0.5, "fondation") > 0, "effondrement sans la fondation (reste %d)" % s.pieces.size())
	for x in s.pieces.keys():
		s.detruire(x)


func _conteneurs() -> void:
	print("Coffres")
	vider_sac()
	donner("bois", 30)
	donner("fibre", 30)
	donner("pierre", 10)
	m.actions.construire("coffre", Transform3D(Basis(), base + Vector3(2, 0, 4)))
	m.actions.construire("etabli", Transform3D(Basis(), base + Vector3(-2, 0, 4)))
	var sid := m.structures.plus_proche(base + Vector3(2, 0, 4), 1.0, "coffre")
	ok(sid > 0, "coffre posé")
	var cle := "s:%d" % sid
	m.actions._ouvrir(j(), cle)
	for i in DB.TAILLE_INVENTAIRE:
		m.actions.deplacer("inv", i, cle, -1, false)
	ok(Inventaire.est_vide(j().fiche["inv"]), "tout est rangé dans le coffre")
	m.actions.fabriquer("planche", 2)
	ok(Inventaire.compter(j().fiche["inv"], "planche") == 4, "craft avec le contenu du coffre")
	m.actions.tout_prendre(cle)
	ok(Inventaire.est_vide(m.structures.pieces[sid]["contenu"]), "tout reprendre")
	m.actions.fermer_conteneur()
	m.interface.fermer_menu()
	aller(m.gen.caisses[0]["pos"] + Vector3(1, 0, 0))
	await attendre(0.1)
	var c = m.actions.cases(j(), "c:0")
	ok(c != null and not Inventaire.est_vide(c), "les caisses contiennent du butin")


func _zombie() -> void:
	print("Zombies")
	m.ciel.heure = 12.0
	sans_zombies()
	var p := plat()
	aller(p)
	vider_sac()
	await attendre(0.3)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(9, 0.3, 0), -PI / 2) as Zombie
	m.bruit(p, 25.0)
	var pv: float = j().fiche["pv"]
	ok(await jusqua(func(): return j().fiche["pv"] < pv, 14), "un zombie entend, approche et frappe")
	ok(j().fiche["infection"] > 0.0, "ses coups infectent")
	donner("machette", 1)
	en_main("machette")
	for k in 8:
		var d := z.global_position - j().global_position
		m.actions.attaquer(d.normalized(), d.normalized())
		await attendre(0.6)
		if z.mort:
			break
	ok(z.mort, "la machette le tue")
	# Devant un mur, il tape dessus
	sans_zombies()
	aller(p + Vector3(60, 0, 0))
	var pal := m.structures.poser("pieux", Transform3D(Basis(), p + Vector3(0, 0, 0)))
	m.entites.creer("zombie", {"type": "rodeur", "raid": p}, p + Vector3(0, 0.3, 7), PI)
	var s0: float = m.structures.pieces[pal]["pv"]
	ok(await jusqua(func(): return not m.structures.pieces.has(pal) or m.structures.pieces[pal]["pv"] < s0 - 1.0, 14), "une horde abîme les constructions")
	sans_zombies()
	if m.structures.pieces.has(pal):
		m.structures.detruire(pal)


func _capture() -> void:
	print("Capture par les zombies")
	sans_zombies()
	m._peupler_camp()
	vider_sac()
	donner("bois", 12)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	ok(j().mort, "le joueur tombe")
	await attendre(5.2)
	ok(not j().mort and j().en_cage and j().fiche["prison"] >= 0, "réveil dans une cage")
	ok(Inventaire.est_vide(j().fiche["inv"]), "le sac est perdu")
	var k: int = j().fiche["prison"]
	ok(j().global_position.distance_to(m.gen.cages[k]) < 2.0, "bien à l'intérieur (%.1f m)" % j().global_position.distance_to(m.gen.cages[k]))
	Input.action_press("avant")
	await attendre(1.2)
	Input.action_release("avant")
	ok(j().global_position.distance_to(m.gen.cages[k]) < 2.2, "on ne sort pas en marchant")
	var pv: float = j().fiche["pv"]
	await attendre(2.0)
	ok(j().fiche["pv"] >= pv, "les zombies laissent le prisonnier tranquille")
	m.actions.interagir("cage", k)
	ok(not j().en_cage, "cage forcée")
	sans_zombies()
	var sac: Sac = null
	for s in m.entites.de_genre("sac"):
		if s.donnees.get("joueur", false):
			sac = s
	ok(sac != null and Inventaire.compter(sac.contenu, "bois") == 12, "le sac attend dans le camp")
	aller(sac.global_position + Vector3(1, 0, 0))
	await attendre(0.1)
	m.actions._ouvrir(j(), "e:%d" % sac.eid)
	m.actions.tout_prendre("e:%d" % sac.eid)
	ok(Inventaire.compter(j().fiche["inv"], "bois") == 12, "sac récupéré")
	m.interface.fermer_menu()


var loup: Animal
func _dressage() -> void:
	print("Apprivoisement")
	sans_zombies()
	j().fiche["pv"] = 100.0
	aller(base + Vector3(0, 0, 9))
	vider_sac()
	donner("collier", 1)
	en_main("collier")
	await attendre(0.3)
	loup = m.entites.creer("animal", {"type": "loup"}, j().global_position + Vector3(5, 0.3, 0)) as Animal
	loup.blesser(45.0, null)
	var pris := false
	for k in 90:
		m.actions.dresser(loup.eid)
		await attendre(0.15)
		j().fiche["pv"] = 100.0
		if not loup.sauvage():
			pris = true
			break
	ok(pris, "le loup est apprivoisé")
	ok(Inventaire.compter(j().fiche["inv"], "collier") == 0, "le collier est utilisé")
	aller(base + Vector3(18, 0, 9))
	ok(await jusqua(func(): return loup.global_position.distance_to(j().global_position) < 6.0, 12), "il suit son maître")
	var z := m.entites.creer("zombie", {"type": "rodeur"}, loup.global_position + Vector3(5, 0.3, 0)) as Zombie
	ok(await jusqua(func(): return z.pv < z.pv_max, 10), "il attaque les zombies")
	sans_zombies()


func _travail() -> void:
	print("Travail à la base")
	var sid := m.structures.plus_proche(base + Vector3(2, 0, 4), 1.5, "coffre")
	aller(base + Vector3(0, 0, 8))
	await attendre(0.2)
	loup.pv = loup.pv_max
	loup.global_position = j().global_position + Vector3(1, 0.3, 1)
	loup.sac = {}
	m.actions.ordonner(loup.eid, "travailler")
	loup.sac = {"branche": 9}
	Engine.time_scale = 4.0
	var fait := await jusqua(func(): return not Inventaire.est_vide(m.structures.pieces[sid]["contenu"]), 300)
	Engine.time_scale = 1.0
	ok(fait, "il récolte et remplit le coffre")


func _tir() -> void:
	print("Tir")
	sans_zombies()
	var p := plat()
	aller(p)
	vider_sac()
	donner("arc", 1)
	donner("fleche", 10)
	en_main("arc")
	await attendre(0.5)
	var z := m.entites.creer("zombie", {"type": "brute"}, p + Vector3(8, 0.3, 0)) as Zombie
	await attendre(0.1)
	var but := z.global_position + Vector3.UP * 1.4 - (j().global_position + Vector3.UP * 1.42)
	m.actions.attaquer(but.normalized(), but.normalized())
	ok(await jusqua(func(): return z.pv < z.pv_max, 3), "la flèche touche")
	donner("fusil", 1)
	donner("cartouche", 5)
	en_main("fusil")
	await attendre(1.0)
	var pv := z.pv
	but = z.global_position + Vector3.UP * 1.4 - (j().global_position + Vector3.UP * 1.42)
	m.actions.attaquer(but.normalized(), but.normalized())
	await attendre(0.2)
	ok(z.pv < pv - 20.0, "le fusil fait %d dégâts" % (pv - z.pv))
	sans_zombies()


func _sauvegarde() -> void:
	print("Sauvegarde")
	m.ciel.jour = 3
	var jour := m.ciel.jour
	var nb := m.structures.pieces.size()
	var pos := j().global_position
	var vides := m.nature.vides.size()
	donner("machette", 1)
	m.enregistrer()
	ok(FileAccess.file_exists(Monde.chemin(NOM)), "fichier écrit")
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	ok(m.gen.graine == 42 and m.ciel.jour == jour, "même île, même jour")
	ok(m.structures.pieces.size() == nb, "constructions retrouvées (%d)" % nb)
	ok(m.nature.vides.size() == vides, "arbres coupés toujours coupés")
	ok(Inventaire.compter(j().fiche["inv"], "machette") == 1, "inventaire retrouvé")
	ok(j().global_position.distance_to(pos) < 2.0, "position retrouvée")
	ok(m.entites.de_genre("animal").any(func(a): return a.maitre == j().ident), "l'animal est toujours là")


func appuyer(a: String, duree := 0.1) -> void:
	Input.action_press(a)
	await attendre(duree)
	Input.action_release(a)
	await attendre(0.05)


## Mêmes gestes qu'un joueur : clavier et souris, sans appeler les règles directement.
func _commandes() -> void:
	print("Commandes du joueur")
	sans_zombies()
	vider_sac()
	donner("hache_pierre", 1)
	donner("bois", 20)
	donner("cuir", 1)
	aller(base + Vector3(0, 0, -5))
	j().lacet = 0.0
	j().tangage = -0.6
	await attendre(0.6)
	m.interface.ouvrir_menu("Construction")
	ok(not m.jeu_actif(), "le menu bloque les gestes")
	m.interface._valider("Construction", "fondation", 1)
	await attendre(0.3)
	ok(j().construction.active() and m.jeu_actif(), "mode construction")
	var n := m.structures.pieces.size()
	await appuyer("frapper", 0.15)
	ok(m.structures.pieces.size() == n + 1, "clic gauche pose la fondation")
	await appuyer("viser")
	ok(not j().construction.active(), "clic droit quitte la construction")
	var arbre := -1
	for i in m.gen.nat_type.size():
		if m.gen.nat_type[i] == "arbre" and not m.nature.vides.has(i) and m.nature.autour(m.gen.nat_pos[i], 4.5).size() == 1:
			arbre = i
	aller(m.gen.nat_pos[arbre] + Vector3(0, 0, 1.5))
	j().lacet = 0.0
	j().tangage = -0.1
	await attendre(0.4)
	await appuyer("frapper", 1.2)
	ok(m.nature._degats.get(arbre, 0.0) > 0.0 or m.nature.vides.has(arbre), "clic gauche coupe l'arbre visé")
	var b := -1
	for i in m.gen.nat_type.size():
		if m.gen.nat_type[i] == "caillou" and m.nature.autour(m.gen.nat_pos[i], 5.0).size() == 1:
			b = i
	aller(m.gen.nat_pos[b] + Vector3(0, 0, 1.0))
	await attendre(0.4)
	ok(j().cible.get("genre", "") == "nature", "E propose de ramasser : %s" % j().cible.get("texte", "rien"))
	await appuyer("interagir")
	ok(m.nature.vides.has(b), "E ramasse")
	# Un seul coup : le geste se joue puis s'arrête
	await attendre(1.0)
	await appuyer("frapper", 0.1)
	ok(j()._geste != "" or j()._arbre["parameters/tir/active"], "le coup part")
	await attendre(1.6)
	ok(j()._geste == "" and not j()._arbre["parameters/tir/active"], "le coup s'arrête tout seul")
	en_main("hache_pierre")
	await attendre(0.5)
	await appuyer("frapper", 0.05)
	ok(j()._geste == "hache", "la hache a son propre geste")
	await attendre(1.0)
	ok(j()._geste == "", "le geste de la hache s'arrête")
	vider_sac()
	await appuyer("frapper", 0.05)
	ok(j()._arbre["parameters/tir/active"], "à mains nues, le poing part")
	await attendre(1.6)
	ok(not j()._arbre["parameters/tir/active"], "le poing s'arrête")
	var ici := j().global_position
	await appuyer("esquive")
	ok(j().etat == "roulade", "roulade")
	await attendre(1.0)
	ok(j().etat != "roulade" and j().global_position.distance_to(ici) > 2.0, "la roulade avance de %.1f m puis s'arrête" % j().global_position.distance_to(ici))
	var tete: float = await hauteur_tete()
	await appuyer("accroupi")
	await attendre(0.6)
	var tete_bas: float = await hauteur_tete()
	ok(tete_bas < tete - 0.35, "accroupi, la tête descend (%.2f puis %.2f m)" % [tete, tete_bas])
	ok(j()._forme.height < 1.3, "accroupi, on passe sous les obstacles")
	await appuyer("accroupi")
	await attendre(0.6)
	ok(absf(await hauteur_tete() - tete) < 0.1, "se relève")
	await appuyer("sauter", 0.1)
	ok(not j().is_on_floor(), "saute")
	for o in Interface.ONGLETS:
		m.interface.ouvrir_menu(o)
		await attendre(0.1)
	m.interface.fermer_menu()
	ok(m.jeu_actif(), "tous les onglets s'ouvrent")


## Hauteur de la tête telle qu'on la voit, retouches de posture comprises.
var _suivi: BoneAttachment3D
func hauteur_tete() -> float:
	if _suivi == null:
		_suivi = BoneAttachment3D.new()
		_suivi.bone_name = "Head"
		j().posture.get_skeleton().add_child(_suivi)
		await attendre(0.1)
	return _suivi.global_position.y - j().global_position.y


# ============================================================ La grande ville

func _sans_ville(g: int) -> Generateur:
	var a := Generateur.new()
	a.graine = g
	a._alea.seed = g
	a._generer_relief()
	a._choisir_lieux()
	for l in a.lieux:
		a._aplanir(l["pos"], l["rayon"])
	return a


func _plan_ville(a: Generateur) -> void:
	var v := a.ville
	var pire := INF
	for l in a.lieux:
		if l["type"] != "ville":
			pire = minf(pire, l["pos"].distance_to(v.centre) - l["rayon"])
	ok(pire > 95.0, "la ville ne touche aucun autre lieu (%d m)" % pire)
	var plat_ := true
	for k in 40:
		var q := v.enceinte[k % 8].lerp(v.enceinte[(k + 1) % 8], (k / 8) / 5.0)
		plat_ = plat_ and absf(a.hauteur(v.centre.x + q.x, v.centre.z + q.y) - v.centre.y) < 0.05
	ok(plat_ and v.centre.y >= 3.0, "terrain plat sous les remparts, au-dessus de l'eau (%.1f m)" % v.centre.y)
	var genes := 0
	for i in v.terrains.size():
		for k in i:
			genes += int(v._emprise(v.terrains[i]).grow(0.3).intersects(v._emprise(v.terrains[k])))
			if v._emprise(v.terrains[i]).grow(0.3).intersects(v._emprise(v.terrains[k])):
				print("    ", v.terrains[i]["type"], v._emprise(v.terrains[i]), " touche ", v.terrains[k]["type"], v._emprise(v.terrains[k]))
		for r in v.rues:
			genes += int(v._emprise(v.terrains[i]).intersects(r))
			if v._emprise(v.terrains[i]).intersects(r):
				print("    ", v.terrains[i]["type"], v._emprise(v.terrains[i]), " sur la rue ", r)
	ok(v.terrains.size() >= 35 and genes == 0, "%d bâtiments, aucun ne se chevauche ni ne coupe une rue (%d)" % [v.terrains.size(), genes])


func _nouvelle_societe() -> Societe:
	var s := Societe.new()
	s.preparer(PlanVille.new(42, Vector3.ZERO))
	s.fonder(42, 1, 8.0)
	return s


func _economie() -> void:
	print("Économie de la ville")
	seed(3)
	var s := _nouvelle_societe()
	var debut := s.population()
	for d in 30:
		s.avancer(2 + d, 8.0)
	print("    laissée seule : %d puis %d habitants en 30 jours, %.1f jours de vivres" % [debut, s.population(), s.jours_de_vivres()])
	ok(s.population() > debut and s.population() < debut * 2.2, "la ville se repeuple lentement")
	ok(s.effectif("fermier") > 0 and s.effectif("garde") > 0 and s.effectif("maire") == 1, "chaque métier est tenu")
	var logis := {}
	for g in s.gens.values():
		logis[[g["logis"], g["lit"]]] = logis.get([g["logis"], g["lit"]], 0) + 1
	logis.erase([-1, -1])
	ok(logis.values().max() == 1, "un lit chacun")
	# Pillage : on vide les vivres chaque jour
	s = _nouvelle_societe()
	for h in 12 * 24:
		for o: String in Societe.RATIONS:
			s.prelever(o, s.stock(o))
		s.avancer(2 + h / 24, h % 24)
	print("    pillée sans arrêt : %d habitants, %d tombes" % [s.population(), s.tombes.size()])
	ok(s.population() < debut * 0.7 and not s.tombes.is_empty(), "sans vivres, elle se vide")
	ok(s.gens.size() >= 4, "un noyau s'accroche")
	# Puis on l'aide
	var bas := s.population()
	for d in 25:
		s.deposer("legumes", 60)
		s.avancer(14 + d, 8.0)
	ok(s.population() > bas, "aidée, elle se repeuple (%d puis %d)" % [bas, s.population()])
	# Massacre
	s = _nouvelle_societe()
	var morts := []
	for id: int in s.gens.keys().slice(0, 25):
		morts.append(s.gens[id]["nom"])
		s.deces(id, 1, "meurtre")
	var reste := s.population()
	var temoin := _nouvelle_societe()
	for d in 8:
		s.avancer(2 + d, 8.0)
		temoin.avancer(2 + d, 8.0)
	ok(s.population() - reste <= maxi(temoin.population() - debut, 3), "après un massacre, on ne vient plus (%d arrivées contre %d)" % [s.population() - reste, temoin.population() - debut])
	ok(s.gens.values().all(func(g): return not g["nom"] in morts), "aucun mort n'est revenu")
	var copie := Societe.new()
	copie.preparer(PlanVille.new(42, Vector3.ZERO))
	copie.importer(bytes_to_var(var_to_bytes(s.exporter())))
	ok(copie.gens == s.gens and copie.coffres == s.coffres and copie.tombes == s.tombes, "tout se sauvegarde")
	var t := Time.get_ticks_msec()
	s.avancer(40, 8.0)
	print("    30 jours simulés en %d ms" % (Time.get_ticks_msec() - t))


func _libre_ici(forme: CapsuleShape3D, p: Vector3) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.transform.origin = p
	q.collision_mask = 1
	return m.get_world_3d().direct_space_state.intersect_shape(q, 4).filter(func(r): return not r["collider"].has_meta("porte_ville"))


## Un joueur passe partout : le long de chaque chemin intérieur, étages compris, et dans chaque rue.
func _ville_passages() -> void:
	print("Ville : on entre partout")
	await get_tree().physics_frame
	var v := m.ville
	var forme := CapsuleShape3D.new()
	forme.radius = 0.24
	forme.height = 1.3
	var bloques := []
	var portes := 0
	var etages := 0
	for i in v.plan.terrains.size():
		if v.etats[i][0] in ["libre", "chantier"]:
			continue
		var b := v._plans[i]
		var t := v.plan.repere(v.plan.terrains[i])
		portes += int(v.portes[i] != null)
		etages += b.etages
		for l in b.liens:
			var de := t * b.noeuds[l.x]
			var a := t * b.noeuds[l.y]
			var n := ceili(de.distance_to(a) / 0.3)
			for k in n + 1:
				var r := _libre_ici(forme, de.lerp(a, float(k) / n) + Vector3.UP * 1.12)
				if not r.is_empty():
					bloques.append("%s (%d) lien %s à %.1f m" % [b.type, i, l, de.distance_to(a) * k / n])
					break
		# Tout est relié à la porte d'entrée
		for k in b.noeuds.size():
			if v._reseau(i).get_id_path(0, k).is_empty():
				bloques.append("%s (%d) noeud %d isolé" % [b.type, i, k])
	for x in bloques.slice(0, 12):
		print("    ", x)
	ok(bloques.is_empty(), "%d bâtiments ouverts, %d étages, rien ne bloque le passage" % [portes, etages])
	var perdus := 0
	var murs := 0
	forme.height = 1.6
	for i in v.plan.terrains.size():
		if v.etats[i][0] == "libre":
			continue
		var c := v._dehors(v.plan.monde(v.plan.portes[i % 3]["pos"]), v._reseau(i).get_point_position(0))
		perdus += int(c.size() < 3)
		for k in range(1, c.size()):
			var n := ceili(c[k - 1].distance_to(c[k]) / 0.5)
			for e in n + 1:
				if not _libre_ici(forme, c[k - 1].lerp(c[k], float(e) / maxi(n, 1)) + Vector3.UP * 1.0).is_empty():
					if murs < 8:
						print("    trajet vers %s (%d) bloqué en %s : %s" % [v._plans[i].type, i, v.plan.local(c[k - 1].lerp(c[k], float(e) / maxi(n, 1))), _libre_ici(forme, c[k - 1].lerp(c[k], float(e) / maxi(n, 1)) + Vector3.UP * 1.0)[0]["collider"]])
					murs += 1
					break
	ok(perdus == 0 and murs == 0, "chaque porte se rejoint depuis l'entrée de la ville (%d perdus, %d murs)" % [perdus, murs])
	# Une vraie porte, avec le vrai joueur
	var maison := -1
	for i in v.plan.terrains.size():
		if v.plan.terrains[i]["type"] == "maison" and v.etats[i][0] == "habitee":
			maison = i
			break
	var devant := v._reseau(maison).get_point_position(0)
	aller(devant)
	await attendre(0.3)
	m.actions.interagir("porte_ville", maison)
	ok(await jusqua(func(): return v.portes[maison]["angle"] > 0.95, 2.0), "la porte s'ouvre")
	var dans := v._reseau(maison).get_point_position(1)
	j().lacet = atan2(-(dans.x - devant.x), -(dans.z - devant.z))
	Input.action_press("avant")
	var entre: bool = await jusqua(func(): return v.batiment_a(j().global_position) == maison, 3.0)
	Input.action_release("avant")
	ok(entre and v.abri(j().global_position), "le joueur entre, il est à l'abri du froid")


func _ville_vie() -> void:
	print("Ville : la population")
	var v := m.ville
	aller(v.plan.monde(Vector2(0, 8)))
	m.ciel.heure = 10.0
	await attendre(1.5)
	var c := m.entites.de_genre("citoyen")
	ok(c.size() == v.societe.gens.size() and c.size() > 40, "%d habitants présents" % c.size())
	var etats := {}
	for x: Citoyen in c:
		etats[x.etat] = etats.get(x.etat, 0) + 1
	print("    à 10 h : ", etats)
	ok(etats.get("travaille", 0) > 20, "le jour, la plupart travaillent")
	var avant := {}
	for x: Citoyen in c:
		avant[x.eid] = x.global_position
	m.ciel.heure = 12.4
	await attendre(6.0)
	var bouge := c.filter(func(x): return x.global_position.distance_to(avant[x.eid]) > 1.5).size()
	ok(bouge > 15, "à midi, ils se déplacent (%d)" % bouge)
	ok(c.all(func(x): return v.contient(x.global_position, 16.0) and absf(x.global_position.y - v.plan.centre.y) < 12.0), "personne ne s'égare")
	m.ciel.heure = 1.0
	v._placer_tous()
	await attendre(0.3)
	var dort := c.filter(func(x): return x.etat == "dort").size()
	ok(dort > c.size() * 0.7, "la nuit, ils dorment (%d sur %d)" % [dort, c.size()])
	m.ciel.heure = 10.0
	v._placer_tous()
	var x: Citoyen = c.filter(func(e): return e.metier == "marchand")[0]
	aller(x.global_position + Vector3(0, 0, 1.2))
	await attendre(0.2)
	m.actions.interagir("citoyen", x.eid)
	ok(m.interface._dialogue.visible and x.nom in m.interface._dialogue_txt.text, "on leur parle : " + m.interface._dialogue_txt.text)
	m.interface._dialogue.visible = false


func _ville_reserves() -> void:
	print("Ville : les réserves")
	var v := m.ville
	v.ennemis.clear()
	ok(v.coffres.size() == 5 and v.registre != Vector3.INF, "cinq réserves et un registre")
	vider_sac()
	donner("baies", 10)
	m.actions.teleporter(j(), v.coffres[0] + Vector3.UP * 0.2)
	await attendre(0.2)
	var baies := v.stock("baies")
	m.actions.interagir("conteneur", "v:0")
	ok(m.interface.conteneur_ouvert() == "v:0", "la réserve s'ouvre")
	m.actions.deplacer("inv", 0, "v:0", -1, false)
	ok(v.stock("baies") == baies + 10 and not v.ennemi_public(j()), "déposer des vivres nourrit la ville")
	# Voler devant un habitant
	var t: Citoyen = m.entites.de_genre("citoyen")[0]
	t.sort = "fuite"
	t.chemin = PackedVector3Array()
	t.but = {"refuge": true}
	t.attente = 20.0
	t.placer(j().global_position + Vector3(0.6, 0, 0))
	t.etat = "repos"
	await get_tree().physics_frame
	m.actions.tout_prendre("v:0")
	ok(v.ennemi_public(j()), "voler devant témoin fâche la ville")
	m.actions.fermer_conteneur()
	m.interface.fermer_menu()
	m.actions.teleporter(j(), v.registre + Vector3(0, 0.2, 0))
	await attendre(0.2)
	m.actions.interagir("registre", 0)
	ok(m.interface._registre.visible, "le registre s'ouvre")
	m.interface._registre.visible = false
	donner("bois", 60)
	var pieces := m.structures.pieces.size()
	m.actions.construire("fondation", Transform3D(Basis(), v.plan.monde(Vector2(-9, -9), 0.1)))
	ok(m.structures.pieces.size() == pieces, "on ne bâtit pas chez eux")


var _mort := ""
func _ville_violence() -> void:
	print("Ville : tuer a des conséquences")
	var v := m.ville
	v.ennemis.clear()
	v._torts.clear()
	m.ciel.heure = 10.0
	v._placer_tous()
	var c: Citoyen = m.entites.de_genre("citoyen").filter(func(e): return e.metier == "marchand")[0]
	aller(c.global_position + Vector3(0, 0, 1.3))
	await attendre(0.2)
	c.blesser(8.0, j())
	ok(not v.ennemi_public(j()) and c.sort == "fuite", "un coup maladroit est pardonné, mais il fuit")
	var nb := v.societe.gens.size()
	_mort = c.nom
	c.blesser(500.0, j())
	ok(v.societe.gens.size() == nb - 1 and _mort in v.societe.tombes, "%s est mort et a sa tombe" % _mort)
	ok(v.ennemi_public(j()), "la ville devient hostile")
	ok(await jusqua(func(): return m.entites.de_genre("citoyen").any(func(e): return e.metier == "garde" and e.sort == "combat"), 3), "les gardes attaquent")
	j().fiche["pv"] = 100.0
	ok(await jusqua(func(): return j().fiche["pv"] < 99.0, 25), "un garde frappe le joueur")
	v.ennemis.clear()
	await attendre(1.0)
	ok(m.entites.de_genre("citoyen").all(func(e): return e.sort != "combat"), "la rancune passe, ils reprennent leur poste")
	# Un zombie qui entre est abattu
	j().fiche["pv"] = 100.0
	var p := v.plan.monde(v.plan.portes[2]["pos"] - Vector2(0, 6), 0.2)
	aller(p + Vector3(0, 0, 25))
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p)
	ok(await jusqua(func(): return not is_instance_valid(z) or z.mort, 25), "les gardes tuent le zombie")
	m.ciel.jour += 3
	await attendre(1.5)
	ok(v.societe.gens.values().all(func(g): return g["nom"] != _mort), "trois jours après, personne ne l'a remplacé")


func _ville_sauvegarde() -> void:
	print("Ville : sauvegarde")
	var noms := m.ville.societe.gens.values().map(func(g): return g["nom"])
	var vivres := m.ville.societe.rations()
	var etats := m.ville.etats.duplicate(true)
	await _recharger()
	ok(m.ville.societe.gens.values().map(func(g): return g["nom"]) == noms, "mêmes habitants (%d)" % noms.size())
	ok(_mort in m.ville.societe.tombes and not _mort in noms, "le mort est resté mort")
	ok(absf(m.ville.societe.rations() - vivres) < 3.0 and m.ville.etats == etats, "mêmes réserves, mêmes maisons")
	# Partie commencée avant l'arrivée de la ville, avec une base bâtie à cet endroit
	m.enregistrer()
	var s := m._lire(NOM)
	s.erase("ville")
	s.erase("eviter")
	var c := m.gen.ville.centre + Vector3(10, 0, 10)
	s["structures"] = [{"sid": 1, "type": "coffre", "t": Transform3D(Basis(), c), "pv": 100.0, "contenu": Inventaire.vide(24)}]
	var f := FileAccess.open(Monde.chemin(NOM), FileAccess.WRITE)
	f.store_var(s)
	f.close()
	await _recharger(false)
	ok(m.ville.plan.centre.distance_to(c) > 120.0 and m.structures.pieces.size() == 1 and m.ville.societe.gens.size() > 40, "ancienne partie : la ville se pose à %d m de la base" % m.ville.plan.centre.distance_to(c))


func _recharger(ecrire := true) -> void:
	if ecrire:
		m.enregistrer()
	Reseau.sauvegarde = ""
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
