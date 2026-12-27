class_name Commerce
extends Node
## Marchés : l'hôte tient les étals, la caisse des marchands et les prix.
## Un prix monte quand l'étal se vide et baisse quand il déborde.

const MARGE_ACHAT := 1.15        # ce que paie le joueur
const MARGE_VENTE := 0.60        # ce que reçoit le joueur
const PORTEE := 9.0
const PORTEE_PORTEURS := 15.0
const BLOBS_EN_VENTE := 3
const CAISSE := 1500

# Ce que le village garde en temps normal sur son étal
const ETAL_VILLAGE := {
	"bois": 60, "pierre": 60, "fibre": 40, "minerai_fer": 20, "lingot_fer": 10, "planche": 40, "corde": 12, "tissu": 8, "cuir": 8, "ferraille": 16,
	"baies": 20, "champignon": 10, "fleur": 8, "viande_crue": 10, "viande_cuite": 10, "soupe": 4, "gourde_vide": 3, "eau_propre": 5, "bandage": 6, "antidote": 3,
	"hache_pierre": 2, "pioche_pierre": 2, "hache_fer": 1, "pioche_fer": 1, "torche": 4, "filet": 3, "collier": 2,
	"lance": 2, "massue": 1, "machette": 1, "arc": 2, "fleche": 40, "cartouche": 16,
	"couteau": 2, "batte": 1, "pelle": 1, "fronde": 1, "arbalete_poing": 1, "carreau": 20, "pistolet": 1, "balle_pistolet": 36, "poudre": 8, "tomahawk": 3, "couteau_lancer": 6, "molotov": 3, "manteau": 1, "armure": 1, "bonnet": 1, "casque_cuir": 1, "gants_cuir": 1, "bottes_cuir": 1,
	"essence": 6, "trousse_outils": 2, "pieces_moteur": 2,
	"graines_legumes": 5, "graines_ble": 5, "graines_mais": 4, "graines_citrouille": 3,
}

var monde: Monde
var marches := {}        # id -> {nom, stock, cibles, besoins, caisse, jour, nouvelle}
var reserves := {}       # id -> objet avec stock(o), deposer(o, n), prelever(o, n) : une ville branche ici ses coffres
var _clients := {}       # pair -> id du marché ouvert


## Ouvre un marché. enclos : où se tiennent les blobs à vendre (Vector3.INF = pas de blobs).
func creer_marche(id: String, nom: String, cibles: Dictionary, enclos := Vector3.INF, reserve: Object = null) -> void:
	if reserve:
		reserves[id] = reserve
	if not marches.has(id):
		marches[id] = {"nom": nom, "stock": cibles.duplicate(), "besoins": {}, "caisse": CAISSE, "jour": monde.ciel.jour, "nouvelle": ""}
	marches[id]["cibles"] = cibles
	marches[id]["enclos"] = enclos
	_remplir_enclos(id)


# ============================================================ Prix (mêmes calculs chez l'hôte et chez le joueur)

static func prix_unitaire(o: String, stock: int, cible: int, besoin: float) -> float:
	return DB.VALEURS.get(o, 5) * besoin * clampf(pow(2.0, 1.0 - float(stock) / maxi(cible, 1)), 0.4, 2.0)


## Total pour n objets. Chaque unité change le prix de la suivante.
static func total(o: String, stock: int, cible: int, besoin: float, n: int, achat: bool) -> int:
	var t := 0.0
	for k in n:
		# Le même objet vaut pareil qu'il quitte l'étal ou qu'il y arrive : pas d'aller-retour gagnant
		t += prix_unitaire(o, stock - k if achat else stock + k + 1, cible, besoin)
	return ceili(t * MARGE_ACHAT) if achat else floori(t * MARGE_VENTE)


static func valeur_blob(niveau: int) -> float:
	return DB.VALEUR_BLOB + DB.VALEUR_NIVEAU * (niveau - 1)


func cible(id: String, o: String) -> int:
	return marches[id]["cibles"].get(o, clampi(120 / int(DB.VALEURS.get(o, 5)), 1, 12))


func besoin(id: String, o: String) -> float:
	return marches[id]["besoins"].get(o, {}).get("facteur", 1.0)


func stock(id: String, o: String) -> int:
	return reserves[id].stock(o) if reserves.has(id) else marches[id]["stock"].get(o, 0)


## Un allié de la ville paie 10 % de moins.
func remise(j: Joueur, id: String) -> float:
	if not monde.villes.has(id):
		return 1.0
	return 0.9 if monde.factions.statut(j.ident, monde.villes[id].societe.faction) == "allié" or monde.villes[id].societe.proprietaire == j.ident else 1.0


func _bouger_stock(id: String, o: String, n: int) -> void:
	if reserves.has(id):
		if n > 0:
			reserves[id].deposer(o, n)
		else:
			reserves[id].prelever(o, -n)
	else:
		marches[id]["stock"][o] = maxi(stock(id, o) + n, 0)


func prix_vente_blob(id: String, niveau: int) -> int:
	var n := blobs_a_vendre(id).size()
	return roundi(valeur_blob(niveau) * 0.6 * clampf(pow(2.0, 1.0 - float(n) / BLOBS_EN_VENTE), 0.5, 1.4))


# ============================================================ La vie du marché

## Appelé régulièrement par l'hôte : une fois par jour, les habitants consomment et produisent.
func battement() -> void:
	for id: String in marches:
		var m: Dictionary = marches[id]
		while m["jour"] < monde.ciel.jour:
			m["jour"] += 1
			_nouveau_jour(id)


func _nouveau_jour(id: String) -> void:
	var m: Dictionary = marches[id]
	m["caisse"] += int((CAISSE - m["caisse"]) * 0.5) if m["caisse"] < CAISSE else 0
	if not reserves.has(id):
		for o: String in DB.VALEURS:
			var normal: int = m["cibles"].get(o, 0)
			var ecart: int = normal - stock(id, o)
			if ecart != 0:
				_bouger_stock(id, o, int(signf(ecart)) * mini(absi(ecart), maxi(ceili(absi(ecart) * randf_range(0.25, 0.5)), 1)))
	m["nouvelle"] = ""
	for o: String in m["besoins"].keys():
		if m["besoins"][o]["fin"] <= m["jour"]:
			m["besoins"].erase(o)
	if m["besoins"].is_empty() and randf() < 0.45:
		var o: String = ["bois", "pierre", "planche", "viande_cuite", "baies", "cuir", "tissu", "eau_propre", "bandage", "lingot_fer", "fleur"].pick_random()
		var pourquoi: String = ["Les réparations blobent", "Une caravane n'est jamais arrivée", "La nuit a été rude", "On prépare l'hiver"].pick_random()
		m["besoins"][o] = {"facteur": 1.8, "fin": m["jour"] + 2, "texte": "%s : %s payé presque le double pendant deux jours." % [pourquoi, DB.nom_objet(o).to_lower()]}
	_remplir_enclos(id)
	rafraichir(id)


func nouvelle(id: String) -> String:
	for b in marches[id]["besoins"].values():
		return b["texte"]
	return "Rien ne manque ici en ce moment."


func blobs_a_vendre(id: String) -> Array:
	return monde.entites.blobs_de("#" + id)


func _remplir_enclos(id: String) -> void:
	var c: Vector3 = marches[id]["enclos"]
	if c == Vector3.INF:
		return
	var la := blobs_a_vendre(id)
	# Au-delà de l'enclos plein, quelques-uns partent chez d'autres acheteurs
	while la.size() > BLOBS_EN_VENTE + 2:
		monde.entites.retirer(la.pop_front().eid)
	for k in BLOBS_EN_VENTE - la.size():
		var d := Blob.neuf()
		d["niveau"] = [1, 1, 1, 2, 2, 3].pick_random()
		var b := monde.entites.creer("blob", d, _place(c)) as Blob
		_exposer(b, id)


func _place(c: Vector3) -> Vector3:
	var p := c + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.3, 1.2)
	p.y = monde.gen.hauteur(p.x, p.z) + 0.2
	return p


func _exposer(b: Blob, id: String) -> void:
	b.maitre = "#" + id
	b.prix = roundi(valeur_blob(b.niveau) * MARGE_ACHAT)
	# Chacun son coin de l'enclos : le plus dégagé
	var coin := Vector3.ZERO
	var libre := -1.0
	for k in 5:
		var p: Vector3 = marches[id]["enclos"] + Vector3.BACK.rotated(Vector3.UP, k * TAU / 5) * 1.25
		var d := 9.0
		for autre: Blob in blobs_a_vendre(id):
			if autre != b:
				d = minf(d, autre.poste.distance_to(p))
		if d > libre + 0.01:
			libre = d
			coin = p
	coin.y = monde.gen.hauteur(coin.x, coin.z)
	b.donnees["enclos"] = 0.4
	b.changer_ordre("rester", coin)


# ============================================================ Côté joueur : ouvrir, acheter, vendre

func _joueur() -> Joueur:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	return j if j and not j.mort else null


## Le joueur est-il encore devant ce marché ?
func _a_portee(j: Joueur, id: String) -> bool:
	if j == null or not marches.has(id):
		return false
	for e in monde.entites.de_genre("pnj"):
		if e.donnees.get("marche", "") == id and e.global_position.distance_to(j.global_position) < PORTEE:
			return true
	if reserves.has(id) and not reserves[id].marche_ouvert(j):
		return false
	return reserves.has(id) or blobs_a_vendre(id).any(func(b): return b.global_position.distance_to(j.global_position) < PORTEE)


func ouvrir(j: Joueur, id: String, rayon: String) -> void:
	if _a_portee(j, id):
		_clients[j.pair] = id
		_envoyer(j, id, rayon)


@rpc("any_peer", "call_local", "reliable")
func fermer() -> void:
	_clients.erase(Reseau.expediteur())


func rafraichir(id: String) -> void:
	for pair: int in _clients.keys():
		var j := monde.entites.joueur_de(pair)
		if j == null:
			_clients.erase(pair)
		elif _clients[pair] == id:
			_envoyer(j, id, "")


## Les blobs du joueur qui le suivent : leurs baluchons comptent comme son sac.
func porteurs(j: Joueur) -> Array:
	return monde.entites.blobs_de(j.ident).filter(func(b): return b.ordre == "suivre" and b.global_position.distance_to(j.global_position) < PORTEE_PORTEURS)


func possede(j: Joueur, o: String) -> int:
	var n := Inventaire.compter(j.fiche["inv"], o)
	for b: Blob in porteurs(j):
		n += Inventaire.compter(b.contenu, o)
	return n


func _envoyer(j: Joueur, id: String, rayon: String) -> void:
	var m: Dictionary = marches[id]
	var d := {"id": id, "nom": m["nom"], "rayon": rayon, "caisse": m["caisse"], "nouvelle": nouvelle(id), "argent": j.fiche["argent"], "remise": remise(j, id), "objets": {}, "a_vendre": [], "miens": []}
	for o: String in DB.VALEURS:
		var s := stock(id, o)
		var n := possede(j, o)
		if s > 0 or n > 0:
			d["objets"][o] = [n, s, cible(id, o), besoin(id, o)]
	for b: Blob in blobs_a_vendre(id):
		d["a_vendre"].append([b.eid, b.nom, b.niveau, b.don, b.prix, b.donnees["teinte"]])
	for b: Blob in porteurs(j):
		d["miens"].append([b.eid, b.nom, b.niveau, b.don, prix_vente_blob(id, b.niveau), b.donnees["teinte"]])
	if j.local:
		_etal(d)
	else:
		_etal.rpc_id(j.pair, d)


@rpc("authority", "call_remote", "reliable")
func _etal(d: Dictionary) -> void:
	monde.interface.commerce.montrer(d)


@rpc("any_peer", "call_local", "reliable")
func vendre(id: String, o: String, n: int) -> void:
	var j := _joueur()
	if not _a_portee(j, id) or not DB.VALEURS.has(o):
		return
	n = clampi(n, 0, possede(j, o))
	if n <= 0:
		return
	var m: Dictionary = marches[id]
	var gain := total(o, stock(id, o), cible(id, o), besoin(id, o), n, false)
	if gain > m["caisse"]:
		# Le marchand prend ce qu'il peut payer
		while n > 0 and gain > m["caisse"]:
			n -= 1
			gain = total(o, stock(id, o), cible(id, o), besoin(id, o), n, false)
		if n <= 0:
			monde.actions.prevenir(j, "Le marchand n'a plus assez d'%s aujourd'hui. Reviens demain." % DB.MONNAIE)
			return
		monde.actions.prevenir(j, "Le marchand n'a pu en payer que %d." % n)
	var reste := Inventaire.retirer(j.fiche["inv"], o, n)
	for b: Blob in porteurs(j):
		if reste > 0:
			reste = Inventaire.retirer(b.contenu, o, reste)
			b.contenu_change()
	_bouger_stock(id, o, n)
	m["caisse"] -= gain
	_payer(j, gain)
	monde.actions.evenement(j, "vendre", "", gain)
	_conclure(j, id, "vente")


@rpc("any_peer", "call_local", "reliable")
func acheter(id: String, o: String, n: int) -> void:
	var j := _joueur()
	if not _a_portee(j, id) or not DB.VALEURS.has(o):
		return
	n = clampi(n, 0, stock(id, o))
	if n <= 0:
		return
	var cout := ceili(total(o, stock(id, o), cible(id, o), besoin(id, o), n, true) * remise(j, id))
	if cout > j.fiche["argent"]:
		monde.actions.prevenir(j, "Il te manque %d %s." % [cout - j.fiche["argent"], DB.MONNAIE])
		return
	_bouger_stock(id, o, -n)
	marches[id]["caisse"] += cout
	_payer(j, -cout)
	monde.actions.donner(j, o, n, false)
	_conclure(j, id, "achat")


@rpc("any_peer", "call_local", "reliable")
func acheter_blob(eid: int) -> void:
	var j := _joueur()
	var b = monde.entites.liste.get(eid)
	if not b is Blob or not b.a_vendre():
		return
	var id: String = b.maitre.substr(1)
	if not _a_portee(j, id):
		return
	if b.prix > j.fiche["argent"]:
		monde.actions.prevenir(j, "Il te manque %d %s." % [b.prix - j.fiche["argent"], DB.MONNAIE])
		return
	marches[id]["caisse"] += b.prix
	_payer(j, -b.prix)
	b.maitre = j.ident
	b.prix = 0
	b.donnees.erase("enclos")
	b.changer_ordre("suivre", j.global_position)
	b.crier("salut")
	monde.actions.evenement(j, "acheter_blob", "", 1)
	monde.actions.prevenir(j, "%s te suit. Bon courage pour lui expliquer." % b.nom)
	_conclure(j, id, "achat")


@rpc("any_peer", "call_local", "reliable")
func vendre_blob(eid: int, id: String) -> void:
	var j := _joueur()
	var b = monde.entites.liste.get(eid)
	if not _a_portee(j, id) or not b in porteurs(j) or marches[id]["enclos"] == Vector3.INF:
		return
	var gain := prix_vente_blob(id, b.niveau)
	if gain > marches[id]["caisse"]:
		monde.actions.prevenir(j, "Le marchand n'a plus assez d'%s aujourd'hui. Reviens demain." % DB.MONNAIE)
		return
	# Il rend d'abord ce qu'il portait
	for i in b.contenu.size():
		if b.contenu[i] != null:
			monde.actions.donner(j, b.contenu[i]["id"], b.contenu[i]["n"], false)
			b.contenu[i] = null
	b.contenu_change()
	marches[id]["caisse"] -= gain
	_payer(j, gain)
	_exposer(b, id)
	b.crier("triste")
	monde.actions.evenement(j, "vendre", "", gain)
	_conclure(j, id, "vente")


func _payer(j: Joueur, n: int) -> void:
	j.fiche["argent"] += n
	monde.actions.maj_main(j)
	monde.actions.salir(j)


func _conclure(j: Joueur, id: String, son: String) -> void:
	Sons.jouer(son, j.global_position)
	rafraichir(id)


# ============================================================ Sauvegarde

func exporter() -> Dictionary:
	var r := {}
	for id: String in marches:
		var m: Dictionary = marches[id].duplicate(true)
		m.erase("cibles")
		m.erase("enclos")
		r[id] = m
	return r


## À appeler avant creer_marche : le marché retrouve alors son étal d'avant.
func importer(d: Dictionary) -> void:
	marches = d.duplicate(true)
	if marches.has("ville"):          # nom d'avant les autres villes
		marches["hauteroche"] = marches["ville"]
		marches.erase("ville")
