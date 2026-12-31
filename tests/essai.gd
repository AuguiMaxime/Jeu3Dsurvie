extends Node
## Essais automatiques du jeu, sans fenêtre :
##   godot --headless --path . res://tests/essai.tscn
## Un seul groupe : ajouter par exemple "-- animaux" (voir GROUPES).
## Code de sortie 0 si tout passe.

const NOM := "essai_auto"
const GROUPES := {
	"generation": [],
	"base": ["_sol", "_bouger", "_recolte", "_craft", "_construction", "_conteneurs", "_commandes"],
	"survie": ["_construction", "_detruire", "_portes_sens", "_gourde", "_infection", "_panneaux", "_autour", "_loot_revient", "_jour_et_nuit", "_illimite", "_fouilles", "_mondes"],
	"cultures": ["_potager", "_eau_de_pluie", "_cultures_sauvegarde"],
	"detruire": ["_construction", "_detruire", "_portes_sens"],
	"fouille": ["_fouilles", "_mondes"],
	"combat": ["_zombie", "_capture", "_tir"],
	"zombies": ["_murs", "_fuite", "_en_courant"],
	"styles": ["_styles"],
	"assommer": ["_assommer_chance", "_assommer_zombie", "_assommer_humain", "_assommer_ville", "_assommer_duel"],
	"captifs": ["_captifs_zombie", "_captifs_poteau", "_captifs_cellule", "_captifs_ville"],
	"hordes": ["_reveil_tranquille", "_horde", "_perche"],
	"defense": ["_ville_defense", "_ville_reveil"],
	"armes": ["_armes_toutes"],
	"tir": ["_tir", "_chargeur", "_explosifs", "_maux", "_armes_sauvegarde"],
	"pieges": ["_etabli", "_pieges", "_pieges_sauvegarde"],
	"blobs": ["_construction", "_conteneurs", "_blob_immortel", "_blob_achat", "_blob_travail", "_blob_atelier", "_blob_jardin", "_blob_elevage", "_blob_tout", "_marche", "_blob_sauvegarde"],
	"animaux": ["_construction", "_conteneurs", "_dressage", "_travail", "_sauvegarde"],
	"elevage": ["_chien", "_blesse", "_inconscient", "_enclos", "_naissance", "_elevage_sauvegarde", "_ferme", "_repas_seuls"],
	"ordres": ["_compagnon", "_passage", "_emmure", "_se_defend", "_conge", "_collier", "_especes", "_a_la_base", "_panneau", "_centres", "_survivants", "_aguerri", "_ordres_sauvegarde"],
	"economie": [],
	"textes": [],
	"ville": ["_ville_passages", "_ville_vie", "_ville_reserves", "_ville_violence", "_ville_sauvegarde"],
	"gardes": ["_ville_violence"],
	"prouts": ["_prouts"],
	"sons": ["_sons"],
	"crochetage": ["_crochetage", "_crochet_coffre", "_crochet_chez_eux"],
	"panique": ["_panique"],
	"panique_monde": ["_panique"],     # tous les villages de la grande carte : à demander
	"prison": ["_vol_en_ville", "_prison", "_evasion", "_prison_payer", "_prison_sauvegarde", "_boite"],
	"factions": ["_dons", "_traque"],
	"gouverner": ["_achat", "_gestion", "_renoncer", "_conquete", "_gouverner_sauvegarde"],
	"batir": ["_batir_logis", "_batir_achat", "_batir_piece", "_batir_maison", "_batir_parcelles", "_batir_sauvegarde"],
	"fonder": ["_fonder", "_fonder_maison", "_peupler", "_enlever", "_ouvriers", "_ateliers", "_ville_vivante", "_palissade", "_fonder_sauvegarde"],
	"acheteurs": ["_acheteurs"],
	"rescapes": ["_rescapes"],
	"guerre": ["_declaration", "_vengeance", "_raid", "_defenses", "_expedition", "_roi"],
	"survivant": ["_survivant", "_raccourcis"],
	"tenue": ["_couture", "_vestiaire", "_glisser", "_usure", "_tenue_sauvegarde"],
	"plans": ["_plans", "_plans_objets", "_plans_butin", "_plans_sauvegarde"],
	"vehicules": ["_garage", "_conduite", "_animal_a_bord", "_essence", "_coffre_auto", "_renverser", "_atelier", "_garage_sauvegarde"],
	"vol": ["_vol", "_vehicules_sauvegarde"],
	"nations": ["_nations", "_nations_armes", "_nations_eteinte", "_nations_temps", "_nations_sauvegarde"],
	"monde": ["_grand_monde", "_grand_entrer", "_grand_fouilles", "_grand_grottes", "_grand_boss", "_grand_mort", "_grand_sauvegarde"],
	"aerodromes": ["_grand_vehicules"],
	"vie": ["_vie_lieux", "_vie_nid", "_vie_ancienne"],
	"rencontres": ["_vie_appel"],
	"services": ["_vie_services", "_voisins"],
	"refuge": ["_refuge_couvert"],
	"blober": ["_blober", "_blober_derange", "_blober_loin", "_blobs_de_ville"],
	"commerces": ["_commerces_partout", "_commerces_nuit", "_commerces_refuge"],
	"bruit": ["_errants", "_detonations", "_errants_reveil"],
	"geolier": ["_geolier_emporte"],
	"bagne": ["_bagne_places", "_bagne_travail", "_bagne_evasion", "_bagne_revolte", "_bagne_ou_prison", "_bagne_sauvegarde"],
	"convois": ["_convois_route", "_convois_horde", "_convois_brigands", "_convois_tues", "_convois_reveil"],
	"regrets": ["_regrets_mado", "_regrets_bivouac", "_regrets_demandeur", "_regrets_sauvegarde"],
	"evenements": ["_alcool", "_passants", "_arene", "_quetes_criees", "_racket", "_raid_paye", "_hasard"],
	"gladiateurs": ["_glad_lieux", "_glad_defis", "_glad_perdre", "_glad_pari", "_glad_bete"],
	"glad_bete": ["_glad_bete"],
	"editeur": [],
	"arenes_editeur": [],
	"souterrains": [],
	"camps": [],
	"casino": ["_casino_regles", "_casino_ville", "_casino_jouer"],
}
const SANS_MONDE := ["generation", "textes", "economie", "editeur", "arenes_editeur", "souterrains", "camps", "refuge"]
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
	if "camps" in choix:
		await _camps_editeur()
	if "arenes_editeur" in choix:
		await _arenes_editeur()
	if "souterrains" in choix:
		await _souterrains()
	if "editeur" in choix:
		await _editeur()
	if "refuge" in choix:
		await _refuge_couvert()
	if "textes" in choix:
		_textes()
	if "economie" in choix:
		_economie()
		_finances()
	if "survivant" in choix:
		Reglages.apparence = Apparence.FEMME.duplicate()      # comme après l'écran de création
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


## Villes ajoutées après coup qui ont trouvé leur place (voir Bourgs).
func _bourgs() -> int:
	return m.gen.bourgs.filter(func(b): return b.has("pos") and Bourgs.fiche(b)["genre"] == "ville").size()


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


## Tout est oublié : ni rancune, ni dette, ni guerre.
func calmer() -> void:
	for v: Ville in m.villes.values():
		v.ennemis.clear()
		v._torts.clear()
	for c in ["relations", "dettes", "dons"]:
		j().fiche.erase(c)
	m.factions.guerres.clear()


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
	Reseau.petite_ile = not ["monde", "aerodromes", "vie", "rencontres", "services", "commerces", "convois", "bruit", "panique_monde", "nations", "bagne", "geolier", "evenements", "regrets", "casino", "gladiateurs", "glad_bete"].any(func(g): return g in OS.get_cmdline_user_args())
	Reseau.jouer_solo(NOM, 42)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 90000)      # large : avec --fixed-fps, les images défilent plus vite que le chargement
	m = get_tree().current_scene as Monde
	if m and m.hordes:            # une horde de passage fausserait les autres essais ; elles ont le leur
		m.hordes.maximum = 0
		m.hordes.liste.clear()
		m.convois.actifs = false
		m.convois.liste.clear()
		m.errants.actifs = false
		m.evenements.actifs = false
	ok(m.charge and m.local != null, "monde chargé avec un joueur")
	if not m.grand:
		ok(m.entites.de_genre("zombie").size() >= 6, "camp de zombies peuplé")
		ok(m.entites.de_genre("animal").size() >= 30, "faune présente")
	ok(m.entites.de_genre("pnj").size() == Histoire.HABITANTS.size(), "habitants au village")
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
	m.structures.basculer_porte(porte, j().global_position)
	ok(s.pieces[porte]["ouverte"], "la porte s'ouvre")
	# On casse la première fondation : tout ce qu'elle portait tombe, pas le reste
	var sid := s.plus_proche(t1.origin, 0.5, "fondation")
	s.detruire(sid)
	ok(s.pieces.size() < 5 and s.plus_proche(f2["t"].origin, 0.5, "fondation") > 0, "effondrement sans la fondation (reste %d)" % s.pieces.size())
	for x in s.pieces.keys():
		s.detruire(x)


func _tenir_e(duree: float) -> void:
	Input.action_press("interagir")
	await attendre(duree)
	Input.action_release("interagir")
	await attendre(0.2)


func _regarder(q: Vector3) -> void:
	var d := q - (j().global_position + Vector3.UP * 1.6)
	j().lacet = atan2(-d.x, -d.z)
	j().tangage = atan2(d.y, Vector2(d.x, d.z).length())
	await attendre(0.3)


func _detruire() -> void:
	print("Détruire une structure")
	sans_zombies()
	vider_sac()
	var p := plat()
	var s := m.structures
	var e := s.poser("etabli", Transform3D(Basis(), p))
	var mur := s.poser("palissade", Transform3D(Basis(), p + Vector3(6, 0, 0)))
	await _devant(e)
	j().tangage = 0.5
	await attendre(0.2)
	ok(j().cible.get("detruire", -1) == e and "détruire" in j().cible["texte"], "l'établi : %s" % j().cible.get("texte", "rien"))
	await _tenir_e(0.1)
	ok(m.interface.panneau.visible and s.pieces.has(e), "un appui court ouvre toujours son panneau")
	m.interface.panneau.fermer()
	await attendre(0.2)
	await _tenir_e(0.8)
	ok(not m.interface.panneau.visible and s.pieces.has(e), "relâcher trop tôt ne fait rien")
	await _tenir_e(1.8)
	ok(not s.pieces.has(e) and _compte("bois") > 0, "rester appuyé le détruit et rend la moitié")
	# En mode construction, sans changer d'outil
	aller(p + Vector3(6, 0, 3))
	await attendre(0.3)
	await _regarder(p + Vector3(6, 0.9, 0))
	j().construction.commencer("mur")
	await attendre(0.2)
	await _tenir_e(1.8)
	ok(not s.pieces.has(mur) and j().construction.active(), "pareil pendant qu'on construit")
	j().construction.arreter()
	# Un appui ne détruit qu'une chose
	var a := s.poser("palissade", Transform3D(Basis(), p + Vector3(6, 0, 0)))
	var b := s.poser("palissade", Transform3D(Basis(), p + Vector3(6, 0, -0.7)))
	await attendre(0.2)
	await _tenir_e(3.6)
	ok(int(s.pieces.has(a)) + int(s.pieces.has(b)) == 1, "un appui ne détruit qu'une chose à la fois")
	for x in [a, b]:
		s.detruire(x)


func _portes_sens() -> void:
	print("Portes à double sens")
	var p := plat()
	var s := m.structures
	for cote: float in [1.0, -1.0]:
		var sid := s.poser("mur_porte", Transform3D(Basis(Vector3.UP, 0.7), p))
		var ici: Vector3 = s.pieces[sid]["t"] * Vector3(0, 0, 1.2 * cote)
		aller(ici)
		m.actions.interagir("porte", sid)
		await attendre(0.5)
		var bout: Vector3 = s.pieces[sid]["t"].affine_inverse() * (s.pieces[sid]["noeud"].get_node("Porte").global_transform * Vector3(1.1, 0, 0))
		ok(bout.z * cote < -0.8, "porte posée : elle s'ouvre à l'opposé (%.1f)" % bout.z)
		s.detruire(sid)
	var v := m.ville
	for i in v.portes.size():
		if v.portes[i] == null or v.etats[i][0] != "habitee":
			continue
		for cote: float in [1.0, -1.0]:
			v.portes[i]["ouverte"] = false
			v.portes[i]["passage"] = false
			aller(v.portes[i]["centre"] + v.plan.repere(v.plan.terrains[i]).basis.z * 1.3 * cote)
			await jusqua(func(): return v.portes[i]["angle"] == 0.0, 3.0)
			m.actions.interagir("porte_ville", "hauteroche:%d" % i)
			await jusqua(func(): return v.portes[i]["angle"] == 1.0, 3.0)
			var corps: Node3D = v.portes[i]["battants"][0][0]
			var bout := corps.transform * Vector3(0.9 * v.portes[i]["battants"][0][1], 0, 0)
			ok((bout.z - corps.position.z) * cote < -0.6, "porte de maison : pareil (%.1f)" % (bout.z - corps.position.z))
		return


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


func _compte(id: String) -> int:
	return Inventaire.compter(j().fiche["inv"], id)


func _case(id: String) -> int:
	return j().fiche["inv"].find_custom(func(c): return c != null and c["id"] == id)


func _gourde() -> void:
	print("Gourde")
	vider_sac()
	donner("eau_propre", 1)
	var f := j().fiche
	var gorgees: int = DB.OBJETS["eau_propre"]["gorgees"]
	f["soif"] = 100.0
	m.actions.utiliser(_case("eau_propre"))
	ok(Inventaire.gorgees(f["inv"][_case("eau_propre")]) == gorgees, "sans soif, on ne gaspille rien")
	f["soif"] = 20.0
	m.actions.utiliser(_case("eau_propre"))
	ok(f["soif"] >= 79.0 and Inventaire.gorgees(f["inv"][_case("eau_propre")]) == gorgees - 1, "une gorgée désaltère, la gourde reste")
	# La gourde entamée garde ses gorgées en changeant de case ou de coffre
	var coffre := Inventaire.vide(3)
	Inventaire.transferer(f["inv"], _case("eau_propre"), coffre)
	Inventaire.deplacer(coffre, 0, coffre, 2)
	Inventaire.transferer(coffre, 2, f["inv"])
	ok(Inventaire.est_vide(coffre) and Inventaire.gorgees(f["inv"][_case("eau_propre")]) == gorgees - 1, "rangée puis reprise, elle n'a rien perdu")
	for k in gorgees - 1:
		f["soif"] = 20.0
		m.actions.utiliser(_case("eau_propre"))
	ok(_compte("eau_propre") == 0 and _compte("gourde_vide") == 1, "la dernière gorgée rend une gourde vide")
	# Une pile d'avant la mise à jour se boit gourde par gourde
	vider_sac()
	f["inv"][9] = {"id": "eau_propre", "n": 3}
	for k in gorgees:
		f["soif"] = 20.0
		m.actions.utiliser(9)
	ok(f["inv"][9]["n"] == 2 and _compte("gourde_vide") == 1, "les anciennes piles de gourdes marchent encore")
	f["inv"][9] = {"id": "eau_propre", "n": 1, "g": 5}
	ok(gorgees == 4 and Inventaire.gorgees(f["inv"][9]) == 4, "quatre utilisations, même pour une gourde entamée avant")


## Les bruits partent bien, et le mélange ne sature pas. Enregistre la sortie du jeu dans user://sons_*.wav.
func _sons() -> void:
	print("Sons")
	await sans_zombies()
	await aller(plat())
	Sons._muet = false
	for n: String in ["pas", "pas_neige", "pas_dur", "pas_bois", "pas_sable", "pas_boue", "pas_eau", "pas_zombie", "frappe", "impact_chair", "zombie_rale", "zombie_repere", "zombie_attaque", "zombie_mort", "zombie_hurlement", "horde", "explosion"]:
		if Sons._trouver(n).is_empty():
			ok(false, "le son %s manque" % n)
	for id: String in DB.OBJETS:
		if DB.OBJETS[id].get("munition", "") in ["balle_pistolet", "balle_fusil", "cartouche"] and not DB.OBJETS[id].has("silence"):
			ok(not Sons._trouver("tir_" + id).is_empty(), "tir_" + id)
	for t: String in DB.VEHICULES:
		var b := Sons.boucle("moteur_" + t)
		ok(b != null and b.get("loop") == true, "moteur_%s tourne en boucle" % t)
	var prise := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, prise)
	var p := j().global_position
	var scenes := {
		"pas": func():
			Input.action_press("avant")
			await attendre(2.0)
			Input.action_release("avant"),
		"tir": func():
			for k in 3:
				Sons.varier("tir_fusil_assaut", "fusil", j().global_position, 200.0)
				await attendre(0.12)
			await attendre(1.0),
		"zombie": func():
			var z: Zombie = m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(5, 0.3, 0), 0.0)
			await attendre(0.2)
			z._rale = 0.0
			z._raler(0.1)
			await attendre(2.0)
			m.entites.retirer(z.eid),
		"voiture": func():
			var v: Vehicule = m.entites.creer("vehicule", {"type": "voiture"}, p + Vector3(6, 0.5, 0), 0.0)
			await attendre(0.3)
			v.set_process(false)
			v.set_physics_process(false)
			for k in 60:
				v.vitesse = k * 0.4
				v.gaz = 0.8
				v._sonner(true, 1.0 / 30.0)
				await get_tree().process_frame
			await attendre(0.5),
	}
	for nom: String in scenes:
		prise.set_recording_active(true)
		await scenes[nom].call()
		prise.set_recording_active(false)
		var son := prise.get_recording()
		var haut := 0
		if son:
			son.save_to_wav("user://sons_%s.wav" % nom)
			var d := son.data
			for i in range(0, d.size() - 1, 2):
				haut = maxi(haut, absi(d.decode_s16(i)))
		var db := linear_to_db(maxf(haut / 32768.0, 0.00001))
		ok(db > -45.0 and db < -0.1, "%s : %.1f dB au plus fort" % [nom, db])
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)


func _prouts() -> void:
	print("Prouts")
	await sans_zombies()
	await aller(plat())
	var f := j().fiche
	for k in range(1, Prouts.SONS + 1):
		ok(Sons._trouver("prout_%d" % k).size() == 1, "le son %d est là" % k)
	ok(is_equal_approx(m.prouts.chance(f), Prouts.CHANCE), "2 % de chance au départ")
	donner("flageolets", 1)
	m.actions.utiliser(_case("flageolets"))
	ok(absf(m.prouts.chance(f) - Prouts.CHANCE - 0.15) < 0.002 and _compte("flageolets") == 0, "une boîte de flageolets : %.1f %%" % (m.prouts.chance(f) * 100.0))
	var z: Zombie = m.entites.creer("zombie", {"type": "rodeur"}, j().global_position + Vector3(22, 0.3, 0), PI / 2)
	await attendre(0.3)
	z._cible = null
	z._curieux = 0.0
	z._but = Vector3.INF
	m.prouts.imposee = 0.0
	j().accroupi = true
	await attendre(0.2)
	ok(not z.alerte(), "se baisser sans prout n'attire personne")
	j().accroupi = false
	await attendre(0.2)
	m.prouts.imposee = 1.0
	j().accroupi = true
	await attendre(0.2)
	ok(z.alerte() or z._cible != null, "un prout attire le zombie à 22 m")
	j().accroupi = false
	m.prouts.imposee = -1.0
	f["gaz"] = 0.0
	m.entites.retirer(z.eid)


func _infection() -> void:
	print("Infection")
	var f := j().fiche
	for depart: float in [20.0, 60.0]:
		f["infection"] = depart
		for k in 120:
			m.actions._survie(j(), 0.5)
		ok(f["infection"] < depart - 0.5 and f["infection"] > depart - 3.0, "elle recule lentement (%.0f puis %.1f en une minute)" % [depart, f["infection"]])
	f["infection"] = 100.0
	f["pv"] = 90.0
	for k in 20:
		m.actions._survie(j(), 0.5)
	ok(f["pv"] < 85.0, "très forte, elle blesse toujours")
	f["infection"] = 0.0
	f["pv"] = 100.0


## Se place devant une construction, sans la viser.
func _devant(sid: int) -> void:
	aller(m.structures.pieces[sid]["t"].origin + Vector3(0, 0, 1.6))
	j().lacet = 0.0
	j().tangage = 0.5         # le regard au ciel : seule la proximité compte
	await attendre(0.3)


func _panneaux() -> void:
	print("Panneaux des constructions")
	sans_zombies()
	vider_sac()
	var sids := {}
	var x := -6.0
	for t: String in ["feu", "etabli", "four", "lit", "torchere", "coffre", "mangeoire"]:
		var q := base + Vector3(x, 0, 0)
		q.y = m.gen.hauteur(q.x, q.z)
		x += 2.2
		sids[t] = m.structures.poser(t, Transform3D(Basis(), q))
	await attendre(0.2)
	for t: String in sids:
		await _devant(sids[t])
		var c := m.actions.trouver_cible(j())
		var voulu: Variant = "s:%d" % sids[t] if t in ["coffre", "mangeoire"] else sids[t]
		ok(typeof(c.get("id")) == typeof(voulu) and c["id"] == voulu, "%s : la touche répond en s'approchant (%s)" % [t, c.get("texte", "rien")])
		m.actions.interagir(c.get("genre", ""), c.get("id", 0))
		if t in ["coffre", "mangeoire"]:
			ok(m.interface.conteneur_ouvert() == voulu, "%s ouvert" % t)
			m.interface.fermer_menu()
		else:
			ok(m.interface.panneau.visible and m.interface.panneau._type == t and m.interface.occupe(), "panneau ouvert : " + t)
			m.interface.panneau.fermer()
	# Le feu : eau et nourriture
	await _devant(sids["feu"])
	donner("eau_sale", 2)
	donner("viande_crue", 4)
	m.actions.interagir("panneau", sids["feu"])
	m.actions.fabriquer("eau_propre", 2)
	m.actions.fabriquer("viande_cuite", 4)
	ok(_compte("eau_propre") == 2 and _compte("viande_cuite") == 4, "l'eau bout et la viande cuit")
	m.interface.panneau.fermer()
	donner("viande_crue", 1)
	m.actions.basculer_flamme(sids["feu"])
	ok(not m.structures.station_proche(j().global_position, "feu"), "éteint, il ne sert plus")
	m.actions.fabriquer("viande_cuite", 1)
	ok(_compte("viande_crue") == 1, "rien ne cuit sur un feu éteint")
	var paquet := m.structures.exporter(true).filter(func(e): return e["sid"] == sids["feu"])
	ok(paquet[0].get("eteint", false), "la sauvegarde s'en souvient")
	m.structures._retirer(sids["feu"])
	m.structures.importer(paquet)
	ok(not Structures.allume(m.structures.pieces[sids["feu"]]), "et le recharge éteint")
	m.actions.basculer_flamme(sids["feu"])
	ok(m.structures.station_proche(j().global_position, "feu"), "rallumé")
	# Réparer
	vider_sac()
	await _devant(sids["etabli"])
	m.structures.blesser(sids["etabli"], 100.0)
	m.actions.reparer_piece(sids["etabli"])
	ok(m.structures.pieces[sids["etabli"]]["pv"] < 60.0, "pas de réparation sans matériaux")
	donner("bois", 10)
	donner("pierre", 10)
	donner("fibre", 10)
	m.actions.reparer_piece(sids["etabli"])
	ok(m.structures.pieces[sids["etabli"]]["pv"] == 150.0 and _compte("bois") < 10 and _compte("bois") >= 6, "réparé pour une partie du prix (%d bois)" % (10 - _compte("bois")))
	# Ranger
	vider_sac()
	await _devant(sids["coffre"])
	var cle := "s:%d" % sids["coffre"]
	var inv: Array = j().fiche["inv"]
	inv[0] = {"id": "bois", "n": 5}
	inv[10] = {"id": "bois", "n": 7}
	inv[11] = {"id": "pierre", "n": 3}
	m.structures.pieces[sids["coffre"]]["contenu"][0] = {"id": "bois", "n": 1}
	m.actions.ranger(cle, false)
	ok(inv[10] == null and inv[11] != null and inv[0] != null, "« Compléter » ne dépose que ce qui y est déjà")
	m.actions.ranger(cle, true)
	ok(inv[11] == null and inv[0] != null, "« Tout déposer » garde la barre rapide")
	for s: int in sids.values():
		m.structures.pieces[s].erase("contenu")
		m.structures.detruire(s)
	# Le feu du village
	var feu := m.structures.feu_public(m.gen.depart, 60.0)
	ok(feu != Vector3.INF, "un feu brûle au village")
	if feu != Vector3.INF:
		aller(feu + Vector3(0, 0, 1.8))
		await attendre(0.3)
		donner("viande_crue", 1)
		m.actions.interagir("panneau", feu)
		ok(m.interface.panneau.visible, "le feu du village a aussi son panneau")
		m.actions.fabriquer("viande_cuite", 1)
		ok(_compte("viande_cuite") == 1, "on y cuit sa viande")
		m.interface.panneau.fermer()


func _autour() -> void:
	print("Ramassage groupé")
	sans_zombies()
	vider_sac()
	var p := plat()
	aller(p)
	await attendre(0.3)
	p = j().global_position
	for k in 3:
		var b := m.nature.ajouter("branche", "foret/grass-2-c-singlesided", p + Vector3(1.0 + k, 0, 0), 0.0, 1.0)
		ok(not m.nature.vides.has(b), "branche posée")
	var cases := Inventaire.vide(4)
	Inventaire.ajouter(cases, "bois", 9)
	Inventaire.ajouter(cases, "corde", 2)
	var sac := m.entites.creer_sac(p + Vector3(0, 0, 1.5), cases, "Sac d'essai")
	var eid := sac.eid
	j().lacet = PI
	var c := m.ramassage.grouper(j(), {"genre": "conteneur", "id": "e:%d" % sac.eid, "texte": "Fouiller"})
	ok(c["genre"] == "autour", "plusieurs choses proches : %s" % c["texte"])
	m.actions.interagir("autour", 0)
	var l := m.ramassage.lister(j())
	ok(m.interface.tas.visible and l.size() == 3, "la liste s'ouvre (%d lignes)" % l.size())
	m.ramassage.prendre("o:corde")
	ok(_compte("corde") == 2 and _compte("bois") == 0 and m.interface.tas.visible, "on peut prendre une seule ligne")
	m.interface.tas.tout()
	ok(_compte("bois") == 9 and _compte("branche") >= 3 and not m.interface.tas.visible, "puis tout le reste d'un coup")
	await attendre(0.2)
	ok(not m.entites.liste.has(eid), "le sac vidé disparaît")
	# Sac plein : rien ne se perd
	for i in DB.TAILLE_INVENTAIRE:
		j().fiche["inv"][i] = {"id": "hache_pierre", "n": 1}
	cases = Inventaire.vide(4)
	Inventaire.ajouter(cases, "bois", 9)
	sac = m.entites.creer_sac(p + Vector3(0, 0, 1.5), cases, "Sac d'essai")
	m.ramassage.prendre("")
	ok(Inventaire.compter(sac.contenu, "bois") == 9, "sac à dos plein : tout reste par terre")
	m.interface.tas.fermer()
	m.entites.retirer(sac.eid)
	vider_sac()
	ok(DB.NATURE["arbre"]["butin"].has("fibre"), "les arbres donnent de la fibre")


func _loot_revient() -> void:
	print("Le butin revient")
	sans_zombies()
	vider_sac()
	var i := 0
	var c := m.contenu_caisse(i)
	c.fill(null)
	c[0] = {"id": "ramure", "n": 1}
	m.temps_jeu = m._contenus[i]["t"] + 3590.0
	ok(m.contenu_caisse(i).count(null) == c.size() - 1, "avant une heure, rien de neuf")
	m.temps_jeu += 11.0
	c = m.contenu_caisse(i)
	ok(c.count(null) < c.size() - 1 and Inventaire.compter(c, "ramure") == 1, "après une heure, du butin en plus de ce qui y restait")
	var garnie := c.duplicate(true)
	ok(m.contenu_caisse(i) == garnie, "et une seule fois")
	m._contenus[i] = {"jour": 1, "cases": Inventaire.vide(8)}
	ok(not Inventaire.est_vide(m.contenu_caisse(i)), "une caisse d'une ancienne partie se remplit aussi")
	m.garage.epaves[7] = m.temps_jeu
	ok(m.garage.vide(7), "épave fouillée : vide")
	m.temps_jeu += 3601.0
	ok(not m.garage.vide(7), "une heure plus tard, elle a de nouveau quelque chose")
	var t := m.temps_jeu
	m.enregistrer()
	ok(absf(m._lire(NOM)["temps"] - t) < 1.0, "l'heure passée est sauvegardée")


func _jour_et_nuit() -> void:
	print("Jour et nuit")
	var avant := [m.ciel.jour, m.ciel.heure]
	m.ciel.heure = 0.0
	var clair := 0.0
	var noir := 0.0
	var jour0 := m.ciel.jour
	while m.ciel.jour == jour0:
		if m.ciel.nuit():
			noir += 1.0
		else:
			clair += 1.0
		m.ciel._process(1.0)
	ok(absf(clair / 60.0 - 20.0) < 0.1 and absf(noir / 60.0 - 4.0) < 0.1, "%.1f min de jour, %.1f min de nuit" % [clair / 60.0, noir / 60.0])
	m.ciel.regler(avant[0], avant[1])


func _illimite() -> void:
	print("Ressources illimitées")
	sans_zombies()
	aller(plat())
	await attendre(0.3)
	m.actions.basculer_illimite()
	var rates := []
	for o: String in DB.RECETTES:
		vider_sac()
		m.actions.fabriquer(o, 1)
		if _compte(o) < 1:
			rates.append(o)
	ok(rates.is_empty(), "les %d recettes se fabriquent sans rien avoir %s" % [DB.RECETTES.size(), rates])
	vider_sac()
	var p := j().global_position
	var n := m.structures.pieces.size()
	m.actions.construire("four", Transform3D(Basis(), p + Vector3(3, 0, 0)))
	ok(m.structures.pieces.size() == n + 1, "on construit gratuitement")
	ok(Actions.payable(j().fiche, DB.BATISSES["fonder"]["cout"]), "fonder une ville aussi")
	m.enregistrer()
	ok(m._lire(NOM)["illimite"], "le réglage est gardé avec le monde")
	m.structures.detruire(m.structures.plus_proche(p + Vector3(3, 0, 0), 1.0, "four"))
	m.actions.basculer_illimite()
	vider_sac()
	m.actions.fabriquer("planche", 1)
	ok(_compte("planche") == 0 and not Actions.payable(j().fiche, {"bois": 1}), "coupé, tout redevient payant")


## Une heure du monde où il pleut (ou non) pendant tout ce temps, pour des essais qui ne dépendent pas du hasard.
func _regler_meteo(mouille: bool, duree: float) -> void:
	for h in range(30, 24 * 60):
		var bon := true
		for k in int(duree * 4.0) + 1:
			bon = bon and (m.ciel.pluie_a(h + k * 0.25) > 0.9 if mouille else m.ciel.pluie_a(h + k * 0.25) == 0.0)
		if bon:
			m.ciel.regler(h / 24, h % 24)
			m.cultures._h = -1.0
			m.cultures.battement()
			return
	ok(false, "aucun moment trouvé avec la météo voulue")


func _passer(n: float) -> void:
	var h := m.cultures.heure() + n
	m.ciel.regler(int(h / 24.0), fmod(h, 24.0))
	m.cultures.battement()


func _potager() -> void:
	print("Potager")
	sans_zombies()
	vider_sac()
	base = plat()
	_regler_meteo(false, 20.0)
	aller(base + Vector3(0, 0, 2.6))
	await attendre(0.3)
	donner("bois", 20)
	donner("fibre", 20)
	var pose := m.structures.accrocher("potager", base, 0.0)
	ok(pose["ok"], "il se pose sur un terrain à peu près plat")
	m.actions.construire("potager", pose["t"])
	var sid := m.structures.plus_proche(pose["t"].origin, 0.5, "potager")
	ok(sid > 0, "potager construit")
	var voisin := m.structures.accrocher("potager", pose["t"] * Vector3(2.7, 0, 0.3), 0.4)
	ok(voisin["ok"] and voisin["accroche"] and absf((voisin["t"].origin - pose["t"].origin).length() - 3.0) < 0.6, "le suivant s'accroche au premier")
	ok(not m.structures.placement_valide("coffre", pose["t"].translated_local(Vector3(1, 0, 1))) and m.structures.placement_valide("coffre", pose["t"].translated_local(Vector3(2.0, 0, 0))), "rien ne se pose dessus, mais juste à côté oui")
	var s: Dictionary = m.structures.pieces[sid]
	await _devant(sid)
	var c := m.actions.trouver_cible(j())
	ok(c.get("genre") == "panneau" and c["id"] == sid, "la touche ouvre le potager (%s)" % c.get("texte", "rien"))
	m.actions.interagir("panneau", sid)
	ok(m.interface.panneau.visible, "panneau ouvert")
	m.cultures.semer(sid, "legumes")
	ok(s["culture"]["plante"] == "", "sans graine, rien à semer")
	donner("graines_legumes", 1)
	m.cultures.semer(sid, "legumes")
	ok(s["culture"]["plante"] == "legumes" and _compte("graines_legumes") == 0, "une graine semée")
	await attendre(0.2)
	m.interface.panneau.fermer()
	_passer(16.0)
	var p: float = s["culture"]["pousse"]
	ok(s["culture"]["eau"] == 0.0 and p > 0.45 and p < 0.55, "la terre sèche en 12 h, la plante attend (%.2f)" % p)
	ok("à arroser" in m.actions.trouver_cible(j()).get("texte", ""), "le jeu dit qu'elle a soif")
	m.cultures.arroser(sid, false)
	ok(s["culture"]["eau"] == 0.0, "sans eau, on n'arrose pas")
	donner("eau_sale", 1)
	m.cultures.arroser(sid, false)
	ok(s["culture"]["eau"] == 100.0 and Inventaire.gorgees(j().fiche["inv"][_case("eau_sale")]) == 2, "deux utilisations de la gourde mouillent toute la terre")
	_passer(13.0)
	ok(Cultures.mure(s), "mûre au bout du compte")
	c = m.actions.trouver_cible(j())
	ok(c.get("genre") == "recolter", "la touche récolte (%s)" % c.get("texte", "rien"))
	vider_sac()
	m.actions.interagir("recolter", sid)
	ok(_compte("legumes") >= 6 and _compte("graines_legumes") >= 1 and s["culture"]["plante"] == "", "récolte : %d carottes, %d graines" % [_compte("legumes"), _compte("graines_legumes")])
	m.actions.interagir("recolter", sid)
	ok(_compte("legumes") <= 9, "une seule fois")
	for k: String in DB.CULTURES:      # chaque plante a ses modèles, du semis à la récolte
		s["culture"]["plante"] = k
		for x in [0.0, 0.4, 0.8, 1.0]:
			s["culture"]["pousse"] = x
			m.cultures.montrer(s)
			var mm := s["noeud"].get_node("Culture").get_child(1) as MultiMeshInstance3D
			if mm.multimesh.mesh == null or mm.multimesh.mesh.get_surface_count() == 0:
				ok(false, "modèle manquant : %s à %.1f" % [k, x])
	s["culture"]["plante"] = ""
	s["culture"]["pousse"] = 0.0
	m.cultures.montrer(s)


func _eau_de_pluie() -> void:
	print("Eau de pluie")
	vider_sac()
	var p := base + Vector3(-3.4, 0, 0)
	p.y = m.gen.hauteur(p.x, p.z)
	var sid := m.structures.poser("recuperateur", Transform3D(Basis(), p))
	var abrite := m.structures.poser("recuperateur", Transform3D(Basis(), p + Vector3(0, 0, -5)))
	m.structures._ajouter(9001, "toit", Transform3D(Basis(), p + Vector3(0, 2.8, -5)), 200.0, true)
	var s: Dictionary = m.structures.pieces[sid]
	var jardin: Dictionary = m.structures.pieces[m.structures.plus_proche(base, 2.0, "potager")]
	_regler_meteo(true, 2.0)
	s["eau"] = 0.0
	m.structures.pieces[abrite]["eau"] = 0.0
	jardin["culture"]["eau"] = 0.0
	_passer(2.0)
	ok(s["eau"] > 9.0 and s["eau"] < 11.0, "deux heures de pluie donnent %.1f utilisations" % s["eau"])
	ok(m.structures.pieces[abrite]["eau"] < 1.0, "sous un toit, presque rien")
	ok(jardin["culture"]["eau"] > 60.0, "la pluie arrose le potager (%d %%)" % jardin["culture"]["eau"])
	await _devant(sid)
	var c := m.actions.trouver_cible(j())
	ok(c.get("genre") == "panneau" and c["id"] == sid, "la touche ouvre le récupérateur (%s)" % c.get("texte", "rien"))
	m.actions.interagir("panneau", sid)
	donner("gourde_vide", 1)
	donner("eau_propre", 1)
	j().fiche["inv"][_case("eau_propre")]["g"] = 1
	s["eau"] = 8.0
	await attendre(0.2)
	m.cultures.puiser(sid)
	ok(_compte("eau_propre") == 2 and _compte("gourde_vide") == 0 and s["eau"] == 1.0, "la gourde entamée puis la vide sont remplies d'eau potable")
	ok(not j().fiche["inv"].any(func(x): return x != null and x.has("g")), "les deux sont pleines")
	m.interface.panneau.fermer()
	j().fiche["soif"] = 20.0
	j().fiche["infection"] = 0.0
	m.cultures.boire(sid)
	ok(j().fiche["soif"] >= 79.0 and j().fiche["infection"] == 0.0 and s["eau"] == 0.0, "on y boit sans danger")
	vider_sac()
	s["eau"] = 5.0
	jardin["culture"]["eau"] = 0.0
	await _devant(m.structures.plus_proche(base, 2.0, "potager"))
	m.cultures.arroser(m.structures.plus_proche(base, 2.0, "potager"), true)
	ok(jardin["culture"]["eau"] == 100.0 and s["eau"] == 3.0, "il arrose le potager voisin")
	s["eau"] = 39.0
	_passer(48.0)
	ok(s["eau"] <= Cultures.CUVE, "il ne déborde pas")
	var jours := 0
	for d in 400:
		for h in 24:
			if m.ciel.pluie_a(d * 24.0 + h + 0.5) > 0.3:
				jours += 1
				break
	ok(jours > 150 and jours < 250, "il pleut %d jours sur 400" % jours)


func _cultures_sauvegarde() -> void:
	print("Cultures : sauvegarde")
	var sid := m.structures.plus_proche(base, 2.0, "potager")
	m.structures.pieces[sid]["culture"] = {"plante": "ble", "pousse": 0.5, "eau": 80.0}
	var cuve := m.structures.plus_proche(base + Vector3(-3.4, 0, 0), 2.0, "recuperateur")
	m.structures.pieces[cuve]["eau"] = 12.0
	await _recharger()
	var c: Dictionary = m.structures.pieces[sid]["culture"]
	ok(c["plante"] == "ble" and absf(c["pousse"] - 0.5) < 0.02 and absf(c["eau"] - 80.0) < 3.0, "le blé reprend où il en était")
	ok(absf(m.structures.pieces[cuve]["eau"] - 12.0) < 1.0, "l'eau récoltée est toujours là")
	ok(m.structures.pieces[sid]["noeud"].has_node("Culture"), "les plantes sont affichées")


## Place le joueur devant un meuble ou un décor et rend ce que la touche propose.
func _face_a(q: Vector3, avant: Vector3) -> Dictionary:
	var p := q + avant * 0.6
	j().global_position = p
	return m.fouille.cible(p, -avant, j())


func _fouilles() -> void:
	print("Meubles et décors à fouiller")
	sans_zombies()
	vider_sac()
	for l: Dictionary in Butin.GENRES.values():
		ok(l["table"].all(func(x): return DB.OBJETS.has(x[0]) and x[1] <= x[2]), "table de butin valable")
	for r: String in Butin.REGIONS:
		ok(Butin.REGIONS[r].all(func(x): return DB.OBJETS.has(x[0])) and Butin.REGIONS[r].any(func(x): return DB.OBJETS[x[0]]["type"] in ["tir", "arme"]), "région %s : objets connus, armes comprises" % r)
	ok(Butin.MEUBLES.values().all(func(x): return Butin.GENRES.has(x[0])) and Butin.DECORS.values().all(func(x): return Butin.GENRES.has(x[0])), "chaque meuble a sa table")
	ok(Butin.MEUBLES.keys().all(func(x): return Meubles.FICHES.has(x)), "et existe")
	m.fouille._ranger()
	var bidon := {}
	for e: Dictionary in m.fouille._par_cle.values():
		if e.has("decor") and e["decor"]["modele"] == "decor/barrel-large" and e["decor"]["pos"].y > 0.0:
			bidon = e
			break
	ok(not bidon.is_empty(), "il y a des bidons (%d endroits)" % m.fouille._par_cle.size())
	if bidon.is_empty():
		return
	var q: Vector3 = bidon["decor"]["pos"]
	var c := _face_a(q + Vector3(0, 0, 0.4), Vector3.BACK)
	ok(c.get("id", "") == "f:" + bidon["cle"] and c["texte"].begins_with("Fouiller"), "un bidon se fouille : %s" % c.get("texte", "rien"))
	m.actions.interagir("conteneur", c["id"])
	ok(m.fouille.deja(bidon["cle"]), "il est noté comme fouillé")
	var cases = m.fouille.cases(j(), bidon["cle"])
	cases.fill(null)
	cases[0] = {"id": "essence", "n": 1}
	m.actions.tout_prendre(c["id"])
	ok(_compte("essence") == 1 and Inventaire.est_vide(cases), "on prend ce qu'il contient")
	ok(Inventaire.est_vide(m.fouille.cases(j(), bidon["cle"])), "puis il est vide")
	ok("déjà" in _face_a(q + Vector3(0, 0, 0.4), Vector3.BACK).get("texte", ""), "et le dit")
	m.enregistrer()
	ok(m._lire(NOM)["fouille"]["ouverts"].has(bidon["cle"]), "c'est sauvegardé")
	m.temps_jeu += 3601.0
	ok(not m.fouille.deja(bidon["cle"]), "une heure plus tard, à refouiller")
	m.fouille.exporter()
	ok(not m.fouille.ouverts.has(bidon["cle"]), "la sauvegarde oublie ce qui est vide")
	j().global_position = q + Vector3(30, 0, 0)
	ok(m.fouille.cases(j(), bidon["cle"]) == null, "de loin, rien")
	for faux: String in ["", "m:1:2:3", "t:nulle:1:2", "t:hauteroche:9999:0", "t:hauteroche:0:9999", "o:hauteroche:-4", "d:x"]:
		ok(m.fouille.cases(j(), faux) == null, "clé inventée refusée : « %s »" % faux)
	# Chez les habitants d'une ville : devant témoin, c'est du vol
	var v := m.ville
	if v == null:
		return
	for i in v.plan.terrains.size():
		if v.etats[i][0] != "habitee":
			continue
		for k: int in v.batiment(i).presents("habitee"):
			var meuble: Dictionary = v.batiment(i).meubles[k]
			if meuble["nom"] != "armoire":
				continue
			var t: Transform3D = v.plan.repere(v.plan.terrains[i]) * (meuble["t"] as Transform3D)
			var a := _face_a(t * Vector3(0, 0, Meubles.FICHES["armoire"][1]), t.basis.z)
			ok("vol" in a.get("texte", "") and a["id"].begins_with("f:t:"), "une armoire en ville : %s" % a.get("texte", "rien"))
			ok(m.fouille.cases(j(), a["id"].substr(2)) != null, "elle s'ouvre")
			return


func _mondes() -> void:
	print("Supprimer un monde")
	var nom := "essai à jeter"
	DirAccess.copy_absolute(Monde.chemin(NOM), Monde.chemin(nom))
	ok(nom in Monde.mondes(), "le monde est dans la liste")
	var r := Monde.supprimer(nom)
	ok(r in ["corbeille", "efface"] and not nom in Monde.mondes(), "il est supprimé (%s)" % r)
	ok(NOM in Monde.mondes(), "les autres restent")
	ok(Monde.supprimer(nom) == "echec", "supprimer deux fois ne casse rien")


## Sur la grande carte : maisons abandonnées meublées, fouillables, caisses jamais dans un meuble.
func _grand_fouilles() -> void:
	print("Maisons à fouiller")
	var meubles := 0
	var vues := 0
	var bouches := 0
	var regions := {}
	for b: Dictionary in m.gen.batiments:
		var bat := Batiment.connu(b["t"])
		regions[m.gen.milieu_en(b["pos"].x, b["pos"].z)] = true
		for k: int in bat.presents(b["etat"]):
			var nom: String = bat.meubles[k]["nom"]
			if not Butin.MEUBLES.has(nom):
				continue
			meubles += 1
			if vues + bouches < 400:
				var t: Transform3D = Fouille._repere(b) * (bat.meubles[k]["t"] as Transform3D)
				if _face_a(t * Vector3(0, 0, Meubles.FICHES[nom][1]), t.basis.z).get("genre", "") == ("crocheter" if nom == "coffre" else "conteneur"):
					vues += 1
				else:
					bouches += 1
	ok(meubles > 300, "%d meubles à fouiller dans %d maisons, régions %s" % [meubles, m.gen.batiments.size(), regions.keys()])
	ok(bouches == 0, "tous s'atteignent (%d sur %d)" % [vues, vues + bouches])
	var dedans := 0
	for b: Dictionary in m.gen.batiments:
		var bat := Batiment.connu(b["t"])
		for c: Dictionary in m.gen.caisses:
			var q: Vector3 = Fouille._repere(b).affine_inverse() * c["pos"]
			if absf(q.x) > bat.l / 2 or absf(q.z) > bat.p / 2 or absf(q.y) > 12.0:
				continue
			for k: int in bat.presents(b["etat"]):
				var f: Array = Meubles.FICHES[bat.meubles[k]["nom"]]
				var ici := (bat.meubles[k]["t"] as Transform3D).affine_inverse() * q
				if absf(ici.y) < 1.5 and absf(ici.x) < f[0] / 2 and ici.z > 0.0 and ici.z < f[1]:
					dedans += 1
	ok(dedans == 0, "aucune caisse prise dans un meuble (%d)" % dedans)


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


## Une enceinte de palissades de 9 m de côté autour de c ; « ouverte » laisse un trou à l'opposé des zombies.
func _enclos_bois(c: Vector3, ouverte: bool) -> Array:
	var r := []
	for cote in 4:
		var b := Basis(Vector3.UP, cote * PI / 2)
		for k in [-1, 0, 1]:
			if ouverte and cote == 0 and k == 0:
				continue
			var p: Vector3 = c + b * Vector3(k * 3.0, 0, 4.5)
			p.y = m.gen.hauteur(p.x, p.z)
			r.append(m.structures.poser("palissade", Transform3D(b, p)))
	return r


func _murs() -> void:
	print("Zombies et murs")
	m.ciel.heure = 12.0
	sans_zombies()
	vider_sac()
	var p := plat()
	aller(p)
	await attendre(0.3)
	var f := j().fiche
	# Collé de l'autre côté d'une palissade
	var murs := _enclos_bois(p, false)
	aller(p + Vector3(0, 0, -3.9))
	f["pv"] = 100.0
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(0, 0.3, -5.2)) as Zombie
	z._cible = j()
	var frappe: bool = await jusqua(func(): return murs.any(func(s): return not m.structures.pieces.has(s) or m.structures.pieces[s]["pv"] < 340.0), 12)
	ok(f["pv"] >= 99.0, "aucun coup ne traverse la palissade (%d pv)" % f["pv"])
	ok(frappe, "il s'en prend à la palissade")
	sans_zombies()
	for s in murs:
		m.structures.detruire(s)
	# Une ouverture existe : il fait le tour au lieu de pousser le mur
	murs = _enclos_bois(p, true)
	aller(p)
	await attendre(0.3)
	z = m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(0, 0.3, -9.0)) as Zombie
	var t := Time.get_ticks_msec()
	f["pv"] = 100.0
	var touche: bool = await jusqua(func():
		z._oubli = 0.0
		z._cible = j()
		return f["pv"] < 99.0, 25)
	if not touche:
		print("    zombie en %s, bloqué %.1f, pas %d/%d, sans issue %s, droit %s" % [z.global_position - p, z.bloque, z._pas, z._piste.size(), z._sans_issue, z._droit])
	ok(touche, "il trouve l'ouverture et entre (%.1f s)" % ((Time.get_ticks_msec() - t) / 1000.0))
	ok(murs.all(func(s): return m.structures.pieces.has(s) and m.structures.pieces[s]["pv"] >= 349.0), "sans rien casser")
	sans_zombies()
	for s in murs:
		m.structures.detruire(s)


func _styles() -> void:
	print("Styles de zombies")
	m.ciel.heure = 12.0
	m.ciel.jour = 5
	sans_zombies()
	var vus := {}
	for i in 400:
		vus[m._type_zombie()] = true
	ok(vus.size() == 8 and not vus.has("gele"), "huit styles rôdent partout (%s)" % ", ".join(vus.keys()))
	var p := plat()
	aller(p)
	await attendre(0.3)
	var armes := 0
	for t: String in DB.ZOMBIES:
		var z := m.entites.creer("zombie", {"type": t}, p + Vector3(30, 0.5, 0)) as Zombie
		if z.modele.find_child("Sword", true, false):
			armes += 1
	ok(armes == 0, "aucun ne porte d'épée")
	sans_zombies()
	var f := j().fiche
	# Le gonflé éclate
	f["pv"] = 100.0
	f["infection"] = 0.0
	var z := m.entites.creer("zombie", {"type": "gonfle"}, p + Vector3(2, 0.3, 0)) as Zombie
	z.blesser(999.0, null)
	await attendre(1.0)
	ok(f["pv"] < 90.0 and f["infection"] > 5.0, "le gonflé éclate (%d pv)" % f["pv"])
	sans_zombies()
	# Le cracheur touche de loin celui qui reste sur place
	f["pv"] = 100.0
	z = m.entites.creer("zombie", {"type": "cracheur"}, p + Vector3(9, 0.5, 0), -PI / 2) as Zombie
	z._cible = j()
	await jusqua(func(): return f["pv"] < 99.0, 4)
	ok(f["pv"] < 99.0 and z.global_position.distance_to(j().global_position) > 3.0, "le cracheur atteint sa proie de loin")
	sans_zombies()
	# La hurleuse ameute
	z = m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(35, 0.5, 0), PI / 2) as Zombie
	var h := m.entites.creer("zombie", {"type": "hurleur"}, p + Vector3(8, 0.5, 0), -PI / 2) as Zombie
	await attendre(1.0)
	ok(h._cible == j() and z._curieux > 0.0, "la hurleuse ameute un zombie éloigné")
	sans_zombies()
	# Le cuirassé
	z = m.entites.creer("zombie", {"type": "blinde"}, p + Vector3(25, 0.5, 0)) as Zombie
	z.blesser(10.0, null)
	ok(is_equal_approx(z.pv, z.pv_max - 3.0), "les petits coups ricochent sur le cuirassé")
	z.blesser(60.0, null)
	ok(is_equal_approx(z.pv, z.pv_max - 51.0), "les gros passent")
	sans_zombies()
	# Le gelé glace, le rampant rampe jusqu'à sa proie
	f["pv"] = 100.0
	f["chaleur"] = 100.0
	z = m.entites.creer("zombie", {"type": "gele"}, p + Vector3(2, 0.5, 0), -PI / 2) as Zombie
	await jusqua(func(): return f["pv"] < 99.0, 6)
	ok(f["chaleur"] < 95.0, "le gelé glace (%d)" % f["chaleur"])
	sans_zombies()
	f["pv"] = 100.0
	z = m.entites.creer("zombie", {"type": "rampant"}, p + Vector3(5, 0.5, 0), -PI / 2) as Zombie
	ok(await jusqua(func(): return f["pv"] < 99.0, 12), "le rampant arrive et griffe")
	sans_zombies()
	m._camps.clear()
	m._peupler_camps()
	var r = m.entites.de_genre("zombie").filter(func(q): return q.donnees.get("compte") == "rodeur")[0]
	var avant: int = m._camps["camp"]["vivants"]["rodeur"]
	r.blesser(999.0, null)
	r.blesser(999.0, null)
	ok(m._camps["camp"]["vivants"]["rodeur"] == avant - 1, "un résident tué manque au camp, quel que soit son style")
	sans_zombies()


func _reveil_tranquille() -> void:
	print("Se relever sans ennemi")
	sans_zombies()
	sans_fauves()
	calmer()
	var f := j().fiche
	var r: Vector3 = m.lieu("village")["pos"]
	aller(r + Vector3(30, 0, 0))
	await attendre(0.3)
	# Un pillard et deux soldats le poursuivent, des zombies et un loup rôdent là où il se relèvera
	var b: Bandit = m.annexes.bandit(j().global_position + Vector3(2, 0.2, 0))
	b.surgir(j().ident)
	m.factions.changer(j().ident, "vase", -90)
	for i in 2:
		m.factions.recruter("vase", r + Vector3(8 + i, 0, 8), {"proie": j().ident})
	for i in 3:
		m.entites.creer("zombie", {"type": "rodeur"}, r + Vector3(12 + i, 0.5, 9))
	m.entites.creer("animal", {"type": "loup", "zone": r}, r + Vector3(12, 0.5, 0))
	m.hordes.liste.clear()
	m.hordes.ajouter(r + Vector3(70, 0, 0), 5)
	m.actions.blesser_joueur(j(), 999.0, b, {})
	await attendre(5.0)
	ok(not j().mort and not j().en_cage and f["pv"] < 8.0, "relevé au Refuge, à peine vivant")
	var proches := func(rayon: float) -> Array:
		return m.entites.liste.values().filter(func(e): return not e.mort and (e is Zombie or e is Soldat or (e is Animal and e.sauvage() and e.def["caractere"] == "agressif")) and e.global_position.distance_to(j().global_position) < rayon)
	ok(proches.call(40.0).is_empty(), "aucun ennemi à 40 m (%d)" % proches.call(40.0).size())
	ok(m.entites.de_genre("bandit").is_empty() and m.entites.de_genre("soldat").is_empty(), "ses poursuivants sont partis")
	ok(m.hordes.liste.all(func(h): return h["pos"].distance_to(j().global_position) > 150.0), "la horde est passée")
	await attendre(20.0)
	ok(proches.call(60.0).is_empty(), "vingt secondes plus tard, personne n'est revenu (%d)" % proches.call(60.0).size())
	# Une attaque de la ville ne l'attend pas non plus, et sa mort ne vaut pas une victoire
	var v := m.ville
	aller(v.plan.monde(Vector2(0, 9)))
	await attendre(0.5)
	m.ville.mairie.assaut("zombies", 5)
	var nb: int = v.mairie._assaut.get("eids", []).size()
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.0)
	ok(nb == 5 and v.mairie._assaut.is_empty() and proches.call(80.0).is_empty(), "l'attaque de la ville s'est finie sans lui")
	# Le répit : même au contact, on le laisse tranquille, jusqu'à ce qu'il frappe
	sans_zombies()
	f["pv"] = 50.0
	aller(plat())
	await attendre(0.3)
	b = m.annexes.bandit(j().global_position + Vector3(1.5, 0.2, 0))
	var z := m.entites.creer("zombie", {"type": "rodeur"}, j().global_position + Vector3(-1.5, 0.2, 0), PI / 2) as Zombie
	await attendre(3.0)
	ok(f["pv"] >= 50.0, "personne ne le frappe pendant le répit")
	j().repit = 0.0
	ok(await jusqua(func(): return f["pv"] < 50.0, 6), "ensuite, si")
	m.entites.retirer(b.eid)
	m.entites.retirer(z.eid)
	# Un pillard dont la proie est trop loin s'en va
	f["pv"] = 100.0
	b = m.annexes.bandit(r + Vector3(170, 0.2, 0))
	b.surgir(j().ident)
	aller(r + Vector3(5, 0, 6))
	m.annexes._renvoyer_pillards()
	ok(m.entites.de_genre("bandit").is_empty(), "un pillard ne suit pas sa proie à l'autre bout de la carte")
	# Dans le camp : prisonnier, mais personne contre la cage
	sans_zombies()
	m._camps.clear()
	m._peupler_camps()
	for k in 30:
		aller(plat())
		if m.refuge_de(j()).is_empty():
			break
	for i in 3:
		m.entites.creer("zombie", {"type": "rodeur"}, m.gen.cages[0] + Vector3(2 + i, 0.5, 2))
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.0)
	ok(j().en_cage, "réveil en cage")
	ok(proches.call(9.0).is_empty() and proches.call(60.0).size() >= 6, "personne près de la cage, mais le camp est gardé (%d)" % proches.call(60.0).size())
	await attendre(8.0)
	ok(proches.call(7.0).is_empty(), "ils n'y viennent pas traîner")
	m.ouvrir_cage(j().fiche["prison"], false)
	sans_zombies()
	calmer()


func _horde() -> void:
	print("Hordes errantes")
	sans_zombies()
	sans_fauves()
	m.ciel.heure = 12.0
	m.hordes.liste.clear()
	m.hordes._remplie = false
	m.hordes.maximum = Hordes.NOMBRE
	aller(plat())
	m.hordes.battement()
	ok(m.hordes.liste.size() >= 1 and m.hordes.liste.all(func(h): return h["ids"].is_empty() and h["pos"].distance_to(j().global_position) > 200.0), "%d hordes, loin du joueur" % m.hordes.liste.size())
	var h: Dictionary = m.hordes.liste[0]
	h["but"] = m.hordes._destination(h["pos"])
	var avant: Vector3 = h["pos"]
	for i in 60:
		m.hordes._avancer(h, 2.0)
	ok(h["pos"].distance_to(avant) > 15.0, "elle avance toute seule (%d m en deux minutes)" % h["pos"].distance_to(avant))
	m.hordes.liste.clear()
	h = m.hordes.ajouter(j().global_position + Vector3(70, 0, 0), 8)
	h["but"] = h["pos"] + Vector3(0, 0, 200)
	m.hordes._avancer(h, 2.0)
	ok(h["ids"].size() == 8, "elle prend corps à l'approche d'un joueur")
	j().en_cage = true           # elle ne le voit pas
	var centre := func() -> Vector3:
		var c := Vector3.ZERO
		for i in h["ids"]:
			c += m.entites.liste[i].global_position / h["ids"].size()
		return c
	var c0: Vector3 = centre.call()
	await attendre(12.0)
	j().en_cage = false
	ok(centre.call().distance_to(c0) > 4.0, "ses zombies marchent ensemble (%.1f m)" % centre.call().distance_to(c0))
	ok(m.entites.de_genre("zombie").filter(func(z): return z.donnees.has("horde")).size() == 8, "ils ne s'effacent pas en plein jour")
	m.entites.liste[h["ids"][0]].blesser(999.0, null)
	m.entites.liste[h["ids"][1]].blesser(999.0, null)
	m.hordes._avancer(h, 2.0)
	ok(h["n"] == 6, "les morts manquent à la horde")
	var s := m.hordes.exporter()
	m.hordes.dissoudre(h)
	m.hordes.importer(bytes_to_var(var_to_bytes(s)))
	ok(m.hordes.liste.size() == 1 and m.hordes.liste[0]["n"] == 6, "la horde est sauvegardée")
	m.hordes.maximum = 0
	m.hordes.liste.clear()
	sans_zombies()


## Un joueur perché sur une voiture n'est plus à l'abri.
func _perche() -> void:
	print("Perché sur une voiture")
	sans_zombies()
	sans_fauves()
	var f := j().fiche
	var ou := piste()
	for type: String in ["voiture", "pickup"]:
		var v: Vehicule = await neuf(type, ou[0], ou[1])
		await attendre(0.6)
		var toit := func() -> void:
			m.actions.teleporter(j(), v.global_position + Vector3.UP * (v.taille + 0.4))
		toit.call()
		await attendre(0.8)
		var haut := j().global_position.y - m.gen.hauteur(j().global_position.x, j().global_position.z)
		ok(haut > 0.8, "%s : on tient dessus (%.1f m)" % [v.nom, haut])
		for t: String in ["rodeur", "coureur", "brute", "rampant"]:
			f["pv"] = 100.0
			toit.call()
			await attendre(0.4)
			var p := v.global_position + v.global_basis.x * 7.0
			p.y = m.gen.hauteur(p.x, p.z) + 0.2
			var z := m.entites.creer("zombie", {"type": t}, p) as Zombie
			z._cible = j()
			var monte := [false]
			var touche: bool = await jusqua(func():
				f["pv"] = maxf(f["pv"], 20.0)
				if is_instance_valid(z) and z.is_on_floor() and z.global_position.y - m.gen.hauteur(z.global_position.x, z.global_position.z) > 0.7:
					monte[0] = true
				return f["pv"] < 99.0 and (monte[0] or t == "rampant"), 14)
			ok(touche, "%s : %s l'atteint%s (%d pv)" % [v.nom, z.nom, " en sautant dessus" if monte[0] else "", f["pv"]])
			sans_zombies()
	# Sur une épave du décor
	var c := m.gen.decors.filter(func(d): return d["modele"] in ["props/police_car", "props/truck", "props/sedan"])
	var trouve := false
	for d: Dictionary in c.slice(0, 6):
		m.actions.teleporter(j(), d["pos"] + Vector3.UP * 3.5)
		await attendre(1.2)
		if j().global_position.y - m.gen.hauteur(j().global_position.x, j().global_position.z) < 0.8 or j().global_position.y - d["pos"].y > 2.6:
			continue
		sans_zombies()
		f["pv"] = 100.0
		var q: Vector3 = d["pos"] + Vector3.FORWARD * 5.0
		q.y = m.gen.hauteur(q.x, q.z) + 0.3
		var z := m.entites.creer("zombie", {"type": "rodeur"}, q) as Zombie
		z._cible = j()
		trouve = await jusqua(func(): return f["pv"] < 99.0, 14)
		break
	ok(trouve, "sur une épave non plus")
	m.actions.teleporter(j(), m.gen.depart)
	sans_zombies()


## Se poster accroupi à un mètre derrière quelqu'un, en le regardant.
func derriere(e: Entite, devant := false) -> void:
	var p := e.global_position + e.avant() * (1.2 if devant else -1.2)
	m.actions.teleporter(j(), p + Vector3.UP * 0.05)
	j().accroupi = true
	var v := e.global_position - p
	j().lacet = atan2(-v.x, -v.z)
	await attendre(0.25)


func _assommer_chance() -> void:
	print("Compétences d'assommage et de combat")
	sans_zombies()
	sans_fauves()
	m.ciel.heure = 12.0
	var f := j().fiche
	f["pv"] = 100.0
	vider_sac()
	var p := plat()
	aller(p)
	await attendre(0.3)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(6, 0.2, 0), PI / 2) as Zombie
	z.process_mode = Node.PROCESS_MODE_DISABLED
	await derriere(z)
	var c := m.actions.trouver_cible(j())
	ok(c["texte"].contains("55 %"), c["texte"])
	f["niv"]["assommage"] = 30
	ok(is_equal_approx(m.assommades.chance(j(), z), 0.85), "au niveau 30 : 85 %")
	f["niv"]["assommage"] = 0
	f["xp"]["assommage"] = 0.0
	m.assommades.imposee = 0.0
	m.actions.interagir("assommer", z.eid)
	ok(z.assomme <= 0.0 and z._cible == j() and f["xp"]["assommage"] > 0.0, "raté : il se retourne, et on apprend quand même")
	sans_zombies()
	# Un habitant qu'on rate appelle à l'aide
	calmer()
	aller(m.ville.plan.centre + Vector3(0, 0, 4))
	await attendre(3.0)
	var h: Citoyen = m.ville._corps.values().filter(func(x): return not x.mort and x.metier != "garde" and x.etat != "dort")[0]
	h.process_mode = Node.PROCESS_MODE_DISABLED
	await derriere(h)
	m.actions.interagir("assommer", h.eid)
	ok(h.assomme <= 0.0 and m.ville.ennemi_public(j()), "un habitant raté alerte la ville")
	h.process_mode = Node.PROCESS_MODE_INHERIT
	calmer()
	j().accroupi = false
	# Chaque arme fait monter la sienne
	aller(p)
	await attendre(0.3)
	var total := func(x: String) -> float: return f["xp"][x] + f["niv"][x] * 1000.0
	for x: Array in [["", "mains"], ["hache_pierre", "force"]]:
		var b := m.entites.creer("zombie", {"type": "brute"}, j().global_position + Vector3(0, 0.1, -1.2), 0.0) as Zombie
		b.process_mode = Node.PROCESS_MODE_DISABLED
		var avant := {"mains": total.call("mains"), "force": total.call("force")}
		m.actions._frapper(j(), DB.OBJETS.get(x[0], {}), Vector3(0, 0, -1))
		var autre := "force" if x[1] == "mains" else "mains"
		ok(total.call(x[1]) > avant[x[1]] and total.call(autre) == avant[autre], "%s : %s progresse seul" % [x[0] if x[0] != "" else "à main nue", DB.COMPETENCES[x[1]]["nom"]])
		sans_zombies()


## Raté : la victime frappe encore et encore, jusqu'à ce que l'un des deux tombe.
func _duel(e: Entite, qui: String) -> void:
	m.assommades.imposee = 0.0
	var f := j().fiche
	f["pv"] = 100000.0
	e.process_mode = Node.PROCESS_MODE_DISABLED
	await derriere(e)
	m.actions.interagir("assommer", e.eid)
	e.process_mode = Node.PROCESS_MODE_INHERIT
	var coups := 0
	var pv: float = f["pv"]
	for i in 200:
		await attendre(0.1)
		if f["pv"] < pv - 2.0:
			coups += 1
		pv = f["pv"]
		if coups >= 4:
			break
	ok(coups >= 4 and e.rancune == j().ident, "%s raté : %d coups de suite" % [qui, coups])
	f["pv"] = 100.0
	j().repit = 0.0
	m.actions.blesser_joueur(j(), 99999.0, null, {})
	ok(j().mort and await jusqua(func(): return not is_instance_valid(e) or e.rancune == "", 4), "le joueur mort, c'est fini")
	await jusqua(func(): return not j().mort, 8)
	if j().en_cage:
		m.ouvrir_cage(f["prison"], false)
	f["pv"] = 100.0


func _assommer_duel() -> void:
	print("Rater un assommage")
	sans_zombies()
	sans_fauves()
	calmer()
	m.ciel.heure = 12.0
	var p := plat()
	for quoi: String in ["zombie", "soldat", "pillard"]:
		aller(p)
		await attendre(0.3)
		var e: Entite
		match quoi:
			"zombie": e = m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(3, 0.2, 0), PI / 2)
			"soldat": e = m.factions.recruter("libres", p + Vector3(3, 0.2, 0), {})
			_: e = m.annexes.bandit(p + Vector3(3, 0.2, 0))
		await _duel(e, quoi)
		if is_instance_valid(e):
			m.entites.retirer(e.eid)
		sans_zombies()
		calmer()
	aller(m.ville.plan.centre + Vector3(0, 0, 4))
	await attendre(3.0)
	var h: Citoyen = m.ville._corps.values().filter(func(x): return not x.mort and x.metier != "garde" and not x.etat in ["dort", "assis"])[0]
	for x: Citoyen in m.ville._corps.values():      # lui seul, sans les gardes
		x.process_mode = Node.PROCESS_MODE_DISABLED
	h.pv = 10.0                  # même mal en point, il ne fuit pas
	await _duel(h, "un habitant")
	for x: Citoyen in m.ville._corps.values():
		x.process_mode = Node.PROCESS_MODE_INHERIT
	calmer()
	j().accroupi = false


func _assommer_zombie() -> void:
	m.assommades.imposee = 1.0
	print("Assommer un zombie")
	sans_zombies()
	sans_fauves()
	m.ciel.heure = 12.0
	var f := j().fiche
	f["pv"] = 100.0
	vider_sac()
	var p := plat()
	aller(p)
	await attendre(0.3)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(6, 0.2, 0), PI / 2) as Zombie
	z.process_mode = Node.PROCESS_MODE_DISABLED
	await derriere(z, true)
	ok(m.actions.trouver_cible(j()).get("genre", "") != "assommer", "de face, on ne propose rien")
	m.assommades.tenter(j(), z)
	ok(z.assomme <= 0.0, "de face, ça ne marche pas")
	await derriere(z)
	j().accroupi = false
	ok(m.actions.trouver_cible(j()).get("genre", "") != "assommer", "debout non plus")
	j().accroupi = true
	var c := m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "assommer" and c.has("maintenir"), "accroupi dans son dos : %s" % c.get("texte", ""))
	var xp: float = f["xp"]["discretion"] + f["niv"]["discretion"] * 1000.0
	m.actions.interagir("assommer", z.eid)
	z.process_mode = Node.PROCESS_MODE_INHERIT
	ok(z.assomme > 119.0 and not z.mort, "il tombe, pour deux minutes")
	ok(f["xp"]["discretion"] + f["niv"]["discretion"] * 1000.0 > xp, "la discrétion progresse")
	j().accroupi = false
	z.poches = Inventaire.vide(8)
	Inventaire.ajouter(z.poches, "tissu", 3)
	var ou := z.global_position
	await attendre(3.0)
	ok(z.global_position.distance_to(ou) < 0.5 and f["pv"] >= 99.0, "il reste au sol, sans mordre (%.2f m, %d pv, %d zombies)" % [z.global_position.distance_to(ou), f["pv"], m.entites.de_genre("zombie").size()])
	c = m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "conteneur" and c["id"] == "e:%d" % z.eid, "on propose de le fouiller : %s" % c.get("texte", ""))
	m.actions.interagir("conteneur", c["id"])
	ok(m.interface.conteneur_ouvert() == c["id"], "ses poches s'ouvrent")
	m.actions.tout_prendre(c["id"])
	ok(Inventaire.compter(f["inv"], "tissu") == 3, "on les vide")
	z.assomme = 0.3
	await attendre(0.8)
	ok(z.assomme <= 0.0 and not z.mort and z.collision_layer == 8 and m.interface.conteneur_ouvert() == "", "il se relève, le panneau se ferme")
	ok(await jusqua(func(): return f["pv"] < 99.0, 12), "et il attaque de nouveau")
	var sacs := m.entites.de_genre("sac").size()
	z.blesser(9999.0, j())
	ok(m.entites.de_genre("sac").size() == sacs, "tué après la fouille, il n'a plus rien")
	# Un coup le réveille
	f["pv"] = 100.0
	z = m.entites.creer("zombie", {"type": "brute"}, p + Vector3(6, 0.2, 0), PI / 2) as Zombie
	m.assommades.assommer(z)
	await attendre(0.3)
	z.blesser(5.0, null)
	ok(z.assomme <= 0.0, "un coup le réveille")
	m.assommades.assommer(z)
	z.blesser(9999.0, j())
	await attendre(0.3)
	ok(z.mort and z.assomme <= 0.0, "on peut l'achever au sol")
	var b := m.entites.creer("zombie", {"type": "matriarche"}, p + Vector3(9, 0.2, 0)) as Zombie
	ok(not m.assommades.possible(b), "un monstre de grotte ne se laisse pas assommer")
	z = m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(6, 0.2, 0), PI / 2) as Zombie
	z._cible = j()
	m.assommades.tenter(j(), z)
	ok(z.assomme <= 0.0, "ni un zombie qui nous a repéré")
	sans_zombies()


func _assommer_humain() -> void:
	m.assommades.imposee = 1.0
	print("Assommer un pillard")
	sans_zombies()
	var f := j().fiche
	f["pv"] = 100.0
	var p := plat()
	aller(p)
	await attendre(0.3)
	var b: Bandit = m.annexes.bandit(p + Vector3(8, 0.2, 0))
	b.process_mode = Node.PROCESS_MODE_DISABLED
	await derriere(b)
	var c := m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "assommer", "%s" % c.get("texte", ""))
	m.actions.interagir("assommer", b.eid)
	b.process_mode = Node.PROCESS_MODE_INHERIT
	await attendre(2.0)
	ok(b.assomme > 0.0 and f["pv"] >= 99.0 and m.actions.cases(j(), "e:%d" % b.eid) is Array, "au sol, on peut le fouiller")
	b.assomme = 0.2
	ok(await jusqua(func(): return f["pv"] < 99.0, 12), "réveillé, il se défend")
	m.entites.retirer(b.eid)


func _assommer_ville() -> void:
	m.assommades.imposee = 1.0
	print("Assommer un habitant")
	calmer()
	sans_zombies()
	var v := m.ville
	m.ciel.heure = 11.0
	aller(v.plan.centre + Vector3(0, 0, 4))
	await attendre(3.0)
	var c: Citoyen = null
	for x: Citoyen in v._corps.values():
		if x.metier != "garde" and not x.mort and (c == null or x.global_position.distance_to(j().global_position) < c.global_position.distance_to(j().global_position)):
			c = x
	for x: Citoyen in v._corps.values():
		x.process_mode = Node.PROCESS_MODE_DISABLED
	# Personne d'autre autour : on envoie les voisins au loin
	var places := {}
	for x: Citoyen in v._corps.values():
		if x != c:
			places[x] = x.global_position
			x.global_position += Vector3(0, 0, 400)
	c.etat = "repos"
	await derriere(c)
	m.actions.interagir("assommer", c.eid)
	ok(c.assomme > 0.0 and not v.ennemi_public(j()), "sans témoin, la ville n'en sait rien")
	c.poches = Inventaire.vide(8)
	Inventaire.ajouter(c.poches, "tissu", 2)
	c.valeur_poches = Fouille.valeur(c.poches)
	m.actions.tout_prendre("e:%d" % c.eid)
	ok(Inventaire.compter(c.poches, "tissu") == 0 and not v.ennemi_public(j()), "fouillé sans témoin")
	var n := v.societe.gens.size()
	c.process_mode = Node.PROCESS_MODE_INHERIT
	c.assomme = 0.3
	await attendre(1.5)
	ok(c.assomme <= 0.0 and not c.mort and c.etat != "mort" and v.societe.gens.size() == n, "il se relève et reprend sa vie (%s)" % c.etat)
	# Devant quelqu'un
	c.process_mode = Node.PROCESS_MODE_DISABLED
	c.etat = "repos"
	var t: Citoyen = places.keys().filter(func(x): return x.metier != "garde")[0]
	t.etat = "repos"
	await derriere(c)
	t.global_position = j().global_position + c.avant() * -3.0
	t.rotation.y = c.rotation.y
	await attendre(0.1)
	m.actions.interagir("assommer", c.eid)
	ok(c.assomme > 0.0 and v.ennemi_public(j()), "devant témoin, la ville est contre nous")
	calmer()
	for x in places:
		if is_instance_valid(x):
			x.global_position = places[x]
	for x: Citoyen in v._corps.values():
		x.process_mode = Node.PROCESS_MODE_INHERIT
	j().accroupi = false


## Un pillard assommé, puis chargé sur les épaules, avec ou sans corde.
func emporter(p: Vector3, corde := true) -> Entite:
	var b: Bandit = m.annexes.bandit(p)
	b.global_position = p
	m.assommades.assommer(b)
	aller(p + Vector3(0, 0, 1.2))
	await attendre(0.2)
	if corde:
		Inventaire.ajouter(j().fiche["inv"], "corde", 1)
	m.actions.interagir("emporter", b.eid)
	await attendre(0.2)
	return m.entites.liste.get(j().porte)


func _captifs_zombie() -> void:
	print("Emporter un zombie")
	sans_zombies()
	sans_fauves()
	m.ciel.heure = 12.0
	m.ciel.jour = 1
	vider_sac()
	var f := j().fiche
	f["pv"] = 100.0
	var p := plat()
	aller(p)
	await attendre(0.3)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(0, 0.1, -1.2), 0.0) as Zombie
	m.assommades.assommer(z, 6.0)
	await attendre(0.2)
	j().lacet = 0.0
	var c := m.actions.trouver_cible(j())
	ok(c.get("tenir", ["", 0])[0] == "emporter", "au sol, un appui long l'emporte")
	m.actions.interagir("emporter", z.eid)
	await attendre(0.3)
	var q = m.entites.liste.get(j().porte)
	ok(q is Zombie and q.captif and not q.noue and q.global_position.distance_to(j().global_position) < 2.0, "sans corde, il est sur les épaules")
	ok(await jusqua(func(): return j().porte == 0, 10) and not q.captif and not q.mort, "il se réveille et se débat")
	ok(await jusqua(func(): return f["pv"] < 99.0, 12), "et il mord")
	sans_zombies()
	f["pv"] = 100.0
	# Avec une corde, jusqu'au poteau
	z = m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(0, 0.1, -1.2), 0.0) as Zombie
	m.assommades.assommer(z, 3.0)
	aller(p)
	await attendre(0.2)
	Inventaire.ajouter(f["inv"], "corde", 1)
	m.actions.interagir("emporter", z.eid)
	await attendre(4.0)
	q = m.entites.liste.get(j().porte)
	ok(q is Zombie and q.noue and Inventaire.compter(f["inv"], "corde") == 0, "ligoté, il ne se débat pas")
	m.elevage.poser(j())
	await attendre(0.5)
	c = m.actions.trouver_cible(j())
	ok(j().porte == 0 and c.get("genre", "") == "captif", "posé, on peut le reprendre : %s" % c.get("texte", ""))
	m.actions.interagir("captif", q.eid)
	await attendre(0.2)
	var sid := m.structures.poser("poteau", Transform3D(Basis(), j().global_position + Vector3(0, 0, -2.0)))
	c = m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "installer", "%s" % c.get("texte", ""))
	m.actions.interagir("installer", sid)
	await attendre(1.0)
	ok(j().porte == 0 and m.captifs.au_poteau(q) and q.global_position.distance_to(m.structures.pieces[sid]["t"].origin) < 0.6, "attaché au poteau")
	ok(f["pv"] >= 99.0, "il ne mord plus")
	var l := m.captifs.exporter()
	ok(l.size() == 1 and l[0]["place"] == sid, "la sauvegarde le garde")
	m.entites.retirer(q.eid)
	m.captifs.importer(l)
	await attendre(0.3)
	ok(m.captifs.occupants(sid).size() == 1, "et le remet au poteau")
	m.structures.detruire(sid)
	sans_zombies()


func _captifs_poteau() -> void:
	print("Nourrir les zombies")
	sans_zombies()
	vider_sac()
	var f := j().fiche
	f["pv"] = 100.0
	var p := plat()
	var s := await emporter(p) as Survivant
	ok(s != null and s.captif and s.noue and s.fiche["origine"] == "pillards" and s.nom != "Pillard", "le pillard a un nom : %s" % (s.nom if s else ""))
	var sid := m.structures.poser("poteau", Transform3D(Basis(), j().global_position + Vector3(0, 0, -2.0)))
	m.actions.interagir("installer", sid)
	await attendre(0.5)
	ok(m.captifs.au_poteau(s) and s.etat == "repos", "attaché debout")
	aller(p + Vector3(0, 0, 45))
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(26, 0.3, 0), 0.0) as Zombie
	ok(await jusqua(func(): return s.pv < s.pv_max, 50), "un zombie qui passe vient le mordre")
	ok(await jusqua(func(): return not is_instance_valid(s) or s.mort, 60), "il est dévoré")
	ok(z.repu > 60.0 and z._cible == null, "le zombie est repu")
	aller(z.global_position + z.avant() * 7.0)
	f["pv"] = 100.0
	await attendre(3.0)
	ok(z._cible == null and f["pv"] >= 99.0, "et nous laisse passer")
	m.structures.detruire(sid)
	sans_zombies()


func _captifs_cellule() -> void:
	print("Prison")
	sans_zombies()
	vider_sac()
	var f := j().fiche
	f["pv"] = 100.0
	f["argent"] = 500
	var p := plat()
	aller(p + Vector3(0, 0, 8))
	await attendre(0.3)
	var t := Transform3D(Basis(), p + Vector3(0, 0, -4))
	ok(m.structures.placement_valide("cellule", t) and not m.structures.placement_valide("cellule", Transform3D(Basis(), j().global_position)), "la cellule se pose, mais pas sur soi")
	var sid := m.structures.poser("cellule", t)
	var s := await emporter(p, false) as Survivant
	ok(s and not s.noue, "emporté sans corde")
	aller(p + Vector3(0, 0, -1.4))
	await attendre(0.2)
	var c := m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "installer", "%s" % c.get("texte", ""))
	m.actions.interagir("installer", sid)
	await attendre(1.5)
	ok(m.captifs.en_cellule(s) and s.global_position.distance_to(t.origin) < 1.5 and s.global_position.y > t.origin.y - 0.1, "sous clé (%s)" % s.etat)
	c = m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "panneau" and c["id"] == sid, "%s" % c.get("texte", ""))
	m.interface.montrer_panneau(sid)
	await attendre(0.2)
	ok(m.interface.panneau.find_children("*", "Label", true, false).any(func(x): return x.text.contains("Volonté")), "le panneau montre sa volonté")
	Inventaire.ajouter(f["inv"], "viande_cuite", 1)
	m.captifs.agir(s.eid, "nourrir")
	ok(Inventaire.compter(f["inv"], "viande_cuite") == 0 and s.captivite["repas"] > m.elevage.heure(), "nourri")
	var v: float = s.captivite["volonte"]
	m.captifs.agir(s.eid, "soudoyer")
	ok(f["argent"] == 470 and s.captivite["volonte"] < v - 10.0, "soudoyé")
	m.captifs.agir(s.eid, "soudoyer")
	ok(f["argent"] == 470, "pas deux fois de suite")
	m.captifs.agir(s.eid, "recruter")
	ok(s.captif, "il refuse encore de nous suivre")
	# La rançon, payée ou refusée
	var sauve: Array = m.recrues.exporter()["gens"].filter(func(x): return x["captif"])
	ok(sauve.size() == 1 and sauve[0]["place"] == sid and sauve[0]["captivite"].has("volonte"), "la sauvegarde garde tout")
	m.captifs.agir(s.eid, "rancon")
	ok(s.captivite["rancon"] > 0.0, "rançon demandée")
	s.captivite["rancon"] = m.elevage.heure()
	var prix: int = s.captivite["prix"]
	m.captifs.battement()
	ok((f["argent"] == 470 + prix and not s.captif) or (s.captif and s.captivite["refus"] > m.elevage.heure()), "réponse : %s" % ("refusée" if s.captif else "payée"))
	var essais := 0
	while s.captif and essais < 60:
		essais += 1
		s.captivite["refus"] = -1.0
		m.captifs.agir(s.eid, "rancon")
		s.captivite["rancon"] = m.elevage.heure()
		m.captifs.battement()
	ok(not s.captif and s.ordre == "partir" and f["argent"] == 470 + prix, "libre après paiement")
	await attendre(1.5)
	ok(s.global_position.distance_to(t.origin) > 1.5, "sorti de la cellule")
	m.entites.retirer(s.eid)
	# Il craque avec le temps
	s = await emporter(p) as Survivant
	aller(p + Vector3(0, 0, -1.4))
	m.actions.interagir("installer", sid)
	await attendre(0.5)
	m.captifs.battement()
	s.captivite["maj"] -= 36.0
	m.captifs.battement()
	ok(s.captivite["volonte"] > 40.0 and s.captivite["volonte"] < 60.0, "à moitié résigné en un jour et demi (%d)" % s.captivite["volonte"])
	s.captivite["maj"] -= 40.0
	m.captifs.battement()
	ok(s.captivite["volonte"] <= 0.0, "il finit par craquer")
	m.captifs.agir(s.eid, "recruter")
	await attendre(1.0)
	ok(not s.captif and s.maitre == j().ident and s.global_position.distance_to(t.origin) > 1.5, "et rejoint l'équipe")
	m.entites.retirer(s.eid)
	# Cellule détruite
	s = await emporter(p) as Survivant
	aller(p + Vector3(0, 0, -1.4))
	m.actions.interagir("installer", sid)
	await attendre(0.3)
	m.structures.detruire(sid)
	ok(not s.captif and s.ordre == "partir", "cellule détruite : il s'enfuit")
	m.entites.retirer(s.eid)


func _captifs_ville() -> void:
	print("Enlever un garde")
	calmer()
	sans_zombies()
	vider_sac()
	var v := m.ville
	m.ciel.heure = 11.0
	aller(v.plan.centre + Vector3(0, 0, 4))
	await attendre(3.0)
	var c: Citoyen = v._corps.values().filter(func(x): return x.metier == "garde" and not x.mort)[0]
	var id := c.id
	m.actions.teleporter(j(), c.global_position + Vector3(0.8, 0.1, 0))
	m.assommades.assommer(c)
	Inventaire.ajouter(j().fiche["inv"], "corde", 1)
	m.actions.interagir("emporter", c.eid)
	await attendre(0.3)
	var s = m.entites.liste.get(j().porte)
	ok(s is Survivant and s.noue and not v.societe.gens.has(id), "il a quitté la ville sur nos épaules")
	ok(s.fiche["origine"] == v.societe.faction and s.fiche["metier"] == "garde", "sa faction paiera pour lui")
	m.elevage.poser(j())
	var n := 0
	for x: Ville in m.villes.values():
		n += x.societe.en_route.size()
	m.captifs.renvoyer(s)
	var n2 := 0
	for x: Ville in m.villes.values():
		n2 += x.societe.en_route.size()
	ok(n2 == n + 1, "relâché, il rentre dans une ville des siens")
	calmer()


func _fuite() -> void:
	print("Fuir le camp")
	sans_zombies()
	m._camps.clear()
	m._peupler_camps()
	ok(m.entites.de_genre("zombie").size() <= 7, "camp allégé (%d zombies)" % m.entites.de_genre("zombie").size())
	ok(m.entites.de_genre("zombie").all(func(z): return not m.couloir_cages(z.global_position)), "personne entre les cages et la sortie")
	sans_zombies()
	# Dans le dos, accroupi puis debout
	var p := plat()
	aller(p)
	await attendre(0.3)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(0, 0.3, 4.0), 0.0) as Zombie
	j().accroupi = true
	z.set_physics_process(false)
	z._reflechir()
	ok(z._cible == null and z.menace(j()) == 0, "accroupi dans son dos à 4 m : invisible")
	z.rotation.y = PI
	z._reflechir()
	ok(z._cible == j() and z.menace(j()) == 2, "en face de lui : repéré")
	z._cible = null
	z.rotation.y = 0.0
	j().accroupi = false
	z._reflechir()
	ok(z._cible == j(), "debout dans son dos à 4 m : repéré")
	sans_zombies()
	# Cinq évasions accroupies, tout droit, depuis la cage
	var reussies := 0
	m.ciel.heure = 12.0
	for essai in 5:
		m._vider_camp("camp")
		m._camps.erase("camp")
		m._peupler_camps()
		j().fiche["pv"] = 100.0
		var c: Vector3 = m.gen.cages[1]
		j().accroupi = true
		aller(c + Vector3(2.5, 0, 0))
		var vu := false
		var camp: Vector3 = m.lieu("camp")["pos"]
		for pas in 110:
			var q := c + Vector3(2.5 + pas * 0.22, 0, 0)
			q.z = move_toward(c.z, camp.z, pas * 0.05)
			q.y = m.gen.hauteur(q.x, q.z)
			j().global_position = q
			await attendre(0.1)
			vu = vu or m.entites.de_genre("zombie").any(func(e): return e._cible == j())
		if not vu:
			reussies += 1
	j().accroupi = false
	ok(reussies >= 3, "évasions accroupies sans être vu : %d sur 5" % reussies)
	sans_zombies()


func _ville_defense() -> void:
	print("Ville : tout le monde contre les zombies")
	var v := m.ville
	sans_zombies()
	calmer()
	m.ciel.heure = 11.0
	aller(v.plan.monde(Vector2(0, 9)))
	await attendre(2.5)
	var p := v.plan.monde(Vector2(4, 12), 0.2)
	j().en_cage = true
	var z := m.entites.creer("zombie", {"type": "brute"}, p) as Zombie
	var civils := [0]
	var tue: bool = await jusqua(func():
		civils[0] = maxi(civils[0], m.entites.de_genre("citoyen").filter(func(c): return c.sort == "combat" and c.metier != "garde").size())
		return not is_instance_valid(z) or z.mort, 40)
	ok(civils[0] >= 3, "des habitants qui ne sont pas gardes se battent (%d)" % civils[0])
	ok(tue, "la brute est abattue")
	var avant := v.societe.gens.size()
	v.mairie.assaut("zombies", 4)
	var ids: Array = v.mairie._assaut["eids"].duplicate()
	ok(ids.size() == 4, "une petite horde arrive")
	var fin: bool = await jusqua(func(): return v.mairie._assaut.is_empty(), 90)
	if not fin:
		for i in ids:
			var e = m.entites.liste.get(i)
			if e and not e.mort:
				print("    zombie en %s, état %s, but %s, cible %s, bloqué %.1f, sans issue %s" % [v.plan.local(e.global_position), e.etat, e._but, e._cible, e.bloque, e._sans_issue])
	ok(fin, "elle est repoussée (%d habitants sur %d)" % [v.societe.gens.size(), avant])
	j().en_cage = false
	ok(await jusqua(func(): return m.entites.de_genre("citoyen").all(func(e): return e.mort or e.sort != "combat"), 20), "chacun retourne à ses affaires")
	# Réfugié dans une maison : le zombie passe par la porte, pas par le mur
	var lot := -1
	for i in v.plan.terrains.size():
		if lot < 0 and v.etats[i][0] == "habitee" and v.portes[i] and not v.portes[i]["ouverte"] and v._plans[i].noeuds.size() > 2:
			lot = i
	var rep := v.plan.repere(v.plan.terrains[lot])
	aller_exact(rep * v._plans[lot].noeuds[2] + Vector3.UP * 0.2)
	await attendre(0.5)
	j().fiche["pv"] = 100.0
	z = m.entites.creer("zombie", {"type": "rodeur"}, rep * Vector3(0, 0.3, -v._plans[lot].p / 2 - 1.5)) as Zombie
	for c in m.entites.de_genre("citoyen"):       # personne ne vient l'arrêter
		c.set_physics_process(false)
	z.pv_max = 1e6
	z.pv = 1e6
	var entre: bool = await jusqua(func():
		z._cible = j()
		z._penser = 1.0          # aucune autre proie ne le détourne
		return j().fiche["pv"] < 99.0, 45)
	ok(entre and v.portes[lot]["ouverte"] and v.batiment_a(z.global_position) == lot, "un zombie force la porte d'une maison au lieu de traverser le mur")
	if not entre:
		print("    zombie en %s, joueur en %s, bloqué %.1f, pas %d/%d, sans issue %s" % [rep.affine_inverse() * z.global_position, rep.affine_inverse() * j().global_position, z.bloque, z._pas, z._piste.size(), z._sans_issue])
	sans_zombies()
	for c in m.entites.de_genre("citoyen"):
		c.set_physics_process(true)
	# Le Refuge, où personne ne meurt, se défend aussi
	var r: Vector3 = m.lieu("village")["pos"]
	aller(r + Vector3(5, 0, 6))
	await attendre(0.5)
	z = m.entites.creer("zombie", {"type": "rodeur"}, r + Vector3(9, 0.5, 9)) as Zombie
	ok(await jusqua(func(): return not is_instance_valid(z) or z.mort, 25), "les villageois du Refuge tuent un zombie")
	var places: bool = await jusqua(func(): return m.entites.de_genre("pnj").all(func(e): return not e.en_garde()), 40)
	ok(places, "et reprennent leur place")
	if not places:
		for e in m.entites.de_genre("pnj").filter(func(x): return x.en_garde()):
			print("    %s à %.1f m de sa place, état %s, ennemi %s" % [e.nom, e.position.distance_to(e._place), e.etat, e._ennemi])


func _ville_reveil() -> void:
	print("Tomber en ville")
	sans_zombies()
	calmer()
	var v := m.ville
	vider_sac()
	donner("bois", 7)
	aller(v.plan.monde(v.plan.portes[0]["pos"] * 1.35))
	await attendre(0.3)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.2)
	ok(j().fiche["pv"] < 8.0, "à peine vivant (%d pv)" % j().fiche["pv"])
	ok(not j().mort and not j().en_cage and v.contient(j().global_position), "tombé devant la porte, réveillé en ville")
	ok(Inventaire.compter(j().fiche["inv"], "bois") == 7, "avec son sac")
	aller(m.lieu("village")["pos"] + Vector3(30, 0, 0))
	await attendre(0.3)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.2)
	ok(not j().en_cage and j().global_position.distance_to(m.lieu("village")["pos"]) < 12.0, "au Refuge aussi")
	v.ennemis[j().ident] = v._heure_abs() + 24.0
	aller(v.plan.monde(Vector2(0, 9)))
	await attendre(0.2)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.2)
	ok(not j().en_cage and not v.contient(j().global_position, 15.0), "ennemi de la ville : jeté dehors")
	calmer()


func _capture() -> void:
	print("Capture par les zombies")
	# Près d'une ville, on y serait soigné au lieu d'être capturé
	for k in 30:
		aller(plat())
		if m.refuge_de(j()).is_empty():
			break
	ok(m.refuge_de(j()).is_empty(), "loin de toute ville")
	sans_zombies()
	m._peupler_camp()
	vider_sac()
	donner("bois", 12)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	ok(j().mort, "le joueur tombe")
	await attendre(5.2)
	ok(not j().mort and j().en_cage and j().fiche["prison"] >= 0, "réveil dans une cage")
	ok(j().fiche["pv"] < 8.0, "à peine vivant (%d pv)" % j().fiche["pv"])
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
	m.crochetage.imposee = 1.0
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


## Un loup sauvage de passage peut s'en mêler et fausser l'essai.
func sans_fauves() -> void:
	for a in m.entites.de_genre("animal"):
		if a.sauvage():
			m.entites.retirer(a.eid)


var loup: Animal
func _dressage() -> void:
	print("Apprivoisement")
	sans_zombies()
	sans_fauves()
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
	# Quelqu'un d'immobile pile sur son chemin ne doit pas l'arrêter
	aller(loup.global_position + Vector3(0, 0, 16))
	var gene := animal("cerf", loup.global_position + Vector3(0, 0, 2.5))
	ok(await jusqua(func(): return loup.global_position.distance_to(j().global_position) < 6.0, 12), "il contourne une créature qui gêne")
	m.entites.retirer(gene.eid)
	# Un rocher bas non plus : c'est là que les bêtes restaient coincées
	for i in m.gen.nat_type.size():
		var r := m.gen.nat_pos[i]
		if m.gen.nat_type[i] == "rocher" and r.y > 3.0 and m.gen.normale(r.x, r.z).y > 0.97 and m.nature.autour(r, 6.0, ["arbre", "arbre_mort", "rocher", "filon_fer"]).size() == 1:
			aller(r + Vector3(0, 0, 9))
			loup.global_position = r + Vector3(0, 0.5, -5)
			break
	ok(await jusqua(func(): return loup.global_position.distance_to(j().global_position) < 6.0, 12), "il contourne un rocher")
	aller(base + Vector3(18, 0, 9))
	await attendre(0.1)
	loup.global_position = j().global_position + Vector3(3, 0.3, 0)
	print("    loup : vie %d, à terre %s, à %.1f m, cible %s, bloqué %.1f s" % [loup.pv, loup.mort, loup.global_position.distance_to(j().global_position), loup._cible, loup.bloque])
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


func animal(type: String, p: Vector3, d := {}) -> Animal:
	var x := {"type": type, "maitre": j().ident, "ordre": "rester", "poste": p, "nom": "Essai"}
	x.merge(d, true)
	return m.entites.creer("animal", x, p + Vector3.UP * 0.3) as Animal


## Fait passer des heures de jeu, avec des battements réguliers.
func heures(n: float) -> void:
	while n > 0.0:
		m.ciel.heure += minf(n, 1.0)
		if m.ciel.heure >= 24.0:
			m.ciel.heure -= 24.0
			m.ciel.jour += 1
		m.elevage.battement()
		n -= 1.0


var chien: Animal
func _chien() -> void:
	print("Chien")
	ok(m.entites.de_genre("animal").filter(func(a): return a.type == "chien").size() >= 4, "des chiens errants vivent sur l'île")
	sans_zombies()
	sans_fauves()
	base = plat()
	aller(base)
	vider_sac()
	donner("collier", 1)
	en_main("collier")
	await attendre(0.3)
	chien = m.entites.creer("animal", {"type": "chien"}, base + Vector3(10, 0.5, 0)) as Animal
	ok(await jusqua(func(): return chien.global_position.distance_to(j().global_position) < 6.0, 12), "un chien errant s'approche tout seul")
	var vie: float = j().fiche["pv"]
	for k in 90:
		m.actions.dresser(chien.eid)
		await attendre(0.12)
		if not chien.sauvage():
			break
	ok(not chien.sauvage() and j().fiche["pv"] >= vie, "il se laisse apprivoiser sans se battre (%s)" % chien.nom)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, base + Vector3(-16, 0.5, 0)) as Zombie
	m.actions.ordre_rapide(z.eid)
	ok(chien._cible == z, "« attaque » : il part sur l'ennemi visé")
	var debut := chien.pv
	ok(await jusqua(func(): return z.mort, 25), "il tue un rôdeur (vie %d puis %d)" % [debut, chien.pv])
	sans_zombies()
	m.elevage.renommer(chien.eid, "  Capitaine Croquette le grand ")
	ok(chien.nom == "Capitaine Croque", "on peut le renommer")


func _blesse() -> void:
	print("Soins")
	vider_sac()
	aller(chien.global_position + Vector3(1.5, 0, 0))
	await attendre(0.2)
	chien.pv = chien.pv_max * 0.2
	var z := m.entites.creer("zombie", {"type": "rodeur"}, chien.global_position + Vector3(25, 0.3, 0)) as Zombie
	chien.aider(z)
	ok(chien._cible == null, "gravement blessé, il ne retourne pas au combat")
	sans_zombies()
	donner("bandage", 1)
	en_main("bandage")
	j().lacet = atan2(-(chien.global_position.x - j().global_position.x), -(chien.global_position.z - j().global_position.z))
	var c := m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "soin", "on propose : %s" % c.get("texte", "rien"))
	m.actions.interagir("soin", chien.eid)
	ok(chien.pv > chien.pv_max * 0.65 and Inventaire.compter(j().fiche["inv"], "bandage") == 0, "le bandage le soigne (%d / %d)" % [chien.pv, chien.pv_max])
	donner("baies", 1)
	donner("viande_crue", 1)
	m.elevage.demander_soin(chien.eid, "baies")
	ok(Inventaire.compter(j().fiche["inv"], "baies") == 1, "un chien ne mange pas de baies")
	m.elevage.demander_soin(chien.eid, "viande_crue")
	ok(chien.repu > m.elevage.heure() + 10.0, "il mange de la viande")
	var v := chien.pv
	chien._calme = 20.0
	await attendre(2.0)
	ok(chien.pv > v, "au calme, il récupère tout seul")


func _inconscient() -> void:
	print("Animal inconscient")
	chien.blesser(9999.0, null)
	ok(m.elevage.soigneur_proche(m.ville.devant_infirmerie()) == "hauteroche", "l'infirmerie de la ville soigne aussi les animaux")
	ok(chien.soin == "inconscient" and chien.mort and m.entites.liste.has(chien.eid), "à zéro vie, il est inconscient, pas mort")
	await attendre(0.5)
	aller(chien.global_position + Vector3(1.2, 0, 0))
	await attendre(0.2)
	j().lacet = atan2(-(chien.global_position.x - j().global_position.x), -(chien.global_position.z - j().global_position.z))
	ok(m.actions.trouver_cible(j()).get("genre", "") == "porter", "on propose de le porter")
	m.actions.interagir("porter", chien.eid)
	await attendre(0.2)
	ok(j().porte == chien.eid and chien.global_position.distance_to(j().global_position) < 2.0 and chien.global_position.y > j().global_position.y + 0.8, "il est sur les épaules")
	aller(base + Vector3(3, 0, 3))
	Input.action_press("avant")
	Input.action_press("courir")
	await attendre(1.0)
	ok(j().etat == "marche" and chien.global_position.distance_to(j().global_position) < 2.0, "on marche avec lui, sans pouvoir courir")
	Input.action_release("avant")
	Input.action_release("courir")
	m.actions.interagir("poser", chien.eid)
	await attendre(1.0)
	var sol := m.gen.hauteur(chien.global_position.x, chien.global_position.z)
	ok(j().porte == 0 and absf(chien.global_position.y - sol) < 0.4, "on le repose au sol")
	# Capturé en le portant : l'animal reste sur place
	m.elevage.porter(j(), chien)
	var la := j().global_position
	m.actions.blesser_joueur(j(), 999.0, null, {})
	ok(j().porte == 0 and chien.global_position.distance_to(la) < 2.0, "si je tombe, il reste là")
	await attendre(5.2)
	m.ouvrir_cage(j().fiche["prison"])
	sans_zombies()
	# Sauvegardé puis rechargé à terre
	m.enregistrer()
	var garde: Dictionary = m._lire(NOM)["animaux"][0]
	ok(garde["soin"] == "inconscient" and garde["echeance"] == chien.echeance, "la sauvegarde retient son état")
	aller(chien.global_position + Vector3(1, 0, 0))
	await attendre(0.2)
	m.elevage.porter(j(), chien)
	var nour: Pnj = m.entites.de_genre("pnj").filter(func(p): return p.donnees.has("soigneur"))[0]
	aller(nour.global_position + Vector3(0, 0, 1.8))
	await attendre(0.3)
	var c := m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "infirmerie", "près de Nour : %s" % c.get("texte", "rien"))
	j().fiche["pv"] = 20.0
	j().fiche["infection"] = 40.0
	m.actions.interagir("infirmerie", "village")
	ok(m.interface._dialogue.visible and m.interface._reponses.size() == 2, "on propose de nous soigner : %s" % m.interface._dialogue_txt.text)
	m.interface._repondre(0)
	await attendre(1.1)
	ok(m.interface._noir.modulate.a > 0.9 and not m.jeu_actif(), "l'écran est noir")
	await attendre(1.0)
	ok(not chien.mort and chien.pv == chien.pv_max and chien.soin == "" and j().porte == 0 and chien.ordre == "suivre", "le chien est debout et guéri")
	ok(j().fiche["pv"] == j().fiche["pv_max"] and j().fiche["infection"] < 1.0, "moi aussi")
	ok(await jusqua(func(): return m.jeu_actif() and m.interface._noir.modulate.a < 0.05, 5.0), "et le jour revient")
	m.actions.interagir("pnj", nour.eid)
	ok(m.interface._reponses.is_empty(), "en pleine forme, Nour parle d'autre chose")
	m.interface._dialogue.visible = false
	# À la ville : dans l'infirmerie, puis l'infirmière elle-même
	var i := m.ville.plan.terrains.find_custom(func(t): return t["type"] == "infirmerie")
	aller(m.ville.plan.repere(m.ville.plan.terrains[i]).origin + Vector3(0, 0.1, 0))
	await attendre(0.5)
	j().fiche["pv"] = 30.0
	ok(m.elevage.infirmerie_ici(j().global_position) == "hauteroche", "dans l'infirmerie")
	ok(await jusqua(func(): return m.ville._corps.values().any(func(x): return x.metier == "soignant"), 20.0), "il y a une infirmière")
	var inf: Citoyen = m.ville._corps.values().filter(func(x): return x.metier == "soignant")[0]
	inf.etat = "repos"
	inf.sort = "routine"
	m.actions.interagir("citoyen", inf.eid) if inf.global_position.distance_to(j().global_position) < 5.0 else m.elevage.proposer(j(), "hauteroche", inf)
	ok(m.interface._dialogue_nom.text == inf.nom, "%s propose : %s" % [inf.nom, m.interface._dialogue_txt.text])
	m.interface._repondre(0)
	await attendre(2.0)
	ok(j().fiche["pv"] == j().fiche["pv_max"] and j().global_position.distance_to(m.ville.devant_infirmerie()) < 3.0, "guéri, devant l'infirmerie")
	await attendre(3.0)
	# Loin de tout : un lit suffit
	aller(base)
	chien.blesser(9999.0, null)
	await attendre(0.3)
	var q := base + Vector3(2.5, 0, 0)
	q.y = m.gen.hauteur(q.x, q.z)
	var lit := m.structures.poser("lit", Transform3D(Basis(), q))
	m.elevage._poser(chien.eid, base + Vector3(1, 0.2, 1), 0.0)
	m.elevage.porter(j(), chien)
	aller(q + Vector3(-1.4, 0.1, 0))
	await attendre(0.3)
	c = m.actions.trouver_cible(j())
	ok(c.get("genre", "") == "coucher", "devant le lit : %s" % c.get("texte", "rien"))
	m.actions.interagir("coucher", chien.eid)
	await attendre(0.8)
	ok(chien.soin == "alite" and j().porte == 0 and chien.global_position.distance_to(q) < 1.2 and chien.global_position.y > q.y + 0.4, "il est couché dans le lit")
	ok(m.elevage.lit_libre(q) < 0, "un seul par lit")
	heures(0.9)
	ok(chien.mort, "pas encore réveillé")
	heures(0.2)
	ok(not chien.mort and chien.soin == "" and chien.pv < 2.0 and chien.ordre == "suivre", "une minute après, debout avec %.0f PV" % chien.pv)
	m.structures.detruire(lit)
	chien.pv = chien.pv_max
	m.actions.ordonner(chien.eid, "suivre")
	aller(nour.global_position + Vector3(0, 0, 14))
	ok(await jusqua(func(): return chien.global_position.distance_to(j().global_position) < 6.0, 12), "il me suit de nouveau")
	# Abandonné trop longtemps
	var perdu := animal("loup", base)
	perdu.blesser(9999.0, null)
	heures(47.0)
	ok(m.entites.liste.has(perdu.eid), "il tient près de deux jours")
	heures(2.0)
	ok(not m.entites.liste.has(perdu.eid), "sans soins, il finit par mourir")


func _enclos() -> void:
	print("Enclos")
	sans_zombies()
	for a in m.entites.de_genre("animal"):
		m.entites.retirer(a.eid)
	base = plat()
	aller(base + Vector3(0, 0, 3))
	await attendre(0.2)
	var a := animal("biche", base + Vector3(2, 0, 2))
	m.actions.ordonner(a.eid, "elevage")
	ok(a.ordre == "rester", "pas d'enclos sans mangeoire")
	vider_sac()
	donner("bois", 20)
	donner("fibre", 10)
	m.actions.construire("mangeoire", Transform3D(Basis(), base))
	var sid := m.structures.plus_proche(base, 1.0, "mangeoire")
	ok(sid > 0 and m.structures.pieces[sid]["contenu"].size() == 8 and m.structures.coffres_autour(base).is_empty(), "mangeoire posée, le craft n'y touche pas")
	m.actions.ordonner(a.eid, "elevage")
	ok(a.ordre == "elevage", "la biche va à l'enclos")
	heures(30.0)
	var contenu: Array = m.structures.pieces[sid]["contenu"]
	ok(Inventaire.est_vide(contenu) and a.production == 0.0, "sans nourriture, rien")
	Inventaire.ajouter(contenu, "baies", 3)
	m.structures.poser("coffre", Transform3D(Basis(), base + Vector3(4, 0, 0)))
	var coffre: Array = m.structures.pieces[m.structures.plus_proche(base + Vector3(4, 0, 0), 1.0, "coffre")]["contenu"]
	heures(26.0)
	ok(Inventaire.compter(coffre, "lait") >= 1 and Inventaire.compter(contenu, "baies") == 0, "nourrie, elle donne du lait dans le coffre (%d), 3 baies mangées" % Inventaire.compter(coffre, "lait"))
	a.global_position = base + Vector3(14, 0.5, 0)
	ok(await jusqua(func(): return a.global_position.distance_to(base) < 7.0, 15), "elle revient autour de la mangeoire")


func _naissance() -> void:
	print("Naissance")
	var sid := m.structures.plus_proche(base, 1.0, "mangeoire")
	Inventaire.ajouter(m.structures.pieces[sid]["contenu"], "baies", 60)
	var mere: Animal = m.entites.de_genre("animal").filter(func(x): return x.type == "biche" and x.maitre == j().ident)[0]
	heures(2.0)
	ok(mere.gestation == 0.0, "seule, elle n'attend rien")
	m.actions.ordonner(animal("cerf", base + Vector3(-2, 0, 2)).eid, "elevage")
	heures(2.0)
	ok(mere.gestation > 0.0, "avec un cerf, elle attend un petit")
	heures(25.0)
	var petits := m.entites.de_genre("animal").filter(func(x): return x.maitre == j().ident and not x.adulte())
	ok(petits.size() == 1 and petits[0].type in ["cerf", "biche"] and petits[0].ordre == "elevage", "un petit est né : %s" % petits.map(func(x): return x.def["nom"]))
	var p: Animal = petits[0]
	p._grandir()
	var t0 := p.modele.scale.x
	ok(t0 < p._echelle.x * 0.55 and p.pv_max < p.def["pv"] * 0.6, "il est petit et fragile")
	heures(49.0)
	p._grandir()
	ok(p.adulte() and is_equal_approx(p.modele.scale.x, p._echelle.x) and p.pv_max >= p.def["pv"], "deux jours plus tard, il est adulte")
	Inventaire.ajouter(m.structures.pieces[sid]["contenu"], "fibre", 300)
	heures(24.0 * 25)
	var n := m.entites.de_genre("animal").filter(func(x): return x.maitre == j().ident).size()
	ok(n >= 6 and n <= Elevage.PAR_ENCLOS, "l'enclos se remplit sans déborder (%d)" % n)


## La construction toute faite, avec une autre espèce : un couple, un petit, qui grandit peu à peu.
func _repas_seuls() -> void:
	print("Ils se nourrissent seuls")
	var q := j().global_position
	donner("bois", 30)
	donner("fibre", 30)
	var sid := -1
	for k in 200:
		var p := q + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		p.y = m.gen.hauteur(p.x, p.z)
		if m.structures.placement_valide("mangeoire", Transform3D(Basis(), p)):
			m.actions.construire("mangeoire", Transform3D(Basis(), p))
			sid = m.structures.plus_proche(p, 1.0, "mangeoire")
			break
	ok(sid > 0, "mangeoire posée")
	var o: Vector3 = m.structures.pieces[sid]["t"].origin
	var auge: Array = m.structures.pieces[sid]["contenu"]
	var garde := animal("loup", o + Vector3(5, 0.4, 0), {"ordre": "base", "poste": o + Vector3(4, 0, 0)})
	var ours := animal("ours", o + Vector3(-5, 0.4, 0), {"ordre": "elevage", "poste": o})
	garde.pv = 20.0
	Inventaire.ajouter(auge, "citrouille", 5)
	m.elevage.battement()
	ok(ours.repu > m.elevage.heure() and garde.repu <= m.elevage.heure(), "l'ours mange la citrouille, pas le loup")
	Inventaire.ajouter(auge, "viande_crue", 5)
	m.elevage.battement()
	ok(garde.repu > m.elevage.heure() and Inventaire.compter(auge, "viande_crue") == 3, "un simple gardien de la base se sert aussi")
	ok(garde.pv < 22.0, "manger ne soigne pas d'un coup")
	ok(await jusqua(func(): return garde.etat == "mange" and garde.global_position.distance_to(o) < 3.0, 12.0), "on le voit aller manger")
	for a in [garde, ours]:
		m.entites.retirer(a.eid)
	m.structures.detruire(sid)


func _ferme() -> void:
	print("Élevage tout fait")
	for a in m.entites.de_genre("animal"):
		m.entites.retirer(a.eid)
	var p := Vector3.INF
	for k in 4000:
		var q := Vector3(randf_range(-380, 380), 0, randf_range(-380, 380))
		q.y = m.gen.hauteur(q.x, q.z)
		if q.y > 1.5 and m.gen._libre(q.x, q.z, 30.0) and m.structures.placement_valide("elevage", Transform3D(Basis(), q)):
			p = q
			break
	ok(p != Vector3.INF, "il y a la place pour un élevage")
	aller(p + Vector3(0, 0, 3))
	await attendre(0.3)
	vider_sac()
	donner("bois", 60)
	donner("fibre", 40)
	m.actions.construire("elevage", Transform3D(Basis(), p))
	var sid := m.structures.plus_proche(p, 1.0, "elevage")
	ok(sid > 0, "élevage posé")
	ok(not m.structures.placement_valide("elevage", Transform3D(Basis(), p + Vector3(9, 0, 0))), "pas deux l'un sur l'autre")
	var pere := animal("tigre", p + Vector3(-3, 0.4, 2), {"sexe": "m"})
	var mere := animal("tigre", p + Vector3(0, 0.4, -13), {"sexe": "f"})
	for a in [pere, mere]:
		m.actions.ordonner(a.eid, "elevage")
	ok(pere.poste.distance_to(p) < 0.1, "le centre de l'élevage est leur place")
	var dedans := func(a: Animal) -> bool:
		return absf(a.global_position.x - p.x) < 6.0 and absf(a.global_position.z - p.z) < 6.0
	ok(await jusqua(func(): return dedans.call(mere), 27.0), "venue de derrière, elle entre dans la clôture")
	Inventaire.ajouter(m.structures.pieces[sid]["contenu"], "viande_crue", 40)
	heures(2.0)
	ok(mere.gestation > 0.0, "la tigresse attend un petit : %s" % ", ".join(m.elevage.naissances([pere, mere])))
	aller(p + Vector3(0, 0, 1.7))
	j().lacet = 0.0
	mere.global_position = p + Vector3(0.9, 0.3, 1.0)      # elle se met dans le chemin
	await attendre(0.3)
	var c := m.actions.trouver_cible(j())
	m.actions.interagir(c.get("genre", ""), c.get("id", 0))
	var textes := m.interface.panneau.find_children("*", "Label", true, false).map(func(l): return l.text)
	ok(m.interface.panneau.visible and m.interface.panneau._type == "elevage" and textes.any(func(x): return x.contains("naissance dans")), "son panneau : %s" % c.get("texte", "rien"))
	m.interface.panneau.fermer()
	heures(25.0)
	var petits := m.entites.de_genre("animal").filter(func(x): return x.maitre == j().ident and not x.adulte())
	ok(not petits.is_empty() and petits.all(func(x): return x.type == "tigre"), "%d petit(s) tigre(s)" % petits.size())
	if petits.is_empty():
		return
	var b: Animal = petits[0]
	var tailles := []
	var dit := ""
	for k in 4:
		b._grandir()
		dit = b._etiquette.text if k == 1 else dit
		tailles.append(snappedf(b.modele.scale.x / b._echelle.x, 0.01))
		heures(12.0)
	ok(tailles[0] < 0.6 and tailles[1] > tailles[0] and tailles[2] > tailles[1] and tailles[3] > tailles[2] and dit.contains("petit"), "il grandit peu à peu : %s, « %s »" % [tailles, dit])
	await attendre(6.0)
	ok(m.entites.de_genre("animal").filter(func(x): return x.maitre == j().ident).all(dedans), "tous restent dans la clôture")
	for a in m.entites.de_genre("animal"):
		m.entites.retirer(a.eid)
	m.structures.detruire(sid)


func _elevage_sauvegarde() -> void:
	print("Élevage : sauvegarde")
	sans_zombies()
	var resume := func() -> Array:
		var r := m.entites.de_genre("animal").filter(func(x): return x.maitre == j().ident).map(func(x): return [x.nom, x.type, x.sexe, x.race, x.ordre, snappedf(x.naissance, 0.01), snappedf(x.gestation, 0.01), snappedf(x.repu, 0.01), x.niveau])
		r.sort()
		return r
	var b := animal("chien", base + Vector3(5, 0, 5))
	b.blesser(9999.0, null)
	var avant: Array = resume.call()
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	ok(resume.call() == avant, "tout le troupeau est retrouvé (%d)" % avant.size())
	var c := m.entites.de_genre("animal").filter(func(x): return x.type == "chien" and x.maitre == j().ident)
	ok(c.size() == 1 and c[0].soin == "inconscient" and c[0].mort, "le chien inconscient l'est toujours")
	# Partie d'avant les soins : un animal n'a que ses anciens champs
	var v := m.entites.creer("animal", {"type": "loup", "nom": "Loup", "niveau": 3, "xp": 1.0, "maitre": j().ident, "ordre": "travailler", "poste": base, "pv": 50.0, "pos": base}, base + Vector3(0, 0.3, 6)) as Animal
	ok(v.adulte() and v.soin == "" and v.pv == 50.0 and v.sexe in ["m", "f"], "un animal d'une ancienne partie se charge")


# ============================================================ Compagnon, collier et ordres

var rex: Animal
func _appuyer(a: String, duree: float) -> void:
	Input.action_press(a)
	await attendre(duree)
	Input.action_release(a)
	await attendre(0.15)


func regarder(e: Entite) -> void:
	var v := e.global_position - j().global_position
	j().lacet = atan2(-v.x, -v.z)
	j().tangage = -0.25
	await attendre(0.3)


func _collier() -> void:
	print("Collier : E, puis quatre secondes")
	vider_sac()
	donner("collier", 3)
	en_main("collier")
	aller(base)
	await attendre(0.4)
	var cerf := m.entites.creer("animal", {"type": "cerf"}, base + Vector3(3, 0.3, 0)) as Animal
	await attendre(1.5)
	ok(cerf.global_position.distance_to(j().global_position) < 5.0, "collier en main, le cerf ne fuit pas")
	await regarder(cerf)
	ok(m.actions.trouver_cible(j()).get("genre", "") == "dresser", "on propose : %s" % m.actions.trouver_cible(j()).get("texte", "rien"))
	await _appuyer("interagir", 0.1)
	await attendre(2.0)
	ok(cerf.sauvage() and m.interface._jauge.visible, "à mi-chemin, la jauge avance (%.2f)" % m.interface._jauge.value)
	ok(await jusqua(func(): return not cerf.sauvage(), 3.0), "un seul appui et quatre secondes : apprivoisé")
	ok(not m.interface._jauge.visible and Inventaire.compter(j().fiche["inv"], "collier") == 2, "un collier utilisé, la jauge disparaît")
	ok(not cerf.compagnon and cerf.ordre == "base" and rex.compagnon, "%s m'accompagne déjà : le cerf va à la base" % rex.nom)
	var loup2 := m.entites.creer("animal", {"type": "loup"}, base + Vector3(-3, 0.3, 0)) as Animal
	m.actions.dresser(loup2.eid)
	await attendre(1.0)
	aller(base + Vector3(30, 0, 0))
	await attendre(0.5)
	ok(loup2.sauvage() and loup2._canal <= 0.0 and not m.interface._jauge.visible, "si on s'éloigne, c'est interrompu")
	m.entites.retirer(loup2.eid)
	m.entites.retirer(cerf.eid)
	# Une bête déjà lancée se calme dès qu'on sort le collier
	aller(base)
	m.actions.choisir(7)
	var tigre := m.entites.creer("animal", {"type": "tigre"}, base + Vector3(6, 0.3, 0)) as Animal
	ok(await jusqua(func(): return tigre._cible == j(), 3.0), "un tigre me prend en chasse")
	en_main("collier")
	await attendre(0.2)
	var vie := j().pv
	tigre.global_position = base + Vector3(1.6, 0.3, 0)
	tigre.blesser(1.0, j())
	await attendre(2.0)
	ok(tigre._cible == null and j().pv >= vie, "collier en main, il n'attaque plus, même frappé")
	m.actions.dresser(tigre.eid)
	ok(await jusqua(func(): return not tigre.sauvage(), 5.0) and j().pv >= vie, "apprivoisé sans une égratignure")
	m.entites.retirer(tigre.eid)


## Chaque espèce a son modèle, ses animations et sa région.
func _especes() -> void:
	print("Espèces")
	var manques := []
	for t: String in DB.ANIMAUX:
		for r in DB.ANIMAUX[t].get("modeles", [""]).size():
			var a := m.entites.creer("animal", {"type": t, "race": r}, base + Vector3(20, 0.3, 0)) as Animal
			for c: String in a.clips:
				if a.anim == null or not a.anim.has_animation(a.clips[c]):
					manques.append("%s %s" % [t, c])
			if not Animal.FOULEES.has(t):
				manques.append(t + " foulées")
			a.mort = true
			if a._milieu() == Vector3.ZERO:
				manques.append(t + " os")
			m.entites.retirer(a.eid)
	ok(manques.is_empty(), "%d espèces complètes %s" % [DB.ANIMAUX.size(), manques])
	var vues := {}
	for milieu: String in m.FAUNE:
		for t: String in m.FAUNE[milieu]:
			vues[t] = true
	ok(DB.ANIMAUX.keys().all(func(t): return vues.has(t)) and vues.keys().all(func(t): return DB.ANIMAUX.has(t)), "toutes vivent quelque part sur la grande carte")


func _compagnon() -> void:
	print("Un seul compagnon")
	sans_zombies()
	sans_fauves()
	base = plat()
	aller(base)
	await attendre(0.3)
	rex = animal("chien", base + Vector3(2, 0, 0), {"nom": "Rex"})
	var autre := animal("loup", base + Vector3(-2, 0, 0), {"nom": "Croc"})
	m.actions.ordonner(rex.eid, "suivre")
	ok(rex.compagnon and m.entites.compagnon(j().ident) == rex, "Rex m'accompagne")
	m.actions.ordonner(autre.eid, "suivre")
	ok(autre.compagnon and not rex.compagnon and rex.ordre == "base", "Croc prend sa place, Rex part à la base")
	m.actions.ordonner(rex.eid, "suivre")
	ok(rex.compagnon and not autre.compagnon, "et l'inverse")
	await attendre(0.4)
	ok(m.interface.cadre.visible and m.interface.cadre._nom.text.begins_with("Rex"), "sa vie s'affiche au-dessus de la mienne")
	# Défense
	vider_sac()
	m.actions.choisir(0)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, base + Vector3(14, 0.3, 0)) as Zombie
	rex.global_position = base + Vector3(-3, 0.3, 0)
	z._cible = j()
	ok(await jusqua(func(): return rex._cible == z, 3), "un zombie me vise : il s'en charge avant qu'il me touche")
	sans_zombies()
	m.actions.changer_attitude(rex.eid, "passif")
	z = m.entites.creer("zombie", {"type": "rodeur"}, rex.global_position + Vector3(6, 0.3, 0)) as Zombie
	await attendre(0.8)
	ok(rex._cible == null, "passif, il ne bouge pas")
	m.actions.attaquer_proche()
	ok(rex._cible == z, "sauf si je lui dis d'attaquer")
	sans_zombies()
	m.actions.changer_attitude(rex.eid, "defendre")
	rex.aider(j())
	ok(not is_instance_valid(rex._cible) or rex._cible != j(), "il ne mord jamais son maître")
	m.entites.retirer(autre.eid)
	# Il rejoint son maître même de très loin
	aller(base + Vector3(150, 0, 0))
	ok(await jusqua(func(): return rex.global_position.distance_to(j().global_position) < 8.0, 5), "il me rejoint même parti très loin")


## Un joueur qui ne s'arrête jamais prend quand même des coups.
func _en_courant() -> void:
	print("Zombies : frapper en avançant")
	sans_zombies()
	var p := plat()
	for cas: Array in [["coureur", 5.0], ["rodeur", 2.6]]:
		aller(p)
		await attendre(0.3)
		var z := m.entites.creer("zombie", {"type": cas[0]}, p + Vector3(0, 0.3, 1.7)) as Zombie
		z._cible = j()
		var t := 0.0
		var coups := 0
		while t < 5.0:                      # il court droit devant, le zombie aux trousses
			await get_tree().physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			coups += int(j().fiche["pv"] < 99.0)
			j().fiche["pv"] = 100.0
			var q := j().global_position + Vector3(0, 0, -cas[1] / Engine.physics_ticks_per_second)
			j().global_position = Vector3(q.x, maxf(m.gen.hauteur(q.x, q.z) + 0.05, q.y), q.z)
		ok(coups >= 3, "%s : %d coups reçus en 5 s en fuyant à %.1f m/s" % [cas[0], coups, cas[1]])
		sans_zombies()


## Il ne reste ni sur le seuil d'une porte, ni devant.
func _passage() -> void:
	print("Laisser la porte libre")
	sans_fauves()
	aller(base)
	await attendre(0.3)
	var sid: int = m.structures.poser("mur_porte", Transform3D(Basis(), base), j().ident)
	await attendre(0.2)
	var portes: Array = m.paysage.portes_pres(base, 8.0)
	ok(portes.size() == 1, "la porte est connue")
	for cas: Array in [["suivre", 0.2], ["suivre", 1.3], ["suivre", -1.3], ["rester", 0.9]]:
		aller(base + Vector3(0, 0.2, 2.6 * signf(cas[1])))
		rex._range = false
		rex._ecart = Vector3.INF
		rex.global_position = base + Vector3(0, 0.3, cas[1])
		rex.ordre = cas[0]
		rex.poste = rex.global_position
		await attendre(5.0)
		var la := rex.global_position
		ok(not rex._gene(portes, la), "%s : de %.1f m du seuil, il se range à %s" % [cas[0], cas[1], la - base])
		await attendre(1.5)
		ok(rex.global_position.distance_to(la) < 0.3, "et n'en bouge plus")
	rex.ordre = "suivre"
	aller(base + Vector3(20, 0.2, 0))
	ok(await jusqua(func(): return rex.global_position.distance_to(j().global_position) < 4.0, 12), "il repart avec moi")
	m.structures._retirer(sid)


## Enfermé entre quatre murs, il finit par les traverser.
func _emmure() -> void:
	print("Coincé derrière un mur")
	sans_zombies()
	aller(base + Vector3(0, 0.2, 9))
	var sids := []
	for a in 4:
		var b := Basis(Vector3.UP, a * PI / 2)
		sids.append(m.structures.poser("mur", Transform3D(b, base + b * Vector3(0, 0, 1.5)), j().ident))
	rex.ordre = "suivre"
	rex._cible = null
	rex.global_position = base + Vector3(0, 0.3, 0)
	ok(await jusqua(func(): return rex.global_position.distance_to(j().global_position) < 4.0, 6), "il me rejoint à travers les murs (%.1f m)" % rex.global_position.distance_to(j().global_position))
	ok(await jusqua(func(): return rex.is_on_floor() and rex._fantome == Vector3.INF, 2), "et reprend pied")
	for sid: int in sids:
		m.structures._retirer(sid)


## Frappé, il rend les coups, même passif, affaibli ou loin de moi.
func _se_defend() -> void:
	print("Il se défend lui-même")
	aller(base + Vector3(0, 0.2, 25))
	rex.ordre = "rester"
	for cas: Array in [["defendre", 1.0], ["passif", 1.0], ["defendre", 0.2]]:
		sans_zombies()
		rex.global_position = base + Vector3(0, 0.3, 0)
		rex.poste = rex.global_position
		rex._cible = null
		rex._riposte = 0.0
		rex.attitude = cas[0]
		rex.pv = rex.pv_max * cas[1]
		var z := m.entites.creer("zombie", {"type": "rodeur"}, base + Vector3(1.6, 0.3, 0)) as Zombie
		z._cible = rex
		rex.blesser(1.0, z)
		ok(await jusqua(func(): return z.mort or z.pv < z.pv_max, 4), "%s, à %d %% de sa vie : il mord celui qui l'attaque" % [cas[0], cas[1] * 100])
	sans_zombies()
	rex.attitude = "defendre"
	rex.pv = rex.pv_max
	rex.ordre = "suivre"


func _conge() -> void:
	print("Fin d'un dialogue")
	m.interface.dialogue("Essai", ["Bonjour."])
	ok(m.interface._dialogue.visible and not m.interface.vient_de_parler(), "on discute")
	m.interface._dialogue_suivant()
	ok(not m.interface._dialogue.visible and m.interface.vient_de_parler(), "la touche ne relance pas la discussion")
	await attendre(1.1)
	ok(not m.interface.vient_de_parler(), "un instant plus tard, on peut reparler")


func _a_la_base() -> void:
	print("Les autres à la base")
	sans_fauves()
	aller(base)
	await attendre(0.3)
	var b := animal("biche", base + Vector3(2, 0, 0))
	for sid: int in m.structures.pieces.keys():
		m.structures.detruire(sid)
	m.actions.ordonner(b.eid, "base")
	ok(b.ordre == "base" and b.poste.distance_to(b.global_position) < 1.0, "sans base, elle attend sur place")
	var camp := base + Vector3(0, 0, 200)
	camp.y = m.gen.hauteur(camp.x, camp.z)
	m.structures.poser("coffre", Transform3D(Basis(), camp))
	m.elevage.battement()
	ok(b.poste.distance_to(camp) < 13.0, "un coffre posé : sa base est là-bas")
	ok(b.global_position.distance_to(camp) > 100.0, "elle ne disparaît pas sous mes yeux")
	aller(base + Vector3(120, 0, 0))
	await attendre(0.2)
	m.elevage.battement()
	ok(b.global_position.distance_to(camp) < 16.0, "hors de vue, elle y arrive")
	aller(base)
	await attendre(0.2)
	m.elevage.fixer_base()
	ok(b.poste.distance_to(base) < 2.0, "« ma base est ici » la fait venir")
	j().fiche.erase("base")
	m.entites.retirer(b.eid)


func _panneau() -> void:
	print("Panneau d'ordres")
	vider_sac()
	donner("bandage", 2)
	m.actions.choisir(7)
	rex.global_position = j().global_position + Vector3(2, 0.3, 0)
	rex.pv = rex.pv_max * 0.4
	await regarder(rex)
	var p := m.interface.ordres
	await _appuyer("interagir", 0.1)
	ok(p.visible and p.qui == rex and not m.jeu_actif(), "un appui sur E : le panneau de Rex s'ouvre")
	var boutons := p.find_children("*", "Button", true, false).map(func(b): return b.text)
	ok(boutons.has("Me suivre") and boutons.any(func(t): return t.begins_with("Soigner")), "ordres et soins : %s" % ", ".join(boutons))
	for b: Button in p.find_children("*", "Button", true, false):
		if b.text.begins_with("Soigner"):
			b.pressed.emit()
			break
	ok(rex.pv > rex.pv_max * 0.85, "le bouton le soigne")
	p.fermer()
	await attendre(0.1)
	await _appuyer("ordre", 0.1)
	ok(not p.visible and rex.ordre == "rester" and rex.compagnon, "appui bref : il attend, toujours mon compagnon")
	await _appuyer("ordre", 0.1)
	ok(rex.ordre == "suivre", "encore : il suit")
	# De loin, il suffit de le viser
	rex.ordre = "rester"
	rex.poste = base + Vector3(0, 0.3, 8)
	rex.global_position = rex.poste
	await regarder(rex)
	await _appuyer("interagir", 0.1)
	ok(p.visible and p.qui == rex, "à huit mètres, en le visant (%d, %.1f m, vu %s)" % [j()._subalterne_vise(), rex.global_position.distance_to(j().global_position), j().voit(rex)])
	p.fermer()
	rex.ordre = "suivre"
	var bl := creer_blob(j().global_position + Vector3(-2, 0, 0), {"maitre": j().ident, "ordre": "rester"})
	await regarder(bl)
	await _appuyer("interagir", 0.1)
	ok(p.qui == bl, "sur un blob, le panneau du blob")
	p.fermer()
	m.entites.retirer(bl.eid)
	var s := m.recrues.apparaitre(j().global_position + Vector3(0, 0.2, 2.5), "")
	s.maitre = j().ident
	await regarder(s)
	await _appuyer("interagir", 0.1)
	ok(p.qui == s, "sur une recrue, le sien")
	m.recrues.ordonner(s.eid, "rester")
	ok(s.ordre == "rester", "elle attend")
	m.recrues.ordonner(s.eid, "ville")
	ok(m.entites.liste.has(s.eid), "sans ville, elle reste là")
	for k in 2:
		for b: Button in p.find_children("*", "Button", true, false):
			if b.text.begins_with("Va-t'en") or b.text.begins_with("Sûr"):
				b.pressed.emit()
				break
	ok(s.maitre == "" and s.ordre == "partir" and not p.visible, "congédiée après confirmation")
	var ici := s.global_position
	ok(await jusqua(func(): return s.global_position.distance_to(ici) > 6.0, 8.0), "elle s'éloigne")
	aller(base + Vector3(150, 0, 0))
	ok(await jusqua(func(): return not is_instance_valid(s) or not m.entites.liste.has(s.eid), 3.0), "hors de vue, elle est partie pour de bon")
	aller(base)
	await attendre(0.2)
	# Un habitant de ma ville
	m.ville.societe.proprietaire = j().ident
	aller(m.ville.plan.centre + Vector3(0, 0, 3))
	ok(await jusqua(func(): return not m.ville._corps.is_empty(), 20), "la ville est habitée")
	var c: Citoyen = m.ville._corps.values()[0]
	c.metier = "ouvrier" if c.metier == "maire" else c.metier
	c.global_position = j().global_position + Vector3(1.5, 0, 0)
	m.actions.interagir("citoyen", c.eid)
	ok(p.visible and p.qui == c, "un habitant de ma ville : %s" % ", ".join(p.find_children("*", "Button", true, false).map(func(b): return b.text)))
	p.fermer()
	m.ville.societe.proprietaire = ""
	m.actions.aborder_habitant(c.eid)
	ok(not p.visible, "ailleurs, il ne m'obéit pas")
	aller(base)
	await attendre(0.3)
	# La souris se libère pour cliquer le bouton du cadre
	Input.action_press("curseur")
	await attendre(0.2)
	ok(not m.jeu_actif(), "la souris est libre tant qu'on tient la touche")
	Input.action_release("curseur")
	await attendre(0.2)
	ok(m.jeu_actif(), "puis le jeu reprend")


func _au_centre(c: Control, bas := false) -> bool:
	var e := c.get_viewport_rect().size
	var r := c.get_global_rect()
	return absf(r.get_center().x - e.x / 2.0) < 2.0 and (bas or absf(r.get_center().y - e.y / 2.0) < 2.0) and r.position.y >= 0.0 and r.end.y <= e.y


func _centres() -> void:
	print("Fenêtres fixes et centrées")
	var p := m.interface.ordres
	var bl := creer_blob(j().global_position + Vector3(-2, 0, 0), {"maitre": j().ident, "ordre": "rester"})
	var s := m.recrues.apparaitre(j().global_position + Vector3(0, 0.2, 2.5), "")
	s.maitre = j().ident
	for e: Entite in [rex, bl, s]:
		p.ouvrir(e)
		await attendre(0.3)
		var r := p.get_global_rect()
		await attendre(0.7)
		ok(_au_centre(p) and p.get_global_rect() == r and p.modulate.a == 1.0, "ordres de %s : %s" % [e.nom, r])
	p.ouvrir(rex)
	await attendre(0.2)
	p._saisir()
	p._nom.text = "E Tab"
	await _appuyer("interagir", 0.1)
	ok(p.visible and p.en_saisie(), "les touches ne ferment pas pendant qu'on tape un nom")
	p._nom.text_submitted.emit("E Tab")
	await attendre(0.3)
	ok(rex.nom == "E Tab" and not p.en_saisie() and p._titre.text.begins_with("E Tab"), "renommé : %s" % rex.nom)
	m.elevage.renommer(rex.eid, "Rex")
	p.fermer()
	for t: Array in [["Bien."], ["Une phrase bien plus longue. ".repeat(14)]]:
		m.interface.dialogue("Quelqu'un", t, [] if t[0].length() < 9 else ["Oui", "Non"])
		await attendre(0.2)
		ok(_au_centre(m.interface._dialogue, true), "dialogue : %s" % m.interface._dialogue.get_global_rect())
	m.interface._dialogue.visible = false
	m.interface._reponses = []
	m.entites.retirer(bl.eid)
	m.entites.retirer(s.eid)


func _survivants() -> void:
	print("Onglet Survivants")
	var l := []
	for k in 2:
		var s := m.recrues.apparaitre(j().global_position + Vector3(k * 2 - 1, 0.2, 2.5), "")
		s.maitre = j().ident
		l.append(s)
	m.ville.societe.proprietaire = j().ident
	m.interface.ouvrir_menu("Survivants")
	var page := m.interface._page_survivants
	await attendre(0.8)
	var cliquer := func(texte: String) -> bool:
		for b: Button in page.find_children("*", "Button", true, false):
			if b.text == texte and not b.disabled:
				b.pressed.emit()
				return true
		return false
	var dit := page.find_children("*", "Label", true, false).map(func(x): return x.text)
	ok(l.all(func(s): return dit.has(s.nom)) and dit.has("Avec moi (2)"), "mes deux survivants y sont")
	ok(page.find_children("*", "OptionButton", true, false).size() == m.ville.societe.gens.size(), "et les %d habitants de ma ville, avec leur tâche" % m.ville.societe.gens.size())
	ok(cliquer.call("Tous : attendre ici") and l.all(func(s): return s.ordre == "rester"), "tous attendent")
	await attendre(0.4)
	cliquer.call("Me suivre")
	ok(l.filter(func(s): return s.ordre == "suivre").size() == 1, "un seul me suit")
	await attendre(0.4)
	cliquer.call("Va-t'en")
	await attendre(0.4)
	ok(l.all(func(s): return s.maitre != "") and cliquer.call("Sûr ? Clique encore"), "s'en aller demande un second clic")
	ok(l.filter(func(s): return s.maitre == "").size() == 1, "et il s'en va")
	var id: int = m.ville.societe.gens.keys()[0]
	var choix: OptionButton = page.find_children("*", "OptionButton", true, false)[0]
	choix.item_selected.emit(2)
	await attendre(0.3)
	ok(m.ville.societe.gens.values().any(func(g): return g.get("tache", "") == Societe.GOUTS[1]), "un habitant reçoit une tâche (%s)" % m.ville.societe.gens[id]["nom"])
	m.interface.fermer_menu()
	m.ville.societe.proprietaire = ""
	for s: Survivant in l:
		m.entites.retirer(s.eid)


func _aguerri() -> void:
	print("Il s'endurcit")
	var avant := [rex.niveau, rex.pv_max, rex.degats(), rex.allure()]
	var v := rex.victoires
	var z := m.entites.creer("zombie", {"type": "rodeur"}, rex.global_position + Vector3(2, 0.3, 0)) as Zombie
	z.blesser(9999.0, rex)
	ok(rex.victoires == v + 1 and rex.xp > 0.0, "une victoire de plus (expérience %.0f)" % rex.xp)
	rex.pv = 30.0
	rex.gagner_xp(400.0)
	ok(is_equal_approx(rex.pv, 30.0), "monter de niveau ne le soigne pas (%.1f)" % rex.pv)
	ok(rex.niveau > avant[0] + 2 and rex.pv_max > avant[1] and rex.degats() > avant[2] and rex.allure() > avant[3], "niveau %d : vie %d, morsure %d" % [rex.niveau, rex.pv_max, rex.degats()])
	var pv := rex.pv
	rex.blesser(20.0, null)
	ok(pv - rex.pv < 20.0, "sa peau s'est durcie (%.1f au lieu de 20)" % (pv - rex.pv))
	sans_zombies()


func _ordres_sauvegarde() -> void:
	print("Ordres : sauvegarde")
	m.actions.changer_attitude(rex.eid, "agressif")
	var avant := [rex.nom, rex.niveau, rex.victoires, snappedf(rex.xp, 0.01), rex.ordre, rex.attitude, rex.compagnon]
	# Une partie d'avant : deux autres suivaient aussi, sans rien savoir du compagnon
	animal("loup", base + Vector3(3, 0, 0), {"ordre": "suivre", "nom": "Vieux"})
	animal("cerf", base + Vector3(3, 0, 3), {"ordre": "suivre", "nom": "Ancien"})
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	rex = m.entites.compagnon(j().ident)
	ok(rex != null and [rex.nom, rex.niveau, rex.victoires, snappedf(rex.xp, 0.01), rex.ordre, rex.attitude, rex.compagnon] == avant, "mon compagnon est retrouvé tel quel : %s" % [avant])
	var autres := m.entites.de_genre("animal").filter(func(a): return a.nom in ["Vieux", "Ancien"])
	ok(autres.size() == 2 and autres.all(func(a): return a.ordre == "base" and not a.compagnon), "les autres suiveurs d'une ancienne partie vont à la base")


func creer_blob(p: Vector3, d := {}) -> Blob:
	var x := Blob.neuf()
	x.merge(d, true)
	return m.entites.creer("blob", x, p + Vector3.UP * 0.3) as Blob


func sans_blobs() -> void:
	for b in m.entites.de_genre("blob"):
		if not b.a_vendre():
			m.entites.retirer(b.eid)


func _blob_immortel() -> void:
	print("Blobs : immortels")
	ok(m.entites.blobs_de("").is_empty() and not DB.OBJETS.has("filet"), "aucun blob sauvage, plus de filet")
	sans_zombies()
	sans_blobs()
	vider_sac()
	donner("machette", 1)
	en_main("machette")
	aller(base + Vector3(0, 0, 9))
	await attendre(0.4)
	var b := creer_blob(j().global_position + Vector3(1.5, 0, 0), {"maitre": "personne", "ordre": "rester"})
	var p := b.global_position
	var vole := false
	for k in 8:
		aller(b.global_position + Vector3(-1.2, 0, 0))
		await attendre(0.1)
		var d := b.global_position - j().global_position
		m.actions.attaquer(d.normalized(), d.normalized())
		await attendre(0.55)
		vole = vole or b.etat in ["vole", "assomme"]
	ok(vole and b.global_position.distance_to(p) > 1.0, "un coup l'envoie valser (%.1f m)" % b.global_position.distance_to(p))
	ok(is_instance_valid(b) and not b.mort and m.entites.liste.has(b.eid), "huit coups de machette : toujours vivant")
	ok(await jusqua(func(): return b.etat != "assomme" and b.etat != "vole", 6), "il se relève")
	var z := m.entites.creer("zombie", {"type": "rodeur"}, b.global_position + Vector3(2, 0.3, 0)) as Zombie
	m.actions.teleporter(j(), j().global_position + Vector3(70, 3, 0))
	await attendre(1.5)
	ok(z._cible == null, "les zombies l'ignorent")
	sans_zombies()
	m.entites.retirer(b.eid)


var mien: Blob
func _blob_achat() -> void:
	print("Blobs : le premier s'achète en ville")
	ok(m.entites.de_genre("pnj").all(func(p): return not p.nom in ["Zora", "Basile"]) and m.commerce.blobs_a_vendre("village").is_empty(), "ni Zora, ni Basile, ni blobs en vente au départ")
	vider_sac()
	var vieux := {"inv": [{"id": "filet", "n": 1}, null, {"id": "bois", "n": 4}], "stock": {"filet": 3, "bois": 2}}
	Monde._sans_filets(vieux)
	ok(vieux == {"inv": [{"id": "corde", "n": 3}, null, {"id": "bois", "n": 4}], "stock": {"bois": 2}}, "les filets d'une ancienne partie redeviennent de la corde")
	await _chez_le_marchand_de_blobs()
	mien = m.commerce.blobs_a_vendre("hauteroche")[0]
	j().fiche["argent"] = 0
	m.commerce.acheter_blob(mien.eid)
	ok(mien.a_vendre(), "sans argent, il reste dans sa cage")
	j().fiche["argent"] = 1000
	m.commerce.acheter_blob(mien.eid)
	ok(mien.maitre == j().ident and j().fiche["argent"] < 1000, "blob acheté %d %s" % [1000 - j().fiche["argent"], DB.MONNAIE])
	m.actions.teleporter(j(), m.ville.repere_boutique() * Vector3(0.6, 0.2, 14.0))
	ok(await jusqua(func(): return mien.global_position.distance_to(j().global_position) < 7.0, 12), "il sort de sa cage et me suit")
	m.actions.teleporter(j(), base + Vector3(18, 0.2, 9))
	await attendre(0.3)
	mien.global_position = j().global_position + Vector3(1.5, 0.3, 0)


## Le joueur entre dans la boutique de blobs de Hauteroche, ouverte.
func _chez_le_marchand_de_blobs() -> Citoyen:
	m.actions.teleporter(j(), m.ville.plan.monde(Vector2(0, 9), 0.3))
	await attendre(1.5)
	m.ciel.heure = 10.0
	m.ville._placer_tous()
	await attendre(0.4)
	var c: Citoyen = m.ville._corps.values().filter(func(x): return m.ville.commerce_de(x) == "blobs")[0]
	m.actions.teleporter(j(), c.global_position + c.avant() * 1.6 + Vector3.UP * 0.2)
	await attendre(0.3)
	return c


func _blob_travail() -> void:
	print("Blobs : travail")
	var sid := m.structures.plus_proche(base + Vector3(2, 0, 4), 1.5, "coffre")
	var contenu: Array = m.structures.pieces[sid]["contenu"]
	aller(base + Vector3(0, 0, 8))
	await attendre(0.3)
	mien.global_position = j().global_position + Vector3(1, 0.3, 1)
	for cas: Array in [["bois", "bois"], ["mine", "pierre"], ["cueillette", ""]]:
		for i in contenu.size():
			contenu[i] = null
		m.actions.ordonner_blob(mien.eid, cas[0])
		# Il s'éloigne, le patron aussi : personne pour réveiller les siestes
		Engine.time_scale = 6.0
		var fait := await jusqua(func(): return not Inventaire.est_vide(contenu) and (cas[1] == "" or Inventaire.compter(contenu, cas[1]) > 0), 1500)
		Engine.time_scale = 1.0
		ok(fait, "métier %s : le coffre se remplit (%s)" % [cas[0], ", ".join(contenu.filter(func(c): return c != null).map(func(c): return "%d %s" % [c["n"], c["id"]]))])
	ok(mien.xp > 0.0 or mien.niveau > 1, "il apprend")
	# Entretien : ramasse un sac oublié et répare
	for i in contenu.size():
		contenu[i] = null
	Inventaire.ajouter(contenu, "bois", 10)
	var cases := Inventaire.vide(2)
	Inventaire.ajouter(cases, "tissu", 3)
	m.entites.creer_sac(base + Vector3(-4, 0, 6), cases, "Oublié")
	var etabli := m.structures.plus_proche(base + Vector3(-2, 0, 4), 1.0, "etabli")
	m.structures.blesser(etabli, 90.0)
	m.actions.ordonner_blob(mien.eid, "entretien")
	Engine.time_scale = 6.0
	var propre := await jusqua(func(): return Inventaire.compter(contenu, "tissu") == 3 and m.structures.pieces[etabli]["pv"] >= DB.CONSTRUCTIONS["etabli"]["pv"], 900)
	Engine.time_scale = 1.0
	ok(propre, "métier entretien : sac rangé, établi réparé avec du bois (reste %d)" % Inventaire.compter(contenu, "bois"))


func _blob_atelier() -> void:
	var sid := m.structures.plus_proche(base + Vector3(2, 0, 4), 1.5, "coffre")
	var contenu: Array = m.structures.pieces[sid]["contenu"]
	m.structures.poser("feu", Transform3D(Basis(), base + Vector3(0, 0, 6.5)))
	for i in contenu.size():
		contenu[i] = null
	Inventaire.ajouter(contenu, "viande_crue", 3)
	Inventaire.ajouter(contenu, "bois", 3)
	m.actions.ordonner_blob(mien.eid, "atelier")
	Engine.time_scale = 6.0
	var fait := await jusqua(func(): return Inventaire.compter(contenu, "viande_cuite") == 3 and Inventaire.compter(contenu, "planche") == 6, 900)
	Engine.time_scale = 1.0
	ok(fait, "métier atelier : viande cuite et planches sciées")


## Le coffre du blob, vidé.
func _coffre_vide() -> Array:
	var contenu: Array = m.structures.pieces[m.structures.plus_proche(base + Vector3(2, 0, 4), 1.5, "coffre")]["contenu"]
	contenu.fill(null)
	mien.contenu.fill(null)
	return contenu


## Le temps du jeu est arrêté pour les plantes : seul le blob travaille.
func _boulot(f: Callable, max_s := 900.0) -> bool:
	Engine.time_scale = 6.0
	var r := await jusqua(f, max_s)
	Engine.time_scale = 1.0
	return r


func _blob_jardin() -> void:
	print("Blobs : jardinier")
	sans_zombies()
	var contenu := _coffre_vide()
	var q := base + Vector3(-5, 0, -3)
	q.y = m.gen.hauteur(q.x, q.z)
	var carre := m.structures.poser("potager", Transform3D(Basis(), q))
	var cuve := m.structures.poser("recuperateur", Transform3D(Basis(), q + Vector3(3, 0, 0)))
	var c: Dictionary = m.structures.pieces[carre]["culture"]
	c["eau"] = 0.0
	m.structures.pieces[cuve]["eau"] = 30.0
	Inventaire.ajouter(contenu, "graines_mais", 1)
	Inventaire.ajouter(contenu, "gourde_vide", 1)
	Inventaire.ajouter(contenu, "baies", 5)
	m.actions.ordonner_blob(mien.eid, "jardin")
	ok(await _boulot(func(): return c["plante"] == "mais" and c["eau"] > 60.0), "il sème et arrose (%s, terre à %d %%)" % [c["plante"], c["eau"]])
	ok(await _boulot(func(): return Inventaire.compter(contenu, "eau_propre") == 1), "il remplit la gourde vide du coffre")
	c["pousse"] = 1.0
	ok(await _boulot(func(): return Inventaire.compter(contenu, "mais") >= 7), "il récolte et range (%d maïs)" % Inventaire.compter(contenu, "mais"))
	ok(await _boulot(func(): return c["plante"] == "mais" and c["pousse"] < 1.0), "il ressème la même plante")
	ok(Inventaire.compter(contenu, "baies") == 5, "il ne sème pas les baies de la réserve")


func _blob_elevage() -> void:
	print("Blobs : éleveur")
	sans_zombies()
	var contenu := _coffre_vide()
	var q := base + Vector3(6, 0, -4)
	q.y = m.gen.hauteur(q.x, q.z)
	var auge: Array = m.structures.pieces[m.structures.poser("mangeoire", Transform3D(Basis(), q))]["contenu"]
	var a := animal("biche", q + Vector3(2, 0, 0), {"ordre": "elevage"})
	a.pv = a.pv_max * 0.3
	Inventaire.ajouter(contenu, "legumes", 12)      # la biche mange deux rations dès le début
	Inventaire.ajouter(contenu, "bandage", 1)
	Inventaire.ajouter(auge, "lait", 2)
	m.actions.ordonner_blob(mien.eid, "elevage")
	ok(await _boulot(func(): return a.pv > a.pv_max * 0.7), "il soigne la biche avec un bandage du coffre")
	ok(await _boulot(func(): return Inventaire.compter(auge, "legumes") >= 5), "il garnit la mangeoire (%d légumes)" % Inventaire.compter(auge, "legumes"))
	ok(await _boulot(func(): return Inventaire.compter(contenu, "lait") == 2), "il range le lait resté dans la mangeoire")
	ok(Inventaire.compter(contenu, "legumes") >= 3, "il ne vide pas la réserve")
	m.entites.retirer(a.eid)


func _blob_tout() -> void:
	print("Blobs : tout faire")
	sans_zombies()
	var contenu := _coffre_vide()
	var c: Dictionary = m.structures.pieces[m.structures.plus_proche(base + Vector3(-5, 0, -3), 2.0, "potager")]["culture"]
	c["plante"] = "legumes"
	c["pousse"] = 1.0
	Inventaire.ajouter(contenu, "ble", 3)
	m.actions.ordonner_blob(mien.eid, "tout")
	ok(await _boulot(func(): return Inventaire.compter(contenu, "legumes") >= 6 and Inventaire.compter(contenu, "pain") >= 1), "il récolte le potager et cuit le pain")
	ok(await _boulot(func(): return ["bois", "pierre", "branche", "fibre"].any(func(o): return Inventaire.compter(contenu, o) > 0), 1500), "puis il va chercher des matériaux")
	ok(mien.ordre == "tout", "et garde son ordre")


func _marche() -> void:
	print("Marché")
	var c := m.commerce
	# Aucun aller-retour ne doit rapporter, même sur un étal presque vide
	var pire := -INF
	for o: String in DB.VALEURS:
		for s in [1, 2, 5, 30]:
			for n in [1, mini(s, 5)]:
				var cible: int = c.cible("village", o)
				pire = maxf(pire, Commerce.total(o, s - n, cible, 1.8, n, false) - Commerce.total(o, s, cible, 1.8, n, true))
	ok(pire <= 0.0, "acheter puis revendre ne rapporte jamais (au mieux %d)" % pire)
	for o: String in ["colis", "souvenir"]:
		ok(not DB.VALEURS.has(o), "un objet confié ne se vend pas : %s" % o)
	for o: String in DB.OBJETS:
		if not DB.VALEURS.has(o) and not o in ["colis", "souvenir", "eclats"] and DB.OBJETS[o]["type"] != "cle":
			ok(false, "objet sans valeur : %s" % o)
	var leonie: Pnj = m.entites.de_genre("pnj").filter(func(p): return p.donnees.get("genre", "") == "primeur")[0]
	vider_sac()
	var inv: Array = j().fiche["inv"]
	j().fiche["argent"] = 0
	donner("bois", 40)
	c.vendre("village", "bois", 10)
	ok(j().fiche["argent"] == 0, "impossible de vendre loin du marché")
	aller(leonie.global_position + Vector3(0, 0, 2.6))
	await attendre(0.3)
	c.ouvrir(j(), "village", "Ressources")
	ok(m.interface.commerce.visible and not m.jeu_actif(), "le marché du village ouvre")
	var p1 := Commerce.total("bois", c.stock("village", "bois"), c.cible("village", "bois"), c.besoin("village", "bois"), 1, false)
	c.vendre("village", "bois", 40)
	var gain: int = j().fiche["argent"]
	ok(gain > 0 and Inventaire.compter(inv, "bois") == 0, "40 bois vendus %d %s" % [gain, DB.MONNAIE])
	var p2 := Commerce.prix_unitaire("bois", c.stock("village", "bois"), 60, 1.0)
	ok(p2 < Commerce.prix_unitaire("bois", 60, 60, 1.0), "le prix du bois a baissé (%d au départ)" % p1)
	mien.changer_ordre("suivre", j().global_position)
	mien.global_position = j().global_position + Vector3(2, 0.3, 1)
	for i in mien.contenu.size():
		mien.contenu[i] = null
	Inventaire.ajouter(mien.contenu, "cuir", 4)
	c.vendre("village", "cuir", 4)
	ok(j().fiche["argent"] > gain and Inventaire.compter(mien.contenu, "cuir") == 0, "le baluchon du porteur se vend aussi")
	j().fiche["argent"] = 5
	c.acheter("village", "machette", 1)
	ok(Inventaire.compter(inv, "machette") == 0, "sans argent, pas de machette")
	j().fiche["argent"] = 2000
	c.acheter("village", "machette", 1)
	ok(Inventaire.compter(inv, "machette") == 1 and j().fiche["argent"] < 2000 and c.stock("village", "machette") == 0, "machette achetée, étal vide")
	c.acheter("village", "machette", 1)
	ok(Inventaire.compter(inv, "machette") == 1, "plus de stock, plus d'achat")
	m.interface.commerce.fermer()
	ok(m.jeu_actif(), "le marché se ferme")
	# Blobs
	var marchand: Citoyen = await _chez_le_marchand_de_blobs()
	m.actions.interagir("citoyen", marchand.eid)
	var en_vente := c.blobs_a_vendre("hauteroche")
	ok(en_vente.size() == Commerce.BLOBS_EN_VENTE - 1, "une cage vide depuis mon premier achat (%d blobs)" % en_vente.size())
	var b: Blob = en_vente[0]
	c.acheter_blob(b.eid)
	ok(b.maitre == j().ident and m.entites.blobs_de(j().ident).size() == 2, "blob acheté")
	mien.global_position = j().global_position + Vector3(2, 0.3, 1)
	var avant: int = j().fiche["argent"]
	c.vendre_blob(mien.eid, "hauteroche")
	ok(mien.a_vendre() and j().fiche["argent"] > avant, "blob vendu %d" % (j().fiche["argent"] - avant))
	mien = b
	m.interface.commerce.fermer()
	# Une journée passe : l'étal se regarnit
	m.ciel.jour += 1
	c.battement()
	ok(c.stock("village", "machette") == 1 and c.stock("village", "bois") < 100, "le lendemain, l'étal revient vers la normale")


func _blob_sauvegarde() -> void:
	print("Blobs : sauvegarde")
	Inventaire.ajouter(mien.contenu, "fleur", 2)
	var nom := mien.nom
	var argent: int = j().fiche["argent"]
	var bois := m.commerce.stock("village", "bois")
	var en_vente := m.commerce.blobs_a_vendre("hauteroche").size()
	# Une partie d'avant : les blobs de Zora y sont enregistrés
	var reste := m.entites.creer("blob", Blob.neuf().merged({"maitre": "#village"}, true), j().global_position + Vector3(2, 0.3, 0)) as Blob
	ok(reste.a_vendre(), "un blob de Zora, comme dans une ancienne partie")
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	var miens := m.entites.blobs_de(j().ident)
	ok(miens.size() == 1 and miens[0].nom == nom and Inventaire.compter(miens[0].contenu, "fleur") == 2, "mon blob et son baluchon sont retrouvés")
	ok(j().fiche["argent"] == argent and m.commerce.stock("village", "bois") == bois, "argent et étal retrouvés")
	ok(m.commerce.blobs_a_vendre("village").is_empty(), "les blobs de Zora ont disparu de la partie")
	ok(m.commerce.blobs_a_vendre("hauteroche").size() == en_vente, "enclos inchangé (%d)" % en_vente)
	ok(m.entites.blobs_de("").is_empty(), "toujours aucun blob sauvage")


func _tir() -> void:
	print("Tir")
	sans_zombies()
	var p := plat()
	aller(p)
	j().fiche["pv"] = 100.0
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
	m.combat.recharger()
	await attendre(3.2)
	ok(Combat.dans_chargeur(j().fiche, "fusil") == 5 and Inventaire.compter(j().fiche["inv"], "cartouche") == 0, "le fusil se recharge")
	var pv := z.pv
	but = z.global_position + Vector3.UP * 1.4 - (j().global_position + Vector3.UP * 1.42)
	m.actions.attaquer(but.normalized(), but.normalized())
	await attendre(0.2)
	ok(z.pv < pv - 20.0, "le fusil fait %d dégâts" % (pv - z.pv))
	sans_zombies()


## L'établi range tout par onglets, et chaque recette y a sa place.
func _etabli() -> void:
	print("Établi")
	for o: String in DB.RECETTES:
		if not DB.RECETTES[o]["cat"] in DB.CATEGORIES_CRAFT:
			ok(false, "%s a un onglet" % o)
	sans_zombies()
	vider_sac()
	var p := plat()
	aller(p)
	var sid := m.structures.poser("etabli", Transform3D(Basis(), p + Vector3(0, 0, 1.8)))
	donner("ferraille", 10)
	await attendre(1.2)
	var panneau := m.interface.panneau
	panneau.montrer(sid)
	ok(panneau._onglets.size() == DB.CATEGORIES_CRAFT.size(), "un onglet par catégorie")
	panneau._choisir_onglet("Munitions")
	ok(panneau._ordre.all(func(o): return DB.RECETTES[o]["cat"] == "Munitions") and "cartouche" in panneau._ordre, "l'onglet Munitions ne montre que les munitions")
	panneau._choisir_onglet("Corps à corps")
	ok(panneau._ordre[0] == "tuyau", "ce qu'on peut fabriquer passe devant")
	panneau._faisables.button_pressed = true
	panneau._choisir_onglet("Corps à corps")
	ok(panneau._corps.get_child_count() == 1, "on peut ne garder que le faisable")
	panneau._faisables.button_pressed = false
	panneau.fermer()
	m.structures.detruire(sid)
	vider_sac()


func _piege(type: String, p: Vector3) -> int:
	return m.structures.poser(type, Transform3D(Basis(), p))


func _proie(p: Vector3, type := "brute") -> Zombie:
	await attendre(0.3)            # la place est libre : ni joueur ni zombie d'avant
	var z := m.entites.creer("zombie", {"type": type}, p + Vector3.UP * 0.2) as Zombie
	z._penser = 1000.0             # il ne poursuit personne
	return z


func _pieges() -> void:
	print("Pièges")
	sans_zombies()
	var p := plat()
	aller(p + Vector3(12, 0, 0))
	j().fiche["pv"] = 100.0
	# Mâchoires
	var sid := _piege("machoires", p)
	aller(p)
	await attendre(0.5)
	ok(not Pieges.a_retendre(m.structures.pieces[sid]) and j().fiche["pv"] >= 99.0, "un joueur marche sur le piège sans risque")
	aller(p + Vector3(12, 0, 0))
	var z := await _proie(p)
	ok(await jusqua(func(): return Pieges.a_retendre(m.structures.pieces[sid]), 2), "les mâchoires se referment sur un zombie")
	ok(z.pv <= z.pv_max - 40.0 and z.sonne > 4.0, "il est blessé et retenu")
	m.entites.retirer(z.eid)
	var u := m.actions._usage_piece(sid)
	ok(u["genre"] == "retendre", "on propose de le retendre")
	aller(p + Vector3(1.5, 0, 0))
	m.actions.interagir("retendre", sid)
	ok(not Pieges.a_retendre(m.structures.pieces[sid]), "le piège est retendu")
	m.structures.detruire(sid)
	aller(p + Vector3(12, 0, 0))
	# Tronc balancier
	sid = _piege("balancier", p)
	z = await _proie(p)
	ok(await jusqua(func(): return z.pv < z.pv_max - 80.0, 3), "le tronc frappe")
	ok(await jusqua(func(): return z.global_position.z < p.z - 0.8, 2), "et projette le zombie")
	m.entites.retirer(z.eid)
	m.structures.detruire(sid)
	# Barbelés et pointes
	sid = _piege("barbeles", p)
	z = await _proie(p)
	await attendre(0.4)
	ok(z.entrave > 0.0 and z.pv < z.pv_max, "les barbelés ralentissent et écorchent")
	m.entites.retirer(z.eid)
	m.structures.detruire(sid)
	sid = _piege("pointes", p)
	z = await _proie(p)
	ok(await jusqua(func(): return z.pv < z.pv_max - 25.0, 4), "les pointes blessent tant qu'on est dessus")
	ok(m.structures.pieces[sid]["pv"] < DB.CONSTRUCTIONS["pointes"]["pv"], "et s'usent")
	m.entites.retirer(z.eid)
	m.structures.detruire(sid)
	# Alarme
	sid = _piege("alarme", p)
	z = await _proie(p)
	ok(await jusqua(func(): return m.pieges._repos.get(sid, 0.0) > 5.0, 2), "l'alarme sonne")
	ok(z.pv == z.pv_max, "sans blesser")
	m.entites.retirer(z.eid)
	m.structures.detruire(sid)
	# Mine et baril
	for type: String in ["mine_sol", "fougasse"]:
		sid = _piege(type, p)
		await attendre(0.5)
		ok(m.structures.pieces.has(sid), "%s attend" % type)
		z = await _proie(p + Vector3(1.0, 0, 0))
		ok(await jusqua(func(): return not m.structures.pieces.has(sid) and (z.mort or z.pv < z.pv_max), 4), "%s se déclenche et blesse" % type)
		m.entites.retirer(z.eid)
	# Les zombies passent dessus au lieu de le casser
	sid = _piege("pointes", p)
	ok(m.structures.plus_proche(p, 5.0) != sid, "une horde ne s'arrête pas sur un tapis de pointes")
	m.structures.detruire(sid)
	sans_zombies()


func _pieges_sauvegarde() -> void:
	print("Pièges et sauvegarde")
	var p := plat()
	var sid := _piege("machoires", p)
	m.pieges._bouger(sid, true, false)
	var copie: Array = str_to_var(var_to_str(m.structures.exporter(true)))
	m.structures.detruire(sid)
	m.structures.importer(copie.filter(func(e): return e["sid"] == sid))
	ok(m.structures.pieces.has(sid) and Pieges.a_retendre(m.structures.pieces[sid]), "un piège déclenché le reste après sauvegarde")
	m.structures.detruire(sid)
	await attendre(0.1)


func _viser(e: Node3D, haut := 1.0) -> Vector3:
	return (e.global_position + Vector3.UP * haut - j().global_position - Vector3.UP * 1.42).normalized()


## Chaque arme s'équipe, se recharge et blesse.
func _armes_toutes() -> void:
	print("Toutes les armes")
	var p := plat()
	var ratees := []
	for id: String in DB.OBJETS:
		var o: Dictionary = DB.OBJETS[id]
		if not o["type"] in ["arme", "tir", "jet"] or (o.get("degats", 0) == 0 and o["type"] == "arme"):
			continue
		if o.has("fumee") or o.has("leurre") or o.has("piege"):
			continue
		sans_zombies()
		aller(p)
		vider_sac()
		donner(id, 1)
		if o.has("munition"):
			donner(o["munition"], 3)
		en_main(id)
		j().fiche["charge"] = {id: o["chargeur"]} if o.has("chargeur") else {}
		await attendre(0.1)
		var loin := 1.6 if o["type"] == "arme" else (10.0 if o.has("explosion") or o.has("munition") and DB.OBJETS[o["munition"]].has("explosion") else 5.0)
		var z := m.entites.creer("zombie", {"type": "brute"}, p + Vector3(loin, 0.2, 0)) as Zombie
		z.sonne = 60.0
		await attendre(0.1)
		m.actions._recharge.clear()
		var d := _viser(z)
		m.actions.attaquer(d, d)
		if not await jusqua(func(): return not is_instance_valid(z) or z.pv < z.pv_max, 5):
			ratees.append(id)
		await attendre(0.05)
		j().fiche["pv"] = 100.0
	ok(ratees.is_empty(), "toutes les armes blessent %s" % [ratees])
	sans_zombies()


func _chargeur() -> void:
	print("Chargeur et flèches")
	aller(plat())
	vider_sac()
	donner("pistolet", 1)
	donner("balle_pistolet", 20)
	en_main("pistolet")
	j().fiche["charge"] = {}
	m.actions.attaquer(Vector3.RIGHT, Vector3.RIGHT)
	await attendre(0.3)
	ok(Inventaire.compter(j().fiche["inv"], "balle_pistolet") == 20, "vide, il ne tire pas")
	m.combat.recharger()
	await attendre(1.7)
	ok(Combat.dans_chargeur(j().fiche, "pistolet") == 12 and Inventaire.compter(j().fiche["inv"], "balle_pistolet") == 8, "douze balles dans le chargeur")
	m.actions.attaquer(Vector3.RIGHT, Vector3.RIGHT)
	ok(Combat.dans_chargeur(j().fiche, "pistolet") == 11, "une balle de moins")
	donner("arc", 1)
	donner("fleche", 5)
	donner("fleche_feu", 5)
	en_main("arc")
	ok(Combat.munition(j().fiche, "arc") == "fleche", "flèches normales d'abord")
	m.combat.recharger()
	ok(Combat.munition(j().fiche, "arc") == "fleche_feu", "R change de flèches")
	donner("couteau_lancer", 1)
	en_main("couteau_lancer")
	await attendre(1.0)
	m.actions.attaquer(Vector3(1, -0.3, 0).normalized(), Vector3.RIGHT)
	await attendre(1.5)
	var q = m.combat.projectiles.values().filter(func(x): return x.objet == "couteau_lancer")
	ok(q.size() == 1 and q[0].dort, "le couteau se plante")
	if q.size() == 1:
		q[0].reprend = true
		aller(q[0].global_position)
		ok(await jusqua(func(): return Inventaire.compter(j().fiche["inv"], "couteau_lancer") == 1, 3), "on le reprend en passant")


func _explosifs() -> void:
	print("Explosifs")
	var p := plat()
	aller(p + Vector3(-14, 0, 0))
	await attendre(0.3)
	sans_zombies()
	var zs := []
	for k in 3:
		var z := m.entites.creer("zombie", {"type": "brute"}, p + Vector3(k - 1, 0.3, 1)) as Zombie
		z.sonne = 60.0
		zs.append(z)
	await attendre(0.3)
	m.combat.exploser(p + Vector3.UP * 0.2, 6.5, 170.0, j())
	ok(zs.all(func(z): return z.pv < z.pv_max), "l'explosion touche tout le groupe")
	sans_zombies()
	m.combat._projectile(9001, "mine", "mine", p + Vector3(4, 0.5, 0), Vector3.ZERO, 14.0, j().eid, 0.0, false)
	await attendre(2.8)
	ok(m.combat.projectiles.has(9001) and m.combat.projectiles[9001].dort, "la mine attend")
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p + Vector3(4.3, 0.3, 0)) as Zombie
	ok(await jusqua(func(): return not is_instance_valid(z) or z.mort, 2), "la mine saute sous un zombie")
	ok(not m.combat.projectiles.has(9001), "la mine a disparu")


func _maux() -> void:
	print("Feu, saignement, étourdissement")
	sans_zombies()
	var p := plat()
	aller(p)
	await attendre(0.3)
	var z := m.entites.creer("zombie", {"type": "brute"}, p + Vector3(5, 0.3, 0)) as Zombie
	m.combat.infliger(z, {"feu": 2.0, "saigne": 2.0, "sonne": 2.0}, j())
	var avant := z.pv
	var ou := z.global_position
	await attendre(1.4)
	ok(z.pv < avant - 10.0, "il brûle et il saigne (%d)" % (avant - z.pv))
	var bouge := Vector2(z.global_position.x - ou.x, z.global_position.z - ou.z).length()
	ok(bouge < 0.5, "sonné, il reste sur place (%.1f m)" % bouge)
	await attendre(2.0)
	avant = z.pv
	await attendre(1.0)
	ok(z.pv == avant or z.etat != "repos", "le feu s'éteint")
	m.combat._zones.append({"genre": "fumee", "pos": j().global_position, "rayon": 6.0, "reste": 5.0, "source": 0})
	ok(j().visibilite() < 0.2, "invisible dans la fumée")
	sans_zombies()


func _armes_sauvegarde() -> void:
	print("Armes et sauvegarde")
	for n: int in m.combat.projectiles.keys():
		m.combat.retirer_projectile(n)
	await attendre(0.2)
	m.combat.importer([[50, "mine", plat() + Vector3(9, 0, 0)]])
	var copie := m.combat.exporter()
	ok(copie.size() == 1 and copie[0][1] == "mine", "les mines sont sauvegardées")
	ok(str_to_var(var_to_str(copie)) == copie, "la copie se relit")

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
	Reseau.petite_ile = true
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


func _survivant() -> void:
	print("Survivant")
	var sale := Apparence.nettoyer({"visage": 99, "coiffure": -1, "peau": "bleu", "taille": 50.0, "carrure": NAN, "haut": 2, "inconnu": 3})
	ok(sale["visage"] == Apparence.DEFAUT["visage"] and sale["coiffure"] == Apparence.DEFAUT["coiffure"] and sale["peau"] == Apparence.DEFAUT["peau"]
		and sale["taille"] == Apparence.TAILLE_MAX and sale["carrure"] == 1.0 and sale["haut"] == 2 and not sale.has("inconnu"), "une apparence invalide est corrigée")
	ok(j().fiche["apparence"] == Apparence.FEMME, "l'apparence choisie est dans la fiche")
	var peaux := func() -> Array: return j().modele.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.mesh.resource_path.contains("_tete"))
	ok(peaux.call().size() == 1 and peaux.call()[0].mesh.resource_path.contains("f_tete"), "le bon visage est affiché, un seul")
	var bons := true
	for k in 60:
		Apparence.habiller(j().modele, Apparence.hasard())
		await get_tree().process_frame
		bons = bons and peaux.call().size() == 1 and j().modele.find_children("*", "MeshInstance3D", true, false).size() < 15
	ok(bons, "60 apparences au hasard, sans pièce en double")
	ok(j()._mi_main != null, "l'objet en main reste en place")
	# Après sauvegarde, le monde garde l'apparence même si le profil a changé
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reglages.apparence = Apparence.DEFAUT.duplicate()
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	ok(j().fiche["apparence"] == Apparence.FEMME, "apparence retrouvée après sauvegarde")


func _plans() -> void:
	print("Plans et raretés")
	sans_zombies()
	base = plat()
	aller(base)
	vider_sac()
	var f := j().fiche
	f["plans"] = {}
	m.structures.poser("etabli", Transform3D(Basis(), base + Vector3(0, 0, 3)))
	donner("lingot_fer", 50)
	donner("cuir", 20)
	m.actions.fabriquer("epee", 1, 1)
	ok(_compte("epee") == 0, "pas d'épée rare sans le plan")
	f["inv"][20] = {"id": "plan", "n": 1, "p": "epee", "r": 2}
	m.actions.salir(j())
	ok(f["plans"] == {"epee": 2} and _compte("plan") == 0, "le plan est appris et ne prend plus de place")
	f["inv"][20] = {"id": "plan", "n": 1, "p": "epee", "r": 1}
	m.actions.salir(j())
	ok(f["plans"] == {"epee": 2} and _compte("plan") == 1, "un plan déjà connu reste dans le sac")
	f["inv"][20] = null
	m.actions.fabriquer("epee", 1, 3)
	ok(_compte("epee") == 0, "le plan épique ne donne pas le légendaire")
	m.actions.fabriquer("epee", 1, 2)
	var i := _case("epee")
	ok(i >= 0 and f["inv"][i].get("r", 0) == 2 and _compte("lingot_fer") >= 38, "épée épique fabriquée, deux fois plus chère")
	m.actions.fabriquer("epee", 1)
	ok(_compte("epee") == 2 and _compte("lingot_fer") <= 33, "l'épée commune se fait toujours")
	ok(Rarete.station("lance", 1) == "etabli" and Rarete.station("lance", 0) == "", "au-dessus du commun, il faut l'établi")
	ok(Rarete.cout("pistolet_silencieux", 3)["pistolet"] == 1, "un seul pistolet pour le silencieux légendaire")
	m.interface.panneau.montrer(m.structures.plus_proche(base + Vector3(0, 0, 3), 1.0, "etabli"))
	m.interface.panneau._choisir_onglet("Corps à corps")
	ChoixRarete._choisis["epee"] = 3
	ok(m.interface.panneau.visible and ChoixRarete.actuel(f, "epee") == 2, "l'établi propose ce qu'on sait faire, pas plus")
	m.interface.panneau.fermer()
	for o: String in ["epee", "bonnet", "plan"]:
		m.interface._montrer_objet({"id": o, "n": 1, "r": 1, "p": "epee"})
	m.interface.ouvrir_menu("Fabrication")
	m.interface.fermer_menu()


func _plans_objets() -> void:
	print("Effets des raretés")
	vider_sac()
	var f := j().fiche
	var inv: Array = f["inv"]
	inv[0] = {"id": "epee", "n": 1, "r": 3}
	inv[1] = {"id": "epee", "n": 1}
	f["main"] = 0
	m.actions.maj_main(j())
	ok(is_equal_approx(Rarete.fiche("epee", Rarete.en_main(j()))["degats"], DB.OBJETS["epee"]["degats"] * 1.5), "l'épée légendaire frappe moitié plus fort")
	inv[0]["u"] = DB.solidite("epee")
	ok(Inventaire.etat(inv[0]) > 0.6, "et tient trois fois plus longtemps")
	Inventaire.deplacer(inv, 0, inv, 1)
	ok(inv[1].get("r", 0) == 3 and inv[0].get("r", 0) == 0, "deux épées de rareté différente s'échangent")
	ok(Commerce.use(100, Inventaire.etats(inv, "epee"), 1) == 100, "la commune se vend en premier")
	Inventaire.retirer(inv, "epee", 1)
	ok(inv[0] == null and inv[1].get("r", 0) == 3, "la légendaire est gardée")
	var coffre := Inventaire.vide(4)
	Inventaire.transferer(inv, 1, coffre)
	ok(coffre[0].get("r", 0) == 3, "rangée au coffre, elle reste légendaire")
	Inventaire.deplacer(coffre, 0, inv, 5)
	ok(inv[5].get("r", 0) == 3 and inv[5]["u"] == DB.solidite("epee"), "reprise aussi, avec son usure")
	inv[2] = {"id": "armure", "n": 1}
	m.actions.utiliser(2)
	var avant := Actions.protection(f)
	inv[2] = {"id": "armure", "n": 1, "r": 3}
	m.actions.utiliser(2)
	ok(Actions.protection(f) > avant and f["raretes"] == {"armure": 3} and inv[2].get("r", 0) == 0, "la cuirasse légendaire protège mieux")
	m.actions.retirer_equipement("armure")
	ok(f["raretes"].is_empty() and inv.any(func(c): return c != null and c["id"] == "armure" and c.get("r", 0) == 3), "enlevée, elle garde sa rareté")
	m.entites.creer_sac(j().global_position, [{"id": "epee", "n": 1, "r": 1}, {"id": "epee", "n": 1}], "Essai")
	ok(m.ramassage.lister(j()).filter(func(l): return l["objet"] == "epee").size() == 2, "au sol, les deux raretés se distinguent")


func _plans_butin() -> void:
	print("Trouver des plans")
	vider_sac()
	var f := j().fiche
	f["plans"] = {}
	var tous := DB.RECETTES.keys().filter(Rarete.concerne)
	ok(tous.all(func(o): return DB.RECETTES[o].get("nb", 1) == 1 and DB.OBJETS[o]["pile"] == 1), "%d objets ont leurs plans" % tous.size())
	ok(Rarete.CHANCES.keys().all(func(s): return Butin.GENRES.has(s) or s.trim_prefix("caisse:") in ["boss", "chef"] or DB.BUTIN_CAISSES.has(s.trim_prefix("caisse:"))), "chaque source de plans existe")
	var n := 0
	while n < 1000:
		var c = Rarete.tirer(f, "coffre")
		if c == null:
			break
		if not Rarete.apprendre(f, c):
			ok(false, "plan inutile : %s" % c)
			break
		n += 1
	ok(f["plans"].size() == tous.size() and f["plans"].values().all(func(r): return r == 3), "on peut tout débloquer, sans doublon (%d plans)" % n)
	f["plans"] = {}
	for i in m.gen.caisses.size():
		if m.gen.caisses[i]["table"] == "camp":
			var vus := 0
			for k in 200:
				m._contenus.erase(i)
				vus += int(m.contenu_caisse(i).any(func(c): return c != null and c["id"] == "plan" and c.has("p")))
			ok(vus > 8 and vus < 65, "les caisses des camps en cachent (%d sur 200)" % vus)
			break


func _plans_sauvegarde() -> void:
	print("Plans et sauvegarde")
	var f := j().fiche
	f["plans"] = {"arc": 3}
	vider_sac()
	f["inv"][4] = {"id": "arc", "n": 1, "r": 3}
	Actions._porter(f, "tete", {"id": "casque_cuir", "n": 1, "r": 1})
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	f = j().fiche
	ok(f["plans"] == {"arc": 3} and f["inv"][4].get("r", 0) == 3 and f["raretes"] == {"tete": 1}, "plans, armes et tenues rares sont gardés")
	for cle: String in ["plans", "raretes"]:        # une partie d'avant les plans
		f.erase(cle)
	m.actions.salir(j())
	ok(Rarete.connue(f, "arc") == 0 and Actions.piece_portee(f, "tete") == {"id": "casque_cuir", "n": 1}, "une ancienne partie continue sans rien perdre")


func _couture() -> void:
	print("Machine à coudre")
	sans_zombies()
	base = plat()
	aller(base)
	vider_sac()
	donner("tissu", 2)
	m.actions.fabriquer("bonnet", 1)
	ok(_compte("bonnet") == 0, "pas de bonnet sans machine à coudre")
	donner("planche", 4)
	donner("ferraille", 6)
	donner("corde", 2)
	m.actions.construire("couture", Transform3D(Basis(), base + Vector3(0, 0, 3)))
	var sid := m.structures.plus_proche(base + Vector3(0, 0, 3), 1.0, "couture")
	ok(sid > 0 and _compte("planche") == 0, "machine à coudre construite")
	m.actions.fabriquer("bonnet", 1)
	ok(_compte("bonnet") == 1 and _compte("tissu") == 0, "bonnet cousu")
	await _devant(sid)
	m.actions.interagir("panneau", sid)
	ok(m.interface.panneau.visible, "son panneau s'ouvre")
	m.interface.panneau.fermer()
	var montrees: Array = PanneauConstruction.COUTURE.reduce(func(t, s): return t + s[1], [])
	var cousues := DB.RECETTES.keys().filter(func(o): return DB.RECETTES[o].get("station", "") == "couture")
	ok(montrees.size() == cousues.size() and cousues.all(func(o): return o in montrees), "le panneau montre les %d pièces" % cousues.size())
	for o: String in DB.OBJETS:
		if DB.OBJETS[o]["type"] == "equip" and (not DB.EMPLACEMENTS.has(DB.OBJETS[o]["emplacement"]) or Tenue.maille(o).get_surface_count() == 0 or DB.icone(o) == null):
			ok(false, "pièce incomplète : " + o)


const FERRAILLE := {"tete": "casque_fer", "armure": "armure", "gants": "gantelets_fer", "jambes": "jambieres_fer", "pieds": "bottes_fer"}

func _vestiaire() -> void:
	print("Vestiaire")
	vider_sac()
	var f := j().fiche
	var perdu := func() -> float:
		f["pv"] = 100.0
		m.actions.blesser_joueur(j(), 20.0, null, {})
		return 100.0 - f["pv"]
	var nu: float = perdu.call()
	donner("casque_cuir", 1)
	m.actions.utiliser(_case("casque_cuir"))
	ok(f["tete"] == "casque_cuir" and _compte("casque_cuir") == 0, "le casque passe du sac à la tête")
	donner("casque_fer", 1)
	m.actions.equiper("inv", _case("casque_fer"))
	ok(f["tete"] == "casque_fer" and _compte("casque_cuir") == 1, "un autre casque prend sa place, l'ancien revient au sac")
	donner("bois", 1)
	m.actions.equiper("inv", _case("bois"))
	ok(_compte("bois") == 1, "une bûche ne se porte pas")
	for e: String in FERRAILLE:
		if e != "tete":
			donner(FERRAILLE[e], 1)
			m.actions.equiper("inv", _case(FERRAILLE[e]))
	ok(Tenue.portee(f) == FERRAILLE and j().donnees["tenue"] == FERRAILLE, "tenue de ferraille complète, visible par tous")
	var couvert: float = perdu.call()
	ok(couvert < nu * 0.5, "un coup de 20 : %.1f sans rien, %.1f en ferraille" % [nu, couvert])
	var peau := j().modele.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.mesh == Tenue.maille("armure"))
	ok(peau.size() == 1, "le plastron est sur le personnage, une seule fois")
	# Le froid
	m.actions._survie(j(), 0.1)
	var avant: float = f["ressenti"]
	donner("manteau", 1)
	m.actions.equiper("inv", _case("manteau"))
	m.actions._survie(j(), 0.1)
	ok(f["ressenti"] > avant + 5.0, "le manteau réchauffe : %.0f puis %.0f °C" % [avant, f["ressenti"]])
	# Sac plein : on ne perd rien
	f["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE).map(func(_c): return {"id": "hache_pierre", "n": 1})
	m.actions.retirer_equipement("tete")
	ok(f["tete"] == "casque_fer", "sac plein : le casque reste sur la tête")
	vider_sac()
	m.actions.retirer_equipement("tete", "inv", 12)
	ok(f["tete"] == "" and f["inv"][12] != null and f["inv"][12]["id"] == "casque_fer", "le casque revient dans la case choisie")


## Glisse à la souris d'un point de l'écran à un autre, comme Max.
func _tirer_souris(de: Vector2, vers: Vector2) -> void:
	var vue := get_viewport()
	for e: Array in [[de, true, false], [de.lerp(vers, 0.3), true, true], [de.lerp(vers, 0.7), true, true], [vers, true, true], [vers, false, false]]:
		var ev: InputEventMouse
		if e[2]:
			ev = InputEventMouseMotion.new()
			ev.relative = (vers - de) * 0.3
		else:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = e[1]
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if e[1] else 0
		ev.position = e[0]
		ev.global_position = e[0]
		vue.push_input(ev, true)
		await get_tree().process_frame


func _milieu(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _glisser() -> void:
	print("Glisser-déposer")
	var f := j().fiche
	var ui := m.interface
	for e: String in DB.EMPLACEMENTS:
		f[e] = ""
	vider_sac()
	donner("bois", 10)
	donner("casque_fer", 1)
	donner("bottes_cuir", 1)
	ui.ouvrir_menu("Sac")
	await attendre(0.3)
	var cases := ui._vestiaire._cases
	await _tirer_souris(_milieu(ui._cases_sac[1]), _milieu(cases["pieds"]))
	ok(f["pieds"] == "" and _compte("casque_fer") == 1, "un casque ne va pas aux pieds")
	await _tirer_souris(_milieu(ui._cases_sac[1]), _milieu(cases["tete"]))
	ok(f["tete"] == "casque_fer", "casque glissé sur la case Tête")
	await _tirer_souris(_milieu(ui._cases_sac[2]), _milieu(ui._vestiaire._mannequin))
	ok(f["pieds"] == "bottes_cuir", "bottes lâchées sur le personnage")
	await attendre(0.3)
	await _tirer_souris(_milieu(cases["tete"]), _milieu(ui._cases_sac[20]))
	ok(f["tete"] == "" and f["inv"][20] != null, "casque remis dans le sac")
	var sacs := func() -> Array: return m.entites.de_genre("sac")
	var nb: int = sacs.call().size()
	var ecart: Vector2 = (_milieu(ui._cases_sac[0]) + _milieu(ui._cases_sac[1])) / 2.0
	await _tirer_souris(_milieu(ui._cases_sac[0]), ecart)
	ok(_compte("bois") == 10 and sacs.call().size() == nb, "lâché entre deux cases, rien ne tombe")
	await _tirer_souris(_milieu(ui._cases_sac[0]), Vector2(40, 400))
	ok(_compte("bois") == 0 and sacs.call().size() == nb + 1 and Inventaire.compter(sacs.call()[-1].contenu, "bois") == 10, "bois glissé hors de l'inventaire : au sol")
	await attendre(0.3)
	await _tirer_souris(_milieu(cases["pieds"]), Vector2(40, 400))
	ok(f["pieds"] == "" and Inventaire.compter(sacs.call()[-1].contenu, "bottes_cuir") == 1, "bottes glissées dehors : au sol aussi")
	donner("pierre", 10)
	m.actions.jeter("inv", _case("pierre"), true)
	ok(_compte("pierre") == 5, "la moitié d'une pile")
	ui.fermer_menu()


func _usure() -> void:
	print("Usure")
	var f := j().fiche
	var a := m.actions
	ok(DB.OBJETS.keys().all(func(o): return DB.solidite(o) == 0 or DB.OBJETS[o]["pile"] == 1), "ce qui s'use ne s'empile pas")
	ok(DB.SOLIDITE.keys().all(func(o): return DB.OBJETS.has(o)), "chaque objet de la liste existe")
	sans_zombies()
	var p := plat()
	aller(p)
	vider_sac()
	for e: String in DB.EMPLACEMENTS:
		Actions._porter(f, e, null)
	donner("epee", 1)
	en_main("epee")
	a._recharge.clear()
	a.attaquer(Vector3.RIGHT, Vector3.RIGHT)
	await attendre(0.8)
	ok(not f["inv"][_case("epee")].has("u"), "un coup dans le vide n'use pas l'épée")
	var z := m.entites.creer("zombie", {"type": "brute"}, p + Vector3(1.5, 0.2, 0)) as Zombie
	z.sonne = 60.0
	await attendre(0.1)
	a._recharge.clear()
	var d := _viser(z)
	a.attaquer(d, d)
	await attendre(0.8)
	ok(f["inv"][_case("epee")].get("u", 0) == 1, "un coup sur un zombie l'use")
	var i := _case("epee")
	a.deplacer("inv", i, "inv", 20, false)
	ok(f["inv"][20].get("u", 0) == 1, "l'usure suit l'épée dans le sac")
	a.deplacer("inv", 20, "inv", i, false)
	donner("epee", 1)
	Inventaire.retirer(f["inv"], "epee", 1)
	ok(_compte("epee") == 1 and Inventaire.etat(f["inv"][_case("epee")]) == 1.0, "la plus usée part en premier")
	f["inv"][_case("epee")]["u"] = DB.solidite("epee") - 1
	en_main("epee")
	a._recharge.clear()
	d = _viser(z)
	a.attaquer(d, d)
	await attendre(0.8)
	ok(_compte("epee") == 0 and j().objet_main == "", "à zéro, l'épée disparaît")
	donner("fusil_assaut", 1)
	en_main("fusil_assaut")
	f["charge"] = {"fusil_assaut": 30}
	a._recharge.clear()
	a.attaquer(Vector3.UP, Vector3.UP)
	await attendre(0.3)
	ok(not f["inv"][_case("fusil_assaut")].has("u"), "une balle perdue n'use pas le fusil")
	d = _viser(z)
	a._recharge.clear()
	a.attaquer(d, d)
	await attendre(0.3)
	ok(f["inv"][_case("fusil_assaut")].get("u", 0) == 1, "une balle qui touche, si")
	sans_zombies()
	await attendre(0.2)
	f["pv"] = 100.0
	donner("casque_cuir", 1)
	a.utiliser(_case("casque_cuir"))
	a.blesser_joueur(j(), 10.0, null, {})
	ok(Actions.piece_portee(f, "tete").get("u", 0.0) == 10.0, "un coup reçu use le casque")
	a.retirer_equipement("tete")
	ok(f["inv"][_case("casque_cuir")].get("u", 0.0) == 10.0 and f["usure"].is_empty(), "l'usure suit le casque enlevé")
	donner("casque_fer", 1)
	a.utiliser(_case("casque_fer"))
	a.utiliser(_case("casque_cuir"))
	ok(f["usure"].get("tete", 0.0) == 10.0 and not f["inv"][_case("casque_fer")].has("u"), "échanger deux casques garde l'usure de chacun")
	m.interface.ouvrir_menu("Sac")
	await attendre(0.3)
	ok(m.interface._vestiaire._cases["tete"]._usure.visible, "la barre d'usure se voit dans le vestiaire")
	m.interface.fermer_menu()
	f["usure"]["tete"] = DB.solidite("casque_cuir") - 5.0
	a.blesser_joueur(j(), 10.0, null, {})
	ok(f["tete"] == "" and _compte("casque_cuir") == 0, "à zéro, le casque disparaît")
	ok(j().donnees["tenue"] == {}, "et tout le monde le voit")
	f["pv"] = 100.0
	ok(Commerce.use(100, [0.5, 1.0], 1) == 50 and Commerce.use(100, [], 3) == 100, "un objet usé se vend moins cher")


func _tenue_sauvegarde() -> void:
	print("Tenue et sauvegarde")
	vider_sac()
	donner("veste_cuir", 1)
	m.actions.utiliser(_case("veste_cuir"))
	j().fiche["usure"] = {"armure": 33.0}
	donner("epee", 1)
	j().fiche["inv"][_case("epee")]["u"] = 7
	# Une partie d'avant les tenues n'a que deux emplacements
	for e in ["tete", "gants", "jambes", "pieds"]:
		j().fiche.erase(e)
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	ok(j().fiche["armure"] == "veste_cuir" and j().donnees["tenue"] == {"armure": "veste_cuir"}, "la veste est toujours portée")
	ok(Actions.piece_portee(j().fiche, "armure").get("u") == 33.0 and j().fiche["inv"][_case("epee")].get("u") == 7, "l'usure est enregistrée")
	ok(DB.EMPLACEMENTS.keys().all(func(e): return j().fiche.has(e)), "les emplacements manquants sont ajoutés")


func _touche(code: int, presse := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = presse
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _raccourcis() -> void:
	print("Raccourcis")
	var avant := Commandes.choix()
	Commandes.installer()
	m.interface._pause.visible = true
	var bouton: Button = m.interface._pause.find_children("*", "Button", true, false).filter(func(b): return b.text == "Changer les raccourcis")[0]
	bouton.pressed.emit()
	await get_tree().process_frame
	var r: Raccourcis = null
	for c in m.interface._racine.get_children():
		if c is Raccourcis:
			r = c
	ok(r != null, "le menu des raccourcis s'ouvre depuis la pause")
	r._attendre("interagir")
	await _touche(KEY_F)
	await _touche(KEY_F, false)
	ok(Commandes.touche("interagir") == "p:%d" % KEY_F and Commandes.touche("ordre") == "p:%d" % KEY_E, "deux actions échangent leurs touches")
	ok(Commandes.texte("({interagir}) {inconnu}") == "(F) {inconnu}", "les textes suivent")
	r._attendre("sauter")
	await _touche(KEY_ESCAPE)
	ok(is_instance_valid(r) and Commandes.touche("sauter") == Commandes.defaut("sauter"), "Échap annule le changement")
	await _touche(KEY_ESCAPE, false)
	await _touche(KEY_ESCAPE)
	await _touche(KEY_ESCAPE, false)
	ok(not is_instance_valid(r) and m.interface._pause.visible, "Échap ferme les raccourcis, pas la pause")
	m.interface._pause.visible = false
	Commandes.changer("menu", "p:%d" % KEY_I)
	await _touche(KEY_TAB)
	await _touche(KEY_TAB, false)
	ok(m.interface._onglet == "", "l'ancienne touche ne fait plus rien")
	await _touche(KEY_I)
	await _touche(KEY_I, false)
	ok(m.interface._onglet == "Sac", "la nouvelle touche ouvre le sac")
	m.interface.fermer_menu()
	var garde := Commandes.choix()
	Commandes.installer()
	Commandes.installer(garde)
	ok(Commandes.touche("menu") == "p:%d" % KEY_I, "les raccourcis enregistrés sont repris")
	Commandes.installer({"menu": "n'importe quoi", "echap": "p:65", "zzz": "p:65"})
	ok(Commandes.touche("menu") == Commandes.defaut("menu") and Commandes.touche("echap") == Commandes.defaut("echap"), "un réglage abîmé est ignoré")
	Commandes.installer(avant)
	Reglages.enregistrer()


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


func _textes() -> void:
	print("Dialogues : chaque titre demandé par le code existe")
	Textes.suite("Mado : premier réveil")
	var titres := []
	for c: String in Annexes.SERVICES.values():
		titres += [c + " : demande", c + " : pas encore fini", c + " : merci"]
	for c: String in Evenements.NOMS.values():
		titres += [c + " : ce qu'il crie", c + " : adieu"]
	for b: Dictionary in Recrues.BESOINS.values():
		if b.has("titre"):
			titres.append(b["titre"])
	for g: String in Societe.METIERS:
		if g != "":
			titres.append("Métier : " + g)
	for g in ["fruits et légumes", "viandes", "armes", "cuirs", "outils", "remèdes", "blobs", "animaux"]:
		titres.append("Marchand : " + g)
	for g in ["calme", "salut", "travail", "fier", "peur", "mal", "dodo", "triste"]:
		titres.append("Blob : " + g)
	for g in ["premier", "deuxième", "troisième"]:
		titres.append("Toi et le blob : %s choix" % g)
	for g in ["village de zombies", "nid", "repaire de pillards", "maison isolée", "village", "bivouac"]:
		titres.append("Rumeur : " + g)
	for g in ["tu t'enfuis", "tu tardes trop", "tu refuses", "tu les frappes"]:
		titres.append("Brigands : " + g)
	for g in ["1", "2", "3,50"]:
		titres.append("Sans-abri : tu donnes " + g)
	titres += ["Tournée : encore un verre", "Tournée : boutons des autres verres", "Tournée : tu arrêtes", "Habitant : la ville est à toi", "Habitant : la ville est à toi, content", "Habitant : la ville est à toi, mécontent"]
	var dit := RegEx.create_from_string("Textes\\.(?:hasard|suite|scene|boutons)\\(\"([^\"]+)\"(?! \\+| %)")
	var ou := ["res://scripts/"]
	while not ou.is_empty():
		var d: String = ou.pop_back()
		for x in DirAccess.get_directories_at(d):
			ou.append(d + x + "/")
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and f != "textes.gd":
				for r in dit.search_all(FileAccess.get_file_as_string(d + f)):
					titres.append(r.get_string(1))
	var sans := titres.filter(func(t): return not Textes._base.has(Textes._cle(t)))
	ok(titres.size() > 180 and sans.is_empty(), "%d titres, sans texte : %s" % [titres.size(), sans])
	var servis := titres.map(func(t): return Textes._cle(t))
	var perdus := Textes._base.keys().filter(func(c): return not c in servis and not c.begins_with("notes"))
	ok(perdus.is_empty(), "aucun texte écrit pour rien : %s" % [perdus])

	print("Dialogues : le dossier de Max")
	Textes.dossier = OS.get_user_data_dir() + "/DIALOGUES/"
	Textes.installer()
	ok(Textes.problemes.is_empty() and Textes._a_lui.size() == Textes._base.size(), "créé, complet et sans souci : %s" % [Textes.problemes])
	var fichier := Textes.dossier + "1 - Refuge des Cendres.txt"
	var relire := func():
		Textes._dates = {}
		Textes._vu = -Textes.RELIRE
	var t := FileAccess.get_file_as_string(fichier)
	ok(t.contains("\r\n"), "fins de ligne de Windows")
	var debut := t.find("[Mado : tout est fini]")
	var a_moi := t.left(debut) + "[MADO  : tout est fini ]\r\nÀ moi, 100 % vrai {menu} {rien}.\r\n\r\n[Ilyès : discussions\r\nUn.\r\nDeux.\r\n[Titre inventé]\r\nPerdu.\r\n"
	var f := FileAccess.open(fichier, FileAccess.WRITE)
	f.store_string(a_moi)
	f.close()
	relire.call()
	ok(Textes.hasard("Mado : tout est fini") == "À moi, 100 % vrai {menu} {rien}.", "sa phrase est lue : " + Textes.hasard("Mado : tout est fini"))
	ok(Textes.scene("Ilyès : discussions") == ["Un.", "Deux."], "même avec un crochet oublié")
	ok(Textes.scene("Nour : discussions")[0].length() > 5, "un titre effacé reprend l'origine")
	ok(FileAccess.get_file_as_string(fichier) == a_moi, "pendant la partie, le jeu n'écrit pas dans son fichier")
	ok(Textes.problemes.size() == 3 and FileAccess.file_exists(Textes.dossier + Textes.RAPPORT), "le rapport dit ce qui cloche : %s" % [Textes.problemes])
	Textes.installer()
	t = FileAccess.get_file_as_string(fichier)
	ok(t.contains("À moi, 100 % vrai") and t.contains("[Nour : discussions]"), "au lancement suivant, le titre qui manque revient, sa phrase reste")
	DirAccess.remove_absolute(fichier)
	Textes.installer()
	ok(Textes.hasard("Mado : tout est fini").begins_with("À moi"), "fichier disparu : sa copie revient")
	f = FileAccess.open(Textes.dossier + "5 - Événements des villes.txt", FileAccess.WRITE)
	f.store_buffer("[Demandeur : boutons]\nD'accord\n[Ivrogne : adieu]\n".to_utf8_buffer() + PackedByteArray([0xC9, 0x74, 0xE9, 0x20, 0x9C, 0x75, 0x66]))
	f.close()
	relire.call()
	ok(Textes.boutons("Demandeur : boutons") == ["D'accord", "Non"], "un bouton oublié revient")
	ok(Textes.hasard("Ivrogne : adieu") == "Été œuf", "ancien codage de Windows : " + Textes.hasard("Ivrogne : adieu"))
	Textes.dossier = ""
	relire.call()
	Textes._a_lui = {}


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
	m.actions.interagir("porte_ville", "hauteroche:%d" % maison)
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
	ok(c.size() == v.societe.population() and c.size() > 40, "%d habitants présents" % c.size())
	var etats := {}
	for x: Citoyen in c:
		etats[x.etat] = etats.get(x.etat, 0) + 1
	print("    à 10 h : ", etats)
	ok(etats.get("travaille", 0) > 20, "le jour, beaucoup travaillent")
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
	ok(m.interface.commerce.visible, "le marchand ouvre son étal")
	donner("legumes", 20)
	var bourse: int = j().fiche["argent"]
	var legumes := v.stock("legumes")
	m.commerce.vendre("hauteroche", "legumes", 20)
	ok(v.stock("legumes") == legumes + 20 and j().fiche["argent"] > bourse, "ce qu'on lui vend nourrit la ville (%d %s)" % [j().fiche["argent"] - bourse, DB.MONNAIE])
	ok(m.commerce.blobs_a_vendre("hauteroche").size() == 3, "des blobs attendent dans l'enclos")
	m.interface.commerce.fermer()
	x = c.filter(func(e): return e.metier == "soignant")[0]
	m.actions.teleporter(j(), x.global_position + Vector3(0, 0.2, 0.9))
	await attendre(0.2)
	m.actions.interagir("citoyen", x.eid)
	ok(m.interface._dialogue.visible and x.nom in m.interface._dialogue_txt.text, "on leur parle : " + m.interface._dialogue_txt.text)
	m.interface._dialogue.visible = false


func _ville_reserves() -> void:
	print("Ville : les réserves")
	var v := m.ville
	calmer()
	ok(v.coffres.size() == 5 and v.registre != Vector3.INF, "cinq réserves et un registre")
	vider_sac()
	donner("baies", 10)
	m.actions.teleporter(j(), v.coffres[0] + Vector3.UP * 0.2)
	await attendre(0.2)
	var baies := v.stock("baies")
	m.actions.interagir("conteneur", "v:hauteroche:0")
	ok(m.interface.conteneur_ouvert() == "v:hauteroche:0", "la réserve s'ouvre")
	m.actions.deplacer("inv", 0, "v:hauteroche:0", -1, false)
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
	m.actions.tout_prendre("v:hauteroche:0")
	ok(v.ennemi_public(j()), "voler devant témoin fâche la ville")
	m.actions.fermer_conteneur()
	m.interface.fermer_menu()
	m.actions.teleporter(j(), v.registre + Vector3(0, 0.2, 0))
	await attendre(0.2)
	m.actions.interagir("registre", "hauteroche")
	ok(m.interface._registre.visible, "le registre s'ouvre")
	m.interface._registre.visible = false
	donner("bois", 60)
	var soins := v.devant_infirmerie()
	ok(v.batiment_a(soins) < 0 and soins.distance_to(v.portes[v.plan.terrains.find_custom(func(t): return t["type"] == "infirmerie")]["centre"]) < 7.0 and not v._grille.is_point_solid(v._case(v.plan.local(soins))), "la place devant l'infirmerie est libre")
	var pieces := m.structures.pieces.size()
	m.actions.construire("fondation", Transform3D(Basis(), v.plan.monde(Vector2(-9, -9), 0.1)))
	ok(m.structures.pieces.size() == pieces, "on ne bâtit pas chez eux")


## Un habitant posé là, réveillé, tourné vers un point.
func planter_habitant(c: Citoyen, p: Vector3, vers: Vector3) -> void:
	c.sort = "routine"
	c.chemin = PackedVector3Array()
	c.but = {"activite": m.ville.activite(c)}
	c.attente = 60.0
	c.etat = "repos"
	c._penser = 60.0
	c.placer(p, atan2(vers.x - p.x, vers.z - p.z))
	c.but["rot"] = c.rotation.y


func _vol_en_ville() -> void:
	print("Voler en ville")
	var v := m.ville
	sans_zombies()
	calmer()
	m.ciel.heure = 10.0
	v._placer_tous()
	aller(v.plan.monde(Vector2(0, 9)))
	await attendre(1.0)
	await jusqua(func(): return v._presente and v._file.is_empty(), 20)      # tous les habitants sont là
	ok(m.villes.values().all(func(x): return x.prison.existe()), "chaque ville a sa prison (%d)" % m.villes.size())
	for x: Ville in m.villes.values():
		var q := x.plan.monde(Vector2(x.prison._place["x"], x.prison._place["z"])) + x.prison._repere().basis.z * 4.2
		var g: Dictionary = x.plan.portes[0]
		ok(x._dehors(x.plan.monde(g["pos"]), q).size() > 1 and x.prison.boites.size() == x.plan.portes.size(), "%s : on y accède depuis la porte, une boîte devant chaque porte" % x.plan.nom)
	vider_sac()
	m.actions.teleporter(j(), v.coffres[0] + Vector3.UP * 0.2)
	await attendre(0.2)
	for c: Citoyen in m.entites.de_genre("citoyen"):
		if c.global_position.distance_to(j().global_position) < 20.0:
			planter_habitant(c, v.plan.monde(Vector2(0, 9)), Vector3.ZERO)
	m.actions.interagir("conteneur", "v:hauteroche:0")
	m.actions.deplacer("v:hauteroche:0", 0, "inv", -1, false)
	ok(not Inventaire.est_vide(j().fiche["inv"]) and not v.ennemi_public(j()), "sans témoin, voler reste sans suite")
	var t: Citoyen = m.entites.de_genre("citoyen").filter(func(e): return e.metier != "garde")[0]
	planter_habitant(t, j().global_position + Vector3(0.8, 0, 0), j().global_position)
	await get_tree().physics_frame
	m.actions.tout_prendre("v:hauteroche:0")
	ok(v.ennemi_public(j()) and m.factions.dette(j().ident, v.societe.faction) > 0, "devant témoin, la ville devient hostile")
	var gg := m.entites.de_genre("citoyen").filter(func(e): return e.metier == "garde")
	ok(gg.any(func(e): return e.sort == "combat"), "les gardes sont appelés (%s)" % [gg.map(func(e): return [e.sort, e.etat, e.mort])])
	m.actions.fermer_conteneur()
	m.interface.fermer_menu()
	donner("bois", 7)
	j().fiche["armure"] = "armure"
	j().fiche["pv"] = 12.0
	ok(await jusqua(func(): return j().mort, 60), "ils viennent et le mettent à terre")
	await attendre(5.2)


func _prison() -> void:
	print("Prison")
	var p := m.ville.prison
	ok(j().en_cage and p.detenu(j()) and p.dans_cellule(j().global_position), "réveil dans la cellule")
	ok(Inventaire.est_vide(j().fiche["inv"]) and j().fiche["armure"] == "", "sans équipement")
	Input.action_press("avant")
	await attendre(1.5)
	Input.action_release("avant")
	ok(p.dans_cellule(j().global_position), "on ne sort pas en marchant")
	ok(await jusqua(func(): return p.gardien >= 0, 4), "un gardien est désigné")
	var g: Citoyen = m.ville._corps[p.gardien]
	Engine.time_scale = 4.0
	ok(await jusqua(func(): return g.global_position.distance_to(p._repere().origin) < 5.5, 80), "il vient devant la grille (%.1f m)" % g.global_position.distance_to(p._repere().origin))
	ok(await jusqua(func(): return g.global_position.distance_to(p._repere().origin) > 13.0, 80), "puis il fait sa ronde")
	Engine.time_scale = 1.0
	aller(p._repere() * Vector3(0, 0.1, 0.2))
	ok(p.cible(j().global_position, Vector3.FORWARD, j())["genre"] == "serrure", "près de la grille : crocheter la serrure")
	aller(p._repere() * Prison.CELLULE)
	ok(p.cible(j().global_position, Vector3.FORWARD, j())["genre"] == "geole", "au fond : payer ou attendre")


func _evasion() -> void:
	print("S'évader")
	m.crochetage.imposee = 1.0
	var p := m.ville.prison
	m.actions.interagir("geole", "hauteroche")
	m.annexes.repondre(1)
	ok(m.ciel.nuit(), "dormir mène à la nuit")
	await attendre(1.3)
	ok(p.gardien < 0, "plus de gardien")
	for c: Citoyen in m.entites.de_genre("citoyen"):
		if c.global_position.distance_to(j().global_position) < 40.0:
			planter_habitant(c, m.ville.plan.monde(Vector2(0, 9)), Vector3.ZERO)
	aller(p._repere() * Vector3(0, 0.1, 0.2))
	m.actions.interagir("serrure", "hauteroche")
	ok(not j().en_cage and not p.fermee, "la serrure cède")
	await attendre(0.7)
	var g: Citoyen = m.entites.de_genre("citoyen").filter(func(e): return e.metier == "garde")[0]
	aller(p._repere() * Vector3(0, 0.1, 3.4))
	planter_habitant(g, p._repere() * Vector3(0, 0, 7.4), p._repere() * Vector3(0, 0, 20.0))
	j().accroupi = true
	await get_tree().physics_frame
	ok(not g.remarque(j()), "accroupi dans son dos : pas vu")
	planter_habitant(g, g.global_position, j().global_position)
	ok(g.remarque(j()), "s'il se retourne, il voit")
	j().accroupi = false
	planter_habitant(g, m.ville.plan.monde(Vector2(0, 9)), Vector3.ZERO)
	aller(p._repere() * (Prison.COFFRE + Vector3(-1.2, 0.1, 0.3)))
	m.actions.interagir("saisie", "hauteroche")
	ok(Inventaire.compter(j().fiche["inv"], "bois") == 7 and j().fiche["armure"] == "armure" and p.affaires.is_empty(), "affaires reprises, tenue remise")


func _prison_payer() -> void:
	print("Payer sa sortie")
	var v := m.ville
	j().fiche["argent"] = 0
	m.actions.frappe_par(j(), v)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.2)
	ok(v.prison.detenu(j()), "repris")
	m.actions.interagir("geole", "hauteroche")
	m.annexes.repondre(0)
	ok(v.prison.detenu(j()), "sans argent, on reste dedans")
	var prix := v.prison.prix(j())
	j().fiche["argent"] = prix + 5
	m.actions.interagir("geole", "hauteroche")
	m.annexes.repondre(0)
	ok(not j().en_cage and j().fiche["argent"] == 5 and not v.ennemi_public(j()) and m.factions.dette(j().ident, v.societe.faction) == 0, "%d éclats : libre et pardonné" % prix)


func _prison_sauvegarde() -> void:
	print("Prison : sauvegarde")
	m.actions.frappe_par(j(), m.ville)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.2)
	await _recharger()
	var p := m.ville.prison
	ok(j().en_cage and p.fermee and p.dans_cellule(j().global_position), "toujours en cellule au retour")
	ok(j().ident in p.affaires and Inventaire.compter(p.saisies[j().ident]["cases"], "bois") == 7, "ses affaires sont toujours au coffre")
	m.ciel.heure = 23.0
	await attendre(1.5)
	aller(p._repere() * Vector3(0, 0.1, 0.2))
	m.crochetage.imposee = 1.0
	m.actions.interagir("serrure", "hauteroche")
	ok(not j().en_cage, "évadé")
	aller(p._repere() * (Prison.COFFRE + Vector3(-1.2, 0.1, 0.3)))
	m.actions.interagir("saisie", "hauteroche")


func _boite() -> void:
	print("Boîte aux lettres")
	var v := m.ville
	calmer()
	j().repit = 0.0
	m.factions.crime(j(), v.societe.faction, "meurtre")
	v._declarer_ennemi(j())
	ok(v.ennemi_public(j()) and v.est_ennemi(j()), "la ville est hostile")
	aller(v.prison.boites[0] + Vector3(0, 0.2, 1.2))
	await attendre(0.3)
	j().repit = 0.0
	ok(not v.est_ennemi(j()), "trêve près de la boîte")
	ok(v.prison.cible(j().global_position, Vector3.FORWARD, j())["genre"] == "offrande", "on peut s'en servir")
	m.actions.interagir("offrande", v.plan.id)
	var f := v.societe.faction
	var choix := func(): return m.interface._reponses
	ok(m.interface._dialogue.visible and not m.interface.page_royaume.is_visible_in_tree(), "elle ne propose que de payer : %s" % [choix.call()])
	ok(m.factions.interlocuteurs(j())["factions"].is_empty(), "pas de dons d'objets d'ici")
	j().fiche["argent"] = 100
	m.annexes.repondre(0)
	ok(v.ennemi_public(j()) and j().fiche["argent"] == 100, "sans assez d'argent, rien n'est pris")
	var dette := m.factions.dette(j().ident, f)
	m.actions.interagir("offrande", v.plan.id)
	m.annexes.repondre(1)
	ok(m.factions.dette(j().ident, f) == dette - 100 and v.ennemi_public(j()), "une avance réduit la dette")
	j().fiche["argent"] = 2000
	m.actions.interagir("offrande", v.plan.id)
	m.annexes.repondre(0)
	ok(not v.ennemi_public(j()) and j().fiche["argent"] == 2000 - (dette - 100), "dette payée : la ville n'est plus hostile")
	var r := m.factions.relation(j().ident, f)
	m.actions.interagir("offrande", v.plan.id)
	m.annexes.repondre(1)
	ok(m.factions.relation(j().ident, f) == r + 10, "payer encore améliore la relation : %s" % [choix.call()])
	var argent: int = j().fiche["argent"]
	m.actions.interagir("offrande", v.plan.id)
	m.annexes.repondre(3)
	ok(j().fiche["argent"] == argent, "ou on s'en va")
	m.factions.changer(j().ident, f, -90)
	m.actions.interagir("offrande", v.plan.id)
	ok(v.ennemi_public(j()), "mal vu sans dette : %s" % [choix.call()])
	m.annexes.repondre(0)
	ok(not v.ennemi_public(j()), "payer suffit aussi")
	m.factions._ouvrir_guerre(j().ident, f)
	v._declarer_ennemi(j())
	j().fiche["argent"] = 5000
	m.actions.interagir("offrande", v.plan.id)
	ok("paix" in choix.call()[0], "en guerre : %s" % [choix.call()])
	m.annexes.repondre(0)
	ok(not m.factions.en_guerre(j().ident, f) and not v.ennemi_public(j()), "la paix est achetée")
	m.interface.fermer_menu()
	# Chez un joueur absent
	v.societe.proprietaire = "quelqu_un"
	v._declarer_ennemi(j())
	m.actions.interagir("offrande", v.plan.id)
	m.annexes.repondre(0)
	ok(not v.ennemi_public(j()), "dans la ville d'un joueur, l'offrande va au trésor")
	v.societe.proprietaire = ""


func _crochetage() -> void:
	print("Crochetage : cage")
	var c := m.crochetage
	for k in 30:
		aller(plat())
		if m.refuge_de(j()).is_empty():
			break
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.2)
	ok(j().en_cage, "en cage")
	var u := m.actions.trouver_cible(j())
	ok(u["genre"] == "cage" and u["maintenir"] == 4.0 and "60 %" in u["texte"], u["texte"])
	sans_zombies()
	var k: int = j().fiche["prison"]
	var z := m.entites.creer("zombie", {"type": "rodeur"}, m.gen.cages[k] + Vector3(-9, 0.3, 0)) as Zombie
	await attendre(0.2)
	c.imposee = 0.0
	m.actions.interagir("cage", k)
	ok(j().en_cage and j().fiche["xp"]["crochetage"] + j().fiche["niv"]["crochetage"] > 0.0, "raté : toujours enfermé, mais on apprend")
	ok(z._curieux > 0.0, "un zombie a entendu")
	c.imposee = 1.0
	m.actions.interagir("cage", k)
	ok(not j().en_cage, "réussi : la cage s'ouvre")
	sans_zombies()
	j().fiche["niv"]["crochetage"] = 25
	ok(c.chance(j(), "cage") > 0.9 and c.duree(j(), "cage") < 3.0, "avec l'habitude : %d %%, %.1f s" % [c.chance(j(), "cage") * 100, c.duree(j(), "cage")])
	j().fiche["niv"]["crochetage"] = 0


## [clé, repère] du coffre le plus proche de sa porte, chez des habitants.
func _un_coffre() -> Array:
	var v := m.ville
	var r := []
	var mini := INF
	for i in v.plan.terrains.size():
		var b := v.batiment(i)
		if v.etats[i][0] == "habitee" and b.meubles[-1]["nom"] == "coffre":
			var t: Transform3D = v.plan.repere(v.plan.terrains[i]) * (b.meubles[-1]["t"] as Transform3D)
			var d := t.origin.distance_to(v._reseau(i).get_point_position(0))
			if d < mini:
				mini = d
				r = ["t:hauteroche:%d:%d" % [i, b.meubles.size() - 1], t]
	return r


func _crochet_coffre() -> void:
	print("Crochetage : coffre")
	var avec := 0
	var logis := 0
	for t in m.ville.plan.terrains:
		if t["type"] in Batiment.LOGIS:
			logis += 1
			avec += int(Batiment.connu(t).meubles[-1]["nom"] == "coffre")
	ok(avec >= 5 and avec < logis, "%d maisons sur %d ont un coffre" % [avec, logis])
	calmer()
	m.ciel.heure = 10.0
	var x := _un_coffre()
	var t: Transform3D = x[1]
	m.actions.teleporter(j(), t * Vector3(0, 0.1, 1.0))
	await attendre(1.0)
	await jusqua(func(): return m.ville._presente and m.ville._file.is_empty(), 20)
	var vers := -t.basis.z
	var u := m.fouille.cible(j().global_position, vers, j())
	ok(u.get("genre", "") == "crocheter", u.get("texte", "rien"))
	ok(m.actions.cases(j(), "f:" + x[0]) == null, "fermé à clé")
	for c: Citoyen in m.entites.de_genre("citoyen"):       # personne aux alentours
		if c.global_position.distance_to(j().global_position) < 30.0:
			planter_habitant(c, m.ville.plan.monde(Vector2(0, 9)), Vector3.ZERO)
	vider_sac()
	m.crochetage.imposee = 1.0
	m.actions.interagir("crocheter", x[0])
	ok(m.interface.conteneur_ouvert() == "f:" + x[0] and not Inventaire.est_vide(m.fouille._contenus[x[0]]), "ouvert, et jamais vide")
	ok(m.fouille.cible(j().global_position, vers, j()).get("genre", "") == "conteneur", "il reste ouvert")
	ok(not m.ville.ennemi_public(j()), "pas vu, pas pris")
	m.actions.fermer_conteneur()
	m.interface.fermer_menu()


func _crochet_chez_eux() -> void:
	print("Crochetage : on vient voir")
	var x := _un_coffre()
	var t: Transform3D = x[1]
	m.fouille.ouverts.erase(x[0])
	var c: Citoyen = m.entites.de_genre("citoyen").filter(func(e): return e.metier != "garde")[0]
	var seuil: Vector3 = m.ville._reseau(int((x[0] as String).get_slice(":", 2))).get_point_position(0)
	planter_habitant(c, seuil, seuil * 2.0 - t.origin)
	c._penser = 0.5
	c.lieu = -1
	m.actions.teleporter(j(), t * Vector3(0, 0.1, 1.0))
	await attendre(0.3)
	m.crochetage.imposee = 0.0
	m.actions.interagir("crocheter", x[0])
	ok(not m.ville.ennemi_public(j()), "personne dans la pièce")
	ok(c.sort == "verifie", "un habitant a entendu (%s, %.1f m)" % [c.sort, seuil.distance_to(t.origin)])
	ok(await jusqua(func(): return m.ville.ennemi_public(j()), 25), "il vient voir, me trouve là et donne l'alerte")
	calmer()
	aller(m.ville.plan.monde(Vector2(0, 75)))
	planter_habitant(c, seuil, seuil * 2.0 - t.origin)
	c._penser = 0.5
	m.crochetage.ameuter(t.origin, 13.0)
	ok(c.sort == "verifie", "il revient au bruit suivant")
	ok(await jusqua(func(): return c.sort == "routine", 60), "ne trouve personne et reprend sa journée (%s)" % c.sort)
	var ou := plat()
	aller(ou + Vector3(0, 0, 60))
	var s := m.factions.recruter("givre", ou, {})
	await attendre(0.5)
	m.crochetage.ameuter(ou + Vector3(9, 0, 0), 13.0)
	ok(await jusqua(func(): return s._a_plat(ou + Vector3(9, 0, 0)) < 3.0, 10), "un soldat va voir aussi")
	m.entites.retirer(s.eid)
	m.crochetage.imposee = -1.0


var _mort := ""
func _ville_violence() -> void:
	print("Ville : tuer a des conséquences")
	var v := m.ville
	calmer()
	m.ciel.heure = 10.0
	aller(v.plan.monde(Vector2(0, 9)))
	await jusqua(func(): return v._corps.size() >= v.societe.gens.size(), 20)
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
	for s: Sac in m.entites.de_genre("sac"):
		m.entites.retirer(s.eid)
	c.poches = Inventaire.vide(8)
	Inventaire.ajouter(c.poches, "bandage", 2)
	m.entites._butin(c)
	j().lacet = atan2(j().global_position.x - c.global_position.x, j().global_position.z - c.global_position.z)
	await attendre(0.1)
	var vu := m.actions.trouver_cible(j())
	ok(vu.get("genre", "") == "conteneur" and vu["texte"].contains(c.nom), "le butin tombé près du corps se ramasse (%s)" % vu.get("texte", "rien"))
	ok(await jusqua(func(): return m.entites.de_genre("citoyen").any(func(e): return e.metier == "garde" and e.sort == "combat"), 3), "les gardes attaquent")
	j().fiche["pv"] = 100.0
	var frappe: bool = await jusqua(func(): return j().fiche["pv"] < 99.0, 25)
	if not frappe:
		_diag(j())
	ok(frappe, "un garde frappe le joueur")
	if not frappe:
		print("    joueur ", v.plan.local(j().global_position), " pv ", j().fiche["pv"])
		for e: Citoyen in m.entites.de_genre("citoyen"):
			if e.metier == "garde":
				print("    garde %s %s en %s, vise %s, pas %d/%d, bloqué %.1f s" % [e.sort, e.etat, v.plan.local(e.global_position), e.chemin[e.pas] - e.global_position if e.pas < e.chemin.size() else "le joueur", e.pas, e.chemin.size(), e.bloque])
	calmer()
	await attendre(1.0)
	ok(m.entites.de_genre("citoyen").all(func(e): return e.sort != "combat"), "la rancune passe, ils reprennent leur poste")
	# Un zombie qui entre est abattu
	j().fiche["pv"] = 100.0
	var p := v.plan.monde(v.plan.portes[2]["pos"] - Vector2(0, 6), 0.2)
	aller(p - Vector3(0, 0, 20))
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p)
	var tue: bool = await jusqua(func(): return not is_instance_valid(z) or z.mort, 25)
	if not tue:
		_diag(z)
	ok(tue, "les gardes tuent le zombie")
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
	var avant: Dictionary = s["villes"]["hauteroche"]
	s["ville"] = avant
	s["commerce"]["ville"] = s["commerce"]["hauteroche"]
	s["commerce"].erase("hauteroche")
	s.erase("villes")
	_reecrire(s)
	await _recharger(false)
	ok(m.ville.societe.gens.values().map(func(g): return g["nom"]) == noms and m.commerce.marches.has("hauteroche"), "partie d'avant les autres villes : Hauteroche est retrouvée")
	s.erase("ville")
	s.erase("eviter")
	var c := m.gen.ville.centre + Vector3(10, 0, 10)
	s["structures"] = [{"sid": 1, "type": "coffre", "t": Transform3D(Basis(), c), "pv": 100.0, "contenu": Inventaire.vide(24)}]
	_reecrire(s)
	await _recharger(false)
	ok(m.ville.plan.centre.distance_to(c) > 120.0 and m.structures.pieces.size() == 1 and m.ville.societe.gens.size() > 40, "ancienne partie : la ville se pose à %d m de la base" % m.ville.plan.centre.distance_to(c))


func _reecrire(s: Dictionary) -> void:
	var f := FileAccess.open(Monde.chemin(NOM), FileAccess.WRITE)
	f.store_var(s)
	f.close()


func _recharger(ecrire := true) -> void:
	if ecrire:
		m.enregistrer()
	Reseau.sauvegarde = ""
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)


func _diag(cible: Entite) -> void:
	print("DIAG cible pv ", cible.pv, " porte ", m.ville.plan.portes[2]["pos"], " ", m.ville.plan.local(cible.global_position), " ", cible.global_position.y - m.ville.plan.centre.y, " bat ", m.ville.batiment_a(cible.global_position))
	for e in m.entites.de_genre("citoyen"):
		if e.metier == "garde":
			print("DIAG garde ", m.ville.plan.local(e.global_position), " y ", e.global_position.y - m.ville.plan.centre.y, " ", e.sort, " ", e.etat, " pas ", e.pas, "/", e.chemin.size(), " bloque ", e.bloque, " bat ", m.ville.batiment_a(e.global_position), " voit ", e.voit(cible))


# ============================================================ Factions et gouvernement

func _finances() -> void:
	print("Finances et humeur d'une ville possédée")
	var res := {}
	for cas: Array in [["douce", 1, 2], ["dure", 3, 0]]:
		var s := _nouvelle_societe()
		s.changer_de_mains("moi", 1, "test")
		s.impot = cas[1]
		s.portion = cas[2]
		s.tresor = 0
		var jour := 1
		var chasse := 0
		for k in 15:
			jour += 1
			s.avancer(jour, 8.0)
			if s.revoltee() and chasse == 0:
				chasse = jour
		res[cas[0]] = [s.humeur, s.tresor, s.population(), chasse]
	print("    [humeur, trésor, habitants, jour de révolte] : ", res)
	ok(res["douce"][0] > res["dure"][0] + 0.2, "une ville bien traitée est plus heureuse")
	ok(res["dure"][1] > res["douce"][1], "les impôts lourds rapportent plus")
	ok(res["douce"][3] == 0, "bien tenue, elle ne se révolte pas")
	var s := _nouvelle_societe()
	s.changer_de_mains("moi", 1, "test")
	s.impot = 3
	s.portion = 0
	for m_: String in Societe.REGLABLES:
		s.voulus[m_] = 24           # plus personne aux champs
	var jour := 1
	while jour < 30 and not s.revoltee():
		jour += 1
		for c in s.coffres:
			c.fill(null)
		s.avancer(jour, 8.0)
	ok(s.revoltee(), "affamée et taxée, elle se révolte (jour %d)" % jour)
	s = _nouvelle_societe()
	s.changer_de_mains("moi", 1, "test")
	s.voulus = {"garde": 12, "bucheron": 0}
	s._embaucher()
	ok(s.effectif("garde") == 12 and s.effectif("bucheron") == 0, "les postes demandés sont pourvus")
	s.tresor = 1000
	var bois := s.stock("bois")
	ok(s.batir_defense("archers") == "" and s.stock("bois") == bois - 40 and s.tresor == 820, "un poste d'archers coûte bois et argent")
	s.avancer(4, 8.0)
	ok(s.defenses.get("archers", 0) == 1, "les maçons le terminent")
	ok(s.batir_defense("cloche") == "" and s.batir_defense("pieux") != "", "un seul chantier de défense à la fois")
	s.commandes = ["machette"]
	s.deposer("ferraille", 60)
	s.avancer(7, 8.0)
	ok(s.stock("machette") > 2, "la forge suit la commande (%d machettes)" % s.stock("machette"))
	var tenus := 0
	for k in 40:
		tenus += int(_nouvelle_societe().subir(4.0, 1, "guerre")["tenu"])
	var perdus := 0
	for k in 40:
		perdus += int(not _nouvelle_societe().subir(12.0, 1, "guerre")["tenu"])
	ok(tenus > 34 and perdus > 34, "attaque lointaine : 4 hommes repoussés (%d/40), 12 passent (%d/40)" % [tenus, perdus])


func voir_sacha() -> void:
	var p: Entite = m.entites.de_genre("pnj").filter(func(e): return e.donnees.get("diplomate", false))[0]
	m.actions.teleporter(j(), p.global_position + p.global_basis.z * 1.4 + Vector3.UP * 0.2)
	await attendre(0.3)
	m.actions.interagir("pnj", p.eid)


func voir_mairie() -> void:
	m.actions.teleporter(j(), m.ville.registre + Vector3(0, 0.2, 0))
	await attendre(0.3)


func _dons() -> void:
	print("Factions : dons et dettes")
	calmer()
	j().fiche["argent"] = 5000
	m.factions.donner_argent("libres", 600)
	ok(j().fiche["argent"] == 5000, "de loin, on ne peut rien donner")
	await voir_sacha()
	ok(m.interface.page_royaume.is_visible_in_tree(), "Sacha ouvre la page des factions")
	m.factions.donner_argent("libres", 240)
	ok(m.factions.relation(j().ident, "libres") == 20 and j().fiche["argent"] == 4760, "240 éclats : relation +20")
	ok(m.factions.relation(j().ident, "givre") > 0 and m.factions.relation(j().ident, "vase") < 0, "l'amie approuve, la rivale grogne")
	vider_sac()
	donner("bandage", 10)
	var avant := m.factions.relation(j().ident, "libres")
	m.factions.donner_objet("libres", "bandage", 10)
	ok(m.factions.relation(j().ident, "libres") > avant and Inventaire.compter(j().fiche["inv"], "bandage") == 0, "du matériel compte aussi")
	m.factions.donner_argent("libres", 500)
	ok(m.factions.statut(j().ident, "libres") == "allié", "alliés")
	ok(m.commerce.remise(j(), "hauteroche") < 1.0, "un allié paie moins cher en ville")
	m.factions.crime(j(), "libres", "meurtre")
	m.factions.crime(j(), "libres", "meurtre")
	m.factions.crime(j(), "libres", "meurtre")
	ok(m.factions.statut(j().ident, "libres") == "hostile" and m.factions.dette(j().ident, "libres") == 1050, "trois meurtres : hostile, dette de 1050")
	ok(m.ville.ennemi_public(j()), "leur ville m'attaque")
	m.factions.donner_argent("libres", 1000)
	ok(m.factions.statut(j().ident, "libres") == "hostile", "dette à moitié payée : toujours hostile")
	m.factions.donner_argent("libres", 50)
	ok(m.factions.statut(j().ident, "libres") == "neutre" and not m.ville.ennemi_public(j()), "dette payée : ils pardonnent")
	m.interface.fermer_menu()


func _traque() -> void:
	print("Factions : on te traque")
	calmer()
	sans_zombies()
	sans_fauves()
	m.actions.teleporter(j(), plat() + Vector3.UP * 0.3)
	m.ciel.heure = 12.0
	await attendre(0.4)
	m.factions.traquer(j(), "vase", 2)
	await attendre(0.1)
	ok(m.entites.de_genre("soldat").size() == 2, "deux hommes arrivent")
	m.factions.battement()
	ok(m.entites.de_genre("soldat").is_empty(), "sans haine, ils rentrent chez eux")
	m.factions.changer(j().ident, "vase", -90)
	m.factions.traquer(j(), "vase", 2)
	j().fiche["pv"] = 100.0
	ok(await jusqua(func(): return j().fiche["pv"] < 99.0, 35), "ils me trouvent et frappent")
	var s: Soldat = m.entites.de_genre("soldat")[0]
	s.blesser(500.0, j())
	await attendre(0.3)
	ok(s.mort, "un soldat peut mourir")
	for e in m.entites.de_genre("soldat"):
		m.entites.retirer(e.eid)
	calmer()


func _achat() -> void:
	print("Gouverner : acheter la ville")
	calmer()
	j().fiche["argent"] = 20000
	var s := m.ville.societe
	m.ville.mairie.acheter()
	ok(s.proprietaire == "", "de loin, on n'achète pas")
	await voir_mairie()
	m.actions.interagir("registre", "hauteroche")
	m.ville.mairie.acheter()
	ok(s.proprietaire == "", "sans confiance, ils refusent")
	m.factions.changer(j().ident, "libres", 25)
	var prix := m.ville.mairie.prix(j().ident)
	m.ville.mairie.acheter()
	ok(s.proprietaire == j().ident and j().fiche["argent"] == 20000 - prix, "ville achetée %d %s" % [prix, DB.MONNAIE])
	m.interface._registre.visible = false


func _gestion() -> void:
	print("Gouverner : gérer")
	var s := m.ville.societe
	var g := m.ville.mairie
	g.regler("impot", 1)
	g.regler("portion", 2)
	g.regler("impot", "bidon")
	ok(s.impot == 1 and s.portion == 2, "impôts et rations réglés")
	g.affecter("garde", 10)
	await attendre(1.5)
	ok(m.entites.de_genre("citoyen").filter(func(c): return c.metier == "garde").size() == 10, "dix gardes dans les rues")
	var argent: int = j().fiche["argent"]
	var tresor := s.tresor
	g.tresor(500)
	ok(s.tresor == tresor + 500 and j().fiche["argent"] == argent - 500, "argent versé au trésor")
	g.tresor(-999999)
	ok(s.tresor == 0 and j().fiche["argent"] == argent + tresor, "on ne prend pas plus que le trésor")
	g.tresor(1000)
	m.actions.teleporter(j(), m.ville.coffres[3] + Vector3.UP * 0.2)
	await attendre(0.2)
	vider_sac()
	m.actions.interagir("conteneur", "v:hauteroche:3")
	m.actions.tout_prendre("v:hauteroche:3")
	ok(not m.ville.ennemi_public(j()) and m.factions.dette(j().ident, "libres") == 0, "se servir chez soi n'est pas voler")
	m.actions.fermer_conteneur()
	m.interface.fermer_menu()
	s.deposer("bois", 100)
	s.deposer("ferraille", 40)
	g.construire_defense("pieux")
	ok(s.travaux.get("quoi", "") == "pieux", "les pieux sont en chantier")
	for v in ["factions", "hauteroche"]:
		for r: String in PageRoyaume.RAYONS:
			m.interface.ouvrir_menu("Royaume")
			m.interface.page_royaume._vue = v
			m.interface.page_royaume._rayon = r
			m.interface.page_royaume._hash = 0
			await attendre(0.15)
	ok(m.interface.page_royaume.is_visible_in_tree(), "toutes les pages s'affichent")
	m.interface.fermer_menu()


func _renoncer() -> void:
	print("Gouverner : renoncer")
	var s := m.ville.societe
	var gens := s.gens.size()
	m.ville.mairie.renoncer()
	ok(s.proprietaire == "" and s.voulus.is_empty() and s.gens.size() == gens, "la ville est de nouveau autonome")
	m.ville.mairie.regler("impot", 3)
	ok(s.impot == 2, "on ne lui donne plus d'ordres")


func _conquete() -> void:
	print("Gouverner : conquérir")
	calmer()
	await voir_mairie()
	var g := m.ville.mairie
	g.conquerir()
	ok(m.ville.societe.proprietaire == "", "impossible tant qu'il reste des gardes")
	for c: Citoyen in m.entites.de_genre("citoyen"):
		if c.metier == "garde":
			c.blesser(999.0, j())
	j().fiche["pv"] = 100.0
	ok(m.factions.hostile(j().ident, "libres"), "la faction est furieuse")
	g.conquerir()
	ok(m.ville.societe.proprietaire == j().ident, "sans gardes, la ville tombe")
	ok(not m.ville.ennemi_public(j()) and m.factions.dette(j().ident, "libres") > 1500, "ses habitants obéissent, la dette est énorme")
	ok(m.ville.societe.humeur < 0.4, "ils n'aiment pas leur nouveau maître")


func _gouverner_sauvegarde() -> void:
	print("Gouverner : sauvegarde")
	m.ville.mairie.regler("impot", 0)
	m.ville.societe.defenses = {"archers": 2}
	m.factions._ouvrir_guerre(j().ident, "sables")
	var dette := m.factions.dette(j().ident, "libres")
	await _recharger()
	ok(m.ville.societe.proprietaire == j().ident and m.ville.societe.impot == 0 and m.ville.societe.defenses == {"archers": 2}, "la ville est toujours à moi, réglages compris")
	ok(m.factions.en_guerre(j().ident, "sables") and m.factions.dette(j().ident, "libres") == dette, "guerres et dettes gardées")
	m.enregistrer()
	var s := m._lire(NOM)
	s.erase("factions")
	for f in s["fiches"].values():
		f.erase("relations")
		f.erase("dettes")
	for c in ["tresor", "impot", "humeur", "defenses", "voulus", "travaux", "proprietaire"]:
		s["villes"]["hauteroche"]["societe"].erase(c)
	_reecrire(s)
	await _recharger(false)
	ok(m.local != null and m.ville.societe.tresor == 400 and m.factions.relation(j().ident, "libres") == 0, "partie d'avant les factions : elle se charge")


func _declaration() -> void:
	print("Guerre : déclarer")
	calmer()
	m.factions.declarer_guerre("vase")
	ok(not m.factions.en_guerre(j().ident, "vase"), "sans ville, pas d'armée")
	m.ville.mairie.prendre(j().ident, "Essai.")
	m.factions.declarer_guerre("vase")
	ok(m.factions.en_guerre(j().ident, "vase") and m.factions.relation(j().ident, "vase") == -100, "guerre déclarée")
	j().fiche["argent"] = 0
	m.factions.faire_la_paix("vase")
	ok(m.factions.en_guerre(j().ident, "vase"), "la paix s'achète")


func _vengeance() -> void:
	print("Guerre : ils préviennent, visent, se vengent")
	var f := m.factions
	var g: Dictionary = f.guerres.values()[0]
	g["raid"] = f.heure() + 20.0
	f.venger(j().ident, "vase")
	ok(absf(g["raid"] - f.heure() - 16.0) < 0.1, "un des leurs tombe : ils viendront plus tôt")
	aller(m.ville.plan.centre + Vector3(0, 0, 230))
	await attendre(1.5)
	var villes := 0
	for k in 40:
		g.erase("cible")
		g["raid"] = f.heure() + 1.0
		f._preparer_attaque(g)
		villes += int(g["cible"] == "hauteroche")
	ok(villes > 15 and villes < 37, "ils visent la ville (%d sur 40) ou le joueur" % villes)
	var s := m.ville.societe
	g["cible"] = "hauteroche"
	g["raid"] = f.heure()
	var lignes := s.journal.size()
	f._preparer_attaque(g)
	ok(not g.has("cible") and g["raid"] > f.heure() + 20.0 and (s.journal.size() > lignes or not m.ville.mairie._assaut.is_empty()), "la ville est attaquée : " + s.journal[-1][1])
	m.ville.mairie._assaut = {}
	for e in m.entites.de_genre("soldat"):
		m.entites.retirer(e.eid)
	f._repit[j().ident] = f.heure() + 5.0
	f._attaquer(j().ident, "vase", "")
	ok(m.entites.de_genre("soldat").is_empty(), "juste après une mort, personne ne traque")
	f._repit.clear()
	f._attaquer(j().ident, "vase", "")
	ok(m.entites.de_genre("soldat").size() >= 3, "sinon ils viennent se venger")
	j().mort = true
	f._ranger()
	j().mort = false
	ok(m.entites.de_genre("soldat").is_empty(), "et s'en vont quand le joueur tombe")
	f.pertes("vase", 0)
	g["victoires"] = 0


func _raid() -> void:
	print("Guerre : ils attaquent la ville")
	sans_zombies()
	m.ciel.heure = 10.0
	aller(m.ville.plan.monde(Vector2(0, 9)))
	m.ville.societe.voulus["garde"] = 9
	m.ville.societe._embaucher()
	await attendre(1.5)
	var gens := m.ville.societe.gens.size()
	m.ville.mairie.assaut("vase", 4)
	ok(m.entites.de_genre("soldat").size() == 4, "quatre soldats devant une porte")
	j().en_cage = true         # le joueur regarde sans s'en mêler
	var contact: bool = await jusqua(func(): return m.entites.de_genre("soldat").any(func(e): return e.mort or e.pv < e.pv_max), 40)
	ok(contact, "ils se battent avec les gardes")
	var fini: bool = await jusqua(func(): return m.ville.mairie._assaut.is_empty(), 45)
	j().en_cage = false
	print("    il reste %d soldats, %d habitants sur %d" % [m.entites.de_genre("soldat").filter(func(e): return not e.mort).size(), m.ville.societe.gens.size(), gens])
	for e: Soldat in m.entites.de_genre("soldat"):
		if not e.mort:
			print("    soldat en %s, pv %d, ennemi %s, pas %d/%d, bloqué %.1f" % [m.ville.plan.local(e.global_position), e.pv, e._ennemi, e._pas, e._chemin.size(), e.bloque])
	ok(fini and m.factions.guerres.values()[0]["victoires"] == 1, "l'attaque est repoussée, c'est une victoire")


func _defenses() -> void:
	print("Guerre : structures défensives")
	for e in m.entites.de_genre("soldat"):
		m.entites.retirer(e.eid)
	var g := m.ville.mairie
	m.ville.societe.defenses = {"pieux": 3}
	g.maj()
	aller(g.devant(0, 25.0))
	await attendre(0.3)
	var z := m.entites.creer("zombie", {"type": "rodeur"}, g.devant(0, 4.0)) as Zombie
	z.set_physics_process(false)
	ok(await jusqua(func(): return not is_instance_valid(z) or z.pv < z.pv_max, 3), "les pieux blessent")
	if is_instance_valid(z):
		m.entites.retirer(z.eid)
	m.ville.societe.defenses = {"archers": 3}
	z = m.entites.creer("zombie", {"type": "rodeur"}, g.devant(0, 22.0)) as Zombie
	z.set_physics_process(false)
	ok(await jusqua(func(): return not is_instance_valid(z) or z.pv < z.pv_max, 8), "les archers tirent")
	if is_instance_valid(z):
		m.entites.retirer(z.eid)


func _expedition() -> void:
	print("Guerre : envoyer ses gardes")
	var s := m.ville.societe
	s.voulus["garde"] = 14
	s._embaucher()
	var f := m.factions
	f.envoyer_expedition("vase", "hauteroche", 10)
	ok(s.gardes_presents().size() == s.effectif("garde") - 10, "dix gardes partent")
	await attendre(1.0)
	var adultes := func() -> int: return m.ville._corps.size()
	ok(adultes.call() == s.gens.size() - 10, "on ne les voit plus en ville")
	var x: Dictionary = f.guerres.values()[0]
	x["expedition"]["retour"] = 0.0
	var avant: int = f.etats["vase"]["force"]
	f.battement()
	ok(x["expedition"].is_empty() and f.etats["vase"]["force"] < avant, "ils se battent : %s" % s.journal[-1][1])
	await attendre(1.5)
	ok(s.gens.values().all(func(g): return not g.get("mission", false)) and adultes.call() == s.gens.size(), "les survivants sont rentrés")


func _roi() -> void:
	print("Guerre : soumettre, régner")
	var f := m.factions
	var moi := j().ident
	f.etats["vase"]["force"] = 1
	f.victoire(moi, "vase")
	ok(f.etats["vase"]["soumise"] == moi and not f.en_guerre(moi, "vase"), "la Vase se rend")
	var tresor := m.ville.societe.tresor
	f._nouveau_jour()
	ok(m.ville.societe.tresor == tresor + Factions.TRIBUT, "le tribut tombe chaque jour")
	for autre: String in Factions.FACTIONS:
		if not autre in ["libres", "vase"]:
			f.etats[autre]["soumise"] = moi
	ok(f.verifier_roi(moi) and j().fiche.get("roi", false), "roi du monde")


# ============================================================ Grande carte

func _boite_libre(p: Vector3, rayon := 0.34) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var f := CapsuleShape3D.new()
	f.radius = rayon
	f.height = 1.7
	q.shape = f
	q.transform.origin = p + Vector3.UP * 1.05
	q.collision_mask = 1 | 2
	return m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _grand_monde() -> void:
	print("Grande carte")
	ok(m.grand and m.gen.taille >= 4000.0, "carte de %d m de côté" % m.gen.taille)
	ok(m.villes.size() == 20 + _bourgs(), "quatre villes, seize villages et %d villes ajoutées" % _bourgs())
	ok(m.villes.values().all(func(v): return v.prison.existe() and v.prison.boites.size() > 0), "une prison et une boîte aux lettres partout, sauf : %s" % [m.villes.values().filter(func(v): return not v.prison.existe() or v.prison.boites.is_empty()).map(func(v): return v.plan.nom)])
	for f: String in Factions.FACTIONS:
		ok(m.gen.lieux.filter(func(l): return l.get("faction", "") == f and l["type"] in ["ville", "village"]).size() >= 2, "territoire de la faction « %s »" % f)
	ok(m.gen.grottes.size() == 15 and m.gen.batiments.size() > 100 and m.gen.tours.size() > 5, "%d grottes, %d maisons, %d tours" % [m.gen.grottes.size(), m.gen.batiments.size(), m.gen.tours.size()])
	var milieux := {}
	for k in 3000:
		var p := Vector3(randf_range(-1900, 1900), 0, randf_range(-1900, 1900))
		if m.gen.hauteur(p.x, p.z) > 0.5:
			milieux[m.gen.milieu_en(p.x, p.z)] = true
	m.hordes.maximum = Hordes.NOMBRE
	m.hordes._remplie = false
	m.hordes.battement()
	ok(m.hordes.liste.size() == Hordes.NOMBRE and m.hordes.liste.all(func(h): return m.hordes.passe(h["pos"]) and h["but"] != h["pos"]), "%d hordes en route" % m.hordes.liste.size())
	m.hordes.maximum = 0
	m.hordes.liste.clear()
	ok(milieux.size() == 5, "cinq milieux : %s" % ", ".join(milieux.keys()))
	for id: String in ["blanchecombe", "ocreval", "noiretang", "libres_1", "vase_2"]:
		var v: Ville = m.villes[id]
		m.actions.teleporter(j(), v.plan.monde(Vector2(0, 9), 0.3))
		await attendre(3.0)
		var sol := j().global_position.y - v.plan.centre.y
		ok(absf(sol) < 1.5 and v._corps.size() > 5, "%s : on y arrive, %d habitants dehors" % [v.plan.nom, v._corps.size()])


## Partout où l'on habite : une auberge, une boutique de blobs, et des marchands qui servent vraiment.
func _commerces_partout() -> void:
	print("Commerces")
	m.ciel.heure = 10.0
	calmer()
	sans_zombies()
	j().fiche["pv"] = 100000.0
	var c := m.commerce
	var nombre := {}
	for v: Ville in m.villes.values():
		var manque := []
		m.actions.teleporter(j(), v.plan.monde(Vector2(0, 9), 0.3))
		await attendre(0.8)
		m.ciel.heure = 10.0
		v._placer_tous()
		await attendre(0.4)
		var ouverts := {}
		for x: Citoyen in v._corps.values():
			var g := v.commerce_de(x)
			if g != "":
				ouverts[g] = x
		nombre[v.plan.modele] = nombre.get(v.plan.modele, []) + [ouverts.size() - 1]
		for g: String in ouverts:
			var x: Citoyen = ouverts[g]
			vider_sac()
			j().fiche["argent"] = 5000
			m.actions.teleporter(j(), x.global_position + x.avant() * 1.6 + Vector3.UP * 0.2)
			await attendre(0.1)
			m.actions.interagir("citoyen", x.eid)
			var ui = m.interface.commerce
			if not ui.visible or ui._d["genre"] != g or ui._d["id"] != v.plan.id:
				manque.append(g + " : ne sert pas")
				continue
			# On lui vend, puis on lui achète
			donner("cuir", 2)
			c.vendre(v.plan.id, "cuir", 2)
			if j().fiche["argent"] <= 5000 or Inventaire.compter(j().fiche["inv"], "cuir") > 0:
				manque.append(g + " : n'achète pas")
			var argent: int = j().fiche["argent"]
			if g == "blobs":
				var b: Array = c.blobs_a_vendre(v.plan.id)
				if b.size() < Commerce.BLOBS_EN_VENTE or b.any(func(y): return y.global_position.distance_to(x.global_position) > 5.0):
					manque.append("blobs : cages vides")
				else:
					c.acheter_blob(b[0].eid)
					if b[0].maitre != j().ident:
						manque.append("blobs : achat refusé")
					m.entites.retirer(b[0].eid)
			elif g == "animaux":
				await jusqua(func(): return not c.betes_a_vendre(v.plan.id).is_empty(), 4.0)
				var b: Array = c.betes_a_vendre(v.plan.id)
				if b.is_empty():
					manque.append("animaux : enclos vide")
				else:
					var prix := c.prix_bete(b[0])
					c.acheter_bete(b[0].eid)
					if b[0].maitre != j().ident or j().fiche["argent"] != argent - prix or c.betes_a_vendre(v.plan.id).size() != b.size() - 1:
						manque.append("animaux : achat refusé")
					m.entites.retirer(b[0].eid)
			else:
				var choix := ui._d["objets"].keys().filter(func(o): return Boutiques.vend(g, o) and c.stock(v.plan.id, o) > 0 and o != "cuir") as Array
				if choix.size() < 2:
					manque.append("%s : %d articles" % [g, choix.size()])
				if not choix.is_empty():
					c.acheter(v.plan.id, choix[0], 1)
					if Inventaire.compter(j().fiche["inv"], choix[0]) != 1 or j().fiche["argent"] >= argent:
						manque.append(g + " : ne vend pas " + choix[0])
			ui.fermer()
		for g: String in ["auberge", "blobs"]:
			if not ouverts.has(g):
				manque.append("pas de " + g)
		var lits := 0
		for i in v.plan.terrains.size():
			if v.plan.terrains[i]["type"] == "taverne" and v.etats[i][0] == "habitee":
				lits = Auberges.lits({"repere": v.plan.repere(v.plan.terrains[i]), "plan": v.batiment(i)}).size()
		if lits < 2:
			manque.append("%d lits" % lits)
		# La boutique et l'enclos ne recouvrent ni une maison, ni un champ, ni la prison
		var places := [Rect2(v.plan.enclos - Vector2(2.6, 2.4), Vector2(5.2, 4.8))]
		if v.plan.vend_des_betes():
			places.append(Rect2(v.plan.parc - Boutiques.PARC / 2, Boutiques.PARC))
		for r: Rect2 in places:
			for t in v.plan.terrains:
				if v.plan._emprise(t).intersects(r) or PlanVille.seuil(v.plan._emprise(t), t["rot"]).intersects(r):
					manque.append("sur %s" % t["type"])
			for q: Rect2 in v.plan.champs + [v.plan.cimetiere, v.plan.halle, v.plan.prison]:
				if q.has_area() and q.intersects(r):
					manque.append("sur une place prise %s" % q)
		if not v.prison.existe():
			manque.append("plus de place pour la prison")
		ok(manque.is_empty(), "%s (%s, %d hab.) : %s, %d lits %s" % [v.plan.nom, v.plan.modele, v.societe.population(), ", ".join(ouverts.keys()), lits, manque if not manque.is_empty() else ""])
	ok(nombre["ville"].min() > nombre["village"].max(), "plus de marchands dans les grandes villes : %s" % nombre)


## Une boulangerie posée dans l'éditeur sur la boutique de blobs du refuge, comme dans une partie de Max.
func _refuge_couvert() -> void:
	print("Refuge : un bâtiment posé sur un étal")
	var nom := "essai auto refuge"
	DirAccess.remove_absolute(Monde.chemin(nom))
	var g := GenerateurMonde.new()
	g.version = 4
	g.generer(42)
	g.refuge = Refuge.choisir(g, [])
	var c: Vector3 = g.lieu_id("refuge")["pos"]
	for h: Dictionary in Histoire.HABITANTS:
		if Vector2(g.refuge[h["role"]][0].x - c.x, g.refuge[h["role"]][0].z - c.z).distance_to(h["pos"]) > 0.01:
			ok(false, "%s a bougé sans raison" % h["nom"])
	var r := Retouches.new()
	r.graine = 42
	r.nom = nom
	r.generation = 4
	var p := c + Vector3(-4.4, 0, -13.6)         # là où Léonie tient son étal
	p.y = g.hauteur(p.x, p.z)
	r.objets.append({"genre": "maison", "modele": "boulangerie", "pos": p, "rot": -2.09})
	for tour in 2:
		Reseau.petite_ile = false
		Reseau.carte = r
		Reseau.jouer_solo(nom, 42)
		await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null, 90)
		m = get_tree().current_scene
		m.hordes.maximum = 0
		m.errants.actifs = false
		await attendre(1.0)
		var b: Dictionary = m.gen.batiments.filter(func(x): return x.has("source"))[0]
		ok(b["pos"].distance_to(p) < 0.1 and absf(b["rot"] + 2.09) < 0.001, "la boulangerie n'a pas bougé")
		var murs := Refuge._coins(Rect2(-5.5, -4.7, 11.0, 9.4), Vector2(p.x, p.z), -2.09)
		ok(m.gen.decors.any(func(d): return d["modele"] == "#enclos_blobs") and m.paysage._choses.all(func(x): return x["d"].get("modele", "") != "#enclos_blobs"), "la boutique de Zora n'est plus dessinée, sans décaler les numéros")
		var dedans := []
		for x: Pnj in m.entites.de_genre("pnj"):
			if Geometry2D.is_point_in_polygon(Vector2(x.global_position.x, x.global_position.z), murs):
				dedans.append(x.nom)
		ok(dedans.is_empty(), "aucun habitant dans la boulangerie %s" % [dedans])
		var nour: Pnj = m.entites.de_genre("pnj").filter(func(x): return x.nom == "Nour")[0]
		ok(m.elevage.soigneurs["village"]["pos"].distance_to(nour.global_position) < 1.0, "Nour soigne là où elle est")
		var leonie: Pnj = m.entites.de_genre("pnj").filter(func(x): return x.nom == "Léonie")[0]
		m.actions.teleporter(j(), leonie.global_position + leonie.avant() * 1.8 + Vector3.UP * 0.2)
		await attendre(0.3)
		m.actions.interagir("pnj", leonie.eid)
		ok(m.interface.commerce.visible, "Léonie s'est poussée, et sert")
		m.interface.commerce.fermer()
		m.enregistrer()
		Reseau.retour_menu()
		await attendre(0.5)
	Reseau.carte = null
	DirAccess.remove_absolute(Monde.chemin(nom))


func _commerces_nuit() -> void:
	print("Une nuit à l'auberge")
	for id: String in ["libres_3", "blanchecombe"]:
		var v: Ville = m.villes[id]
		vider_sac()
		calmer()
		m.ciel.heure = 22.0
		m.actions.teleporter(j(), v.plan.monde(Vector2(0, 9), 0.3))
		await attendre(0.8)
		m.ciel.heure = 22.0
		sans_zombies()
		v._placer_tous()
		await attendre(0.3)
		var i: int = range(v.plan.terrains.size()).filter(func(k): return v.plan.terrains[k]["type"] == "taverne" and v.etats[k][0] == "habitee")[0]
		var a := {"repere": v.plan.repere(v.plan.terrains[i]), "plan": v.batiment(i)}
		var lit: Array = Auberges.lits(a)[0]
		m.actions.teleporter(j(), lit[1] + Vector3.UP * 0.1)
		await attendre(0.3)
		var dir: Vector3 = (lit[0] - j().global_position) * Vector3(1, 0, 1)
		ok(m.auberges.cible(j().global_position, dir.normalized(), j()).get("genre", "") == "lit_auberge", "%s : E devant le lit propose d'y passer la nuit" % v.plan.nom)
		var jour := m.ciel.jour
		j().fiche["argent"] = 0
		m.actions.interagir("lit_auberge", id)
		ok(m.ciel.heure > 20.0, "sans argent, pas de lit")
		j().fiche["argent"] = 100
		j().fiche["pv"] = 20.0
		m.actions.interagir("lit_auberge", id)
		ok(m.ciel.jour == jour + 1 and absf(m.ciel.heure - 6.5) < 0.2 and j().fiche["argent"] == 100 - Auberges.PRIX and j().fiche["pv"] > 90.0, "réveil le matin, soigné, %d éclats payés" % (100 - j().fiche["argent"]))
		# Le soir, l'aubergiste sert et loue une chambre
		m.ciel.heure = 22.0
		await attendre(0.5)
		v._placer_tous()
		await attendre(0.3)
		var hote: Array = v._corps.values().filter(func(x): return v.commerce_de(x) == "auberge")
		ok(not hote.is_empty(), "l'aubergiste est à son comptoir le soir")
		if hote.is_empty():
			continue
		m.actions.teleporter(j(), hote[0].global_position + hote[0].avant() * 1.6 + Vector3.UP * 0.1)
		await attendre(0.2)
		m.actions.interagir("citoyen", hote[0].eid)
		ok(m.interface.commerce.visible, "il ouvre sa carte")
		m.actions.interagir("lit_auberge", "comptoir")
		ok(m.ciel.jour == jour + 2 and j().fiche["argent"] == 100 - 2 * Auberges.PRIX, "et loue une chambre")
		m.interface.commerce.fermer()


func _commerces_refuge() -> void:
	print("Au refuge")
	m.ciel.heure = 22.0
	aller(m.lieu("village")["pos"])
	await attendre(1.0)
	sans_zombies()
	for g: String in ["primeur", "boucher", "auberge"]:
		var p: Pnj = m.entites.de_genre("pnj").filter(func(x): return x.donnees.get("genre", "") == g)[0]
		m.actions.teleporter(j(), p.global_position + p.avant() * 1.8 + Vector3.UP * 0.2)
		await attendre(0.2)
		m.actions.interagir("pnj", p.eid)
		ok(m.interface.commerce.visible and m.interface.commerce._d["genre"] == g, "%s : %s" % [p.nom, g])
		if g == "auberge":
			var jour := m.ciel.jour
			j().fiche["argent"] = 50
			m.actions.interagir("lit_auberge", "comptoir")
			ok(m.ciel.jour == jour + 1 and j().fiche["argent"] == 50 - Auberges.PRIX, "Honorine loue un lit")
		m.interface.commerce.fermer()


var blobeur: Blob

## Un blobeur en ville, un coffre du joueur à l'entrée.
func _blober() -> void:
	print("Blober")
	m.ciel.heure = 9.0
	calmer()
	sans_zombies()
	j().fiche["pv"] = 100000.0
	var v := m.ville
	aller(m.lieu("village")["pos"])
	await attendre(0.3)
	blobeur = m.entites.creer("blob", Blob.neuf().merged({"maitre": j().ident}, true), j().global_position + Vector3(1, 0.3, 0)) as Blob
	m.actions.ordonner_blob(blobeur.eid, "blober")
	ok(blobeur.ordre == "suivre", "loin de toute ville, pas de blobage")
	m.actions.teleporter(j(), v.plan.monde(Vector2(0, 9), 0.3))
	blobeur.global_position = j().global_position + Vector3(1, 0.3, 0)
	await attendre(1.0)
	v._placer_tous()
	var g: Vector2 = v.plan.portes[0]["pos"]
	var p := v.plan.monde(g + g.normalized() * 14.0)
	p.y = m.gen.hauteur(p.x, p.z)
	var sid: int = m.structures.poser("coffre", Transform3D(Basis(), p))
	var coffre: Array = m.structures.pieces[sid]["contenu"]
	m.actions.ordonner_blob(blobeur.eid, "blober")
	ok(blobeur.ordre == "blober", "il prend le métier")
	Engine.time_scale = 5.0
	blobeur.client_dans = 0.0
	var pris := await jusqua(func(): m.ciel.heure = 10.0; return m.blobage.scenes.has(blobeur.eid), 900)
	ok(pris, "un passant l'attrape")
	if not pris:
		Engine.time_scale = 1.0
		return
	var s: Dictionary = m.blobage.scenes[blobeur.eid]
	var c: Citoyen = m.entites.liste[s["c"]]
	var lot: int = s["lot"]
	var porte := await jusqua(func(): return s["etape"] == "porte", 20)
	await attendre(1.0)
	ok(porte and blobeur.global_position.distance_to(c.global_position) < 1.2, "il le porte dans ses bras")
	var chemin := [0]
	var avant := [c.global_position]
	var dedans := await jusqua(func():
		if not v._voie_libre(avant[0], c.global_position) and v.batiment_a(c.global_position) < 0:
			chemin[0] += 1
		avant[0] = c.global_position
		return s["etape"] == "dedans", 200)
	ok(dedans and v.batiment_a(c.global_position) == lot and v.batiment_a(blobeur.global_position) == lot, "ils sont dans la maison")
	ok(chemin[0] == 0, "sans traverser de mur")
	ok(v.verrous.has(lot) and not c.visible and not blobeur.visible, "porte verrouillée, et on ne voit ni l'un ni l'autre")
	m.actions.teleporter(j(), v.portes[lot]["centre"] + (v.portes[lot]["centre"] - v.plan.repere(v.plan.terrains[lot]).origin).normalized() * 1.5 + Vector3.UP * 0.2)
	m.actions.interagir("porte_ville", "%s:%d" % [v.plan.id, lot])
	ok(not v.portes[lot]["ouverte"], "le joueur ne peut pas l'ouvrir")
	ok(v._dans_lieu(lot, ["travail", "debout", "assis"], c).is_empty(), "aucun habitant n'y entre")
	ok(m.blobage.pour_invite().any(func(e): return e[0] == blobeur.eid), "un invité qui arrive le saura")
	blobeur.blesser(30.0, j())
	ok(m.blobage.scenes.has(blobeur.eid), "rien ne les dérange")
	ok(await jusqua(func(): return not m.blobage.scenes.has(blobeur.eid), 60), "c'est fini")
	ok(c.visible and blobeur.visible and not v.verrous.has(lot) and c.sort == "routine", "tous deux ressortent, la porte est rouverte")
	ok(await jusqua(func(): return c.global_position.distance_to(avant[0]) > 3.0 or c.but.has("activite"), 40), "l'habitant reprend sa journée")
	ok(Inventaire.compter(blobeur.contenu, "eclats") >= Blobage.PAIE[0], "le blob est payé (%d)" % Inventaire.compter(blobeur.contenu, "eclats"))
	blobeur.client_dans = 500.0
	ok(await jusqua(func(): return Inventaire.compter(coffre, "eclats") > 0, 400), "il range sa paie dans le coffre du joueur, hors des murs")
	Engine.time_scale = 1.0
	m.actions.teleporter(j(), p + Vector3(1.5, 0.3, 0))
	await attendre(0.2)
	var argent: int = j().fiche["argent"]
	var n := Inventaire.compter(coffre, "eclats")
	m.actions.tout_prendre("s:%d" % sid)
	ok(j().fiche["argent"] == argent + n and Inventaire.compter(j().fiche["inv"], "eclats") == 0, "pris dans le coffre, ils vont dans la bourse")
	ok(await _reprendre_scene(), "il retourne en ville et retrouve un client")
	var e: Dictionary = blobeur.exporter()
	ok(e["ordre"] == "blober", "le métier est sauvegardé")


## Remet le blobeur au travail, joueur en ville, jusqu'à ce qu'on l'emporte.
func _reprendre_scene() -> bool:
	m.actions.teleporter(j(), m.ville.plan.monde(Vector2(0, 9), 0.3))
	blobeur.client_dans = 0.0
	Engine.time_scale = 5.0
	var r := await jusqua(func():
		m.ciel.heure = 10.0
		blobeur.client_dans = minf(blobeur.client_dans, 1.0)
		return m.blobage.scenes.has(blobeur.eid) and m.blobage.scenes[blobeur.eid]["etape"] == "porte", 900)
	Engine.time_scale = 1.0
	return r


func _blober_derange() -> void:
	print("Blobage dérangé")
	if not m.blobage.scenes.has(blobeur.eid):
		ok(await _reprendre_scene(), "un client")
	var c: Citoyen = m.entites.liste[m.blobage.scenes[blobeur.eid]["c"]]
	c.fuir()
	await attendre(0.2)
	ok(not m.blobage.scenes.has(blobeur.eid) and c.sort == "fuite" and not c.porte_blob, "un danger : il lâche le blob et s'enfuit")
	ok(blobeur.global_position.y < m.ville.sol(blobeur.global_position) + 0.4, "le blob retombe sur ses pieds")
	c.sort = "routine"
	m.blobage._dates.clear()
	ok(await _reprendre_scene(), "un autre client")
	blobeur.blesser(20.0, j())
	ok(not m.blobage.scenes.has(blobeur.eid) and blobeur.etat == "vole", "on frappe le blob : il s'envole, le client renonce")
	await attendre(2.5)
	m.blobage._dates.clear()
	ok(await _reprendre_scene(), "encore un client")
	Engine.time_scale = 5.0
	var s: Dictionary = m.blobage.scenes[blobeur.eid]
	if await jusqua(func(): return s["etape"] == "dedans" or not m.blobage.scenes.has(blobeur.eid), 200) and s["etape"] == "dedans":
		m.ville.forcer_porte(s["lot"], m.ville.plan.centre)
		await attendre(0.3)
		ok(not m.blobage.scenes.has(blobeur.eid) and not m.ville.verrous.has(s["lot"]), "porte forcée : tout s'arrête, sans explication")
	Engine.time_scale = 1.0
	m.actions.ordonner_blob(blobeur.eid, "suivre")
	ok(blobeur.ordre == "suivre", "on peut le rappeler")


## Les blobs de la ville : nombreux, dans les rues, certains au travail, et rien de tout cela dans la sauvegarde.
func _blobs_de_ville() -> void:
	print("Blobs des villes")
	var v := m.ville
	m.actions.ordonner_blob(blobeur.eid, "suivre")
	m.actions.teleporter(j(), v.plan.monde(Vector2(0, 9), 0.3))
	m.ciel.heure = 9.5
	v._placer_tous()
	var eux := func(): return m.entites.blobs_de("@" + v.plan.id)
	ok(await jusqua(func(): return eux.call().size() == Blobage.DE_VILLE["ville"][0], 20), "%d blobs vivent en ville" % eux.call().size())
	ok(eux.call().filter(func(b): return b.ordre == "blober").size() == Blobage.DE_VILLE["ville"][1], "dont %d qui blobent" % Blobage.DE_VILLE["ville"][1])
	m.blobage._dates.clear()
	var vues := {}
	var avant := {}
	var traverse := [0]
	var bouge := {}
	Engine.time_scale = 4.0
	var t := 0.0
	while t < 180.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		m.ciel.heure = 9.5
		for b: Blob in eux.call():
			if m.blobage.scenes.has(b.eid) and m.blobage.scenes[b.eid]["etape"] == "dedans":
				vues["%d %d" % [b.eid, m.blobage.scenes[b.eid]["c"]]] = true
			if not m.blobage.scenes.has(b.eid):
				var p := b.global_position
				if avant.has(b.eid) and avant[b.eid].distance_to(p) > 0.01:
					bouge[b.eid] = true
					if avant[b.eid].distance_to(p) < 0.5 and not v._voie_libre(avant[b.eid], p):
						traverse[0] += 1
						print("  mur : ", v.plan.local(avant[b.eid]), " -> ", v.plan.local(p), " y ", p.y, " ", b.ordre)
				avant[b.eid] = p
			else:
				avant.erase(b.eid)
	Engine.time_scale = 1.0
	ok(vues.size() >= 3, "en 3 minutes, %d habitants ont emmené un blob" % vues.size())
	ok(bouge.size() >= 15 and traverse[0] == 0, "%d se promènent, sans traverser un mur (%d)" % [bouge.size(), traverse[0]])
	var x: Blob = eux.call().filter(func(b): return not m.blobage.scenes.has(b.eid))[0]
	x.blesser(20.0, j())
	ok(x.etat == "vole", "on peut les bousculer")
	m.actions.interagir("blob", x.eid)
	m.actions.ordonner_blob(x.eid, "suivre")
	ok(x.de_ville(), "mais pas leur donner d'ordre")
	# Le joueur va blober : on parle, on choisit, tout se brouille, et rien n'est expliqué
	var ui := m.interface
	var y: Blob = eux.call().filter(func(b): return b.ordre == "blober" and not m.blobage.scenes.has(b.eid))[0]
	y.client_dans = 60.0
	y.prendre_chemin(PackedVector3Array())
	m.actions.teleporter(j(), y.global_position + Vector3(1.2, 0.2, 0))
	await attendre(0.2)
	j().fiche["argent"] = 50
	m.actions.interagir("blob", y.eid)
	ok(ui._dialogue.visible and ui._reponses.size() == 3, "un dialogue s'ouvre : %s" % [ui._reponses])
	ui._repondre(1)
	ok(ui._dialogue.visible and ui._reponses.size() == 2, "« C'est quoi, blober ? » n'avance à rien")
	ui._repondre(0)
	ok(ui._reponses == Textes.boutons("Toi et le blob : boutons du choix"), "puis il faut choisir : %s" % [ui._reponses])
	ui._repondre(2)
	ok(j().fiche["argent"] == 50 - Blobage.PRIX and ui.occupe(), "payé %d éclats, tout devient flou" % Blobage.PRIX)
	ok(await jusqua(func(): return ui._dialogue.visible, 9), "le récit : « %s »" % ui._dialogue_txt.text)
	for k in 8:
		ui._dialogue_suivant()
	await attendre(1.5)
	ok(not ui.occupe(), "et on rejoue")
	aller(m.lieu("village")["pos"])
	ok(await jusqua(func(): return eux.call().is_empty(), 5) and v.verrous.is_empty(), "loin de la ville, ils n'existent plus")


func _blober_loin() -> void:
	print("Blober sans témoin")
	m.actions.ordonner_blob(blobeur.eid, "blober")
	aller(m.lieu("village")["pos"])
	await attendre(1.5)
	m.ciel.heure = 11.0
	blobeur.a_ranger = -1
	blobeur.contenu = Inventaire.vide(Blob.TAILLE_SAC)
	blobeur.client_dans = 0.5
	var coffres := func(): return m.structures.pieces.values().filter(func(x): return x.has("contenu")).map(func(x): return Inventaire.compter(x["contenu"], "eclats")).reduce(func(a, b): return a + b, 0)
	var avant: int = coffres.call()
	await jusqua(func(): return coffres.call() > avant, 20)
	ok(not m.ville._eveillee and coffres.call() > avant, "joueur loin de la ville : la paie arrive quand même au coffre")


## Chaque genre de maison : la porte s'ouvre et laisse passer.
func _grand_entrer() -> void:
	print("Maisons du monde")
	var vus := {}
	for b: Dictionary in m.gen.batiments:
		var type: String = b["t"]["type"]
		if vus.has(type):
			continue
		var plan := Batiment.creer(b["t"])
		var t := Transform3D(Basis(Vector3.UP, b["rot"]), b["pos"])
		m.actions.teleporter(j(), t * Vector3(plan.porte.x, 0.4, plan.p / 2 + 1.6))
		await attendre(1.6)
		var passe := true
		for k in 9:
			var q := t * Vector3(plan.porte.x, Batiment.SOL + 0.05, plan.p / 2 + 0.8 - k * 0.25)
			passe = passe and _boite_libre(q, 0.3)
		vus[type] = passe
	for type: String in vus:
		ok(vus[type], "%s : on entre" % type)
	# Une tour de la ville morte : on monte l'escalier
	var tour: Dictionary = m.gen.tours[0]
	var tt := Transform3D(Basis(Vector3.UP, tour["rot"]), tour["pos"])
	m.actions.teleporter(j(), tt * Vector3(-Tour.L / 2 + 1.0, 0.4, -Tour.P / 2 + 1.2))
	await attendre(1.0)
	var y := j().global_position.y
	var vers := tt.basis * Vector3.RIGHT
	j().lacet = atan2(-vers.x, -vers.z)
	Input.action_press("avant")
	await attendre(2.6)
	Input.action_release("avant")
	ok(j().global_position.y - y > 2.5, "escalier d'une tour gravi (%.1f m)" % (j().global_position.y - y))


func _grand_grottes() -> void:
	print("Grottes")
	for l: Dictionary in m.gen.grottes:
		var g: PlanGrotte = l["plan"]
		m.actions.teleporter(j(), g.monde(Vector2(0, 58), 1.0))
		await attendre(0.5)
		var bouche := 0
		var pas := 0
		for t: Array in g.tunnels:
			for k in 11:
				var q := g.monde((t[0] as Vector2).lerp(t[1], k / 10.0), 0.0)
				var r := m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.6, q + Vector3.DOWN * 3.0, 1))
				pas += 1
				if r.is_empty() or not _boite_libre(r["position"], 0.4):
					bouche += 1
		ok(bouche <= 2, "%s : couloirs dégagés de l'entrée à l'antre (%d gênes sur %d)" % [l["nom"], bouche, pas])
		if l.has("boss"):
			ok(m.gardien(m.gen.caisses.find_custom(func(c): return c["table"] == "boss" and c["pos"].distance_to(l["pos"]) < 70.0)) != "", "  trésor gardé par %s" % DB.ZOMBIES[l["boss"]]["nom"])


# ============================================================ Lieux et rencontres (voir Remplissage et Annexes)

func _vivants(id: String) -> Array:
	return m.entites.liste.values().filter(func(e): return (e is Zombie or e is Bandit) and not e.mort and e.donnees.get("lieu", "") == id)


func _vie_lieux() -> void:
	print("Lieux de la carte")
	j().fiche["pv_max"] = 1000000.0
	j().fiche["pv"] = 1000000.0
	for t: Array in [["village", 17], ["nid", 10], ["infeste", 14], ["repaire", 8], ["bivouac", 14], ["isole", 70]]:
		ok(m.gen.lieux.filter(func(l): return l["type"] == t[0]).size() == t[1], "%d × %s" % [t[1], t[0]])
	for id: String in ["infeste_0", "repaire_0"]:
		var l := m.lieu_par_id(id)
		aller(l["pos"] + Vector3(l["rayon"] + 30.0, 0, 0))
		await jusqua(func(): return _vivants(id).size() > 4, 8.0)
		await attendre(1.0)
		var gens := _vivants(id)
		ok(gens.size() >= (5 if id == "repaire_0" else 13), "%s : %d occupants" % [l["nom"], gens.size()])
		ok(gens.all(func(e): return e.global_position.y > m.gen.hauteur(e.global_position.x, e.global_position.z) - 1.0), "  debout sur le sol")
	var chef: Bandit = _vivants("repaire_0").filter(func(b): return b.chef)[0]
	chef.blesser(9999.0, j())
	await attendre(0.3)
	ok(m._camps["repaire_0"]["vivants"]["chef_pillard"] == 0, "le chef abattu ne revient pas tout de suite")


func _vie_nid() -> void:
	print("Nid")
	var l := m.lieu_par_id("nid_0")
	var g: PlanGrotte = l["plan"]
	m.actions.teleporter(j(), g.monde(Vector2(0, 58), 1.0))
	await jusqua(func(): return _vivants("nid_0").size() > 10, 8.0)
	await attendre(2.0)
	var n := _vivants("nid_0").size()
	ok(n >= 15 and _vivants("nid_0").all(func(z): return z.global_position.y > g.monde(Vector2.ZERO, 0.0).y - 3.0), "%s : %d zombies, aucun sous le sol" % [l["nom"], n])
	var c: int = m.gen.caisses.find_custom(func(x): return x["table"] == "nid" and x["pos"].distance_to(l["pos"]) < 70.0)
	ok(c >= 0 and not Inventaire.est_vide(m.contenu_caisse(c)), "un beau coffre au fond")


func _vie_services() -> void:
	print("Services des bivouacs")
	var l := m.lieu_par_id("bivouac_0")
	aller(l["pos"] + Vector3(2, 0, 2))
	await jusqua(func(): return m.annexes._presents.has("bivouac_0"), 8.0)
	var gens: Array = m.annexes._presents["bivouac_0"].map(func(i): return m.entites.liste[i])
	ok(gens.size() == 2, "%s et %s au coin du feu" % [gens[0].nom, gens[1].nom])
	var argent: int = j().fiche["argent"]
	var vus := {}
	for essai in 60:
		m.annexes._attente.clear()
		m.annexes._pret.clear()
		m.actions._parler(j(), gens[0])
		var q: Dictionary = m.annexes._attente[j().ident]["service"]
		if vus.has(q["genre"]):
			continue
		vus[q["genre"]] = true
		m.annexes.repondre(0)
		ok(j().fiche["annexes"].size() == 1, "%s, à %d m, %d éclats" % [q["titre"], q["ou"].distance_to(l["pos"]), q["gain"]])
		var but := m.lieu_par_id(q["cible"])
		match q["genre"]:
			"nettoyer", "chef":
				m.actions.teleporter(j(), but["plan"].monde(Vector2(0, 58), 1.0) if but.has("plan") else but["pos"] + Vector3(20, 2, 0))
				await jusqua(func(): return _vivants(q["cible"]).size() > 4, 8.0)
				for e in _vivants(q["cible"]):
					e.blesser(99999.0, j())
				await attendre(2.3)
			"souvenir":
				aller(but["pos"] + Vector3(3, 0, 0))
				await attendre(2.5)
				var s = m.entites.liste.get(m.annexes._objets.get(j().ident, 0))
				ok(s is Sac and s.global_position.distance_to(but["pos"]) < but["rayon"] * 1.5, "  le souvenir est là-bas")
				donner("souvenir", 1)
				await attendre(2.3)
			"colis", "escorte":
				aller(but["pos"])
				if q["genre"] == "escorte":
					m.annexes._protege(j(), q).global_position = j().global_position + Vector3(2, 1, 0)
				await attendre(2.5)
		if q["genre"] in ["nettoyer", "chef", "souvenir"]:
			ok(q["fini"] and q["ou"] == q["retour"], "  accompli, il faut revenir le dire")
			aller(l["pos"] + Vector3(2, 0, 2))
			await attendre(2.5)
			gens = m.annexes._presents["bivouac_0"].map(func(i): return m.entites.liste[i])
			m.actions._parler(j(), gens[0])
		ok(j().fiche["annexes"].is_empty() and j().fiche["argent"] > argent and Inventaire.compter(j().fiche["inv"], q["genre"]) == 0 if q["genre"] in ["souvenir", "colis"] else j().fiche["annexes"].is_empty() and j().fiche["argent"] > argent, "  payé")
		argent = j().fiche["argent"]
		vider_sac()
		aller(l["pos"] + Vector3(2, 0, 2))
		await attendre(2.5)
		gens = m.annexes._presents["bivouac_0"].map(func(i): return m.entites.liste[i])
	ok(vus.size() == 5, "cinq sortes de services : %s" % ", ".join(vus.keys()))
	m.actions._parler(j(), gens[1])
	ok(j().fiche.get("reperes", []).size() == 1, "l'autre voyageur montre un lieu : %s" % ", ".join(j().fiche.get("reperes", [])))


## Un coin de nature, loin de tout.
func _groupe(genre: String, distance: float) -> Dictionary:
	sans_zombies()
	sans_fauves()
	for c in m.convois.liste:
		m.convois.dissoudre(c)
	m.convois.liste.clear()
	for essai in 40:
		var i := m.convois._tirer_route()
		var r: PackedVector3Array = m.gen.routes[i]
		var k := randi_range(30, r.size() - 40)
		if range(k - 25, k + 35).all(func(x): return m.convois.passe(genre, r[x]) and not m.zone_sure(r[x]) and r[x].y > 1.5):
			var c := m.convois.ajouter(genre, i, k, 1, 4)
			var cote := (r[k + 1] - r[k]).cross(Vector3.UP).normalized()
			aller(r[k] + cote * distance)
			await attendre(1.0)
			sans_zombies()
			m.convois._avancer(c, 2.0)
			return c
	return {}


func _tourner(c: Dictionary, s: float) -> void:
	for i in int(s / 2.0):
		await attendre(2.0)
		if c in m.convois.liste:
			m.convois._avancer(c, 2.0)


func _convois_route() -> void:
	print("Groupes sur les chemins")
	j().fiche["pv_max"] = 1000000.0
	j().fiche["pv"] = 1000000.0
	m.convois.actifs = true
	m.convois._remplie = false
	m.convois.battement()
	m.convois.actifs = false
	ok(m.convois.liste.size() == Convois.VOYAGEURS + Convois.BRIGANDS, "%d groupes en route" % m.convois.liste.size())
	var avant := m.convois.liste.map(func(c): return c["pos"])
	for i in 60:
		for c in m.convois.liste:
			m.convois._avancer(c, 2.0)
	var bouge := range(avant.size()).filter(func(i): return m.convois.liste[i]["pos"].distance_to(avant[i]) > 40.0).size()
	ok(bouge > avant.size() * 0.7, "%d ont avancé en deux minutes" % bouge)
	ok(m.convois.liste.all(func(c): return m.gen.route_en(c["pos"].x, c["pos"].z) > 0.3), "tous sur un chemin")
	var s := m.convois.exporter()
	m.convois.importer(bytes_to_var(var_to_bytes(s)))
	ok(m.convois.exporter() == s, "ils sont sauvegardés")
	var c := await _groupe("voyageurs", 12.0)
	var gens: Array = m.convois._gens(c)
	ok(gens.size() == 4 and gens.all(func(e): return e is Voyageur and e.paisible()), "quatre voyageurs : %s" % ", ".join(gens.map(func(e): return e.nom)))
	var p0: Vector3 = gens[0].global_position
	await _tourner(c, 14.0)
	ok(gens[0].global_position.distance_to(p0) > 9.0 and gens.all(func(e): return e._a_plat(c["pos"]) < Convois.TRAINE), "ils marchent ensemble (%.0f m)" % gens[0].global_position.distance_to(p0))
	ok(gens.all(func(e): return e._ennemi == null), "ils ne nous veulent rien")
	aller(gens[0].global_position + Vector3(1.5, 0, 0))
	m.actions.interagir("voyageur", gens[0].eid)
	ok(gens[0].ecoute() and m.interface._dialogue.visible, "on peut leur parler")
	m.interface._dialogue.visible = false
	m.assommades.assommer(gens[0])
	await attendre(0.5)
	ok(gens[0].etat == "mort" and gens[0].assomme > 0.0 and gens[0].poches != null, "assommé en pleine conversation, il reste au sol")
	m.assommades.reveiller(gens[0])
	gens[1].blesser(1.0, j())
	ok(gens[0].paisible(), "un coup malheureux passe")
	gens[1].blesser(1.0, j())
	ok(gens.all(func(e): return not e.paisible() and e.hait(j())), "au deuxième, tous se fâchent")


func _convois_horde() -> void:
	print("Une horde contre des voyageurs")
	var c := await _groupe("voyageurs", 30.0)
	var gens: Array = m.convois._gens(c)
	j().en_cage = true
	var h := m.hordes.ajouter(c["pos"] + (j().global_position - c["pos"]).normalized() * -45.0, 7)
	m.hordes._avancer(h, 2.0)
	var pv: float = gens.reduce(func(t, e): return t + e.pv, 0.0)
	for i in 30:
		await attendre(1.0)
		m.hordes._avancer(h, 1.0)
		m.convois._avancer(c, 1.0)
		if gens.any(func(e): return not is_instance_valid(e) or e.mort) or h["n"] < 7:
			break
	ok(h["n"] < 7 or gens.any(func(e): return not is_instance_valid(e) or e.mort), "elle les trouve et on se bat : %d zombies sur 7, %d voyageurs sur 4" % [h["n"], m.convois._gens(c).size()])
	j().en_cage = false
	c["combat"] = m.temps_jeu
	var argent: int = j().fiche["argent"]
	for i in h["ids"]:
		if m.entites.liste.has(i):
			m.entites.liste[i].blesser(9999.0, j())
	m.hordes.liste.clear()
	if not m.convois._gens(c).is_empty():
		sans_zombies()
		await _tourner(c, 10.0)
		ok(j().fiche["argent"] > argent, "ceux qu'on a aidés remercient")


func _convois_brigands() -> void:
	print("Brigands")
	var c := await _groupe("brigands", 14.0)
	ok(m.convois._gens(c).size() == 4 and m.convois._gens(c)[0] is Bandit, "quatre brigands")
	var pv: float = j().fiche["pv"]
	ok(await jusqua(func(): return j().fiche["pv"] < pv - 5.0, 14.0), "ils attaquent le joueur")
	j().en_cage = true
	var b: Bandit = m.convois._gens(c)[0]
	var z := m.entites.creer("zombie", {"type": "rodeur", "rencontre": true}, b.global_position + Vector3(6, 0.3, 0)) as Zombie
	ok(await jusqua(func(): return not is_instance_valid(z) or z.mort or z.pv < z.pv_max or b.pv < b.pv_max, 12.0), "zombies et brigands se battent")
	j().en_cage = false


func _convois_tues() -> void:
	print("Un groupe tué ne revient pas")
	for genre: String in ["brigands", "voyageurs"]:
		var c := await _groupe(genre, 20.0)
		var route: Vector3 = c["pos"]
		for i: int in c["ids"].duplicate():
			m.entites.liste[i].blesser(9999.0, null)
		m.convois.actifs = true
		var autour := func() -> int: return m.entites.liste.values().filter(func(e): return not e.mort and (e is Bandit or e is Voyageur) and not e.donnees.has("lieu") and not e.donnees.has("cache") and e.global_position.distance_to(route) < 200.0).size()
		var vus := 0
		for i in 8:
			await attendre(1.0)
			vus = maxi(vus, autour.call())
		for e in m.entites.liste.values():
			if not e.mort and (e is Bandit or e is Voyageur) and e.global_position.distance_to(route) < 200.0:
				print("    voisin : ", e.genre if "genre" in e else e.get_class(), " lieu ", e.donnees.get("lieu", "aucun"), " à ", roundi(e.global_position.distance_to(route)), " m")
		ok(vus == 0 and not c in m.convois.liste, "%s : personne ne réapparaît (%d)" % [genre, vus])
		m.convois.actifs = false
		ok(m.convois._releves.filter(func(r): return r["genre"] == genre and r["date"] > m.convois._date() + 1.9).size() > 0, "%s : la relève n'est prévue que dans deux jours de jeu ou plus" % genre)
	var s := m.convois.exporter()
	m.convois.importer(bytes_to_var(var_to_bytes(s)))
	ok(m.convois.exporter() == s and not m.convois._releves.is_empty(), "la sauvegarde retient les groupes perdus")
	var id := ""
	for l in m._repaires():
		if l["type"] == "repaire":
			id = l["id"]
	aller(m.lieu_par_id(id)["pos"] + Vector3(30, 0, 0))
	await attendre(2.5)
	m._camps[id]["jour"] = m.ciel.jour - 10
	var gens := m.entites.de_genre("bandit").filter(func(b): return b.donnees.get("lieu", "") == id)
	for b in gens:
		b.blesser(9999.0, null)
	_nature_libre()
	await attendre(2.5)
	m._peupler_camps()
	ok(gens.size() > 0 and m._camps[id]["vivants"].values().all(func(n): return n == 0), "un repaire vidé reste vide (%d pillards tués)" % gens.size())


func _convois_reveil() -> void:
	print("Réveil près d'un chemin")
	var c := await _groupe("brigands", 20.0)
	var ids: Array = c["ids"].duplicate()
	m.degager(j(), j().global_position)
	await attendre(0.3)
	ok(ids.all(func(i): return not m.entites.liste.has(i)) and m.convois.liste.all(func(x): return x["pos"].distance_to(j().global_position) > 200.0), "les brigands sont partis loin")


## Les événements au hasard : alcool, passants, arène, brigands et raids qu'on paie.
func _alcool() -> void:
	print("Alcool")
	var f := j().fiche
	var servent := m.villes.keys().filter(func(v): return Boutiques.arrivage("auberge", v, "libres", m.villes[v].plan.modele == "ville").has("biere"))
	ok(servent.size() > 4 and servent.size() < m.villes.size(), "%d villes sur %d servent de l'alcool" % [servent.size(), m.villes.size()])
	ok(m.commerce.marches[servent[0]]["stock"].get("gnole", 0) > 0, "il y en a en stock")
	donner("biere", 5)
	for i in 4:
		m.actions.utiliser(_case("biere"))
	ok(absf(f["ivresse"] - 0.84) < 0.02, "quatre bières : ivre à %.2f" % f["ivresse"])
	f["faim"] = 80.0
	m.actions.utiliser(_case("biere"))
	ok(f["ivresse"] < 0.6 and f["faim"] < 75.0, "la cinquième ressort")
	await attendre(2.0)
	f["ivresse"] = 0.0


func _aller_en_ville() -> Ville:
	var v := m.ville
	m.ciel.heure = 17.0
	aller(v.plan.monde(Vector2(0, 9)))
	await jusqua(func(): return v.dressee == 2 and v._presente and v._file.is_empty(), 40)
	calmer()
	return v


func _passant(genre: String, v: Ville) -> Passant:
	for s in m.evenements.scenes.duplicate():
		m.evenements._retirer(s, m.entites.liste[s["eid"]])
	for essai in 30:
		if m.evenements.provoquer(j(), v, genre):
			break
		await attendre(0.5)
	if m.evenements.scenes.is_empty():
		return null
	var e: Passant = m.entites.liste[m.evenements.scenes[-1]["eid"]]
	await attendre(0.4)
	aller(e.global_position + Vector3(1.2, 0, 0))
	await attendre(0.3)
	return e


func _passants() -> void:
	print("Passants en ville")
	var v := await _aller_en_ville()
	var f := j().fiche
	f["argent"] = 100
	var e := await _passant("sdf", v)
	ok(e != null, "un sans-abri est là")
	m.convois.parler(j(), e)
	ok(m.interface._dialogue.visible and m.interface._reponses.size() == 4, "il demande une pièce, quatre réponses")
	m.interface._repondre(2)
	ok(f["argent"] == 96 and f["demi"], "3,50 : un demi-éclat rendu")
	m.interface._dialogue.visible = false
	e = await _passant("sdf", v)
	m.convois.parler(j(), e)
	m.interface._repondre(2)
	ok(f["argent"] == 93 and not f["demi"], "deux fois 3,50 font 7")
	m.interface._dialogue.visible = false
	e = await _passant("tournee", v)
	ok(e != null and v.plan.terrains[v.batiment_a(e.global_position)]["type"] == "taverne", "un fêtard est dans l'auberge")
	var serre := m.evenements._serre(v)
	ok(not serre.is_empty() and v.plan.terrains[v.batiment_a(serre["pos"])]["type"] == "taverne", "auberge pleine : il se serre")
	f["ivresse"] = 0.0
	m.convois.parler(j(), e)
	var verres := 0
	while verres < 6 and m.evenements.scenes[-1]["etat"] == "attend" and m.interface._dialogue.visible:
		m.interface._repondre(0)
		verres += 1
		await attendre(2.0)
	ok(verres == 4 and f["argent"] == 93, "%d verres offerts, puis tout ressort" % verres)
	await attendre(3.0)
	ok(m.evenements.scenes[-1]["etat"] == "part", "il s'en va")
	f["ivresse"] = 0.0
	var n := [0]
	for c in v._corps.values():
		if c.etat != "dort":
			m.evenements._suite[j().ident] = {}
			m.evenements.insulter(c, j())
			n[0] += 1
			break
	ok(n[0] == 1 and m.evenements._dites.size() == 1, "un habitant insulte : %s" % m.evenements._dites[0])


func _arene() -> void:
	print("Arène")
	var v := await _aller_en_ville()
	var f := j().fiche
	f["pv"] = f["pv_max"]
	donner("machette", 1)
	en_main("machette")
	var e := await _passant("ivrogne", v)
	var ici := j().global_position
	m.convois.parler(j(), e)
	m.interface._repondre(0)
	ok(await jusqua(func(): return m.arenes.en(j().global_position), 8), "emmené dans l'arène")
	ok(m.garage.position_sure(j()).distance_to(ici) < 1.0, "la sauvegarde garde sa place en ville")
	var c: Dictionary = m.arenes.combats[j().ident]
	ok(await jusqua(func(): return c["etat"] == "combat", 15), "le combat commence")
	ok(j().objet_main == "" and j().is_on_floor(), "à mains nues, sur la piste")
	var pv: float = f["pv"]
	ok(await jusqua(func(): return f["pv"] < pv, 15), "l'ivrogne frappe")
	ok(e.global_position.distance_to(m.arenes.centre(c["k"])) < 9.0, "il est sur la piste")
	f["argent"] = 0
	for i in 12:
		if is_instance_valid(e):
			e.blesser(7.0, j())
	ok(e.vaincu and not e.mort, "il s'avoue vaincu sans mourir")
	ok(await jusqua(func(): return not m.arenes.combats.has(j().ident), 15), "le combat se termine")
	ok(j().global_position.distance_to(ici) < 3.0 and f["argent"] == c["gain"] and j().objet_main == "machette", "ramené en ville avec ses gains (%d) et sa machette" % f["argent"])
	await _aller_en_ville()
	var avant: int = f["argent"]
	m.arenes.lancer(j(), "zombies", 100, "katana", 4)
	c = m.arenes.combats[j().ident]
	await jusqua(func(): return c["etat"] == "combat", 20)
	var zs: Array = c["ids"].map(func(i): return m.entites.liste[i])
	ok(zs.size() == 4 and j().objet_main == "katana", "quatre zombies, un katana prêté")
	f["pv"] = f["pv_max"]
	ok(await jusqua(func(): return f["pv"] < f["pv_max"] - 1.0, 20), "les zombies attaquent")
	ok(zs.all(func(z): return z.global_position.y > Arenes.SOL - 0.5), "aucun ne tombe")
	donner("katana", 1)
	m.actions.user_arme(j(), "katana")
	ok(Inventaire.etat(j().fiche["inv"][_case("katana")]) == 1.0, "l'arme prêtée n'use pas la sienne")
	for z in zs:
		z.blesser(9999.0, j())
	await jusqua(func(): return not m.arenes.combats.has(j().ident), 15)
	ok(f["argent"] == avant + c["gain"], "les gains du défi sont versés")
	m.arenes.lancer(j(), "zombies", 100, "", 2)
	c = m.arenes.combats[j().ident]
	await jusqua(func(): return c["etat"] == "combat", 20)
	var argent: int = f["argent"]
	j().blesser(9999.0, null)
	ok(not j().mort and f["pv"] > 1.0, "au tapis, mais vivant")
	await jusqua(func(): return not m.arenes.combats.has(j().ident), 15)
	ok(not m.arenes.en(j().global_position) and f["argent"] == argent and c["ids"].is_empty(), "ramené en ville, sans gain")


func _pnj(cle: String) -> Pnj:
	for p: Pnj in m.entites.de_genre("pnj"):
		if p.donnees.get("cle", "") == cle and not p.mort:
			return p
	return null


func _regrets_mado() -> void:
	print("Tuer Mado, puis la ressusciter")
	sans_zombies()
	var mado := _pnj("refuge:mado")
	var nour := _pnj("refuge:nour")
	var place := mado.global_position
	ok(m.combat.intouchable(nour, j()) and not m.combat.intouchable(mado, j()) and m.combat.intouchable(mado, null), "Mado est tuable, par un joueur seulement ; Nour ne l'est pas")
	aller(mado.global_position + mado.avant() * 1.4)
	await attendre(0.3)
	j().repit = 0.0
	j().fiche["pv"] = j().fiche["pv_max"]
	m.actions._frapper(j(), {}, mado.global_position - j().global_position)
	ok(mado.pv < mado.pv_max and mado.en_colere() and not mado.mort, "un coup de poing la blesse et la fâche")
	ok(await jusqua(func(): return j().fiche["pv"] < j().fiche["pv_max"] - 1.0, 8), "elle se défend")
	m.interface.ouvrir_menu("Sac")
	ok(not m.interface._boutons_onglets["Regrets"].visible, "pas encore d'onglet Regrets")
	m.interface.fermer_menu()
	mado.blesser(999.0, j())
	ok(mado.mort and m.regrets.liste.size() == 1 and m.regrets.liste[0]["genre"] == "principale", "morte : un regret, quête principale")
	ok(m.interface._messages.get_children().any(func(l): return "destiné à donner une quête principale" in l.text), "le message le dit")
	ok("Regrets" in m.interface._objectif.text, "l'objectif renvoie à l'onglet : " + m.interface._objectif.text)
	m.interface.ouvrir_menu("Regrets")
	ok(m.interface._boutons_onglets["Regrets"].visible and m.interface._page_regrets._liste.find_children("*", "Button", true, false).size() == 1, "l'onglet apparaît, avec un bouton")
	m.interface._page_regrets._liste.find_children("*", "Button", true, false)[0].pressed.emit()
	await attendre(0.3)
	m.interface.fermer_menu()
	mado = _pnj("refuge:mado")
	ok(mado != null and mado.global_position.distance_to(place) < 1.0 and m.regrets.liste.is_empty() and m.entites.de_genre("pnj").filter(func(p): return p.nom == "Mado").size() == 1, "elle revient à sa place")
	var q: int = j().fiche["quete"]
	m.actions._parler(j(), mado)
	ok(j().fiche["quete"] == q + 1, "et sa quête se fait")
	m.interface._dialogue.visible = false


func _regrets_bivouac() -> void:
	print("Tuer un voyageur de bivouac")
	var l := m.lieu_par_id("bivouac_0")
	aller(l["pos"] + Vector3(2, 0, 2))
	await jusqua(func(): return m.annexes._presents.has("bivouac_0"), 8.0)
	var p := _pnj("bivouac:bivouac_0")
	m.actions._parler(j(), p)
	m.annexes.repondre(0)
	var q: Dictionary = j().fiche["annexes"][0]
	p.blesser(999.0, j())
	ok(m.regrets.liste.size() == 1 and m.regrets.liste[0]["genre"] == "annexe" and m.regrets.liste[0]["lieu"] == l["nom"], "regret, quête secondaire : " + m.regrets.liste[0]["lieu"])
	aller(l["pos"] + Vector3(500, 0, 0))
	await jusqua(func(): return not m.annexes._presents.has("bivouac_0"), 8.0)
	aller(l["pos"] + Vector3(2, 0, 2))
	await jusqua(func(): return m.annexes._presents.has("bivouac_0"), 8.0)
	ok(_pnj("bivouac:bivouac_0") == null and m.annexes._presents["bivouac_0"].size() == 1, "il ne revient pas tout seul")
	m.regrets.ressusciter("bivouac:bivouac_0")
	p = _pnj("bivouac:bivouac_0")
	ok(p != null and m.regrets.liste.is_empty(), "ressuscité")
	q["fini"] = true
	var argent: int = j().fiche["argent"]
	m.actions._parler(j(), p)
	ok(j().fiche["argent"] == argent + q["gain"] and j().fiche["annexes"].is_empty(), "il paie le service promis")
	m.interface._dialogue.visible = false


func _regrets_demandeur() -> void:
	print("Tuer un demandeur de la route")
	for k in 30:
		_nature_libre()
		await attendre(0.3)
		sans_zombies()
		if m.evenements.heler(j()):
			break
	var s: Dictionary = m.evenements.scenes[-1]
	var e: Passant = m.entites.liste[s["eid"]]
	aller(e.global_position + Vector3(1.3, 0, 0))
	await attendre(0.2)
	s.merge({"objet": "bois", "nb": 3, "gain": 40})
	e.blesser(999.0, j())
	ok(m.regrets.liste.size() == 1 and m.regrets.liste[0]["nom"] == e.nom, "regret : %s, %s" % [e.nom, m.regrets.liste[0]["titre"]])
	await attendre(1.2)
	m.regrets.ressusciter(m.regrets.liste[0]["cle"])
	ok(m.regrets.liste.is_empty() and m.evenements.scenes.size() == 1 and m.regrets.exporter()["liste"].size() == 1, "ressuscité près du joueur, et gardé par la sauvegarde")
	s = m.evenements.scenes[-1]
	var r: Passant = m.entites.liste[s["eid"]]
	ok(r.nom == e.nom and r.global_position.distance_to(j().global_position) < 20.0 and r.paisible(), "la même personne, sans rancune")
	m.evenements._retirer(s, r)
	ok(m.regrets.liste.size() == 1, "reparti sans réponse : de nouveau dans les regrets")
	m.regrets.ressusciter(m.regrets.liste[0]["cle"])
	s = m.evenements.scenes[-1]
	r = m.entites.liste[s["eid"]]
	aller(r.global_position + Vector3(1.3, 0, 0))
	await attendre(0.2)
	vider_sac()
	donner("bois", 3)
	var argent: int = j().fiche["argent"]
	m.convois.parler(j(), r)
	m.interface._repondre(0)
	ok(j().fiche["argent"] == argent + 40, "sa quête se fait")
	r.blesser(999.0, j())
	ok(m.regrets.liste.is_empty(), "quête déjà faite : plus de regret")


func _regrets_sauvegarde() -> void:
	print("Regrets et sauvegarde")
	var p := _pnj("refuge:mado")
	p.blesser(999.0, j())
	m.enregistrer()
	m.quitter()
	await attendre(1.0)
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	ok(_pnj("refuge:mado") == null and m.regrets.liste.size() == 1, "Mado reste morte et dans les regrets")
	m.regrets.ressusciter("refuge:mado")
	ok(_pnj("refuge:mado") != null, "ressuscitée après rechargement")
	m.enregistrer()
	var s := m._lire(NOM)
	s.erase("regrets")
	var f := FileAccess.open(Monde.chemin(NOM), FileAccess.WRITE)
	f.store_var(s)
	f.close()
	Reseau.sauvegarde = ""
	m.quitter()
	await attendre(1.0)
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	ok(m.charge and _pnj("refuge:mado") != null and m.regrets.liste.is_empty(), "une partie d'avant les regrets se charge")


func _quetes_criees() -> void:
	print("Quêtes criées")
	var f := j().fiche
	var vus := {}
	for essai in 14:
		var e: Passant
		for k in 30:
			_nature_libre()
			await attendre(0.3)
			sans_zombies()
			if m.evenements.heler(j()):
				break
		if m.evenements.scenes.is_empty():
			continue
		var s: Dictionary = m.evenements.scenes[-1]
		e = m.entites.liste[s["eid"]]
		if essai == 0:
			ok(await jusqua(func(): return e.global_position.distance_to(j().global_position) < 5.5, 30), "l'inconnu vient vers le joueur")
		aller(e.global_position + Vector3(1.3, 0, 0))
		await attendre(0.2)
		m.convois.parler(j(), e)
		var genre := "objet" if s.has("objet") else "service"
		if genre == "objet" and not vus.has("objet"):
			vider_sac()
			donner(s["objet"], s["nb"])
			var argent: int = f["argent"]
			m.interface._repondre(0)
			ok(f["argent"] == argent + s["gain"] and _compte(s["objet"]) == 0, "%d %s contre %d éclats" % [s["nb"], s["objet"], s["gain"]])
		elif genre == "service" and not vus.has("service"):
			m.interface._repondre(0)
			var q: Dictionary = f["annexes"][-1]
			ok(q["direct"], "service accepté : " + q["titre"])
			if q["genre"] != "colis":
				var argent: int = f["argent"]
				q["fini"] = true
				m.annexes._suivre_services(j())
				ok(f["argent"] > argent and not q in f["annexes"], "prime versée sur place")
			f["annexes"].clear()
		else:
			m.interface._repondre(1)
			if s["etat"] == "colere":
				genre = "colere"
				if not vus.has(genre):
					j().repit = 0.0
					f["pv"] = f["pv_max"]
					ok(await jusqua(func(): return f["pv"] < f["pv_max"] - 1.0, 15), "refuser l'a fâché : il attaque")
		m.interface._dialogue.visible = false
		vus[genre] = true
		for x in m.evenements.scenes.duplicate():
			m.evenements._retirer(x, m.entites.liste[x["eid"]])
		if vus.size() == 3:
			break
	ok(vus.size() == 3, "vus : %s" % ", ".join(vus.keys()))


func _racket() -> void:
	print("Brigands : la bourse ou la vie")
	var f := j().fiche
	for payer in [true, false]:
		f["pv"] = f["pv_max"]
		f["argent"] = 200
		j().repit = 0.0
		var c := await _groupe("brigands", 18.0)
		m.evenements._rackets.clear()
		ok(m.evenements.racketter(j(), c["ids"], c), "ils approchent")
		var r: Dictionary = m.evenements._rackets[j().ident]
		ok(await jusqua(func(): return r["etat"] == "offre", 25), "ils demandent %d éclats" % r["prix"])
		ok(f["pv"] == f["pv_max"] and m.evenements.occupe(c), "sans frapper, le groupe attend")
		m.interface._repondre(0 if payer else 1)
		if payer:
			await attendre(5.0)
			ok(f["argent"] == 200 - r["prix"] and f["pv"] == f["pv_max"] and not m.evenements.occupe(c), "payés, ils laissent tranquille")
			m.entites.liste[c["ids"][0]].blesser(1.0, j())
			ok(r["etat"] == "refus", "les frapper rompt la trêve")
		else:
			ok(await jusqua(func(): return f["pv"] < f["pv_max"] - 1.0, 20), "refus : ils attaquent")
			if f["pv"] >= f["pv_max"] - 1.0:
				for b in c["ids"].map(func(x): return m.entites.liste.get(x)).filter(func(b): return b != null):
					print("    brigand à %.1f m, ennemi %s, hait %s, atteint %s, mort %s" % [b.global_position.distance_to(j().global_position), b._ennemi, b.hait(j()), b.atteint(j()), b.mort])
		m.convois.dissoudre(c)
	m.evenements._rackets.clear()
	f["pv"] = f["pv_max"]


func _raid_paye() -> void:
	print("Raid contre sa ville")
	var v: Ville = m.villes["libres_1"]
	var f := j().fiche
	_nature_libre()
	await attendre(0.5)
	v.societe.proprietaire = j().ident
	v.societe.tresor = 100
	f["argent"] = 2000
	m.evenements.actifs = true
	for i in 40:
		if m.evenements.negocier_raid(j().ident, "givre", v, 4):
			break
	m.evenements.actifs = false
	var r: Dictionary = m.evenements._raids[j().ident]
	m.interface._repondre(0)
	ok(m.evenements._raids.is_empty() and f["argent"] == 2100 - r["prix"] and v.societe.tresor == 0, "payés %d : trésor puis poche" % r["prix"])
	m.evenements._raids[j().ident] = r
	var avant: int = v.societe.journal.size() if "journal" in v.societe else -1
	m.evenements._repondre_raid(j(), 1)
	ok(m.evenements._raids.is_empty() and (avant < 0 or v.societe.journal.size() > avant), "refus : la ville est attaquée")
	v.societe.proprietaire = ""


func _hasard() -> void:
	print("Hasard")
	var f := j().fiche
	f["evts"] = []
	m.evenements._revoir.clear()
	var suite := []
	var genres := Evenements.RETOUR.keys()
	for i in 30:
		var g := m.evenements.tirer(j(), genres)
		if g != "":
			m.evenements._retenir(j(), g)
			suite.append(g)
		m.temps_jeu += 300.0
	ok(suite.size() > 8 and range(2, suite.size()).all(func(i): return suite[i] != suite[i - 1] and suite[i] != suite[i - 2]), "jamais deux fois de suite : %s" % ", ".join(suite))


func _nature_libre() -> void:
	for essai in 200:
		var p := m.gen.depart + Vector3(randf_range(-700, 700), 0, randf_range(-700, 700))
		p.y = m.gen.hauteur(p.x, p.z)
		if p.y > 2.0 and p.y < 60.0 and m.gen._libre(p.x, p.z, 110.0) and not m.zone_sure(p):
			aller(p)
			return


func _rencontre(genre: String) -> Dictionary:
	for essai in 20:
		_nature_libre()
		await attendre(0.6)
		sans_zombies()
		if m.annexes.rencontrer(j(), genre):
			return m.annexes._rencontres[-1]
	return {}


func _vie_appel() -> void:
	print("Vrai appel à l'aide, voyageur")
	var r := await _rencontre("vrai")
	await attendre(4.5)
	ok(r["ids"].size() >= 3, "%d zombies autour de lui" % r["ids"].size())
	for i in r["ids"]:
		m.entites.liste[i].blesser(9999.0, j())
	var s: Survivant = m.entites.liste[r["victime"]]
	aller(s.global_position + Vector3(1.5, 0, 0))
	vider_sac()
	m.recrues.aborder(j(), s)
	ok(not Inventaire.est_vide(j().fiche["inv"]), "il remercie")
	ok(s.maitre == "" and s.rentre, "et part de son côté")
	aller(m.gen.depart)
	await attendre(4.5)
	r = await _rencontre("voyageur")
	s = m.entites.liste[r["victime"]]
	aller(s.global_position + Vector3(1.5, 0, 0))
	var n: int = j().fiche.get("reperes", []).size()
	m.recrues.aborder(j(), s)
	ok(j().fiche["reperes"].size() == n + 1, "le voyageur montre un lieu")


## Une partie commencée avant tout ceci : rien ne bouge, les nouveaux lieux s'ajoutent.
func _vie_ancienne() -> void:
	print("Partie d'avant")
	j().fiche["pv_max"] = 100.0
	j().fiche["pv"] = 100.0
	m.enregistrer()
	var s := m._lire(NOM)
	s["carte"] = 3
	s.erase("annexes")
	s.erase("menagees")
	for id: String in ["libres_3", "libres_4", "givre_3", "givre_4", "sables_3", "sables_4", "vase_3", "vase_4"]:
		s["villes"].erase(id)
		s["commerce"].erase(id)
	for id: String in s["camps"].keys():
		if not (id.begins_with("camp") or id.begins_with("grotte")):
			s["camps"].erase(id)
	# Une base à l'endroit exact où un village mort se poserait
	var v3 := GenerateurMonde.new()
	v3.version = 3
	v3.generer(s["graine"])
	var c: Vector3 = v3.lieu_id("infeste_0")["pos"]
	s["structures"] = [{"sid": 1, "type": "coffre", "t": Transform3D(Basis(), c), "pv": 100.0, "contenu": Inventaire.vide(24)}]
	_reecrire(s)
	await _recharger(false)
	ok(m.gen.version == 3 and m.villes.size() == 20 + _bourgs() and m.gen.grottes.size() == 15, "les nouveaux lieux sont là")
	ok(m.structures.pieces.size() == 1 and m.gen.lieu_id("infeste_0")["pos"].distance_to(c) > 60.0, "le village mort s'est posé à %d m de la base" % m.gen.lieu_id("infeste_0")["pos"].distance_to(c))
	ok(absf(m.gen.hauteur(c.x, c.z) - _hauteur_v2(s, c)) < 0.05, "le sol sous la base n'a pas bougé")
	var avant := m.gen.lieux.map(func(l): return l["pos"])
	m.structures.pieces.clear()
	await _recharger()
	ok(m.gen.lieux.map(func(l): return l["pos"]) == avant, "et tout reste à sa place aux chargements suivants")


func _hauteur_v2(s: Dictionary, c: Vector3) -> float:
	var g := GenerateurMonde.new()
	g.version = 3
	g.remplir = false
	g.eviter = s.get("eviter", [])
	g.generer(s["graine"])
	return g.hauteur(c.x, c.z)


func _grand_boss() -> void:
	print("Combat contre un monstre de grotte")
	var l := m.lieu_par_id("grotte_foret")
	var g: PlanGrotte = l["plan"]
	var coffre: int = m.gen.caisses.find_custom(func(c): return c["table"] == "boss" and c["pos"].distance_to(l["pos"]) < 70.0)
	j().fiche["pv_max"] = 100000.0
	j().fiche["pv"] = 100000.0
	m.actions.teleporter(j(), g.antre() + Vector3(0, 0.5, 5))
	var du_lieu := func(z: Zombie) -> bool: return z.type == l["boss"]
	await jusqua(func(): return m.entites.de_genre("zombie").any(du_lieu), 5.0)
	var boss: Zombie = m.entites.de_genre("zombie").filter(du_lieu)[0]
	ok(boss.type == l["boss"] and boss.pv > 500.0, "%s attend dans son antre" % boss.def["nom"])
	ok(boss._cible == j() or await jusqua(func(): return boss._cible == j(), 6.0), "il attaque")
	var avant := boss.global_position.distance_to(j().global_position)
	await jusqua(func(): return j().fiche["pv"] < 99999.0, 12.0)
	ok(j().fiche["pv"] < 99999.0, "ses coups portent (il était à %.1f m)" % avant)
	var pv: float = j().fiche["pv"]
	boss._onde = 0.0
	await attendre(1.6)
	ok(j().fiche["pv"] <= pv - boss.def["degats"] * 0.8, "le sol tremble et blesse")
	var nb := m.entites.de_genre("zombie").size()
	boss.blesser(boss.pv_max * 0.4, j())
	await attendre(1.5)
	ok(m.entites.de_genre("zombie").size() > nb, "il appelle des renforts")
	aller_exact(m.gen.caisses[coffre]["pos"] + Vector3.UP * 0.3)
	m.actions.interagir("conteneur", "c:%d" % coffre)
	ok(not m._contenus.has(coffre), "le coffre reste scellé")
	boss.blesser(99999.0, j())
	await attendre(0.3)
	ok(not m.boss_vivant("grotte_foret"), "le monstre est vaincu")
	vider_sac()
	aller_exact(m.gen.caisses[coffre]["pos"] + Vector3.UP * 0.3)
	m.actions.interagir("conteneur", "c:%d" % coffre)
	m.actions.tout_prendre("c:%d" % coffre)
	ok(Inventaire.compter(j().fiche["inv"], boss.def["tresor"]) == 1, "son arme est à nous : %s" % DB.OBJETS[boss.def["tresor"]]["nom"])
	m.interface.fermer_menu()
	j().fiche["pv_max"] = 100.0
	j().fiche["pv"] = 100.0


func aller_exact(p: Vector3) -> void:
	m.actions.teleporter(j(), p)


func _grand_mort() -> void:
	print("Mort loin de tout")
	sans_zombies()
	var v: Ville = m.villes["ocreval"]
	aller(v.plan.monde(Vector2(0, 260)))
	await attendre(0.5)
	var camp := m.camp_de(j().global_position)
	m.actions.blesser_joueur(j(), 999.0, null, {})
	await attendre(5.6)
	ok(j().en_cage and j().global_position.distance_to(camp["pos"]) < 45.0, "réveil en cage au camp le plus proche (%s)" % camp["nom"])
	m.crochetage.imposee = 1.0
	m.actions.interagir("cage", j().fiche["prison"])
	ok(not j().en_cage, "cage forcée")


func _grand_sauvegarde() -> void:
	print("Sauvegarde de la grande carte")
	var p := m.gen.depart + Vector3(30, 0, 12)
	aller(p)
	await attendre(0.5)
	var ici := j().global_position
	# Marqueur : un clic droit sur la carte le pose, un second dessus l'ôte
	m.interface.ouvrir_menu("Carte")
	await jusqua(func(): return m.interface.carte._tex != null, 20)
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_RIGHT
	clic.pressed = true
	clic.position = m.interface.carte.size * 0.4
	m.interface.carte._gui_input(clic)
	var pose = m.interface.carte.marqueur
	ok(pose is Vector3 and m.interface.carte._vers(pose).distance_to(clic.position) < 1.0, "marqueur posé là où on clique")
	m.interface.carte._gui_input(clic)
	ok(m.interface.carte.marqueur == null, "un second clic l'ôte")
	m.interface.carte._gui_input(clic)
	m.interface.fermer_menu()
	var t := Time.get_ticks_msec()
	m.enregistrer()
	print("  enregistrée en %d ms" % (Time.get_ticks_msec() - t))
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(0.5)
	ok(m.grand and m.gen.graine == 42, "même grande carte")
	ok(j().global_position.distance_to(ici) < 2.0, "position retrouvée")
	await jusqua(func(): return m.interface.carte.marqueur != null, 3)
	ok(m.interface.carte.marqueur == pose, "marqueur de la carte retrouvé")
	ok(not m.boss_vivant("grotte_foret") and m.boss_vivant("grotte_neige"), "le monstre vaincu ne revient pas tout de suite")
	ok(Inventaire.compter(j().fiche["inv"], "faux") + Inventaire.compter(j().fiche["inv"], "hallebarde") <= 1, "inventaire cohérent")
	# Une partie d'avant la grande carte garde son île
	var f := FileAccess.open(Monde.chemin(NOM), FileAccess.READ)
	var d: Dictionary = f.get_var()
	f.close()
	for c in ["carte", "camps", "factions", "retouches", "villes", "garage", "bagnes"]:
		d.erase(c)
	d["camp"] = {"rodeur": 4, "coureur": 1, "brute": 1}
	d["jour_camp"] = 1
	d["vides"] = {}
	Reseau.retour_menu()
	await attendre(0.5)
	f = FileAccess.open(Monde.chemin(NOM), FileAccess.WRITE)
	f.store_var(d)
	f.close()
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(1.0)
	ok(not m.grand and m.gen.taille < 1100.0, "une ancienne partie garde son île")
	ok(m.garage.vehicules().size() >= 4, "elle reçoit quelques véhicules (%d)" % m.garage.vehicules().size())
	ok(m.entites.de_genre("zombie").size() == 6, "et son camp tel qu'il était (%d)" % m.entites.de_genre("zombie").size())


# ============================================================ Véhicules

## Bande de terrain dégagée et presque plate : [début, direction].
func piste(longueur := 70.0) -> Array:
	var mieux := []
	var note_min := INF
	var hasard := RandomNumberGenerator.new()      # toujours la même piste, pour des essais comparables
	hasard.seed = 7
	for k in 900:
		var p := Vector3(hasard.randf_range(-330, 330), 0, hasard.randf_range(-330, 330))
		var rot := hasard.randf() * TAU
		var d := Vector3(sin(rot), 0, cos(rot))
		var note := 0.0
		for i in 15:
			var q := p + d * longueur * i / 14.0
			var h := m.gen.hauteur(q.x, q.z)
			note += 1000.0 if h < 2.0 or not m.gen._libre(q.x, q.z, 25.0) else 0.0
			note = maxf(note, (1.0 - m.gen.normale(q.x, q.z).y) * 100.0)
		if note < note_min:
			note_min = note
			mieux = [p, rot]
	var p: Vector3 = mieux[0]
	var d := Vector3(sin(mieux[1]), 0, cos(mieux[1]))
	for i in 16:
		for n in m.nature.autour(p + d * longueur * i / 15.0, 9.0):
			m.nature.recolter(n)
	p.y = m.gen.hauteur(p.x, p.z)
	return [p, mieux[1]]


func neuf(type: String, p: Vector3, rot: float) -> Vehicule:
	for v: Vehicule in m.garage.vehicules():       # ceux des essais précédents
		if v.has_meta("essai") or v.global_position.distance_to(p) < 90.0:
			m.garage.liberer(j())
			m.entites.retirer(v.eid)
	await get_tree().physics_frame
	var v := m.garage.creer(type, p + Vector3.UP * 0.05, rot, {"carburant": DB.VEHICULES[type]["reservoir"]})
	v.set_meta("essai", true)
	return v


func a_bord(v: Vehicule) -> void:
	m.actions.teleporter(j(), v.global_position + v.global_basis.x * (v.def["boite"].x / 2.0 + 0.7) + Vector3.UP * 0.3)
	await attendre(0.2)
	m.actions.interagir("conduire", v.eid)


func _garage() -> void:
	print("Véhicules : le monde")
	var types := {}
	for v: Vehicule in m.garage.vehicules():
		types[v.type] = types.get(v.type, 0) + 1
	print("    ", types)
	ok(types.has("velo") and types.has("scooter") and types.size() >= 4, "%d véhicules sur l'île" % m.garage.vehicules().size())
	await attendre(1.5)
	ok(m.garage.vehicules().all(func(v): return v.arrete), "garés, ils ne coûtent plus rien")
	sans_zombies()


func _place_garage() -> Transform3D:
	var ou := piste()
	var t := Transform3D()
	for k in 60:
		var p: Vector3 = ou[0] + Vector3(randf_range(-40, 40), 0, randf_range(-40, 40)) * minf(k / 10.0, 1.0)
		t = Transform3D(Basis(), p)
		t.origin.y = m.structures._sol_garage(t).y + 0.06
		if m.structures.placement_valide("garage", t):
			break
	return t


func _atelier() -> void:
	print("Véhicules : le garage")
	sans_zombies()
	var t := _place_garage()
	m.actions.teleporter(j(), t * Vector3(0, 0.3, 9.0))
	await attendre(0.3)
	m.illimite = true
	m.actions.construire("garage", t)
	var sid := m.structures.plus_proche(t.origin, 1.0, "garage")
	ok(sid >= 0, "le garage est posé")
	ok(not m.structures.placement_valide("garage", t), "pas deux au même endroit")
	m.actions.teleporter(j(), t * (Structures.POSTE_GARAGE + Vector3.UP * 0.2))
	await attendre(0.3)
	for type: String in DB.COUT_VEHICULES:
		var avant := m.garage.vehicules().size()
		m.garage.construire_vehicule(sid, type)
		await attendre(1.2)
		var v: Vehicule = m.garage.vehicules().back()
		ok(m.garage.vehicules().size() == avant + 1 and v.type == type and v in m.garage.a_l_atelier(sid), "%s construit, à %d m" % [v.nom, v.position.distance_to(t.origin)])
		if type != "voiture":        # on laisse la place au suivant
			m.entites.retirer(v.eid)
			await get_tree().physics_frame
	m.illimite = false
	var v: Vehicule = m.garage.a_l_atelier(sid).filter(func(x): return x.type == "voiture")[0]
	v.pv = 0.0
	j().fiche["inv"].fill(null)
	m.garage.reparer_au_garage(sid, v.eid)
	ok(v.pv <= 0.0, "sans matériaux, pas de réparation")
	for o: String in Garage.cout_reparation(v):
		Inventaire.ajouter(j().fiche["inv"], o, Garage.cout_reparation(v)[o])
	m.garage.reparer_au_garage(sid, v.eid)
	ok(v.pv == v.pv_max and Inventaire.est_vide(j().fiche["inv"]), "réparée, et payée au juste prix")
	m.garage.peindre(sid, v.eid, 6)
	ok(v.peinture() == DB.PEINTURES[6][1] and v.exporter()["peinture"] == DB.PEINTURES[6][1], "repeinte, et la couleur s'enregistre")
	await a_bord(v)
	v.carburant = 10.0
	v.forcer = {"gaz": 1.0}
	await attendre(2.5)
	ok(v.position.distance_to(t.origin) > 7.0, "elle sort du garage (%.1f m)" % v.position.distance_to(t.origin))
	m.garage.liberer(j())
	m.structures.detruire(sid)
	await attendre(2.0)
	ok(m.garage.vehicules().all(func(x): return x.en_air or absf(x.position.y - m.gen.hauteur(x.position.x, x.position.z)) < 0.6), "garage détruit : tout retombe au sol")


func _animal_a_bord() -> void:
	print("Véhicules : l'animal monte avec son maître")
	var ou := piste()
	var v: Vehicule = await neuf("voiture", ou[0], ou[1])
	aller(v.global_position + Vector3(4, 0.2, 0))
	var a := animal("chien", j().global_position + Vector3(2, 0.3, 0), {"ordre": "suivre", "compagnon": true})
	var garde := animal("loup", j().global_position + Vector3(3, 0.3, 2), {"ordre": "rester"})
	await attendre(0.3)
	await a_bord(v)
	await attendre(0.3)
	ok(not a.visible and a.collision_layer == 0 and garde.visible, "il disparaît, celui qui attend reste là")
	var pv := a.pv
	a.blesser(30.0, null)
	ok(a.pv == pv, "à l'abri des coups")
	v.position += Vector3(0, 0.2, 40)
	await attendre(0.5)
	m.garage.liberer(j())
	await attendre(0.3)
	ok(a.visible and a.collision_layer == 8 and a.global_position.distance_to(j().global_position) < 5.0, "à la descente, il est à côté de moi (%.1f m)" % a.global_position.distance_to(j().global_position))
	for e: Entite in [a, garde, v]:
		m.entites.retirer(e.eid)


func _conduite() -> void:
	print("Véhicules : conduite")
	j().fiche["pv"] = 100.0
	var ou := piste()
	for type: String in ["velo", "scooter", "moto", "voiture", "pickup"]:
		var v: Vehicule = await neuf(type, ou[0], ou[1])
		await a_bord(v)
		ok(j().vehicule == v and v.pilote_local(), "%s : on monte" % v.nom)
		var depart := v.global_position
		v.forcer = {"gaz": 1.0}
		for i in 3 * Engine.physics_ticks_per_second:      # trois secondes de jeu, même si la machine rame
			await get_tree().physics_frame
		var d := v.global_position.distance_to(depart)
		ok(d > (9.0 if type == "velo" else 13.0), "%s : %d m en 3 s, %d km/h" % [v.nom, d, v.vitesse * 3.6])
		ok(absf(v.position.y - m.gen.hauteur(v.position.x, v.position.z)) < 0.5 and j().global_position.distance_to(v.global_position) < 0.1, "roues au sol, passager à sa place")
		v.forcer = {"gaz": 0.5, "dir": 1.0}
		var cap := v.rotation.y
		await attendre(0.8)
		ok(angle_difference(cap, v.rotation.y) > 0.12, "il tourne à gauche (%d°)" % rad_to_deg(angle_difference(cap, v.rotation.y)))
		v.forcer = {"gaz": -1.0}
		await jusqua(func(): return v.vitesse < 0.5, 5.0)
		ok(v.vitesse < 0.5, "il freine")
		await attendre(1.0)
		ok(v.vitesse < -0.5, "puis recule")
		v.forcer = {"haut": 1.0}
		await attendre(1.2)
		m.actions.interagir("descendre", 0)
		await attendre(0.3)
		ok(j().vehicule == null and j().collision_layer == 4 and j().global_position.distance_to(v.global_position) < 4.0 and _boite_libre(j().global_position, 0.28), "on descend à côté")
	# Contre un mur
	var v: Vehicule = await neuf("voiture", ou[0], ou[1])
	var mur := StaticBody3D.new()
	mur.collision_layer = 1
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(9, 14, 1)
	mur.add_child(c)
	m.add_child(mur)
	mur.global_position = v.global_position + v.global_basis.z * 34.0
	mur.rotation.y = ou[1]
	await a_bord(v)
	var pv: float = j().fiche["pv"]
	v.forcer = {"gaz": 1.0}
	await jusqua(func(): return v.pv < v.pv_max * 0.95, 6.0)      # une bosse en route peut le griffer
	await attendre(0.3)
	ok(v.pv < v.pv_max * 0.95 and v.pv > 0.0 and v.global_position.distance_to(mur.global_position) < 6.0, "un mur l'arrête et l'abîme (état %d %%)" % (v.pv / v.pv_max * 100.0))
	ok(j().fiche["pv"] < pv, "le conducteur encaisse aussi (%d)" % (pv - j().fiche["pv"]))
	m.garage.liberer(j())
	v = await neuf("moto", ou[0], ou[1])
	await a_bord(v)
	v.forcer = {"gaz": 1.0}
	await jusqua(func(): return j().vehicule == null, 6.0)
	ok(j().vehicule == null, "à moto, on est éjecté")
	mur.queue_free()
	j().fiche["pv"] = 100.0


func _essence() -> void:
	print("Véhicules : essence et réparation")
	var ou := piste(30.0)
	var v: Vehicule = await neuf("scooter", ou[0], ou[1])
	v.carburant = 0.001
	await a_bord(v)
	v.forcer = {"gaz": 1.0}
	await jusqua(func(): return v.carburant <= 0.0, 3.0)
	ok(v.carburant <= 0.0, "l'essence se consomme")
	await attendre(1.0)
	var lent := v.vitesse
	await attendre(0.8)
	ok(v.vitesse < lent or lent < 0.1, "en panne sèche, il n'avance plus")
	m.garage.liberer(j())
	v.forcer = {}
	await jusqua(func(): return v.arrete, 5.0)
	vider_sac()
	donner("essence", 2)
	en_main("essence")
	aller(v.global_position + v.global_basis.x * 1.2)
	await attendre(0.2)
	j().lacet = atan2(v.global_position.x - j().global_position.x, v.global_position.z - j().global_position.z) + PI
	ok(m.actions.trouver_cible(j()).get("genre", "") == "plein", "jerrican en main : on propose de remplir")
	m.actions.interagir("plein", v.eid)
	ok(v.carburant == v.def["reservoir"] and Inventaire.compter(j().fiche["inv"], "essence") == 1, "réservoir plein")
	v.pv = 0.0
	donner("trousse_outils", 1)
	en_main("trousse_outils")
	ok(not v.marche(), "hors service, il ne démarre plus")
	m.actions.interagir("reparer", v.eid)
	ok(v.pv > v.pv_max * 0.4 and v.marche() and Inventaire.compter(j().fiche["inv"], "trousse_outils") == 0, "réparé avec une trousse")
	# Une épave
	var i: int = -1
	for k in m.gen.decors.size():
		if m.garage.est_epave(m.gen.decors[k]["modele"]):
			i = k
			break
	ok(i >= 0, "il y a des épaves")
	var q: Vector3 = m.gen.decors[i]["pos"]
	var cote := Vector3(1.9, 0, 0).rotated(Vector3.UP, m.gen.decors[i]["rot"])
	aller(q + cote)
	ok(m.garage.epave_proche(q + cote, -cote.normalized()) == i, "on la repère de près")
	var avant := Inventaire.compter(j().fiche["inv"], "ferraille")
	var vue: Dictionary = m.fouille.epave(m.gen.decors[i])
	ok(vue["genre"] == "conteneur" and not vue.has("maintenir"), "elle s'ouvre d'un appui")
	m.actions.interagir("conteneur", vue["id"])
	var dedans: Array = m.actions.cases(j(), vue["id"])
	var n := Inventaire.compter(dedans, "ferraille")
	ok(n > 0 and Inventaire.compter(j().fiche["inv"], "ferraille") == avant, "le butin reste dedans, à choisir")
	m.actions.interagir("conteneur", vue["id"])
	ok(Inventaire.compter(m.actions.cases(j(), vue["id"]), "ferraille") == n and m.fouille.deja(vue["id"].substr(2)), "et ne se renouvelle pas en la rouvrant")


func _coffre_auto() -> void:
	print("Véhicules : coffre et abri")
	var ou := piste(30.0)
	var v: Vehicule = await neuf("voiture", ou[0], ou[1])
	aller(v.global_position - v.global_basis.z * 3.2)
	await attendre(0.2)
	vider_sac()
	donner("bois", 5)
	var cle := "e:%d" % v.eid
	j().lacet = v.rotation.y + PI
	ok(m.actions.trouver_cible(j()).get("id") == cle, "derrière la voiture : le coffre")
	m.actions.interagir("conteneur", cle)
	m.actions.deplacer("inv", 0, cle, -1, false)
	ok(Inventaire.compter(v.contenu, "bois") == 5, "on y range du bois")
	await a_bord(v)
	j().fiche["pv"] = 100.0
	var z := m.entites.creer("zombie", {"type": "rodeur"}, v.global_position + v.global_basis.x * 3.0 + Vector3.UP * 0.3) as Zombie
	await jusqua(func(): return v.pv < v.pv_max, 12.0)
	ok(v.pv < v.pv_max and j().fiche["pv"] >= 99.0, "les zombies tapent la tôle, pas le conducteur")
	v.pv = 0.0
	j().blesser(10.0, z)
	ok(j().fiche["pv"] < 100.0, "une épave ne protège plus")
	m.entites.retirer(z.eid)
	j().fiche["pv"] = 5.0
	j().blesser(50.0, null)
	ok(j().mort and j().vehicule == null and not v.occupe(), "mourir fait quitter le véhicule")
	await attendre(5.0)
	ok(not j().mort and j().vehicule == null and j().modele.visible, "puis réveil en cage, visible")
	for k in m.cages_fermees.size():
		if m.cages_fermees[k]:
			m.ouvrir_cage(k)
	sans_zombies()


func _renverser() -> void:
	print("Véhicules : renverser")
	j().fiche["pv"] = 100.0
	var ou := piste()
	var v: Vehicule = await neuf("voiture", ou[0], ou[1])
	await a_bord(v)
	var p := v.global_position + v.global_basis.z * 38.0
	p.y = m.gen.hauteur(p.x, p.z) + 0.2
	var z := m.entites.creer("zombie", {"type": "rodeur"}, p) as Zombie
	z.set_physics_process(false)
	v.forcer = {"gaz": 1.0}
	await jusqua(func(): return not is_instance_valid(z) or z.mort or v.global_position.distance_to(ou[0]) > 60.0, 7.0)
	ok(is_instance_valid(z) and z.mort, "un rôdeur renversé ne se relève pas (%d km/h)" % (v.vitesse * 3.6))
	ok(v.vitesse > 4.0 and v.pv < v.pv_max, "la voiture continue, un peu cabossée")
	v.forcer = {"haut": 1.0}
	await attendre(1.5)
	m.garage.liberer(j())
	sans_zombies()


func _vol() -> void:
	print("Véhicules : voler")
	var ou := piste(90.0)
	var v: Vehicule = await neuf("helico", ou[0], ou[1])
	await a_bord(v)
	v.forcer = {"haut": 1.0}
	await attendre(8.0)
	var haut := v.position.y - m.gen.hauteur(v.position.x, v.position.z)
	ok(v.en_air and haut > 8.0, "l'hélicoptère décolle (%d m)" % haut)
	m.actions.interagir("descendre", 0)
	ok(j().vehicule == v, "on ne saute pas en vol")
	v.forcer = {}
	var y := v.position.y
	await attendre(2.0)
	ok(absf(v.position.y - y) < 6.0, "mains lâchées, il reste en l'air")
	var d := v.position
	v.forcer = {"gaz": 1.0, "haut": 0.4}
	await attendre(3.0)
	ok(Vector2(v.position.x - d.x, v.position.z - d.z).length() > 15.0, "il avance (%d km/h)" % (v.vitesse * 3.6))
	v.forcer = {}
	await jusqua(func(): return absf(v.vitesse) < 1.5, 15.0)
	for n in m.nature.autour(v.position, 12.0):
		m.nature.recolter(n)
	v.forcer = {"haut": -0.45}
	await jusqua(func(): return not v.en_air, 40.0)
	ok(not v.en_air and v.pv > v.pv_max * 0.9, "il se pose en douceur (état %d %%)" % (v.pv / v.pv_max * 100.0))
	v.forcer = {}
	m.actions.interagir("descendre", 0)
	await attendre(0.3)
	ok(j().vehicule == null, "et on descend")
	# L'avion
	v = await neuf("avion", ou[0], ou[1])
	await a_bord(v)
	v.forcer = {"gaz": 1.0}
	await jusqua(func(): return v.vitesse > 20.0, 9.0)
	var roule := v.position.distance_to(ou[0])
	v.forcer = {"gaz": 1.0, "haut": 0.6}
	await attendre(5.0)
	haut = v.position.y - m.gen.hauteur(v.position.x, v.position.z)
	ok(v.en_air and haut > 8.0, "l'avion décolle en %d m, déjà à %d m du sol, %d km/h" % [roule, haut, v.vitesse * 3.6])
	var cap := v.rotation.y
	v.forcer = {"gaz": 1.0, "dir": 1.0, "haut": 0.2}
	await attendre(2.5)
	ok(angle_difference(cap, v.rotation.y) > 0.4, "il vire à gauche (%d°)" % rad_to_deg(angle_difference(cap, v.rotation.y)))
	v.forcer = {"gaz": 1.0, "haut": 0.6}
	await attendre(2.0)
	var s := v.position
	v.pv = v.pv_max
	v.forcer = {"gaz": -1.0, "haut": -1.0}
	await jusqua(func(): return not v.en_air, 25.0)
	ok(not v.en_air and v.pv < v.pv_max * 0.8, "s'écraser fait mal (état %d %%, %d m plus loin)" % [v.pv / v.pv_max * 100.0, v.position.distance_to(s)])
	v.forcer = {}
	await attendre(1.0)
	m.garage.liberer(j())
	j().fiche["pv"] = 100.0


func _vehicules_sauvegarde() -> void:
	print("Véhicules : sauvegarde")
	await jusqua(func(): return not j().mort, 6.0)
	var ou := piste(30.0)
	var v: Vehicule = await neuf("pickup", ou[0], ou[1])
	Inventaire.ajouter(v.contenu, "pierre", 7)
	v.carburant = 21.0
	v.pv = 333.0
	await a_bord(v)
	await attendre(0.3)
	var nb: int = m.garage.vehicules().size()
	m.garage.epaves[3] = m.temps_jeu       # une épave vidée avant
	var fouillees: int = m.garage.epaves.size()
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(1.0)
	var l: Array = m.garage.vehicules().filter(func(x): return x.type == "pickup" and absf(x.pv - 333.0) < 1.0)
	ok(m.garage.vehicules().size() == nb and m.garage.epaves.size() == fouillees and l.size() == 1, "tous retrouvés (%d)" % nb)
	if l.size() == 1:
		ok(absf(l[0].carburant - 21.0) < 0.2 and Inventaire.compter(l[0].contenu, "pierre") == 7 and l[0].proprio == j().ident, "essence, coffre et propriétaire aussi")
		ok(l[0].global_position.distance_to(ou[0]) < 1.5 and j().global_position.distance_to(l[0].global_position) < 4.0 and j().vehicule == null, "le joueur se réveille à côté")


## Un garage et la voiture garée dedans se retrouvent à leur place en rouvrant la partie.
func _garage_sauvegarde() -> void:
	print("Véhicules : garage et sauvegarde")
	sans_zombies()
	var t := _place_garage()
	m.actions.teleporter(j(), t * Vector3(0, 0.3, 9.0))
	await attendre(0.3)
	m.illimite = true
	m.actions.construire("garage", t)
	var sid := m.structures.plus_proche(t.origin, 1.0, "garage")
	m.actions.teleporter(j(), t * (Structures.POSTE_GARAGE + Vector3.UP * 0.2))
	await attendre(0.3)
	m.garage.construire_vehicule(sid, "voiture")
	m.illimite = false
	await attendre(1.5)
	var v: Vehicule = m.garage.a_l_atelier(sid)[0]
	m.garage.peindre(sid, v.eid, 6)
	m.structures.pieces[sid]["pv"] = 512.0
	var ou := v.global_position
	m.enregistrer()
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.petite_ile = true
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge, 60)
	m = get_tree().current_scene as Monde
	await attendre(2.0)
	sid = m.structures.plus_proche(t.origin, 1.0, "garage")
	ok(sid >= 0 and m.structures.pieces[sid]["pv"] == 512.0 and m.structures.pieces[sid]["t"].origin.distance_to(t.origin) < 0.01, "le garage est toujours là, avec ses dégâts")
	if sid >= 0:
		var l := m.garage.a_l_atelier(sid)
		ok(l.size() == 1 and l[0].peinture() == DB.PEINTURES[6][1] and l[0].global_position.distance_to(ou) < 0.5, "la voiture aussi, repeinte et à sa place")
		ok(j().global_position.distance_to(t * Structures.POSTE_GARAGE) < 1.5, "le joueur se réveille debout dans le garage")
		m.structures.detruire(sid)


func _grand_vehicules() -> void:
	print("Véhicules de la grande carte")
	var pistes := m.gen.lieux.filter(func(l): return l["type"] == "aerodrome")
	ok(pistes.size() == 2, "deux aérodromes")
	var types := {}
	for v: Vehicule in m.garage.vehicules():
		types[v.type] = types.get(v.type, 0) + 1
		if v.position.y < 0.3 or m.gen.normale(v.position.x, v.position.z).y < 0.9:
			ok(false, "%s mal garé en %s" % [v.nom, v.position])
	print("    ", types)
	ok(types.size() == 7 and m.garage.vehicules().size() >= 25, "%d véhicules, tous les genres" % m.garage.vehicules().size())
	for l: Dictionary in pistes:
		var d := Vector3(sin(l["axe"]), 0, cos(l["axe"]))
		var ecart := 0.0
		var libre := true
		for i in 33:
			var q: Vector3 = l["pos"] + d * (i - 16) * 4.6
			ecart = maxf(ecart, absf(m.gen.hauteur(q.x, q.z) - l["pos"].y))
			libre = libre and m.nature.autour(q, 7.0).filter(func(n): return DB.NATURE[m.gen.nat_type[n]]["outil"] != "main").is_empty()
		ok(ecart < 0.6 and libre, "%s : piste plate et dégagée (écart %.2f m), à %d m du village" % [l["nom"], ecart, l["pos"].distance_to(m.gen.depart)])
	# Décoller de la piste et s'y reposer
	var l: Dictionary = pistes[0]
	var d := Vector3(sin(l["axe"]), 0, cos(l["axe"]))
	var v: Vehicule = await neuf("avion", l["pos"] - d * 72.0, l["axe"])
	await a_bord(v)
	v.forcer = {"gaz": 1.0}
	await jusqua(func(): return v.vitesse > 21.0, 9.0)
	v.forcer = {"gaz": 0.0, "haut": 0.45}
	await jusqua(func(): return v.position.y > l["pos"].y + 3.0, 5.0)
	ok(v.en_air, "l'avion quitte la piste après %d m" % (v.position - (l["pos"] - d * 72.0)).length())
	# Approche : à cinq mètres du sol au seuil de la piste
	m.actions.teleporter(j(), l["pos"])
	v = await neuf("avion", l["pos"] - d * 72.0, l["axe"])
	await a_bord(v)
	v.position.y += 5.0
	v.en_air = true
	v.vitesse = 18.0
	v.gaz = 0.3
	v.forcer = {"gaz": -1.0, "haut": 0.05}
	await jusqua(func(): return not v.en_air, 12.0)
	ok(not v.en_air and v.pv > v.pv_max * 0.6, "un atterrissage doux ne le casse pas (état %d %%)" % (v.pv / v.pv_max * 100.0))
	v.forcer = {"gaz": -1.0}
	await jusqua(func(): return v.vitesse < 1.0, 12.0)
	m.garage.liberer(j())
	j().fiche["pv"] = 100.0


# ============================================================ Éditeur de carte

func r_objets(e: Editeur) -> Array:
	return e.r.objets


## Chaque plan de labo est bien écrit, et toutes ses salles se rejoignent à pied depuis l'entrée.
func _plans_labos() -> void:
	var mauvais := []
	for nom: String in Labos.PLANS:
		var plans: Array = Labos.PLANS[nom]
		var n := Labos.cases(nom)
		for plan: Array in plans:
			for ligne: String in plan:
				if ligne.length() != n.x * 2 + 1 or plan.size() != n.y * 2 + 1:
					mauvais.append("%s : ligne « %s »" % [nom, ligne])
		if not mauvais.is_empty():
			continue
		var vus := {}
		var file := []
		var total := 0
		for e in plans.size():
			for z in n.y:
				for x in n.x:
					if not Labos._case(plans[e], x, z) in [" ", "o", "u"]:
						total += 1
						if file.is_empty():
							file.append(Vector3i(x, e, z))
							vus[file[0]] = true
		while not file.is_empty():
			var c: Vector3i = file.pop_back()
			var plan: Array = plans[c.y]
			var suite := []
			for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				if plan[c.z * 2 + 1 + d.z][c.x * 2 + 1 + d.x] in [" ", "p", "d", "w", "g"]:
					suite.append(c + d)
			if Labos._case(plan, c.x, c.z) == "s":
				suite.append(c + Vector3i(0, 1, -2))
				if Labos._case(plans[c.y + 1], c.x, c.z) != "o" or Labos._case(plans[c.y + 1], c.x, c.z - 1) != "o":
					mauvais.append(nom + " : pas de trémie")
			for q: Vector3i in suite:
				if not vus.has(q) and not Labos._case(plans[q.y], q.x, q.z) in [" ", "o", "u"]:
					vus[q] = true
					file.append(q)
		if vus.size() != total:
			mauvais.append("%s : %d cases atteintes sur %d" % [nom, vus.size(), total])
	ok(mauvais.is_empty(), "%d plans de labo, toutes les salles se rejoignent%s" % [Labos.PLANS.size(), "" if mauvais.is_empty() else " — " + " ; ".join(mauvais)])


func _editeur() -> void:
	print("Éditeur de carte")
	var r := Retouches.new()
	r.graine = 42
	r.nom = "essai_auto_carte"
	r.generation = 4              # comme une carte neuve du menu
	Reseau.editer(r)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.has_node("Editeur"), 60)
	var w: Monde = get_tree().current_scene
	var e: Editeur = w.get_node("Editeur")
	var p := w.gen.depart + Vector3(160, 0, 40)
	var faire := func(categorie: String, outil: String, q: Vector3, n: int) -> void:
		q.y = w.gen.hauteur(q.x, q.z)
		e._choisir(categorie, outil)
		e._curseur = q
		e._commencer()
		if categorie in ["Relief", "Sol", "Routes", "Nature"]:
			e._niveau = q.y
			for i in n:
				e._brosser()
		else:
			e._cliquer()
		e._finir()
	var h := w.gen.hauteur(p.x, p.z)
	faire.call("Relief", "Monter", p, 10)
	ok(w.gen.hauteur(p.x, p.z) > h + 0.5, "le pinceau élève le sol")
	faire.call("Sol", "Région enneigée", p, 20)
	ok(w.gen.milieu_en(p.x, p.z) == "neige", "le sol devient neige")
	var maisons := w.gen.batiments.size()
	faire.call("Maisons", "Taverne", p + Vector3(-30, 0, 0), 1)
	ok(w.gen.batiments.size() == maisons + 1, "une taverne est posée")
	h = w.gen.hauteur(p.x + 60, p.z)
	faire.call("Relief", "Creuser", p + Vector3(60, 0, 0), 5)
	ok(w.gen.hauteur(p.x + 60, p.z) < h - 0.1, "le pinceau creuse")
	e.annuler()
	ok(absf(w.gen.hauteur(p.x + 60, p.z) - h) < 0.01, "annuler remet le sol")
	# Tout ce qui se pose, puis la même chose retirée
	var sans := w.gen.batiments.filter(func(b): return not _garni(w.gen, b))
	ok(sans.is_empty(), "chaque bâtiment a sa caisse (%d sans)" % sans.size())
	ok(_garni(w.gen, w.gen.batiments[-1]), "la taverne posée aussi")
	for c: String in Editeur.A_POSER:
		if c == "Camps":             # voir le groupe « camps »
			continue
		e._choisir(c, "")
		var rates := []
		for b in e._liste.get_children():
			var n: String = b.text
			if n in ["Retirer", Editeur.OTER_LABO, Editeur.OTER_CASINO]:
				continue
			var avant := w.paysage._choses.filter(func(x): return not x.is_empty()).size()
			faire.call(c, n, p + Vector3(-30, 0, 70), 1)
			var pose := w.paysage._choses.filter(func(x): return not x.is_empty()).size()
			e.annuler()
			if pose <= avant or w.paysage._choses.filter(func(x): return not x.is_empty()).size() != avant:
				rates.append(n)
		ok(rates.is_empty(), "%s : %d choses à poser%s" % [c, e._liste.get_child_count() - 1, "" if rates.is_empty() else ", ratées : %s" % ", ".join(rates)])
	_plans_labos()
	# Un labo entier : posé d'un geste, chaque pièce à soi, supprimé d'un clic, rendu par « annuler »
	var ici := p + Vector3(-30, 0, 70)
	ici.y = w.gen.hauteur(ici.x, ici.z)
	var avant_labo := r_objets(e).size()
	faire.call("Labos entiers", "Labo à étage (20 × 20 m)", ici, 1)
	var pieces_labo := Labos.pieces("Labo à étage (20 × 20 m)").size()
	ok(r_objets(e).size() == avant_labo + pieces_labo, "un labo de %d pièces est posé" % pieces_labo)
	ok(w.gen.sans_herbe(ici.x, ici.z) and w.gen.sous_un_toit(ici + Vector3.UP) and not w.gen.sous_un_toit(ici + Vector3(40, 1, 0)), "pas d'herbe dedans, et on y est à l'abri")
	var plat := range(9).all(func(k): return absf(w.gen.hauteur(ici.x + (k % 3 - 1) * 9.5, ici.z + (k / 3 - 1) * 9.5) - w.gen.hauteur(ici.x, ici.z)) < 0.03)
	ok(plat, "le terrain est plat dessous")
	w.paysage.preparer(ici, 30.0)
	for b: Array in w.paysage._portes.values().filter(func(q): return q.has("glisse")).map(func(q): return [q]):
		b[0]["angle"] = 1.0
		b[0]["t"] = 60.0
		Labo.glisser(b[0])
	for t: Array in [[Vector3(0, 0.3, 13), Vector3(0, 0.3, 1), "on entre par la porte"], [Vector3(4, 0.3, 0.5), Vector3(4, 3.0, -8), "l'escalier mène à l'étage"]]:
		var marcheur := CharacterBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = CapsuleShape3D.new()
		c.shape.radius = 0.35
		c.shape.height = 1.75
		c.position.y = 0.9
		marcheur.add_child(c)
		marcheur.collision_mask = 1
		w.add_child(marcheur)
		marcheur.global_position = ici + t[0]
		for k in 200:
			await get_tree().physics_frame
			marcheur.velocity = Vector3(0, marcheur.velocity.y - 0.35, -4.0 if marcheur.global_position.z > ici.z + t[1].z else 0.0)
			marcheur.move_and_slide()
		var la := marcheur.global_position - ici
		ok(absf(la.z - t[1].z) < 0.6 and absf(la.y - t[1].y) < 0.5, "%s (%.1f ; %.1f ; %.1f)" % [t[2], la.x, la.y, la.z])
		marcheur.queue_free()
	faire.call("Labos entiers", "Couloir (4 × 16 m)", ici + Vector3(0.7, 0, 18.8), 1)
	var bout: Vector3 = r_objets(e)[avant_labo + pieces_labo]["pos"]
	ok(absf(fposmod(bout.x - ici.x + 1.0, 2.0) - 1.0) < 0.02 and absf(fposmod(bout.z - ici.z + 1.0, 2.0) - 1.0) < 0.02, "un couloir s'aligne sur le labo voisin")
	e.annuler()
	faire.call("Labos entiers", Editeur.OTER_LABO, ici, 1)
	ok(r_objets(e).size() == avant_labo, "le labo se supprime en entier")
	e.annuler()
	ok(r_objets(e).size() == avant_labo + pieces_labo, "annuler le rend")
	e.annuler()
	ok(r_objets(e).size() == avant_labo and not w.gen.sous_un_toit(ici + Vector3.UP), "annuler encore l'enlève")
	# Le catalogue : chaque modèle existe, à une taille plausible, avec son image et son filtre
	var mauvais := []
	for m: String in Catalogue.CHOSES:
		var t: float = Modeles.maille(m).get_aabb().get_longest_axis_size()
		if Modeles.maille(m).get_surface_count() == 0 or t < 0.04 or t > 60.0 or not VignettesDonnees.OU.has(m):
			mauvais.append("%s (%.2f m)" % [m, t])
	ok(mauvais.is_empty(), "%d modèles au catalogue%s" % [Catalogue.CHOSES.size(), "" if mauvais.is_empty() else ", mauvais : " + ", ".join(mauvais)])
	e._choisir("Intérieur", "Réfrigérateur 1")
	ok(e._filtre == "Cuisine" and not Butin.decor(e._modele()).is_empty(), "le réfrigérateur est au rayon Cuisine et se fouille")
	e._cherche.text = "frigo"
	e._chercher()
	ok(e._liste.get_children().any(func(b): return b.text == "Réfrigérateur 1"), "« frigo » trouve le réfrigérateur")
	e._cherche.text = ""
	e._chercher()
	faire.call("Ruines", "Mur de pierre 1", p + Vector3(-30, 0, 70), 1)
	ok(e.recents[0] == ["Ruines", "Mur de pierre 1"] and e._caler(p + Vector3(-26.2, 0, 70))[0].distance_to(r.objets[-1]["pos"]) > 3.9, "un mur de pierre s'emboîte à 4 m du précédent")
	e.annuler()
	var q := p + Vector3(-30, 0, 60)
	faire.call("Véhicules", "Moto", q, 1)
	faire.call("Loot", "Caisse militaire", q + Vector3(4, 0, 0), 1)
	faire.call("Loot", "Bidon d'essence", q + Vector3(7, 0, 0), 1)
	e.nombre = 3
	faire.call("Zombies", "Rôdeur", q + Vector3(0, 0, 25), 1)
	e.nombre = 1
	faire.call("Humains", "Pillard (attaque à vue)", q + Vector3(25, 0, 0), 1)
	faire.call("Humains", "Rescapé affamé", q + Vector3(-12, 0, 0), 1)
	faire.call("Animaux", "Cerf", q + Vector3(0, 0, -30), 1)
	ok(e.enregistrer(), "carte enregistrée")
	var g := GenerateurMonde.new()
	g.retouches = Retouches.lire("essai_auto_carte")
	g.version = g.retouches.generation
	g.generer(42)
	ok(absf(g.hauteur(p.x, p.z) - w.gen.hauteur(p.x, p.z)) < 0.02 and g.milieu_en(p.x, p.z) == "neige" and g.batiments.size() == maisons + 1, "carte relue à l'identique")
	ok(g.caisses.size() == w.gen.caisses.size() and g.presences.size() == 4 and g.vehicules_poses.size() == 1, "caisses, créatures et véhicule relus (%d caisses, %d dans l'éditeur)" % [g.caisses.size(), w.gen.caisses.size()])
	if Retouches.officielle() == null:          # sans toucher à la vraie carte du jeu s'il y en a une
		e.donner()
		var o := Retouches.officielle()
		ok(o != null and o.nom == "essai_auto_carte" and o.objets.size() == e.r.objets.size(), "elle devient la carte du jeu")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Retouches.OFFICIELLE))
	Reseau.retour_menu()
	await attendre(0.5)
	await _carte_jouee(q)


## Une carte faite avant les camps les reçoit sans rien perdre ; on les customise, puis on y joue.
func _camps_editeur() -> void:
	print("Camps d'esclaves dans l'éditeur")
	var r := Retouches.new()
	r.graine = 42
	r.nom = "essai_auto_camps"
	r.generation = 4
	Reseau.editer(r)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.has_node("Editeur"), 60)
	var w: Monde = get_tree().current_scene
	ok(r.bagnes.size() == Bagnes.CAMPS.size(), "%d camps sur une carte neuve" % r.bagnes.size())
	# La même carte, d'avant les camps, avec du travail à l'endroit de deux d'entre eux
	var genant: Vector3 = r.bagnes[0]["pos"]
	var peint: Vector3 = r.bagnes[1]["pos"]
	var vieille := Retouches.new()
	vieille.graine = 42
	vieille.nom = r.nom
	vieille.generation = 4
	vieille.objets = [{"genre": "decor", "modele": "#l_mort_decapite", "pos": genant, "rot": 0.0, "ech": 1.0}, {"genre": "presence", "modele": "zombie/rodeur", "nombre": 2, "pos": genant + Vector3(6, 0, 0), "rot": 0.0, "ech": 1.0}]
	w.gen.peint.peindre(Vector2(peint.x, peint.z), 9.0, 3, {})
	vieille.sols = {"surface": w.gen.peint.exporter()}
	var d := vieille.exporter()
	d.erase("bagnes")
	Reseau.retour_menu()
	await attendre(0.5)
	r = Retouches.importer(d.duplicate(true))
	Reseau.editer(r)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.has_node("Editeur"), 60)
	w = get_tree().current_scene
	var e: Editeur = w.get_node("Editeur")
	e.rassembler()
	ok(r.objets == d["objets"] and r.sols == d["sols"], "le travail d'avant est intact")
	ok(r.bagnes.size() == 10 and r.bagnes.all(func(b): return Vector2(b["pos"].x - genant.x, b["pos"].z - genant.z).length() > 50.0 and Vector2(b["pos"].x - peint.x, b["pos"].z - peint.z).length() > 25.0), "les camps se sont mis ailleurs (%d)" % r.bagnes.size())
	ok(r.routes.is_empty(), "leur terre battue n'est pas prise pour une route")
	var clic := func(outil: String, p: Vector3) -> void:
		e._choisir("Camps", outil)
		e._curseur = p
		e._commencer()
		e._cliquer()
		e._lacher()
	var de := func(b: Dictionary, quoi: String) -> Array: return w.gen.presences.filter(func(x): return x["type"].begins_with(quoi) and is_same(Bagnes.autour(w.gen, x["pos"]), b))
	var b: Dictionary = r.bagnes[0]
	ok(de.call(b, "bagne/").size() == 11, "ses 11 occupants se voient dans l'éditeur")
	var nb := r.objets.size()
	clic.call("Garde du camp", genant)
	ok(r.objets.size() == nb, "un garde ne se pose pas hors d'un camp")
	var poste := Bagnes.point(w.gen, b, Vector2(3, 0))
	clic.call("Garde du camp", poste)
	ok(r.objets.size() == nb + 1 and de.call(b, "bagne/").size() == 12, "un garde de plus")
	# La gomme sur une pièce du camp
	var trouver := func(piece: String) -> int:
		for k in w.paysage._choses.size():
			var x: Dictionary = w.paysage._choses[k].get("d", {})
			if x.get("bagne", "") == b["id"] and x.get("piece", "") == piece:
				return k
		return -1
	for piece in ["d3", "g0"]:
		e._commencer()
		e._enlever(trouver.call(piece))
		e._lacher()
	ok(b["sans"] == ["d3", "g0"] and trouver.call("d3") < 0, "la gomme enlève un pieu et un garde")
	e.annuler()
	ok(b["sans"] == ["d3"] and trouver.call("g0") >= 0, "annuler remet le garde")
	# Déplacer, changer de propriétaire, ajouter, supprimer
	var avant: Vector3 = b["pos"]
	var libre := Vector3.INF
	var a := RandomNumberGenerator.new()
	a.seed = 5
	while libre == Vector3.INF:
		var p := Vector3(a.randf_range(-1500, 1500), 0, a.randf_range(-1500, 1500))
		p.y = w.gen.hauteur(p.x, p.z)
		if e._place_libre(p, 22.0, ""):
			libre = p
	e._choisir("Camps", "Déplacer : " + b["nom"])
	e.rot = b["rot"] + 1.0
	var naturels := w.gen.nat_type.count("")
	clic.call("Déplacer : " + b["nom"], libre)
	b = r.bagnes[0]
	ok(b["pos"] == libre and de.call(b, "bagne/").size() == 12 and r.bagnes.size() == 10, "le camp déménage avec son garde")
	e.annuler()
	b = r.bagnes[0]
	ok(b["pos"] == avant and w.gen.nat_type.count("") == naturels and de.call(b, "bagne/").size() == 12, "annuler le ramène, arbres compris")
	e.proprio = "rouges"
	clic.call("Changer le propriétaire", avant)
	clic.call("Nouveau camp", libre)
	ok(r.bagnes.size() == 11, "un onzième camp")
	var perdu: String = r.bagnes[3]["id"]
	clic.call("Supprimer le camp", r.bagnes[3]["pos"])
	ok(r.bagnes.size() == 10 and w.gen.lieux.filter(func(l): return l["type"] == "bagne").size() == 10, "un camp supprimé")
	ok(e.enregistrer(), "enregistrée")
	Reseau.retour_menu()
	await attendre(0.5)
	var relue := Retouches.lire(r.nom)
	ok(relue.bagnes == r.bagnes, "les camps sont dans la carte")
	var nom := "essai auto camps"
	DirAccess.remove_absolute(Monde.chemin(nom))
	Reseau.carte = relue
	Reseau.jouer_solo(nom, 42)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null, 90)
	m = get_tree().current_scene
	m.ciel.heure = 9.0
	b = m.gen.bagnes[0]
	ok(m.gen.bagnes.size() == 10 and m.bagnes.par_id(perdu).is_empty() and Vector2(b["pos"].x - avant.x, b["pos"].z - avant.z).length() < 0.1, "en jeu, les mêmes camps")
	ok(not m.gen.decors.any(func(x): return x.get("bagne", "") == b["id"] and x["piece"] == "d3"), "sans le pieu enlevé")
	aller(b["pos"] + Vector3(70, 0, 0))
	await jusqua(func(): return not m.bagnes._vif(b)["g"].is_empty(), 6)
	var gardes: Array = m.bagnes._gens(m.bagnes._vif(b), "g")
	ok(gardes.size() == 6 and m.bagnes._gens(m.bagnes._vif(b), "e").size() == 6, "six gardes, six esclaves (%d)" % gardes.size())
	ok(gardes.all(func(g): return g.faction == "rouges" and g._uniforme()["tenue"] == Factions.FACTIONS["rouges"]["tenue"]), "aux couleurs des Lames Rouges")
	await attendre(4.0)
	ok(gardes[-1].global_position.distance_to(poste) < 3.0, "le garde ajouté tient son poste")
	ok(m.presences._la.keys().all(func(c): return not c.begins_with("bagne")), "et n'existe qu'une fois")
	Reseau.retour_menu()
	await attendre(0.5)
	DirAccess.remove_absolute(Monde.chemin(nom))
	Retouches.supprimer(r.nom)


## Cartes souterraines : creuser, garnir, enregistrer, puis jouer avec porte et carte d'accès.
func _souterrains() -> void:
	print("Cartes souterraines")
	var r := Retouches.new()
	r.graine = 42
	r.nom = "essai_auto_dessous"
	r.generation = 4
	r.objets = [{"genre": "decor", "modele": "decor/table-medium", "pos": Vector3(900, 20, 900), "rot": 0.0, "ech": 1.0}]
	# Une carte enregistrée avant les grottes n'a pas ce champ
	var ancienne := r.exporter()
	ancienne.erase("sous_sols")
	r = Retouches.importer(ancienne)
	ok(r.objets.size() == 1 and r.sous_sols.is_empty(), "une carte d'avant s'ouvre")
	Reseau.editer(r)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.has_node("Editeur"), 60)
	var w: Monde = get_tree().current_scene
	var e: Editeur = w.get_node("Editeur")
	var faire := func(categorie: String, outil: String, q: Vector3) -> void:
		e._choisir(categorie, outil)
		e._curseur = q
		e._commencer()
		if categorie in ["Relief", "Sol"]:
			e._niveau = q.y
			for i in 4:
				e._brosser()
		else:
			e._cliquer()
		e._finir()
	var p := w.gen.depart + Vector3(60, 0, 30)
	p.y = w.gen.hauteur(p.x, p.z)
	faire.call("Accès", "Porte : Grotte Alpha", p)
	faire.call("Accès", "Carte d'accès Alpha (verte)", p + Vector3(0, 0, 9))
	for s in w.gen.sous_sols:
		e.ouvrir(s.id)
		var a := s.arrivee()
		ok(s.espace(a.x, a.z) > 4.0 and s.espace(s.porte().x, s.porte().z) > 3.9, "%s : on tient debout à l'arrivée (%.1f m), %d m² ouverts" % [s.nom, s.espace(a.x, a.z), Array(s.vide).filter(func(v): return v > 0.0).size() * s.pas * s.pas])
		ok(_tout_relie(s), "%s : toutes les salles se rejoignent" % s.nom)
	e.ouvrir("alpha")
	var s := e.dessous
	var a := s.arrivee()
	var roche := Vector3.INF
	for k in 200:
		var q := s.centre + Vector3(-s.demi + 30 + (k % 20) * 10, 0, s.demi - 40 - (k / 20) * 10)
		if s.espace(q.x, q.z) <= 0.0 and roche == Vector3.INF:
			roche = Vector3(q.x, w.gen.hauteur(q.x, q.z), q.z)
	faire.call("Relief", "Creuser la roche", roche)
	ok(s.espace(roche.x, roche.z) > 3.0, "le pinceau creuse la roche")
	e.annuler()
	ok(s.espace(roche.x, roche.z) == 0.0, "annuler la rebouche")
	faire.call("Labos entiers", "Labo à étage (20 × 20 m)", roche)
	var tient := range(9).all(func(k): return s.espace(roche.x + (k % 3 - 1) * 9.5, roche.z + (k / 3 - 1) * 9.5) > 6.5 and absf(w.gen.hauteur(roche.x + (k % 3 - 1) * 9.5, roche.z + (k / 3 - 1) * 9.5) - roche.y) < 0.05)
	ok(tient, "un labo posé dans la roche s'y creuse sa place, sol plat")
	e.annuler()
	ok(s.espace(roche.x, roche.z) == 0.0, "annuler rend la roche")
	faire.call("Relief", "Creuser la roche", roche)
	faire.call("Labo", "Table d'opération", a + Vector3(4, 0, -4))
	faire.call("Horreur", "Corps décapité", a + Vector3(-4, 0, -4))
	faire.call("Blobs", "Blob zombie", a + Vector3(0, 0, -12))
	var rates := []
	for c: String in Editeur.A_POSER:
		if c in ["Véhicules", "Zombies", "Humains", "Animaux", "Camps"]:
			continue
		e._choisir(c, "")
		for texte: String in e._liste.get_children().map(func(b): return b.text):
			if texte in ["Retirer", Editeur.OTER_LABO, Editeur.OTER_CASINO]:
				continue
			var avant := w.paysage._choses.size()
			faire.call(c, texte, a + Vector3(6, 0, 2))
			if w.paysage._choses.size() == avant:
				rates.append(texte)
			await get_tree().process_frame
			e.annuler()
	ok(rates.is_empty(), "tout se pose sous terre" + ("" if rates.is_empty() else ", ratés : " + ", ".join(rates)))
	# Bouton maintenu : sols et murs s'emboîtent, la gomme enlève, les sols se peignent
	var pieces := func(m: String) -> Array: return r.objets.filter(func(o): return o["modele"] == m)
	var trait_de := func(categorie: String, outil: String, points: Array) -> void:
		e._choisir(categorie, outil)
		e._curseur = points[0]
		e._commencer()
		e._cliquer()
		for q: Vector3 in points.slice(1):
			if not e._trait.is_empty():
				e._prolonger(q)
		e._lacher()
	var b := a + Vector3(-12, 0, -30)
	b.y = w.gen.hauteur(b.x, b.z)
	e.rot = 0.4
	e._curseur = b
	var u := Vector3.RIGHT.rotated(Vector3.UP, 0.4)
	var v := Vector3.BACK.rotated(Vector3.UP, 0.4)
	trait_de.call("Labo", "Sol carrelé (4 × 4 m)", [b, b + u * 12, b + u * 12 + v * 4, b + v * 4])
	ok(pieces.call("#l_sol").size() == 8, "un trait pose 8 dalles jointives (%d)" % pieces.call("#l_sol").size())
	e.rot = 0.0
	trait_de.call("Labo", "Mur de labo (4 m)", [b - v * 1.8, b - v * 2 + u * 14, b + v * 6 + u * 14])
	var murs: Array = pieces.call("#l_mur")
	ok(murs.size() == 6 and absf(murs[0]["pos"].distance_to(b - v * 2)) < 0.05 and absf(murs[5]["pos"].distance_to(b + v * 4 + u * 14)) < 0.05, "les murs suivent le bord des dalles et tournent au coin (%d)" % murs.size())
	trait_de.call("Labo", "Mur vitré (4 m)", [b - v * 1.8])
	ok(pieces.call("#l_mur").size() == 5 and pieces.call("#l_mur_vitre").size() == 1, "un mur vitré remplace le mur visé")
	e.annuler()
	ok(pieces.call("#l_mur").size() == 6 and pieces.call("#l_mur_vitre").is_empty(), "annuler remet le mur")
	trait_de.call("Labo", "Baril toxique", [b + v * 14, b + v * 14 + u * 8])
	ok(pieces.call("#l_baril").size() > 3, "les barils se suivent (%d)" % pieces.call("#l_baril").size())
	trait_de.call("Objets", "Clôture", [b + v * 18, b + v * 18 + u * 9])
	ok(pieces.call("nature/fence-simple").size() > 3, "la clôture aussi (%d)" % pieces.call("nature/fence-simple").size())
	await attendre(1.5)
	e._choisir("Gomme", "")
	var baril: Vector3 = pieces.call("#l_baril")[1]["pos"] + Vector3(0, 0.5, 0)
	var nb: int = pieces.call("#l_baril").size()
	for k in w.paysage._choses.size():        # sans écran, l'éditeur n'affiche rien de lui-même
		if w.paysage._choses[k].get("d", {}).get("modele", "") == "#l_baril" and not w.paysage._noeuds.has(k):
			w.paysage._creer(k)
	e._commencer()
	var oeil := baril + Vector3(0, 6, 1)
	e._vise = e._toucher(oeil, oeil.direction_to(baril), 20.0)
	e._gommer(true)
	e._lacher()
	ok(pieces.call("#l_baril").size() == nb - 1, "la gomme enlève le baril visé")
	e.annuler()
	ok(pieces.call("#l_baril").size() == nb, "annuler le remet")
	e.taille = 3.0
	faire.call("Sol", "Parquet de maison", b)
	ok(s.peint.en(b.x, b.z) == 12, "le parquet se peint sous terre")
	e.annuler()
	ok(s.peint.en(b.x, b.z) == 0, "et s'annule")
	faire.call("Sol", "Carrelage de labo", b)
	e.ouvrir("")
	faire.call("Sol", "Sable", p + Vector3(0, 0, 20))
	ok(w.gen.peint.en(p.x, p.z + 20) == 2, "le sable se peint à la surface")
	ok(e.enregistrer(), "enregistrée (%d Ko)" % (FileAccess.get_file_as_bytes(Retouches.chemin(r.nom)).size() / 1024))
	Reseau.retour_menu()
	await attendre(0.5)
	var nom := "essai auto dessous"
	DirAccess.remove_absolute(Monde.chemin(nom))
	for tour in 2:
		Reseau.carte = Retouches.lire("essai_auto_dessous")
		Reseau.jouer_solo(nom, 42)
		await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null, 90)
		m = get_tree().current_scene
		m.ciel.heure = 12.0
		j().pv = 1000.0
		s = m.sous_sols.par_id("alpha")
		if tour == 0:
			ok(s.espace(roche.x, roche.z) > 3.0, "la galerie creusée est là")
			ok(s.peint.en(b.x, b.z) == 10 and m.gen.peint.en(p.x, p.z + 20) == 2, "les sols peints aussi")
			sans_zombies()
			aller(p + Vector3(0, 0, 3))
			await attendre(0.5)
			var vers := Vector3(0, 0, -1)
			ok(m.sous_sols.cible(j().global_position, vers, j())["texte"].contains("verrouillée"), "sans carte, la porte reste fermée")
			m.actions.interagir("entree_grotte", 0)
			await attendre(0.8)
			ok(m.sous_sols.en(j().global_position) == null, "et on n'entre pas")
			var i := range(m.gen.caisses.size()).filter(func(k): return m.gen.caisses[k]["table"] == "carte_alpha")[0] as int
			ok(Inventaire.compter(m.contenu_caisse(i), "carte_alpha") == 1, "la carte attend là où elle est posée")
			donner("carte_alpha", 1)
			m.actions.interagir("entree_grotte", 0)
			ok(m.sous_sols.ouverts.has("alpha") and m.sous_sols.cible(j().global_position, vers, j())["texte"].begins_with("Entrer"), "la carte est validée, on propose d'entrer")
			m.actions.interagir("entree_grotte", 0)
			await jusqua(func(): return m.sous_sols.en(j().global_position) != null, 5)
		await attendre(2.0)
		ok(m.sous_sols.en(j().global_position) == s and absf(j().global_position.y - m.gen.hauteur(j().global_position.x, j().global_position.z)) < 0.6, "le joueur est debout dans la grotte%s (%.2f m du sol)" % [", partie rechargée" if tour else "", j().global_position.y - m.gen.hauteur(j().global_position.x, j().global_position.z)])
		if tour == 0:
			var blobs := func() -> Array: return m.entites.de_genre("zombie").filter(func(z): return z.type == "blob_zombie" and not z.mort)
			await jusqua(func(): return blobs.call().size() == 1, 6)
			ok(blobs.call().size() == 1, "le blob zombie est là")
			var z: Zombie = blobs.call()[0]
			await jusqua(func(): return z.global_position.distance_to(j().global_position) < 3.0, 12)
			ok(z.global_position.distance_to(j().global_position) < 3.0, "il vient attaquer (%.1f m)" % z.global_position.distance_to(j().global_position))
			var pv := z.pv
			z.blesser(10.0, null)
			var perdu := pv - z.pv
			pv = z.pv
			z.blesser(10.0, null, {"mal": "feu"})
			ok(pv - z.pv > perdu * 3.0, "le feu lui fait bien plus mal (%.0f contre %.0f)" % [pv - z.pv, perdu])
			z.blesser(999.0, j())
			ok(z.mort, "il meurt")
			m.enregistrer()
		else:
			var porte := s.porte()
			m.actions.teleporter(j(), porte + Vector3(0, 0.3, -2.5))
			await attendre(0.4)
			m.actions.interagir("sortie_grotte", 0)
			await jusqua(func(): return m.sous_sols.en(j().global_position) == null, 5)
			await attendre(1.5)
			ok(Vector2(j().global_position.x - p.x, j().global_position.z - p.z).length() < 8.0, "il ressort devant la porte")
			ok(m.sous_sols._la.is_empty(), "la grotte s'efface derrière lui")
		Reseau.retour_menu()
		await attendre(0.5)
	DirAccess.remove_absolute(Monde.chemin(nom))
	ok(Retouches.supprimer("essai_auto_dessous") != "echec" and not "essai_auto_dessous" in Retouches.cartes(), "la carte se supprime")


func _tout_relie(s: SousSol) -> bool:
	return s.coeurs.all(func(c): return s.espace(s.centre.x + c.x, s.centre.z + c.y) > 3.0)


func _garni(g: Generateur, b: Dictionary) -> bool:
	var t := Transform3D(Basis(Vector3.UP, b["rot"]), b["pos"]).affine_inverse()
	return g.caisses.any(func(c): return absf((t * c["pos"]).x) < b["t"]["l"] / 2 and absf((t * c["pos"]).z) < b["t"]["p"] / 2)


## La carte dessinée, une fois en jeu : tout y est vivant, et les morts le restent un moment.
func _carte_jouee(q: Vector3) -> void:
	print("Jouer sur sa carte")
	var nom := "essai auto carte"
	DirAccess.remove_absolute(Monde.chemin(nom))
	for tour in 2:
		Reseau.carte = Retouches.lire("essai_auto_carte")
		Reseau.jouer_solo(nom, 42)
		await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null, 90)
		m = get_tree().current_scene
		m.ciel.heure = 12.0
		j().pv = 1000.0
		var ici := func(genre: String) -> Array: return m.entites.de_genre(genre).filter(func(x): return not x.mort and x.global_position.distance_to(q) < 60.0)
		ok(m.garage.vehicules().any(func(v): return v.type == "moto" and Vector2(v.position.x - q.x, v.position.z - q.z).length() < 3.0), "la moto attend à sa place")
		aller(q + Vector3(-25, 0, -10))
		var les_miens := func() -> Array: return ici.call("zombie").filter(func(z): return z.donnees.get("lieu", "").begins_with("zombie/rodeur"))
		if tour == 0:
			await jusqua(func(): return les_miens.call().size() == 3, 8)
			ok(les_miens.call().size() == 3, "les trois rôdeurs sont là")
			ok(ici.call("bandit").size() == 1, "le pillard aussi")
			ok(ici.call("survivant").size() == 1, "le rescapé aussi")
			ok(ici.call("animal").any(func(a): return a.type == "cerf"), "le cerf aussi")
			les_miens.call()[0].blesser(9999.0, null)
			await attendre(3.0)
			aller(q + Vector3(0, 0, 420))
			await attendre(3.0)
			ok(les_miens.call().is_empty() and ici.call("survivant").is_empty(), "au loin, ils s'effacent")
			aller(q + Vector3(-25, 0, -10))
		await jusqua(func(): return les_miens.call().size() >= 2, 8)
		await attendre(2.5)
		ok(les_miens.call().size() == 2, "le mort n'est pas revenu (%d rôdeurs%s)" % [les_miens.call().size(), ", partie rechargée" if tour else ""])
		ok(ici.call("survivant").size() == 1, "un seul rescapé")
		if tour == 1:
			m.ciel.jour += 3
			aller(q + Vector3(0, 0, 420))
			await attendre(3.0)
			aller(q + Vector3(-25, 0, -10))
			await jusqua(func(): return les_miens.call().size() == 3, 8)
			ok(les_miens.call().size() == 3, "trois jours plus tard, ils sont de nouveau trois")
		m.enregistrer()
		Reseau.retour_menu()
		await attendre(0.5)
	DirAccess.remove_absolute(Monde.chemin(nom))
	DirAccess.remove_absolute(Retouches.chemin("essai_auto_carte"))


# ============================================================ Bâtir, fonder, peupler

func materiaux() -> void:
	vider_sac()
	for o in ["bois", "pierre", "planche", "fibre", "ferraille", "tissu"]:
		donner(o, 200)


## Cherche dans la ville une place où ce bâtiment tient : [x, z, quart].
func place_pour(v: Ville, type: String) -> Array:
	for r in range(6, 80, 2):
		for k in 24:
			var q := Vector2.from_angle(k * TAU / 24) * r
			for quart in 4:
				if v.chantiers.empeche(type, snappedf(q.x, 0.5), snappedf(q.y, 0.5), quart, j()) == "":
					return [snappedf(q.x, 0.5), snappedf(q.y, 0.5), quart]
	return []


func batir(v: Ville, type: String) -> int:
	var p := place_pour(v, type)
	if p.is_empty():
		return -1
	aller(v.plan.monde(Vector2(p[0], p[1])))
	v.chantiers.batir(type, p[0], p[1], p[2])
	return v.plan.terrains.size() - 1


var logis := -1

## Une maison achetée dans une ville qui n'est pas à moi.
func _batir_logis() -> void:
	print("Bâtir : une maison achetée en ville")
	calmer()
	materiaux()
	donner("branche", 40)
	donner("corde", 10)
	var v := m.ville
	var ventes := range(v.etats.size()).filter(func(i): return v.etats[i][0] == "vente")
	ok(ventes.size() == 4 and v.societe.gens.values().all(func(g): return not g["logis"] in ventes), "%d maisons à vendre, personne dedans" % ventes.size())
	logis = ventes.filter(func(i): return v.plan.terrains[i]["type"] == "maison")[0]
	var b: Batiment = v._plans[logis]
	var repere := v.plan.repere(v.plan.terrains[logis])
	var avant := m.structures.pieces.size()
	m.actions.teleporter(j(), repere * Vector3(b.porte.x, 0.3, b.p / 2 - 0.9))
	await attendre(0.5)
	var essayer := func(type: String, q: Vector3) -> bool:
		var n := m.structures.pieces.size()
		m.actions.construire(type, v.caler(logis, type, Transform3D(Basis(), repere * q)) if DB.PETITES.has(type) else Transform3D(Basis(), repere * q))
		return m.structures.pieces.size() == n + 1
	ok(not essayer.call("coffre", Vector3(b.l, 0, b.p)), "rien ne se pose avant l'achat")
	var c := v.cible(j().global_position, j().avant())
	ok(c.get("genre", "") == "maison", "à la porte, on me propose de l'acheter : %s" % c.get("texte", ""))
	j().fiche["argent"] = 10
	m.actions.interagir("maison", c["id"])
	ok(v.etats[logis][0] == "vente", "pas sans argent")
	j().fiche["argent"] = 2000
	m.actions.interagir("maison", c["id"])
	ok(v.etats[logis] == ["vendue", 1.0] and j().fiche["argent"] == 2000 - v.prix_maison(logis), "je l'achète")
	m.actions.teleporter(j(), repere * (v._pied_panneau(b) + Vector3(0, 0.3, 0.8)))
	await attendre(0.3)
	c = v.cible(j().global_position, j().avant())
	m.actions.interagir(c.get("genre", ""), c.get("id", 0))
	ok(m.interface.ecriteau.visible and m.interface.occupe(), "devant mon panneau, je peux écrire : %s" % c.get("texte", ""))
	m.interface.ecriteau._champ.text = "Le repaire"
	m.interface.ecriteau._finir()
	ok(v.texte_panneau(logis) == "Le repaire" and not m.interface.ecriteau.visible, "le panneau change")
	m.actions.teleporter(j(), repere * Vector3(b.porte.x, 0.3, b.p / 2 - 0.9))
	await attendre(0.3)
	var poses := 0
	for type: String in DB.PETITES:
		var fait := false
		for x in range(-4, 5):
			for z in range(-4, 5):
				if not fait and essayer.call(type, Vector3(x, 3.1 if type == "lit" else 0.0, z)):
					fait = true
		poses += int(fait)
	ok(poses == DB.PETITES.size(), "%d petites structures sur %d s'y posent" % [poses, DB.PETITES.size()])
	var n := m.structures.pieces.size()
	for type in ["fondation", "palissade", "garage", "potager"]:
		m.actions.construire(type, Transform3D(Basis(), repere * Vector3(0, 0.05, 0)))
	for q in [Vector3(b.porte.x, 0.05, b.p / 2 - 0.8), Vector3(b.l / 2, 0.05, 0), Vector3(0, 1.5, 1)]:
		m.actions.construire("coffre", Transform3D(Basis(), repere * q))
	ok(m.structures.pieces.size() == n, "ni les grandes, ni dans la porte, dans un mur ou en l'air")
	aller(v.plan.monde(Vector2(0, 8)))
	m.actions.construire("coffre", Transform3D(Basis(), v.plan.monde(Vector2(2, 8), 0.05)))
	ok(m.structures.pieces.size() == n, "ni ailleurs dans la ville")
	v.maitres[logis][0] = "autre"
	m.actions.teleporter(j(), repere * Vector3(b.porte.x, 0.3, b.p / 2 - 0.9))
	m.actions.demolir(m.structures.pieces.keys()[-1])
	ok(m.structures.pieces.size() == n, "personne d'autre n'y démolit")
	v.maitres[logis][0] = j().ident
	for k in 5:
		v.societe._nouveau_jour(m.ciel.jour)
	ok(v.societe.lots[logis]["etat"] == "vendue" and v.societe.gens.values().all(func(g): return g["logis"] != logis), "la ville n'y touche pas")
	await _recharger()
	ok(m.ville.etats[logis][0] == "vendue" and m.ville.maison_de(j(), repere * Vector3(0, 0.3, 1)) == logis and m.structures.pieces.size() == n, "elle est toujours à moi après une sauvegarde, meubles compris")
	ok(m.ville.texte_panneau(logis) == "Le repaire", "son panneau aussi")
	m.actions.teleporter(j(), m.lieu("village")["pos"] + Vector3(6, 0.5, 6))
	m.actions.construire("coffre", Transform3D(Basis(), j().global_position))
	ok(m.structures.pieces.size() == n, "rien ne se bâtit dans le Refuge")


func _batir_achat() -> void:
	print("Bâtir : dans la ville que l'on possède")
	calmer()
	await voir_mairie()
	materiaux()
	var n := m.ville.plan.terrains.size()
	batir(m.ville, "maison")
	m.ville.chantiers.batir("maison", 0.0, 0.0, 0)
	ok(m.ville.plan.terrains.size() == n, "impossible tant que la ville n'est pas à moi")
	m.ville.mairie.prendre(j().ident, "Essai.")
	ok(m.ville.etats[logis][0] == "vendue" and not m.ville.etats.any(func(e): return e[0] == "vente"), "la ville prise, ses maisons à vendre servent à ses habitants")


func _batir_piece() -> void:
	var p := place_pour(m.ville, "petite_maison")
	ok(not p.is_empty(), "il y a de la place pour une maison")
	var o := m.ville.plan.monde(Vector2(p[0], p[1]))
	aller(o + Vector3(3, 0, 0))
	await attendre(0.3)
	var avant := m.structures.pieces.size()
	var pose := m.structures.accrocher("coffre", o, 0.0)
	m.actions.construire("coffre", pose["t"])
	ok(m.structures.pieces.size() == avant + 1, "un coffre se pose en ville")
	await attendre(0.3)
	ok(m.ville._grille.is_point_solid(m.ville._case(Vector2(p[0], p[1]))), "les habitants le contournent")
	ok(m.ville.chantiers.empeche("petite_maison", p[0], p[1], p[2], j()) != "", "le coffre empêche de bâtir dessus")
	m.structures.detruire(m.structures.pieces.keys()[-1])
	await attendre(0.3)
	ok(not m.ville._grille.is_point_solid(m.ville._case(Vector2(p[0], p[1]))), "une fois retiré, on passe de nouveau")


func _batir_maison() -> void:
	var s := m.ville.societe
	var lits := s.lits_libres()
	var bois := Inventaire.compter(j().fiche["inv"], "bois")
	var i := batir(m.ville, "maison")
	ok(i >= 0 and m.ville.etats[i][0] == "chantier" and s.lots.size() == m.ville.plan.terrains.size(), "le chantier d'une maison est ouvert")
	ok(Inventaire.compter(j().fiche["inv"], "bois") == bois - DB.BATISSES["maison"]["cout"]["bois"], "les matériaux sont payés")
	var r := m.ville.plan._emprise(m.ville.plan.terrains[i])
	aller(m.ville.plan.monde(r.get_center() + Vector2(0, r.size.y / 2 + 1.5)))
	ok(m.ville.chantiers.a_cote(j().global_position) == i, "je suis à côté du chantier")
	for k in 6:
		m.ville.chantiers._aides.clear()
		m.actions.interagir("chantier", "%s:%d" % [m.ville.plan.id, i])
	ok(m.ville.etats[i][0] == "habitee", "quelques coups de main et la maison est finie")
	ok(s.lits_libres() > lits, "elle apporte des lits (%d puis %d)" % [lits, s.lits_libres()])
	await attendre(0.4)
	var dedans := m.ville._reseau(i)
	ok(dedans.get_point_count() > 0 and m.ville.portes[i] != null, "elle a une porte et un intérieur")
	var chemin := m.ville.trajet(m.ville.plan.monde(m.ville.plan.groupes[0]), m.ville._but(i, 0))
	ok(chemin.size() > 2, "un habitant sait y aller")
	var face := m.ville.plan.repere(m.ville.plan.terrains[i]) * Vector3(-1.5, 0.2, m.ville._plans[i].p / 2 + 2.6)
	aller(face)
	await attendre(0.3)
	await _regarder(m.ville.plan.repere(m.ville.plan.terrains[i]) * Vector3(-1.5, 1.0, m.ville._plans[i].p / 2))
	var visee := m.actions.destructible(j(), 3.6)
	ok(visee.get("detruire") is Array and visee["detruire"] == [m.ville.plan.id, "lot", i], "devant son mur, on peut la détruire : %s" % visee.get("texte", "rien"))
	await _tenir_e(3.4)
	ok(m.ville.etats[i][0] == "rien", "elle se démolit en restant appuyé")
	var mairie := range(m.ville.plan.terrains.size()).filter(func(k): return m.ville.plan.terrains[k]["type"] == "mairie")[0] as int
	m.ville.chantiers.demolir("lot", mairie)
	ok(m.ville.etats[mairie][0] == "habitee", "la mairie, non")


func _batir_parcelles() -> void:
	materiaux()
	var v := m.ville
	var champs := v.plan.champs.size()
	batir(v, "champ")
	ok(v.plan.champs.size() == champs + 1 and v.societe.champs_plus == 1, "un champ de plus")
	var etals := v.etals.size()
	batir(v, "etal")
	ok(v.etals.size() == etals + 1, "un étal de plus")
	var coffres := v.coffres.size()
	var i := batir(v, "entrepot")
	v.societe.batir_un_peu(i, 9.0, 1)
	v._appliquer()
	await attendre(0.3)
	ok(v.coffres.size() == coffres + 5 and v.societe.coffres.size() == Societe.COFFRES + 5, "un grenier : cinq caisses de plus")
	v.societe.coffres[-1][0] = {"id": "bois", "n": 7}
	var bois := v.stock("bois")
	v.chantiers.demolir("lot", i)
	ok(v.stock("bois") >= bois, "démolir un grenier ne perd pas ce qu'il contient")
	# Près des réserves, elles servent à fabriquer
	vider_sac()
	v.deposer("bois", 40)
	m.actions._maj_base(j())
	ok(j().fiche["stock"].get("bois", 0) >= 40, "les réserves de ma ville comptent pour construire")
	var avant := v.stock("bois")
	m.actions._payer(j(), {"bois": 10})
	ok(v.stock("bois") == avant - 10, "et c'est là que le bois est pris")


func _batir_sauvegarde() -> void:
	materiaux()
	var v := m.ville
	var i := batir(v, "petite_maison")
	var ajouts := v.chantiers.ajouts.duplicate(true)
	var champs := v.plan.champs.size()
	await _recharger()
	ok(m.ville.chantiers.ajouts == ajouts and m.ville.etats[i][0] == "chantier" and m.ville.plan.champs.size() == champs, "bâtiments et champs ajoutés sont toujours là")
	m.interface.ouvrir_menu("Construction")
	m.interface._cat["Construction"] = "Ville"
	m.interface._maj_page()
	await attendre(0.2)
	ok(m.interface._grilles["Construction"].get_child_count() == DB.BATISSES.size(), "l'onglet Ville montre tous les bâtiments")
	m.interface.fermer_menu()


var cite: Ville

## Un grand terrain libre pour fonder.
func terrain_libre() -> Vector3:
	for essai in 4000:
		var p := Vector3(randf_range(-360, 360), 0, randf_range(-360, 360))
		if m.gen.empeche_fonder(p) == "":
			return p
	return Vector3.INF


func _fonder() -> void:
	print("Fonder sa ville")
	calmer()
	sans_zombies()
	var p := terrain_libre()
	ok(p != Vector3.INF, "il existe un terrain où fonder : %s" % p)
	aller(p)
	await attendre(0.5)
	vider_sac()
	m.fondations.fonder(p, 1)
	ok(m.gen.fondees.is_empty(), "sans matériaux, rien")
	materiaux()
	# Une cabane se trouve déjà là, au bord : elle doit suivre le sol
	var o := p + Vector3(26, 0, 26)
	o.y = m.gen.hauteur(o.x, o.z)
	aller(o + Vector3(4, 0, 0))
	m.actions.construire("fondation", m.structures.accrocher("fondation", o, 0.0)["t"])
	var sid: int = -1 if m.structures.pieces.is_empty() else m.structures.pieces.keys()[-1]
	aller(p)
	var t := Time.get_ticks_msec()
	m.fondations.fonder(p, 1)
	print("    fondée en %d ms" % (Time.get_ticks_msec() - t))
	ok(m.gen.fondees.size() == 1, "la ville est fondée")
	cite = m.villes.get("fondee_1")
	ok(cite != null and cite.societe.proprietaire == j().ident and cite.societe.gens.is_empty(), "elle est à moi, et vide")
	ok(m.ville_en(p) == cite and cite.mairie.a_portee(j()) == (cite.registre.distance_to(j().global_position) < 6.0), "je suis dedans")
	var ecart := 0.0
	for k in 200:
		var q := p + Vector3(randf_range(-36, 36), 0, randf_range(-36, 36))
		ecart = maxf(ecart, absf(m.gen.hauteur(q.x, q.z) - cite.plan.centre.y))
	ok(ecart < 0.3, "le sol est plat (%.2f)" % ecart)
	if sid >= 0:
		var s: Vector3 = m.structures.pieces[sid]["t"].origin
		ok(absf(s.y - m.gen.hauteur(s.x, s.z)) < 0.8, "ma cabane a suivi le sol")
	await attendre(1.0)
	ok(j().global_position.y > cite.plan.centre.y - 0.3 and j().global_position.y < cite.plan.centre.y + 1.5, "je suis debout sur le nouveau sol (%.2f)" % (j().global_position.y - cite.plan.centre.y))
	var arbres := range(m.gen.nat_pos.size()).filter(func(i): return m.gen.nat_type[i].begins_with("arbre") and cite.plan.occupe(Vector2(m.gen.nat_pos[i].x - cite.plan.centre.x, m.gen.nat_pos[i].z - cite.plan.centre.z)) and m.gen.nat_pos[i].y > -100.0)
	ok(arbres.is_empty(), "plus d'arbre au milieu des rues")
	ok(m.gen.empeche_fonder(p + Vector3(60, 0, 0)) != "", "pas deux villes l'une sur l'autre")
	ok(cite.coffres.size() == 5, "cinq caisses de réserve l'attendent")
	m.interface.ouvrir_menu("Royaume")
	for r: String in PageRoyaume.RAYONS:
		m.interface.page_royaume._vue = "fondee_1"
		m.interface.page_royaume._rayon = r
		m.interface.page_royaume._hash = 0
		await attendre(0.15)
	m.interface.fermer_menu()
	cite.mairie.renommer("Maxville")
	ok(cite.plan.nom == "Maxville" and m.gen.fondees[0]["nom"] == "Maxville", "elle porte le nom que je lui donne")


func _fonder_maison() -> void:
	materiaux()
	for type: String in ["petite_maison", "maison", "champ", "etal"]:
		var n := cite.plan.terrains.size()
		var i := batir(cite, type)
		if not PlanVille.TAILLES.has(type):
			ok(i == n, "je bâtis : " + type)
			cite.societe.batir_un_peu(i, 9.0, 1)
			materiaux()
	cite._appliquer()
	ok(cite.societe.lits_libres() >= 4 and cite.societe.champs_plus == 1 and cite.etals.size() == 1, "%d lits, un champ, un étal" % cite.societe.lits_libres())


func _peupler() -> void:
	print("Peupler : aider les rescapés")
	vider_sac()
	var p := j().global_position + Vector3(1.5, 0.2, 0)
	var s := m.recrues.apparaitre(p, "faim")
	await attendre(0.4)
	m.actions.interagir("survivant", s.eid)
	ok(s.besoin == "faim", "les mains vides, on n'aide personne")
	m.interface.fermer_menu()
	donner("soupe", 1)
	donner("baies", 5)
	m.actions.interagir("survivant", s.eid)
	ok(s.maitre == j().ident and s.besoin == "" and Inventaire.compter(j().fiche["inv"], "baies") == 4, "nourri de quelques baies, il me suit")
	m.interface.fermer_menu()
	var nom := s.nom
	aller(cite.plan.monde(cite.plan.portes[0]["pos"] * 0.8))
	await jusqua(func(): return s.global_position.distance_to(j().global_position) < 6.0, 14.0)
	ok(s.global_position.distance_to(j().global_position) < 7.0, "il marche derrière moi (%.1f m)" % s.global_position.distance_to(j().global_position))
	aller(s.global_position + Vector3(1, 0, 0))
	m.actions.interagir("survivant", s.eid)
	ok(cite.societe.gens.size() == 1 and cite.societe.gens.values()[0]["nom"] == nom, "il s'installe dans ma ville")
	await attendre(0.5)
	ok(m.entites.de_genre("citoyen").any(func(c): return c.nom == nom), "on le voit dans la rue")
	# Loin de la ville, il part à pied
	aller(cite.plan.centre + Vector3(0, 0, 130))
	s = m.recrues.apparaitre(j().global_position + Vector3(1, 0.2, 0), "")
	s.maitre = j().ident
	m.actions.interagir("survivant", s.eid)
	ok(cite.societe.en_route.size() == 1, "l'autre part seul vers la ville")
	cite.societe.avancer(m.ciel.jour, m.ciel.heure + 6.0)
	ok(cite.societe.gens.size() == 2, "et il y arrive")
	# Tâches
	var g: Dictionary = cite.societe.gens.values()[0]
	cite.mairie.confier_tache(g["id"], "bucheron")
	ok(g["metier"] == "bucheron" and g["tache"] == "bucheron", "je lui donne une tâche")
	cite.mairie.confier_tache(g["id"], "boulanger")
	ok(g["metier"] == "bucheron", "pas de boulanger sans boulangerie")
	var deteste := Societe.deteste(g)
	g["tache"] = "bucheron"
	var refus := 0
	for k in 300:
		g["metier"] = deteste
		cite.societe._caracteres(1000 + k)
		refus += int(g.get("refus", -1) == 1000 + k)
	ok(refus > 25 and refus < 150, "un métier détesté finit souvent en bouderie (%d jours sur 300)" % refus)
	g["metier"] = "bucheron"
	g.erase("refus")


func _enlever() -> void:
	print("Peupler : enlever quelqu'un")
	var h := m.ville
	var n := h.societe.gens.size()
	aller(h.plan.centre + Vector3(0, 0, 4))
	await attendre(3.0)
	var c: Citoyen = null
	for x: Citoyen in h._corps.values():
		if x.metier != "garde" and not x.mort:
			c = x
			break
	ok(c != null, "un habitant à enlever")
	m.actions.teleporter(j(), c.global_position + Vector3(0.8, 0.1, 0))
	vider_sac()
	m.recrues.ligoter(j(), c)
	ok(h.societe.gens.size() == n, "sans corde, non")
	donner("corde", 1)
	en_main("corde")
	var nom := c.nom
	m.recrues.ligoter(j(), c)
	ok(h.societe.gens.size() == n - 1 and j().porte != 0, "ligoté, et sur mes épaules")
	await attendre(0.3)
	calmer()
	aller(cite.plan.centre + Vector3(3, 0, 6))
	await attendre(0.5)
	var ici := j().global_position
	await attendre(1.0)
	ok(j().global_position.distance_to(ici) < 0.1, "il ne pousse pas celui qui le porte")
	n = cite.societe.gens.size()
	m.actions.interagir("poser", 0)
	ok(j().porte == 0 and cite.societe.gens.size() == n + 1, "posé dans ma ville, il y reste")
	var g: Dictionary = cite.societe.gens.values()[-1]
	ok(g["nom"] == nom and g["captif"] == 1.0, "contre son gré")
	var jours := 0
	var evade := false
	for k in 30:
		cite.societe._caracteres(k)
		if not cite.societe.gens.has(g["id"]):
			evade = true
			break
		if not g.has("captif"):
			break
		jours += 1
	ok(evade or jours < 10, "il finit par s'enfuir ou par s'habituer (%s après %d jours)" % ["enfui" if evade else "adapté", jours])


func _ouvriers() -> void:
	print("Peupler : les blobs")
	var d := Blob.neuf()
	d.merge({"maitre": j().ident, "ordre": "suivre"})
	aller(cite.plan.centre + Vector3(3, 0, 6))
	m.ciel.heure = 9.0
	var b := m.entites.creer("blob", d, j().global_position + Vector3(1, 0.3, 0)) as Blob
	m.actions.ordonner_blob(b.eid, "cite:fondee_1:bucheron")
	ok(b.cite == "fondee_1" and b.tache == "bucheron", "un blob est employé par ma ville")
	await attendre(1.5)
	ok(cite.societe.ouvriers.get("bucheron", 0.0) > 0.5, "il compte dans la production")
	ok(await jusqua(func(): return b.etat == "frappe", 40.0), "il va à son poste et travaille")
	m.actions.ordonner_blob(b.eid, "cite:hauteroche:bucheron")
	ok(b.cite == "fondee_1", "pas dans une ville qui n'est pas à moi")


func _ateliers() -> void:
	print("Ma ville : forge, boutique et coffre tenus par des blobs")
	var s := cite.societe
	materiaux()
	s.batir_un_peu(batir(cite, "forge"), 9.0, 1)
	materiaux()
	batir(cite, "etal")
	cite._appliquer()
	var d := Blob.neuf()
	d.merge({"maitre": j().ident, "ordre": "suivre"})
	aller(cite.plan.centre + Vector3(3, 0, 6))
	for k in 2:
		m.entites.creer("blob", d.duplicate(true), j().global_position + Vector3(1 + k, 0.3, 0))
	var g := cite.mairie
	g.affecter_blob("forgeron", true)
	g.affecter_blob("marchand", true)
	g.affecter_blob("marchand", true)
	ok(s.ouvriers.get("forgeron", 0.0) > 0.4 and s.marchands() == 1 and s.blobs == 3, "un blob à la forge, un à la boutique, et plus aucun de libre")
	m.actions.teleporter(j(), cite.coffre_mairie + Vector3(0, 0.3, 0).lerp(cite.plan.centre + Vector3(0, 0.3, 0) - cite.coffre_mairie, 0.1))
	await attendre(0.4)
	var c := cite.cible(j().global_position, j().avant())
	ok(c.get("genre", "") == "coffre_ville", "le coffre de la mairie : %s" % c.get("texte", ""))
	m.actions.interagir("coffre_ville", cite.plan.id)
	await attendre(0.3)
	ok(m.interface._onglet == "Royaume" and m.interface.page_royaume._rayon == "Coffre", "il s'ouvre sur les réserves")
	vider_sac()
	donner("minerai_cuivre", 40)
	donner("bois", 30)
	var bois := s.stock("bois")
	g.ranger_au_coffre("", 9999)
	ok(s.stock("minerai_cuivre") == 40 and s.stock("bois") == bois + 30 and _compte("bois") == 0, "tout mon minerai et mon bois y entrent")
	g.regler("commande", "lingot_cuivre")
	for h in 30:
		s.avancer(0, s.fait + 1.0)
	var barres := s.stock("lingot_cuivre")
	ok(barres > 3 and s.stock("minerai_cuivre") == 40 - barres * 2, "le blob fond le cuivre : %d barres" % barres)
	for h in 96:
		s.avancer(0, s.fait + 1.0)
	ok(s.stock("lingot_cuivre") == 20 and s.stock("minerai_cuivre") == 0, "jusqu'à la dernière miette de minerai")
	ok(not s.a_vendre().has("lingot_cuivre"), "les barres ne partent pas sans mon accord")
	g.mettre_en_vente("lingot_cuivre", true)
	ok(s.a_vendre().get("lingot_cuivre", 0) == 20, "je les mets en vente")
	g.prendre_au_coffre("lingot_cuivre", 5)
	ok(_compte("lingot_cuivre") == 5 and s.stock("lingot_cuivre") == 15, "j'en reprends cinq au coffre")
	for r: String in PageRoyaume.RAYONS:
		m.interface.page_royaume._rayon = r
		m.interface.page_royaume._afficher()
	m.interface.fermer_menu()
	m.ciel.heure = 10.0
	var vendeur: Blob = m.entites.blobs_de(j().ident).filter(func(b): return b.tache == "marchand")[0]
	ok(await jusqua(func(): return cite.commerce_du_blob(vendeur) != "", 60.0), "le blob tient sa boutique : %s" % cite.commerce_du_blob(vendeur))
	m.actions.teleporter(j(), vendeur.global_position + vendeur.global_basis.z * 1.5 + Vector3(0, 0.2, 0))
	await attendre(0.2)
	m.actions.interagir("blob", vendeur.eid)
	await attendre(0.3)
	ok(m.interface.commerce.visible, "je commerce avec lui")
	m.interface.commerce.fermer()
	g.regler("commande", "")


func _ville_vivante() -> void:
	print("Ma ville : champs, lits, nouveaux venus, mairie")
	var s := cite.societe
	materiaux()
	batir(cite, "citerne")
	ok(s.citernes == 1 and s.eau_max() == Societe.CITERNE, "un récolteur d'eau")
	materiaux()
	var avant := s.lits_total()
	s.batir_un_peu(batir(cite, "dortoir"), 9.0, 1)
	ok(s.lits_total() - avant >= 10, "un dortoir : %d lits de plus" % (s.lits_total() - avant))
	for k in 6:
		var f := Societe.fiche_neuve()
		f.merge({"femme": k % 2 == 0, "age": 25}, true)
		var id := s.accueillir(f, m.ciel.jour)
		if k < 3:
			cite.mairie.confier_tache(id, "fermier")
	ok(s.sans_lit() == 0, "un lit pour chacun")
	cite.deposer("pain", 200)
	s.humeur = 0.8
	cite.mairie.regler("accueil", 2)
	var phases := {}
	var recolte := 0
	var legumes := s.stock("legumes")
	for jour in 7:
		for h in 24:
			s.avancer(0, s.fait + 1.0)
			phases[s.cultures.values()[0]["phase"]] = true
		recolte += s.produit_hier.get("legumes", 0)
	ok(phases.size() == 3 and recolte > 25, "semé, poussé, récolté : %d légumes en 7 jours, %d en réserve de plus" % [recolte, s.stock("legumes") - legumes])
	ok(s.gens.size() > 6 and s.gens.values().all(func(g): return g["age"] >= 18), "%d habitants, tous adultes : %s" % [s.gens.size(), s.journal[-1][1]])
	aller(cite.plan.centre + Vector3(3, 0, 6))
	# La nuit, tout le monde au lit, blobs compris
	var b: Blob = m.entites.de_genre("blob").filter(func(x): return x.cite == "fondee_1")[0]
	m.ciel.heure = 1.0
	m.ciel.jour += 1
	s.fait = m.ciel.jour * 24.0 + 1.0
	b._geste_ville = "repos"
	b._t = 0.0
	sans_zombies()
	await attendre(1.2)          # le temps que les nouveaux venus passent la porte
	for c: Citoyen in cite._corps.values():
		c.sort = "routine"
	cite._placer_tous()
	# Chacun dans son lit
	var couches := cite._corps.values().filter(func(c): return s.qui(c.id).get("logis", -1) >= 0)
	await jusqua(func():
		sans_zombies()
		return couches.all(func(c): return is_instance_valid(c) and c.etat == "dort"), 30)
	var debout := couches.filter(func(c): return not is_instance_valid(c) or c.etat != "dort")
	ok(couches.size() > 0 and debout.is_empty(), "%d ont un lit et y dorment, %d debout" % [couches.size() - debout.size(), debout.size()])
	ok(await jusqua(func(): return b.etat == "dort" and cite.batiment_a(b.global_position) >= 0, 45.0), "le blob aussi, dans un lit")
	# Le bureau de la mairie
	m.ciel.heure = 10.0
	ok(not cite.bureaux.is_empty(), "un bureau à la mairie")
	aller(cite.bureaux[0])
	cite.lire_registre(j())
	await attendre(0.3)
	ok(m.interface.page_royaume.is_visible_in_tree() and m.interface.page_royaume._vue == "fondee_1", "s'y asseoir ouvre la gestion de la ville")
	cite.mairie.choisir_plante("", "ble")
	for r: String in PageRoyaume.RAYONS:
		m.interface.page_royaume._rayon = r
		m.interface.page_royaume._afficher()
		await attendre(0.1)
	ok(s.choix_plantes.values()[0] == "ble", "je choisis ce qu'on sème")
	m.interface.fermer_menu()
	await attendre(0.5)
	m.interface._dialogue.visible = false      # laissé ouvert par un essai précédent
	var c: Citoyen = cite._corps.values()[0]
	aller(c.global_position + Vector3(0.5, 0, 0))
	m.actions.aborder_habitant(c.eid)
	await attendre(0.3)
	ok(m.interface.ordres.visible, "je donne un métier à n'importe qui")
	m.interface.ordres.fermer()
	m.interface.ordres.ouvrir(b)
	await attendre(0.3)
	ok(not m.interface.ordres._infos.is_empty(), "et à n'importe quel blob")
	m.interface.ordres.fermer()
	# Une partie d'avant avait des enfants : des âges, puis des fiches. Ce sont des adultes maintenant.
	for avant_ in [[2, 5], {9001: Societe.fiche_neuve().merged({"id": 9001, "metier": "enfant", "age": 3.0, "mere": 1, "parents": "A et B"}, true), 9002: Societe.fiche_neuve().merged({"id": 9002, "metier": "enfant", "age": 0.0}, true)}]:
		var vieux := Societe.new()
		vieux.preparer(cite.plan)
		var d := s.exporter().duplicate(true)
		d["enfants"] = avant_
		d["naissances"] = 2
		d.erase("cultures")
		vieux.importer(d)
		ok(vieux.gens.size() == s.gens.size() + 2 and vieux.accueil == 2 and vieux.gens.values().all(func(g): return g["age"] >= 18 and g["metier"] != "enfant"), "les parties d'avant se relisent, sans enfant")


func _palissade() -> void:
	print("Fonder : la palissade")
	ok(cite._mur == null and not m.zone_sure(cite.plan.centre), "sans palissade, les zombies entrent")
	cite.societe.defenses["palissade"] = 1
	cite.mairie.maj()
	await attendre(0.5)
	ok(cite._mur != null and m.zone_sure(cite.plan.centre), "palissade debout")
	var a := cite.plan.monde(cite.plan.portes[0]["pos"] * 1.25)
	ok(cite._dehors(a, cite.plan.centre).size() > 0, "on entre par la porte")


func _fonder_sauvegarde() -> void:
	print("Fonder : sauvegarde")
	var gens := cite.societe.gens.size()
	var n := cite.plan.terrains.size()
	var s := m.recrues.apparaitre(j().global_position + Vector3(2, 0.2, 0), "blessure")
	var nom := s.nom
	var niveau := cite.plan.centre.y
	await _recharger()
	cite = m.villes.get("fondee_1")
	ok(cite != null and cite.plan.nom == "Maxville" and cite.societe.proprietaire == j().ident, "ma ville est toujours là")
	ok(cite.societe.gens.size() == gens and cite.plan.terrains.size() == n and absf(cite.plan.centre.y - niveau) < 0.01, "avec ses habitants et ses bâtiments")
	ok(m.entites.de_genre("survivant").any(func(x): return x.nom == nom and x.besoin == "blessure"), "le blessé attend toujours")
	ok(m.entites.de_genre("blob").any(func(b): return b.cite == "fondee_1" and b.tache == "bucheron"), "le blob a gardé son travail")
	m.enregistrer()
	var d := m._lire(NOM)
	for cle in ["fondees", "recrues"]:
		d.erase(cle)
	for id: String in d["villes"].keys():
		if id.begins_with("fondee"):
			d["villes"].erase(id)
		else:
			d["villes"][id].erase("chantiers")
	_reecrire(d)
	await _recharger(false)
	ok(m.local != null and not m.villes.has("fondee_1"), "une partie d'avant se charge")


# ============================================================ Acheteurs et rescapés

func _acheteurs() -> void:
	print("Des visiteurs achètent à la ville")
	calmer()
	sans_zombies()
	var v := m.ville
	var s := v.societe
	aller(v.plan.monde(Vector2(0, 9)))
	m.ciel.heure = 10.0
	await attendre(1.5)
	m.negoce.battement()
	ok(s.ventes.is_empty(), "une ville sans maître ne reçoit pas de visiteurs")
	v.mairie.prendre(j().ident, "Essai.")
	s.deposer("legumes", 400)
	s.deposer("katana", 1)
	var etal := s.a_vendre()
	ok(etal.get("legumes", 0) > 0 and not etal.has("katana"), "les légumes en trop se vendent, pas mes armes (%s)" % etal)
	v.mairie.mettre_en_vente("katana", true)
	ok(s.a_vendre().has("katana"), "sauf si je le décide")
	v.mairie.mettre_en_vente("katana", false)
	var tresor := s.tresor
	var total := 0
	for k in 20:
		total += m.negoce.acheter(v, {"ville": "", "faction": "givre"})["argent"]
	ok(total > 0 and s.tresor == tresor + total and s.jours_de_vivres() >= 4.9, "vingt achats : +%d, il reste %.1f jours de vivres" % [total, s.jours_de_vivres()])
	s.deposer("bois", 300)
	m.negoce.battement()
	ok(s.ventes.has("heures"), "des visites sont prévues : %s" % [s.ventes["heures"]])
	var a := m.negoce.envoyer(v, {"ville": "", "faction": "givre"})
	tresor = s.tresor
	Engine.time_scale = 3.0
	ok(await jusqua(func(): return a._etape == "choisir", 110.0), "il arrive à l'étal (%s)" % a.global_position.distance_to(a.donnees["place"]))
	aller(a.global_position + Vector3(1.2, 0, 0))
	await attendre(0.1)
	m.actions.interagir("acheteur", a.eid)
	ok(m.interface._dialogue.visible, "on lui parle")
	m.interface._dialogue.visible = false
	ok(await jusqua(func(): return a._etape == "repartir", 30.0) and s.tresor > tresor, "il achète : +%d" % (s.tresor - tresor))
	ok(await jusqua(func(): return not is_instance_valid(a), 130.0), "il repart")
	Engine.time_scale = 1.0
	m.interface.ouvrir_menu("Royaume")
	m.interface.page_royaume._vue = "hauteroche"
	m.interface.page_royaume._rayon = "Commerce"
	m.factions.envoyer(j())
	m.interface.page_royaume._hash = 0
	await attendre(0.3)
	m.interface.fermer_menu()
	for f in Factions.FACTIONS:
		m.factions._ouvrir_guerre(j().ident, f)
	ok(m.negoce.origine(v).is_empty(), "en guerre avec tous, plus personne ne vient")
	m.factions.guerres.clear()
	calmer()
	a = m.negoce.envoyer(v, {"ville": "", "faction": "givre"})
	a.blesser(500.0, j())
	ok(m.factions.dette(j().ident, "givre") > 0, "tuer un visiteur est un crime")


func _rescapes() -> void:
	print("Ceux qu'on sauve")
	calmer()
	sans_zombies()
	aller(m.ville.plan.centre + Vector3(0, 0, 150))
	var s := m.recrues.apparaitre(j().global_position + Vector3(1.5, 0.2, 0), "blessure")
	await attendre(0.3)
	donner("bandage", 1)
	var avant := m.factions.relation(j().ident, "libres")
	m.actions.interagir("survivant", s.eid)
	var nom := s.nom
	ok(s.maitre == "" and s.rentre, "sans ville, il ne me suit pas")
	ok(m.factions.relation(j().ident, "libres") == avant + Recrues.GRATITUDE, "sa faction m'apprécie davantage")
	ok(m.recrues.usage(j(), s).is_empty(), "on ne peut pas le sauver deux fois")
	var soc := m.ville.societe
	soc.en_route[0][0] = soc.fait
	soc.avancer(m.ciel.jour, m.ciel.heure + 1.0)
	m.entites.retirer(s.eid)
	await _recharger()
	soc = m.ville.societe
	var ids := soc.gens.keys().filter(func(i): return soc.gens[i]["nom"] == nom and soc.gens[i].get("sauve_par", "") == j().ident)      # un autre peut porter le même nom
	ok(ids.size() == 1, "il est rentré à Hauteroche et s'en souvient, sauvegarde comprise")
	aller(m.ville.plan.monde(Vector2(0, 9)))
	m.ciel.heure = 10.0
	ok(await jusqua(func(): return m.ville._corps.has(ids[0]), 10.0), "on le croise en ville")
	var c: Citoyen = m.ville._corps[ids[0]]
	c.but = {}
	c.chemin = PackedVector3Array()
	c.etat = "repos"
	c.attente = 60.0
	c.placer(j().global_position + Vector3(2, 0, 0))
	m.ville._reconnaitre()
	ok(soc.gens[ids[0]].get("salue", -1) == m.ciel.jour, "il me salue")
	var argent: int = j().fiche["argent"]
	m.ville.parler(j(), c)
	ok(j().fiche["argent"] > argent and m.interface._dialogue.visible, "il me remercie : " + m.interface._dialogue_txt.text)
	m.interface._dialogue.visible = false
	# Avec une ville à moi : Hauteroche m'appartient
	m.ville.mairie.prendre(j().ident, "Essai.")
	aller(m.ville.plan.centre + Vector3(0, 0, 150))
	s = m.recrues.apparaitre(j().global_position + Vector3(1.5, 0.2, 0), "blessure")
	await attendre(0.3)
	donner("bandage", 1)
	m.actions.interagir("survivant", s.eid)
	ok(s.maitre == j().ident and not s.rentre, "avec une ville, il attend ma réponse")
	var eid := s.eid
	var n := soc.en_route.size()
	m.annexes.repondre(0)
	ok(not m.entites.liste.has(eid) and soc.en_route.size() == n + 1, "il part travailler dans ma ville")
	m.interface.fermer_menu()


## Grande carte : les visiteurs viennent d'une vraie ville voisine, et un rescapé retrouvé ailleurs me rejoint.
func _voisins() -> void:
	print("Villes voisines")
	calmer()
	var v := m.ville
	v.mairie.prendre(j().ident, "Essai.")
	var o := m.negoce.origine(v)
	ok(o.get("ville", "") != "" and o["ville"] != v.societe.nom, "un visiteur viendrait de %s" % o.get("ville", ""))
	var ailleurs: Ville = m.recrues.foyer(m.villes["blanchecombe"].plan.centre, "givre")
	ok(ailleurs.societe.faction == "givre", "un rescapé des neiges rentre à %s" % ailleurs.societe.nom)
	var fiche := Societe.fiche_neuve()
	fiche["sauve_par"] = j().ident
	var id := ailleurs.societe.accueillir(fiche, m.ciel.jour)
	aller(ailleurs.plan.monde(Vector2(0, 6)))
	ok(await jusqua(func(): return ailleurs._corps.has(id), 20.0), "je le retrouve chez lui")
	if not ailleurs._corps.has(id):
		return
	ok(m.recrues.retrouver(j(), ailleurs._corps[id]), "il se souvient de moi")
	var n := v.societe.en_route.size()
	m.annexes.repondre(0)
	ok(not ailleurs.societe.gens.has(id) and v.societe.en_route.size() == n + 1, "il part travailler à %s" % v.societe.nom)
	m.interface.fermer_menu()


# ============================================================ Panique : personne ne traverse un mur ni ne marche dans les airs

func _panique() -> void:
	print("Panique dans chaque ville et chaque village")
	Engine.time_scale = 3.0
	Engine.max_physics_steps_per_frame = 24
	for v: Ville in m.villes.values():
		# Les grandes villes ont toutes le même plan : celle de l'île suffit, la grande carte montre les villages
		if v.societe.gens.is_empty() or (m.grand and v.plan.modele != "village"):
			continue
		m.ciel.heure = 9.0
		aller(v.plan.monde(Vector2(0, 9)))
		await jusqua(func(): return v._corps.size() >= v.societe.gens.size(), 20)
		var gens := m.entites.de_genre("citoyen").filter(func(c): return c.ville == v)
		var avant := {}
		var murs := {}
		var airs := {}
		for tour in 2 if m.grand else 3:
			await attendre(2.0)
			for c: Citoyen in gens:
				if is_instance_valid(c) and (c.eid + tour) % 2 == 0:
					c.fuir()
			for k in 420:
				await get_tree().physics_frame
				for c: Citoyen in gens:
					if is_instance_valid(c) and not c.mort:
						_surveiller(c, avant, murs, airs)
				if k == 200:
					for c: Citoyen in gens:
						if c.sort == "fuite" and c.eid % 3 == 0:      # le danger passe, il repart au travail en chemin
							c.sort = "routine"
							c.but = {}
		ok(murs.is_empty(), "%s : %d habitants, aucun ne traverse un mur %s" % [v.plan.nom, gens.size(), murs.values().slice(0, 4)])
		ok(airs.is_empty(), "%s : tous ont les pieds au sol %s" % [v.plan.nom, airs.values().slice(0, 4)])
	Engine.time_scale = 1.0


func _surveiller(c: Citoyen, avant: Dictionary, murs: Dictionary, airs: Dictionary) -> void:
	var p := c.global_position
	var q: Vector3 = avant.get(c, p)
	avant[c] = p
	if not c.etat in ["marche", "course", "porte", "porte_eau"] or p.distance_to(q) < 0.001 or p.distance_to(q) > 0.5:
		return
	var espace := c.get_world_3d().direct_space_state
	var de := q + Vector3.UP * 1.85
	var r := espace.intersect_ray(PhysicsRayQueryParameters3D.create(de, p + Vector3.UP * 1.85 + (p - q).normalized() * 0.05, 1 | 2))
	if not r.is_empty() and not r["collider"].has_meta("porte_ville") and not murs.has(c.id):
		murs[c.id] = "%s %s en %s vers %s" % [c.nom, c.sort, c.ville.plan.local(p), c.but.get("lieu")]
	var bas := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.45, 1 | 2))
	if bas.is_empty() and not airs.has(c.id):
		airs[c.id] = "%s %s en %s, %.1f m au-dessus" % [c.nom, c.sort, c.ville.plan.local(p), p.y - c.ville.sol(p)]


func _epars() -> Array:
	return m.entites.de_genre("zombie").filter(func(z): return z.donnees.has("errant") and not z.mort)


func _errants() -> void:
	print("Zombies épars")
	j().fiche["pv_max"] = 1000000.0
	j().fiche["pv"] = 1000000.0
	j().repit = 0.0
	m.ciel.heure = 12.0
	var total := 0
	var bord := int(m.gen.demi / Errants.COTE)
	var t0 := Time.get_ticks_msec()
	for x in range(-bord, bord):
		for z in range(-bord, bord):
			total += m.errants.reste(Vector2i(x, z))
	ok(total > 1500, "%d zombies épars sur la carte en plein jour (%d ms pour tout tirer)" % [total, Time.get_ticks_msec() - t0])
	m.errants.actifs = true
	var sommes := []
	for k in 8:
		sans_zombies()
		_nature_libre()
		await attendre(2.6)
		sommes.append(_epars().size())
		ok(_epars().size() <= Errants.PLAFOND and _epars().all(func(z): return z.global_position.distance_to(j().global_position) > 40.0), "lieu %d : %d zombies, aucun tout près" % [k, sommes[-1]])
	ok(sommes.reduce(func(a, b): return a + b) > 60, "en moyenne %.1f autour du joueur" % (sommes.reduce(func(a, b): return a + b) / 8.0))
	while _epars().is_empty():
		_nature_libre()
		await attendre(2.6)
	m.errants.actifs = false
	var g: Dictionary = m.errants.liste.filter(func(x): return x["ids"].size() > 0)[0]
	var avant := m.errants.reste(g["cle"])
	m.entites.liste[g["ids"][0]].blesser(9999.0, null)
	m.errants._suivre(g, 2.0)
	ok(m.errants.reste(g["cle"]) == avant - 1, "un mort manque à son carré")
	m.errants.importer(bytes_to_var(var_to_bytes(m.errants.exporter())))
	ok(m.errants.reste(g["cle"]) == avant - 1, "et la sauvegarde s'en souvient")
	m.ciel.jour += 2
	ok(m.errants.reste(g["cle"]) >= avant, "un jour plus tard, d'autres sont venus")
	sans_zombies()


func _detonations() -> void:
	print("Le bruit attire")
	var ou := j().global_position
	for essai in 60:
		_nature_libre()
		ou = j().global_position
		if range(1, 9).all(func(k): return m.hordes.passe(ou + Vector3(k * 40, 0, 0))):
			break
	sans_zombies()
	m.errants.liste.clear()
	m.errants.actifs = true
	m.errants._derniere[j().eid] = ou
	j().en_cage = true                 # personne ne le voit : seul le bruit les guide
	var z := m.entites.creer("zombie", {"type": "rodeur", "errant": true}, ou + Vector3(80, 0.3, 0)) as Zombie
	z.global_position.y = m.gen.hauteur(z.global_position.x, z.global_position.z) + 0.2
	m.hordes.liste.clear()
	var h := m.hordes.ajouter(ou + Vector3(300, 0, 0), 6)
	await attendre(1.0)
	m.detonation(ou, 100.0, 200.0, 280.0, 1.0)
	ok(z.alerte() and h.get("appel", 0.0) == 0.0, "un coup de feu : le zombie à 80 m vient, la horde à 300 m n'entend pas")
	var d0 := z.global_position.distance_to(ou)
	await attendre(12.0)
	ok(is_instance_valid(z) and z.global_position.distance_to(ou) < d0 - 10.0, "il a avancé de %.0f m vers le bruit" % (d0 - z.global_position.distance_to(ou)))
	m.detonation(ou + Vector3(3, 0, 0), 100.0, 200.0, 1000.0, 1.0)
	ok(h.get("appel", 0.0) == 0.0, "une rafale ne compte qu'une fois")
	m.errants.liste.clear()
	sans_zombies()
	m.detonation(ou, 300.0, 350.0, 700.0, 1.0)
	var venus := m.errants.liste.filter(func(g): return g["but"] == ou)
	ok(h["but"] == ou and h["appel"] > m.temps_jeu, "une explosion : la horde se met en marche")
	ok(venus.size() > 0, "%d groupes épars aussi" % venus.size())
	var e0: float = h["pos"].distance_to(ou)
	for i in 40:
		m.hordes._avancer(h, 2.0)
		for g in m.errants.liste.duplicate():
			m.errants._suivre(g, 2.0)
		await attendre(0.25)
	ok(h["pos"].distance_to(ou) < e0 - 100.0, "la horde est passée de %d à %d m" % [e0, h["pos"].distance_to(ou)])
	print("    présents : %d, dont horde %d" % [m.errants.presents(ou), h["ids"].size()])
	j().en_cage = false


func _errants_reveil() -> void:
	print("Réveil après du bruit")
	var ou := j().global_position
	j().repit = m.temps_jeu + 40.0
	m.degager(j(), ou)
	var pres := func() -> int: return m.entites.de_genre("zombie").filter(func(z): return not z.mort and z.global_position.distance_to(ou) < 90.0).size()
	await attendre(12.0)
	for z in m.entites.de_genre("zombie"):
		if not z.mort and z.global_position.distance_to(ou) < 90.0:
			print("    reste ", z.donnees, " à ", z.global_position.distance_to(ou), " but ", z._but)
	ok(pres.call() == 0, "aucun zombie à 90 m après douze secondes (%d)" % pres.call())
	ok(m.hordes.liste.all(func(h): return h["but"].distance_to(ou) > 100.0) and m.errants.liste.all(func(g): return g["but"] != ou), "plus personne en chemin vers lui")
	m.errants.actifs = false
	m.hordes.maximum = 0
	m.hordes.liste.clear()
	sans_zombies()


# ============================================================ Vie du monde sans le joueur

func _nations() -> void:
	print("Nations : richesse et factions")
	var n := m.nations
	m.actions.teleporter(j(), Vector3(0, 60, 0))
	await jusqua(func(): return n._reparti, 10)
	ok(m.villes["libres_2"].societe.faction == "loups" and m.gen.lieu_id("libres_2")["faction"] == "loups", "les villages émancipés ont leur faction")
	print("    PIB : ", m.villes.values().map(func(v): return "%s %d (%s, %d gardes)" % [v.plan.nom, n.pib(v.plan.id), Nations.EQUIPEMENT[v.societe.armement][1], v.societe.gardes_presents().size()]))
	ok(n.pib("hauteroche") > n.pib("libres_1"), "une grande ville est plus riche qu'un village")
	var v: Ville = m.villes["libres_1"]
	var avant := n.pib("libres_1")
	for k in 12:
		n.commercer("libres_1", 400)
	ok(n.pib("libres_1") > avant + 300 and v.societe.armement >= 3, "commercer l'enrichit : %d puis %d, %s" % [avant, n.pib("libres_1"), Nations.EQUIPEMENT[v.societe.armement][1]])
	var riche := n.pib("libres_1")
	v.societe.peur = 1.0
	for id: int in v.societe.gens.keys().slice(0, 8):
		v.societe.deces(id, 1, "meurtre")
	n._fiche("libres_1")["jour"] = 0.0
	n._estimer(v, 0.5)
	ok(n.pib("libres_1") < riche * 0.75, "massacres et peur l'appauvrissent : %d" % n.pib("libres_1"))
	m.villes["libres_1"].societe.deposer("legumes", 300)
	m.villes["libres_3"].societe.prelever("legumes", 9999)
	v.societe.peur = 0.2
	n._commerce_du_jour()
	ok(n._fiche("libres_1")["jour"] > 0.0 and m.villes.values().any(func(x): return n._fiche(x.plan.id)["jour"] > 20.0), "les villes voisines commercent")
	n.declarer("libres", "vase")
	ok(n.en_guerre("vase", "libres"), "guerre entre factions")
	n.annexer(v, "vase")
	ok(v.societe.faction == "vase" and n.dossier("vase")["villes"].any(func(l): return l[0] == v.societe.nom), "une ville prise change de camp")
	m.interface.ouvrir_menu("Royaume")
	m.factions.envoyer(j(), "factions")
	await attendre(0.3)
	m.interface.fermer_menu()


func _nations_armes() -> void:
	print("Nations : armes à feu")
	var ou := plat()
	aller(ou + Vector3(0, 0, 70))
	var s := m.entites.creer("soldat", {"faction": "givre", "apparence": Apparence.hasard(), "taille": 1.8, "arme": "mitraillette"}, ou + Vector3(0, 0.3, 0)) as Soldat
	var z := m.entites.creer("zombie", {"type": "rodeur"}, ou + Vector3(12, 0.3, 0)) as Zombie
	ok(await jusqua(func(): return not is_instance_valid(z) or z.mort or z.pv < z.pv_max * 0.6, 12), "un soldat tire à la mitraillette")
	ok(s.global_position.distance_to(ou) < 6.0, "sans courir au contact")
	m.entites.retirer(s.eid)
	s = m.entites.creer("soldat", {"faction": "givre", "apparence": Apparence.hasard(), "taille": 1.8, "arme": ""}, ou + Vector3(0, 0.3, 0)) as Soldat
	await attendre(0.3)
	ok(s._arme == null and s.force < 10.0, "un pauvre se bat à mains nues")
	m.entites.retirer(s.eid)
	sans_zombies()


func _nations_eteinte() -> void:
	print("Nations : ville éteinte")
	var n := m.nations
	var v: Ville = m.villes["sables_1"]
	n.eteindre(v, "zombies")
	ok(v.societe.gens.is_empty() and n.pib("sables_1") == 0, "plus personne")
	m.actions.teleporter(j(), v.plan.monde(Vector2(0, 45), 0.5))
	j().fiche["pv"] = 100000.0
	ok(await jusqua(func(): return not n.eteintes["sables_1"]["ids"].is_empty(), 10), "les zombies l'occupent (%d)" % n.eteintes["sables_1"]["reste"])
	for i: int in n.eteintes["sables_1"]["ids"]:
		m.entites.liste[i].blesser(9999.0, j())
	ok(await jusqua(func(): return n.eteintes["sables_1"]["reste"] == 0, 6) and n.eteintes["sables_1"]["sauveur"] == j().ident, "le joueur la nettoie")
	m.actions.teleporter(j(), Vector3(0, 60, 0))
	await attendre(0.5)
	n.eteintes["sables_1"]["fin"] = 0.0
	ok(await jusqua(func(): return not n.eteintes.has("sables_1"), 6), "une faction la reprend : %s" % v.societe.faction)
	ok(v.societe.gens.size() >= 8 and m.factions.relation(j().ident, v.societe.faction) > 0, "%d colons, et ils sont reconnaissants" % v.societe.gens.size())


## Quarante jours sans rien faire.
func _nations_temps() -> void:
	print("Nations : quarante jours")
	var n := m.nations
	m.hordes.maximum = 0
	var drapeaux := {}
	for v: Ville in m.villes.values():
		drapeaux[v.plan.id] = v.societe.faction
	var prises := 0
	var mortes := {}
	for jour in 40:
		for h in 6:
			m.ciel.heure += 4.0
			if m.ciel.heure >= 24.0:
				m.ciel.heure -= 24.0
				m.ciel.jour += 1
			for v: Ville in m.villes.values():
				v.societe.avancer(m.ciel.jour, m.ciel.heure)
				v.societe.arrives.clear()
				v.societe.partants.clear()
			n.battement()
			for v: Ville in m.villes.values():
				if n.eteintes.has(v.plan.id):
					mortes[v.plan.id] = true
				if drapeaux[v.plan.id] != v.societe.faction:
					prises += 1
					drapeaux[v.plan.id] = v.societe.faction
		if jour % 10 == 9:
			print("    jour %d : habitants %s ; PIB %s ; guerres %s ; éteintes %s" % [m.ciel.jour, m.villes.values().map(func(v): return v.societe.gens.size()), Factions.FACTIONS.keys().map(func(f): return "%s %d/%d" % [f, n._villes_de(f).size(), n.pib_faction(f)]), n.guerres.keys(), n.eteintes.keys()])
			await attendre(0.05)
	ok(prises >= 1, "%d villes ont changé de drapeau, %d se sont éteintes" % [prises, mortes.size()])
	ok(Factions.FACTIONS.keys().filter(func(f): return not n._villes_de(f).is_empty()).size() >= 3, "plusieurs factions tiennent encore debout")
	ok(m.villes.values().filter(func(v): return v.societe.gens.size() > 5).size() >= 12, "le monde reste habité")


func _nations_sauvegarde() -> void:
	print("Nations : sauvegarde")
	m.nations.eteindre(m.villes["givre_1"], "zombies")
	var avant := {}
	for v: Ville in m.villes.values():
		avant[v.plan.id] = [v.societe.faction, m.nations.pib(v.plan.id)]
	await _recharger()
	var bon := m.villes.values().filter(func(v): return avant[v.plan.id][0] == v.societe.faction and absi(avant[v.plan.id][1] - m.nations.pib(v.plan.id)) <= maxi(avant[v.plan.id][1] / 3, 60)).size()
	ok(bon == m.villes.size(), "drapeaux et richesses retrouvés (%d sur %d)" % [bon, m.villes.size()])
	ok(m.nations.eteintes.has("givre_1") and m.villes["givre_1"].societe.eteinte, "la ville éteinte l'est toujours")


# ============================================================ Camps d'esclaves

func _bagne_places() -> void:
	print("Camps d'esclaves : où ils sont")
	var l := m.gen.bagnes
	ok(l.size() == Bagnes.CAMPS.size(), "%d camps placés" % l.size())
	for b: Dictionary in l:
		var bas := INF
		var haut := -INF
		for k in 12:
			var h: float = m.bagnes.ici(b, Vector2.from_angle(k * TAU / 12) * 17.0).y
			bas = minf(bas, h)
			haut = maxf(haut, h)
		var pres := m.gen.lieux.filter(func(x): return x["type"] != "bagne" and Vector2(x["pos"].x - b["pos"].x, x["pos"].z - b["pos"].z).length() < x["rayon"] + 50.0)
		ok(pres.is_empty() and haut - bas < 7.0, "%s : à l'écart, dénivelé %.1f m" % [b["nom"], haut - bas])


func _prendre(f: String) -> Dictionary:
	var b: Dictionary = m.gen.bagnes.filter(func(x): return x["faction"] == f)[0]
	var ou := m._point_autour(b["pos"], 60.0, 80.0)
	aller(ou if ou != Vector3.INF else b["pos"] + Vector3(60, 0, 0))
	await attendre(0.3)
	j().repit = 0.0
	var s := (m.annexes.bandit(j().global_position + Vector3(0, 0.2, 14)) if f == "pillards" else m.factions.recruter(f, j().global_position + Vector3(0, 0, 14), {})) as Soldat
	s.set_physics_process(false)
	m.actions.blesser_joueur(j(), 9999.0, s, {})
	await jusqua(func(): return not j().mort, 8)
	if is_instance_valid(s):
		m.entites.retirer(s.eid)
	return b


func _bagne_travail() -> void:
	print("Camps d'esclaves : le travail")
	m.ciel.heure = 9.0
	m.crochetage.imposee = -1.0
	m.actions.donner(j(), "bois", 7)
	Actions._porter(j().fiche, "corps", {"id": "manteau", "n": 1, "u": 9.0})
	var b := await _prendre("libres")
	var c := m.bagnes
	ok(j().fiche["bagne"] == b["id"] and not j().en_cage and j().global_position.distance_to(b["pos"]) < 12.0, "réveil dans le camp de la faction")
	ok(Inventaire.compter(j().fiche["inv"], "bois") == 0 and Inventaire.compter(j().fiche["inv"], "pioche_pierre") == 1 and j().objet_main == "pioche_pierre", "une pioche en main, et plus rien d'autre")
	await attendre(1.0)
	var v: Dictionary = c._vif(b)
	ok(v["g"].size() == 5 and v["e"].size() == 6, "5 gardes, 6 esclaves")
	ok(await jusqua(func(): return j().fiche["ordre"].get("genre", "") == "miner", 14), "un garde ordonne de miner")
	ok(m.entites.liste[v["g"][0]]._ennemi == null, "personne ne le frappe")
	var f: Vector3 = c.ici(b, Bagnes.FILONS[2])
	aller(c.ici(b, Bagnes.FILONS[2] * 0.8))
	await attendre(0.3)
	for k in 40:
		if j().fiche["ordre"].get("genre", "") != "miner":
			break
		m.actions.attaquer((f - j().global_position).normalized(), (f - j().global_position).normalized())
		await attendre(0.75)
	ok(j().fiche["ordre"]["genre"] == "porter", "huit coups de pioche, puis porter les pierres")
	aller(c.ici(b, Bagnes.TAS + Vector2(0, -2.6)))
	await attendre(0.3)
	var cible := c.cible(j().global_position, c.ici(b, Bagnes.TAS) - j().global_position, j())
	ok(cible.get("id", "") == "tas", "le tas de pierres se vise")
	m.actions.interagir("bagne", "tas")
	ok(j().fiche["ordre"]["genre"] == "repos", "il souffle")
	c._ordonner(j(), "miner", "Mine")
	j().fiche["ordre"]["reste"] = 2.0
	j().fiche["pv"] = 100.0
	ok(await jusqua(func(): return j().fiche["pv"] < 95.0, 25), "désobéir : un garde vient le frapper")
	ok(await jusqua(func(): return not c.puni(b["id"], j()), 30) and not j().mort and j().fiche["pv"] > 1.0, "la rossée s'arrête (%d pv)" % j().fiche["pv"])
	await attendre(3.0)
	var pv: float = j().fiche["pv"]
	await attendre(3.0)
	ok(j().fiche["pv"] >= pv, "ensuite, on le laisse")


func _geolier_emporte() -> void:
	print("Emporter un geôlier")
	var c := m.bagnes
	m.ciel.heure = 11.0
	for f: String in ["pillards", "libres"]:
		vider_sac()
		var b: Dictionary = m.gen.bagnes.filter(func(x): return x["faction"] == f)[0]
		aller(c.ici(b, Vector2(0, 45)))
		await jusqua(func(): return c._vif(b)["g"].size() == Bagnes.GARDES, 8)
		var v: Dictionary = c._vif(b)
		j().fiche["pv"] = 100000.0       # le camp entier vit, et peut s'en mêler
		for quoi: String in ["g", "e"]:
			if quoi == "e":              # la bagarre s'arrête, sinon les esclaves y passent
				for x: Entite in c._gens(v, "g") + c._gens(v, "e"):
					x.process_mode = Node.PROCESS_MODE_DISABLED
			var id: int = v[quoi][0]
			var n: int = v[quoi].size()
			var g: Entite = m.entites.liste[id]
			var nom := g.nom
			m.actions.teleporter(j(), g.global_position + Vector3(0.8, 0.1, 0))
			m.assommades.assommer(g)
			Inventaire.ajouter(j().fiche["inv"], "corde", 1)
			m.actions.interagir("emporter", id)
			await attendre(5.0)
			var s = m.entites.liste.get(j().porte)
			ok(s is Survivant and s.captif and s.noue and not m.entites.liste.has(id), "%s : %s sur les épaules" % [b["nom"], nom])
			ok(not id in v[quoi] and v[quoi].size() < n, "il n'est plus au camp")
			if s is Survivant:
				ok(Captifs.payeurs(s) != "", "rançon à demander à %s" % Captifs.payeurs(s))
				s.eveil = 0.0
				m.elevage.poser(j())
				await attendre(0.5)
				ok(j().porte == 0 and s.captif, "posé")
				m.entites.retirer(s.eid)
		if f == "libres":
			for i: int in v["g"].slice(1):
				m.entites.retirer(i)
			var g := m.entites.liste[v["g"][0]] as Geolier
			await _duel(g, "un geôlier")
		aller(b["pos"] + Vector3(400, 0, 0))
		await attendre(2.5)


func _bagne_evasion() -> void:
	print("Camps d'esclaves : s'évader")
	var c := m.bagnes
	var b := c.par_id(j().fiche["bagne"])
	var v: Dictionary = c._vif(b)
	m.ciel.heure = 1.0
	await attendre(6.0)
	ok(_dormeurs_du_camp(v) == 2, "la nuit, deux gardes dorment")
	j().accroupi = true
	aller(c.ici(b, Vector2.from_angle(Bagnes.BRECHE[0]) * 22.0))
	ok(await jusqua(func(): return j().fiche["bagne"] == "", 4), "sorti par la brèche")
	ok(not v["fuyards"].get(j().ident, true), "sans être vu")
	aller(c.ici(b, Bagnes.MALLE + Vector2(0, 1.4)))
	await attendre(0.5)
	ok(c.cible(j().global_position, c.ici(b, Bagnes.MALLE) - j().global_position, j()).get("id", "") == "malle", "la malle se vise")
	m.actions.interagir("bagne", "malle")
	ok(Inventaire.compter(j().fiche["inv"], "bois") == 7 and j().fiche["corps"] == "manteau" and j().fiche["usure"].get("corps", 0.0) >= 9.0, "affaires reprises, avec leur usure")
	m.ciel.heure = 9.0
	j().accroupi = false
	j().fiche["pv"] = 100000.0
	aller(c.ici(b, Vector2(0, 22)))
	ok(await jusqua(func(): return v["fuyards"].get(j().ident, false), 10), "revu devant la porte, il est pourchassé")
	ok(await jusqua(func(): return j().fiche["pv"] < 100000.0, 15), "et frappé")
	aller(c.ici(b, Vector2(0, 120)))
	ok(await jusqua(func(): return not v["fuyards"].has(j().ident), 5), "semé")


func _dormeurs_du_camp(v: Dictionary) -> int:
	return v["g"].filter(func(i): return m.entites.liste[i].dort()).size()


func _bagne_revolte() -> void:
	print("Camps d'esclaves : la révolte")
	j().fiche["pv"] = 100.0
	var c := m.bagnes
	var b := await _prendre("pillards")
	ok(j().fiche["bagne"] == b["id"], "abattu par un pillard : camp des pillards")
	await attendre(1.5)
	var v: Dictionary = c._vif(b)
	var x := m.entites.liste[v["e"][0]] as Esclave
	j().fiche["pv"] = 100000.0
	aller(x.global_position + Vector3(1.0, 0, 0))
	m.actions.interagir("voyageur", x.eid)
	ok(m.annexes._attente.get(j().ident, {}).get("genre", "") == "bagne", "on peut lui parler")
	for i: int in v["e"]:
		m.entites.liste[i].gagne = true
	aller(x.global_position + Vector3(1.0, 0, 0))
	m.actions.interagir("voyageur", x.eid)
	m.annexes.repondre(0)
	ok(v["e"].all(func(i): return m.entites.liste[i].revolte), "tous se soulèvent")
	ok(await jusqua(func(): return v["g"].any(func(i): return not m.entites.liste.has(i) or m.entites.liste[i].pv < m.entites.liste[i].pv_max), 20), "ils frappent les gardes")
	for i: int in v["g"].duplicate():
		if m.entites.liste.has(i):
			m.entites.liste[i].blesser(9999.0, j())
	ok(await jusqua(func(): return j().fiche["bagne"] == "", 5), "plus de garde : libre")
	ok(c.etats[b["id"]]["gardes"] == 0 and c.etats[b["id"]]["retour"] > c._date() + 2.0, "le camp reste vide quelques jours")
	ok(c.preneur(j()).is_empty() and not c.tenu(b["id"]), "personne n'y est plus enfermé")
	aller(b["pos"] + Vector3(400, 0, 0))
	await attendre(2.5)
	c.etats[b["id"]]["retour"] = c._date() - 0.1
	ok(await jusqua(func(): return c.etats[b["id"]]["gardes"] == 5 and c.etats[b["id"]]["esclaves"] == 6, 5), "puis il se repeuple")


func _bagne_ou_prison() -> void:
	print("Camps d'esclaves ou prison")
	j().fiche["pv"] = 100.0
	aller(m.ville.plan.monde(Vector2(0, 45), 0.5))
	ok(await jusqua(func(): return m.ville._corps.values().any(func(c): return c.metier == "garde"), 20), "des gardes en ville")
	var g: Citoyen = m.ville._corps.values().filter(func(c): return c.metier == "garde")[0]
	j().repit = 0.0
	m.actions.blesser_joueur(j(), 9999.0, g, {})
	await jusqua(func(): return not j().mort, 8)
	ok(j().fiche["geole"] == "hauteroche" and j().fiche["bagne"] == "", "abattu par un garde en ville : la prison")
	m.ville.prison._liberer(j())
	m.ville.prison._fermer.rpc(false)


func _bagne_sauvegarde() -> void:
	print("Camps d'esclaves : sauvegarde")
	j().fiche["pv"] = 100.0
	m.actions.donner(j(), "bois", 3)          # la prison vient de lui vider les poches
	var b := await _prendre("vase")
	var places := m.gen.bagnes.duplicate(true)
	var decors := m.gen.decors.size()
	m.enregistrer()
	Reseau.sauvegarde = ""
	Reseau.retour_menu()
	await attendre(0.5)
	Reseau.jouer_solo(NOM, 0)
	await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null, 90)
	m = get_tree().current_scene as Monde
	ok(m.gen.bagnes == places and m.gen.decors.size() == decors, "les camps n'ont pas bougé")
	ok(j().fiche["bagne"] == b["id"] and j().global_position.distance_to(b["pos"]) < 20.0, "toujours esclave")
	ok(j().ident in m.bagnes.malles[b["id"]], "ses affaires sont toujours dans la malle")
	ok(await jusqua(func(): return not m.bagnes._vif(b)["g"].is_empty() and j().fiche["ordre"].get("genre", "") != "", 15), "les gardes et leurs ordres aussi")


# ============================================================ Arènes de gladiateurs

func _glad_aller(id: String) -> void:
	m.actions.teleporter(j(), m.colisees.point(id, 5.2 / m.colisees.lieux[id]["d"]["dehors"], m.colisees.lieux[id]["d"]["dehors"] + 4.2, 0.3))
	await attendre(0.3)


func _glad_lieux() -> void:
	print("Arènes de gladiateurs")
	ok(m.colisees.lieux.size() == 5, "%d arènes debout" % m.colisees.lieux.size())
	for id: String in m.colisees.lieux:
		await _glad_aller(id)
		var p := j().global_position
		var c := m.colisees.cible(p, m.colisees.comptoir(id) - p, j())
		ok(c.get("genre", "") == "jeux" and absf(p.y - m.colisees.lieux[id]["pos"].y) < 0.6, "%s : on peut parler au maître des jeux" % m.colisees.lieux[id]["nom"])
	# L'escalier mène aux gradins, le mur invisible garde la fosse
	var d: Dictionary = m.colisees.lieux["arene"]["d"]
	m.actions.teleporter(j(), m.colisees.point("arene", PI / 2, d["dehors"] + 2.0, 0.3))
	j().lacet = PI / 2
	Input.action_press("avant")
	await jusqua(func(): return Vector2(j().global_position.x - m.colisees.lieux["arene"]["pos"].x, j().global_position.z - m.colisees.lieux["arene"]["pos"].z).length() < d["podium"], 7)
	await attendre(1.0)
	Input.action_release("avant")
	var q: Vector3 = j().global_position - m.colisees.lieux["arene"]["pos"]
	ok(absf(q.y - d["mur"]) < 0.4 and Vector2(q.x, q.z).length() > d["piste"], "l'escalier monte aux gradins (%.1f m de haut), sans tomber dans la fosse" % q.y)


func _glad_defis() -> void:
	print("Défis")
	vider_sac()
	donner("epee", 1)
	en_main("epee")
	donner("pistolet", 1)
	j().fiche["arene"] = {"gloire": 0, "jours": {}, "record": 0}
	await _glad_aller("arene")
	m.jeux.choisir("arene", "monstre")
	ok(m.jeux.parties.is_empty(), "un défi verrouillé est refusé")
	j().fiche["arene"]["gloire"] = 40
	for d: Dictionary in Jeux.DEFIS:
		if d["genre"] == "bete":
			continue
		await _glad_aller("arene")
		j().fiche["pv"] = j().fiche["pv_max"]
		var avant: int = j().fiche["argent"]
		m.jeux.choisir("arene", d["id"])
		var c: Dictionary = m.jeux.parties.get(j().ident, {})
		if c.is_empty():
			ok(false, "%s : ne démarre pas" % d["nom"])
			continue
		await attendre(0.4)
		var main := j().objet_main
		var dedans := m.colisees.fosse(j().global_position) == "arene" and m.arenes.position_sure(j()).distance_to(m.colisees.comptoir("arene")) < 7.0
		var t := 0.0
		while m.jeux.parties.has(j().ident) and t < 60.0:
			j().repit = m.temps_jeu + 2.0
			if c["etat"] == "combat":
				if d["genre"] == "survie":
					c["t"] = maxf(c["t"], 57.0)
				if c.has("feu") and d["genre"] == "course":
					j().global_position = c["feu"] + Vector3.UP * 0.1
				if d["genre"] == "sansfin" and c["score"] >= 5:
					m.arenes.perdre(j())
				for i: int in c["ids"].duplicate():
					var e = m.entites.liste.get(i)
					if e is Entite and not e.mort and e.donnees["camp"] == "b":
						e.blesser(500.0, j())
			await attendre(0.1)
			t += 0.1
		var recu: int = j().fiche["argent"] - avant
		ok(dedans and recu >= d["gain"] and main == d.get("arme", "epee"), "%s : gagné, %d éclats, arme %s" % [d["nom"], recu, main if main != "" else "aucune"])
		await attendre(0.9)
		m.interface.arene.fermer()
	ok(Inventaire.compter(j().fiche["inv"], "fleche") == 0, "les flèches prêtées sont rendues")
	ok(m.entites.liste.values().filter(func(e): return e.donnees.has("jeu")).is_empty() and m.colisees.lieux["arene"]["ouverte"], "le sable est vide, la grille est rouverte")
	ok(j().fiche["arene"]["gloire"] > 40, "gloire : %d" % j().fiche["arene"]["gloire"])


func _glad_perdre() -> void:
	print("Perdre")
	await _glad_aller("arene_ocreval")
	j().fiche["pv"] = 60.0
	j().repit = 0.0
	var avant := j().global_position
	m.jeux.choisir("arene_ocreval", "affames")
	var p0: float = 60.0
	await jusqua(func(): return m.jeux.parties.is_empty(), 100)
	await attendre(1.0)
	ok(j().global_position.distance_to(avant) < 3.0 and not j().mort and j().fiche["pv"] <= p0, "immobile, il perd et se retrouve dehors avec %d PV" % j().fiche["pv"])
	ok(Inventaire.compter(j().fiche["inv"], "epee") == 1 and j().objet_main == "epee", "il garde ses affaires")
	m.interface.arene.fermer()


func _glad_pari() -> void:
	print("Paris")
	await _glad_aller("arene")
	j().fiche["argent"] = 500
	m.jeux.ouvrir(j(), "arene")
	var cote: float = m.jeux._affiches["arene"][0]["cote"]
	m.interface.arene.fermer()
	m.jeux.parier("arene", 0, 100)
	ok(j().fiche["argent"] == 400, "la mise est versée")
	await attendre(6.0)
	m.jeux.choisir("arene", "poings")
	ok(m.jeux.parties.size() == 1 and m.jeux.parties[j().ident]["defi"]["id"] == "pari", "un seul spectacle à la fois")
	var fini := await jusqua(func(): return m.jeux.parties.is_empty(), 120)
	ok(fini and j().fiche["argent"] in [400, 500, 400 + roundi(100 * cote)], "les deux gladiateurs se battent jusqu'au bout : %d éclats en poche" % j().fiche["argent"])


func _glad_bete() -> void:
	print("Combat de bêtes")
	await _glad_aller("arene")
	var a := m.entites.creer("animal", {"type": "loup", "maitre": j().ident, "ordre": "suivre", "compagnon": true, "naissance": -1000.0}, j().global_position + Vector3(1.5, 0.2, 0)) as Animal
	await attendre(0.5)
	j().fiche["arene"] = {"gloire": 5, "jours": {}, "record": 0}
	m.jeux.choisir("arene", "bete")
	ok(m.jeux.parties.size() == 1 and m.colisees.fosse(a.global_position) == "arene", "l'animal entre dans l'arène")
	var c: Dictionary = m.jeux.parties[j().ident]
	var coups := await jusqua(func(): return c["etat"] == "combat" and a.pv < a.pv_max, 30)
	await jusqua(func(): return m.jeux.parties.is_empty(), 120)
	ok(coups and c.has("gagne"), "les deux bêtes se battent (%s)" % ("gagné" if c.get("gagne", false) else "perdu"))
	await attendre(0.5)
	ok(is_instance_valid(a) and not a.mort and a.pv > 0.0 and a.global_position.distance_to(j().global_position) < 9.0, "il revient à son maître, vivant (%d PV, à %.1f m)" % [a.pv, a.global_position.distance_to(j().global_position)])


func _arenes_editeur() -> void:
	print("Arènes dans l'éditeur")
	var r := Retouches.new()
	r.graine = 42
	r.nom = "essai_auto_arenes"
	r.generation = 4
	var ouvrir := func() -> Monde:
		await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.has_node("Editeur"), 90000)
		return get_tree().current_scene
	Reseau.editer(r)
	var w: Monde = await ouvrir.call()
	var e: Editeur = w.get_node("Editeur")
	ok(w.colisees.lieux.size() == 5, "%d arènes sur une carte neuve" % w.colisees.lieux.size())
	var clic := func(e: Editeur, outil: String, p: Vector3) -> void:
		e._choisir("Lieux", outil)
		e._curseur = p
		e._commencer()
		e._cliquer()
		e._finir()
	clic.call(e, Editeur.OTER_BOURG, w.colisees.lieux["arene_ocreval"]["pos"])
	await attendre(1.0)
	w = await ouvrir.call()
	e = w.get_node("Editeur")
	ok(w.colisees.lieux.size() == 4 and not w.colisees.lieux.has("arene_ocreval"), "supprimer une arène")
	var p := Vector3.INF
	for k in 4000:
		var q := Vector3(randf_range(-1300, 1300), 0, randf_range(-1300, 1300))
		q.y = w.gen.hauteur(q.x, q.z)
		if q.y > 4.0 and e._place_libre(q, 45.0, ""):
			p = q
			break
	clic.call(e, Editeur.NEUVE, p)
	await attendre(1.0)
	w = await ouvrir.call()
	ok(w.colisees.lieux.has("arene_plus_1") and w.colisees.lieux["arene_plus_1"]["pos"].distance_to(p) < 1.0, "poser une nouvelle arène")
	Reseau.retour_menu()
	await attendre(0.5)
# ============================================================ Casino

## Joue n parties et renvoie [ce qui est rendu pour 100 misés, parties restées bloquées].
func _casino_rend(jeu: String, arg: Variant, n: int, suite: Callable) -> Array:
	var p := PartieCasino.new(jeu)
	p.alea.seed = 7
	var c := [0, 0]
	p.bourse = func() -> int: return 100000
	p.payer = func(x: int) -> void: c[int(x < 0)] += absi(x)
	var bloque := 0
	for i in n:
		var v := p.agir("miser", arg)
		for k in 200:
			if v["phase"] != "jeu":
				break
			var a: Array = suite.call(v)
			v = p.agir(a[0], a[1])
		bloque += int(v["phase"] != "fini")
	return [100.0 * c[1] / maxi(c[0], 1), bloque]


func _casino_regles() -> void:
	print("Casino : les règles")
	var rien := func(_v): return ["", null]
	for l: Array in [["machine", 10, rien], ["roulette", {"rouge": 10, "d2": 10, "c1": 10}, rien], ["baccara", {"joueur": 20, "banque": 20}, rien], ["craps", {"passe": 10, "champ": 10}, func(_v): return ["lancer", null]], ["sic_bo", {"petit": 10, "f3": 10}, rien],
		["roue", {"1": 10, "2": 10}, rien], ["bataille", 10, func(_v): return ["guerre", null]], ["course", [10, 2], rien],
		["blackjack", 20, func(v): return ["tirer" if v["totaux"][v["active"]] < 12 or (v["totaux"][v["active"]] < 17 and v["total_croupier"] >= 7) else "rester", null]]]:
		var r := _casino_rend(l[0], l[1], 12000, l[2])
		ok(r[1] == 0 and r[0] > 78.0 and r[0] < 104.0, "%s rend %.0f éclats pour 100 misés" % [l[0], r[0]])
	for n in range(1, PartieCasino.KENO_MAX + 1):          # calculé : au hasard, les gros lots font trop varier
		var c := func(a: int, b: int) -> float: return range(b).reduce(func(x, i): return x * (a - i) / (i + 1.0), 1.0)
		var p := PartieCasino.paie_keno(n)
		var s: float = p.keys().reduce(func(x, k): return x + p[k] * c.call(10, k) * c.call(30, n - k) / c.call(40, n), 0.0)
		ok(s > 0.85 and s < 0.95 and _casino_rend("keno", [10, range(1, n + 1)], 50, rien)[1] == 0, "keno à %d numéros rend %.0f pour 100" % [n, s * 100])
	var r := _casino_rend("poker", 10, 60, func(_v): return ["suivre", null])
	ok(r[1] == 0 and r[0] > 20.0 and r[0] < 180.0, "poker : 60 parties jusqu'au bout")
	ok(_casino_rend("video_poker", 10, 500, func(_v): return ["changer", [0, 1]])[1] == 0, "vidéo poker : 500 parties jusqu'au bout")
	# Mains : du plus faible au plus fort
	var mains := [[0, 15, 4, 19, 8, 23, 12], [0, 13, 4, 19, 8, 23, 25], [0, 13, 4, 17, 8, 23, 25], [0, 13, 26, 17, 8, 23, 25], [12, 13, 1, 15, 3, 21, 23], [1, 3, 5, 7, 9, 24, 25], [0, 13, 26, 4, 17, 21, 23], [0, 13, 26, 39, 17, 21, 23], [12, 0, 1, 2, 3, 24, 23], [12, 11, 10, 9, 8, 13, 14]]
	ok(range(10).all(func(i): return PartieCasino.valeur(mains[i])[0] == i), "les dix mains de poker sont reconnues %s" % [mains.map(func(x): return PartieCasino.valeur(x)[0])])
	ok(PartieCasino.mieux(PartieCasino.valeur([0, 13, 12, 4, 6]), PartieCasino.valeur([26, 39, 11, 17, 19])) > 0, "à paire égale, la plus haute carte gagne")
	ok(PartieCasino.total([12, 25, 7]) == 21 and PartieCasino.total([12, 11]) == 21 and PartieCasino.total([8, 9, 10]) == 30, "l'as vaut 1 ou 11")
	# Rien ne se gagne avec une demande truquée
	var p := PartieCasino.new("roulette")
	var paye := [0]
	p.bourse = func() -> int: return 100000
	p.payer = func(x: int) -> void: paye[0] += x
	for faux: Variant in [null, -50, {"rouge": -50}, {"rouge": 9999}, {"n99": 10}, {"n-1": 10}, {5: 10}, {"rouge": 5.5}, {}, "rouge", [1, 2]]:
		p.agir("miser", faux)
	ok(paye[0] == 0 and p.phase == "mise", "mises truquées refusées")
	p = PartieCasino.new("blackjack")
	p.bourse = func() -> int: return 3
	ok(p.agir("miser", 10)["phase"] == "mise", "pas de mise à crédit")
	p.bourse = func() -> int: return 1000
	for i in 40:
		var v := p.agir("miser", 10)
		if v["phase"] == "jeu":
			ok(v["croupier"][1] == -1 and not v.keys().any(func(c): return c.begins_with("_")), "la carte cachée du croupier n'est pas envoyée")
			break


func _casino_ville() -> void:
	print("Casino : la ville")
	var v: Ville = m.villes.get("casino")
	ok(v != null, "la ville du casino a trouvé sa place")
	if v == null:
		return
	var plan := v.plan
	ok(plan.centre.distance_to(m.lieu_par_id("ocreval")["pos"]) < 1600.0 and m.gen.milieu_en(plan.centre.x, plan.centre.z) == "desert", "en plein désert, à %d m d'Ocreval" % plan.centre.distance_to(m.lieu_par_id("ocreval")["pos"]))
	var gene := []
	for i in plan.terrains.size():
		var e := plan._emprise(plan.terrains[i])
		for k in i:
			if e.intersects(plan._emprise(plan.terrains[k])):
				gene.append([plan.terrains[i]["type"], plan.terrains[k]["type"]])
		if (plan.masses + plan.champs + plan.rues + [plan.cimetiere, plan.halle]).any(func(r): return r.intersects(e)):
			gene.append([plan.terrains[i]["type"], i, "mord sur autre chose"])
		if not [e.position, e.end, Vector2(e.position.x, e.end.y), Vector2(e.end.x, e.position.y)].all(func(q): return plan.dedans(q, 0.5)):
			gene.append([plan.terrains[i]["type"], i, "sort de l'enceinte"])
	for d in plan.decor:
		if d["solide"] and d["modele"] != "#c_salle" and not d.has("y"):
			var e := PlanVille.emprise_decor(d)
			if plan.masses.any(func(r): return r.intersects(e)) or plan.terrains.any(func(t): return plan._emprise(t).intersects(e)):
				gene.append(d["modele"])
	ok(gene.is_empty(), "rien ne se chevauche %s" % [gene])
	await v.dresser(func(_x: float): pass)
	ok(v.prison.existe() and v.societe.gens.size() >= 15, "%d habitants, une prison" % v.societe.gens.size())
	var jeux := {}
	for t: Dictionary in m.casino.tables():
		jeux[t["jeu"]] = jeux.get(t["jeu"], 0) + 1
	ok(PartieCasino.JEUX.keys().all(func(x): return jeux.has(x)), "les douze jeux sont là : %s" % [jeux])


func _casino_jouer() -> void:
	print("Casino : jouer")
	var v: Ville = m.villes["casino"]
	calmer()
	var ui := m.interface.casino
	var muets := []
	# On entre à pied par la grande porte
	m.actions.teleporter(j(), v.plan.monde(Vector2(0, -8), 0.3))
	await attendre(1.0)
	j().lacet = 0.0
	Input.action_press("avant")
	await attendre(2.2)
	Input.action_release("avant")
	var q := j().global_position - v.plan.centre
	ok(q.z < -13.5 and m.casino.dedans(j().global_position), "on entre dans le casino en marchant (z = %.1f)" % q.z)
	ok(m.paysage.abri(j().global_position) > 0.5, "il y fait bon")
	var vus := {}
	for t: Dictionary in m.casino.tables():
		if vus.has(t["jeu"]):
			continue
		vus[t["jeu"]] = true
		var devant: Vector3 = t["inverse"].affine_inverse() * Vector3(0, 0.1, t["demi"].y + 0.6)
		m.actions.teleporter(j(), devant)
		await attendre(0.25)
		var c := m.casino.cible(j().global_position, (t["pos"] - devant) * Vector3(1, 0, 1), j())
		if c.get("id") != t["pos"] or j().global_position.distance_to(devant) > 0.7:
			muets.append([t["jeu"], c, j().global_position - devant])
			continue
		j().fiche["argent"] = 500
		m.actions.interagir("casino", c["id"])
		if not ui.visible or ui.v["jeu"] != t["jeu"]:
			muets.append(t["jeu"] + " : ne s'ouvre pas")
			continue
		ui.demander("miser", {"rouge": 10} if t["jeu"] == "roulette" else {"passe": 10} if t["jeu"] == "craps" else {"joueur": 10} if t["jeu"] == "baccara" else {"petit": 10} if t["jeu"] == "sic_bo" else {"1": 10} if t["jeu"] == "roue" else [10, [3, 4]] if t["jeu"] == "keno" else [10, 1] if t["jeu"] == "course" else 10)
		if ui.v["mise"] < 10 or j().fiche["argent"] != 500 - ui.v["mise"] + ui.v["gain"]:
			muets.append([t["jeu"], ui.v, j().fiche["argent"]])
		ui.fermer()
	ok(muets.is_empty() and vus.size() == 12, "les douze jeux se jouent et la bourse suit %s" % [muets])
	m.actions.teleporter(j(), v.plan.monde(Vector2(0, 5), 0.3))
	await attendre(0.2)
	var avant: int = j().fiche["argent"]
	m.casino.jouer.rpc_id(1, "miser", [10, 1])
	ok(j().fiche["argent"] == avant, "on ne joue pas de loin")
