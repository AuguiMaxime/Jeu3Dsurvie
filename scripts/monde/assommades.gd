class_name Assommades
extends Node
## Assommer quelqu'un par derrière, accroupi, puis le fouiller avant qu'il ne se réveille. L'hôte décide.

const DUREE := 120.0              # secondes réelles au sol
const PORTEE := 2.2
const PORTEE_FOUILLE := 2.8
const APPUI := 0.6
const DOS := 0.1                  # cosinus : au-delà, on est devant lui

# Chance de réussir d'un débutant, ce qu'ajoute chaque niveau d'Assommage, et ce que change la cible
const CHANCE := 0.55
const PAR_NIVEAU := 0.01
const SUR := 0.97
const ENDORMI := 0.30
const COSTAUD := {"brute": -0.20, "blinde": -0.20, "chef": -0.20, "garde": -0.10}
const REUSSI := 30.0             # expérience
const RATE := 14.0

var monde: Monde
var imposee := -1.0              # chance imposée par les essais automatiques


## Ceux que l'on peut surprendre. Ni les monstres des grottes, ni les gens du Refuge, ni ses propres compagnons.
func possible(e: Entite) -> bool:
	if e.mort or e.assomme > 0.0 or e.donnees.has("jeu"):      # dans l'arène, on se bat de face
		return false
	if e is Zombie:
		return not e.def.has("boss") and not e.captif
	if e is Citoyen:
		return true
	if e is Survivant:
		return e.maitre == "" and not e.a_terre() and e.porteur == 0
	return e is Soldat or e is Acheteur


## Ce joueur est-il hors de sa vue, tout près ? On surprend un dormeur de n'importe quel côté.
func dans_le_dos(j: Joueur, e: Entite) -> bool:
	var v := j.global_position - e.global_position
	if absf(v.y) > 1.4:
		return false
	v.y = 0.0
	return v.length() < 0.2 or e.etat == "dort" or e.avant().dot(v.normalized()) < DOS


## Chance de réussir, de 0 à 1 : la même à l'affichage et au tirage.
func chance(j: Joueur, e: Entite) -> float:
	var genre := ""
	if e is Zombie:
		genre = e.type
	elif e is Citoyen:
		genre = e.metier
	elif e is Bandit:
		genre = "chef" if e.chef else ""
	elif e is Soldat and not e is Voyageur:
		genre = "garde"
	return clampf(CHANCE + j.niveau("assommage") * PAR_NIVEAU + COSTAUD.get(genre, 0.0) + (ENDORMI if e.etat == "dort" else 0.0), 0.1, SUR)


## Chez le joueur : qui surprendre, ou qui fouiller. Rien si personne n'est à portée.
func viser(j: Joueur, dir: Vector3) -> Dictionary:
	var trouve: Entite = null
	var note := PORTEE_FOUILLE
	for e: Entite in monde.entites.liste.values():
		if e == j or e.mort or (e.assomme <= 0.0 and not j.accroupi):
			continue
		var v := e.global_position - j.global_position
		if absf(v.y) > 1.6:
			continue
		v.y = 0.0
		var d := v.length()
		if d >= note or (d > 0.9 and dir.angle_to(v) > 0.8):
			continue
		if e.assomme > 0.0 or (d < PORTEE and possible(e) and dans_le_dos(j, e) and j.atteint(e)):
			note = d
			trouve = e
	if trouve == null:
		return {}
	if trouve.assomme <= 0.0:
		return {"genre": "assommer", "id": trouve.eid, "texte": "Maintenir pour assommer %s (%d %%)" % [trouve.nom, roundi(chance(j, trouve) * 100.0)], "maintenir": APPUI}
	return {"genre": "conteneur", "id": "e:%d" % trouve.eid, "texte": Commandes.texte("Fouiller : %s (assommé)\n{interagir} maintenu : emporter%s" % [trouve.nom, " et ligoter" if Inventaire.compter(j.fiche.get("inv", []), "corde") > 0 else ""]),
		"tenir": ["emporter", trouve.eid]}


# ============================================================ Côté hôte

func tenter(j: Joueur, e: Entite) -> void:
	if not j.accroupi or j.porte != 0 or j.en_cage or not possible(e) or e.global_position.distance_to(j.global_position) > PORTEE + 1.0 or not j.atteint(e):
		return
	if not dans_le_dos(j, e) or _sur_ses_gardes(j, e):
		monde.actions.prevenir(j, "%s t'a vu venir !" % e.nom)
		return
	j.repit = 0.0
	monde.entites.montrer_action(j, "attaque")
	if randf() >= (chance(j, e) if imposee < 0.0 else imposee):
		monde.actions.gagner(j, "assommage", RATE)
		_rater(j, e)
		return
	monde.actions.gagner(j, "assommage", REUSSI)
	assommer(e)
	monde.actions.gagner(j, "discretion", 12.0)
	var v := ville_de(e)
	if v == null or e is Zombie or v.est_ennemi(e) or not _vu(v, j, e):
		monde.actions.prevenir(j, "%s est au sol pour deux minutes. Approche-toi pour fouiller ses poches ({interagir})." % e.nom)


## Le coup n'a pas suffi : la victime se retourne et se bat jusqu'à la mort (voir Entite.adversaire).
## Un visiteur désarmé s'enfuit, un esclave ne se venge pas, et les gens de sa propre ville se laissent faire.
func _rater(j: Joueur, e: Entite) -> void:
	monde.actions.prevenir(j, "Raté ! %s se retourne." % e.nom)
	if e is Citoyen:
		e.interrompre()
		e.reprendre_ses_esprits()
	var v := j.global_position - e.global_position
	e.rotation.y = atan2(v.x, v.z)
	if not (e is Acheteur or e is Esclave or (e is Citoyen and e.ville.est_chez_lui(j))):
		e.rancune = j.ident
	if e is Zombie:
		e._cible = j
	elif e is Esclave:
		pass
	elif e is Voyageur:
		for k in Voyageur.PATIENCE:
			monde.convois.facher(e, j)
	elif e is Soldat:
		if e is Bandit and e.cache:
			e.surgir(j.ident)
		if e is Bandit:
			monde.evenements.rompre(e, j)
		if e is Geolier:
			monde.bagnes.rebelle(e.bagne, j)
		e._ennemi = j
	elif e is Acheteur:
		e.fuir()
	if e is Citoyen or e is Acheteur:
		e.ville.delit(j, "coup", 0, Textes.hasard("Témoin : on m'attaque"))      # cette fois, la victime est témoin
	if e is Citoyen and e.rancune != "":
		e.attaquer(j)


func _sur_ses_gardes(j: Joueur, e: Entite) -> bool:
	if e is Zombie:
		return e._cible == j
	if e is Soldat or e is Citoyen:
		return e._ennemi == j
	return false


## Quelqu'un de la ville l'a-t-il vu faire ? Si oui, elle réagit comme pour un vol.
func _vu(v: Ville, j: Joueur, victime: Entite) -> bool:
	return v.delit(j, "coup", 0, Textes.hasard("Témoin : quelqu'un est assommé"), victime) != null


## La ville dont les gens s'indigneraient : la sienne, ou celle où il se trouve.
func ville_de(e: Entite) -> Ville:
	if e is Citoyen or e is Acheteur:
		return e.ville
	return monde.ville_en(e.global_position)


func assommer(e: Entite, duree := DUREE) -> void:
	if e.poches == null:
		e.poches = monde.entites.tirer_poches(e)
	e.valeur_poches = Fouille.valeur(e.poches)
	e.recul = Vector3.ZERO
	if e is Zombie or e is Soldat:
		e.oublier()
	if e is Bandit:
		e.cache = false
	if e is Citoyen:
		e.interrompre()
	_coucher.rpc(e.eid, duree)
	monde.entites.crier(e, "assomme")


@rpc("authority", "call_local", "reliable")
func _coucher(id: int, duree: float) -> void:
	if monde.entites.liste.has(id):
		monde.entites.liste[id].coucher(duree)


## Il se relève, au bout du temps prévu ou parce qu'on le frappe.
func reveiller(e: Entite) -> void:
	_relever.rpc(e.eid)
	var cle := "e:%d" % e.eid
	for pair: int in monde.actions._ouverts.keys():
		if monde.actions._ouverts[pair] == cle:
			monde.actions._ouverts.erase(pair)
	if e is Citoyen:
		e.reprendre_ses_esprits()


@rpc("authority", "call_local", "reliable")
func _relever(id: int) -> void:
	if not monde.entites.liste.has(id):
		return
	var e: Entite = monde.entites.liste[id]
	e.assomme = 0.0
	if not e.mort:
		e.etat = "repos"
		e.collision_layer = 8
	if monde.interface.conteneur_ouvert() == "e:%d" % id:
		monde.interface.fermer_menu()
		monde.interface.message("%s se réveille !" % e.nom)


## Après chaque mouvement dans ses poches : c'est voler, si quelqu'un regarde.
func change(j: Joueur, e: Entite) -> void:
	var apres := Fouille.valeur(e.poches)
	var pris: int = e.valeur_poches - apres
	e.valeur_poches = apres
	var v := ville_de(e)
	if pris > 0 and v and not e is Zombie and not v.est_ennemi(e):
		v.vol(j, pris)
