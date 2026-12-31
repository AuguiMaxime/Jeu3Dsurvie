extends Node
## Essai de la coop : un hôte et un invité, deux processus.
##   ... res://tests/coop.tscn -- hote     puis     ... -- invite

var m: Monde
var echecs := 0


func _ready() -> void:
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	var hote := "hote" in OS.get_cmdline_user_args()
	var casino := "casino" in OS.get_cmdline_user_args()
	var grande := "grande" in OS.get_cmdline_user_args() or casino
	if "ville" in OS.get_cmdline_user_args():
		Reseau.port += 1          # les deux essais de coop tournent en même temps
	if "pvp" in OS.get_cmdline_user_args():
		Reseau.port += 2
		Reseau.pvp = hote
	if casino:
		Reseau.port += 3
	Reglages.apparence = Apparence.DEFAUT.duplicate() if hote else Apparence.FEMME.duplicate()
	Reglages.pseudo = "Hote" if hote else "Invite"
	if hote:
		DirAccess.remove_absolute(Monde.chemin("coop_auto"))
		Reseau.petite_ile = not grande
		ok(Reseau.heberger("coop_auto", 42) == OK, "serveur ouvert")
	else:
		await attendre(1.0)          # se connecte pendant que l'hôte charge encore
		ok(Reseau.rejoindre("127.0.0.1") == OK, "connexion lancée")
	ok(await jusqua(func(): return get_tree().current_scene is Monde and get_tree().current_scene.charge and get_tree().current_scene.local != null, 40), "monde chargé")
	(get_tree().current_scene as Monde).errants.actifs = false
	m = get_tree().current_scene
	if m == null:
		get_tree().quit(1)
		return
	await call(("_hote" if hote else "_invite") + ("_casino" if casino else "_grande" if grande else ("_ville" if "ville" in OS.get_cmdline_user_args() else ("_pvp" if "pvp" in OS.get_cmdline_user_args() else ""))))
	print("TOUT EST BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	get_tree().quit(mini(echecs, 1))


func ok(c: bool, q: String) -> bool:
	print(("  ok     " if c else "  ÉCHEC  ") + q)
	echecs += int(not c)
	return c


func attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func jusqua(f: Callable, s: float) -> bool:
	var t := 0.0
	while t < s:
		if f.call():
			return true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return false


func _hote() -> void:
	m.crochetage.imposee = 1.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	# Posé avant l'arrivée ou pendant le chargement de l'invité
	var p: Vector3 = m.gen.depart + Vector3(4, 0, 4)
	p.y = m.gen.hauteur(p.x, p.z)
	m.structures.poser("coffre", Transform3D(Basis(), p))
	m.nature.recolter(3)
	var carre := m.structures.poser("potager", Transform3D(Basis(), p + Vector3(6, 0, 0)))
	m.structures.pieces[carre]["culture"] = {"plante": "mais", "pousse": 1.0, "eau": 100.0}
	var cuve := m.structures.poser("recuperateur", Transform3D(Basis(), p + Vector3(9, 0, 0)))
	m.pieges._bouger(m.structures.poser("machoires", Transform3D(Basis(), p + Vector3(0, 0, 9))), true, true)
	m.structures.pieces[cuve]["eau"] = 20.0
	for i in m.ville.etats.size():
		if m.ville.etats[i][0] == "vente" and m.ville.maitres.is_empty():
			m.ville.societe.lots[i].merge({"etat": "vendue", "maitre": "hote", "nom": "Hote", "texte": "Chez nous"}, true)
			m.ville._changer_lot(i)
	ok(await jusqua(func(): return m.entites.joueurs().size() == 2, 40), "l'invité est arrivé")
	var inv: Joueur = m.entites.joueurs().filter(func(x): return not x.local)[0]
	ok(inv.nom == "Invite", "son pseudo est connu")
	ok(inv.donnees["apparence"] == Apparence.FEMME, "son apparence est connue")
	m.local.fiche["armure"] = "veste_cuir"
	m.actions.maj_tenue(m.local)
	# Une clairière dégagée, loin des tentes du village
	var clairiere := inv.global_position
	for k in 12000:
		var q := Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		q.y = m.gen.hauteur(q.x, q.z)
		if q.y > 3.0 and m.gen.normale(q.x, q.z).y > 0.98 and m.gen._libre(q.x, q.z, 60.0) and q.distance_to(m.lieu("village")["pos"]) > 110.0 and m.nature.autour(q, 9.0, ["arbre", "arbre_mort", "rocher", "filon_fer"]).is_empty():
			clairiere = q
			break
	m.actions.teleporter(inv, clairiere + Vector3.UP * 0.2)
	await attendre(0.5)
	m.actions.donner(inv, "bois", 20)
	m.actions.donner(inv, "pierre", 10)
	m.actions.donner(inv, "fibre", 10)
	var p0 := inv.global_position
	ok(await jusqua(func(): return inv.global_position.distance_to(p0) > 3.0, 15), "on le voit marcher")
	print("    vu à %s, départ %s, cible %s" % [inv.global_position, p0, inv._cible_pos])
	ok(await jusqua(func(): return inv.accroupi and inv.posture.bas > 0.8, 15), "on le voit s'accroupir")
	ok(await jusqua(func(): return m.structures.plus_proche(inv.global_position, 10.0, "etabli") > 0, 15), "il construit un établi")
	m.actions.donner(inv, "baies", 1)
	var jardin := m.structures.poser("potager", Transform3D(Basis(), inv.global_position + Vector3(-3, 0, 0)))
	ok(await jusqua(func(): return m.structures.pieces[jardin]["culture"]["plante"] == "baies", 10), "il sème des baies dans un potager")
	var z := m.entites.creer("zombie", {"type": "rodeur"}, inv.global_position + Vector3(4, 0.3, 0)) as Zombie
	ok(await jusqua(func(): return inv.fiche["pv"] < 99.0, 15), "un zombie l'attaque")
	if inv.fiche["pv"] >= 99.0 and is_instance_valid(z):
		print("    zombie %s (pv %.0f, sol %.2f) à %.1f m, état %s, cible %s, bloqué %.1f s, éveillé %s ; invité en %s, visibilité %.2f" % [z.position, z.pv, m.gen.hauteur(z.position.x, z.position.z), z.position.distance_to(inv.position), z.etat, z._cible, z.bloque, z.is_physics_processing(), inv.position, inv.visibilite()])
	ok(await jusqua(func(): return not is_instance_valid(z) or z.pv < z.pv_max, 15), "il se défend")
	if is_instance_valid(z):
		m.entites.retirer(z.eid)
	else:
		print("    zombie déjà disparu, heure %.1f" % m.ciel.heure)
	m.actions.donner(inv, "casque_fer", 1)
	ok(await jusqua(func(): return inv.fiche["tete"] == "casque_fer" and inv.donnees["tenue"].has("tete"), 10), "on le voit mettre son casque")
	m.actions.blesser_joueur(inv, 9999.0, null, {})
	ok(await jusqua(func(): return inv.en_cage, 10), "il est capturé")
	ok(await jusqua(func(): return not inv.en_cage, 15), "il s'échappe")
	# Il porte son chien inconscient, puis le repose
	await attendre(0.5)
	var chien := m.entites.creer("animal", {"type": "chien", "maitre": inv.ident, "nom": "Rex", "ordre": "rester", "poste": inv.global_position}, inv.global_position + Vector3(1, 0.3, 0)) as Animal
	chien.blesser(999.0, null)
	ok(await jusqua(func(): return inv.porte == chien.eid and chien.global_position.y > inv.global_position.y + 0.8, 10), "on le voit porter son chien")
	ok(await jusqua(func(): return inv.porte == 0 and chien.porteur == 0, 10), "on le voit le reposer")
	# Il conduit : l'hôte voit la voiture avancer
	var auto := m.garage.creer("voiture", clairiere + Vector3.UP * 0.1, 0.0, {"carburant": 20.0})
	m.actions.teleporter(inv, auto.global_position + Vector3(1.7, 0.2, 0))
	ok(await jusqua(func(): return auto.pilote() == inv, 10), "l'invité prend le volant")
	ok(await jusqua(func(): return auto.global_position.distance_to(clairiere) > 5.0, 10), "on voit sa voiture rouler")
	ok(await jusqua(func(): return inv.vehicule == null, 10) and auto.carburant < 20.0, "il en descend, l'essence a baissé")
	var atelier := inv.global_position + Vector3(8.0, 0, 0)
	atelier.y = m.gen.hauteur(atelier.x, atelier.z)
	m.structures.poser("garage", Transform3D(Basis(), atelier))
	ok(await jusqua(func(): return auto.peinture() == DB.PEINTURES[8][1], 10), "il repeint sa voiture au garage")
	# La ville lui appartient : il la règle depuis chez lui
	inv.fiche["argent"] = 900
	m.ville.mairie.prendre(inv.ident, "Essai.")
	ok(await jusqua(func(): return m.ville.societe.impot == 3, 10), "l'invité règle les impôts de sa ville")
	ok(await jusqua(func(): return m.factions.en_guerre(inv.ident, "vase"), 5), "il déclare une guerre")
	ok(m.factions.relation(m.local.ident, "vase") == 0, "l'hôte n'est pas mêlé à sa guerre")
	m.actions.teleporter(inv, m.ville.plan.monde(Vector2(0, 9), 0.2))
	ok(await jusqua(func(): return m.entites.joueurs().size() == 1, 25), "il quitte, l'hôte continue")
	ok(m.fiches.size() == 2, "sa fiche est gardée pour son retour")


func _invite() -> void:
	var j := m.local
	ok(await jusqua(func(): return not j.fiche.is_empty(), 5), "fiche reçue")
	ok(m.structures.pieces.size() >= 1, "constructions de l'hôte visibles")
	ok(m.structures.pieces.values().any(func(s): return s["type"] == "machoires" and Pieges.a_retendre(s)), "un piège déjà refermé l'est aussi chez l'invité")
	ok(m.nature.vides.has(3), "arbre déjà coupé absent")
	var carres := m.structures.pieces.values().filter(func(s): return s["type"] == "potager")
	ok(carres.size() == 1 and Cultures.mure(carres[0]) and carres[0]["noeud"].has_node("Culture"), "le maïs de l'hôte est mûr chez moi")
	ok(m.structures.pieces.values().any(func(s): return s["type"] == "recuperateur" and s["eau"] >= 20.0), "l'eau récoltée aussi")
	ok(m.ciel.graine == m.gen.graine and m.ciel.graine == 42, "même pluie que l'hôte")
	ok(m.entites.joueurs().size() == 2, "l'autre joueur est là")
	ok(m.entites.joueurs().all(func(x): return x.donnees["apparence"] == (Apparence.FEMME if x.local else Apparence.DEFAUT)), "chacun a son apparence")
	ok(m.entites.de_genre("animal").size() > 20, "les animaux sont là")
	ok(m.elevage.soigneurs.size() == 2, "les soigneurs du village et de la ville sont connus")
	ok(m.ville.etats.any(func(e): return e[0] == "abandonnee"), "l'état de la ville est connu")
	ok(m.ville.texte_panneau(m.ville.maitres.keys()[0]) == "Chez nous", "je lis son panneau")
	ok(m.ville.maitres.size() == 1 and m.ville.maitres.values()[0][0] == "hote" and m.ville.maison_de(j, m.ville.plan.repere(m.ville.plan.terrains[m.ville.maitres.keys()[0]]) * Vector3(0, 0.3, 1)) < 0, "la maison achetée par l'hôte est à lui")
	ok(await jusqua(func(): return Inventaire.compter(j.fiche["inv"], "bois") >= 20, 8), "objets reçus")
	Input.action_press("avant")
	var depart := j.global_position
	await attendre(1.5)
	Input.action_release("avant")
	print("    marché %.1f m, jeu actif %s" % [j.global_position.distance_to(depart), m.jeu_actif()])
	j.accroupi = true
	await attendre(1.0)
	j.accroupi = false
	await attendre(0.5)
	var p := j.global_position + j.avant() * 2.0
	p.y = m.gen.hauteur(p.x, p.z)
	m.actions.construire.rpc_id(1, "etabli", Transform3D(Basis(), p))
	ok(await jusqua(func(): return m.structures.plus_proche(p, 1.0, "etabli") > 0, 5), "ma construction apparaît")
	ok(await jusqua(func(): return Inventaire.compter(j.fiche["inv"], "bois") == 12, 5), "matériaux dépensés")
	ok(await jusqua(func(): return m.structures.plus_proche(j.global_position, 6.0, "potager") > 0, 5), "un potager apparaît près de moi")
	var carre := m.structures.plus_proche(j.global_position, 6.0, "potager")
	m.cultures.semer.rpc_id(1, carre, "baies")
	ok(await jusqua(func(): return m.structures.pieces[carre]["culture"]["plante"] == "baies", 5), "je sème, le potager change chez moi")
	m.actions.interagir.rpc_id(1, "panneau", m.structures.plus_proche(p, 1.0, "etabli"))
	ok(await jusqua(func(): return m.interface.panneau.visible, 3), "le panneau de l'établi s'ouvre chez moi")
	m.interface.panneau.fermer()
	m.actions.jeter.rpc_id(1, "inv", j.fiche["inv"].find_custom(func(c): return c != null and c["id"] == "fibre"))
	ok(await jusqua(func(): return Inventaire.compter(j.fiche["inv"], "fibre") == 0, 3), "je pose ma fibre")
	m.actions.interagir.rpc_id(1, "autour", 0)
	ok(await jusqua(func(): return m.interface.tas.visible, 3), "la liste de ce qui traîne arrive")
	m.interface.tas.tout()
	ok(await jusqua(func(): return Inventaire.compter(j.fiche["inv"], "fibre") > 0, 3), "je ramasse tout")
	ok(await jusqua(func(): return m.entites.de_genre("zombie").size() > 0, 10), "je vois le zombie")
	ok(await jusqua(func(): return j.fiche["pv"] < 99.0, 15), "il me blesse")
	# Un rôdeur de passage peut exister ailleurs : on vise celui qui mord
	var zs := m.entites.de_genre("zombie")
	zs.sort_custom(func(a, b): return a.global_position.distance_to(j.global_position) < b.global_position.distance_to(j.global_position))
	var z = zs[0]
	for k in 5:
		if is_instance_valid(z):
			var d: Vector3 = (z.global_position - j.global_position).normalized()
			m.actions.attaquer.rpc_id(1, d, d)
		await attendre(0.7)
	ok(m.entites.joueurs().any(func(x): return not x.local and x.donnees["tenue"] == {"armure": "veste_cuir"}), "je vois la veste de l'hôte")
	ok(await jusqua(func(): return Inventaire.compter(j.fiche["inv"], "casque_fer") == 1, 8), "un casque m'arrive")
	m.actions.equiper.rpc_id(1, "inv", j.fiche["inv"].find_custom(func(c): return c != null and c["id"] == "casque_fer"))
	ok(await jusqua(func(): return j.fiche["tete"] == "casque_fer" and j.donnees["tenue"].has("tete"), 5), "je le mets")
	ok(await jusqua(func(): return j.fiche.get("prison", -1) >= 0, 15), "me voilà en cage")
	await attendre(0.5)
	ok(j.global_position.distance_to(m.gen.cages[j.fiche["prison"]]) < 2.0 and not j.mort, "téléporté dans le camp, debout")
	m.actions.interagir.rpc_id(1, "cage", j.fiche["prison"])
	ok(await jusqua(func(): return j.fiche["prison"] < 0, 5), "cage ouverte")
	var mien := func(): return m.entites.de_genre("animal").filter(func(a): return a.maitre == j.ident and a.soin == "inconscient")
	ok(await jusqua(func(): return not mien.call().is_empty(), 10), "je vois mon chien inconscient")
	if not mien.call().is_empty():
		var chien: Animal = mien.call()[0]
		m.actions.interagir.rpc_id(1, "porter", chien.eid)
		ok(await jusqua(func(): return j.porte == chien.eid, 5), "je le porte")
		await attendre(1.0)
		ok(chien.global_position.distance_to(j.global_position) < 2.0 and chien.global_position.y > j.global_position.y + 0.8, "il est sur mes épaules")
		m.actions.interagir.rpc_id(1, "poser", chien.eid)
		ok(await jusqua(func(): return j.porte == 0, 5), "je le repose")
	var autos := func(): return m.garage.vehicules().filter(func(v): return v.type == "voiture" and v.distance(j.global_position) < 2.0)
	if ok(await jusqua(func(): return not autos.call().is_empty(), 10), "je vois la voiture"):
		var auto: Vehicule = autos.call()[0]
		await attendre(0.6)          # l'hôte a fini de nous téléporter
		m.actions.interagir.rpc_id(1, "conduire", auto.eid)
		ok(await jusqua(func(): return j.vehicule == auto, 5), "je suis au volant")
		auto.forcer = {"gaz": 1.0}
		await attendre(2.0)
		auto.forcer = {"gaz": -1.0}
		await jusqua(func(): return auto.vitesse < 0.5, 5)
		auto.forcer = {"haut": 1.0}
		await attendre(0.5)
		m.actions.interagir.rpc_id(1, "descendre", 0)
		ok(await jusqua(func(): return j.vehicule == null, 5), "je redescends")
		ok(await jusqua(func(): return m.structures.plus_proche(j.global_position, 9.0, "garage") >= 0, 8), "je vois le garage")
		m.garage.peindre.rpc_id(1, m.structures.plus_proche(j.global_position, 9.0, "garage"), auto.eid, 8)
		ok(await jusqua(func(): return auto.peinture() == DB.PEINTURES[8][1], 5), "ma voiture change de couleur")
	var page := m.interface.page_royaume
	var mienne := func():
		m.factions.demander.rpc_id(1, "")
		return page._d.get("villes", {}).get("hauteroche", {}).get("a_moi", false)
	ok(await jusqua(mienne, 10), "je vois ma ville dans la page Royaume")
	m.interface.ouvrir_menu("Royaume")
	page._vue = "hauteroche"
	page._hash = 0
	await attendre(0.3)
	m.interface.fermer_menu()
	m.ville.mairie.regler.rpc_id(1, "impot", 3)
	m.factions.declarer_guerre.rpc_id(1, "vase")
	ok(await jusqua(func(): return Factions.relation_de(j.fiche, "vase") == -100, 5), "mes relations arrivent chez moi")
	ok(await jusqua(func(): return m.entites.de_genre("citoyen").size() > 40, 12), "j'approche de la ville : ses %d habitants sont là" % m.entites.de_genre("citoyen").size())
	await attendre(1.0)


# ============================================================ PvP

func _hote_pvp() -> void:
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	ok(await jusqua(func(): return m.entites.joueurs().size() == 2, 40), "l'invité est arrivé")
	var h := m.local
	var inv: Joueur = m.entites.joueurs().filter(func(x): return not x.local)[0]
	ok(m.pvp and inv.protege(), "partie en PvP, le nouveau venu est protégé")
	var p := _terrain_libre()
	m.actions.teleporter(h, p + Vector3.UP * 0.2)
	m.actions.teleporter(inv, p + Vector3(1.4, 0.2, 0))
	await attendre(1.0)
	var vers := func() -> Vector3: return (inv.global_position + Vector3.UP - h.global_position - Vector3.UP * h.hauteur_tir()).normalized()
	h.fiche["inv"][0] = {"id": "epee", "n": 1}
	h.fiche["inv"][1] = {"id": "pistolet", "n": 1}
	h.fiche["inv"][2] = {"id": "arc", "n": 1}
	m.actions.donner(h, "fleche", 20, false)
	h.fiche["charge"] = {"pistolet": 12}
	h.fiche["main"] = 0
	m.actions.maj_main(h)
	m.actions._frapper(h, DB.OBJETS["epee"], vers.call())
	ok(inv.fiche["pv"] >= 99.0, "protégé, il ne sent rien")
	inv.repit = 0.0
	m.regler_pvp.rpc(false)
	m.actions._frapper(h, DB.OBJETS["epee"], vers.call())
	m.combat.tirer(h, "pistolet", vers.call())
	ok(inv.fiche["pv"] >= 99.0, "en coop non plus")
	m.regler_pvp.rpc(true)
	var pv: float = inv.fiche["pv"]
	m.actions._frapper(h, DB.OBJETS["epee"], vers.call())
	ok(inv.fiche["pv"] < pv - 10.0, "l'épée le blesse (%.0f)" % (pv - inv.fiche["pv"]))
	inv.fiche["pv"] = 100.0
	for k in 3:
		m.combat.tirer(h, "pistolet", vers.call())
	ok(inv.fiche["pv"] < 90.0, "le pistolet aussi (%.0f)" % (100.0 - inv.fiche["pv"]))
	inv.fiche["pv"] = 100.0
	for k in 4:
		m.combat.tirer(h, "arc", vers.call())
	await attendre(0.5)
	ok(inv.fiche["pv"] < 95.0, "les flèches aussi (%.0f)" % (100.0 - inv.fiche["pv"]))
	inv.fiche["pv"] = 100.0
	h.fiche["pv"] = 100.0
	m.combat.exploser(inv.global_position, 6.5, 60.0, h)
	ok(inv.fiche["pv"] < 90.0, "une explosion aussi (%.0f)" % (100.0 - inv.fiche["pv"]))
	inv.fiche["pv"] = 100.0
	h.fiche["pv"] = 100.0
	h.repit = 0.0          # je frappe : plus de protection
	# Son chien défend son maître
	var chien := m.entites.creer("animal", {"type": "chien", "maitre": inv.ident, "nom": "Rex", "ordre": "rester", "poste": inv.global_position}, inv.global_position + Vector3(0, 0.3, 1)) as Animal
	m.actions._frapper(h, DB.OBJETS["epee"], vers.call())
	ok(await jusqua(func(): return h.fiche["pv"] < 100.0, 8), "son chien me mord")
	m.entites.retirer(chien.eid)
	# Mon piège, ma porte et mon coffre
	var c := m.structures.poser("coffre", Transform3D(Basis(), p + Vector3(0, 0, 3)), h.ident)
	Inventaire.ajouter(m.structures.pieces[c]["contenu"], "bois", 50)
	m.actions._maj_base(inv)
	m.actions._maj_base(h)
	ok(inv.fiche["stock"].get("bois", 0) == 0 and h.fiche["stock"].get("bois", 0) == 50, "mon coffre ne sert pas à ses fabrications")
	ok(m.structures.exporter(true).any(func(e): return e.get("par", "") == h.ident) and not m.structures.exporter(false).any(func(e): return e.has("par")), "le propriétaire est sauvegardé, et reste chez l'hôte")
	m.structures.poser("mur_porte", Transform3D(Basis(), p + Vector3(0, 0, -3)), h.ident)
	await attendre(3.0)
	ok(m.structures.pieces.has(c) and m.structures.pieces.values().all(func(s): return not s.get("ouverte", false)), "il n'a pu ni démonter mon coffre ni ouvrir ma porte")
	inv.fiche["pv"] = 100.0
	m.pieges._agir(m.structures.poser("machoires", Transform3D(Basis(), inv.global_position), h.ident), DB.CONSTRUCTIONS["machoires"]["piege"], [inv] as Array[Entite])
	ok(inv.fiche["pv"] < 100.0, "mon piège le blesse")
	# Il meurt : son sac reste sur place
	m.actions.donner(inv, "fibre", 7, false)
	var ici := inv.global_position
	inv.fiche["pv"] = 1.0
	m.combat._maux.clear()
	m.actions._frapper(h, DB.OBJETS["epee"], vers.call())
	ok(inv.mort, "je le tue")
	ok(m.entites.de_genre("sac").any(func(s): return s.global_position.distance_to(ici) < 3.0 and Inventaire.compter(s.contenu, "fibre") >= 7), "son sac tombe là")
	ok(await jusqua(func(): return not inv.mort, 8), "il se relève")
	ok(inv.protege() and not inv.en_cage and inv.global_position.distance_to(m.gen.depart) < 6.0, "au point de départ, protégé")
	# À son tour de frapper
	h.repit = 0.0
	h.fiche["pv"] = 100.0
	m.actions.teleporter(h, inv.global_position + Vector3(1.2, 0.1, 0))
	ok(await jusqua(func(): return h.fiche["pv"] < 100.0, 10), "il me frappe à son tour")
	ok(not inv.protege(), "et perd sa protection")
	ok(await jusqua(func(): return m.entites.joueurs().size() == 1, 25), "il quitte, l'hôte continue")


func _invite_pvp() -> void:
	var j := m.local
	ok(await jusqua(func(): return not j.fiche.is_empty(), 5), "fiche reçue")
	ok(m.pvp, "je sais que la partie est en PvP")
	var hote: Joueur = m.entites.joueurs().filter(func(x): return not x.local)[0]
	ok(not hote._etiquette.no_depth_test, "son nom ne se lit pas à travers les murs")
	var piece := func(t: String): return m.structures.pieces.keys().filter(func(s): return m.structures.pieces[s]["type"] == t)
	ok(await jusqua(func(): return not piece.call("mur_porte").is_empty(), 60), "je vois sa porte")
	m.actions.interagir.rpc_id(1, "porte", piece.call("mur_porte")[0])
	for s: int in piece.call("coffre"):
		m.actions.demolir.rpc_id(1, s)
	ok(await jusqua(func(): return j.mort, 30), "il me tue")
	ok(await jusqua(func(): return not j.mort, 10), "je me relève")
	ok(await jusqua(func(): return hote.global_position.distance_to(j.global_position) < 2.5, 10), "il revient")
	await attendre(0.5)
	for k in 4:
		var d := (hote.global_position - j.global_position).normalized()
		m.actions.attaquer.rpc_id(1, d, d)
		await attendre(0.8)
	await attendre(1.0)


# ============================================================ Sur la grande carte

func _hote_grande() -> void:
	var g: PlanGrotte = m.lieu_par_id("grotte_foret")["plan"]
	m.structures.poser("coffre", Transform3D(Basis(), m.gen.caisses[0]["pos"]))
	ok(await jusqua(func(): return m.entites.joueurs().size() == 2, 60), "l'invité est arrivé")
	var inv: Joueur = m.entites.joueurs().filter(func(x): return not x.local)[0]
	await attendre(1.0)
	# Il part seul à l'autre bout de la carte, l'hôte reste au village
	inv.fiche["pv_max"] = 5000.0
	inv.fiche["pv"] = 5000.0
	m.actions.teleporter(inv, g.antre() + Vector3(0, 0.4, 5))
	ok(await jusqua(func(): return m.entites.de_genre("zombie").any(func(z): return z.type == "matriarche"), 5), "la grotte s'éveille autour de l'invité")
	ok(await jusqua(func(): return inv.fiche["pv"] < 4990.0, 25), "le monstre le blesse")
	ok(absf(inv.global_position.y - g.antre().y) < 3.0, "l'invité est bien posé dans l'antre")
	m.actions.teleporter(inv, m.villes["ocreval"].plan.monde(Vector2(0, 9), 0.3))
	ok(await jusqua(func(): return m.villes["ocreval"]._corps.size() > 40, 10), "Ocreval se peuple autour de lui")
	# Le blob de l'invité y blobe
	m.ciel.heure = 10.0
	var v: Ville = m.villes["ocreval"]
	var b := m.entites.creer("blob", Blob.neuf().merged({"maitre": inv.ident}, true), inv.global_position + Vector3(1, 0.2, 0)) as Blob
	m.blobage.embaucher(b, inv)
	ok(await jusqua(func():
		if not m.blobage.scenes.has(b.eid):
			for c: Citoyen in v._corps.values():
				if m.blobage.convient(c, v):
					b.global_position = c.global_position + Vector3(0.9, 0, 0)
					b.client_dans = 0.0
					b._pas = 1
					break
		return m.blobage.scenes.has(b.eid) and m.blobage.scenes[b.eid]["etape"] == "dedans", 90), "un habitant s'enferme avec le blob de l'invité")
	ok(await jusqua(func(): return m.entites.joueurs().size() == 1, 90), "il quitte, l'hôte continue")


func _invite_grande() -> void:
	var j := m.local
	ok(await jusqua(func(): return not j.fiche.is_empty(), 5), "fiche reçue")
	ok(m.grand and m.villes.size() == 20 + m.gen.bourgs.filter(func(b): return b.has("pos") and Bourgs.fiche(b)["genre"] == "ville").size(), "l'invité reçoit la grande carte")
	var c := m.structures.plus_proche(m.gen.caisses[0]["pos"], 0.5, "coffre")
	ok(c > 0, "même terrain que chez l'hôte")
	var boss := func(): return m.entites.de_genre("zombie").filter(func(z): return z.type == "matriarche")
	ok(await jusqua(func(): return not boss.call().is_empty(), 20), "je vois le monstre")
	ok(await jusqua(func(): return j.fiche["pv"] < 4990.0, 25), "il me blesse")
	ok(await jusqua(func(): return m.entites.de_genre("citoyen").filter(func(x): return x.donnees["ville"] == "ocreval").size() > 40, 25), "Ocreval et ses habitants")
	ok(m.villes["ocreval"].dressee == 2 or await jusqua(func(): return m.villes["ocreval"].dressee == 2, 15), "ses maisons sont debout")
	var v: Ville = m.villes["ocreval"]
	# Ocreval a aussi ses propres blobeurs : on ne suit que le mien
	var sienne := func(etape: String): return m.blobage.scenes.keys().any(func(e): return m.entites.liste.has(e) and m.entites.liste[e].maitre == j.ident and m.blobage.scenes[e]["etape"] == etape)
	ok(await jusqua(func(): return sienne.call("porte"), 80), "je vois un habitant emporter mon blob")
	ok(await jusqua(func(): return sienne.call("dedans"), 90), "puis s'enfermer")
	var s: Dictionary = m.blobage.scenes[m.blobage.scenes.keys().filter(func(e): return m.entites.liste[e].maitre == j.ident)[0]]
	ok(v.verrous.has(s["lot"]) and not m.entites.liste[s["c"]].visible, "porte fermée à clé chez moi aussi, et rien à voir")
	ok(await jusqua(func(): return not sienne.call("dedans"), 45) and not v.verrous.has(s["lot"]) and m.entites.liste[s["c"]].visible, "il ressort, la porte se rouvre")
	await attendre(1.0)


# ============================================================ Villes fondées à plusieurs

func _terrain_libre() -> Vector3:
	for k in 6000:
		var p := Vector3(randf_range(-350, 350), 0, randf_range(-350, 350))
		if m.gen.empeche_fonder(p) == "" and m.fondations.empeche(p, 0) == "":
			p.y = m.gen.hauteur(p.x, p.z)
			return p
	return Vector3.ZERO


func _place(v: Ville, type: String) -> Vector2:
	for r in range(8, 38):
		for k in 32:
			var q := (Vector2.from_angle(k * TAU / 32) * r).round()
			if v.chantiers.empeche(type, q.x, q.y, 0, m.local) == "":
				return q
	return Vector2.INF


func _hote_ville() -> void:
	m.crochetage.imposee = 1.0
	# Une première ville fondée avant l'arrivée de l'invité
	var p := _terrain_libre()
	m.actions.teleporter(m.local, p)
	m.local.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	for o in ["bois", "pierre", "planche", "fibre"]:
		m.actions.donner(m.local, o, 200, false)
	m.fondations.fonder(p, 1)
	var v: Ville = m.villes["fondee_1"]
	var q := _place(v, "maison")
	m.actions.teleporter(m.local, v.plan.monde(q, 0.3))
	v.chantiers.batir("maison", q.x, q.y, 0)
	q = _place(v, "champ")
	m.actions.teleporter(m.local, v.plan.monde(q, 0.3))
	v.chantiers.batir("champ", q.x, q.y, 0)
	v.mairie.renommer("Hoteville")
	ok(v.plan.terrains.size() == 2 and v.plan.champs.size() == 1, "l'hôte a fondé et bâti")
	ok(await jusqua(func(): return m.entites.joueurs().size() == 2, 60), "l'invité est arrivé")
	var inv: Joueur = m.entites.joueurs().filter(func(x): return not x.local)[0]
	inv.fiche["inv"] = Inventaire.vide(DB.TAILLE_INVENTAIRE)
	for o in ["bois", "pierre", "planche", "fibre", "baies"]:
		m.actions.donner(inv, o, 200, false)
	m.actions.teleporter(inv, _terrain_libre() + Vector3.UP * 0.2)
	ok(await jusqua(func(): return m.villes.has("fondee_2"), 20), "l'invité fonde la sienne")
	if not m.villes.has("fondee_2"):
		return
	v = m.villes["fondee_2"]
	ok(v.societe.proprietaire == inv.ident, "elle est à lui")
	ok(await jusqua(func(): return v.plan.terrains.size() == 2, 20), "il y bâtit une maison")
	v.societe.batir_un_peu(1, 9.0, 1)
	m.recrues.apparaitre(inv.global_position + Vector3(1, 0.3, 0), "faim")
	ok(await jusqua(func(): return v.societe.gens.size() == 1, 20), "il y installe un rescapé")
	ok(await jusqua(func(): return v.societe.gens.values()[0].get("tache", "") == "macon", 20), "il lui donne une tâche")
	# Les gardes de l'hôte l'abattent : prison, puis évasion
	v = m.villes["fondee_1"]
	m.actions.frappe_par(inv, v)
	m.actions.blesser_joueur(inv, 999.0, null, {})
	ok(await jusqua(func(): return v.prison.detenu(inv), 8), "l'invité est en prison chez l'hôte")
	ok(await jusqua(func(): return not inv.en_cage, 15), "il force la serrure")
	ok(await jusqua(func(): return not v.prison.saisies.has(inv.ident) and Inventaire.compter(inv.fiche["inv"], "bois") > 0, 10), "il reprend ses affaires")
	v._declarer_ennemi(inv)
	inv.fiche["argent"] = 500
	m.actions.salir(inv)
	ok(await jusqua(func(): return not v.ennemi_public(inv) and inv.fiche["argent"] == 500 - Prison.RANCON, 15), "il paie à la boîte aux lettres, ma ville lui pardonne")
	ok(await jusqua(func(): return m.entites.joueurs().size() == 1, 25), "il quitte, l'hôte continue")


func _invite_ville() -> void:
	var j := m.local
	ok(await jusqua(func(): return not j.fiche.is_empty() and m.villes.has("fondee_1"), 8), "la ville de l'hôte est connue")
	var v: Ville = m.villes["fondee_1"]
	ok(v.plan.nom == "Hoteville" and v.plan.terrains.size() == 2 and v.plan.champs.size() == 1, "avec son nom, sa maison et son champ")
	ok(absf(m.gen.hauteur(v.plan.centre.x + 20, v.plan.centre.z + 20) - v.plan.centre.y) < 0.05, "le sol est aplani chez moi aussi")
	ok(await jusqua(func(): return Inventaire.compter(j.fiche["inv"], "baies") > 0 and m.fondations.empeche(j.global_position, 0) == "", 10), "me voilà sur un terrain libre")
	m.fondations.fonder.rpc_id(1, j.global_position, 0)
	ok(await jusqua(func(): return m.villes.has("fondee_2"), 10), "ma ville apparaît")
	if not m.villes.has("fondee_2"):
		return
	v = m.villes["fondee_2"]
	await attendre(1.0)
	ok(v.appartient(j) and not m.villes["fondee_1"].appartient(j), "je sais laquelle est à moi")
	ok(absf(j.global_position.y - v.plan.centre.y) < 1.0, "je suis debout sur le nouveau sol")
	var q := Vector2(20, 14)
	for r in range(8, 22):
		for k in 32:
			var x := (Vector2.from_angle(k * TAU / 32) * r).round()
			if v.chantiers.empeche("maison", x.x, x.y, 0, j) == "":
				q = x
	v.chantiers.batir.rpc_id(1, "maison", q.x, q.y, 0)
	ok(await jusqua(func(): return v.etats.size() == 2 and v.etats[1][0] == "habitee", 10), "je vois ma maison finie")
	ok(await jusqua(func(): return m.entites.de_genre("survivant").any(func(s): return s.besoin == "faim"), 10), "je vois un affamé")
	var affames := m.entites.de_genre("survivant").filter(func(x): return x.besoin == "faim")
	print("    affamés à %s m" % [affames.map(func(x): return roundf(x.global_position.distance_to(j.global_position)))])
	affames.sort_custom(func(a, b): return a.global_position.distance_to(j.global_position) < b.global_position.distance_to(j.global_position))
	var s: Survivant = affames[0]          # d'autres ont faim ailleurs dans le monde
	m.actions.interagir.rpc_id(1, "survivant", s.eid)
	ok(await jusqua(func(): return s.maitre == j.ident, 5), "je le nourris, il me suit")
	await attendre(0.5)
	m.actions.interagir.rpc_id(1, "survivant", s.eid)
	ok(await jusqua(func(): return m.entites.de_genre("citoyen").any(func(c): return c.ville == v), 10), "il habite ma ville")
	var page := m.interface.page_royaume
	var gens := func():
		m.factions.demander.rpc_id(1, "")
		return not page._d.get("villes", {}).get("fondee_2", {}).get("noms", []).is_empty()
	ok(await jusqua(gens, 8), "je le vois dans la page Royaume")
	v.mairie.confier_tache.rpc_id(1, page._d["villes"]["fondee_2"]["noms"][0]["id"], "macon")
	await attendre(1.5)
	# En prison chez l'hôte
	var p: Prison = m.villes["fondee_1"].prison
	ok(p.existe() and p.boites.size() == 2, "je connais la prison de l'hôte")
	ok(await jusqua(func(): return p.fermee and j.fiche.get("geole", "") == "fondee_1" and p.dans_cellule(j.global_position), 15), "je me réveille derrière la grille")
	ok(j.ident in p.affaires, "mes affaires sont au coffre")
	j.global_position = p._repere() * Vector3(0, 0.1, 0.2)
	await attendre(0.5)
	ok(m.actions.trouver_cible(j).get("genre", "") == "serrure", "la serrure se force")
	m.actions.interagir.rpc_id(1, "serrure", "fondee_1")
	ok(await jusqua(func(): return not p.fermee, 5), "la porte s'ouvre")
	j.global_position = p._repere() * (Prison.COFFRE + Vector3(-1.2, 0.1, 0.3))
	await attendre(0.6)
	m.actions.interagir.rpc_id(1, "saisie", "fondee_1")
	ok(await jusqua(func(): return Inventaire.compter(j.fiche["inv"], "bois") > 0, 5), "tout est revenu")
	await jusqua(func(): return j.fiche["argent"] == 500, 5)
	j.global_position = p.boites[0] + Vector3(0, 0.3, 1.2)
	await attendre(0.6)
	m.actions.interagir.rpc_id(1, "offrande", "fondee_1")
	ok(await jusqua(func(): return m.interface._dialogue.visible and m.interface._reponses.size() == 2, 5), "la boîte aux lettres me propose de payer")
	m.interface._repondre(0)
	ok(await jusqua(func(): return j.fiche["argent"] < 500, 5), "j'ai payé")


# ============================================================ Au casino

func _hote_casino() -> void:
	ok(await jusqua(func(): return m.entites.joueurs().size() == 2, 60), "l'invité est arrivé")
	var inv: Joueur = m.entites.joueurs().filter(func(x): return not x.local)[0]
	inv.fiche["argent"] = 500
	var t: Dictionary = m.casino.tables().filter(func(x): return x["jeu"] == "blackjack")[0]
	m.actions.teleporter(inv, t["inverse"].affine_inverse() * Vector3(0, 0.1, t["demi"].y + 0.6))
	ok(await jusqua(func(): return m.casino._parties.has(inv.pair), 20), "l'invité s'assoit à une table")
	ok(await jusqua(func(): return m.entites.joueurs().size() == 1, 40), "il quitte, l'hôte continue")


func _invite_casino() -> void:
	var j := m.local
	var ui := m.interface.casino
	var c := {}
	ok(await jusqua(func():
		c.merge(m.casino.cible(j.global_position, Vector3.FORWARD, j), true)
		return not c.is_empty(), 25), "je vois la table de blackjack")
	ok(m.casino.tables().size() > 30, "%d jeux chez moi aussi" % m.casino.tables().size())
	await attendre(0.5)
	m.actions.interagir.rpc_id(1, "casino", c["id"])
	ok(await jusqua(func(): return ui.visible, 5) and ui.v["argent"] == 500, "l'écran du jeu s'ouvre")
	ui.demander("miser", 50)
	ok(await jusqua(func(): return ui.v["phase"] != "mise", 5) and ui.v["mise"] == 50, "ma mise est prise")
	ok(ui.v["phase"] == "fini" or ui.v["croupier"][1] == -1, "je ne vois pas la carte cachée")
	for k in 12:
		await attendre(0.5)
		if ui.v["phase"] == "jeu":
			ui.demander("rester")
	ok(ui.v["phase"] == "fini", "la main se termine")
	ok(await jusqua(func(): return j.fiche["argent"] == 500 - ui.v["mise"] + ui.v["gain"], 5), "ma bourse suit : %d" % j.fiche["argent"])
