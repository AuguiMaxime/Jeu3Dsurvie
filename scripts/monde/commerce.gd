class_name Commerce
extends Node
## Marchés : l'hôte tient les étals, la caisse des marchands et les prix.
## Un prix monte quand l'étal se vide et baisse quand il déborde.
## Dans une ville, chaque marchand a son métier et sa bourse (voir Boutiques), mais ils partagent les réserves de la ville.

const MARGE_ACHAT := 1.15        # ce que paie le joueur
const MARGE_VENTE := 0.60        # ce que reçoit le joueur
const PRIME := 1.15              # un marchand paie mieux ce qui est de son métier
const PORTEE := 9.0
const PORTEE_PORTEURS := 15.0
const BLOBS_EN_VENTE := 3
const CAISSE := 1500
const BOURSE := [600, 1000]      # celle d'un marchand : dans un village, dans une grande ville

# Ce que le village garde en temps normal sur son étal
const ETAL_VILLAGE := {
	"bois": 60, "pierre": 60, "fibre": 40, "minerai_fer": 20, "lingot_fer": 10, "planche": 40, "corde": 12, "tissu": 8, "cuir": 8, "ferraille": 16,
	"baies": 20, "champignon": 10, "fleur": 8, "viande_crue": 10, "viande_cuite": 10, "soupe": 4, "gourde_vide": 3, "eau_propre": 5, "bandage": 6, "antidote": 3,
	"hache_pierre": 2, "pioche_pierre": 2, "hache_fer": 1, "pioche_fer": 1, "torche": 4, "collier": 2,
	"lance": 2, "massue": 1, "machette": 1, "arc": 2, "fleche": 40, "cartouche": 16,
	"couteau": 2, "batte": 1, "pelle": 1, "fronde": 1, "arbalete_poing": 1, "carreau": 20, "pistolet": 1, "balle_pistolet": 36, "poudre": 8, "tomahawk": 3, "couteau_lancer": 6, "molotov": 3, "manteau": 1, "armure": 1, "bonnet": 1, "casque_cuir": 1, "gants_cuir": 1, "bottes_cuir": 1,
	"essence": 6, "trousse_outils": 2, "pieces_moteur": 2,
	"graines_legumes": 5, "graines_ble": 5, "graines_mais": 4, "graines_citrouille": 3,
}

var monde: Monde
var marches := {}        # id -> {nom, stock, cibles, besoins, caisse, bourses, jour, nouvelle, betes}
var reserves := {}       # id -> objet avec stock(o), deposer(o, n), prelever(o, n) : une ville branche ici ses coffres
var _clients := {}       # pair -> [id du marché ouvert, métier du marchand, son nom]


## Ouvre un marché. boutique : repère de la boutique de blobs, ou null. arrivages : ce que les marchands d'une ville reçoivent en plus de ses réserves.
func creer_marche(id: String, nom: String, cibles: Dictionary, boutique: Variant = null, reserve: Object = null, arrivages := {}) -> void:
	if reserve:
		reserves[id] = reserve
	if not marches.has(id):
		marches[id] = {"nom": nom, "stock": cibles.duplicate(), "besoins": {}, "caisse": CAISSE, "jour": monde.ciel.jour, "nouvelle": ""}
	var m: Dictionary = marches[id]
	m["cibles"] = cibles
	m["arrivages"] = arrivages if reserve else cibles
	for o: String in m["arrivages"]:         # marchandises nouvelles dans une partie déjà commencée
		if not m["stock"].has(o):
			m["stock"][o] = m["arrivages"][o]
	m.merge({"bourses": {}, "betes": []})
	m["cages"] = []
	if boutique != null:
		m["cages"] = Boutiques.cages().map(func(c): return (boutique as Transform3D) * c)
		m["face"] = (boutique as Transform3D).basis.get_euler().y
	_ranger_cages(id)
	_remplir_enclos(id)
	if m["betes"].is_empty():
		_renouveler_betes(id)


# ============================================================ Prix (mêmes calculs chez l'hôte et chez le joueur)

static func prix_unitaire(o: String, stock: int, cible: int, besoin: float) -> float:
	return DB.VALEURS.get(o, 5) * besoin * clampf(pow(2.0, 1.0 - float(stock) / maxi(cible, 1)), 0.4, 2.0)


## Total pour n objets. Chaque unité change le prix de la suivante.
static func total(o: String, stock: int, cible: int, besoin: float, n: int, achat: bool, prime := 1.0) -> int:
	var t := 0.0
	for k in n:
		# Le même objet vaut pareil qu'il quitte l'étal ou qu'il y arrive : pas d'aller-retour gagnant
		t += prix_unitaire(o, stock - k if achat else stock + k + 1, cible, besoin)
	return ceili(t * MARGE_ACHAT) if achat else floori(t * MARGE_VENTE * prime)


static func prime(genre: String, o: String) -> float:
	return PRIME if genre != "" and Boutiques.vend(genre, o) else 1.0


static func valeur_blob(niveau: int) -> float:
	return DB.VALEUR_BLOB + DB.VALEUR_NIVEAU * (niveau - 1)


func cible(id: String, o: String) -> int:
	return marches[id]["cibles"].get(o, clampi(120 / int(DB.VALEURS.get(o, 5)), 1, 12))


func besoin(id: String, o: String) -> float:
	return marches[id]["besoins"].get(o, {}).get("facteur", 1.0)


func stock(id: String, o: String) -> int:
	var boutique: int = marches[id]["stock"].get(o, 0) if marches[id]["arrivages"].has(o) or not reserves.has(id) else 0
	return boutique + (reserves[id].stock(o) if reserves.has(id) else 0)


## Ce qu'un marchand peut encore dépenser. Sans métier (Basile, au refuge), c'est la caisse du marché.
func caisse(id: String, genre: String) -> int:
	return marches[id]["caisse"] if genre == "" else marches[id]["bourses"].get(genre, _bourse_pleine(id))


func _bourse_pleine(id: String) -> int:
	return BOURSE[int(reserves.has(id) and reserves[id].plan.modele == "ville")]


func _encaisser(id: String, genre: String, n: int) -> void:
	if genre == "":
		marches[id]["caisse"] += n
	else:
		marches[id]["bourses"][genre] = caisse(id, genre) + n


## Un allié de la ville paie 10 % de moins.
func remise(j: Joueur, id: String) -> float:
	if not monde.villes.has(id):
		return 1.0
	return 0.9 if monde.factions.statut(j.ident, monde.villes[id].societe.faction) == "allié" or monde.villes[id].societe.proprietaire == j.ident else 1.0


func _bouger_stock(id: String, o: String, n: int) -> void:
	if reserves.has(id):
		var m: Dictionary = marches[id]
		if n > 0:
			# Les vivres nourrissent la ville ; le reste va au fond de la boutique
			if m["arrivages"].has(o) and not Societe.RATIONS.has(o):
				m["stock"][o] = m["stock"].get(o, 0) + n
			else:
				reserves[id].deposer(o, n)
		else:
			var ici := mini(-n, m["stock"].get(o, 0) if m["arrivages"].has(o) else 0)
			if ici > 0:
				m["stock"][o] -= ici
			if -n > ici:
				reserves[id].prelever(o, -n - ici)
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
	for g: String in m["bourses"]:
		m["bourses"][g] += int(maxi(_bourse_pleine(id) - m["bourses"][g], 0) * 0.6)
	for o: String in m["arrivages"] if reserves.has(id) else DB.VALEURS:
		var ici: int = m["stock"].get(o, 0)
		var ecart: int = m["arrivages"].get(o, 0) - ici
		if ecart != 0:
			m["stock"][o] = ici + int(signf(ecart)) * mini(absi(ecart), maxi(ceili(absi(ecart) * randf_range(0.25, 0.5)), 1))
	m["nouvelle"] = ""
	for o: String in m["besoins"].keys():
		if m["besoins"][o]["fin"] <= m["jour"]:
			m["besoins"].erase(o)
	if m["besoins"].is_empty() and randf() < 0.45:
		var o: String = ["bois", "pierre", "planche", "viande_cuite", "baies", "cuir", "tissu", "eau_propre", "bandage", "lingot_fer", "fleur"].pick_random()
		var pourquoi: String = ["Les réparations blobent", "Une caravane n'est jamais arrivée", "La nuit a été rude", "On prépare l'hiver"].pick_random()
		m["besoins"][o] = {"facteur": 1.8, "fin": m["jour"] + 2, "texte": "%s : %s payé presque le double pendant deux jours." % [pourquoi, DB.nom_objet(o).to_lower()]}
	_remplir_enclos(id)
	_renouveler_betes(id)
	rafraichir(id)


func nouvelle(id: String) -> String:
	for b in marches[id]["besoins"].values():
		return b["texte"]
	return "Rien ne manque ici en ce moment."


func blobs_a_vendre(id: String) -> Array:
	return monde.entites.blobs_de("#" + id)


func _remplir_enclos(id: String) -> void:
	if marches[id]["cages"].is_empty():
		return
	var la := blobs_a_vendre(id)
	# Plus de blobs que de cages : quelques-uns partent chez d'autres acheteurs
	while la.size() > marches[id]["cages"].size():
		monde.entites.retirer(la.pop_front().eid)
	for k in BLOBS_EN_VENTE - la.size():
		var d := Blob.neuf()
		# Il y a toujours un débutant, à la portée d'une petite bourse
		d["niveau"] = [1, 1, 1, 2, 2, 3].pick_random() if blobs_a_vendre(id).any(func(b): return b.niveau == 1) else 1
		_exposer(monde.entites.creer("blob", d, marches[id]["cages"][0]) as Blob, id)


## Range les blobs déjà là, chacun dans une cage : ceux d'une partie d'avant étaient dans un enclos.
func _ranger_cages(id: String) -> void:
	for b: Blob in blobs_a_vendre(id):
		b.donnees.erase("cage")
	var cages: Array = marches[id]["cages"]
	for b: Blob in blobs_a_vendre(id).slice(0, cages.size()):
		_exposer(b, id)


func _exposer(b: Blob, id: String) -> void:
	b.maitre = "#" + id
	b.prix = roundi(valeur_blob(b.niveau) * MARGE_ACHAT)
	var cages: Array = marches[id]["cages"]
	var prises := blobs_a_vendre(id).filter(func(x): return x != b).map(func(x): return x.donnees.get("cage", -1))
	var k := 0
	while k < cages.size() - 1 and k in prises:
		k += 1
	b.donnees["cage"] = k
	b.changer_ordre("rester", cages[k])
	b.placer(cages[k], marches[id]["face"])


# --- Animaux à vendre ---

func betes_a_vendre(id: String) -> Array:
	return monde.entites.de_genre("animal").filter(func(a): return a.maitre == "#" + id)


static func prix_bete(a: Animal) -> int:
	return roundi(Boutiques.valeur_bete(a.type, a.niveau, a.adulte()) * MARGE_ACHAT)


## Les animaux de l'enclos n'existent que quand un joueur est en ville ; le reste du temps, ce sont des fiches.
func montrer_betes(id: String, repere: Transform3D, visibles: bool) -> void:
	var m: Dictionary = marches[id]
	var la := betes_a_vendre(id)
	if not visibles:
		for a: Animal in la:
			monde.entites.retirer(a.eid)
		return
	for k in m["betes"].size():
		var f: Dictionary = m["betes"][k]
		if not la.any(func(a): return a.donnees.get("fiche", -1) == f["n"]):
			var p := repere * (Boutiques.STALLES[f["stalle"]] as Vector3)
			monde.entites.creer("animal", f.merged({"maitre": "#" + id, "ordre": "rester", "attitude": "passif", "poste": p, "fiche": f["n"]}), p, repere.basis.get_euler().y)


func _renouveler_betes(id: String) -> void:
	var m: Dictionary = marches[id]
	if not reserves.has(id) or not reserves[id].plan.vend_des_betes():
		return
	if m["betes"].size() >= Boutiques.STALLES.size() and randf() < 0.3:        # un autre client est passé
		_retirer_bete(id, m["betes"][0]["n"])
	while m["betes"].size() < Boutiques.STALLES.size():
		_ajouter_bete(id, Boutiques.bete_neuve(reserves[id].plan.faction))


func _ajouter_bete(id: String, f: Dictionary) -> void:
	var betes: Array = marches[id]["betes"]
	var k := 0
	while betes.any(func(x): return x["stalle"] == k):
		k += 1
	marches[id]["suivante"] = marches[id].get("suivante", 0) + 1
	f["stalle"] = k
	f["n"] = marches[id]["suivante"]
	betes.append(f)


func _retirer_bete(id: String, n: int) -> void:
	marches[id]["betes"] = marches[id]["betes"].filter(func(x): return x["n"] != n)
	for a: Animal in betes_a_vendre(id):
		if a.donnees.get("fiche", -1) == n:
			monde.entites.retirer(a.eid)


# ============================================================ Côté joueur : ouvrir, acheter, vendre

func _joueur() -> Joueur:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	return j if j and not j.mort else null


## Le joueur est-il encore devant ce marché ? genre : le métier du marchand, vide pour n'importe lequel.
func _a_portee(j: Joueur, id: String, genre := "") -> bool:
	if j == null or not marches.has(id):
		return false
	for e in monde.entites.de_genre("pnj"):
		if e.donnees.get("marche", "") == id and (genre == "" or e.donnees.get("genre", "") == genre) and e.global_position.distance_to(j.global_position) < PORTEE:
			return true
	if reserves.has(id):
		return reserves[id].marche_ouvert(j, genre)
	return genre == "" and blobs_a_vendre(id).any(func(b): return b.global_position.distance_to(j.global_position) < PORTEE)


## rayon : l'onglet à montrer ; genre et qui : le métier et le nom du marchand, vides pour un étal où l'on trouve de tout.
func ouvrir(j: Joueur, id: String, rayon: String, genre := "", qui := "") -> void:
	if _a_portee(j, id, genre):
		_clients[j.pair] = [id, genre, qui]
		_envoyer(j, id, rayon if rayon != "" else Boutiques.GENRES[genre]["nom"])
	elif reserves.has(id):
		monde.actions.prevenir(j, reserves[id].pourquoi_ferme(j, genre))


## Le métier du marchand avec qui ce joueur traite ici.
func _genre(j: Joueur, id: String) -> String:
	var c: Array = _clients.get(j.pair, ["", "", ""])
	return c[1] if c[0] == id else ""


@rpc("any_peer", "call_local", "reliable")
func fermer() -> void:
	_clients.erase(Reseau.expediteur())


func rafraichir(id: String) -> void:
	for pair: int in _clients.keys():
		var j := monde.entites.joueur_de(pair)
		if j == null:
			_clients.erase(pair)
		elif _clients[pair][0] == id:
			_envoyer(j, id, "")


## Les blobs du joueur qui le suivent : leurs baluchons comptent comme son sac.
func porteurs(j: Joueur) -> Array:
	return monde.entites.blobs_de(j.ident).filter(func(b): return b.ordre == "suivre" and b.global_position.distance_to(j.global_position) < PORTEE_PORTEURS)


## Un objet usé se vend moins cher : prix au prorata de l'état des n premiers partis.
static func use(prix: int, etats: Array, n: int) -> int:
	if etats.is_empty() or n <= 0:
		return prix
	var pris := etats.slice(0, n)
	return floori(prix * pris.reduce(func(a, b): return a + b, 0.0) / pris.size())


## États de ce qu'il a à vendre, dans l'ordre où ça part : son sac, puis ses blobs.
func _etats(j: Joueur, o: String) -> Array:
	var r := Inventaire.etats(j.fiche["inv"], o)
	for b: Blob in porteurs(j):
		r += Inventaire.etats(b.contenu, o)
	return r


func possede(j: Joueur, o: String) -> int:
	var n := Inventaire.compter(j.fiche["inv"], o)
	for b: Blob in porteurs(j):
		n += Inventaire.compter(b.contenu, o)
	return n


func _envoyer(j: Joueur, id: String, rayon: String) -> void:
	var m: Dictionary = marches[id]
	var genre := _genre(j, id)
	var d := {"id": id, "nom": m["nom"], "rayon": rayon, "genre": genre, "qui": _clients.get(j.pair, ["", "", ""])[2], "caisse": caisse(id, genre), "betes": [], "mes_betes": [], "nuit": monde.auberges.prix(j, id), "nouvelle": nouvelle(id), "argent": j.fiche["argent"], "remise": remise(j, id), "objets": {}, "a_vendre": [], "miens": []}
	for o: String in DB.VALEURS:
		var s := stock(id, o)
		var n := possede(j, o)
		if s > 0 or n > 0:
			d["objets"][o] = [n, s, cible(id, o), besoin(id, o), _etats(j, o)]
	for b: Blob in blobs_a_vendre(id):
		d["a_vendre"].append([b.eid, b.nom, b.niveau, b.don, b.prix, b.donnees["teinte"]])
	for b: Blob in porteurs(j):
		d["miens"].append([b.eid, b.nom, b.niveau, b.don, prix_vente_blob(id, b.niveau), b.donnees["teinte"]])
	if genre == "animaux":
		for a: Animal in betes_a_vendre(id):
			d["betes"].append([a.eid, a.nom, a.niveau, a.type, prix_bete(a), a.sexe])
		for a: Animal in _mes_betes(j):
			d["mes_betes"].append([a.eid, a.nom, a.niveau, a.type, roundi(prix_bete(a) * 0.5), a.sexe])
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
	var genre := _genre(j, id)
	var bourse := caisse(id, genre)
	var etats := _etats(j, o)
	var gain := use(total(o, stock(id, o), cible(id, o), besoin(id, o), n, false, prime(genre, o)), etats, n)
	if gain > bourse:
		# Le marchand prend ce qu'il peut payer
		while n > 0 and gain > bourse:
			n -= 1
			gain = use(total(o, stock(id, o), cible(id, o), besoin(id, o), n, false, prime(genre, o)), etats, n)
		if n <= 0:
			monde.actions.prevenir(j, "Ce marchand n'a plus assez d'%s aujourd'hui. Va voir les autres, ou reviens demain." % DB.MONNAIE)
			return
		monde.actions.prevenir(j, "Le marchand n'a pu en payer que %d." % n)
	var reste := Inventaire.retirer(j.fiche["inv"], o, n)
	for b: Blob in porteurs(j):
		if reste > 0:
			reste = Inventaire.retirer(b.contenu, o, reste)
			b.contenu_change()
	_bouger_stock(id, o, n)
	_encaisser(id, genre, -gain)
	_payer(j, gain)
	monde.nations.commercer(id, gain)
	monde.actions.evenement(j, "vendre", "", gain)
	_conclure(j, id, "vente")


@rpc("any_peer", "call_local", "reliable")
func acheter(id: String, o: String, n: int) -> void:
	var j := _joueur()
	if not _a_portee(j, id) or not DB.VALEURS.has(o):
		return
	var genre := _genre(j, id)
	n = clampi(n, 0, stock(id, o))
	if n <= 0 or (genre != "" and not Boutiques.vend(genre, o)):
		return
	var cout := ceili(total(o, stock(id, o), cible(id, o), besoin(id, o), n, true) * remise(j, id))
	if cout > j.fiche["argent"]:
		monde.actions.prevenir(j, "Il te manque %d %s." % [cout - j.fiche["argent"], DB.MONNAIE])
		return
	_bouger_stock(id, o, -n)
	_encaisser(id, genre, cout)
	_payer(j, -cout)
	monde.nations.commercer(id, cout)
	monde.actions.donner(j, o, n, false)
	_conclure(j, id, "achat")


@rpc("any_peer", "call_local", "reliable")
func acheter_blob(eid: int) -> void:
	var j := _joueur()
	var b = monde.entites.liste.get(eid)
	if not b is Blob or not b.a_vendre():
		return
	var id: String = b.maitre.substr(1)
	if not _a_portee(j, id, "blobs" if reserves.has(id) else ""):
		return
	if b.prix > j.fiche["argent"]:
		monde.actions.prevenir(j, "Il te manque %d %s." % [b.prix - j.fiche["argent"], DB.MONNAIE])
		return
	_encaisser(id, _genre(j, id), b.prix)
	_payer(j, -b.prix)
	b.maitre = j.ident
	b.prix = 0
	b.donnees.erase("enclos")
	b.donnees.erase("cage")
	b.placer(b.global_position + Vector3.BACK.rotated(Vector3.UP, marches[id]["face"]) * 1.5, marches[id]["face"])        # on lui ouvre sa cage
	b.changer_ordre("suivre", j.global_position)
	b.crier("salut")
	monde.actions.evenement(j, "acheter_blob", "", 1)
	monde.actions.prevenir(j, "%s te suit. Bon courage pour lui expliquer." % b.nom)
	_conclure(j, id, "achat")


@rpc("any_peer", "call_local", "reliable")
func vendre_blob(eid: int, id: String) -> void:
	var j := _joueur()
	var b = monde.entites.liste.get(eid)
	if not _a_portee(j, id, "blobs" if reserves.has(id) else "") or not b in porteurs(j) or marches[id]["cages"].is_empty():
		return
	var genre := _genre(j, id)
	var gain := prix_vente_blob(id, b.niveau)
	if gain > caisse(id, genre):
		monde.actions.prevenir(j, "Le marchand n'a plus assez d'%s aujourd'hui. Reviens demain." % DB.MONNAIE)
		return
	# Il rend d'abord ce qu'il portait
	for i in b.contenu.size():
		if b.contenu[i] != null:
			if b.contenu[i].has("u"):          # donner() rendrait un objet neuf
				Inventaire.transferer(b.contenu, i, j.fiche["inv"])
				if b.contenu[i] != null:
					monde.actions._au_sol(j, [b.contenu[i]])
			else:
				monde.actions.donner(j, b.contenu[i]["id"], b.contenu[i]["n"], false)
			b.contenu[i] = null
	b.contenu_change()
	_encaisser(id, genre, -gain)
	_payer(j, gain)
	var la := blobs_a_vendre(id)
	if la.size() >= marches[id]["cages"].size():         # plus de cage libre : le plus ancien part avec un autre client
		monde.entites.retirer(la[0].eid)
	_exposer(b, id)
	b.crier("triste")
	monde.actions.evenement(j, "vendre", "", gain)
	_conclure(j, id, "vente")


func _mes_betes(j: Joueur) -> Array:
	return monde.entites.de_genre("animal").filter(func(a): return a.maitre == j.ident and a.soin == "" and not a.mort and a.porteur == 0 and a.global_position.distance_to(j.global_position) < PORTEE_PORTEURS)


@rpc("any_peer", "call_local", "reliable")
func acheter_bete(eid: int) -> void:
	var j := _joueur()
	var a = monde.entites.liste.get(eid)
	if not a is Animal or not a.a_vendre():
		return
	var id: String = a.maitre.substr(1)
	if not _a_portee(j, id, "animaux"):
		return
	var prix := prix_bete(a)
	if prix > j.fiche["argent"]:
		monde.actions.prevenir(j, "Il te manque %d %s." % [prix - j.fiche["argent"], DB.MONNAIE])
		return
	_encaisser(id, "animaux", prix)
	_payer(j, -prix)
	marches[id]["betes"] = marches[id]["betes"].filter(func(x): return x["n"] != a.donnees["fiche"])
	for cle: String in ["fiche", "n", "stalle"]:
		a.donnees.erase(cle)
	a.maitre = j.ident
	a.attitude = "defendre"
	a.placer(a.global_position + Vector3.BACK * 4.2, 0.0)        # le portail s'ouvre devant lui
	if monde.entites.compagnon(j.ident):
		monde.elevage.envoyer_a_la_base(a)
		monde.actions.prevenir(j, "%s est à toi. %s" % [a.nom, "Il part pour ta base." if monde.elevage.a_une_base(a) else "Il t'attend ici jusqu'à ce que tu aies une base."])
	else:
		monde.elevage.prendre_avec(a)
		monde.actions.prevenir(j, "%s est à toi, et te suit." % a.nom)
	monde.entites.synchro_animal(a)
	_conclure(j, id, "achat")


@rpc("any_peer", "call_local", "reliable")
func vendre_bete(eid: int, id: String) -> void:
	var j := _joueur()
	var a = monde.entites.liste.get(eid)
	if not _a_portee(j, id, "animaux") or not a in _mes_betes(j):
		return
	var gain := roundi(prix_bete(a) * 0.5)
	if gain > caisse(id, "animaux"):
		monde.actions.prevenir(j, "Le marchand n'a plus assez d'%s aujourd'hui. Reviens demain." % DB.MONNAIE)
		return
	_encaisser(id, "animaux", -gain)
	_payer(j, gain)
	if marches[id]["betes"].size() >= Boutiques.STALLES.size():
		_retirer_bete(id, marches[id]["betes"][0]["n"])
	_ajouter_bete(id, {"type": a.type, "nom": a.nom, "niveau": a.niveau, "sexe": a.sexe, "race": a.race, "naissance": a.naissance})
	monde.entites.retirer(a.eid)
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
		for cle: String in ["cages", "face", "arrivages"]:
			m.erase(cle)
		r[id] = m
	return r


## À appeler avant creer_marche : le marché retrouve alors son étal d'avant.
func importer(d: Dictionary) -> void:
	marches = d.duplicate(true)
	if marches.has("ville"):          # nom d'avant les autres villes
		marches["hauteroche"] = marches["ville"]
		marches.erase("ville")
