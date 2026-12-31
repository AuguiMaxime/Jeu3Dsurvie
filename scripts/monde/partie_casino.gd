class_name PartieCasino
extends RefCounted
## Les règles de tous les jeux du casino, sans rien d'affiché. Une partie = un joueur assis à une table.
## Seul l'hôte en crée : il tire les cartes et les dés, et ne renvoie que ce que le joueur a le droit de voir.
## Carte : un numéro de 0 à 51. Hauteur = numéro % 13 (0 pour le deux, 12 pour l'as), couleur = numéro / 13.

# Jeu : [nom, règle en une phrase]
const JEUX := {
	"machine": ["Machine à sous", "Trois symboles pareils et tu gagnes. Trois blobs : 500 fois la mise."],
	"roulette": ["Roulette", "Un numéro plein rapporte 35 fois la mise. Rouge, noir, pair, impair : autant que la mise. Sur le zéro, la maison ramasse."],
	"blackjack": ["Blackjack", "Approche-toi de 21 sans dépasser. Le croupier tire jusqu'à 17. Blackjack payé 3 pour 2."],
	"poker": ["Poker Texas Hold'em", "Deux cartes en main, cinq sur la table, trois adversaires. La meilleure main de cinq cartes prend le pot."],
	"video_poker": ["Vidéo poker", "Cinq cartes. Garde les bonnes, change les autres. Il faut au moins une paire de valets."],
	"baccara": ["Baccara", "Joueur ou banque ? Le plus proche de 9 l'emporte. L'égalité est payée 8 fois."],
	"craps": ["Craps", "Passe : 7 ou 11 gagne, 2, 3 ou 12 perd. Sinon ce total devient le point, à refaire avant le 7."],
	"sic_bo": ["Sic bo", "Trois dés sous la cloche. Petit : 4 à 10. Grand : 11 à 17. Un triple fait perdre les deux."],
	"roue": ["Roue de la fortune", "Mise sur une case. Plus elle est rare, plus elle paie."],
	"keno": ["Keno", "Coche de 1 à 8 numéros sur 40. La maison en tire 10."],
	"bataille": ["Bataille", "La plus haute carte gagne. À égalité : la guerre, ou tu reprends la moitié de ta mise."],
	"course": ["Course de blobs", "Six blobs, une ligne d'arrivée, aucune idée de ce qu'ils font là. Choisis le tien."],
}
const MINI := 5
const MAXI := 250                # par mise
const TOTAL := 1000              # sur tout un tapis

const ROUGES := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const ROUE_ROULETTE := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
# Symbole : [chances sur 100, ce que rapportent trois pareils]
const SYMBOLES := {"cerise": [30, 5], "citron": [25, 10], "trefle": [18, 25], "cloche": [13, 40], "sept": [9, 110], "blob": [5, 500]}
const DEUX_CERISES := 1
const DEUX_BLOBS := 10
const MAINS := ["Rien", "Paire", "Deux paires", "Brelan", "Suite", "Couleur", "Full", "Carré", "Quinte flush", "Quinte flush royale"]
const VIDEO := [0, 1, 2, 3, 4, 5, 8, 25, 50, 800]           # par main ; la paire seulement à partir des valets
const SOMMES := {4: 60, 5: 30, 6: 17, 7: 12, 8: 8, 9: 6, 10: 6, 11: 6, 12: 6, 13: 8, 14: 12, 15: 17, 16: 30, 17: 60}
# Case : [combien de fois sur la roue, ce qu'elle paie]
const CASES := {"1": [24, 1], "2": [15, 2], "5": [7, 5], "10": [4, 10], "20": [2, 20], "etoile": [1, 45], "blob": [1, 45]}
const KENO_NUMEROS := 40
const KENO_TIRES := 10
const KENO_MAX := 8
const COUREURS := ["Glouglou", "Patapouf", "Sprinteur", "Flaque", "Bidule", "Turbo-Blob"]
const CHANCES := [0.30, 0.22, 0.17, 0.13, 0.11, 0.07]
const MAISON := 0.9              # part des mises rendue aux parieurs de la course
const ADVERSAIRES := ["Le Muet", "Tante Rosa", "Doc Jeton", "La Veuve", "Petit Louis", "Max la Fripe", "Sœur Annette", "Le Notaire"]
const RAKE := 0.05               # part du pot gardée par la maison
const RELANCES := 3              # mises au plus par tour

var jeu := ""
var alea := RandomNumberGenerator.new()
var bourse := func() -> int: return 0            # ce que le joueur a en poche
var payer := func(_n: int) -> void: pass         # négatif : il gagne
var phase := "mise"              # mise, jeu, fini
var mise := 0                    # tout ce qu'il a engagé dans cette partie
var gain := 0                    # ce qu'on lui a rendu, mise comprise
var texte := ""
var d := {}                      # l'état propre à chaque jeu


func _init(j: String) -> void:
	jeu = j
	alea.randomize()
	if jeu == "course":
		_partants()


## Ce que le joueur demande. Un acte impossible ne change rien. Renvoie ce qu'il voit.
func agir(acte: String, arg: Variant = null) -> Dictionary:
	if phase != "jeu" and acte == "miser":
		_miser(arg)
	elif phase == "jeu":
		match jeu:
			"blackjack": _blackjack(acte)
			"poker": _poker(acte)
			"video_poker": _changer(acte, arg)
			"craps": _craps(acte)
			"bataille": _guerre(acte)
	return vue()


func en_cours() -> bool:
	return phase == "jeu"


func vue() -> Dictionary:
	var v := {"jeu": jeu, "phase": phase, "mise": mise, "gain": gain, "texte": texte}
	for c: String in d:
		if not c.begins_with("_"):
			v[c] = d[c]
	match jeu:
		"blackjack":
			if d.has("mains"):
				v["totaux"] = d["mains"].map(func(m): return total(m))
				if phase == "jeu":           # la seconde carte du croupier reste cachée
					v["croupier"] = [d["_croupier"][0], -1]
					v["total_croupier"] = total([d["_croupier"][0]])
				else:
					v["croupier"] = d["_croupier"]
					v["total_croupier"] = total(d["_croupier"])
				v["peut"] = _choix_blackjack()
		"poker":
			if d.has("_bots"):
				var montrer: bool = phase == "fini" and d.get("abattage", false)
				v["bots"] = d["_bots"].map(func(b): return {"nom": b["nom"], "couche": b["couche"], "mis": b["mis"], "dit": b["dit"], "cartes": b["cartes"] if montrer and not b["couche"] else [-1, -1], "main": MAINS[valeur(b["cartes"] + d["table"])[0]] if montrer and not b["couche"] else ""})
				v["pot"] = _pot()
				v["a_payer"] = d["_niveau"] - d["_mis"]
				v["unite"] = _unite()
				v["relancer"] = d["_niveau"] < _unite() * RELANCES
				v["main"] = MAINS[valeur(d["cartes"] + d["table"])[0]] if d["table"].size() >= 3 else ""
	return v


# ============================================================ Mises

func _bonne(n: Variant) -> bool:
	return n is int and n >= MINI and n <= MAXI


func _engager(n: int) -> bool:
	if bourse.call() < n:
		texte = "Tu n'as pas assez d'éclats."
		return false
	payer.call(n)
	mise += n
	return true


func _finir(rendu: int, t: String) -> void:
	phase = "fini"
	gain = rendu
	if rendu > 0:
		payer.call(-rendu)
	texte = t


func _tapis(arg: Variant) -> Dictionary:
	var r := {}
	if not arg is Dictionary or arg.size() > 60:
		return r
	var somme := 0
	for c: Variant in arg:
		if not c is String or not _bonne(arg[c]) or not case_valide(jeu, c):
			return {}
		r[c] = arg[c]
		somme += arg[c]
	return r if somme <= TOTAL else {}


static func case_valide(j: String, c: String) -> bool:
	match j:
		"roulette":
			if c.begins_with("n"):
				return c.substr(1).is_valid_int() and str(int(c.substr(1))) == c.substr(1) and int(c.substr(1)) in range(37)
			return c in ["rouge", "noir", "pair", "impair", "manque", "passe", "d1", "d2", "d3", "c1", "c2", "c3"]
		"baccara":
			return c in ["joueur", "banque", "egalite"]
		"craps":
			return c in ["passe", "contre", "champ", "sept"]
		"sic_bo":
			return c in ["petit", "grand", "pair", "impair", "triple"] or (c.length() == 2 and c[0] in ["f", "t"] and c[1] in "123456") or (c.begins_with("s") and SOMMES.has(int(c.substr(1))) and str(int(c.substr(1))) == c.substr(1))
		"roue":
			return CASES.has(c)
	return false


func _miser(arg: Variant) -> void:
	texte = ""
	var tapis := {}
	var n := 0
	match jeu:
		"roulette", "baccara", "craps", "sic_bo", "roue":
			tapis = _tapis(arg)
			for c: String in tapis:
				n += tapis[c]
		"keno", "course":
			if arg is Array and arg.size() == 2 and _bonne(arg[0]) and (_coches(arg[1]) if jeu == "keno" else arg[1] is int and arg[1] in range(6)):
				n = arg[0]
		_:
			n = arg if _bonne(arg) else 0
	if n <= 0:
		texte = "Mise d'abord : de %d à %d éclats." % [MINI, MAXI]
		return
	var avant := mise
	mise = 0
	if not _engager(n):
		mise = avant
		return
	gain = 0
	match jeu:
		"machine": _tirer_machine()
		"roulette": _lancer_bille(tapis)
		"blackjack": _donner_blackjack()
		"poker": _donner_poker()
		"video_poker":
			d = {"cartes": _paquet().slice(0, 5)}
			phase = "jeu"
			texte = "Choisis les cartes à garder."
		"baccara": _jouer_baccara(tapis)
		"craps":
			d = {"tapis": tapis, "point": 0, "lances": []}
			phase = "jeu"
			_craps("lancer")
		"sic_bo": _secouer(tapis)
		"roue": _tourner(tapis)
		"keno": _tirer_keno(arg[1])
		"bataille": _batailler()
		"course": _courir(arg[1])


func _de() -> int:
	return alea.randi_range(1, 6)


## Sabot de plusieurs jeux mélangés : chaque carte peut revenir.
func _carte() -> int:
	return alea.randi_range(0, 51)


func _paquet() -> Array:
	var p := range(52)
	for i in range(51, 0, -1):
		var k := alea.randi_range(0, i)
		var c: int = p[i]
		p[i] = p[k]
		p[k] = c
	return p


# ============================================================ Machine à sous

func _tirer_machine() -> void:
	var r := []
	for i in 3:
		var t := alea.randi_range(0, 99)
		for s: String in SYMBOLES:
			t -= SYMBOLES[s][0]
			if t < 0:
				r.append(s)
				break
	d = {"rouleaux": r}
	var x := paie_machine(r)
	_finir(mise * x, "Rien. Encore une ?" if x == 0 else "Trois blobs ! LE GROS LOT !" if x == 500 else "Mise rendue." if x == 1 else "Gagné : %d fois la mise !" % x)


static func paie_machine(r: Array) -> int:
	if r[0] == r[1] and r[1] == r[2]:
		return SYMBOLES[r[0]][1]
	if r.count("blob") == 2:
		return DEUX_BLOBS
	return DEUX_CERISES if r.count("cerise") == 2 else 0


# ============================================================ Roulette

func _lancer_bille(tapis: Dictionary) -> void:
	var n := alea.randi_range(0, 36)
	var rendu := 0
	for c: String in tapis:
		rendu += tapis[c] * paie_roulette(c, n)
	d = {"tapis": tapis, "numero": n, "passes": ([n] + d.get("passes", [])).slice(0, 12)}
	_finir(rendu, "%d, %s. %s" % [n, "la maison ramasse" if n == 0 else "rouge" if n in ROUGES else "noir", _bilan(rendu)])


## Ce qu'une mise de 1 rend sur ce numéro, mise comprise.
static func paie_roulette(c: String, n: int) -> int:
	if c.begins_with("n") and c != "noir":
		return 36 if int(c.substr(1)) == n else 0
	if n == 0:
		return 0
	match c:
		"rouge": return 2 * int(n in ROUGES)
		"noir": return 2 * int(not n in ROUGES)
		"pair": return 2 * int(n % 2 == 0)
		"impair": return 2 * int(n % 2 == 1)
		"manque": return 2 * int(n <= 18)
		"passe": return 2 * int(n > 18)
	if c[0] == "d":
		return 3 * int((n - 1) / 12 + 1 == int(c[1]))
	return 3 * int((n - 1) % 3 + 1 == int(c[1]))


func _bilan(rendu: int) -> String:
	return "Tu gagnes %d." % (rendu - mise) if rendu > mise else "Mise rendue." if rendu == mise else "Perdu." if rendu == 0 else "Tu récupères %d." % rendu


# ============================================================ Blackjack

static func total(m: Array) -> int:
	var t := 0
	var as_ := 0
	for c: int in m:
		var h := c % 13
		t += 11 if h == 12 else mini(h + 2, 10)
		as_ += int(h == 12)
	while t > 21 and as_ > 0:
		t -= 10
		as_ -= 1
	return t


func _donner_blackjack() -> void:
	d = {"mains": [[_carte(), _carte()]], "mises": [mise], "active": 0, "issues": [], "_croupier": [_carte(), _carte()]}
	phase = "jeu"
	texte = "À toi : tirer ou rester ?"
	if total(d["mains"][0]) == 21 or total(d["_croupier"]) == 21:
		_regler_blackjack()


func _choix_blackjack() -> Array:
	if phase != "jeu":
		return []
	var m: Array = d["mains"][d["active"]]
	var r := ["tirer", "rester"]
	var riche: bool = bourse.call() >= d["mises"][d["active"]]
	if m.size() == 2 and riche:
		r.append("doubler")
		if d["mains"].size() == 1 and total([m[0]]) == total([m[1]]):
			r.append("separer")
	return r


func _blackjack(acte: String) -> void:
	if not acte in _choix_blackjack():
		return
	var k: int = d["active"]
	var m: Array = d["mains"][k]
	match acte:
		"tirer":
			m.append(_carte())
			if total(m) >= 21:
				_main_suivante()
		"rester":
			_main_suivante()
		"doubler":
			if _engager(d["mises"][k]):
				d["mises"][k] *= 2
				m.append(_carte())
				_main_suivante()
		"separer":
			if _engager(d["mises"][0]):
				d["mises"].append(d["mises"][0])
				d["mains"] = [[m[0], _carte()], [m[1], _carte()]]
				if m[0] % 13 == 12:           # deux as : une seule carte chacun
					_regler_blackjack()
				elif total(d["mains"][0]) == 21:
					_main_suivante()


func _main_suivante() -> void:
	d["active"] += 1
	if d["active"] >= d["mains"].size():
		_regler_blackjack()
	elif total(d["mains"][d["active"]]) == 21:
		_main_suivante()


func _regler_blackjack() -> void:
	var c: Array = d["_croupier"]
	var seule: bool = d["mains"].size() == 1
	var naturel: bool = seule and d["mains"][0].size() == 2 and total(d["mains"][0]) == 21
	if not naturel and d["mains"].any(func(m): return total(m) <= 21):
		while total(c) < 17:
			c.append(_carte())
	var tc := total(c)
	var bj := c.size() == 2 and tc == 21
	var rendu := 0
	d["issues"] = []
	for i in d["mains"].size():
		var t := total(d["mains"][i])
		var m: int = d["mises"][i]
		if naturel and not bj:
			rendu += m + m * 3 / 2
			d["issues"].append("Blackjack !")
		elif t > 21:
			d["issues"].append("Trop haut")
		elif bj and not naturel:
			d["issues"].append("Perdu")
		elif tc > 21 or t > tc:
			rendu += m * 2
			d["issues"].append("Gagné")
		elif t == tc:
			rendu += m
			d["issues"].append("Égalité")
		else:
			d["issues"].append("Perdu")
	d["active"] = -1
	_finir(rendu, ("Blackjack ! " if naturel and not bj else "Blackjack du croupier. " if bj else "Le croupier dépasse. " if tc > 21 else "Croupier : %d. " % tc) + _bilan(rendu))


# ============================================================ Mains de poker

## [genre de main, départage...] des meilleures cinq cartes parmi celles-ci. À comparer avec `mieux`.
static func valeur(cartes: Array) -> Array:
	var nb := PackedInt32Array()
	nb.resize(13)
	var couleurs := [[], [], [], []]
	for c: int in cartes:
		nb[c % 13] += 1
		couleurs[c / 13].append(c % 13)
	for l: Array in couleurs:
		if l.size() >= 5:
			var q := _suite(l)
			if q >= 0:
				return [9 if q == 12 else 8, q]
	var par := {4: [], 3: [], 2: [], 1: []}
	for h in range(12, -1, -1):
		if nb[h] > 0:
			par[mini(nb[h], 4)].append(h)
	var reste := func(sauf: Array, n: int) -> Array:
		var r := []
		for h in range(12, -1, -1):
			for k in nb[h]:
				if not h in sauf and r.size() < n:
					r.append(h)
		return r
	if not par[4].is_empty():
		return [7, par[4][0]] + reste.call([par[4][0]], 1)
	if not par[3].is_empty() and (par[3].size() > 1 or not par[2].is_empty()):
		var paire: int = maxi(par[3][1] if par[3].size() > 1 else -1, par[2][0] if not par[2].is_empty() else -1)
		return [6, par[3][0], paire]
	for l: Array in couleurs:
		if l.size() >= 5:
			l.sort()
			l.reverse()
			return [5] + l.slice(0, 5)
	var toutes := []
	for h in 13:
		if nb[h] > 0:
			toutes.append(h)
	var s := _suite(toutes)
	if s >= 0:
		return [4, s]
	if not par[3].is_empty():
		return [3, par[3][0]] + reste.call([par[3][0]], 2)
	if par[2].size() > 1:
		return [2, par[2][0], par[2][1]] + reste.call([par[2][0], par[2][1]], 1)
	if par[2].size() == 1:
		return [1, par[2][0]] + reste.call([par[2][0]], 3)
	return [0] + reste.call([], 5)


## La plus haute carte d'une suite, ou -1. L'as va aussi sous le deux.
static func _suite(l: Array) -> int:
	for h in range(12, 2, -1):
		var ok := true
		for k in 5:
			var x: int = h - k
			if not (12 if x < 0 else x) in l:
				ok = false
				break
		if ok:
			return h
	return -1


## Positif si a bat b, négatif s'il perd, 0 à égalité.
static func mieux(a: Array, b: Array) -> int:
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			return a[i] - b[i]
	return 0


# ============================================================ Vidéo poker

func _changer(acte: String, arg: Variant) -> void:
	if acte != "changer" or not arg is Array:
		return
	var neuves := _paquet().filter(func(c): return not c in d["cartes"])
	var gardees := []
	for i in 5:
		if i in arg:
			gardees.append(i)
		else:
			d["cartes"][i] = neuves.pop_back()
	d["gardees"] = gardees
	var v := valeur(d["cartes"])
	var x := paie_video(v)
	d["main"] = MAINS[v[0]]
	_finir(mise * x, ("%s. " % MAINS[v[0]] if v[0] > 0 else "") + _bilan(mise * x))


static func paie_video(v: Array) -> int:
	return 0 if v[0] == 1 and v[1] < 9 else VIDEO[v[0]]


# ============================================================ Texas Hold'em

func _donner_poker() -> void:
	var p := _paquet()
	var noms := ADVERSAIRES.duplicate()
	var bots := []
	for i in 3:
		bots.append({"nom": noms.pop_at(alea.randi_range(0, noms.size() - 1)), "cartes": [p.pop_back(), p.pop_back()], "couche": false, "mis": 0, "total": mise, "dit": "", "parle": false})
	d = {"cartes": [p.pop_back(), p.pop_back()], "table": [], "_bots": bots, "_paquet": p, "_base": mise, "_niveau": 0, "_mis": 0, "_seul": false, "abattage": false}
	phase = "jeu"
	texte = "Tes deux cartes. À toi de parler."


func _unite() -> int:
	return d["_base"] * (2 if d["table"].size() >= 4 else 1)


func _pot() -> int:
	return d["_bots"].reduce(func(s, b): return s + b["total"], mise)


func _poker(acte: String) -> void:
	if not acte in ["coucher", "suivre", "relancer"]:
		return
	if acte == "coucher":
		_finir(0, "Tu te couches. Perdu : %d." % mise)
		return
	var u := _unite()
	if acte == "relancer" and d["_niveau"] < u * RELANCES:
		if bourse.call() < d["_niveau"] + u - d["_mis"]:
			texte = "Tu n'as pas de quoi relancer."
			return
		d["_niveau"] += u
	var du: int = mini(d["_niveau"] - d["_mis"], bourse.call())
	if du > 0:
		_engager(du)
		d["_mis"] += du
	if d["_mis"] < d["_niveau"]:           # il a tout mis : il regarde la fin
		d["_seul"] = true
	_tour_des_bots()


func _tour_des_bots() -> void:
	var u := _unite()
	var encore := true
	while encore:
		encore = false
		for b: Dictionary in d["_bots"]:
			if b["couche"] or (b["parle"] and b["mis"] == d["_niveau"]):
				continue
			b["parle"] = true
			var du: int = d["_niveau"] - b["mis"]
			var f := _force(b["cartes"]) + alea.randf_range(-0.07, 0.07)
			var peut: bool = d["_niveau"] < u * RELANCES and not d["_seul"]
			if du > 0 and f < 0.40 + 0.03 * d["table"].size() * float(d["_niveau"] > u):
				b["couche"] = true
				b["dit"] = "se couche"
				continue
			if peut and (f > (0.80 if du > 0 else 0.68) or (du == 0 and alea.randf() < 0.07)):
				d["_niveau"] += u
				b["dit"] = "relance" if du > 0 else "mise"
				encore = true
			else:
				b["dit"] = "suit" if du > 0 else "parole"
			b["total"] += d["_niveau"] - b["mis"]
			b["mis"] = d["_niveau"]
	if d["_bots"].all(func(b): return b["couche"]):
		_ramasser(true)
	elif d["_mis"] < d["_niveau"] and not d["_seul"]:
		texte = "On te relance : %d pour suivre." % (d["_niveau"] - d["_mis"])
	else:
		_carte_suivante()


func _carte_suivante() -> void:
	if d["table"].size() == 5:
		d["abattage"] = true
		_ramasser(false)
		return
	var p: Array = d["_paquet"]
	for k in 3 if d["table"].is_empty() else 1:
		d["table"].append(p.pop_back())
	d["_niveau"] = 0
	d["_mis"] = 0
	for b: Dictionary in d["_bots"]:
		b["mis"] = 0
		b["parle"] = false
	texte = {3: "Le flop. À toi.", 4: "Le tournant. À toi.", 5: "La rivière. À toi."}[d["table"].size()]
	if d["_seul"]:
		_carte_suivante()


## Les chances de battre une main au hasard, estimées comme un joueur moyen le ferait.
func _force(cartes: Array) -> float:
	var connues: Array = cartes + d["table"]
	var g := 0.0
	const N := 36
	for i in N:
		var vues := connues.duplicate()
		var pige := func() -> int:
			var c := _carte()
			while c in vues:
				c = _carte()
			vues.append(c)
			return c
		var autre := [pige.call(), pige.call()]
		var t: Array = d["table"].duplicate()
		while t.size() < 5:
			t.append(pige.call())
		var x := mieux(valeur(cartes + t), valeur(autre + t))
		g += 1.0 if x > 0 else 0.5 if x == 0 else 0.0
	return g / N


func _ramasser(tous_couches: bool) -> void:
	var pot := 0                     # il ne peut gagner de chacun que ce qu'il a mis lui-même
	for b: Dictionary in d["_bots"]:
		pot += mini(b["total"], mise)
	var moi := valeur(d["cartes"] + d["table"]) if not tous_couches else []
	var egaux := 1
	if not tous_couches:
		for b: Dictionary in d["_bots"]:
			if not b["couche"]:
				var x := mieux(moi, valeur(b["cartes"] + d["table"]))
				if x < 0:
					_finir(0, "%s gagne avec : %s. Perdu : %d." % [b["nom"], MAINS[valeur(b["cartes"] + d["table"])[0]].to_lower(), mise])
					return
				egaux += int(x == 0)
	var rendu: int = (pot + mise) / egaux
	rendu -= int(maxi(rendu - mise, 0) * RAKE)
	_finir(rendu, ("Tout le monde se couche. " if tous_couches else "Pot partagé. " if egaux > 1 else "%s : le pot est à toi ! " % MAINS[moi[0]]) + _bilan(rendu))


# ============================================================ Baccara

static func points(m: Array) -> int:
	var t := 0
	for c: int in m:
		t += 1 if c % 13 == 12 else (c % 13 + 2 if c % 13 < 8 else 0)
	return t % 10


func _jouer_baccara(tapis: Dictionary) -> void:
	var a := [_carte(), _carte()]
	var b := [_carte(), _carte()]
	if points(a) < 8 and points(b) < 8:
		var troisieme := -1
		if points(a) <= 5:
			a.append(_carte())
			troisieme = points([a[2]])
		var pb := points(b)
		var tire := pb <= 5 if troisieme < 0 else pb <= 2 or (pb == 3 and troisieme != 8) or (pb == 4 and troisieme in range(2, 8)) or (pb == 5 and troisieme in range(4, 8)) or (pb == 6 and troisieme in [6, 7])
		if tire:
			b.append(_carte())
	var qui: String = "joueur" if points(a) > points(b) else "banque" if points(b) > points(a) else "egalite"
	var rendu := 0
	for c: String in tapis:
		var m: int = tapis[c]
		if c == qui:
			rendu += m * 9 if c == "egalite" else m * 2 if c == "joueur" else m * 2 - ceili(m * 0.05)
		elif qui == "egalite":
			rendu += m
	d = {"tapis": tapis, "joueur": a, "banque": b, "points": [points(a), points(b)], "gagnant": qui}
	_finir(rendu, "%s, %d à %d. %s" % [{"joueur": "Le joueur gagne", "banque": "La banque gagne", "egalite": "Égalité"}[qui], maxi(points(a), points(b)), mini(points(a), points(b)), _bilan(rendu)])


# ============================================================ Dés

func _craps(acte: String) -> void:
	if acte != "lancer":
		return
	var des := [_de(), _de()]
	var s: int = des[0] + des[1]
	var t: Dictionary = d["tapis"]
	var premier: bool = d["lances"].is_empty()
	d["lances"].append(des)
	d["des"] = des
	if premier:
		d["_rendu"] = 0
		if s in [2, 3, 4, 9, 10, 11, 12]:
			d["_rendu"] += t.get("champ", 0) * (3 if s == 2 else 4 if s == 12 else 2)
		if s == 7:
			d["_rendu"] += t.get("sept", 0) * 5
	var passe := 0                   # 1 gagné, -1 perdu, 2 nul pour « contre »
	if d["point"] == 0:
		passe = 1 if s in [7, 11] else 2 if s == 12 else -1 if s in [2, 3] else 0
	else:
		passe = 1 if s == d["point"] else -1 if s == 7 else 0
	if passe == 0 and (t.has("passe") or t.has("contre")):
		var neuf: bool = d["point"] == 0
		if neuf:
			d["point"] = s
		texte = "%d. %s" % [s, "Le point est %d : refais-le avant le 7." % s if neuf else "Toujours le point %d. Relance." % d["point"]]
		return
	var rendu: int = d["_rendu"]
	if passe == 1:
		rendu += t.get("passe", 0) * 2
	elif passe == -1:
		rendu += t.get("contre", 0) * 2
	elif passe == 2:
		rendu += t.get("contre", 0)
	_finir(rendu, "%d. %s" % [s, _bilan(rendu)])


func _secouer(tapis: Dictionary) -> void:
	var des := [_de(), _de(), _de()]
	var rendu := 0
	for c: String in tapis:
		rendu += tapis[c] * paie_sic_bo(c, des)
	d = {"tapis": tapis, "des": des}
	_finir(rendu, "%d, %d et %d : %d. %s" % (des + [des[0] + des[1] + des[2], _bilan(rendu)]))


static func paie_sic_bo(c: String, des: Array) -> int:
	var s: int = des[0] + des[1] + des[2]
	var triple: bool = des[0] == des[1] and des[1] == des[2]
	match c:
		"petit": return 2 * int(not triple and s <= 10)
		"grand": return 2 * int(not triple and s >= 11)
		"pair": return 2 * int(not triple and s % 2 == 0)
		"impair": return 2 * int(not triple and s % 2 == 1)
		"triple": return 31 * int(triple)
	var n := int(c.substr(1))
	match c[0]:
		"f": return des.count(n) + 1 if n in des else 0
		"t": return 181 * int(triple and des[0] == n)
	return SOMMES[n] + 1 if s == n else 0


# ============================================================ Roue, keno, bataille, course

## Les 54 cases, dans l'ordre où elles défilent : les rares sont écartées les unes des autres.
static func cases_roue() -> Array:
	var r := []
	r.resize(54)
	for c: String in ["blob", "etoile", "20", "10", "5", "2", "1"]:
		var n: int = CASES[c][0]
		for k in n:
			var i := int((k + {"blob": 0.0, "etoile": 0.5}.get(c, 0.3)) * 54.0 / n) % 54
			while r[i] != null:
				i = (i + 1) % 54
			r[i] = c
	return r


func _tourner(tapis: Dictionary) -> void:
	var i := alea.randi_range(0, 53)
	var c: String = cases_roue()[i]
	var rendu: int = tapis.get(c, 0) * (CASES[c][1] + 1)
	d = {"tapis": tapis, "case": i, "sorti": c}
	_finir(rendu, "La roue s'arrête sur : %s. %s" % [{"blob": "le blob", "etoile": "l'étoile"}.get(c, c), _bilan(rendu)])


func _coches(l: Variant) -> bool:
	if not l is Array or l.is_empty() or l.size() > KENO_MAX:
		return false
	for i in l.size():
		if not l[i] is int or l[i] < 1 or l[i] > KENO_NUMEROS or l.find(l[i]) != i:
			return false
	return true


func _tirer_keno(coches: Array) -> void:
	var l := range(1, KENO_NUMEROS + 1)
	var tires := []
	for i in KENO_TIRES:
		tires.append(l.pop_at(alea.randi_range(0, l.size() - 1)))
	var bons := coches.filter(func(n): return n in tires).size()
	d = {"coches": coches, "tires": tires, "bons": bons}
	var rendu := int(mise * float(paie_keno(coches.size()).get(bons, 0.0)))
	_finir(rendu, "%d bon%s numéro%s sur %d. %s" % [bons, "s" if bons > 1 else "", "s" if bons > 1 else "", coches.size(), _bilan(rendu)])


static var _keno := {}

## Bons numéros -> ce que rend une mise de 1, pour n numéros cochés. La maison garde environ 8 %.
static func paie_keno(n: int) -> Dictionary:
	if not _keno.has(n):
		var c := func(a: int, b: int) -> float:
			var x := 1.0
			for i in b:
				x *= float(a - i) / (i + 1)
			return x
		var r := {}
		var debut := n / 2 + 1 if n > 2 else n
		var part := 0.92               # ce qu'il reste à rendre, du plus rare au plus courant
		for k in range(n, debut - 1, -1):
			var p: float = c.call(KENO_TIRES, k) * c.call(KENO_NUMEROS - KENO_TIRES, n - k) / c.call(KENO_NUMEROS, n)
			var x := minf(part / (k - debut + 1) / p, 2000.0)
			x = floorf(x * 5.0) / 5.0 if x < 20.0 else floorf(x / 5.0) * 5.0
			part -= x * p
			r[k] = x
		_keno[n] = r
	return _keno[n]


func _batailler() -> void:
	d = {"toi": _carte(), "croupier": _carte()}
	var x: int = d["toi"] % 13 - d["croupier"] % 13
	if x == 0:
		phase = "jeu"
		texte = "Égalité ! La guerre, ou tu reprends la moitié ?"
	else:
		_finir(mise * 2 if x > 0 else 0, "Ta carte est plus haute. " + _bilan(mise * 2) if x > 0 else "Le croupier est plus haut. Perdu.")


func _guerre(acte: String) -> void:
	if acte == "abandonner":
		_finir(mise / 2, "Tu reprends la moitié : %d." % (mise / 2))
	elif acte == "guerre":
		var m := mise
		if not _engager(m):
			return
		d["guerre"] = [d["toi"], d["croupier"]]
		d["toi"] = _carte()
		d["croupier"] = _carte()
		if d["toi"] % 13 >= d["croupier"] % 13:
			_finir(m * 3, "Tu gagnes la guerre ! " + _bilan(m * 3))
		else:
			_finir(0, "La guerre est perdue.")


func _partants() -> void:
	var p := CHANCES.duplicate()
	var r := []
	for i in 6:
		r.append(p.pop_at(alea.randi_range(0, p.size() - 1)))
	d["_chances"] = r
	d["cotes"] = r.map(func(x): return cote(x))


static func cote(p: float) -> float:
	return floorf(MAISON / p * 10.0) / 10.0


## Le gagnant est tiré selon ses chances ; les autres arrivent dans un ordre au hasard, selon les leurs.
func _courir(k: int) -> void:
	var cotes: Array = d["cotes"]
	var reste := range(6)
	var ordre := []
	while not reste.is_empty():
		var s := 0.0
		for i: int in reste:
			s += d["_chances"][i]
		var t := alea.randf() * s
		var pris: int = reste[-1]
		for i: int in reste:
			t -= d["_chances"][i]
			if t < 0.0:
				pris = i
				break
		reste.erase(pris)
		ordre.append(pris)
	_partants()
	d.merge({"choix": k, "ordre": ordre, "cote": cotes[k], "graine": alea.randi() % 100000}, true)
	var rendu := int(mise * cotes[k]) if ordre[0] == k else 0
	_finir(rendu, "%s gagne ! %s" % [COUREURS[ordre[0]], _bilan(rendu)])
