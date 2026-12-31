class_name Inventaire
extends RefCounted
## Fonctions sur les listes de cases. Une case vaut null ou {"id": String, "n": int}.
## Une gourde entamée porte aussi "g" : les gorgées qui restent dans celle du dessus.
## Une arme ou une tenue qui a servi porte "u" : l'usure déjà subie (voir DB.SOLIDITE).
## Au-dessus du commun, elle porte "r", et un plan porte "p" : voir Rarete.

static func vide(taille: int) -> Array:
	var a := []
	a.resize(taille)
	return a


## Ajoute des objets. Renvoie ce qui n'a pas pu rentrer.
static func ajouter(cases: Array, id: String, n: int) -> int:
	var pile: int = DB.OBJETS[id]["pile"]
	for c in cases:
		if n <= 0:
			return 0
		if c != null and c["id"] == id and c["n"] < pile:
			var k := mini(n, pile - c["n"])
			c["n"] += k
			n -= k
	for i in cases.size():
		if n <= 0:
			return 0
		if cases[i] == null:
			var k := mini(n, pile)
			cases[i] = {"id": id, "n": k}
			n -= k
	return n


## Combien de ces objets peuvent encore entrer.
static func place(cases: Array, id: String) -> int:
	var pile: int = DB.OBJETS[id]["pile"]
	var t := 0
	for c in cases:
		if c == null:
			t += pile
		elif c["id"] == id:
			t += maxi(pile - c["n"], 0)
	return t


## Gorgées dans la gourde du dessus d'une case (0 si ce n'est pas une gourde pleine).
static func gorgees(c) -> int:
	var pleine: int = DB.OBJETS[c["id"]].get("gorgees", 0) if c != null else 0
	return mini(c.get("g", pleine), pleine) if c != null else 0


## Cette case porte plus qu'un nom et un nombre : à déplacer entière, jamais à recréer.
static func singuliere(c: Dictionary) -> bool:
	return c.has("g") or c.has("u") or c.has("r") or c.has("p")


## Deux cases de la même sorte se confondent dans une liste.
static func sorte(c: Dictionary) -> String:
	return "%s|%d|%s" % [c["id"], c.get("r", 0), c.get("p", "")] if c.has("r") else c["id"]


## État d'un objet, de 1 (neuf) à 0 (détruit).
static func etat(c) -> float:
	var solide: float = DB.solidite(c["id"]) * Rarete.SOLIDE[Rarete.rang(c)] if c != null else 0.0
	return clampf(1.0 - float(c.get("u", 0)) / solide, 0.0, 1.0) if solide > 0.0 else 1.0


## Ce qui part en premier quand on en prend un : le moins rare, puis le plus usé.
static func _rebut(c: Dictionary) -> float:
	return Rarete.rang(c) * 10.0 + etat(c)


## Part du prix neuf que vaut chaque objet de cette sorte, dans l'ordre où « retirer » les prend ; vide s'ils ne s'usent pas.
static func etats(cases: Array, id: String) -> Array:
	if DB.solidite(id) == 0:
		return []
	var r := cases.filter(func(c): return c != null and c["id"] == id)
	r.sort_custom(func(a, b): return _rebut(a) < _rebut(b))
	return r.map(func(c): return etat(c) * Rarete.COUT[Rarete.rang(c)])


static func compter(cases: Array, id: String) -> int:
	var t := 0
	for c in cases:
		if c != null and c["id"] == id:
			t += c["n"]
	return t


## Retire des objets, les moins rares et les plus usés d'abord. Renvoie ce qui manquait.
static func retirer(cases: Array, id: String, n: int) -> int:
	if DB.solidite(id) > 0:
		while n > 0:
			var pire := -1
			for i in cases.size():
				if cases[i] != null and cases[i]["id"] == id and (pire < 0 or _rebut(cases[i]) < _rebut(cases[pire])):
					pire = i
			if pire < 0:
				return n
			cases[pire] = null
			n -= 1
		return 0
	for i in range(cases.size() - 1, -1, -1):
		if n <= 0:
			return 0
		var c = cases[i]
		if c != null and c["id"] == id:
			var k := mini(n, c["n"])
			c["n"] -= k
			n -= k
			if c["n"] <= 0:
				cases[i] = null
	return n


static func est_vide(cases: Array) -> bool:
	return cases.all(func(c): return c == null)


## Déplace, empile ou échange deux cases. moitie = ne prendre que la moitié de la pile.
static func deplacer(de: Array, i: int, vers: Array, j: int, moitie := false) -> void:
	if i < 0 or i >= de.size() or j < 0 or j >= vers.size() or de[i] == null:
		return
	if is_same(de, vers) and i == j:
		return
	var a: Dictionary = de[i]
	var b = vers[j]
	var n: int = maxi(a["n"] / 2, 1) if moitie else a["n"]
	if b == null:
		vers[j] = {"id": a["id"], "n": n}
		if a.has("g"):          # la gourde entamée part avec ce qu'on prend
			vers[j]["g"] = a["g"]
			a.erase("g")
		for cle: String in ["u", "r", "p"]:
			if a.has(cle):
				vers[j][cle] = a[cle]
	elif b["id"] == a["id"] and DB.OBJETS[a["id"]]["pile"] > 1:
		n = clampi(DB.OBJETS[a["id"]]["pile"] - b["n"], 0, n)
		b["n"] += n
	else:
		if not moitie:
			vers[j] = a
			de[i] = b
		return
	a["n"] -= n
	if a["n"] <= 0:
		de[i] = null


## Range une case entière dans une autre liste, en empilant.
static func transferer(de: Array, i: int, vers: Array) -> void:
	if i < 0 or i >= de.size() or de[i] == null:
		return
	if singuliere(de[i]):
		var k := vers.find(null)
		if k >= 0:
			vers[k] = de[i]
			de[i] = null
		return
	var reste := ajouter(vers, de[i]["id"], de[i]["n"])
	if reste <= 0:
		de[i] = null
	else:
		de[i]["n"] = reste
