class_name Rarete
extends RefCounted
## Raretés des armes, des outils et des tenues, et plans qui les débloquent.
## Une case de sac porte "r" (0 à 3, absent = commun). Un plan porte en plus "p" : l'objet qu'il apprend à fabriquer.
## Un plan ramassé s'apprend aussitôt et disparaît : fiche["plans"][objet] = plus haute rareté connue, gardée pour toujours.
## Ce qui est porté garde sa rareté dans fiche["raretes"], comme l'usure.

const NOMS := ["Commun", "Rare", "Épique", "Légendaire"]
const COULEURS := [Color(0.36, 0.74, 0.32), Color(0.27, 0.55, 0.96), Color(0.68, 0.35, 0.92), Color(0.97, 0.78, 0.16)]
const FORCE := [1.0, 1.15, 1.3, 1.5]          # dégâts, coupe, minage, chaleur
const PROTEGE := [1.0, 1.08, 1.16, 1.25]      # coups arrêtés
const SOLIDE := [1.0, 1.5, 2.0, 3.0]
const COUT := [1.0, 1.5, 2.0, 3.0]            # ressources demandées, et prix de vente
const PLAN := "plan"

## Chance de trouver un plan. Fouilles : genres de Butin. Caisses : tables de DB.BUTIN_CAISSES, « boss » et « chef ».
const CHANCES := {
	"armes": 0.25, "coffre": 0.22, "police": 0.15, "bureau": 0.10, "atelier": 0.10, "camion": 0.06, "fourgon": 0.06, "caisses": 0.04, "vetements": 0.04, "chevet": 0.03, "voiture": 0.03,
	"caisse:ruine": 0.06, "caisse:camp": 0.15, "caisse:ville": 0.15, "caisse:hangar": 0.15, "caisse:nid": 0.45, "caisse:chef": 0.6, "caisse:boss": 1.0,
}
## Poids de rare, épique, légendaire ; les beaux coffres donnent mieux.
const POIDS := [78, 19, 3]
const POIDS_BEAUX := {"coffre": [55, 35, 10], "caisse:nid": [45, 40, 15], "caisse:chef": [45, 40, 15], "caisse:boss": [0, 60, 40]}
const POUR_LUI := 0.35          # chance que le plan concerne un objet qu'il a sur lui


## Existe-t-il en plusieurs raretés ?
static func concerne(id: String) -> bool:
	return id != "torche" and DB.RECETTES.has(id) and DB.solidite(id) > 0


static func rang(c) -> int:
	return clampi(c.get("r", 0), 0, NOMS.size() - 1) if c != null else 0


## La fiche de l'objet, avec les bienfaits de sa rareté.
static func fiche(id: String, r: int) -> Dictionary:
	var o: Dictionary = DB.OBJETS.get(id, {})
	if r <= 0 or o.is_empty():
		return o
	o = o.duplicate()
	for k: String in ["degats", "bois", "roche"]:
		if o.has(k):
			o[k] *= FORCE[r]
	if o.has("chaleur"):
		o["chaleur"] = roundi(o["chaleur"] * FORCE[r])
	if o.has("armure"):
		o["armure"] *= PROTEGE[r]
	return o


## Rareté de l'arme qu'il tient. Celle que prête l'arène est commune.
static func en_main(j: Joueur) -> int:
	if j.monde.arenes.combats.has(j.ident):
		return 0
	var c = j.fiche["inv"][j.fiche["main"]]
	return rang(c) if c != null and c["id"] == j.objet_main else 0


static func portee(f: Dictionary, e: String) -> Dictionary:
	return fiche(f[e], f.get("raretes", {}).get(e, 0))


static func nom(c: Dictionary) -> String:
	if c["id"] == PLAN and c.has("p"):
		return "Plan : %s (%s)" % [DB.nom_objet(c["p"]), NOMS[rang(c)].to_lower()]
	return DB.nom_objet(c["id"]) + (" (%s)" % NOMS[rang(c)].to_lower() if rang(c) > 0 else "")


## Ce que la rareté apporte, en une ligne.
static func bienfait(id: String, r: int) -> String:
	var l := []
	var o: Dictionary = DB.OBJETS[id]
	if o.get("degats", 0) > 0 or o.has("munition"):
		l.append("dégâts +%d %%" % roundi(FORCE[r] * 100.0 - 100.0))
	if o.has("armure"):
		l.append("protection +%d %%" % roundi(PROTEGE[r] * 100.0 - 100.0))
	l.append("solidité +%d %%" % roundi(SOLIDE[r] * 100.0 - 100.0))
	var t := ", ".join(l)
	return t.left(1).to_upper() + t.substr(1)


# ============================================================ Fabrication

## Plus haute rareté que ce joueur sait fabriquer.
static func connue(f: Dictionary, id: String) -> int:
	if not concerne(id):
		return 0
	return NOMS.size() - 1 if f.get("illimite", false) else int(f.get("plans", {}).get(id, 0))


## Les ressources augmentent ; un objet qui sert de pièce (le pistolet du silencieux) reste seul.
static func cout(id: String, r: int) -> Dictionary:
	var base: Dictionary = DB.RECETTES[id]["cout"]
	if r <= 0:
		return base
	var c := {}
	for o: String in base:
		c[o] = base[o] if DB.solidite(o) > 0 else ceili(base[o] * COUT[r])
	return c


## Au-dessus du commun, plus rien ne se fait à la main.
static func station(id: String, r: int) -> String:
	var s: String = DB.RECETTES[id].get("station", "")
	return "etabli" if s == "" and r > 0 else s


# ============================================================ Plans

## Apprend ce plan. Faux s'il n'apporte rien de nouveau.
static func apprendre(f: Dictionary, c: Dictionary) -> bool:
	if c["id"] != PLAN or not concerne(c.get("p", "")) or rang(c) <= f.get("plans", {}).get(c["p"], 0):
		return false
	if not f.has("plans"):
		f["plans"] = {}
	f["plans"][c["p"]] = rang(c)
	return true


## Un plan utile à ce joueur, ou null s'il connaît déjà tout.
static func tirer(f: Dictionary, source: String) -> Variant:
	var poids: Array = POIDS_BEAUX.get(source, POIDS)
	var n := randi() % int(poids[0] + poids[1] + poids[2])
	var r := 1 if n < poids[0] else (2 if n < poids[0] + poids[1] else 3)
	var su: Dictionary = f.get("plans", {})
	var tous := DB.RECETTES.keys().filter(concerne)
	var utiles := []
	for k: int in [r, 2, 3]:           # tout connu à ce rang : on monte
		utiles = tous.filter(func(o): return su.get(o, 0) < k)
		if k >= r and not utiles.is_empty():
			r = k
			break
	if utiles.is_empty():
		return null
	if randf() < POUR_LUI:
		var a_lui: Array = f["inv"].filter(func(c): return c != null).map(func(c): return c["id"])
		for e: String in DB.EMPLACEMENTS:
			a_lui.append(f[e])
		var siens := utiles.filter(func(o): return o in a_lui)
		if not siens.is_empty():
			utiles = siens
	return {"id": PLAN, "n": 1, "p": utiles.pick_random(), "r": r}


## Avec un peu de chance, ajoute un plan à ce qu'on vient de trouver.
static func glisser(cases: Array, f: Dictionary, source: String) -> void:
	var libre := cases.find(null)
	if libre >= 0 and randf() < CHANCES.get(source, 0.0):
		cases[libre] = tirer(f, source)
