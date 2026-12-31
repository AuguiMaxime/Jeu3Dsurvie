class_name Jeux
extends Node3D
## Les défis des arènes de gladiateurs (voir Colisees pour la bâtisse). L'hôte décide de tout.
## On n'y meurt pas : le vaincu est ramené dehors, un peu cabossé. Un seul spectacle à la fois par arène.

# genre : combat (une ou plusieurs manches), tir, course, survie, sansfin, bete (son animal se bat)
# arme : absente = la sienne, "" = à mains nues, sinon celle qu'on prête ; feu : armes à distance permises
# rang : rang demandé ; gloire : points gagnés ; petite : proposé aussi dans les arènes des grandes villes
# manches : listes de [genre, type ou niveau, nombre] ; amis : gladiateurs à ses côtés ; temps : secondes, par manche s'il y en a
const DEFIS := [
	{"id": "affames", "nom": "Les affamés", "desc": "Cinq zombies lâchés d'un coup. Ton arme.", "genre": "combat", "gain": 60, "rang": 0, "gloire": 1, "petite": true, "feu": true, "manches": [[["zombie", "rodeur", 4], ["zombie", "coureur", 1]]]},
	{"id": "poings", "nom": "À mains nues", "desc": "Un bagarreur, tes poings, rien d'autre.", "genre": "combat", "gain": 70, "rang": 0, "gloire": 1, "petite": true, "arme": "", "manches": [[["homme", 0, 1]]]},
	{"id": "tir", "nom": "Tir sur cibles", "desc": "On te prête un arc. {nb} cibles mobiles à toucher en {temps} secondes.", "genre": "tir", "gain": 70, "rang": 0, "gloire": 1, "petite": true, "arme": "arc", "nb": 10, "temps": 60.0},
	{"id": "novice", "nom": "Duel : le novice", "desc": "Un contre un, arme de corps à corps.", "genre": "combat", "gain": 80, "rang": 0, "gloire": 2, "petite": true, "manches": [[["homme", 1, 1]]]},
	{"id": "course", "nom": "La course aux feux", "desc": "{nb} feux à éteindre un par un avant la fin du temps, des rampants dans les jambes. Sans arme.", "genre": "course", "gain": 90, "rang": 1, "gloire": 2, "petite": true, "arme": "", "nb": 12, "manches": [[["zombie", "rampant", 4]]]},
	{"id": "meute", "nom": "La meute", "desc": "Trois loups affamés.", "genre": "combat", "gain": 120, "rang": 1, "gloire": 2, "petite": true, "feu": true, "manches": [[["animal", "loup", 3]]]},
	{"id": "survie", "nom": "Tenir une minute", "desc": "Sans arme, des zombies de plus en plus nombreux. Reste debout {temps} secondes.", "genre": "survie", "gain": 130, "rang": 1, "gloire": 2, "petite": true, "arme": "", "temps": 60.0, "manches": [[["zombie", "coureur", 1], ["zombie", "rodeur", 2]]]},
	{"id": "bete", "nom": "Combat de bêtes", "desc": "Ton animal affronte un fauve à sa taille. Il ne risque pas la mort.", "genre": "bete", "gain": 140, "rang": 1, "gloire": 2, "petite": true},
	{"id": "veteran", "nom": "Duel : le vétéran", "desc": "Il a gagné vingt combats. Il compte bien en gagner un de plus.", "genre": "combat", "gain": 170, "rang": 2, "gloire": 3, "petite": true, "manches": [[["homme", 2, 1]]]},
	{"id": "cuirasses", "nom": "La horde cuirassée", "desc": "Trois manches de zombies, les derniers portent une armure.", "genre": "combat", "gain": 220, "rang": 2, "gloire": 3, "petite": false, "feu": true, "manches": [[["zombie", "rodeur", 5]], [["zombie", "coureur", 4], ["zombie", "cracheur", 1]], [["zombie", "blinde", 2], ["zombie", "brute", 1]]]},
	{"id": "melee", "nom": "La mêlée", "desc": "Trois contre quatre : deux gladiateurs se battent avec toi.", "genre": "combat", "gain": 240, "rang": 2, "gloire": 3, "petite": false, "amis": [[1, 2]], "manches": [[["homme", 1, 3], ["homme", 2, 1]]]},
	{"id": "fauves", "nom": "La fosse aux fauves", "desc": "Une panthère, un tigre, puis un ours.", "genre": "combat", "gain": 300, "rang": 2, "gloire": 4, "petite": false, "feu": true, "manches": [[["animal", "panthere", 1]], [["animal", "tigre", 1]], [["animal", "ours", 1]]]},
	{"id": "champion", "nom": "Duel : le champion", "desc": "Le champion de cette arène. Personne ne l'a encore mis à terre.", "genre": "combat", "gain": 400, "rang": 3, "gloire": 5, "petite": true, "manches": [[["homme", 3, 1]]]},
	{"id": "tournoi", "nom": "Le grand tournoi", "desc": "Quatre duels à la suite, de plus en plus durs. On te soigne un peu entre deux.", "genre": "combat", "gain": 650, "rang": 3, "gloire": 6, "petite": false, "manches": [[["homme", 0, 1]], [["homme", 1, 1]], [["homme", 2, 1]], [["homme", 3, 1]]]},
	{"id": "monstre", "nom": "Le monstre", "desc": "Ils l'ont sorti d'une grotte à la chaîne. Toutes les armes sont permises.", "genre": "combat", "gain": 1000, "rang": 4, "gloire": 8, "petite": false, "feu": true, "manches": [[["monstre", "", 1]]]},
	{"id": "sansfin", "nom": "Jusqu'au dernier souffle", "desc": "Des vagues sans fin. Tu es payé pour chaque vague vaincue, même si tu tombes.", "genre": "sansfin", "gain": 35, "rang": 1, "gloire": 2, "petite": false, "feu": true},
]
const RANGS := [["Inconnu", 0], ["Combattant", 3], ["Vétéran", 9], ["Favori de la foule", 18], ["Champion", 32], ["Légende de l'arène", 55]]
# vie, force d'un coup, secondes gagnées entre deux coups, titres, armes
const NIVEAUX := [
	{"vie": 75.0, "force": 7.0, "ardeur": 0.0, "titre": "Bagarreur", "armes": [""]},
	{"vie": 110.0, "force": 12.0, "ardeur": 0.0, "titre": "Novice", "armes": ["fourche", "machette", "lance", "massue"]},
	{"vie": 190.0, "force": 17.0, "ardeur": 0.12, "titre": "Vétéran", "armes": ["epee", "hache_guerre", "sabre", "batte_barbelee"]},
	{"vie": 340.0, "force": 24.0, "ardeur": 0.25, "titre": "Champion", "armes": ["espadon", "katana", "hache_guerre", "masse"]},
]
const TENUES := [{"haut": 0, "c_haut": 5, "bas": 1, "c_bas": 3, "chaussures": 1, "gants": 1, "sac": 0}, {"haut": 0, "c_haut": 6, "bas": 1, "c_bas": 1, "chaussures": 1, "gants": 0, "sac": 0}, {"haut": 2, "c_haut": 4, "bas": 1, "c_bas": 0, "chaussures": 1, "gants": 1, "sac": 0}]
const SURNOMS := ["la Teigne", "Brise-Os", "le Taureau", "Dent d'Acier", "la Faucheuse", "Poing de Fer", "le Balafré", "Mille Cicatrices", "le Muet", "la Vipère", "le Boucher", "Pas de Quartier"]
const MISES := [20, 50, 100, 200]
const DEJA := 0.4                # part de la récompense quand on refait un défi le même jour
const MANCHE := 240.0            # secondes avant que le public s'ennuie
const PAR_VAGUE := 8             # adversaires en même temps, au plus

var monde: Monde
var parties := {}                # joueur -> le spectacle qu'il a lancé (voir _ouvrir_partie)
var _affiches := {}              # arène -> le prochain combat sur lequel parier : [fiche a, fiche b]
var _feu: Node3D                 # la flamme à éteindre, chez chacun


# ============================================================ Qui se bat contre qui

func partie_de(e: Entite) -> Dictionary:
	return parties.get(e.donnees.get("jeu", ""), {})


func occupee(id: String) -> bool:
	return parties.values().any(func(c): return c["lieu"] == id)


## Vrai si ce joueur est sur le sable pendant un défi ; vaut aussi chez les invités.
func en_lice(p: Vector3) -> bool:
	var id := monde.colisees.fosse(p)
	return id != "" and not monde.colisees.lieux[id]["ouverte"]


func bete_en_lice(a: Animal) -> bool:
	return parties.values().any(func(c): return c.get("bete", 0) == a.eid)


func ennemis(a: Entite, b: Entite) -> bool:
	var c := partie_de(a)
	if c.is_empty() or b.mort or a == b:
		return false
	if b is Joueur:
		return c["dedans"] and b.ident == c["ident"] and a.donnees["camp"] != "a"
	if b.donnees.has("jeu"):
		return b.donnees["jeu"] == a.donnees["jeu"] and b.donnees["camp"] != a.donnees["camp"]
	return b.eid == c.get("bete", 0)


## L'adversaire le plus proche, ou null tant que le combat n'est pas lancé.
func proie_de(e: Entite) -> Entite:
	var c := partie_de(e)
	if c.is_empty() or c["etat"] != "combat":
		return null
	var mieux: Entite = null
	var l: Array = c["ids"].map(func(i): return monde.entites.liste.get(i))
	l.append(monde.entites.joueur_par_id(c["ident"]))
	l.append(monde.entites.liste.get(c.get("bete", 0)))
	for x in l:
		if x is Entite and not x is CibleTir and x.assomme <= 0.0 and ennemis(e, x) and (mieux == null or e.global_position.distance_squared_to(x.global_position) < e.global_position.distance_squared_to(mieux.global_position)):
			mieux = x
	return mieux


## L'arme qu'il a le droit de tenir, d'après ce qu'il a en main.
func arme_permise(c: Dictionary, id: String) -> String:
	if c["defi"].has("arme"):
		return c["defi"]["arme"]
	var t: String = DB.OBJETS[id]["type"] if id != "" else ""
	return id if t in ["arme", "outil"] or (t in ["tir", "jet"] and c["defi"].get("feu", false)) else ""


# ============================================================ Le maître des jeux

static func rang(gloire: int) -> int:
	var r := 0
	for k in RANGS.size():
		if gloire >= RANGS[k][1]:
			r = k
	return r


static func defi(id: String) -> Dictionary:
	for d: Dictionary in DEFIS:
		if d["id"] == id:
			return d
	return {}


func _carnet(j: Joueur) -> Dictionary:
	if not j.fiche.has("arene"):
		j.fiche["arene"] = {"gloire": 0, "jours": {}, "record": 0}
	return j.fiche["arene"]


func _gain(j: Joueur, d: Dictionary) -> int:
	return roundi(d["gain"] * (DEJA if _carnet(j)["jours"].get(d["id"], -1) == monde.ciel.jour else 1.0))


func _descr(d: Dictionary, id: String) -> String:
	return d["desc"].format({"nb": d.get("nb", 0), "temps": roundi(_temps(d, id))})


## Chez l'hôte : il vient de parler au maître des jeux.
func ouvrir(j: Joueur, id: String, phrase := "") -> void:
	if not monde.colisees.lieux.has(id) or j.global_position.distance_to(monde.colisees.comptoir(id)) > 6.0:
		return
	var f := _carnet(j)
	var r := rang(f["gloire"])
	var l := []
	for d: Dictionary in DEFIS:
		if monde.colisees.lieux[id]["d"]["deux"] or d["petite"]:
			l.append({"id": d["id"], "nom": d["nom"], "desc": _descr(d, id), "gain": _gain(j, d), "vague": d["genre"] == "sansfin", "rang": d["rang"], "ouvert": r >= d["rang"], "fait": f["jours"].get(d["id"], -1) == monde.ciel.jour})
	if not _affiches.has(id):
		_affiches[id] = _affiche()
	var paris: Array = _affiches[id].map(func(x): return {"nom": x["nom"], "titre": NIVEAUX[x["niveau"]]["titre"], "arme": DB.nom_objet(x["arme"]) if x["arme"] != "" else "Mains nues", "cote": x["cote"], "etat": x["forme"]})
	if phrase == "":
		var mots := {"nom": j.nom, "rang": RANGS[r][0]}
		if occupee(id):
			phrase = Textes.hasard("Maître des jeux : arène occupée")
		elif r == 0:
			phrase = Textes.hasard("Maître des jeux : un inconnu")
		elif r >= 3:
			phrase = Textes.hasard("Maître des jeux : une vedette", mots)
		else:
			phrase = Textes.hasard("Maître des jeux : bonjour", mots)
	var suivant: int = RANGS[r + 1][1] if r + 1 < RANGS.size() else 0
	var x := {"id": id, "nom": monde.colisees.lieux[id]["nom"], "phrase": phrase, "rang": RANGS[r][0], "gloire": f["gloire"], "suivant": suivant, "argent": j.fiche["argent"], "record": f["record"], "defis": l, "paris": paris, "occupee": occupee(id)}
	if j.local:
		_montrer(x)
	else:
		_montrer.rpc_id(j.pair, x)


@rpc("authority", "call_remote", "reliable")
func _montrer(x: Dictionary) -> void:
	if monde.local:
		monde.interface.arene.montrer(x)


@rpc("any_peer", "call_local", "reliable")
func choisir(id: String, quoi: String) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	var d := defi(quoi)
	if j == null or d.is_empty() or not _peut(j, id):
		return
	if rang(_carnet(j)["gloire"]) < d["rang"] or not (d["petite"] or monde.colisees.lieux[id]["d"]["deux"]):
		return
	var bete: Animal
	if d["genre"] == "bete":
		bete = monde.entites.compagnon(j.ident)
		if bete == null or bete.mort or bete.a_bord or bete.porteur != 0 or not bete.adulte() or bete.pv < bete.pv_max * 0.5 or bete.global_position.distance_to(j.global_position) > 40.0:
			monde.actions.prevenir(j, "Il te faut un animal adulte et en forme, qui te suit.")
			return
	if d.get("arme", "") == "arc" and Inventaire.place(j.fiche["inv"], "fleche") < 40:
		monde.actions.prevenir(j, "Libère une case de ton sac : on te prête des flèches.")
		return
	_ouvrir_partie(j, id, d, bete)


func _peut(j: Joueur, id: String) -> bool:
	if not monde.colisees.lieux.has(id) or j.mort or j.en_cage or j.vehicule or parties.has(j.ident) or monde.arenes.combats.has(j.ident) or j.global_position.distance_to(monde.colisees.comptoir(id)) > 7.0:
		return false
	if j.porte != 0:
		monde.actions.prevenir(j, "Pose d'abord ce que tu portes.")
		return false
	if occupee(id):
		monde.actions.prevenir(j, "Un spectacle est déjà en cours. Attends la fin.")
		return false
	return true


# ============================================================ Paris

func _homme(niveau: int) -> Dictionary:
	var n: Dictionary = NIVEAUX[niveau]
	var g := Societe.fiche_neuve()
	return {"niveau": niveau, "nom": "%s %s" % [str(g["nom"]).get_slice(" ", 0), SURNOMS.pick_random()], "arme": n["armes"].pick_random(), "vie": n["vie"], "force": n["force"], "apparence": Apparence.hasard(randi() % 100000)}


## Deux gladiateurs, et ce que rapporte chacun : le moins fort paie davantage.
func _affiche() -> Array:
	var a := _homme(randi_range(1, 2))
	var b := _homme(randi_range(1, 2))
	for x: Dictionary in [a, b]:
		var k := randf_range(0.7, 1.25)            # sa forme du jour
		x["vie"] *= k
		x["forme"] = "en petite forme" if k < 0.88 else ("en pleine forme" if k > 1.08 else "dans un jour normal")
	var pa := pow(a["vie"] * a["force"], 1.6)
	var pb := pow(b["vie"] * b["force"], 1.6)
	a["cote"] = snappedf(clampf(0.92 * (pa + pb) / pa, 1.1, 6.0), 0.1)
	b["cote"] = snappedf(clampf(0.92 * (pa + pb) / pb, 1.1, 6.0), 0.1)
	return [a, b]


@rpc("any_peer", "call_local", "reliable")
func parier(id: String, qui: int, mise: int) -> void:
	var j := monde.entites.joueur_de(Reseau.expediteur())
	if j == null or not mise in MISES or not qui in [0, 1] or not _peut(j, id) or not _affiches.has(id):
		return
	if j.fiche["argent"] < mise:
		monde.actions.prevenir(j, "Tu n'as pas assez d'%s." % DB.MONNAIE)
		return
	j.fiche["argent"] -= mise
	monde.actions.salir(j)
	var l: Array = _affiches[id]
	_affiches.erase(id)
	var c := _neuve(j, id, {"id": "pari", "nom": "Combat", "genre": "pari"})
	c["mise"] = mise
	c["favori"] = "a" if qui == 0 else "b"
	c["cote"] = l[qui]["cote"]
	for k in 2:
		_gladiateur(c, l[k], "ab"[k], PI * k, 0.45)
	monde.actions.prevenir(j, "%d %s sur %s. Monte dans les gradins par l'escalier pour bien voir !" % [mise, DB.MONNAIE, l[qui]["nom"]])


# ============================================================ Le spectacle

func _neuve(j: Joueur, id: String, d: Dictionary) -> Dictionary:
	var c := {"jeu": true, "ident": j.ident, "lieu": id, "defi": d, "k": -1, "dedans": false, "retour": j.global_position, "etat": "annonce", "t": 0.0, "ids": [], "manche": 0, "score": 0, "affiche": ""}
	parties[j.ident] = c
	# Tous les autres sortent du sable avant que les grilles se ferment
	for x in monde.entites.joueurs():
		if x != j and monde.colisees.fosse(x.global_position, 1.5) == id and not x.mort:
			monde.actions.teleporter(x, _sortie(id))
	monde.colisees.regler.rpc(id, false, 0.55)
	monde.entites._son.rpc("arene", monde.colisees.point(id, 0, 0, 3.0))
	return c


func _sortie(id: String) -> Vector3:
	return monde.colisees.point(id, randf_range(-0.08, 0.02), monde.colisees.lieux[id]["d"]["dehors"] + 4.0, 0.2)


func _ouvrir_partie(j: Joueur, id: String, d: Dictionary, bete: Animal) -> void:
	var c := _neuve(j, id, d)
	var r: float = monde.colisees.lieux[id]["d"]["piste"]
	if bete:
		c["bete"] = bete.eid
		bete.placer(monde.colisees.point(id, 0, r * 0.5), monde.colisees.lieux[id]["base"].get_euler().y + PI)
		monde.entites.replacer(bete)
		var force := bete.pv_max * bete.degats()
		var choix := ""
		for t: String in ["loup", "sanglier", "puma", "panthere", "tigre", "ours", "ours_blanc"]:      # le plus fort de ceux qu'elle peut battre
			var x: Dictionary = DB.ANIMAUX[t]
			if choix == "" or float(x["pv"]) * x["degats"] < force * 0.95:
				choix = t
		_creer(c, "animal", choix, PI, 0.5)
		var fauve: Entite = monde.entites.liste[c["ids"][0]]      # une jeune bête a ses chances
		fauve.pv_max = minf(fauve.pv_max, force * 0.85 / DB.ANIMAUX[choix]["degats"])
		fauve.pv = fauve.pv_max
		monde.entites.synchro_pv(fauve)
		monde.actions.prevenir(j, "%s contre : %s. Monte dans les gradins pour l'encourager !" % [bete.nom, DB.ANIMAUX[choix]["nom"]])
	else:
		c["dedans"] = true
		monde.arenes.combats[j.ident] = c
		if d.get("arme", "") == "arc":
			c["fleches"] = Inventaire.compter(j.fiche["inv"], "fleche")
			monde.actions.donner(j, "fleche", 40, false)
		monde.actions.teleporter(j, monde.colisees.point(id, 0, r * 0.62))
		_tourner(j, monde.colisees.lieux[id]["base"].get_euler().y + PI)
		monde.actions.maj_main(j)
		for a: Array in d.get("amis", []):
			for k: int in a[1]:
				_gladiateur(c, _homme(a[0]), "a", 0.5 if k else -0.5, 0.62)
		if d["genre"] == "combat":
			_manche(c)
		elif d["genre"] in ["course", "survie"]:
			_lacher(c, d["manches"][0])
	monde.actions.prevenir(j, "%s. Prépare-toi..." % d["nom"])


func _tourner(j: Joueur, rot: float) -> void:
	if j.local:
		_regarder(rot)
	else:
		_regarder.rpc_id(j.pair, rot)


@rpc("authority", "call_remote", "reliable")
func _regarder(rot: float) -> void:
	if monde.local:
		monde.local.rotation.y = rot
		monde.local.lacet = rot - PI


func _temps(d: Dictionary, id: String) -> float:
	if d["genre"] == "course":        # une piste plus grande laisse plus de temps
		return roundf(d["nb"] * (1.6 + monde.colisees.lieux[id]["d"]["piste"] * 0.16))
	return d.get("temps", MANCHE)


## Fait entrer les adversaires de cette manche.
func _manche(c: Dictionary) -> void:
	_lacher(c, c["defi"]["manches"][c["manche"]])


func _lacher(c: Dictionary, l: Array) -> void:
	var total := 0
	for x: Array in l:
		total += x[2]
	var k := 0
	for x: Array in l:
		for i: int in x[2]:
			var a: float = PI + (k - (total - 1) / 2.0) * minf(0.42, 2.6 / total)
			var type = x[1]
			if x[0] == "monstre":
				type = ["matriarche", "roi_gele", "ecorcheur", "noyeur", "contremaitre"].pick_random()
			_creer(c, x[0], type, a, 0.72)
			k += 1


func _creer(c: Dictionary, genre: String, type, a: float, r: float) -> void:
	var id: String = c["lieu"]
	if genre == "homme":
		_gladiateur(c, _homme(type), "b", a, r)
		return
	var l: Dictionary = monde.colisees.lieux[id]
	var p := monde.colisees.point(id, a, l["d"]["piste"] * r)
	var rot: float = l["base"].get_euler().y + a + PI
	var infos := {"type": type, "jeu": c["ident"], "camp": "b"} if genre == "animal" else {"type": type, "jeu": c["ident"], "rencontre": true, "lieu": "jeu"}
	if genre == "animal":
		infos["zone"] = l["pos"]
	var e := monde.entites.creer("animal" if genre == "animal" else "zombie", infos, p, rot)
	e.donnees["camp"] = "b"
	if e is Zombie:
		e.camp = l["pos"] if e.def.has("boss") else Vector3.INF
	e.poches = Inventaire.vide(1)            # rien à ramasser ici
	c["ids"].append(e.eid)


func _gladiateur(c: Dictionary, h: Dictionary, camp: String, a: float, r: float) -> void:
	var l: Dictionary = monde.colisees.lieux[c["lieu"]]
	var n: Dictionary = NIVEAUX[h["niveau"]]
	var tenue: Dictionary = TENUES.pick_random().duplicate()
	var e := monde.entites.creer("gladiateur", {"jeu": c["ident"], "camp": camp, "faction": "", "titre": "%s\n%s" % [h["nom"], n["titre"]], "tenue": tenue, "apparence": h["apparence"], "taille": 1.74 + h["niveau"] * 0.06, "arme": h["arme"], "vie": h["vie"], "force": h["force"], "ardeur": n["ardeur"]}, monde.colisees.point(c["lieu"], a, l["d"]["piste"] * r), l["base"].get_euler().y + a + PI)
	e.poches = Inventaire.vide(1)
	c["ids"].append(e.eid)


## Un monstre blessé appelle les siens.
func renforts(z: Zombie) -> void:
	var c := partie_de(z)
	if not c.is_empty() and c["ids"].size() < 14:
		_creer(c, "zombie", z.def["renforts"], randf() * TAU, 0.85)


func _debout(c: Dictionary, camp := "b") -> Array:
	return c["ids"].map(func(i): return monde.entites.liste.get(i)).filter(func(e): return e is Entite and not e.mort and not e is CibleTir and e.assomme <= 0.0 and not e.captif and e.donnees["camp"] == camp)


func _physics_process(delta: float) -> void:
	if not monde.charge or monde.edition or not multiplayer.is_server():
		return
	for ident: String in parties.keys():
		var c: Dictionary = parties[ident]
		var j := monde.entites.joueur_par_id(ident)
		if j == null:
			_fermer(c)
			continue
		c["t"] += delta
		if c.has("bete"):
			_garder(c)
		match c["etat"]:
			"annonce":
				if c["t"] > 4.0:
					c["etat"] = "combat"
					c["t"] = 0.0
					_commencer(j, c)
			"combat":
				_suivre(j, c)
			"pause":
				if c["t"] > 3.5:
					c["etat"] = "combat"
					c["t"] = 0.0
			"fini":
				if c["t"] > 4.0:
					_sortir(j, c)
		_tableau(j, c)


## Un animal coincé traverse les murs pour rejoindre son maître : pas ici, il attend son combat sur le sable.
func _garder(c: Dictionary) -> void:
	var a = monde.entites.liste.get(c["bete"])
	if not a is Animal or c["etat"] == "fini":
		return
	a._fantome = Vector3.INF
	if c["etat"] == "annonce" or monde.colisees.fosse(a.global_position) != c["lieu"]:
		var l: Dictionary = monde.colisees.lieux[c["lieu"]]
		a.placer(monde.colisees.point(c["lieu"], 0, l["d"]["piste"] * 0.5), l["base"].get_euler().y + PI)
		a.velocity = Vector3.ZERO


func _commencer(j: Joueur, c: Dictionary) -> void:
	monde.colisees.regler.rpc(c["lieu"], false, 0.8)
	match c["defi"]["genre"]:
		"tir":
			for k in 3:
				_cible(c)
		"course":
			_allumer(c)
		"sansfin":
			_vague(c)
	monde.actions.prevenir(j, "Que le combat commence !" if c["defi"]["genre"] in ["combat", "pari", "bete"] else "C'est parti !")


func _suivre(j: Joueur, c: Dictionary) -> void:
	var d: Dictionary = c["defi"]
	var reste: float = _temps(d, c["lieu"]) - c["t"]
	var debout := _debout(c)
	match d["genre"]:
		"pari":
			if debout.is_empty() or _debout(c, "a").is_empty() or reste <= 0.0:
				var gagne: String = "" if reste <= 0.0 else ("a" if debout.is_empty() else "b")
				_fin(j, c, gagne == c["favori"], "Match nul, les mises sont rendues." if gagne == "" else "")
				c["nul"] = gagne == ""
		"bete":
			var a = monde.entites.liste.get(c["bete"])
			if not a is Animal or a.mort or a.pv <= a.pv_max * 0.25 or reste <= 0.0:
				_fin(j, c, false)
			elif debout.is_empty():
				_fin(j, c, true)
			elif a._cible != debout[0]:
				a.aider(debout[0], true)
		"tir":
			if c["score"] >= d["nb"]:
				_fin(j, c, true)
			elif reste <= 0.0:
				_fin(j, c, false, "Trop tard ! %d cibles sur %d." % [c["score"], d["nb"]])
		"course":
			if c.has("feu") and Vector2(j.global_position.x - c["feu"].x, j.global_position.z - c["feu"].z).length() < 1.5:
				c["score"] += 1
				monde.entites._son.rpc("eau", c["feu"])
				if c["score"] >= d["nb"]:
					_fin(j, c, true)
				else:
					_allumer(c)
			elif reste <= 0.0:
				_fin(j, c, false, "Trop tard ! %d feux sur %d." % [c["score"], d["nb"]])
		"survie":
			if reste <= 0.0:
				_fin(j, c, true)
			elif c["t"] > 12.0 * (c["manche"] + 1):
				c["manche"] += 1
				_lacher(c, [["zombie", ["rodeur", "coureur", "rampant"].pick_random(), 1 + c["manche"] / 2]])
		"sansfin":
			if debout.is_empty():
				c["score"] += 1
				_ranger(c)
				_souffler(j, 0.12)
				_vague(c)
				_pause(j, c, "Vague %d vaincue ! Encore..." % c["score"])
			elif reste <= 0.0:
				_fin(j, c, c["score"] > 0, "Le public s'endort, on arrête là.")
		_:
			if debout.is_empty():
				c["manche"] += 1
				if c["manche"] >= d["manches"].size():
					_fin(j, c, true)
				else:
					_ranger(c)
					_souffler(j, 0.3)
					_manche(c)
					_pause(j, c, "Manche %d sur %d." % [c["manche"] + 1, d["manches"].size()])
			elif reste <= 0.0:
				_fin(j, c, false, "Trop long ! Le public s'en va, le combat est arrêté.")


func _pause(j: Joueur, c: Dictionary, texte: String) -> void:
	c["etat"] = "pause"
	c["t"] = 0.0
	monde.entites._son.rpc("arene", monde.colisees.point(c["lieu"], 0, 0, 3.0))
	monde.actions.prevenir(j, texte)


func _souffler(j: Joueur, part: float) -> void:
	j.fiche["pv"] = minf(j.fiche["pv"] + j.fiche["pv_max"] * part, j.fiche["pv_max"])
	j.pv = j.fiche["pv"]
	monde.entites.synchro_pv(j)
	monde.actions.salir(j)


## Une vague de plus, plus forte que la précédente.
func _vague(c: Dictionary) -> void:
	var n: int = c["score"] + 1
	var l := [["zombie", "rodeur", clampi(1 + n / 2, 2, 4)]]
	if n >= 2:
		l.append(["zombie", "coureur", clampi(n / 2, 1, 3)])
	if n >= 4:
		l.append(["zombie", ["cracheur", "hurleur", "gonfle", "blinde"].pick_random(), 1])
	if n % 5 == 0:
		l.append(["zombie", "brute", 1 + n / 10])
	if n % 7 == 0:
		l.append(["homme", 2, 1])
	_lacher(c, l)


func _cible(c: Dictionary) -> void:
	var l: Dictionary = monde.colisees.lieux[c["lieu"]]
	var r: float = l["d"]["piste"]
	var p := monde.colisees.point(c["lieu"], PI + randf_range(-0.9, 0.9), r * randf_range(0.2, 0.72), 0.05)
	var rot: float = l["base"].get_euler().y
	var e := monde.entites.creer("cible_tir", {"jeu": c["ident"], "camp": "b", "pos": p, "axe": l["base"] * Vector3(randf_range(1.2, 2.6), 0, 0), "phase": randf() * TAU, "allure": randf_range(0.5, 1.1) + c["score"] * 0.05}, p, rot)
	c["ids"].append(e.eid)


func cible_touchee(m: CibleTir, _source: Entite) -> void:
	var c := partie_de(m)
	monde.entites._enlever_plus_tard(m.eid, 0.15)
	if c.is_empty() or c["etat"] != "combat":
		return
	c["ids"].erase(m.eid)
	c["score"] += 1
	if c["score"] + 2 < c["defi"]["nb"]:
		_cible(c)


func _allumer(c: Dictionary) -> void:
	var r: float = monde.colisees.lieux[c["lieu"]]["d"]["piste"]
	var avant: Vector3 = c.get("feu", monde.colisees.point(c["lieu"], 0, r * 0.62))
	var p := avant
	for essai in 30:
		p = monde.colisees.point(c["lieu"], randf() * TAU, r * randf_range(0.25, 0.85), 0.05)
		if p.distance_to(avant) > r * 0.8:
			break
	c["feu"] = p
	_flamme.rpc(p)


## La flamme à éteindre ; Vector3.INF l'enlève.
@rpc("authority", "call_local", "reliable")
func _flamme(p: Vector3) -> void:
	if monde.headless:
		return
	if _feu == null:
		_feu = Node3D.new()
		add_child(_feu)
		var m := Maillage.new()
		m.cylindre(Colisees.FER, 0.5, 0.3, Vector3.ZERO, false, 10, 0.62)
		m.cylindre(Colisees.BRAISE, 0.45, 1.3, Vector3(0, 0.25, 0), false, 9, 0.04)
		m.cylindre(["braise", Color(1.0, 0.82, 0.35)], 0.06, 7.0, Vector3(0, 0.3, 0), false, 6, 0.01)
		var mi := MeshInstance3D.new()
		mi.mesh = m.finir()
		_feu.add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.25)
		l.light_energy = 4.0
		l.omni_range = 7.0
		l.position.y = 1.4
		_feu.add_child(l)
	_feu.visible = p != Vector3.INF
	if _feu.visible:
		_feu.global_position = p


# ============================================================ La fin

func _fin(j: Joueur, c: Dictionary, gagne: bool, texte := "") -> void:
	c["etat"] = "fini"
	c["t"] = 0.0
	c["gagne"] = gagne
	_flamme.rpc(Vector3.INF)
	monde.colisees.regler.rpc(c["lieu"], false, 1.0 if gagne else 0.35)
	monde.entites._son.rpc("arene", monde.colisees.point(c["lieu"], 0, 0, 3.0))
	if not c["defi"]["genre"] in ["combat", "pari"] or not gagne:
		_vider(c, c["defi"]["genre"] == "pari")
	if texte != "":
		monde.actions.prevenir(j, texte)
	elif c["defi"]["genre"] != "pari":
		monde.actions.prevenir(j, "Victoire ! La foule hurle ton nom." if gagne else "Défaite. La foule te siffle.")


## Il tombe à zéro pendant son défi : il a perdu, rien de plus.
func perdre(j: Joueur, c: Dictionary) -> void:
	if c["etat"] == "fini":
		return
	if c["defi"]["genre"] == "sansfin":
		_fin(j, c, c["score"] > 0, "Tu tombes après %d vague%s vaincue%s." % [c["score"], "s" if c["score"] > 1 else "", "s" if c["score"] > 1 else ""])
	else:
		_fin(j, c, false, "Tu es au tapis ! On te traîne dehors sous les sifflets.")


## Il abandonne : la grille du sud s'ouvre pour lui.
func abandonner(j: Joueur) -> void:
	var c: Dictionary = parties.get(j.ident, {})
	if not c.is_empty() and c["dedans"] and c["etat"] in ["combat", "pause"]:
		perdre(j, c)


func _ranger(c: Dictionary) -> void:
	for i: int in c["ids"].duplicate():
		var e = monde.entites.liste.get(i)
		if not e is Entite or e.mort or e.assomme > 0.0:
			if e is Entite:
				monde.entites.retirer(i)
			c["ids"].erase(i)


func _vider(c: Dictionary, sauf_vivants := false) -> void:
	for i: int in c["ids"].duplicate():
		if monde.entites.liste.has(i) and not (sauf_vivants and not monde.entites.liste[i].mort):
			monde.entites.retirer(i)
			c["ids"].erase(i)


func _fermer(c: Dictionary) -> void:
	_vider(c)
	parties.erase(c["ident"])
	if monde.arenes.combats.get(c["ident"], {}).has("jeu"):
		monde.arenes.combats.erase(c["ident"])
	_flamme.rpc(Vector3.INF)
	monde.colisees.regler.rpc(c["lieu"], true, 0.12)


func _sortir(j: Joueur, c: Dictionary) -> void:
	var d: Dictionary = c["defi"]
	var id: String = c["lieu"]
	if c.has("fleches"):                       # on rend ce qui reste des flèches prêtées
		var trop: int = Inventaire.compter(j.fiche["inv"], "fleche") - c["fleches"]
		if trop > 0:
			Inventaire.retirer(j.fiche["inv"], "fleche", trop)
	var bete = monde.entites.liste.get(c.get("bete", 0))
	_fermer(c)
	if c["dedans"]:
		monde.actions.teleporter(j, c["retour"] + Vector3.UP * 0.1)
		_tourner(j, monde.colisees.lieux[id]["base"].get_euler().y + PI)
		monde.actions.maj_main(j)
	if bete is Animal:
		bete._cible = null
		bete._expres = false
		bete.placer(j.global_position + Vector3(randf_range(-1.2, 1.2), 0.2, randf_range(-1.2, 1.2)), j.rotation.y)
		monde.entites.replacer(bete)
	_tableau(j, {})
	if d["genre"] == "pari":
		_regler_pari(j, c)
	elif c["gagne"]:
		_recompenser(j, c)
	monde.actions.salir(j)
	var phrase := ""
	if d["genre"] == "pari":
		phrase = Textes.hasard("Maître des jeux : pari gagné") if c["gagne"] else Textes.hasard("Maître des jeux : pari perdu")
	else:
		phrase = Textes.hasard("Maître des jeux : victoire", {"nom": j.nom}) if c["gagne"] else Textes.hasard("Maître des jeux : défaite", {"nom": j.nom})
	if d["genre"] == "pari":
		monde.actions.prevenir(j, "Le maître des jeux : « %s »" % phrase)
	else:
		await get_tree().create_timer(0.8).timeout
		if is_instance_valid(j) and j.is_inside_tree() and not j.mort:
			ouvrir(j, id, phrase)


func _regler_pari(j: Joueur, c: Dictionary) -> void:
	var rendu: int = c["mise"] if c.get("nul", false) else (roundi(c["mise"] * c["cote"]) if c["gagne"] else 0)
	j.fiche["argent"] += rendu
	monde.actions.prevenir(j, "Pari %s : +%d %s." % ["remboursé" if c.get("nul", false) else "gagné", rendu, DB.MONNAIE] if rendu > 0 else "Pari perdu : -%d %s." % [c["mise"], DB.MONNAIE])


func _recompenser(j: Joueur, c: Dictionary) -> void:
	var d: Dictionary = c["defi"]
	var f := _carnet(j)
	var gain := _gain(j, d)
	var deja: bool = f["jours"].get(d["id"], -1) == monde.ciel.jour
	if d["genre"] == "sansfin":                # chaque vague rapporte un peu plus que la précédente
		gain = roundi(gain * c["score"] * (1.0 + (c["score"] - 1) * 0.12))
		f["record"] = maxi(f["record"], c["score"])
	j.fiche["argent"] += gain
	f["jours"][d["id"]] = monde.ciel.jour
	monde.actions.prevenir(j, "Récompense : +%d %s." % [gain, DB.MONNAIE])
	if deja:
		return
	var avant := rang(f["gloire"])
	f["gloire"] += d["gloire"]
	if rang(f["gloire"]) > avant:
		monde.actions.prevenir(j, "Nouveau rang dans l'arène : %s ! De nouveaux défis t'attendent." % RANGS[rang(f["gloire"])][0])


# ============================================================ Le tableau en haut de l'écran

func _tableau(j: Joueur, c: Dictionary) -> void:
	var t := ""
	if not c.is_empty():
		var d: Dictionary = c["defi"]
		var reste := maxi(ceili(_temps(d, c["lieu"]) - c["t"]), 0)
		match c["etat"]:
			"annonce": t = "%s\n%d" % [d["nom"], maxi(ceili(4.0 - c["t"]), 1)]
			"pause": t = "%s\nLa suite dans %d" % [d["nom"], maxi(ceili(3.5 - c["t"]), 1)]
			"fini": t = "%s\n%s" % [d["nom"], "Fini" if d["genre"] == "pari" else ("Victoire" if c["gagne"] else "Défaite")]
			"combat":
				match d["genre"]:
					"tir": t = "Cibles : %d / %d     Temps : %d" % [c["score"], d["nb"], reste]
					"course": t = "Feux : %d / %d     Temps : %d" % [c["score"], d["nb"], reste]
					"survie": t = "Tiens encore %d secondes" % reste
					"sansfin": t = "Vague %d     Adversaires : %d" % [c["score"] + 1, _debout(c).size()]
					"pari", "bete":
						var noms := PackedStringArray()
						for e in _debout(c, "a") + [monde.entites.liste.get(c.get("bete", 0))] + _debout(c):
							if e is Entite:
								noms.append("%s : %d %%" % [e.nom.get_slice("\n", 0), roundi(e.pv / e.pv_max * 100.0)])
						t = "     ".join(noms)
					_: t = "Adversaires : %d" % _debout(c).size() + ("     Manche %d / %d" % [c["manche"] + 1, d["manches"].size()] if d["manches"].size() > 1 else "")
		if t == c["affiche"]:
			return
		c["affiche"] = t
	if j.local:
		_afficher(t)
	else:
		_afficher.rpc_id(j.pair, t)


@rpc("authority", "call_remote", "reliable")
func _afficher(t: String) -> void:
	monde.interface.arene.tableau(t)


# ============================================================ À portée de main

func cible(p: Vector3, dir: Vector3, j: Joueur) -> Dictionary:
	if en_lice(p):
		var id := monde.colisees.fosse(p)
		var r: float = monde.colisees.lieux[id]["d"]["piste"]
		var v := monde.colisees.point(id, 0, r) - p
		if v.length() < 3.4 and dir.angle_to(v * Vector3(1, 0, 1)) < 0.8:
			return {"genre": "jeux", "id": "abandon", "texte": "Abandonner le défi"}
		return {}
	return monde.colisees.cible(p, dir, j)


func utiliser(j: Joueur, id: String) -> void:
	if id == "abandon":
		abandonner(j)
	else:
		ouvrir(j, id)
