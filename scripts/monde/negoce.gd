class_name Negoce
extends Node
## Des gens d'autres villes viennent acheter ce que produisent les villes des joueurs. L'hôte décide.
## Un joueur est là : on les voit arriver, marchander et repartir. Personne : la vente se fait par le calcul.
## Ce que la ville garde pour elle est dans Societe.a_vendre.

const OUVERTURE := [8.0, 17.0]
const BOURSE := [110, 300]       # éclats qu'apporte un visiteur
const ALLIE := 1.5               # un allié achète pour plus cher
const VOISINS := 3               # origines tirées parmi les villes les plus proches

var monde: Monde


## « de Blanchecombe », « du Gué-aux-Loups », « d'Ocreval ».
static func de(nom: String) -> String:
	if nom.begins_with("Le "):
		return "du " + nom.substr(3)
	if nom.begins_with("Les "):
		return "des " + nom.substr(4)
	return ("d'" if nom.left(1).to_lower() in "aeiouyéèêâîôh" else "de ") + nom


## « à Blanchecombe », « au Gué-aux-Loups ».
static func vers(nom: String) -> String:
	if nom.begins_with("Le "):
		return "au " + nom.substr(3)
	if nom.begins_with("Les "):
		return "aux " + nom.substr(4)
	return "à " + nom


## Appelé toutes les deux secondes.
func battement() -> void:
	for v: Ville in monde.villes.values():
		if v.societe == null or v.societe.proprietaire == "":
			continue
		var s := v.societe
		if s.ventes.get("jour", -1) != monde.ciel.jour:
			_nouveau_jour(v)
		var heures: Array = s.ventes["heures"]
		while not heures.is_empty() and monde.ciel.heure >= heures[0]:
			heures.pop_front()
			# Après une nuit de sommeil, seul le dernier est encore visible
			visite(v, heures.is_empty() or monde.ciel.heure < heures[0])


func _nouveau_jour(v: Ville) -> void:
	var s := v.societe
	var avant := s.ventes
	if avant.get("argent", 0) > 0:
		s.noter(avant["jour"], "Des visiteurs ont acheté pour %d %s." % [avant["argent"], DB.MONNAIE])
	var heures := []
	if s.gens.size() >= 3:           # une ville qui a des marchands attire plus de monde
		for k in mini(randi_range(1, 2) + int(s.effectif("marchand") / 2.0), 4):
			heures.append(randf_range(OUVERTURE[0], OUVERTURE[1]))
	heures.sort()
	# On arrive en cours de journée : ceux du matin sont déjà passés
	if avant.is_empty():
		heures = heures.filter(func(h): return h > monde.ciel.heure)
	s.ventes = {"jour": monde.ciel.jour, "argent": 0, "objets": {}, "heures": heures, "hier": avant.get("argent", 0) if avant.get("jour", -9) == monde.ciel.jour - 1 else 0}


## D'où vient ce visiteur : {ville, faction}. Vide si toutes les autres villes sont fâchées ou en guerre avec le maître.
func origine(v: Ville) -> Dictionary:
	var f := monde.factions
	var moi := v.societe.proprietaire
	var l := []
	for x: Ville in monde.villes.values():
		if x != v and x.societe and x.societe.proprietaire != moi and x.societe.gens.size() > 3 and not f.hostile(moi, x.societe.faction):
			l.append(x)
	if not l.is_empty():
		l.sort_custom(func(a, b): return a.plan.centre.distance_squared_to(v.plan.centre) < b.plan.centre.distance_squared_to(v.plan.centre))
		var x: Ville = l[randi() % mini(VOISINS, l.size())]
		return {"ville": x.societe.nom, "faction": x.societe.faction}
	# Petite carte : les autres factions vivent au-delà de la mer
	if monde.villes.values().any(func(x): return x != v and x.societe and x.societe.proprietaire != moi):
		return {}
	var fs := Factions.FACTIONS.keys().filter(func(x): return not f.hostile(moi, x))
	return {} if fs.is_empty() else {"ville": "", "faction": fs.pick_random()}


func visite(v: Ville, visible := true) -> void:
	var o := origine(v)
	if o.is_empty() or not v.mairie._assaut.is_empty() or v.societe.a_vendre().is_empty():
		return
	if visible and v._eveillee:
		envoyer(v, o)
	else:
		acheter(v, o)


## Le visiteur apparaît sur la route, devant une porte.
func envoyer(v: Ville, o: Dictionary) -> Acheteur:
	var g: Dictionary = v.plan.portes.pick_random()
	var dehors: Vector2 = g["pos"] + Vector2(sin(g["rot"]), cos(g["rot"])) * 26.0
	var p := v.plan.monde(dehors)
	p.y = monde.gen.hauteur(p.x, p.z) + 0.2
	var fiche := Societe.fiche_neuve()
	var place := v.plan.monde(Vector2(randf_range(-3.0, 3.0), 9.0), 0.05)
	var rot := randf() * TAU
	if not v.etals.is_empty():
		var t: Transform3D = v.etals.pick_random()
		place = t * Vector3(randf_range(-0.7, 0.7), 0, 2.0)
		rot = t.basis.get_euler().y + PI
	return monde.entites.creer("acheteur", {"fiche": fiche, "cite": v.plan.id, "origine": o, "place": place, "place_rot": rot, "sortie": p}, p, 0.0) as Acheteur


## La vente. Renvoie {argent, objets}.
func acheter(v: Ville, o: Dictionary) -> Dictionary:
	var s := v.societe
	if s.ventes.is_empty():
		_nouveau_jour(v)
	var etal := s.a_vendre()
	var allie := monde.factions.statut(s.proprietaire, o["faction"]) == "allié"
	var bourse := randi_range(BOURSE[0], BOURSE[1]) * (ALLIE if allie else 1.0)
	var r := {"argent": 0, "objets": {}}
	var choix := etal.keys()
	choix.shuffle()
	for k in mini(randi_range(1, 3), choix.size()):
		var objet: String = choix[k]
		var prix: float = DB.VALEURS[objet] * randf_range(0.9, 1.3)
		var n := mini(etal[objet], int(bourse / prix))
		if n <= 0:
			continue
		n = s.prelever(objet, n)
		var gain := roundi(n * prix)
		bourse -= gain
		r["argent"] += gain
		r["objets"][objet] = n
		s.ventes["objets"][objet] = s.ventes["objets"].get(objet, 0) + n
	s.tresor += r["argent"]
	s.ventes["argent"] = s.ventes.get("argent", 0) + r["argent"]
	return r


## Un visiteur est tué : sa faction s'en souvient.
func mort(a: Acheteur, source: Entite) -> void:
	monde.entites._mourir.rpc(a.eid)
	monde.entites._butin(a, {"tissu": [0, 2], "viande_cuite": [0, 1], "corde": [0, 1]})
	var j := monde.entites._tueur(source)
	if j:
		monde.factions.crime(j, a.donnees["origine"]["faction"], "meurtre")
	monde.entites._enlever_plus_tard(a.eid, 40.0)


func parler(j: Joueur, a: Acheteur) -> void:
	if a.mort:
		return
	a.ecouter(j)
	var o: Dictionary = a.donnees["origine"]
	var chez: String = o["ville"] if o["ville"] != "" else Factions._apres_envers(o["faction"])
	var t := ["Je viens de loin : %s. On m'a dit qu'ici, on trouvait de quoi remplir un chariot." % chez]
	if a.achats.is_empty():
		t.append(["Je regarde encore. Les bonnes affaires, ça se mérite.", "Chez nous, il manque toujours quelque chose."].pick_random())
	else:
		t.append("J'ai ce qu'il me faut. %s dans le coffre de la ville : tout le monde y gagne." % ("%d %s" % [a.achats["argent"], DB.MONNAIE]))
	monde.actions.montrer_dialogue(j, a.nom, t)
