class_name Ramassage
extends Node
## Ramassage groupé : tout ce qui traîne autour du joueur dans une seule liste.
## Le joueur demande, l'hôte dresse la liste, puis donne ce qui a été choisi.

const RAYON := 5.0

var monde: Monde


func _nature(p: Vector3) -> Array:
	var types := DB.NATURE.keys().filter(func(t): return DB.NATURE[t]["outil"] == "main")
	return monde.nature.autour(p, RAYON, types).filter(func(i): return absf(monde.gen.nat_pos[i].y - p.y) < 3.0)


## Clés des sacs et des caisses à portée.
func _contenants(p: Vector3) -> Array:
	var r := []
	for s: Sac in monde.entites.de_genre("sac"):
		if s.global_position.distance_to(p) < RAYON:
			r.append("e:%d" % s.eid)
	for i in monde.gen.caisses.size():
		if monde.gen.caisses[i]["pos"].distance_to(p) < RAYON and monde.gardien(i) == "":
			r.append("c:%d" % i)
	return r


## Chez le joueur : s'il y a plusieurs choses à prendre, la touche ouvre la liste.
func grouper(j: Joueur, c: Dictionary) -> Dictionary:
	var cle := str(c.get("id", ""))
	var sac: bool = c.get("genre", "") == "conteneur" and (cle.begins_with("c:") or (cle.begins_with("e:") and monde.entites.liste.get(int(cle.substr(2))) is Sac))
	if not sac and c.get("genre", "") != "nature":
		return c
	if cle.begins_with("c:") and monde.gardien(int(cle.substr(2))) != "":
		return c
	var p := j.global_position
	var n := _nature(p).size() + _contenants(p).size()
	if n < 2:
		return c
	return {"genre": "autour", "id": 0, "texte": "%s (+%d autour)" % [c["texte"], n - 1]}


## [{cle, objet, nom, nb}] : une ligne par sorte de plante, une par objet trouvé dans les sacs.
func lister(j: Joueur) -> Array:
	var p := j.global_position
	var plantes := {}
	for i: int in _nature(p):
		var t: String = monde.gen.nat_type[i]
		plantes[t] = plantes.get(t, 0) + 1
	var objets := {}
	for cle: String in _contenants(p):
		var cases = monde.actions.cases(j, cle)
		if cases == null:
			continue
		for c in cases:
			if c != null:
				var s := Inventaire.sorte(c)
				if not objets.has(s):
					objets[s] = [c["id"], Rarete.nom(c), 0]
				objets[s][2] += c["n"]
	var r := []
	for t: String in plantes:
		r.append({"cle": "n:" + t, "objet": DB.NATURE[t]["butin"].keys()[0], "nom": DB.NATURE[t]["nom"], "nb": plantes[t]})
	for o: String in objets:
		r.append({"cle": "o:" + o, "objet": objets[o][0], "nom": objets[o][1], "nb": objets[o][2]})
	return r


func ouvrir(j: Joueur) -> void:
	var l := lister(j)
	if l.is_empty():
		monde.actions.prevenir(j, "Il n'y a plus rien à ramasser ici.")
	_envoyer(j, l)


func _envoyer(j: Joueur, l: Array) -> void:
	if j.local:
		_liste(l)
	else:
		_liste.rpc_id(j.pair, l)


@rpc("authority", "call_remote", "reliable")
func _liste(l: Array) -> void:
	monde.interface.montrer_tas(l)


## Prend une ligne de la liste, ou tout si la clé est vide.
@rpc("any_peer", "call_local", "reliable")
func prendre(voulu: String) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	if j == null or j.mort or j.vehicule or j.porte != 0:
		return
	var p := j.global_position
	var inv: Array = j.fiche["inv"]
	var gains := {}
	var plein := false
	for i: int in _nature(p):
		var t: String = monde.gen.nat_type[i]
		if voulu != "" and voulu != "n:" + t:
			continue
		var butin: Dictionary = DB.NATURE[t]["butin"]
		if butin.keys().any(func(o): return Inventaire.place(inv, o) < butin[o][1]):
			plein = true
			continue
		var pris := monde.nature.recolter(i, p)
		for o: String in pris:
			var reste := Inventaire.ajouter(inv, o, pris[o])
			gains[o] = gains.get(o, 0) + pris[o] - reste
			if reste > 0:
				monde.actions.donner(j, o, reste)
		monde.actions.gagner(j, "recolte", 0.8)
	for cle: String in _contenants(p):
		var cases = monde.actions.cases(j, cle)
		if cases == null:
			continue
		for i in cases.size():
			if cases[i] == null or (voulu != "" and voulu != "o:" + Inventaire.sorte(cases[i])):
				continue
			var o: String = cases[i]["id"]
			var avant: int = cases[i]["n"]
			Inventaire.transferer(cases, i, inv)
			var reste: int = cases[i]["n"] if cases[i] != null else 0
			plein = plein or reste > 0
			if avant > reste:
				gains[o] = gains.get(o, 0) + avant - reste
		monde.actions.conteneur_change(cle)
		if cle.begins_with("e:") and Inventaire.est_vide(cases) and not monde.actions._ouverts.values().has(cle):
			monde.entites.retirer(int(cle.substr(2)))
	for o: String in gains:
		if gains[o] > 0:
			monde.actions._gain(j, o, gains[o])
			monde.actions.evenement(j, "obtenir", o, gains[o])
	if not gains.is_empty():
		monde.entites.montrer_action(j, "ramasser")
		Sons.jouer("ramasser", p)
	if plein:
		monde.actions.prevenir(j, "Sac plein !")
	monde.actions.maj_main(j)
	monde.actions.salir(j)
	_envoyer(j, lister(j))
