class_name Presences
extends Node
## Les créatures posées à la main dans l'éditeur : zombies, humains et animaux.
## Elles prennent vie près des joueurs et s'effacent au loin. Les morts et les capturés sont remplacés plus tard,
## quand personne ne regarde. L'hôte décide ; les invités ne voient que les créatures elles-mêmes.

const PRES := 190.0
const LOIN := 250.0
const PRES_EN_HAUTEUR := 130.0   # dans un bâtiment : il faut que ses planchers existent déjà
const RETOUR := {"zombie": 2, "humain": 3, "animal": 2}     # jours de jeu avant le retour des manquants
const RESCAPES := {"faim": "Rescapé affamé", "blessure": "Rescapé blessé", "infection": "Rescapé infecté", "lien": "Prisonnier ligoté"}

var monde: Monde
var etats := {}                  # clé -> {vivants, jour}
var _la := {}                    # clé -> numéros des créatures en place


## Tout ce que l'éditeur sait poser, par onglet : nom affiché -> « genre/type ». Suit les tables du jeu.
static func catalogue(onglet: String) -> Dictionary:
	var r := {}
	match onglet:
		"Zombies":
			r["Au hasard, selon l'endroit"] = "zombie/hasard"
			for t: String in DB.ZOMBIES:
				if DB.ZOMBIES[t].has("blob"):
					continue
				r[DB.ZOMBIES[t]["nom"] + (" (monstre)" if DB.ZOMBIES[t].has("boss") else "")] = "zombie/" + t
		"Blobs":
			for t: String in DB.ZOMBIES:
				if DB.ZOMBIES[t].has("blob"):
					r[DB.ZOMBIES[t]["nom"] + (" (monstre)" if DB.ZOMBIES[t].has("boss") else "")] = "zombie/" + t
		"Humains":
			r["Pillard (attaque à vue)"] = "humain/pillard"
			r["Chef pillard"] = "humain/chef"
			for f: String in Factions.FACTIONS:
				r["%s (%s)" % [Factions.FACTIONS[f]["soldat"], Factions.FACTIONS[f]["nom"]]] = "humain/" + f
			for b: String in RESCAPES:
				r[RESCAPES[b]] = "humain/" + b
		"Camps":
			r["Garde du camp"] = "bagne/garde"
			r["Chef du camp"] = "bagne/chef"
			r["Esclave"] = "bagne/esclave"
		"Animaux":
			for t: String in DB.ANIMAUX:
				r[DB.ANIMAUX[t]["nom"]] = "animal/" + t
	return r


static func cle(d: Dictionary) -> String:
	return Retouches.cle_objet(d["type"], d["pos"])


## Appelé toutes les deux secondes.
func battement() -> void:
	for d in monde.gen.presences:
		if d["type"].begins_with("bagne/"):        # les camps s'en occupent (voir Bagnes.gens)
			continue
		var c := cle(d)
		var e: Dictionary = etats.get_or_add(c, {"vivants": d["nombre"], "jour": monde.ciel.jour})
		var p: Vector3 = d["pos"]
		if _la.has(c):
			_compter(c, e)
			if not monde.joueur_proche(p, LOIN):
				_effacer(c)
		elif e["vivants"] > 0 and monde.joueur_proche(p, PRES_EN_HAUTEUR if _en_hauteur(p) else PRES):
			_la[c] = _peupler(d, c, e["vivants"])
		if e["vivants"] < d["nombre"] and monde.ciel.jour >= e["jour"] + RETOUR.get(d["type"].get_slice("/", 0), 2) and not monde.joueur_proche(p, 120.0):
			_effacer(c)
			e["vivants"] = d["nombre"]


## Un mort, un capturé ou un recruté ne compte plus.
func _compter(c: String, e: Dictionary) -> void:
	for id: int in _la[c].duplicate():
		if not _encore_la(monde.entites.liste.get(id)):
			_la[c].erase(id)
			e["vivants"] = maxi(e["vivants"] - 1, 0)
			e["jour"] = monde.ciel.jour


func _encore_la(x: Variant) -> bool:
	return x is Entite and not x.mort and not (x is Survivant and x.maitre != "") and not (x is Animal and not x.sauvage())


func _effacer(c: String) -> void:
	for id: int in _la.get(c, []):
		if _encore_la(monde.entites.liste.get(id)):
			monde.entites.retirer(id)
	_la.erase(c)


func _en_hauteur(p: Vector3) -> bool:
	return p.y - monde.gen.hauteur(p.x, p.z) > 0.2


func _peupler(d: Dictionary, c: String, n: int) -> Array:
	var r := []
	# Un rescapé déjà rechargé avec la sauvegarde est le même : on ne le double pas
	for s in monde.entites.de_genre("survivant"):
		if s.donnees.get("lieu", "") == c and _encore_la(s):
			r.append(s.eid)
	var haut := _en_hauteur(d["pos"])
	if haut:
		monde.paysage.preparer(d["pos"], 16.0)
	for i in range(r.size(), n):
		var p: Vector3 = d["pos"]
		if i > 0:
			p += ecart(i, haut)
			if not haut:
				p.y = monde.gen.hauteur(p.x, p.z)
		var e := creer(d["type"], p + Vector3.UP * 0.2, d["rot"] if i == 0 else randf() * TAU, c)
		if e:
			r.append(e.eid)
	return r


func creer(type: String, p: Vector3, rot: float, c: String) -> Entite:
	var f := fiche(monde, type, p, c)
	return monde.entites.creer(f[0], f[1], p, rot) if not f.is_empty() else null


## Les autres d'un groupe se tiennent autour du premier.
static func ecart(i: int, serre: bool) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * sqrt(i) * (0.8 if serre else 1.7)


static func nom_de(type: String) -> String:
	for o: String in ["Zombies", "Blobs", "Humains", "Animaux", "Camps"]:
		var k = catalogue(o).find_key(type)
		if k != null:
			return k
	return type


## [genre d'entité, données] d'une créature du catalogue, ou rien si le jeu ne la connaît plus. `c` : clé de l'endroit où elle est posée.
static func fiche(m: Monde, type: String, p: Vector3, c: String) -> Array:
	var t := type.get_slice("/", 1)
	match type.get_slice("/", 0):
		"zombie":
			if t == "hasard":
				t = m._type_zombie(p)
			if DB.ZOMBIES.has(t):
				return ["zombie", {"type": t, "camp": p, "lieu": c}]
		"bagne":
			var b := Bagnes.autour(m.gen, p, INF)
			if b.is_empty():
				return []
			var q := {"rang": 10, "chef": t == "chef", "jour": p, "nuit": p, "face": 0.0, "dort": false}
			return ["esclave", m.bagnes.donnees_esclave(b, q)] if t == "esclave" else ["geolier", m.bagnes.donnees_garde(b, q)]
		"animal":
			if DB.ANIMAUX.has(t):
				return ["animal", {"type": t, "zone": p}]
		"humain":
			if RESCAPES.has(t):
				return ["survivant", {"fiche": Societe.fiche_neuve(), "besoin": t, "lieu": c}]
			var corps := {"faction": t, "apparence": Apparence.hasard(), "taille": randf_range(1.70, 1.88)}
			if t in ["pillard", "chef"]:
				return ["bandit", corps.merged({"faction": "pillards", "chef": t == "chef", "poste": p}, true)]
			if Factions.FACTIONS.has(t):
				return ["soldat", corps.merged({"garde": p})]
	return []


## La sauvegarde ne retient que ceux où il manque quelqu'un.
func exporter() -> Dictionary:
	var r := {}
	for d in monde.gen.presences:
		var e: Dictionary = etats.get(cle(d), {})
		if not e.is_empty() and e["vivants"] < d["nombre"]:
			r[cle(d)] = e
	return r


func importer(d: Dictionary) -> void:
	etats = d.duplicate(true)
