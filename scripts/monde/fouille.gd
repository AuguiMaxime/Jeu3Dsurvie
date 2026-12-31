class_name Fouille
extends Node
## Meubles, bidons, bennes et caisses du décor : tout s'ouvre, le butin revient toutes les heures.
## Une clé désigne un endroit par sa position, pas par son numéro : fonder une ville retire du décor et décale les numéros.
##   m:x:z:k   meuble k de la maison posée en x, z      d:x:z   décor
##   (les épaves de voiture sont du décor : Garage les repère, leur contenu est ici)
##   t:ville:terrain:k   meuble d'un bâtiment de ville   o:ville:k   décor d'une ville

const CASE := 16.0
const PORTEE := 1.1
const TAILLE := 8
const TAILLE_EPAVE := 12

var monde: Monde
var ouverts := {}                # clé -> instant (Monde.temps_jeu) de la fouille ; connu de tous
var _contenus := {}              # clé -> cases (hôte)
var _valeurs := {}               # clé -> valeur du contenu d'un meuble habité, pour repérer un vol
var _grille := {}                # case -> [{cle, ...}]
var _par_cle := {}
var _compte := -1                # nombre de choses rangées : la grille se refait quand il change


# ============================================================ Où sont les choses

func _ranger() -> void:
	var gen := monde.gen
	var n := gen.decors.size() + gen.batiments.size() + gen.grottes.size()
	if n == _compte:
		return
	_compte = n
	_grille.clear()
	_par_cle.clear()
	for d: Dictionary in gen.decors:
		_ranger_decor(d)
		if monde.garage.est_epave(d["modele"]):
			_par_cle[_cle_decor(d["pos"])] = {"decor": d, "epave": true}
	for g: Dictionary in gen.grottes:
		for o: Array in Paysage.traces(g):
			var t: Transform3D = o[1]
			_ranger_decor({"modele": o[0], "pos": g["pos"] + t.origin, "rot": t.basis.get_euler().y, "ech": t.basis.get_scale().x})
	for b: Dictionary in gen.batiments:
		_inscrire("m:%d:%d" % [roundi(b["pos"].x * 10.0), roundi(b["pos"].z * 10.0)], b["pos"], {"maison": b})


func _ranger_decor(d: Dictionary) -> void:
	if not Butin.decor(d["modele"]).is_empty():
		var p: Vector3 = d["pos"]
		_inscrire(_cle_decor(p), p, {"decor": d})


func _cle_decor(p: Vector3) -> String:
	return "d:%d:%d" % [roundi(p.x * 10.0), roundi(p.z * 10.0)]


## Ce qu'on propose devant une épave.
func epave(d: Dictionary) -> Dictionary:
	var cle := _cle_decor(d["pos"])
	return {"genre": "conteneur", "id": "f:" + cle, "texte": "Épave : c'est déjà fouillé" if deja(cle) else "Fouiller l'épave"}


func _inscrire(cle: String, p: Vector3, e: Dictionary) -> void:
	e["cle"] = cle
	_par_cle[cle] = e
	var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	if not _grille.has(c):
		_grille[c] = []
	_grille[c].append(e)


## [note, clé, fiche du butin] du meilleur meuble d'un bâtiment, ou rien.
func _dans_batiment(cle: String, b: Batiment, etat: String, repere: Transform3D, p: Vector3, dir: Vector3) -> Array:
	var ici := repere.affine_inverse() * p
	if absf(ici.x) > b.l / 2.0 or absf(ici.z) > b.p / 2.0:
		return []
	var r := []
	for k: int in b.presents(etat):
		var nom: String = b.meubles[k]["nom"]
		if not Butin.MEUBLES.has(nom):
			continue
		var t := repere * (b.meubles[k]["t"] as Transform3D)
		var note := _note(t, Vector3(Meubles.FICHES[nom][0], 0, Meubles.FICHES[nom][1]), p, dir, true)
		if note < (r[0] if not r.is_empty() else INF):
			r = [note, "%s:%d" % [cle, k], Butin.MEUBLES[nom]]
	return r


## Plus c'est petit, mieux c'est ; INF hors de portée. Le dos d'un meuble est contre un mur : rien par derrière.
func _note(t: Transform3D, taille: Vector3, p: Vector3, dir: Vector3, dos: bool) -> float:
	var q := t.orthonormalized().affine_inverse() * p
	var centre_z := taille.z / 2.0 if dos else 0.0
	if absf(q.y) > (1.2 if dos else 2.0) or (dos and q.z < 0.0):
		return INF
	var d := Vector2(maxf(absf(q.x) - taille.x / 2.0, 0.0), maxf(absf(q.z - centre_z) - taille.z / 2.0, 0.0)).length()
	if d > PORTEE:
		return INF
	var vers := (t.origin + t.basis.orthonormalized().z * centre_z - p) * Vector3(1, 0, 1)
	var angle := dir.angle_to(vers) if vers.length() > 0.05 else 0.0
	return d + angle * 0.6 if angle < 1.1 else INF


func _note_decor(modele: String, t: Transform3D, ech: float, p: Vector3, dir: Vector3) -> float:
	var b := Modeles.maille(modele).get_aabb()
	return _note(t * Transform3D(Basis(), b.get_center() * ech * Vector3(1, 0, 1)), b.size * ech, p, dir, false)


## Ce qu'on peut fouiller devant soi. Tourne chez le joueur, pour l'affichage.
func cible(p: Vector3, dir: Vector3, j: Joueur) -> Dictionary:
	_ranger()
	var r := [INF, "", []]
	var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	for z in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			for e: Dictionary in _grille.get(Vector2i(x, z), []):
				if e.has("maison"):
					var b: Dictionary = e["maison"]
					var m := _dans_batiment(e["cle"], Batiment.connu(b["t"]), b["etat"], _repere(b), p, dir)
					if not m.is_empty() and m[0] < r[0]:
						r = m
				else:
					var d: Dictionary = e["decor"]
					if absf(d["pos"].x - p.x) < 5.0 and absf(d["pos"].z - p.z) < 5.0:
						var note := _note_decor(d["modele"], _repere(d), d["ech"], p, dir)
						if note < r[0]:
							r = [note, e["cle"], Butin.decor(d["modele"])]
	var v := monde.ville_en(p)
	if v:
		for i in v.plan.terrains.size():
			var t: Dictionary = v.plan.terrains[i]
			if absf(v.plan.local(p).x - t["x"]) > 14.0 or absf(v.plan.local(p).y - t["z"]) > 14.0:
				continue
			var m := _dans_batiment("t:%s:%d" % [v.plan.id, i], v.batiment(i), v.etats[i][0], v.plan.repere(t), p, dir)
			if not m.is_empty() and m[0] < r[0]:
				r = m
		for k in v.plan.decor.size():
			var d: Dictionary = v.plan.decor[k]
			if d.get("retire", false) or not d["solide"] or Butin.decor(d["modele"]).is_empty():
				continue
			var ou := v.plan.monde(Vector2(d["x"], d["z"]), 0.03)
			if absf(ou.x - p.x) < 5.0 and absf(ou.z - p.z) < 5.0:
				var note := _note_decor(d["modele"], Transform3D(Basis(Vector3.UP, d["rot"]), ou), d["ech"], p, dir)
				if note < r[0]:
					r = [note, "o:%s:%d" % [v.plan.id, k], Butin.decor(d["modele"])]
	if r[1] == "":
		return {}
	var fiche: Array = r[2]
	if fiche[0] == "coffre" and not deja(r[1]):
		return monde.crochetage.usage(j, "crocheter", r[1], fiche[1], "coffre")
	var texte: String = "%s : c'est déjà fouillé" % fiche[2] if deja(r[1]) else "Fouiller " + fiche[1]
	if v and a_quelquun(r[1]) and not v.est_chez_lui(j):
		texte += " (c'est du vol)"
	return {"genre": "conteneur", "id": "f:" + r[1], "texte": texte}


static func _repere(d: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, d["rot"]), d["pos"])


## Dans un bâtiment habité d'une ville, les meubles sont à quelqu'un.
func a_quelquun(cle: String) -> bool:
	if not cle.begins_with("t:"):
		return false
	var v: Ville = monde.villes.get(cle.get_slice(":", 1))
	return v != null and v.etats[int(cle.get_slice(":", 2))][0] == "habitee"


## [fiche du butin, position], ou rien si la clé ne désigne rien.
func _trouver(cle: String) -> Array:
	_ranger()
	var m := cle.split(":")
	match m[0]:
		"d":
			if _par_cle.has(cle):
				var d: Dictionary = _par_cle[cle]["decor"]
				if _par_cle[cle].has("epave"):
					return [[Butin.epave(d["modele"]), "l'épave", "Épave"], d["pos"]]
				return [Butin.decor(d["modele"]), d["pos"]]
		"m":
			var e: Dictionary = _par_cle.get(cle.get_slice(":", 0) + ":" + cle.get_slice(":", 1) + ":" + cle.get_slice(":", 2), {})
			if m.size() == 4 and not e.is_empty():
				return _meuble(Batiment.connu(e["maison"]["t"]), e["maison"]["etat"], int(m[3]), _repere(e["maison"]))
		"t", "o":
			var v: Ville = monde.villes.get(m[1]) if m.size() > 2 else null
			if v == null or v.plan == null:
				return []
			var i := int(m[2])
			if m[0] == "o" and i >= 0 and i < v.plan.decor.size() and not v.plan.decor[i].get("retire", false):
				var d: Dictionary = v.plan.decor[i]
				var f := Butin.decor(d["modele"])
				return [f, v.plan.monde(Vector2(d["x"], d["z"]))] if not f.is_empty() else []
			if m[0] == "t" and m.size() == 4 and i >= 0 and i < v.plan.terrains.size():
				return _meuble(v.batiment(i), v.etats[i][0], int(m[3]), v.plan.repere(v.plan.terrains[i]))
	return []


func _meuble(b: Batiment, etat: String, k: int, repere: Transform3D) -> Array:
	if not k in b.presents(etat) or not Butin.MEUBLES.has(b.meubles[k]["nom"]):
		return []
	return [Butin.MEUBLES[b.meubles[k]["nom"]], repere * (b.meubles[k]["t"] as Transform3D).origin]


func titre(cle: String) -> String:
	var f := _trouver(cle)
	return f[0][2] if not f.is_empty() else ""


func deja(cle: String) -> bool:
	return ouverts.has(cle) and monde.temps_jeu < ouverts[cle] + Monde.RETOUR_LOOT


# ============================================================ Contenu (hôte)

## Cases de cet endroit si le joueur est assez près, sinon null. Ce qui restait dedans y reste.
func cases(j: Joueur, cle: String, ouvre := false) -> Variant:
	var f := _trouver(cle)
	var est_epave: bool = _par_cle.get(cle, {}).has("epave")
	if f.is_empty() or f[1].distance_to(j.global_position) > (6.5 if est_epave else 5.0):
		return null
	if f[0][0] == "coffre" and not deja(cle) and not ouvre:      # fermé à clé
		return null
	if not deja(cle):
		if not _contenus.has(cle):
			_contenus[cle] = Inventaire.vide(TAILLE_EPAVE if est_epave else TAILLE)
		for l: Array in (_mecanique(j) if est_epave else []) + Butin.tirer(f[0][0], monde.gen.milieu_en(f[1].x, f[1].z)):
			Inventaire.ajouter(_contenus[cle], l[0], l[1])
		Rarete.glisser(_contenus[cle], j.fiche, f[0][0])
		if est_epave:
			monde.actions.evenement(j, "siphonner", "", 1)
		_marquer.rpc(cle, monde.temps_jeu)
	elif not _contenus.has(cle):
		_contenus[cle] = Inventaire.vide(TAILLE)
	if not _valeurs.has(cle):
		_valeurs[cle] = valeur(_contenus[cle])
	return _contenus[cle]


## Ce que toute épave peut donner sous le capot et dans le réservoir. De l'essence à coup sûr si la quête en demande.
func _mecanique(j: Joueur) -> Array:
	var n: int = [0, 1, 1, 1, 2].pick_random()
	if j.fiche["quete"] < DB.QUETES.size() and DB.QUETES[j.fiche["quete"]]["evt"] == "siphonner":
		n = maxi(n, 1)
	var l := [["ferraille", randi_range(1, 3)]]
	if n > 0:
		l.append(["essence", n])
	if randf() < 0.14:
		l.append(["trousse_outils", 1])
	if randf() < 0.6:
		l.append(["pieces_moteur", 1])
	return l


## Un coffre fermé. S'il cède, il reste ouvert jusqu'au retour du butin, dans une heure.
func crocheter(j: Joueur, cle: String) -> void:
	var f := _trouver(cle)
	if f.is_empty() or f[0][0] != "coffre" or deja(cle) or f[1].distance_to(j.global_position) > 3.5:
		return
	var v: Ville = monde.villes[cle.get_slice(":", 1)] if a_quelquun(cle) else null
	if v and v.est_chez_lui(j):
		v = null
	if v and not v.ennemi_public(j):             # chez un habitant, être vu suffit
		v.delit(j, "vol", 0, Textes.hasard("Témoin : un coffre forcé"))
	if monde.crochetage.tenter(j, "coffre", f[1], v != null):
		cases(j, cle, true)
		monde.actions._ouvrir(j, "f:" + cle)


@rpc("authority", "call_local", "reliable")
func _marquer(cle: String, instant: float) -> void:
	ouverts[cle] = instant
	_valeurs.erase(cle)


static func valeur(c: Array) -> int:
	var n := 0
	for o in c:
		n += o["n"] * int(DB.VALEURS.get(o["id"], 5)) if o != null else 0
	return n


## Après chaque mouvement : se servir chez un habitant devant témoin, c'est voler.
func change(j: Joueur, cle: String) -> void:
	var avant: int = _valeurs.get(cle, 0)
	var apres := valeur(_contenus.get(cle, []))
	_valeurs[cle] = apres
	if apres < avant and a_quelquun(cle):
		monde.villes[cle.get_slice(":", 1)].vol(j, avant - apres)


# ============================================================ Sauvegarde et invités

func exporter() -> Dictionary:
	# Vidé il y a plus d'une heure : comme jamais fouillé
	for cle: String in ouverts.keys():
		if not deja(cle) and Inventaire.est_vide(_contenus.get(cle, [])):
			ouverts.erase(cle)
			_contenus.erase(cle)
	var pleins := {}
	for cle: String in _contenus:
		if not Inventaire.est_vide(_contenus[cle]):
			pleins[cle] = _contenus[cle]
	return {"ouverts": ouverts, "contenus": pleins}


func importer(d: Dictionary) -> void:
	ouverts = d.get("ouverts", {})
	_contenus = d.get("contenus", {})
