class_name Inventaire
extends RefCounted
## Fonctions sur les listes de cases. Une case vaut null ou {"id": String, "n": int}.
## Une gourde entamée porte aussi "g" : les gorgées qui restent dans celle du dessus.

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


static func compter(cases: Array, id: String) -> int:
	var t := 0
	for c in cases:
		if c != null and c["id"] == id:
			t += c["n"]
	return t


## Retire des objets. Renvoie ce qui manquait.
static func retirer(cases: Array, id: String, n: int) -> int:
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
	elif b["id"] == a["id"]:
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
	if de[i].has("g"):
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
