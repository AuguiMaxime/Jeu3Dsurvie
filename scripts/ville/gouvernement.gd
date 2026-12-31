class_name Gouvernement
extends Node3D
## La mairie d'une ville : achat, conquête, réglages du propriétaire, structures défensives et assauts.
## Un par Ville, nommé « Mairie ». L'hôte décide ; les invités reçoivent seulement l'apparence.

const PORTEE := 6.0
const PORTEE_ARCHERS := 40.0
const PETITE_HORDE := 0.35       # chance par jour et par ville
const DUREE_ASSAUT := 260.0      # secondes avant que les assaillants se retirent avec leur butin
const COULEURS := [Color(0.80, 0.58, 0.16), Color(0.62, 0.14, 0.14), Color(0.16, 0.30, 0.55), Color(0.45, 0.20, 0.50), Color(0.10, 0.42, 0.38), Color(0.85, 0.82, 0.74)]

const GUET_VILLAGE := 3.3       # hauteur du plancher des archers d'un village

var ville: Ville
var _assaut := {}                # {genre, eids, t, nb}
var _t := 0.0
var _t_tir := 0.0
var _t_pieux := 0.0
var _tissu: StandardMaterial3D
var _montre := {}                # structures affichées : quoi -> niveau
var _ouvrages: Node3D
var _nuit_horde := 0
var _jour_tire := 0
var _heure_petite := -1.0        # heure de la petite horde du jour, ou -1


func _societe() -> Societe:
	return ville.societe


func _jour() -> int:
	return ville.monde.ciel.jour


# ============================================================ Qui, où, combien

## Devant le registre, ou à côté du maire quand la ville n'est pas fâchée.
func a_portee(j: Joueur) -> bool:
	if ville.registre.distance_to(j.global_position) < PORTEE or ville.au_bureau(j.global_position) or ville.coffre_mairie.distance_to(j.global_position) < 4.0:
		return true
	return not ville.ennemi_public(j) and ville._corps.values().any(func(c: Citoyen): return c.metier == "maire" and not c.mort and c.global_position.distance_to(j.global_position) < PORTEE)


func prix(ident: String) -> int:
	var s := _societe()
	var p: float = ville.plan.terrains.size() * 60.0 + s.population() * 40.0 + s.tresor
	for d: String in s.defenses:
		p += s.defenses[d] * Societe.DEFENSES[d]["prix"]
	return roundi(p * (0.85 if ville.monde.factions.statut(ident, s.faction) == "allié" else 1.0) / 10.0) * 10


func empeche_achat(ident: String) -> String:
	var f := ville.monde.factions
	var fac := _societe().faction
	if _societe().proprietaire != "":
		return "Cette ville a déjà un propriétaire."
	if f.dette(ident, fac) > 0:
		return "Paie d'abord ta dette."
	if f.relation(ident, fac) < Factions.CONFIANCE:
		return "On ne te fait pas encore assez confiance : il faut une relation de %d." % Factions.CONFIANCE
	return ""


func empeche_conquete(ident: String) -> String:
	if _societe().proprietaire == ident:
		return "Cette ville est déjà à toi."
	var n := _societe().gardes_presents().size()
	return "" if n == 0 else "%d garde%s défend%s encore la ville." % [n, "s" if n > 1 else "", "ent" if n > 1 else ""]


func dossier(j: Joueur) -> Dictionary:
	var d := _societe().dossier()
	d.merge({"id": ville.plan.id, "a_moi": _societe().proprietaire == j.ident, "prix": prix(j.ident), "non_achat": empeche_achat(j.ident), "non_conquete": empeche_conquete(j.ident),
		"noms": _gens(j), "ouvriers": _ouvriers(j) if _societe().proprietaire == j.ident else [], "maitre": ville.monde.fiches.get(_societe().proprietaire, {}).get("nom", ""), "assaut": not _assaut.is_empty()})
	if d["a_moi"]:
		d["commerce"] = _societe().dossier_commerce()
		var sac := {}
		for c in j.fiche["inv"]:
			if c != null:
				sac[c["id"]] = sac.get(c["id"], 0) + c["n"]
		d["sac"] = sac
	return d


## Les habitants un par un, pour leur maître seulement.
func _gens(j: Joueur) -> Array:
	var s := _societe()
	if s.proprietaire != j.ident:
		return []
	var r := []
	for g: Dictionary in s.gens.values():
		r.append({"id": g["id"], "nom": g["nom"], "titre": s.metier_de(g), "metier": g["metier"], "tache": g.get("tache", ""), "aime": Societe.aime(g), "deteste": Societe.deteste(g),
			"captif": g.get("captif", 0.0), "refus": g.get("refus", -1) == _jour(), "logis": g["logis"] >= 0, "mission": g.get("mission", false)})
	return r


## Les blobs de ce joueur : ceux qui vivent ici, et ceux qui le suivent.
func _ouvriers(j: Joueur) -> Array:
	var r := []
	for b: Blob in ville.monde.entites.blobs_de(j.ident):
		if b.cite == ville.plan.id or (b.cite == "" and b.global_position.distance_to(ville.plan.centre) < 120.0):
			r.append({"eid": b.eid, "nom": b.nom, "niveau": b.niveau, "ici": b.cite != "", "tache": b.tache if b.cite != "" else "", "libre": b.cite == "" and b.ordre in ["suivre", "rester"]})
	return r


func _demandeur() -> Joueur:
	var j := ville.monde.actions._joueur()
	return j if j and not j.mort and not j.en_cage else null


## Le joueur qui demande, s'il est bien le maître des lieux.
func _maitre() -> Joueur:
	var j := _demandeur()
	return j if j and _societe().proprietaire == j.ident else null


# ============================================================ Changer de mains

@rpc("any_peer", "call_local", "reliable")
func acheter() -> void:
	var j := _demandeur()
	if j == null or not a_portee(j):
		return
	var non := empeche_achat(j.ident)
	var p := prix(j.ident)
	if non == "" and j.fiche["argent"] < p:
		non = "Il te manque %d %s." % [p - j.fiche["argent"], DB.MONNAIE]
	if non != "":
		ville.monde.actions.prevenir(j, non)
		return
	ville.monde.commerce._payer(j, -p)
	prendre(j.ident, "%s achète la ville." % j.nom)
	_societe().humeur = 0.65
	ville.monde.factions.changer(j.ident, _societe().faction, 5)
	ville.monde.factions.envoyer(j)


@rpc("any_peer", "call_local", "reliable")
func conquerir() -> void:
	var j := _demandeur()
	if j == null or ville.registre.distance_to(j.global_position) > PORTEE:
		return
	var non := empeche_conquete(j.ident)
	if non != "":
		ville.monde.actions.prevenir(j, non)
		return
	if _societe().proprietaire == "":
		ville.monde.factions.crime(j, _societe().faction, "conquete")
	prendre(j.ident, "%s prend la ville par la force." % j.nom)
	_societe().humeur = 0.35
	_societe().peur = minf(_societe().peur + 0.3, 1.0)
	ville.monde.factions.envoyer(j)


## Donne la ville à ce joueur, sans condition.
func prendre(ident: String, texte: String) -> void:
	var ancien := _societe().proprietaire
	_societe().changer_de_mains(ident, _jour(), texte)
	ville._appliquer()
	ville.ennemis.clear()
	ville._torts.clear()
	_assaut = {}
	maj()
	ville.monde.actions.annoncer("%s : %s" % [ville.plan.nom, texte])
	ville.monde.factions.prevenir_perte(ancien, ville)
	var j := ville.monde.entites.joueur_par_id(ident)
	if j:
		ville.monde.actions.evenement(j, "gouverner", ville.plan.id, 1)
	ville.monde.factions.verifier_roi(ident)


@rpc("any_peer", "call_local", "reliable")
func renoncer() -> void:
	var j := _maitre()
	if j == null:
		return
	liberer("%s renonce à ses droits. La ville se gouverne de nouveau seule." % j.nom)
	ville.monde.factions.changer(j.ident, _societe().faction, 10)
	ville.monde.factions.envoyer(j)


## La ville redevient autonome.
func liberer(texte: String) -> void:
	var ancien := _societe().proprietaire
	_societe().changer_de_mains("", _jour(), texte)
	ville._appliquer()
	maj()
	ville.monde.actions.annoncer("%s : %s" % [ville.plan.nom, texte])
	ville.monde.factions.prevenir_perte(ancien, ville)


# ============================================================ Ordres du propriétaire

@rpc("any_peer", "call_local", "reliable")
func regler(cle: String, valeur: Variant) -> void:
	var j := _maitre()
	var s := _societe()
	if j == null:
		return
	match cle:
		"impot":
			if valeur is int:
				s.impot = clampi(valeur, 0, Societe.IMPOTS.size() - 1)
		"portion":
			if valeur is int:
				s.portion = clampi(valeur, 0, Societe.PORTIONS.size() - 1)
		"accueil":
			if valeur is int:
				s.accueil = clampi(valeur, 0, Societe.ACCUEILS.size() - 1)
		"partage":
			s.partage = valeur == true
		"commande":
			if valeur is String and valeur == "":
				s.commandes = []
			elif valeur is String and valeur in s.commandes:
				s.commandes.erase(valeur)
			elif valeur is String and (Societe.ATELIER.has(valeur) or Societe.FONTE.has(valeur)):
				s.commandes.append(valeur)
	ville.monde.factions.envoyer(j)


## Ce qu'on sèmera dans ce champ, ou dans tous si le nom est vide. Un champ pas encore semé change tout de suite.
@rpc("any_peer", "call_local", "reliable")
func choisir_plante(cle: String, plante: String) -> void:
	var j := _maitre()
	var s := _societe()
	if j == null or not Societe.PLANTES.has(plante):
		return
	for c: String in s.cultures:
		if cle == "" or c == cle:
			s.choix_plantes[c] = plante
			if s.cultures[c]["phase"] == "semer" and s.cultures[c]["avance"] == 0.0:
				s.cultures[c]["plante"] = plante
	ville.monde.factions.envoyer(j)


## Ce que les boutiques vendent, ou ce que la ville garde. Objet vide : tout à la fois.
@rpc("any_peer", "call_local", "reliable")
func mettre_en_vente(objet: String, oui: bool) -> void:
	var j := _maitre()
	if j == null or (objet != "" and not DB.VALEURS.has(objet)):
		return
	for o: String in ([objet] if objet != "" else DB.VALEURS.keys()):
		_societe().en_vente[o] = oui
	ville.monde.factions.envoyer(j)


## Fixe le nombre de gens à ce métier ; -1 : la ville décide.
@rpc("any_peer", "call_local", "reliable")
func affecter(metier: String, n: int) -> void:
	var j := _maitre()
	if j == null or not metier in Societe.REGLABLES:
		return
	if n < 0:
		_societe().voulus.erase(metier)
	else:
		_societe().voulus[metier] = clampi(n, 0, Societe.MAX_POSTES)
	_societe()._embaucher()
	ville.monde.factions.envoyer(j)


## Un blob de plus ou de moins à ce métier. On prend d'abord celui qui suit son maître ou qui attend sans travail près de la ville.
@rpc("any_peer", "call_local", "reliable")
func affecter_blob(metier: String, plus: bool) -> void:
	var j := _maitre()
	if j == null or not metier in Societe.CORVEES or (plus and not _societe().praticable(metier)):
		return
	var l := _ouvriers(j).filter(func(b): return b["libre"] if plus else b["tache"] == metier)
	if l.is_empty():
		if plus:
			ville.monde.actions.prevenir(j, "Aucun blob libre près de la ville : amène-en un, ou retire-le d'un autre poste.")
		return
	var b: Blob = ville.monde.entites.liste[l[0]["eid"]]
	if plus:
		b.employer(ville.plan.id, metier)
		ville.monde.actions.evenement(j, "employer", "", 1)
	else:
		b.changer_ordre("rester", b.global_position)
		ville.monde.entites.synchro_blob(b)
	_compter_ouvriers()
	ville.monde.factions.envoyer(j)


# --- Le coffre de la mairie : toutes les réserves de la ville d'un coup ---

@rpc("any_peer", "call_local", "reliable")
func prendre_au_coffre(objet: String, n: int) -> void:
	var j := _maitre()
	if j == null or not DB.OBJETS.has(objet) or not _pres_du_coffre(j):
		return
	n = mini(clampi(n, 0, _societe().stock(objet)), Inventaire.place(j.fiche["inv"], objet))
	if n <= 0:
		ville.monde.actions.prevenir(j, "Plus de place dans ton sac.")
		return
	if DB.solidite(objet) > 0:
		for c: Array in _societe().coffres:
			n -= _passer(c, j.fiche["inv"], objet, n)
		ville.monde.actions.maj_main(j)
		ville.monde.actions.salir(j)
	else:
		ville.monde.actions.donner(j, objet, _societe().prelever(objet, n), false)
	_coffre_change(j)


## Passe des armes ou des tenues d'une liste à l'autre avec leur usure. Renvoie combien.
static func _passer(de: Array, vers: Array, objet: String, n: int) -> int:
	var faits := 0
	for i in de.size():
		if faits < n and de[i] != null and de[i]["id"] == objet:
			Inventaire.transferer(de, i, vers)
			faits += int(de[i] == null)
	return faits


## Objet vide : toutes les ressources du sac.
@rpc("any_peer", "call_local", "reliable")
func ranger_au_coffre(objet: String, n: int) -> void:
	var j := _maitre()
	if j == null or (objet != "" and not DB.OBJETS.has(objet)) or not _pres_du_coffre(j):
		return
	var inv: Array = j.fiche["inv"]
	var plein := false
	for o: String in ([objet] if objet != "" else DB.OBJETS.keys().filter(func(x): return DB.OBJETS[x]["type"] == "ressource")):
		var veut := mini(maxi(n, 0), Inventaire.compter(inv, o))
		var k := mini(veut, _societe().place(o))
		if k > 0 and DB.solidite(o) > 0:
			var manque := k
			for c: Array in _societe().coffres:
				manque -= _passer(inv, c, o, manque)
			k -= manque
		elif k > 0:
			Inventaire.retirer(inv, o, k)
			var reste := _societe().deposer(o, k)
			k -= reste
			if reste > 0:
				Inventaire.ajouter(inv, o, reste)
		plein = plein or k < veut
	if plein:
		ville.monde.actions.prevenir(j, "Les réserves sont pleines : bâtis un grenier.")
	ville.monde.actions.maj_main(j)
	ville.monde.actions.salir(j)
	_coffre_change(j)


func _pres_du_coffre(j: Joueur) -> bool:
	if a_portee(j):
		return true
	ville.monde.actions.prevenir(j, "Va à la mairie pour ouvrir le coffre.")
	return false


func _coffre_change(j: Joueur) -> void:
	ville.reserve_changee(j)
	ville.monde.factions.envoyer(j)


## Donne une tâche à un habitant ; vide = il choisit. Il l'accepte, mais garde son caractère.
@rpc("any_peer", "call_local", "reliable")
func confier_tache(id: int, metier: String) -> void:
	var j := _maitre()
	var s := _societe()
	if j == null or not s.gens.has(id) or (metier != "" and not metier in Societe.TACHES):
		return
	if s.gens[id].get("mission", false):
		ville.monde.actions.prevenir(j, "Il est parti en expédition.")
		return
	ville.monde.actions.prevenir(j, s.confier(id, metier))
	ville.monde.factions.envoyer(j)


## Laisse partir quelqu'un. Les autres habitants le voient d'un bon œil s'il était retenu.
@rpc("any_peer", "call_local", "reliable")
func laisser_partir(id: int) -> void:
	var j := _maitre()
	var s := _societe()
	if j == null or not s.gens.has(id) or s.gens[id].get("mission", false):
		return
	if s.gens[id].get("captif", 0.0) > 0.0:
		s.humeur = minf(s.humeur + 0.03, 1.0)
	s.noter(_jour(), "%s quitte la ville." % s.gens[id]["nom"])
	s.gens.erase(id)
	s.partants.append([id, "depart"])
	s._embaucher()
	ville._appliquer()
	ville.monde.factions.envoyer(j)


@rpc("any_peer", "call_local", "reliable")
func renommer(nom: String) -> void:
	var j := _maitre()
	nom = nom.strip_edges().replace("\n", " ").left(22)
	if j == null or nom.length() < 2 or nom == ville.plan.nom:
		return
	if ville.monde.villes.values().any(func(v: Ville): return v.plan.nom.to_lower() == nom.to_lower()):
		ville.monde.actions.prevenir(j, "Une ville porte déjà ce nom.")
		return
	_societe().noter(_jour(), "La ville s'appelle maintenant %s." % nom)
	_renommer.rpc(nom)
	ville.monde.factions.envoyer(j)


@rpc("authority", "call_local", "reliable")
func _renommer(nom: String) -> void:
	ville.renommer(nom)


## n > 0 : le joueur verse au trésor ; n < 0 : il se sert.
@rpc("any_peer", "call_local", "reliable")
func tresor(n: int) -> void:
	var j := _maitre()
	if j == null or not a_portee(j):
		if j:
			ville.monde.actions.prevenir(j, "Le coffre du trésor est à la mairie : va au registre ou vois le maire.")
		return
	n = clampi(n, -_societe().tresor, j.fiche["argent"])
	_societe().tresor += n
	ville.monde.commerce._payer(j, -n)
	Sons.jouer("vente", j.global_position)
	ville.monde.factions.envoyer(j)


@rpc("any_peer", "call_local", "reliable")
func construire_defense(quoi: String) -> void:
	var j := _maitre()
	if j == null:
		return
	var non := _societe().batir_defense(quoi)
	ville.monde.actions.prevenir(j, non if non != "" else "%s : les maçons se mettent au travail." % Societe.DEFENSES[quoi]["nom"])
	ville.monde.factions.envoyer(j)


# ============================================================ Vie de la ville (hôte, une fois par seconde environ)

func battement(delta: float) -> void:
	var s := _societe()
	if s.defenses != _montre:
		maj()
	_compter_ouvriers()
	_attirer_blob()
	if s.revoltee():
		var j := s.proprietaire
		ville.monde.factions.changer(j, s.faction, -40)
		liberer("La ville se soulève et chasse son propriétaire !")
	_suivre_assaut(delta)
	# Certaines nuits, une horde descend sur la ville
	var ciel := ville.monde.ciel
	if ciel.heure > 21.5 and _nuit_horde != ciel.jour and (not s.fondee or s.gens.size() >= Societe.PETIT_BOURG):
		_nuit_horde = ciel.jour
		if ciel.jour >= 4 and _assaut.is_empty() and randf() < 0.25:
			assaut("zombies", clampi(3 + ciel.jour / 3, 4, mini(14, 2 + s.gens.size() / 6)))
	# De temps en temps, à toute heure, une poignée de zombies tente sa chance si un joueur est là pour le voir
	if _jour_tire != ciel.jour:
		_jour_tire = ciel.jour
		_heure_petite = randf_range(1.0, 23.0) if ciel.jour >= 2 and randf() < PETITE_HORDE else -1.0
	if _heure_petite >= 0.0 and ciel.heure >= _heure_petite and _assaut.is_empty() and s.gens.size() >= Societe.PETIT_BOURG and ville.monde.joueur_proche(ville.plan.centre, Ville.VUE):
		_heure_petite = -1.0
		assaut("zombies", randi_range(3, 5))


## Les blobs employés ici ajoutent leurs bras à ceux des habitants.
func _compter_ouvriers() -> void:
	var s := _societe()
	s.ouvriers.clear()
	s.blobs = 0
	if s.proprietaire == "" and not _avait_ouvriers:
		return
	_avait_ouvriers = false
	for b: Blob in ville.monde.entites.de_genre("blob"):
		if b.cite != ville.plan.id:
			continue
		if b.maitre != s.proprietaire:         # la ville a changé de mains : il attend son maître dehors
			b.changer_ordre("rester", b.global_position)
			continue
		_avait_ouvriers = true
		s.blobs += 1
		s.ouvriers[b.tache] = s.ouvriers.get(b.tache, 0.0) + b.force_en_ville()
		# Envoyé de loin, il arrive quand personne ne regarde
		if not ville.contient(b.global_position, 30.0) and not ville.monde.joueur_proche(b.global_position, 45.0):
			b.global_position = ville.plan.monde(ville.plan.portes.pick_random()["pos"] * 0.92, 0.1)
	# Ceux qui n'ont pas de lit travaillent moins bien, comme les habitants
	if s.blobs > 0:
		for m: String in s.ouvriers:
			s.ouvriers[m] *= 1.0 - 0.15 * s.blobs_dehors() / s.blobs


const BLOBS_MAX := 30            # au-delà, plus aucun ne vient de lui-même
const VENUE_BLOB := 0.3          # chance par jour, s'il y a un lit libre et déjà un blob en ville

## Là où des blobs ont un toit et du travail, d'autres finissent par arriver.
func _attirer_blob() -> void:
	var s := _societe()
	if s._reste.get("jour_blob", -1) == _jour():
		return
	s._reste["jour_blob"] = _jour()
	if s.proprietaire == "" or s.blobs < 1 or s.blobs >= BLOBS_MAX or s.places_libres() < 1 or randf() > VENUE_BLOB:
		return
	var d := Blob.neuf()
	d["maitre"] = s.proprietaire
	var b := ville.monde.entites.creer("blob", d, ville.plan.monde(ville.plan.portes.pick_random()["pos"] * 0.92, 0.1)) as Blob
	b.employer(ville.plan.id, "fermier")
	s.noter(_jour(), "Un blob sans maître s'est installé en ville : il aide aux champs.")


var _avait_ouvriers := true


func _joueurs_concernes() -> Array:
	return ville.monde.entites.joueurs().filter(func(j): return j.ident == _societe().proprietaire or ville.contient(j.global_position, 60.0))


func _crier(texte: String) -> void:
	for j in _joueurs_concernes():
		ville.monde.actions.prevenir(j, texte)


## Lance une attaque : « zombies » ou une faction. Personne pour la voir ? Le calcul décide.
func assaut(genre: String, n: int) -> void:
	if not _assaut.is_empty():
		return
	var s := _societe()
	var qui: String = "Une horde de zombies" if genre == "zombies" else Factions.FACTIONS[genre]["nom"]
	if not ville.monde.joueur_proche(ville.plan.centre, Ville.VUE):
		_conclure(genre, n, n, qui)
		return
	var k := randi() % ville.plan.portes.size()
	var porte: Dictionary = ville.plan.portes[k]
	var dir: Vector2 = Vector2(sin(porte["rot"]), cos(porte["rot"]))
	var eids := []
	for i in n:
		var q: Vector2 = porte["pos"] + dir * (40.0 + i / 4 * 2.0) + dir.orthogonal() * (i % 4 - 1.5) * 1.8
		var p := ville.plan.monde(q)
		p.y = maxf(ville.monde.gen.hauteur(p.x, p.z), -0.5) + 0.2
		var dedans := ville.plan.monde(porte["pos"] - dir * 9.0, 0.1)
		if genre == "zombies":
			eids.append(ville.monde.entites.creer("zombie", {"type": ville.monde._type_zombie(p), "raid": dedans, "ville": ville.plan.id}, p).eid)
		else:
			eids.append(ville.monde.factions.recruter(genre, p, {"ville": ville.plan.id, "but": ville.plan.monde(ville.plan.accueil + Vector2.DOWN, 0.05)}).eid)
	_assaut = {"genre": genre, "eids": eids, "t": 0.0, "nb": n}
	s.noter(_jour(), "%s attaque%s la ville !" % [qui, "" if genre == "zombies" else "nt"])
	_crier("%s attaque%s %s !" % [qui, "" if genre == "zombies" else "nt", ville.plan.nom])
	ville.monde.entites._son.rpc("cloche" if s.defenses.get("cloche", 0) else "horde", ville.plan.centre)
	if s.defenses.get("cloche", 0) > 0:
		var chef: Entite = ville.monde.entites.liste[eids[0]]
		for c: Citoyen in ville._corps.values():
			if c.metier == "garde":
				c.attaquer(chef)
			elif genre != "zombies":
				c.fuir()


## Le seul joueur présent est tombé : les assaillants se retirent, avec leur butin si c'est une faction.
func abreger_assaut() -> void:
	if not _assaut.is_empty():
		_assaut["t"] = DUREE_ASSAUT
		_suivre_assaut(0.0)


func _suivre_assaut(delta: float) -> void:
	if _assaut.is_empty():
		return
	_assaut["t"] += delta
	var liste := ville.monde.entites.liste
	var vivants: Array = _assaut["eids"].filter(func(e): return liste.has(e) and not liste[e].mort)
	var genre: String = _assaut["genre"]
	var qui: String = "La horde" if genre == "zombies" else Factions.FACTIONS[genre]["nom"]
	if vivants.is_empty():
		_assaut = {}
		_societe().noter(_jour(), "L'attaque est repoussée.")
		_societe().humeur = minf(_societe().humeur + 0.05, 1.0)
		_crier("%s : l'attaque est repoussée !" % ville.plan.nom)
		if genre != "zombies":
			ville.monde.factions.victoire(_societe().proprietaire, genre)
		return
	var seuls := not ville.monde.joueur_proche(ville.plan.centre, Ville.VUE + 30.0)
	if not seuls and _assaut["t"] < DUREE_ASSAUT:
		return
	for e: int in vivants:
		ville.monde.entites.retirer(e)
	var nb: int = _assaut["nb"]
	_assaut = {}
	if seuls:
		_conclure(genre, vivants.size(), nb, qui)
	elif genre != "zombies":
		var pris := _societe().tresor * mini(vivants.size() * 5, 30) / 100
		_societe().tresor -= pris
		_societe().noter(_jour(), "Les assaillants repartent avec %d %s." % [pris, DB.MONNAIE])
		_crier("Les assaillants repartent avec %d %s du trésor." % [pris, DB.MONNAIE])
	if not seuls:
		ville.monde.nations.apres_assaut(ville, genre, vivants.size())


func _conclure(genre: String, n: int, _nb: int, qui: String) -> void:
	var s := _societe()
	var r := s.subir(n * (0.8 if genre == "zombies" else 1.1), _jour(), "zombie" if genre == "zombies" else "guerre")
	if genre != "zombies":
		ville.monde.factions.pertes(genre, int(n * (0.6 if r["tenu"] else 0.3)))
	var morts: int = r["morts"].size()
	var suites := []
	if morts > 0:
		suites.append("un habitant est mort" if morts == 1 else "%d habitants sont morts" % morts)
	if r["pille"] > 0:
		suites.append("%d %s ont été volés" % [r["pille"], DB.MONNAIE])
	var texte := "%s %s attaqué. La ville %s%s." % [qui, "a" if genre == "zombies" else "ont", "a tenu" if r["tenu"] else "n'a pas pu les arrêter",
		"" if suites.is_empty() else (", mais " if r["tenu"] else " : ") + " et ".join(suites)]
	s.noter(_jour(), texte)
	var j := ville.monde.entites.joueur_par_id(s.proprietaire)
	if j:
		ville.monde.actions.prevenir(j, "%s : %s" % [ville.plan.nom, texte])
	if not r["tenu"]:
		ville.monde.nations.apres_assaut(ville, genre, n)
	if r["tenu"] and genre != "zombies":
		ville.monde.factions.victoire(s.proprietaire, genre)


# ============================================================ Archers et pieux (hôte)

func _physics_process(delta: float) -> void:
	if ville.plan == null or not ville._eveillee or ville.societe == null:
		return
	var s := _societe()
	_t_tir -= delta
	_t_pieux -= delta
	if _t_tir <= 0.0:
		_t_tir = 1.4
		for k in s.defenses.get("archers", 0):
			_tirer(k)
	if _t_pieux <= 0.0:
		_t_pieux = 0.8
		for k in s.defenses.get("pieux", 0):
			var p := devant(k)
			for e: Entite in ville.monde.entites.liste.values():
				if not e.mort and ville.est_ennemi(e) and e.global_position.distance_to(p) < 6.0:
					if e is Joueur:
						ville.monde.actions.frappe_par(e, ville)
					e.blesser(8.0, null)


## Devant la porte k, à l'extérieur.
func devant(k: int, distance := 5.0) -> Vector3:
	var g: Dictionary = ville.plan.portes[k]
	return ville.plan.monde(g["pos"] + Vector2(sin(g["rot"]), cos(g["rot"])) * distance, 0.05)


func _tour(k: int, cote: int) -> Transform3D:
	var g: Dictionary = ville.plan.portes[k]
	# Tours de pierre en ville, simple plancher de guet derrière la palissade d'un village
	var haut := Vector2(6.78, 0.9) if ville.plan.modele == "ville" else Vector2(GUET_VILLAGE, -0.35)
	return Transform3D(Basis(Vector3.UP, g["rot"]), ville.plan.monde(g["pos"])) * Transform3D(Basis(), Vector3(cote * (ville.largeur_porte() / 2 + 1.5), haut.x, haut.y))


func _tirer(k: int) -> void:
	var cote := 1 if randf() < 0.5 else -1
	var de := _tour(k, cote).origin + Vector3.UP * 1.5
	var proche: Entite = null
	var dmin := PORTEE_ARCHERS
	for e: Entite in ville.monde.entites.liste.values():
		if e.mort or not ville.est_ennemi(e):
			continue
		var d := de.distance_to(e.global_position)
		if d < dmin and _voit(de, e):
			dmin = d
			proche = e
	if proche == null:
		return
	var vers := proche.global_position + Vector3.UP * 1.1
	_trait.rpc(k, cote, de, vers)
	await get_tree().create_timer(dmin / 38.0).timeout
	if is_instance_valid(proche) and not proche.mort and randf() < 0.8:
		if proche is Joueur:
			ville.monde.actions.frappe_par(proche, ville)
		proche.blesser(16.0, null)


func _voit(de: Vector3, e: Entite) -> bool:
	var q := PhysicsRayQueryParameters3D.create(de, e.global_position + Vector3.UP * 1.2, 1 | 2)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


@rpc("authority", "call_local", "unreliable")
func _trait(k: int, cote: int, de: Vector3, vers: Vector3) -> void:
	if ville.monde.headless or not ville.monde.charge or ville.plan == null:
		return
	var t := de.distance_to(vers) / 38.0
	var f := Fleche.new()
	f.monde = ville.monde
	f.vitesse = (vers - de) / t + Vector3.UP * 4.5 * t
	ville.monde.effets.add_child(f)
	f.global_position = de
	Sons.jouer("arc", de)
	var a := _ouvrages.get_node_or_null("Archer_%d_%d" % [k, cote]) as Node3D
	if a:
		a.rotation.y = atan2(vers.x - de.x, vers.z - de.z)


# ============================================================ Ce qu'on voit : drapeaux et ouvrages

func couleur() -> Color:
	var p := _societe().proprietaire
	return COULEURS[absi(hash(p)) % COULEURS.size()] if p != "" else Factions.FACTIONS[_societe().faction]["couleur"]


func etat() -> Dictionary:
	return {"couleur": couleur(), "defenses": _societe().defenses.duplicate()}


func maj() -> void:
	_montrer.rpc(couleur(), _societe().defenses.duplicate())


@rpc("authority", "call_local", "reliable")
func _montrer(c: Color, defenses: Dictionary) -> void:
	if ville.plan == null:
		return
	var neuves := defenses != _montre or _ouvrages == null
	_montre = defenses.duplicate()
	if palissade() and ville._mur == null and ville.dressee > 0:
		ville._palissade()
		ville.retracer()
	if ville.monde.headless:
		return
	if _tissu == null:
		_tissu = StandardMaterial3D.new()
		_tissu.roughness = 0.95
		_tissu.cull_mode = BaseMaterial3D.CULL_DISABLED
		_hisser()
	if not _bannieres and (ville.plan.modele != "fondee" or palissade()):
		_hisser_aux_portes()
	_tissu.albedo_color = c
	if neuves:
		_dresser()


## La palissade d'une ville fondée est-elle debout ? Les autres villes ont leurs remparts dès le départ.
func palissade() -> bool:
	return _montre.get("palissade", 0) > 0


var _bannieres := false
## Une bannière sur chaque tour de porte.
func _hisser_aux_portes() -> void:
	_bannieres = true
	var bois := Modeles.materiau(Color(0.25, 0.18, 0.12))
	for k in ville.plan.portes.size():
		for cote in [-1, 1]:
			var t := _tour(k, cote)
			_piece(Vector3(1.15, 2.7, 0.04), t * Transform3D(Basis(), Vector3(0, -2.2, 0.68)), _tissu)
			_piece(Vector3(1.4, 0.09, 0.09), t * Transform3D(Basis(), Vector3(0, -0.83, 0.68)), bois)


## Un grand drapeau devant la mairie.
func _hisser() -> void:
	var bois := Modeles.materiau(Color(0.25, 0.18, 0.12))
	for i in ville.plan.terrains.size():
		if ville.plan.terrains[i]["type"] == "mairie":
			var b := ville._plans[i]
			var t := ville.plan.repere(ville.plan.terrains[i]) * Transform3D(Basis(), Vector3(b.l / 2 + 0.9, 0, b.p / 2 + 0.6))
			_piece(Vector3(0.12, 9.0, 0.12), t.translated_local(Vector3(0, 4.5, 0)), bois)
			_piece(Vector3(2.4, 1.5, 0.03), t.translated_local(Vector3(1.26, 8.1, 0)), _tissu)


func _piece(taille: Vector3, t: Transform3D, m: Material, parent: Node3D = self) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = taille
	b.material = m
	mi.mesh = b
	mi.visibility_range_end = 260.0
	parent.add_child(mi)
	mi.global_transform = t


func _dresser() -> void:
	if _ouvrages:
		remove_child(_ouvrages)
		_ouvrages.queue_free()
	_ouvrages = Node3D.new()
	add_child(_ouvrages)
	for k in _montre.get("archers", 0):
		for cote in [-1, 1]:
			var a := Modeles.scene(Apparence.MODELE)
			a.name = "Archer_%d_%d" % [k, cote]
			_ouvrages.add_child(a)
			var h := Modeles.boite(a).size.y
			a.scale *= 1.75 / maxf(h, 0.01)
			Apparence.habiller(a, {"visage": 0, "coiffure": 1, "barbe": 2, "haut": 2, "bas": 0, "chaussures": 1, "gants": 1, "sac": 0, "peau": 2, "cheveux": 1, "c_haut": 0, "c_bas": 0, "c_chaussures": 3, "taille": 1.0, "carrure": 1.0})
			a.global_transform = Transform3D(_tour(k, cote).basis * a.global_basis, _tour(k, cote).origin)
			for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
				mi.visibility_range_end = 120.0
			var anim: AnimationPlayer = a.find_child("AnimationPlayer", true, false)
			anim.get_animation("Idle_Neutral").loop_mode = Animation.LOOP_LINEAR
			anim.play("Idle_Neutral")
			var attache := BoneAttachment3D.new()
			var sq: Skeleton3D = a.find_child("Skeleton3D", true, false)
			sq.add_child(attache)
			attache.bone_name = "Wrist.L"
			var arc := Modeles.objet("arc")
			var pivot := Node3D.new()
			attache.add_child(pivot)
			pivot.scale = Vector3.ONE / maxf(sq.global_basis.get_scale().x, 0.0001)
			pivot.add_child(arc)
	for k in _montre.get("pieux", 0):
		var g: Dictionary = ville.plan.portes[k]
		var base := Transform3D(Basis(Vector3.UP, g["rot"]), ville.plan.monde(g["pos"]))
		for cote in [-1, 1]:
			for i in 3:
				var n := Node3D.new()
				_ouvrages.add_child(n)
				Structures._habiller(n, "pieux")
				var p := base * Vector3(cote * (ville.largeur_porte() / 2 + 1.4 + i * 2.7), 0, 5.2 - i * 0.7)
				p.y = ville.monde.gen.hauteur(p.x, p.z)
				n.global_transform = Transform3D(base.basis * Basis(Vector3.UP, cote * 0.2), p)
	if _montre.get("cloche", 0) > 0:
		var t := Transform3D(Basis(), ville.registre)
		for i in ville.plan.terrains.size():
			if ville.plan.terrains[i]["type"] == "mairie":
				t = ville.plan.repere(ville.plan.terrains[i]) * Transform3D(Basis(), Vector3(-ville._plans[i].l / 2 - 1.8, 0, ville._plans[i].p / 2 + 0.4))
		var bois := Modeles.materiau(Color(0.30, 0.21, 0.14))
		for x in [-0.8, 0.8]:
			_piece(Vector3(0.18, 3.4, 0.18), t.translated_local(Vector3(x, 1.7, 0)), bois, _ouvrages)
		_piece(Vector3(2.1, 0.2, 0.22), t.translated_local(Vector3(0, 3.4, 0)), bois, _ouvrages)
		var mi := MeshInstance3D.new()
		var cloche := CylinderMesh.new()
		cloche.top_radius = 0.18
		cloche.bottom_radius = 0.46
		cloche.height = 0.75
		var bronze := StandardMaterial3D.new()
		bronze.albedo_color = Color(0.55, 0.40, 0.18)
		bronze.metallic = 0.8
		bronze.roughness = 0.4
		cloche.material = bronze
		mi.mesh = cloche
		_ouvrages.add_child(mi)
		mi.global_transform = t.translated_local(Vector3(0, 2.85, 0))
