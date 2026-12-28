class_name Nations
extends Node
## La vie du monde sans le joueur : richesse des villes, commerce entre voisines, guerres entre factions,
## villes qui s'éteignent puis renaissent. L'hôte décide ; loin des joueurs, tout se calcule.
## Les guerres et relations d'un joueur avec les factions sont dans Factions.

# Factions nées de villages qui se sont émancipés : aucun lieu ne bouge, ils changent seulement de drapeau
const EMANCIPES := {"libres_2": "loups", "libres_4": "loups", "givre_2": "veilleurs", "givre_4": "veilleurs", "sables_2": "rouges", "sables_4": "rouges", "vase_2": "brume", "vase_4": "brume"}

# Équipement des gardes et des soldats selon le PIB de leur ville : [PIB minimum, nom, ce que vaut un homme, armes]
const EQUIPEMENT := [
	[0, "à mains nues", 0.6, [""]],
	[110, "lances et machettes", 1.0, ["lance", "machette", "epee", "sabre"]],
	[600, "quelques pistolets", 1.35, ["lance", "pistolet", "machette", "sabre"]],
	[1000, "pistolets et fusils", 1.9, ["pistolet", "fusil", "revolver", "carabine"]],
	[1700, "mitraillettes", 2.6, ["mitraillette", "fusil_assaut", "mitraillette", "carabine"]],
]
const PAR_TETE := 10.0           # éclats qu'un habitant rapporte par jour
const PART_JOUEUR := 0.5         # ce qu'une ville garde de ce qu'elle échange avec un joueur
const PART_VOISINS := 0.35
const OUBLI := 0.85              # part des échanges qui compte encore le lendemain
const VOISINE := 2600.0          # mètres : au-delà, pas de caravane
const SURPLUS := {"legumes": 90, "pain": 30, "bois": 70, "pierre": 50, "ferraille": 30, "planche": 25}      # ce qu'une ville garde avant de vendre

const GUERRES_MAX := 2
const PAIX_DEBUT := 2            # jours de calme au début d'une partie
const RUPTURE := -45             # entente en dessous de laquelle une guerre peut éclater
const ENTRE_BATAILLES := [30.0, 50.0]      # heures de jeu
const GUERRE_MAX := 6            # jours : ensuite, on signe
const HORDE_LOIN := 0.05         # chance par jour qu'une horde attaque une ville que personne ne voit
const MOURANTE := 8             # habitants : une ville battue à ce point s'éteint
const MASSACRE := 0.2            # chance qu'une horde victorieuse vide un village d'un coup
const SOULEVEMENT := 0.15        # chance par jour qu'une faction sans terre reprenne un de ses villages
const OCCUPEE := 3.0             # jours aux mains des zombies
const DESERTE := 1.0             # jours avant la reprise, si ce ne sont pas eux
const COLONS := [8, 12]
const OCCUPANTS := [9, 14]

var monde: Monde
var villes := {}                 # id -> {pib, hier, commerce, jour (échanges du jour)}
var ententes := {}               # "a|b" -> -100..100
var guerres := {}                # "a|b" -> {depuis, bataille}
var eteintes := {}               # id -> {par ("zombies", faction ou ""), fin, reste, ids, sauveur}
var _jour := 0
var _reparti := false


static func cle(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func niveau(pib_: float) -> int:
	var n := 0
	for k in EQUIPEMENT.size():
		if pib_ >= EQUIPEMENT[k][0]:
			n = k
	return n


## L'arme d'un homme ; « k » le distingue des autres pour que tous n'aient pas la même. Vide = ses poings.
static func arme(n: int, k: int) -> String:
	var l: Array = EQUIPEMENT[clampi(n, 0, EQUIPEMENT.size() - 1)][3]
	return l[absi(k) % l.size()]


# ============================================================ Richesse

func _fiche(id: String) -> Dictionary:
	if not villes.has(id):
		villes[id] = {"pib": -1.0, "hier": 0.0, "commerce": 0.0, "jour": 0.0}
	return villes[id]


func pib(id: String) -> int:
	return maxi(roundi(_fiche(id)["pib"]), 0)


func pib_faction(f: String) -> int:
	return _villes_de(f).reduce(func(t, v): return t + pib(v.plan.id), 0)


## Un joueur vient d'acheter ou de vendre ici pour cette somme.
func commercer(id: String, valeur: int) -> void:
	if monde.villes.has(id):
		_fiche(id)["jour"] += valeur * PART_JOUEUR
		_estimer(monde.villes[id], 0.0)


## Ce que produisent ses habitants, plus ce qu'elle échange. `suivi` : 1 = tout de suite, 0 = au plus un peu.
func _estimer(v: Ville, suivi: float) -> void:
	var s := v.societe
	var e := _fiche(v.plan.id)
	var vise: float = s.gens.size() * PAR_TETE * (1.0 - s.peur * 0.5) * (0.5 if s.faim > 0 else 1.0) + e["commerce"] + e["jour"]
	e["pib"] = vise if e["pib"] < 0.0 else lerpf(e["pib"], vise, maxf(suivi, 0.15))
	s.armement = niveau(e["pib"])
	s.richesse = clampf(e["pib"] / maxf(s.gens.size() * PAR_TETE, 1.0), 0.6, 1.8)


## Équipement moyen des hommes d'une faction.
func armement(f: String) -> int:
	var vs := _villes_de(f)
	return 1 if vs.is_empty() else roundi(vs.reduce(func(t, v): return t + v.societe.armement, 0.0) / vs.size())


## Villes que personne ne possède et où il reste du monde.
func _villes_de(f: String) -> Array:
	return monde.factions.villes_libres(f).filter(func(v): return not eteintes.has(v.plan.id))


func _loin(a: Ville, b: Ville) -> float:
	return a.plan.centre.distance_to(b.plan.centre)


## Chaque ville vend ses surplus à celle du voisinage qui en a le plus besoin.
func _commerce_du_jour() -> void:
	var toutes: Array = monde.villes.values().filter(func(v): return v.societe and v.societe.proprietaire == "" and not v.societe.fondee and v.societe.gens.size() > 3)
	for v: Ville in toutes:
		var s := v.societe
		for o: String in SURPLUS:
			var trop := mini(s.stock(o) - SURPLUS[o], 40)
			if trop < 8:
				continue
			var client: Ville = null
			for x: Ville in toutes:
				if x != v and _loin(x, v) < VOISINE and x.societe.stock(o) < SURPLUS[o] and not en_guerre(s.faction, x.societe.faction) and (client == null or x.societe.stock(o) < client.societe.stock(o)):
					client = x
			if client == null:
				continue
			var prix: int = maxi(DB.VALEURS.get(o, 1), 1)
			var n := mini(trop, client.societe.tresor / prix)
			if n <= 0:
				continue
			s.prelever(o, n)
			client.societe.deposer(o, n)
			client.societe.tresor -= n * prix
			s.tresor += n * prix
			for id: String in [v.plan.id, client.plan.id]:
				_fiche(id)["jour"] += n * prix * PART_VOISINS
			if s.faction != client.societe.faction:
				_rapprocher(s.faction, client.societe.faction, 1)
		# Le reste du commerce passe de main en main : il dépend du nombre de voisines avec qui l'on s'entend
		var amies := toutes.filter(func(x): return x != v and _loin(x, v) < VOISINE and not en_guerre(s.faction, x.societe.faction)).size()
		_fiche(v.plan.id)["jour"] += mini(amies, 5) * s.gens.size() * 0.12 * (1.0 - s.peur)


# ============================================================ Ententes et guerres

func entente(a: String, b: String) -> int:
	var c := cle(a, b)
	if not ententes.has(c):
		var fs := Factions.FACTIONS
		ententes[c] = (30 if fs[a]["ami"] == b or fs[b]["ami"] == a else 0) - (25 if fs[a]["rival"] == b or fs[b]["rival"] == a else 0)
	return ententes[c]


func _rapprocher(a: String, b: String, n: int) -> void:
	ententes[cle(a, b)] = clampi(entente(a, b) + n, -100, 100)


func en_guerre(a: String, b: String) -> bool:
	return a != b and guerres.has(cle(a, b))


func _puissance(f: String) -> float:
	return float(monde.factions.force(f))


func _nom(f: String) -> String:
	return Factions.FACTIONS[f]["nom"]


func _politique() -> void:
	var fs: Array = Factions.FACTIONS.keys().filter(func(f): return not _villes_de(f).is_empty())
	for i in fs.size():
		for k in range(i + 1, fs.size()):
			var a: String = fs[i]
			var b: String = fs[k]
			var c := cle(a, b)
			if guerres.has(c):
				if monde.ciel.jour - guerres[c]["depuis"] >= GUERRE_MAX or randf() < 0.06:
					_paix(a, b)
				continue
			# Les vieilles rancunes reviennent ; une faction bien plus riche que l'autre devient gourmande
			var pente := -2 if Factions.FACTIONS[a]["rival"] == b or Factions.FACTIONS[b]["rival"] == a else 0
			var riche := maxi(pib_faction(a), pib_faction(b)) > 2 * mini(pib_faction(a), pib_faction(b))
			_rapprocher(a, b, randi_range(-5, 5) + pente - int(riche))
			if entente(a, b) <= RUPTURE and guerres.size() < GUERRES_MAX and monde.ciel.jour > PAIX_DEBUT and randf() < 0.5:
				declarer(a, b)


func declarer(a: String, b: String) -> void:
	if a == b or en_guerre(a, b):
		return
	guerres[cle(a, b)] = {"depuis": monde.ciel.jour, "bataille": monde.factions.heure() + randf_range(4.0, 12.0)}
	ententes[cle(a, b)] = -80
	monde.actions.annoncer("Guerre : %s contre %s." % [_nom(a), Factions._apres_envers(b)])


func _paix(a: String, b: String) -> void:
	guerres.erase(cle(a, b))
	ententes[cle(a, b)] = -10
	monde.actions.annoncer("Paix signée : %s et %s." % [_nom(a), Factions._apres_envers(b)])


## Le plus fort attaque, le plus souvent, la ville la plus faible et la plus proche.
func _bataille(a: String, b: String) -> void:
	var pa := _puissance(a) + 1.0
	var pb := _puissance(b) + 1.0
	if randf() > pa / (pa + pb):
		var x := a
		a = b
		b = x
	if _villes_de(a).is_empty():
		return
	var cible: Ville = null
	var mieux := INF
	for v: Ville in _villes_de(b):
		var d := INF
		for x: Ville in _villes_de(a):
			d = minf(d, _loin(x, v))
		var note := d / 1000.0 + v.societe.force_de_defense() * 0.25 + randf()
		if note < mieux and v.mairie._assaut.is_empty():
			mieux = note
			cible = v
	if cible:
		attaquer(cible, a)


## Une troupe de `f` marche sur cette ville. Sous les yeux d'un joueur, elle vient pour de vrai (voir Gouvernement.assaut).
func attaquer(v: Ville, f: String) -> void:
	var n := clampi(3 + int(_puissance(f) / 6.0), 3, 10)
	if monde.joueur_proche(v.plan.centre, Ville.VUE):
		v.mairie.assaut(f, n)
		return
	var s := v.societe
	var defense := s.force_de_defense()
	var r := s.subir(n * EQUIPEMENT[armement(f)][2] * randf_range(0.9, 1.3), monde.ciel.jour, "guerre")
	s.noter(monde.ciel.jour, "%s ont attaqué. La ville %s." % [_nom(f), "a tenu" if r["tenu"] else "n'a pas pu les arrêter"])
	if r["tenu"]:
		_saigner(f, 1)
	elif s.gens.size() <= MOURANTE or randf() < clampf(0.5 - defense * 0.04, 0.12, 0.42):
		annexer(v, f)
	else:
		_ruiner(v.plan.id, 0.75)


## Des soldats ne rentrent pas : leur ville la plus peuplée les pleure.
func _saigner(f: String, n: int) -> void:
	var vs := _villes_de(f)
	if vs.is_empty():
		return
	vs.sort_custom(func(a, b): return a.societe.gens.size() > b.societe.gens.size())
	var s: Societe = vs[0].societe
	for id: int in s.gardes_presents().slice(0, n if s.gens.size() > 8 else 0):
		s.deces(id, monde.ciel.jour, "guerre")
		s.partants.append([id, "guerre"])


func _ruiner(id: String, part: float) -> void:
	var e := _fiche(id)
	e["commerce"] *= part
	e["jour"] *= part


## La bataille vue par un joueur vient de finir (voir Gouvernement) : `restent` assaillants debout.
func apres_assaut(v: Ville, genre: String, restent: int) -> void:
	var s := v.societe
	if s.proprietaire != "" or s.fondee or restent <= 0:
		return
	_ruiner(v.plan.id, 0.75)
	if genre == "zombies":
		_achever(v)
	elif genre != s.faction and s.gardes_presents().size() < restent:
		annexer(v, genre)


## La ville passe à une autre faction ; ses habitants restent.
func annexer(v: Ville, f: String) -> void:
	var s := v.societe
	var avant := s.faction
	s.faction = f
	s.peur = minf(s.peur + 0.15, 1.0)
	s.noter(monde.ciel.jour, "%s prennent la ville." % _nom(f))
	_ruiner(v.plan.id, 0.6)
	_changer_drapeau(v)
	monde.actions.annoncer("%s prennent %s." % [_nom(f), s.nom])
	if avant != f and _villes_de(avant).is_empty():
		monde.actions.annoncer("%s n'ont plus aucune ville." % _nom(avant))
		for c: String in guerres.keys():
			if avant in c.split("|"):
				guerres.erase(c)


## Une faction chassée de partout n'est pas morte : elle revient par un village qui était à elle.
func _soulevements() -> void:
	for f: String in Factions.FACTIONS:
		if not monde.factions.villes_libres(f).is_empty() or monde.factions.etats[f]["soumise"] != "" or randf() > SOULEVEMENT:
			continue
		var choix := monde.villes.values().filter(func(v): return EMANCIPES.get(v.plan.id, v.plan.faction) == f and v.societe.proprietaire == "" and not v.societe.fondee and not eteintes.has(v.plan.id) and v.mairie._assaut.is_empty())
		if not choix.is_empty():
			choix.sort_custom(func(a, b): return a.societe.force_de_defense() < b.societe.force_de_defense())
			choix[0].societe.noter(monde.ciel.jour, "Les habitants se soulèvent.")
			annexer(choix[0], f)


# ============================================================ Villes éteintes

## Une ville battue par les zombies, avec presque plus personne, meurt.
func _achever(v: Ville) -> void:
	if v.societe.gens.size() <= MOURANTE or (v.societe.gens.size() < 26 and randf() < MASSACRE):
		eteindre(v, "zombies")


func eteindre(v: Ville, par: String) -> void:
	var s := v.societe
	if eteintes.has(v.plan.id) or s.proprietaire != "" or s.fondee:
		return
	for id: int in s.gens.keys() + s.enfants.keys():
		s.partants.append([id, "zombie" if par == "zombies" and not s.enfants.has(id) and randf() < 0.5 else "depart"])
	s.gens.clear()
	s.enfants.clear()
	s.en_route.clear()
	s.eteinte = true
	s.tresor = 0
	for i in s.lots.size():
		if s._logement[i] and s.lots[i]["etat"] == "habitee" and randf() < 0.6:
			s.lots[i] = {"etat": "abandonnee", "avance": 1.0, "vide": 0}
			s.changes.append(i)
	s.noter(monde.ciel.jour, "Plus âme qui vive." if par != "zombies" else "Les zombies ont pris la ville.")
	_ruiner(v.plan.id, 0.0)
	_fiche(v.plan.id)["pib"] = 0.0
	eteintes[v.plan.id] = {"par": par, "fin": monde.factions.heure() + 24.0 * (OCCUPEE if par == "zombies" else DESERTE), "reste": randi_range(OCCUPANTS[0], OCCUPANTS[1]) if par == "zombies" else 0, "ids": [], "sauveur": ""}
	_changer_drapeau(v)
	monde.actions.annoncer("%s est tombée%s." % [s.nom, " : les zombies l'occupent" if par == "zombies" else ", il n'y a plus personne"])


## Ses occupants n'existent que si un joueur approche.
func _occuper(v: Ville, e: Dictionary) -> void:
	var liste := monde.entites.liste
	if not e["ids"].is_empty():
		e["ids"] = e["ids"].filter(func(i): return liste.has(i) and not liste[i].mort)
		e["reste"] = e["ids"].size()
		if e["reste"] == 0:
			e["fin"] = minf(e["fin"], monde.factions.heure() + 3.0)
			for j in monde.entites.joueurs():
				if j.global_position.distance_to(v.plan.centre) < 150.0:
					e["sauveur"] = j.ident
					monde.actions.prevenir(j, "%s est débarrassée des zombies. Des gens vont revenir." % v.societe.nom)
		elif not monde.joueur_proche(v.plan.centre, Ville.VUE + 60.0):
			_disperser(e)
	elif e["reste"] > 0 and monde.joueur_proche(v.plan.centre, Ville.VUE):
		for k in e["reste"]:
			var q: Vector2 = v.plan.rondes[k % v.plan.rondes.size()] + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 2.5)
			var p := v._au_sol(q) + Vector3.UP * 0.2
			e["ids"].append(monde.entites.creer("zombie", {"type": monde._type_zombie(p, ["rampant"]), "ville": v.plan.id}, p, randf() * TAU).eid)


func _disperser(e: Dictionary) -> void:
	for i: int in e["ids"]:
		if monde.entites.liste.has(i):
			monde.entites.retirer(i)
	e["ids"] = []


## Reprise par la faction la plus forte et la plus proche.
func repreneur(v: Ville) -> String:
	var mieux := ""
	var note := 0.0
	for f: String in Factions.FACTIONS:
		var vs := _villes_de(f).filter(func(x): return x != v)
		if vs.is_empty():
			continue
		var d: float = vs.reduce(func(t, x): return minf(t, _loin(x, v)), INF)
		var n := (_puissance(f) + 1.0) / (0.3 + d / 1000.0)
		if n > note:
			note = n
			mieux = f
	return mieux


func repeupler(v: Ville) -> void:
	var f := repreneur(v)
	var e: Dictionary = eteintes[v.plan.id]
	if f == "":                      # plus aucune faction debout : le monde reste vide
		e["fin"] = monde.factions.heure() + 24.0
		return
	_disperser(e)
	eteintes.erase(v.plan.id)
	var s := v.societe
	s.eteinte = false
	s.faction = f
	s.peur = 0.2
	s.faim = 0
	s.tresor = 200
	s.deposer("legumes", 150)
	s.deposer("bois", 40)
	for k in randi_range(COLONS[0], COLONS[1]):
		s._naturaliser(randi_range(20, 55), monde.ciel.jour)
	s._loger()
	s._embaucher()
	s.noter(monde.ciel.jour, "%s s'installent dans la ville vide." % _nom(f))
	_fiche(v.plan.id)["pib"] = -1.0
	_estimer(v, 1.0)
	_changer_drapeau(v)
	monde.actions.annoncer("%s repeuplent %s." % [_nom(f), s.nom])
	if e["sauveur"] != "":
		monde.factions.changer(e["sauveur"], f, 10)


# ============================================================ Le temps qui passe (hôte), toutes les deux secondes

func battement() -> void:
	if not _reparti:
		_emanciper()
	if _jour == 0:
		_jour = monde.ciel.jour
	while _jour < monde.ciel.jour:
		_jour += 1
		_nouveau_jour()
	var h := monde.factions.heure()
	for c: String in guerres.keys():
		if guerres.has(c) and h >= guerres[c]["bataille"]:
			guerres[c]["bataille"] = h + randf_range(ENTRE_BATAILLES[0], ENTRE_BATAILLES[1])
			var ab := c.split("|")
			_bataille(ab[0], ab[1])
	for v: Ville in monde.villes.values():
		var s := v.societe
		if s == null or s.fondee:
			continue
		var id := v.plan.id
		if eteintes.has(id):
			var e: Dictionary = eteintes[id]
			if s.proprietaire != "" or not s.gens.is_empty():      # un joueur l'a prise ou l'habite
				_disperser(e)
				eteintes.erase(id)
				s.eteinte = false
				_changer_drapeau(v)
			elif h >= e["fin"] and not monde.joueur_proche(v.plan.centre, 90.0):
				repeupler(v)
			else:
				_occuper(v, e)
		elif s.proprietaire == "" and s.gens.is_empty():
			eteindre(v, "")


func _nouveau_jour() -> void:
	_commerce_du_jour()
	for v: Ville in monde.villes.values():
		if v.societe == null:
			continue
		var e := _fiche(v.plan.id)
		e["commerce"] = (e["commerce"] + e["jour"]) * OUBLI
		e["jour"] = 0.0
		e["hier"] = maxf(e["pib"], 0.0)
		if not eteintes.has(v.plan.id):
			_estimer(v, 0.5)
	_politique()
	_soulevements()
	# Loin des regards, des hordes attaquent aussi ; les plus pauvres cèdent les premières
	for v: Ville in monde.villes.values():
		var s := v.societe
		if s == null or s.proprietaire != "" or s.fondee or eteintes.has(v.plan.id) or monde.ciel.jour <= PAIX_DEBUT or monde.joueur_proche(v.plan.centre, Ville.VUE) or randf() > HORDE_LOIN:
			continue
		var r := s.subir(randf_range(3.0, 7.0 + minf(monde.ciel.jour / 3.0, 8.0)), monde.ciel.jour, "zombie")
		s.noter(monde.ciel.jour, "Une horde a attaqué. La ville %s." % ("a tenu" if r["tenu"] else "a été débordée"))
		if not r["tenu"]:
			_ruiner(v.plan.id, 0.75)
			_achever(v)


## Une fois par partie, nouvelle ou déjà commencée. Un village pris par un joueur garde sa faction d'origine.
func _emanciper() -> void:
	_reparti = true
	for id: String in EMANCIPES:
		var v: Ville = monde.villes.get(id)
		if v and v.societe and v.societe.proprietaire == "":
			v.societe.faction = EMANCIPES[id]
	for v: Ville in monde.villes.values():
		if v.societe:
			_estimer(v, 0.5)
			_changer_drapeau(v)


# ============================================================ Affichage

func _changer_drapeau(v: Ville) -> void:
	v.mairie.maj()
	_lieu.rpc(v.plan.id, v.societe.faction)


## La carte de chacun prend la couleur de la faction.
@rpc("authority", "call_local", "reliable")
func _lieu(id: String, f: String) -> void:
	for l: Dictionary in monde.gen.lieux:
		if l.get("id", "") == id:
			l["faction"] = f


func pour_invite() -> Dictionary:
	var r := {}
	for v: Ville in monde.villes.values():
		r[v.plan.id] = v.societe.faction
	return r


func recevoir(d: Dictionary) -> void:
	for id: String in d:
		_lieu(id, d[id])


## Pour la page Royaume.
func dossier(f: String) -> Dictionary:
	var l := []
	var hier := 0.0
	for v: Ville in monde.villes.values():
		if v.societe.proprietaire == "" and v.societe.faction == f:
			var id := v.plan.id
			hier += _fiche(id)["hier"]
			l.append([v.societe.nom, pib(id), v.societe.population(), ("Occupée par les zombies" if eteintes[id]["reste"] > 0 else "Déserte") if eteintes.has(id) else "Gardes : %d, %s" % [v.societe.gardes_presents().size(), EQUIPEMENT[v.societe.armement][1]]])
	l.sort_custom(func(a, b): return a[1] > b[1])
	var contre := []
	for x: String in Factions.FACTIONS:
		if en_guerre(f, x):
			contre.append(_nom(x))
	var p := pib_faction(f)
	return {"pib": p, "tendance": 0 if hier <= 0.0 or absf(p - hier) < hier * 0.03 else signi(p - int(hier)), "villes": l, "contre": contre}


# ============================================================ Tirs des gardes et des soldats

@rpc("authority", "call_local", "unreliable")
func tir(eid: int, objet: String, fin: Vector3, decor: bool) -> void:
	var e: Humain = monde.entites.liste.get(eid) as Humain
	if e == null:
		return
	var a: Dictionary = DB.OBJETS[objet]
	e.epauler()
	Sons.varier("tir_" + objet, "fusil", e.global_position, a["bruit"] * 2.0)
	if monde.headless:
		return
	var de := e.global_position + Vector3.UP * 1.38 + e.avant() * 0.75
	monde.effets.feu_de_bouche(de, (fin - de).normalized(), 0.6)
	monde.effets.trait_de_balle(de, fin)
	if decor:
		monde.effets.impact_balle(fin, (de - fin).normalized())


# ============================================================ Sauvegarde

func exporter() -> Dictionary:
	var e := {}
	for id: String in eteintes:
		e[id] = eteintes[id].merged({"ids": []}, true)
	return {"villes": villes, "ententes": ententes, "guerres": guerres, "eteintes": e, "jour": _jour}


func importer(d: Dictionary) -> void:
	if d.is_empty():
		return
	_reparti = true
	villes = d["villes"]
	ententes = d["ententes"]
	guerres = d["guerres"]
	eteintes = d["eteintes"]
	_jour = d["jour"]
	for v: Ville in monde.villes.values():
		if v.societe:
			v.societe.eteinte = eteintes.has(v.plan.id)
			if not v.societe.eteinte:
				var garde: float = _fiche(v.plan.id)["pib"]
				_estimer(v, 0.0)
				villes[v.plan.id]["pib"] = garde if garde >= 0.0 else villes[v.plan.id]["pib"]
			_changer_drapeau(v)
