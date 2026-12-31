class_name Regrets
extends Node
## Les donneurs de quêtes tués par les joueurs, et leur retour. L'hôte décide, la liste est commune à toute la partie.
## Est tuable tout Pnj dont les données portent :
##   "quete": {"genre": "principale" ou "annexe", "titre": ...}   et   "cle" : un nom unique, toujours le même d'une partie à l'autre.
## Un personnage de l'histoire n'a besoin de rien d'autre : message, onglet Regrets et résurrection suivent. Celui qui le crée
## vérifie seulement absent(cle) avant. Les demandeurs croisés en ville ou sur les routes (voir Evenements) y figurent aussi.

const GENRES := {"principale": "quête principale", "annexe": "quête secondaire"}

var monde: Monde
var liste: Array = []             # {cle, nom, genre, titre, lieu, jour} ; chez l'hôte aussi de quoi le faire revenir
var _num := 0


func absent(cle: String) -> bool:
	return liste.any(func(r): return r["cle"] == cle)


## Un Pnj qui donnait une quête vient de mourir.
func mort_pnj(p: Pnj) -> void:
	var c: String = p.donnees["cle"]
	if absent(c):
		return
	var q: Dictionary = p.donnees["quete"]
	_ajouter({"cle": c, "nom": p.nom, "genre": q["genre"], "titre": q["titre"], "lieu": _lieu(p.global_position), "jour": monde.ciel.jour,
		"donnees": p.donnees.duplicate(true), "pos": p.place_habituelle(), "rot": p.angle_habituel()})


## Un demandeur croisé en ville ou sur la route vient de mourir. s : sa scène (voir Evenements).
func mort_demandeur(e: Passant, s: Dictionary) -> void:
	if s.get("reglee", false):        # sa quête était déjà donnée
		return
	_num += 1
	var r := {"cle": "demandeur:%d" % _num, "nom": e.nom, "genre": "annexe", "titre": s["service"]["titre"] if s.has("service") else "", "lieu": _lieu(e.global_position), "jour": monde.ciel.jour,
		"fiche": e.fiche.duplicate(true), "arme": e.donnees.get("arme", ""), "demande": {}}
	if s.has("objet"):
		r["titre"] = "Apporter : %s (%d)" % [DB.nom_objet(s["objet"]), s["nb"]]
	for k: String in ["service", "objet", "nb", "gain"]:
		if s.has(k):
			r["demande"][k] = s[k]
	_ajouter(r)


func _lieu(p: Vector3) -> String:
	var v := monde.ville_en(p, 20.0)
	if v:
		return v.societe.nom
	var l := monde.gen.lieu_proche(p, ["village", "bivouac"])
	return l["nom"] if not l.is_empty() and l["pos"].distance_to(p) < l["rayon"] + 40.0 else "Sur les routes"


func _ajouter(r: Dictionary) -> void:
	liste.append(r)
	monde.actions.annoncer("%s n'est plus. Ce personnage était destiné à donner une %s." % [r["nom"], GENRES[r["genre"]]])
	monde.actions.annoncer("Tu peux le ressusciter dans l'onglet Regrets ({menu}).")
	_diffuser()


## Il était revenu, mais il est reparti sans qu'on règle sa quête : on pourra le rappeler.
func remettre(r: Dictionary) -> void:
	liste.append(r)
	monde.actions.annoncer("%s est reparti sans réponse. L'onglet Regrets permet de le rappeler." % r["nom"])
	_diffuser()


@rpc("any_peer", "call_local", "reliable")
func ressusciter(cle: String) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	if j == null or j.mort or not multiplayer.is_server():
		return
	for r: Dictionary in liste:
		if r["cle"] != cle:
			continue
		if cle.begins_with("demandeur:"):
			var non := monde.evenements.rappeler(j, r)
			if non != "":
				monde.actions.prevenir(j, non)
				return
			liste.erase(r)
			monde.actions.annoncer("%s est de retour, tout près de %s." % [r["nom"], j.nom])
		else:
			liste.erase(r)
			_relever(r)
			monde.actions.annoncer("%s est de retour : %s." % [r["nom"], r["lieu"]])
		_diffuser()
		return


func _relever(r: Dictionary) -> void:
	for p: Pnj in monde.entites.de_genre("pnj"):       # son corps est peut-être encore là
		if p.donnees.get("cle", "") == r["cle"]:
			monde.entites.retirer(p.eid)
	if r["donnees"].has("annexe"):
		monde.annexes.revenu(r["donnees"]["annexe"])
		return
	for h: Dictionary in Histoire.HABITANTS:
		if h["role"] == r["donnees"].get("role", ""):
			monde.habitant(h)
			return
	monde.entites.creer("pnj", r["donnees"].duplicate(true), r["pos"], r["rot"])


# --- Chez tout le monde ---

func publique() -> Array:
	return liste.map(func(r): return {"cle": r["cle"], "nom": r["nom"], "genre": r["genre"], "titre": r["titre"], "lieu": r["lieu"], "jour": r["jour"]})


func _diffuser() -> void:
	recevoir.rpc(publique())
	_montrer()


@rpc("authority", "call_remote", "reliable")
func recevoir(l: Array) -> void:
	liste = l
	_montrer()


func _montrer() -> void:
	monde.interface.regrets_changes()


# --- Sauvegarde ---

func exporter() -> Dictionary:
	return {"liste": liste + monde.evenements.rappeles(), "num": _num}


func importer(d: Dictionary) -> void:
	liste = d.get("liste", []).duplicate(true)
	_num = d.get("num", 0)
