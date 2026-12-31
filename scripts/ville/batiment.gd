class_name Batiment
extends RefCounted
## Un bâtiment visitable : murs, étages, escaliers, meubles, et les chemins que suivent les habitants dedans.
## Repère local : centre au sol, façade vers +Z. Tous les plans partagent la même trame :
## une allée va de la porte au couloir du fond, l'escalier longe le mur arrière, les meubles bordent les allées.

const H := 3.0          # hauteur d'un étage
const EP := 0.3         # épaisseur des murs extérieurs
const SOL := 0.05
const ESC_L := 4.2      # longueur d'un escalier
const ESC_P := 1.05     # largeur d'un escalier

## Plans. fond, gauche, droite : meubles du rez-de-chaussée ([avant, arrière] pour les deux côtés).
## etage : genre des pièces de chaque étage.
const PLANS := {
	"maison": {"nom": "Maison", "l": [9.0, 10.5], "p": [8.2, 9.2], "etages": [2, 2], "etage": "chambre", "variantes": [
		{"fond": ["cuisine"], "gauche": [["canape", "etagere_chene"], ["table_repas", "plante"]], "droite": [["commode"], []]},
		{"fond": ["cuisine"], "gauche": [["cheminee", "fauteuil"], ["table_repas"]], "droite": [["buffet"], []]},
		{"fond": ["cuisine"], "gauche": [["buffet", "canape_petit"], ["table_ronde", "table_ronde"]], "droite": [["armoire"], []]}]},
	"petite_maison": {"nom": "Petite maison", "l": [8.4, 9.4], "p": [7.6, 8.4], "etages": [1, 1], "variantes": [
		{"fond": ["cuisine", "commode", "armoire"], "gauche": [["lit_double", "chevet"], ["table_repas"]], "droite": [["poele"], []]},
		{"fond": ["armoire", "cuisine", "poele"], "gauche": [["lit", "lit", "chevet"], ["table_ronde"]], "droite": [["commode"], []]}]},
	"immeuble": {"nom": "Immeuble", "l": [12.5, 13.5], "p": [8.6, 9.2], "etages": [3, 3], "etage": "chambre", "variantes": [
		{"fond": ["cuisine", "armoire"], "gauche": [["canape", "buffet"], ["table_repas", "table_ronde"]], "droite": [["fauteuil", "commode"], ["table_ronde"]]}]},
	"mairie": {"nom": "Mairie", "l": [15.0, 15.0], "p": [11.0, 11.0], "etages": [2, 2], "etage": "bureau", "variantes": [
		{"fond": ["bibliotheque", "registre", "bibliotheque"], "gauche": [["bibliotheque", "bureau", "plante"], ["table_longue"]], "droite": [["plante", "bureau", "etagere_chene"], ["canape"]]}]},
	"taverne": {"nom": "Auberge", "l": [13.0, 13.0], "p": [10.0, 10.0], "etages": [2, 2], "etage": "chambre", "variantes": [
		{"fond": ["tonneaux", "comptoir"], "gauche": [["table_ronde", "cheminee", "table_ronde"], ["table_longue", "table_ronde"]], "droite": [["table_ronde", "table_ronde"], ["table_ronde", "table_ronde"]]}]},
	"infirmerie": {"nom": "Infirmerie", "l": [12.5, 12.5], "p": [9.0, 9.0], "etages": [1, 1], "variantes": [
		{"fond": ["etagere_acier", "etagere_acier", "bureau", "armoire", "cuisine"], "gauche": [["lit_soin", "chevet", "lit_soin", "chevet"], ["lit_soin", "lit_soin", "lit_soin"]], "droite": [["lit_soin", "chevet"], ["fauteuil", "plante"]]}]},
	"caserne": {"nom": "Caserne", "l": [13.0, 13.0], "p": [9.4, 9.4], "etages": [2, 2], "etage": "dortoir", "variantes": [
		{"fond": ["ratelier", "ratelier"], "gauche": [["ratelier", "armoire", "armoire"], ["table_longue"]], "droite": [["bureau", "armoire"], ["caisses"]]}]},
	"dortoir": {"nom": "Dortoir", "l": [13.0, 13.0], "p": [9.4, 9.4], "etages": [2, 2], "etage": "dortoir", "variantes": [
		{"fond": ["armoire", "poele", "armoire"], "gauche": [["superpose", "superpose", "superpose"], ["superpose", "superpose", "superpose"]], "droite": [["superpose", "superpose"], ["superpose", "superpose"]]}]},
	"forge": {"nom": "Forge", "l": [11.0, 11.0], "p": [9.0, 9.0], "etages": [1, 1], "large": 2.4, "variantes": [
		{"fond": ["forge", "etabli", "ratelier", "rayonnage"], "gauche": [["etabli", "etagere_haute"], ["enclume", "caisses"]], "droite": [["tonneaux"], ["enclume"]]}]},
	"entrepot": {"nom": "Grenier de la ville", "l": [14.0, 14.0], "p": [10.0, 10.0], "etages": [1, 1], "large": 2.4, "variantes": [
		{"fond": ["rayonnage", "reserve", "reserve", "reserve", "reserve", "reserve", "rayonnage"], "gauche": [["rayonnage", "rayonnage", "sacs"], ["caisses_nourriture", "sacs", "caisses"]], "droite": [["rayonnage", "sacs"], ["caisses_nourriture", "tonneaux"]]}]},
	"ecole": {"nom": "École", "l": [12.0, 12.0], "p": [9.6, 9.6], "etages": [1, 1], "variantes": [
		{"fond": ["bibliotheque", "tableau_noir", "bureau", "bibliotheque"], "gauche": [["pupitres", "pupitres", "pupitres"], ["pupitres", "pupitres", "pupitres"]], "droite": [["pupitres"], ["pupitres"]]}]},
	"boulangerie": {"nom": "Boulangerie", "l": [11.0, 11.0], "p": [9.4, 9.4], "etages": [2, 2], "etage": "chambre", "variantes": [
		{"fond": ["four_pain", "etabli"], "gauche": [["rayonnage", "sacs"], ["table_longue"]], "droite": [["etagere_haute"], ["comptoir"]]}]},
	"chapelle": {"nom": "Chapelle", "l": [12.5, 12.5], "p": [9.4, 9.4], "etages": [1, 1], "haut": 4.6, "variantes": [
		{"fond": ["bibliotheque", "autel", "bibliotheque"], "gauche": [["banc_eglise", "banc_eglise"], ["banc_eglise", "banc_eglise"]], "droite": [["banc_eglise"], ["banc_eglise"]]}]},
	"grange": {"nom": "Grange", "l": [11.5, 11.5], "p": [9.4, 9.4], "etages": [1, 1], "large": 2.6, "haut": 3.8, "variantes": [
		{"fond": ["foin", "foin", "foin", "etabli"], "gauche": [["foin", "foin"], ["sacs", "caisses_nourriture"]], "droite": [["etagere_haute"], ["foin"]]}]},
	# Bâtiments de l'éditeur. L'ordre de ce tableau donne la graine de chacun : ajouter à la fin, ne rien déplacer.
	"chalet": {"nom": "Chalet", "l": [10.8, 10.8], "p": [9.2, 9.2], "etages": [2, 2], "etage": "chambre", "variantes": [
		{"fond": ["cuisine"], "gauche": [["canape", "etagere_chene"], ["table_repas"]], "droite": [["poele"], ["commode"]]},
		{"fond": ["buffet"], "gauche": [["cheminee", "fauteuil", "fauteuil"], ["table_longue"]], "droite": [["armoire"], []]}]},
	"cabane": {"nom": "Cabane en bois", "l": [7.8, 7.8], "p": [7.4, 7.4], "etages": [1, 1], "variantes": [
		{"fond": ["lit", "poele", "armoire", "commode"], "gauche": [["table_ronde", "etagere_chene"], ["fauteuil"]], "droite": [["caisses"], []]},
		{"fond": ["etabli", "poele", "lit"], "gauche": [["etagere_haute"], ["table_ronde"]], "droite": [["commode"], []]}]},
	"pavillon": {"nom": "Pavillon", "l": [11.8, 11.8], "p": [9.0, 9.0], "etages": [1, 1], "variantes": [
		{"fond": ["cuisine", "armoire", "lit_double", "chevet"], "gauche": [["canape", "etagere_chene", "plante"], ["table_repas", "fauteuil"]], "droite": [["commode"], ["armoire"]]},
		{"fond": ["lit", "chevet", "lit", "cuisine"], "gauche": [["buffet", "canape_petit"], ["table_ronde", "table_ronde"]], "droite": [["armoire"], ["plante"]]}]},
	"villa": {"nom": "Villa moderne", "l": [15.5, 15.5], "p": [10.6, 10.6], "etages": [2, 2], "etage": "chambre", "large": 1.8, "variantes": [
		{"fond": ["cuisine", "buffet"], "gauche": [["canape", "plante", "canape_petit"], ["table_longue", "fauteuil"]], "droite": [["etagere_chene", "plante", "fauteuil"], ["table_ronde"]]}]},
	"manoir": {"nom": "Manoir", "l": [17.0, 17.0], "p": [12.0, 12.0], "etages": [3, 3], "etage": "chambre", "haut": 3.3, "large": 1.8, "variantes": [
		{"fond": ["bibliotheque", "cheminee", "bibliotheque"], "gauche": [["canape", "bibliotheque", "fauteuil"], ["table_longue", "table_longue"]], "droite": [["buffet", "fauteuil"], ["bureau"]]},
		{"fond": ["cuisine", "buffet"], "gauche": [["bibliotheque", "fauteuil", "cheminee"], ["table_longue", "table_ronde"]], "droite": [["armoire", "plante"], ["canape"]]}]},
	"ferme": {"nom": "Ferme", "l": [14.0, 14.0], "p": [9.8, 9.8], "etages": [2, 2], "etage": "chambre", "variantes": [
		{"fond": ["cuisine", "armoire"], "gauche": [["cheminee", "buffet"], ["table_longue", "sacs"]], "droite": [["etabli"], ["caisses_nourriture"]]}]},
	"maison_haute": {"nom": "Maison de ville", "l": [9.0, 9.0], "p": [9.4, 9.4], "etages": [3, 3], "etage": "chambre", "variantes": [
		{"fond": ["cuisine"], "gauche": [["canape_petit", "etagere_chene"], ["table_repas"]], "droite": [["commode"], []]},
		{"fond": ["cuisine"], "gauche": [["buffet", "fauteuil"], ["table_ronde", "plante"]], "droite": [["armoire"], []]}]},
	"hotel": {"nom": "Hôtel", "l": [16.5, 16.5], "p": [10.6, 10.6], "etages": [4, 4], "etage": "chambre", "large": 1.8, "variantes": [
		{"fond": ["comptoir"], "gauche": [["canape", "plante", "fauteuil"], ["table_ronde", "table_ronde"]], "droite": [["armoire", "plante"], ["canape_petit"]]}]},
	"epicerie": {"nom": "Supérette", "l": [13.0, 13.0], "p": [9.8, 9.8], "etages": [1, 1], "large": 1.8, "variantes": [
		{"fond": ["rayonnage", "caisses_nourriture", "rayonnage", "caisses_nourriture", "rayonnage"], "gauche": [["rayonnage", "rayonnage", "sacs"], ["rayonnage", "caisses_nourriture", "rayonnage"]], "droite": [["etagere_acier", "etagere_acier"], ["comptoir"]]}]},
	"armurerie": {"nom": "Armurerie", "l": [11.0, 11.0], "p": [9.0, 9.0], "etages": [1, 1], "variantes": [
		{"fond": ["ratelier", "ratelier", "etabli", "ratelier"], "gauche": [["ratelier", "armoire", "ratelier"], ["comptoir"]], "droite": [["caisses"], ["etagere_acier"]]}]},
	"restaurant": {"nom": "Restaurant", "l": [13.5, 13.5], "p": [10.0, 10.0], "etages": [1, 1], "large": 1.8, "variantes": [
		{"fond": ["cuisine", "etagere_acier", "comptoir", "tonneaux"], "gauche": [["table_repas", "table_repas", "plante"], ["table_ronde", "table_ronde", "table_ronde"]], "droite": [["table_ronde", "table_ronde"], ["table_repas"]]}]},
	"commissariat": {"nom": "Commissariat", "l": [14.5, 14.5], "p": [10.0, 10.0], "etages": [2, 2], "etage": "bureau", "variantes": [
		{"fond": ["ratelier", "armoire", "armoire"], "gauche": [["bureau", "etagere_acier", "bureau"], ["comptoir", "bureau"]], "droite": [["armoire", "etagere_acier"], ["bureau"]]}]},
	"hopital": {"nom": "Hôpital", "l": [17.5, 17.5], "p": [11.6, 11.6], "etages": [3, 3], "etage": "hopital", "large": 2.4, "variantes": [
		{"fond": ["etagere_acier", "armoire", "etagere_acier", "bureau"], "gauche": [["lit_soin", "chevet", "lit_soin", "chevet", "lit_soin"], ["comptoir", "canape"]], "droite": [["lit_soin", "etagere_acier", "lit_soin"], ["fauteuil", "fauteuil"]]}]},
	"bibliotheque": {"nom": "Bibliothèque municipale", "l": [14.0, 14.0], "p": [10.4, 10.4], "etages": [2, 2], "etage": "bureau", "variantes": [
		{"fond": ["bibliotheque", "bibliotheque", "bibliotheque"], "gauche": [["bibliotheque", "bibliotheque", "bibliotheque", "bibliotheque"], ["bibliotheque", "table_longue"]], "droite": [["bibliotheque", "bibliotheque"], ["bureau"]]}]},
	"bureaux": {"nom": "Immeuble de bureaux", "l": [15.0, 15.0], "p": [10.2, 10.2], "etages": [4, 4], "etage": "bureau", "large": 1.8, "variantes": [
		{"fond": ["comptoir"], "gauche": [["canape", "plante"], ["bureau", "bureau"]], "droite": [["plante", "fauteuil", "etagere_acier"], ["bureau"]]}]},
	"atelier": {"nom": "Atelier mécanique", "l": [14.0, 14.0], "p": [10.4, 10.4], "etages": [1, 1], "large": 2.9, "haut": 3.8, "variantes": [
		{"fond": ["etabli", "rayonnage", "etabli", "etagere_haute"], "gauche": [["etabli", "etagere_haute"], ["caisses", "tonneaux"]], "droite": [["etagere_acier", "tonneaux"], ["caisses"]]}]},
}
const PIECES := {
	"chambre": [["lit", "chevet", "armoire"], ["lit", "commode", "chevet"]],
	"dortoir": [["superpose", "armoire"], ["superpose", "commode"]],
	"bureau": [["bibliotheque", "bureau"], ["bureau", "etagere_chene"]],
	"hopital": [["lit", "etagere_acier", "chevet"], ["lit", "chevet", "armoire"]],
}
const LOGIS_NEUFS := ["chalet", "cabane", "pavillon", "villa", "manoir", "ferme", "maison_haute"]

## Ni feu ni réserve de la ville dans une maison vide.
const EN_VENTE := ["vente", "vendue"]        # maison à vendre ou achetée par un joueur : saine, mais vide
const ALLUMES := ["forge", "four_pain", "poele", "cheminee", "reserve", "registre"]

var type := ""
var graine := 0
var _restes: Array[int] = []
var l := 9.0
var p := 8.0
var etages := 1
var haut := H                 # hauteur d'un étage de ce bâtiment
var large := 1.1              # largeur de la porte
var style := {}
var alea := RandomNumberGenerator.new()
var fonds: Maillage         # derrière les vitres, ce qu'on voit de loin quand l'intérieur n'est pas dessiné

var murs: Array[Dictionary] = []      # {a, b, y, h, ep, ouv, ext}
var meubles: Array[Dictionary] = []   # {nom, t}
var noeuds := PackedVector3Array()    # points de passage ; 0 = dehors devant la porte, 1 = juste derrière
var liens: Array[Vector2i] = []
var places: Array[Dictionary] = []    # {genre, meuble, pos, rot, n}
var porte := Vector3.ZERO
var esc_x := 0.0
var _zc := 0.0                         # allée du couloir du fond
var _reprises: Array[Array] = []       # couloir de chaque étage : [x, noeud]


static func creer(d: Dictionary) -> Batiment:
	var b := Batiment.new()
	b._tracer(d)
	return b


static var _connus := {}


## Le même bâtiment, tracé une seule fois : pour savoir ce qu'il contient, pas pour le dessiner.
static func connu(d: Dictionary) -> Batiment:
	var cle := "%s|%d|%s|%s|%d" % [d["type"], d["graine"], d["l"], d["p"], d["etages"]]
	if not _connus.has(cle):
		_connus[cle] = creer(d)
	return _connus[cle]


## Range un petit meuble de joueur dans une maison vide : d'aplomb sur le plancher, au plus près sans entrer dans les murs. Repère du bâtiment.
func caler(t: Transform3D, demi: Vector2) -> Transform3D:
	var quart := snappedf(t.basis.get_euler().y, PI / 2)
	var d := demi if absf(sin(quart)) < 0.5 else Vector2(demi.y, demi.x)
	var o := t.origin
	var bx := l / 2 - EP - d.x - 0.03
	var bz := p / 2 - EP - d.y - 0.03
	return Transform3D(Basis(Vector3.UP, quart), Vector3(clampf(o.x, -bx, bx), y_etage(clampi(floori((o.y + 0.3) / haut), 0, etages - 1)), clampf(o.z, -bz, bz)))


## Ce qui empêche de poser là un meuble de cette taille, ou "". Repère du bâtiment.
func empeche_meuble(t: Transform3D, demi: Vector2) -> String:
	var e := floori((t.origin.y + 0.3) / haut)
	if e < 0 or e >= etages or absf(t.origin.y - y_etage(e)) > 0.2:
		return "Pose-le sur le plancher."
	var u := t.basis.x.abs()
	var v := t.basis.z.abs()
	var d := Vector2(u.x * demi.x + v.x * demi.y, u.z * demi.x + v.z * demi.y)
	var r := Rect2(Vector2(t.origin.x, t.origin.z) - d, d * 2.0)
	var dedans := Rect2(-l / 2 + EP, -p / 2 + EP, l - EP * 2, p - EP * 2)
	if not dedans.encloses(r):
		return "Il n'y a pas la place contre ce mur."
	if e == 0 and Rect2(porte.x - large / 2, p / 2 - EP - 1.1, large, 1.2).intersects(r):
		return "Tu boucherais la porte."
	if etages > 1 and Rect2(esc_x - 0.9, -p / 2 + EP, ESC_L + 1.7, ESC_P).intersects(r):
		return "Laisse l'escalier libre."
	for m in murs:
		if m["ext"] or absf(m["y"] - e * haut) > 1.0:
			continue
		var a: Vector2 = m["a"]
		var b: Vector2 = m["b"]
		if Rect2(a.min(b), (b - a).abs()).grow(m["ep"] / 2).intersects(r):
			return "Une cloison ou un passage est dans le chemin."
	return ""


## Numéros des meubles en place selon l'état. À l'abandon, il en reste une bonne partie, toujours la même.
func presents(etat: String) -> Array:
	if etat == "habitee":
		return range(meubles.size())
	if etat != "abandonnee":
		return []
	if _restes.is_empty():
		var a := RandomNumberGenerator.new()
		a.seed = hash([type, graine, "restes"])
		var r: Array[int] = []
		for k in meubles.size():
			var garde := a.randf() < (0.85 if Butin.MEUBLES.has(meubles[k]["nom"]) else 0.5)
			if garde and not meubles[k]["nom"] in ALLUMES:
				r.append(k)
		_restes = r
	return _restes


## Décale un point du sol pour ne rien poser au milieu d'un meuble.
func degager(q: Vector3, etat: String, marge := 0.55) -> Vector3:
	for essai in 40:
		var o := q + Vector3(cos(essai * 2.4), 0, sin(essai * 2.4)) * essai * 0.07
		if absf(o.x) > l / 2 - 1.0 or absf(o.z) > p / 2 - 1.0 or o.z < 0.2:
			continue
		var libre := true
		for k: int in presents(etat):
			var f: Array = Meubles.FICHES[meubles[k]["nom"]]
			var ici := (meubles[k]["t"] as Transform3D).affine_inverse() * o
			if absf(ici.y) < 1.5 and absf(ici.x) < f[0] / 2 + marge and ici.z > -marge and ici.z < f[1] + marge:
				libre = false
				break
		if libre:
			return o
	return q


func hauteur_totale() -> float:
	return etages * haut


func _tracer(d: Dictionary) -> void:
	type = d["type"]
	style = d["style"]
	graine = d["graine"]
	alea.seed = graine
	var plan: Dictionary = PLANS[type]
	l = d["l"]
	p = d["p"]
	etages = d["etages"]
	haut = plan.get("haut", H)
	large = plan.get("large", 1.1)
	var v: Dictionary = plan["variantes"][d["graine"] % plan["variantes"].size()]
	var x0 := -l / 2 + EP
	var x1 := l / 2 - EP
	var z0 := -p / 2 + EP
	var z1 := p / 2 - EP
	esc_x = x0 + 1.15
	_zc = z0 + ESC_P + 0.72
	var xp := _x_porte()
	porte = Vector3(xp, 0, p / 2)
	_noeud(Vector3(xp, SOL, p / 2 + 1.3))
	_noeud(Vector3(xp, SOL, z1 - 0.75), 0)
	_reprises.append([])
	_lier(1, _sur_couloir(0, xp))
	_murs_exterieurs(xp)
	# Rez-de-chaussée
	var debut := x0 if etages == 1 else esc_x + ESC_L + 0.35
	_bande(Vector3(debut, SOL, z0), Vector3.RIGHT, x1 - debut, v["fond"], func(q: Vector3): return _sur_couloir(0, q.x), _zc - z0)
	var za := (_zc + 0.62 + z1) / 2.0
	var coin := _noeud(Vector3(xp, SOL, za), 1)
	_lier(coin, _sur_couloir(0, xp))
	for cote: Array in [["gauche", x0, xp - 0.75], ["droite", xp + 0.75, x1]]:
		var larg: float = cote[2] - cote[1]
		var allee := {}
		var sur_allee := func(q: Vector3) -> int:
			var cle := snappedf(q.x, 0.01)
			if not allee.has(cle):
				allee[cle] = _noeud(Vector3(q.x, SOL, za), coin)
			return allee[cle]
		# Contre la façade, puis dos au couloir
		_bande(Vector3(cote[2], SOL, z1), Vector3.LEFT, larg, v[cote[0]][0], sur_allee, z1 - za)
		_bande(Vector3(cote[1], SOL, _zc + 0.62), Vector3.RIGHT, larg, v[cote[0]][1], sur_allee, za - _zc - 0.62)
	for e in range(1, etages):
		_monter(e)
		_etage(e, plan["etage"], x0, x1, z0, z1)
	_coffre()


const LOGIS := ["maison", "petite_maison", "immeuble"]

## Un peu plus d'un logis sur deux a un coffre fermé à clé, contre un mur, plutôt à l'étage. Toujours le dernier meuble :
## les numéros des autres servent de clé à la fouille.
func _coffre() -> void:
	var a := RandomNumberGenerator.new()
	a.seed = hash([type, graine, "coffre"])
	if not (type in LOGIS or type in LOGIS_NEUFS) or a.randf() > 0.6:
		return
	var f: Array = Meubles.FICHES["coffre"]
	for e in range(etages - 1, -1, -1):
		var choix := []
		var x := -l / 2 + EP + 0.55
		while x < l / 2 - EP - 0.5:
			choix.append([Vector3(x, y_etage(e), -p / 2 + EP + 0.04), 0.0])
			choix.append([Vector3(x, y_etage(e), p / 2 - EP - 0.04), PI])
			x += 0.3
		var z := -p / 2 + EP + 0.55
		while z < p / 2 - EP - 0.5:
			choix.append([Vector3(-l / 2 + EP + 0.04, y_etage(e), z), PI / 2])
			choix.append([Vector3(l / 2 - EP - 0.04, y_etage(e), z), -PI / 2])
			z += 0.3
		var debut := a.randi() % choix.size()
		for k in choix.size():
			var c: Array = choix[(debut + k) % choix.size()]
			var t := Transform3D(Basis(Vector3.UP, c[1]), c[0])
			if _place_libre(t, f, e):
				meubles.append({"nom": "coffre", "t": t})
				return


## Rien dessus ni juste devant, et personne n'y passe.
func _place_libre(t: Transform3D, f: Array, e: int) -> bool:
	if empeche_meuble(t.translated_local(Vector3(0, 0, f[1] / 2)), Vector2(f[0], f[1]) / 2) != "":
		return false
	var r := _au_sol(t, Rect2(-f[0] / 2, 0, f[0], f[1]))
	var devant := _au_sol(t, Rect2(-f[0] / 2, 0, f[0], f[1] + 0.6))
	for m: Dictionary in meubles:
		var g: Array = Meubles.FICHES[m["nom"]]
		if absf(m["t"].origin.y - y_etage(e)) < 1.0 and _au_sol(m["t"], Rect2(-g[0] / 2, 0, g[0], g[1])).grow(0.04).intersects(devant):
			return false
	var proche := INF
	for q: Vector3 in noeuds:
		if absf(q.y - y_etage(e)) < 0.5:
			proche = minf(proche, Vector2(q.x, q.z).distance_to(devant.get_center()))
	if proche > 2.4:
		return false
	for n in liens:
		var a := noeuds[n.x]
		var b := noeuds[n.y]
		if absf(a.y - y_etage(e)) > 0.5 or absf(b.y - y_etage(e)) > 0.5:
			continue
		for k in 13:
			var q := a.lerp(b, k / 12.0)
			if r.grow(0.3).has_point(Vector2(q.x, q.z)):
				return false
	return true


static func _au_sol(t: Transform3D, r: Rect2) -> Rect2:
	var a := t * Vector3(r.position.x, 0, r.position.y)
	var b := t * Vector3(r.end.x, 0, r.end.y)
	return Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z))


## La porte se place pour laisser la grande pièce à gauche.
func _x_porte() -> float:
	return l / 2 - (2.0 if l < 10.0 else (3.3 if l < 12.0 else 4.3)) - large * 0.2


func _noeud(q: Vector3, depuis := -1) -> int:
	noeuds.append(q)
	if depuis >= 0:
		_lier(noeuds.size() - 1, depuis)
	return noeuds.size() - 1


func _lier(a: int, b: int) -> void:
	if a != b and not Vector2i(a, b) in liens:
		liens.append(Vector2i(a, b))


func y_etage(e: int) -> float:
	return SOL + e * haut


## Point du couloir de l'étage e à l'abscisse x ; les points voisins sont reliés entre eux.
func _sur_couloir(e: int, x: float) -> int:
	for r: Array in _reprises[e]:
		if absf(r[0] - x) < 0.02:
			return r[1]
	var n := _noeud(Vector3(x, y_etage(e), _zc))
	var avant := []
	var apres := []
	for r: Array in _reprises[e]:
		if r[0] < x and (avant.is_empty() or r[0] > avant[0]):
			avant = r
		if r[0] > x and (apres.is_empty() or r[0] < apres[0]):
			apres = r
	if not avant.is_empty():
		_lier(n, avant[1])
	if not apres.is_empty():
		_lier(n, apres[1])
	_reprises[e].append([x, n])
	return n


## Aligne des meubles dos au mur, à partir d'un point et dans une direction ; l'avant est à droite de cette direction.
func _bande(o: Vector3, dir: Vector3, longueur: float, noms: Array, sur_allee: Callable, distance: float) -> void:
	var total := 0.0
	var garde := []
	for n: String in noms:
		if total + Meubles.FICHES[n][0] + 0.12 <= longueur and Meubles.FICHES[n][1] <= distance + (0.0 if Meubles.FICHES[n][3] == "lit" else -0.1):
			garde.append(n)
			total += Meubles.FICHES[n][0] + 0.12
	if garde.is_empty():
		return
	var jeu := (longueur - total) / garde.size()
	var x := 0.0
	var devant := dir.cross(Vector3.UP)
	var rot := atan2(devant.x, devant.z)
	for n: String in garde:
		var f: Array = Meubles.FICHES[n]
		x += jeu / 2.0 + f[0] / 2.0 + 0.06
		var t := Transform3D(Basis(Vector3.UP, rot), o + dir * x + devant * 0.03)
		meubles.append({"nom": n, "t": t})
		if f[3] != "":
			var place := {"genre": f[3], "meuble": n, "rot": rot + PI, "n": sur_allee.call(t.origin)}
			if f[3] == "lit" or f[3] == "soin":
				place["pos"] = t * Vector3(0, 0.52, 1.05)
				place["rot"] = rot
			else:
				place["pos"] = t.origin + devant * minf(f[1] + 0.32, distance)
			if n == "comptoir" and type == "taverne":          # l'aubergiste sert de l'autre côté : il fait le tour
				var tour := t * Vector3(-1.95, 0, 0.62)
				place["n"] = _noeud(tour, sur_allee.call(tour))
				place["pos"] = t * Vector3(0, 0, 0.62)
				place["rot"] = rot
			if Meubles.SIEGES.has(n):
				for siege: Array in Meubles.SIEGES[n]:
					var assis := place.duplicate()
					assis["pos"] = t * Vector3(siege[0], 0, siege[1])
					assis["rot"] = rot + siege[2]
					places.append(assis)
				x += f[0] / 2.0 + 0.06 + jeu / 2.0
				continue
			places.append(place)
			if n == "superpose" or n == "lit_double":
				var autre := place.duplicate()
				autre["pos"] = t * (Vector3(0, 1.6, 1.05) if n == "superpose" else Vector3(0.38, 0.52, 1.05))
				if n == "lit_double":
					place["pos"] = t * Vector3(-0.38, 0.52, 1.05)
				places.append(autre)
		x += f[0] / 2.0 + 0.06 + jeu / 2.0


func _monter(e: int) -> void:
	_reprises.append([])
	var ze := -p / 2 + EP + ESC_P / 2
	var bas := _noeud(Vector3(esc_x - 0.45, y_etage(e - 1), ze), _sur_couloir(e - 1, esc_x - 0.45))
	var pied := _noeud(Vector3(esc_x, y_etage(e - 1), ze), bas)
	var tete := _noeud(Vector3(esc_x + ESC_L, y_etage(e), ze), pied)
	var palier := _noeud(Vector3(esc_x + ESC_L + 0.5, y_etage(e), ze), tete)
	_lier(palier, _sur_couloir(e, esc_x + ESC_L + 0.5))


func _etage(e: int, genre: String, x0: float, x1: float, z0: float, z1: float) -> void:
	var y := y_etage(e)
	var zm := _zc + 0.62
	var nb := maxi(int((x1 - x0) / 3.9), 1)
	var larg := (x1 - x0) / nb
	var ouv := []
	for i in nb:
		var xc := x0 + (i + 0.5) * larg
		ouv.append({"x": xc - x0, "l": 1.0, "y0": 0.0, "y1": 2.15, "genre": "passage"})
		if i > 0:
			murs.append({"a": Vector2(x0 + i * larg, zm + 0.07), "b": Vector2(x0 + i * larg, z1), "y": y, "h": haut - 0.2, "ep": 0.14, "ouv": [], "ext": false})
		var seuil := _noeud(Vector3(xc, y, zm + 0.5), _sur_couloir(e, xc))
		var allee := {}
		var dernier := [seuil]
		var sur_allee := func(q: Vector3) -> int:
			var cle := snappedf(q.z, 0.01)
			if not allee.has(cle):
				allee[cle] = _noeud(Vector3(xc, y, clampf(q.z, zm + 0.5, z1 - 0.45)), dernier[0])
			return allee[cle]
		var lots: Array = PIECES[genre]
		var marge := 0.0 if i == 0 else 0.07
		var marge2 := 0.0 if i == nb - 1 else 0.07
		# Les lits se rangent en long : la tête contre le mur de façade, un de chaque côté de l'allée.
		_cote(Vector3(xc - larg / 2 + marge, y, zm + 0.1), z1 - zm - 0.1, larg / 2 - marge, true, lots[(i + e) % 2], sur_allee)
		_cote(Vector3(xc + larg / 2 - marge2, y, zm + 0.1), z1 - zm - 0.1, larg / 2 - marge2, false, lots[(i + e + 1) % 2], sur_allee)
	murs.append({"a": Vector2(x0, zm), "b": Vector2(x1, zm), "y": y, "h": haut - 0.2, "ep": 0.14, "ouv": ouv, "ext": false})


## Un côté d'une pièce : le premier meuble (lit) contre la façade, les autres contre le mur de côté.
func _cote(o: Vector3, longueur: float, distance: float, gauche: bool, noms: Array, sur_allee: Callable) -> void:
	var reste := longueur
	var suite := noms.duplicate()
	var f: Array = Meubles.FICHES[noms[0]]
	if f[3] == "lit":
		suite.pop_front()
		var x: float = o.x + (f[0] / 2 + 0.03) * (1.0 if gauche else -1.0)
		var t := Transform3D(Basis(Vector3.UP, PI), Vector3(x, o.y, o.z + longueur - 0.03))
		meubles.append({"nom": noms[0], "t": t})
		reste -= f[1] + 0.1
		var place := {"genre": "lit", "meuble": noms[0], "rot": PI, "n": sur_allee.call(t * Vector3(0, 0, 1.4)), "pos": t * Vector3(0, 0.52, 1.05)}
		places.append(place)
		if noms[0] == "superpose":
			var autre := place.duplicate()
			autre["pos"] = t * Vector3(0, 1.6, 1.05)
			places.append(autre)
	if gauche:
		_bande(o + Vector3(0, 0, reste), Vector3.FORWARD, reste, suite, sur_allee, distance - 0.45)
	else:
		_bande(o, Vector3.BACK, reste, suite, sur_allee, distance - 0.45)


func _murs_exterieurs(xp: float) -> void:
	for e in etages:
		var y := e * haut
		var bas := 0.95 if type != "chapelle" else 1.4
		var sommet := (2.25 if type != "chapelle" else 3.7) + SOL
		var fen := func(x: float, larg := 1.05) -> Dictionary: return {"x": x, "l": larg, "y0": bas + SOL, "y1": sommet, "genre": "fenetre"}
		# Façade
		var ouv := []
		if e == 0:
			ouv.append({"x": xp + l / 2, "l": large, "y0": 0.0, "y1": 2.35, "genre": "porte"})
		var nb := maxi(int(l / 2.7), 2)
		for i in nb:
			var x := (i + 0.5) * l / nb
			if e > 0 or absf(x - xp - l / 2) > large / 2 + 0.95:
				ouv.append(fen.call(x))
		murs.append(_mur(Vector2(-l / 2, p / 2 - EP / 2), Vector2(l / 2, p / 2 - EP / 2), y, ouv))
		# Arrière : pas de fenêtre dans l'escalier
		ouv = []
		for i in nb:
			var x := (i + 0.5) * l / nb          # compté depuis la droite
			var reel := l / 2 - x
			if etages == 1 or reel > esc_x + ESC_L + 0.9 or (e == etages - 1 and reel < esc_x + ESC_L - 1.0 and e > 0):
				ouv.append(fen.call(x, 0.8))
		murs.append(_mur(Vector2(l / 2, -p / 2 + EP / 2), Vector2(-l / 2, -p / 2 + EP / 2), y, ouv))
		# Côtés
		var z := p / 2          # jusqu'au bout : ils ferment les coins
		var cote := [fen.call(p / 2 - (p * 0.12), 0.8)] if e == 0 else []
		murs.append(_mur(Vector2(l / 2 - EP / 2, z), Vector2(l / 2 - EP / 2, -z), y, cote))
		cote = [fen.call(p / 2 + (p * 0.12), 0.8)] if e == 0 else []
		murs.append(_mur(Vector2(-l / 2 + EP / 2, -z), Vector2(-l / 2 + EP / 2, z), y, cote))


func _mur(a: Vector2, b: Vector2, y: float, ouv: Array) -> Dictionary:
	return {"a": a, "b": b, "y": y, "h": haut, "ep": EP, "ouv": ouv, "ext": true}


## Les battants de la porte d'entrée : [corps, sens d'ouverture]. cle : la porte se manœuvre à la main.
func battants(racine: Node3D, visible: bool, cle := "") -> Array:
	var r := []
	var nb := 2 if large > 1.5 else 1
	var larg := large / nb
	for k in nb:
		var m := Maillage.new()
		var sens := 1.0 if k == 0 else -1.0
		var mat: Array = ["bois_peint", style["volets"] if style["volets"] != null else Color(0.36, 0.25, 0.17)]
		m.boite(mat, Vector3(larg - 0.02, 2.28, 0.06), Vector3(sens * larg / 2, 1.18, 0))
		for y in [0.55, 1.65]:
			for z in [-0.035, 0.035]:
				m.boite([mat[0], mat[1].darkened(0.2)], Vector3(larg - 0.24, 0.75 if y < 1 else 0.95, 0.02), Vector3(sens * larg / 2, y, z))
		m.boite(["metal", Color(0.55, 0.45, 0.25)], Vector3(0.05, 0.05, 0.18), Vector3(sens * (larg - 0.1), 1.08, 0))
		m.boites.append([Vector3(larg, 2.3, 0.08), Transform3D(Basis(), Vector3(sens * larg / 2, 1.15, 0))])
		var corps := AnimatableBody3D.new()
		corps.sync_to_physics = false
		corps.collision_layer = 1
		corps.collision_mask = 0
		corps.set_meta("battant", true)
		if cle != "":
			corps.set_meta("porte_ville", cle)
		m.solidifier(corps)
		if visible:
			var mi := MeshInstance3D.new()
			mi.mesh = m.finir()
			mi.layers = 3
			mi.visibility_range_end = 160.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			corps.add_child(mi)
		corps.position = Vector3(porte.x - sens * large / 2, 0.04, p / 2 - EP / 2)
		racine.add_child(corps)
		r.append([corps, sens])
	return r


## Tourne les battants d'une porte {battants, angle de 0 à 1, cote}.
static func tourner(p: Dictionary) -> void:
	for b: Array in p["battants"]:
		b[0].rotation.y = b[1] * p.get("cote", 1.0) * 1.75 * ease(p["angle"], 0.6)


## Une porte fermée va s'ouvrir à l'opposé de celui qui arrive : 1 vers l'intérieur, -1 vers l'extérieur.
static func cote_libre(p: Dictionary, qui: Vector3) -> float:
	var racine: Node3D = (p["battants"][0][0] as Node3D).get_parent()
	return 1.0 if (racine.global_transform.affine_inverse() * qui).z > (p["battants"][0][0] as Node3D).position.z else -1.0


# ============================================================ Construction

## Renvoie {dehors, dedans, objets} : deux maillages avec leurs collisions, et les modèles à poser.
## etat : "habitee", "abandonnee" ou "chantier" (murs montés selon l'avancement, de 0 à 1).
func batir(etat: String, avancement := 1.0) -> Dictionary:
	alea.seed = hash([type, l, p, style["graine"]])
	var ext := Maillage.new()
	var inte := Maillage.new()
	fonds = Maillage.new()
	var objets := []
	ext.dehors = 1.0
	var limite := INF
	if etat == "chantier":
		limite = maxf(hauteur_totale() * avancement, 0.5)
	var m_ext: Array = style["mur"]
	var m_int: Array = style["interieur"]
	for m in murs:
		if m["y"] >= limite:
			continue
		var h: float = minf(m["h"], limite - m["y"])
		_batir_mur(ext if m["ext"] else inte, inte, m, h, m_ext if m["ext"] else m_int, m_int, etat)
	_batir_sols(inte, etat, limite)
	_soubassement(ext)
	if etat == "chantier":
		_echafaudage(ext, objets, limite)
	else:
		_toit(ext)
		_details(ext, objets, etat)
		if etat in EN_VENTE:
			pass          # rien que les murs : l'acheteur s'installe
		elif etat == "habitee":
			for m in meubles:
				Meubles.poser(m["nom"], m["t"], inte, objets, alea)
			_tapis(inte)
		else:
			for k: int in presents(etat):
				Meubles.poser(meubles[k]["nom"], meubles[k]["t"], inte, objets, alea)
			_gravats(inte, objets)
	return {"dehors": ext, "dedans": inte, "objets": objets, "fonds": fonds}


func _batir_mur(ext: Maillage, inte: Maillage, m: Dictionary, h: float, m_ext: Array, m_int: Array, etat: String) -> void:
	var d: Vector2 = m["b"] - m["a"]
	var long := d.length()
	d /= long
	var u := Vector3(d.x, 0, d.y)
	var n := Vector3(-d.y, 0, d.x)
	var o := Vector3(m["a"].x, m["y"], m["a"].y)
	var ep: float = m["ep"]
	var xs := [0.0, long]
	var ys := [0.0, h]
	var ouv := []
	for w: Dictionary in m["ouv"]:
		if w["y0"] >= h:
			continue
		ouv.append(w)
		xs.append_array([w["x"] - w["l"] / 2, w["x"] + w["l"] / 2])
		ys.append_array([w["y0"], minf(w["y1"], h)])
	xs.sort()
	ys.sort()
	for i in xs.size() - 1:
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		if xb - xa < 0.005:
			continue
		var depart := -1.0
		for j in ys.size() - 1:
			var ya: float = ys[j]
			var yb: float = ys[j + 1]
			var trou := false
			for w: Dictionary in ouv:
				if (xa + xb) / 2 > w["x"] - w["l"] / 2 and (xa + xb) / 2 < w["x"] + w["l"] / 2 and (ya + yb) / 2 > w["y0"] and (ya + yb) / 2 < w["y1"]:
					trou = true
			if trou:
				if depart >= 0.0:
					_pan(ext, inte, o, u, n, ep, xa, xb, depart, ya, m_ext, m_int, m["y"])
					depart = -1.0
			elif depart < 0.0:
				depart = ya
		if depart >= 0.0:
			_pan(ext, inte, o, u, n, ep, xa, xb, depart, h, m_ext, m_int, m["y"])
	# Dessus du mur, visible sur un chantier
	ext.face(m_int, o + n * ep / 2 + Vector3.UP * h, u * long, -n * ep)
	# Collisions : on ne traverse que les portes et passages
	var coupes := [0.0]
	for w: Dictionary in ouv:
		if w["genre"] != "fenetre":
			coupes.append_array([w["x"] - w["l"] / 2, w["x"] + w["l"] / 2])
			var dessus: float = h - w["y1"]
			if dessus > 0.02:
				_bloc(ext, o, u, n, w["x"] - w["l"] / 2, w["x"] + w["l"] / 2, w["y1"], h, ep)
	coupes.sort()
	coupes.append(long)
	for i in range(0, coupes.size() - 1, 2):
		_bloc(ext, o, u, n, coupes[i], coupes[i + 1], 0.0, h, ep)
	for w: Dictionary in ouv:
		_encadrer(ext, inte, w, o, u, n, ep, h, m, m_ext, etat)


func _pan(ext: Maillage, inte: Maillage, o: Vector3, u: Vector3, n: Vector3, ep: float, xa: float, xb: float, ya: float, yb: float, m_ext: Array, m_int: Array, y: float) -> void:
	ext.face(m_ext, o + u * xa + Vector3.UP * ya + n * ep / 2, u * (xb - xa), Vector3.UP * (yb - ya), Vector2(xa, ya + y))
	inte.face(m_int, o + u * xb + Vector3.UP * ya - n * ep / 2, u * (xa - xb), Vector3.UP * (yb - ya), Vector2(-xb, ya + y))


func _bloc(m: Maillage, o: Vector3, u: Vector3, n: Vector3, xa: float, xb: float, ya: float, yb: float, ep: float) -> void:
	if xb - xa > 0.01:
		m.boites.append([Vector3(xb - xa, yb - ya, ep), Transform3D(Basis(u, Vector3.UP, n), o + u * (xa + xb) / 2 + Vector3.UP * (ya + yb) / 2)])


func _encadrer(ext: Maillage, inte: Maillage, w: Dictionary, o: Vector3, u: Vector3, n: Vector3, ep: float, h: float, m: Dictionary, m_ext: Array, etat: String) -> void:
	var xa: float = w["x"] - w["l"] / 2
	var larg: float = w["l"]
	var y0: float = w["y0"]
	var y1: float = minf(w["y1"], h)
	var hh := y1 - y0
	var b := Transform3D(Basis(u, Vector3.UP, n), o + u * w["x"])
	var pierre: Array = style["pierre"] if m["ext"] else Meubles.BOIS_FONCE
	# Épaisseur du mur
	var c := ext if m["ext"] else inte
	c.face(pierre, o + u * xa + Vector3.UP * y0 + n * ep / 2, -n * ep, Vector3.UP * hh)
	c.face(pierre, o + u * (xa + larg) + Vector3.UP * y0 - n * ep / 2, n * ep, Vector3.UP * hh)
	if y1 < h:
		c.face(pierre, o + u * xa + Vector3.UP * y1 + n * ep / 2, u * larg, -n * ep)
	if w["genre"] == "fenetre":
		c.face(pierre, o + u * xa + Vector3.UP * y0 + n * ep / 2, u * larg, -n * ep)
	if w["genre"] == "passage":
		for s in [-1, 1]:
			inte.boite(pierre, Vector3(0.09, hh, ep + 0.05), Vector3(s * (larg / 2 + 0.03), y0 + hh / 2, 0), Vector3.ZERO, false, b)
		inte.boite(pierre, Vector3(larg + 0.15, 0.09, ep + 0.05), Vector3(0, y1 + 0.03, 0), Vector3.ZERO, false, b)
		return
	# Encadrement en pierre
	for s in [-1, 1]:
		ext.boite(pierre, Vector3(0.14, hh + 0.06, 0.07), Vector3(s * (larg / 2 + 0.06), y0 + hh / 2, ep / 2 + 0.015), Vector3.ZERO, false, b)
	ext.boite(pierre, Vector3(larg + 0.36, 0.18, 0.1), Vector3(0, y1 + 0.08, ep / 2 + 0.02), Vector3.ZERO, false, b)
	if ext != inte:
		fonds.face(["uni", Color(0.045, 0.05, 0.055)], b * Vector3(-larg / 2, y0, -0.06), u * larg, Vector3.UP * hh)
	if w["genre"] == "porte":
		return
	ext.boite(pierre, Vector3(larg + 0.34, 0.08, 0.2), Vector3(0, y0 - 0.03, ep / 2 + 0.05), Vector3.ZERO, false, b)
	if etat == "chantier":
		return
	var bois: Array = style["bois"]
	for s in [-1, 1]:
		ext.boite(bois, Vector3(0.07, hh, 0.07), Vector3(s * (larg / 2 - 0.035), y0 + hh / 2, 0), Vector3.ZERO, false, b)
		ext.boite(bois, Vector3(larg, 0.07, 0.07), Vector3(0, y0 + hh / 2 + s * (hh / 2 - 0.035), 0), Vector3.ZERO, false, b)
	ext.boite(bois, Vector3(0.05, hh, 0.055), Vector3(0, y0 + hh / 2, 0), Vector3.ZERO, false, b)
	for k in [0.36, 0.7]:
		ext.boite(bois, Vector3(larg, 0.035, 0.045), Vector3(0, y0 + hh * k, 0), Vector3.ZERO, false, b)
	if etat == "abandonnee" or alea.randf() < 0.08:
		for k in 4:
			ext.boite(["bois", Color(0.75, 0.62, 0.48)], Vector3(larg + 0.3, 0.17, 0.035), Vector3(alea.randf_range(-0.05, 0.05), y0 + 0.15 + k * hh * 0.26, ep / 2 + 0.05), Vector3(0, 0, alea.randf_range(-0.12, 0.12)), false, b)
	else:
		var o2 := b * Vector3(-larg / 2, y0, 0)
		ext.face(["vitre"], o2, u * larg, Vector3.UP * hh)
		if style["volets"] != null and larg > 0.9:
			for s in [-1, 1]:
				var v := b * Transform3D(Basis(Vector3.UP, s * -alea.randf_range(0.02, 0.22)), Vector3(s * (larg / 2 + 0.13), y0 + hh / 2, ep / 2 + 0.07))
				var mv: Array = ["bois_peint", style["volets"]]
				ext.boite(mv, Vector3(larg / 2, hh, 0.035), Vector3(s * larg / 4, 0, 0), Vector3.ZERO, false, v)
				for k in [-0.36, 0.36]:
					ext.boite(mv, Vector3(larg / 2 - 0.06, 0.09, 0.03), Vector3(s * larg / 4, hh * k, 0.03), Vector3.ZERO, false, v)


func _batir_sols(m: Maillage, etat: String, limite: float) -> void:
	var x0 := -l / 2 + EP
	var x1 := l / 2 - EP
	var z0 := -p / 2 + EP
	var z1 := p / 2 - EP
	var trou0 := esc_x + 0.95
	var trou1 := esc_x + ESC_L
	for e in etages + 1:
		var y := SOL + e * haut
		if e > 0 and y > limite:
			break
		var plafond := e == etages
		if etat == "chantier" and plafond:
			break
		var mat: Array = style["sol"] if e == 0 else ["parquet", Color(0.72, 0.62, 0.54)]
		var rects := [Rect2(x0, z0, x1 - x0, z1 - z0)]
		if e > 0 and not plafond:
			var zt := z0 + ESC_P
			rects = [Rect2(x0, zt, x1 - x0, z1 - zt), Rect2(x0, z0, trou0 - x0, ESC_P), Rect2(trou1, z0, x1 - trou1, ESC_P)]
		for r: Rect2 in rects:
			if not plafond:
				m.face(mat, Vector3(r.position.x, y, r.end.y), Vector3(r.size.x, 0, 0), Vector3(0, 0, -r.size.y), Vector2(r.position.x, r.end.y))
			var ep := 0.2 if e > 0 else 0.6
			if e > 0:
				m.face(["enduit", Color(0.66, 0.62, 0.55)], Vector3(r.position.x, y - ep, r.position.y), Vector3(r.size.x, 0, 0), Vector3(0, 0, r.size.y))
			m.boites.append([Vector3(r.size.x, ep, r.size.y), Transform3D(Basis(), Vector3(r.get_center().x, y - ep / 2, r.get_center().y))])
		if e > 0:
			# Poutres apparentes
			var nb := int((x1 - x0) / 1.5)
			for i in nb:
				var x := x0 + (i + 0.5) * (x1 - x0) / nb
				var za := z0 + ESC_P if not plafond and x > trou0 - 0.1 and x < trou1 + 0.1 else z0
				m.boite(Meubles.BOIS_FONCE, Vector3(0.14, 0.14, z1 - za), Vector3(x, y - 0.26, (z1 + za) / 2))
		if e > 0 and not plafond:
			_escalier(m, e - 1, z0)
			# Bords de la trémie et garde-corps
			var zt := z0 + ESC_P
			m.face(Meubles.BOIS_FONCE, Vector3(trou1, y - 0.2, zt), Vector3(trou0 - trou1, 0, 0), Vector3(0, 0.2, 0))
			m.face(Meubles.BOIS_FONCE, Vector3(trou0, y - 0.2, zt), Vector3(0, 0, z0 - zt), Vector3(0, 0.2, 0))
			for k in 8:
				m.boite(Meubles.BOIS, Vector3(0.05, 0.95, 0.05), Vector3(lerpf(trou0, trou1, k / 7.0), y + 0.47, zt + 0.04))
			m.boite(Meubles.BOIS, Vector3(trou1 - trou0 + 0.08, 0.06, 0.09), Vector3((trou0 + trou1) / 2, y + 0.97, zt + 0.04))
			m.boites.append([Vector3(trou1 - trou0, 1.0, 0.08), Transform3D(Basis(), Vector3((trou0 + trou1) / 2, y + 0.5, zt + 0.04))])
			m.boite(Meubles.BOIS, Vector3(0.07, 0.06, ESC_P), Vector3(trou0 - 0.03, y + 0.97, z0 + ESC_P / 2))
			m.boites.append([Vector3(0.08, 1.0, ESC_P), Transform3D(Basis(), Vector3(trou0 - 0.04, y + 0.5, z0 + ESC_P / 2))])


func _escalier(m: Maillage, e: int, z0: float) -> void:
	var y := y_etage(e)
	var n := 15
	var z := z0 + ESC_P / 2
	for i in n:
		m.boite(Meubles.BOIS, Vector3(ESC_L / n + 0.03, 0.045, ESC_P - 0.04), Vector3(esc_x + (i + 0.5) * ESC_L / n, y + (i + 1) * haut / n - 0.02, z))
		m.boite(Meubles.BOIS_FONCE, Vector3(0.02, haut / n, ESC_P - 0.06), Vector3(esc_x + i * ESC_L / n + 0.02, y + (i + 0.5) * haut / n - 0.02, z))
	var long := Vector2(ESC_L, haut).length()
	var a := atan2(haut, ESC_L)
	m.boite(Meubles.BOIS_FONCE, Vector3(long, 0.28, 0.05), Vector3(esc_x + ESC_L / 2, y + haut / 2 - 0.05, z0 + ESC_P), Vector3(0, 0, a))
	m.boites.append([Vector3(long, 0.14, ESC_P), Transform3D(Basis(Vector3.BACK, a), Vector3(esc_x + ESC_L / 2, y + haut / 2, z) - Basis(Vector3.BACK, a) * Vector3(0, 0.07, 0))])
	# On ne passe pas à travers le côté de l'escalier
	for i in range(1, 5):
		var h := i * haut / 5
		m.boites.append([Vector3(ESC_L / 5, h, 0.06), Transform3D(Basis(), Vector3(esc_x + (i + 0.5) * ESC_L / 5, y + h / 2, z0 + ESC_P))])


func _soubassement(m: Maillage) -> void:
	var pierre: Array = style["pierre"]
	var xg := porte.x - large / 2 - 0.14
	var xd := porte.x + large / 2 + 0.14
	for s: Array in [[Vector3(xg + l / 2, 0.55, 0.08), Vector3((xg - l / 2) / 2, 0.27, p / 2 + 0.02)], [Vector3(l / 2 - xd, 0.55, 0.08), Vector3((xd + l / 2) / 2, 0.27, p / 2 + 0.02)],
		[Vector3(l + 0.12, 0.55, 0.08), Vector3(0, 0.27, -p / 2 - 0.02)], [Vector3(0.08, 0.55, p + 0.12), Vector3(l / 2 + 0.02, 0.27, 0)], [Vector3(0.08, 0.55, p + 0.12), Vector3(-l / 2 - 0.02, 0.27, 0)]]:
		m.boite(pierre, s[0], s[1])


## Toit en terrasse, bordé d'un muret.
func _terrasse(m: Maillage) -> void:
	var y := hauteur_totale() + SOL
	m.boite(["beton_sol", Color(0.60, 0.60, 0.58)], Vector3(l, 0.3, p), Vector3(0, y + 0.15, 0), Vector3.ZERO, true)
	for s in [-1, 1]:
		for c: Array in [[Vector3(l + 0.12, 0.85, 0.24), Vector3(0, y + 0.42, s * (p / 2 - 0.06))], [Vector3(0.24, 0.85, p - 0.24), Vector3(s * (l / 2 - 0.06), y + 0.42, 0)]]:
			m.boite(style["mur"], c[0], c[1], Vector3.ZERO, true)
			m.boite(style["pierre"], c[0] * Vector3(1, 0, 1) + Vector3(0.1, 0.1, 0.1), c[1] + Vector3.UP * 0.46)
	for k in 1 + int(l > 14.0):         # climatiseurs
		var ou := Vector3(l * (0.27 - k * 0.5), y + 0.75, -p * 0.2)
		m.boite(["metal", Color(0.50, 0.52, 0.53)], Vector3(1.5, 0.9, 1.0), ou, Vector3.ZERO, true)
		m.boite(["metal", Color(0.18, 0.19, 0.20)], Vector3(1.3, 0.6, 0.04), ou + Vector3(0, 0, 0.51))


func _toit(m: Maillage) -> void:
	if style.get("plat", false):
		_terrasse(m)
		return
	var y := hauteur_totale() + SOL
	var mat: Array = style["toit"]
	var dp := 0.45
	var pente: float = style["pente"]
	var hf := (p / 2 + dp) * pente
	var L := l / 2 + (0.35 if style["croupe"] == 0.0 else dp)
	var P := p / 2 + dp
	var yb := y - dp * pente * 0.6
	var r: float = style["croupe"] * P          # recul du faîte aux deux bouts
	var a := Vector3(-L, yb, P)
	var b := Vector3(L, yb, P)
	var c := Vector3(L, yb, -P)
	var d := Vector3(-L, yb, -P)
	var f1 := Vector3(-L + r, yb + hf, 0)
	var f2 := Vector3(L - r, yb + hf, 0)
	m.polygone(mat, [a, b, f2, f1])
	m.polygone(mat, [c, d, f1, f2])
	var dessous := Meubles.BOIS_FONCE
	if r > 0.0:
		m.polygone(mat, [b, c, f2])
		m.polygone(mat, [d, a, f1])
	else:
		# Pignons, et épaisseur des rives
		for s in [-1, 1]:
			var x: float = s * (l / 2 - 0.02)
			var g := Vector3(x, y - 0.25, s * p / 2)
			var h := Vector3(x, y - 0.25, -s * p / 2)
			m.polygone(style["mur"], [g, h, Vector3(x, y - 0.25 + p / 2 * pente + 0.18, 0)])
			var ang := atan(pente)
			var long := Vector2(P, hf).length()
			for c2 in [-1, 1]:
				m.boite(dessous, Vector3(0.05, 0.2, long), Vector3(s * L, yb + hf / 2 - 0.06, c2 * P / 2), Vector3(c2 * ang, 0, 0))
	for k in [[a, b], [c, d]] + ([[b, c], [d, a]] if r > 0.0 else []):
		var u: Vector3 = k[1] - k[0]
		m.face(dessous, k[0] - Vector3.UP * 0.18, u, Vector3.UP * 0.18)
	var bas := Vector3.UP * 0.18
	if r > 0.0:
		m.polygone(dessous, [d - bas, c - bas, b - bas, a - bas])
	else:
		# Sous le débord, on voit les voliges
		var e := Vector3.UP * 0.05
		m.polygone(dessous, [f1 - e, f2 - e, b - e, a - e])
		m.polygone(dessous, [f2 - e, f1 - e, d - e, c - e])
	m.boite(mat, Vector3((f2 - f1).length() + 0.1, 0.14, 0.26), (f1 + f2) / 2)
	# Gouttière et corniche
	for s in [-1, 1]:
		m.boite(["metal", Color(0.30, 0.31, 0.30)], Vector3(L * 2, 0.1, 0.12), Vector3(0, yb - 0.02, s * (P + 0.05)))
		m.boite(style["pierre"], Vector3(l + 0.1, 0.18, 0.12), Vector3(0, y - 0.34, s * (p / 2 + 0.03)))
	var angle := atan2(hf, P)
	for s in [-1, 1]:
		m.boites.append([Vector3(L * 2, 0.2, Vector2(P, hf).length()), Transform3D(Basis(Vector3.RIGHT, s * angle), Vector3(0, yb + hf / 2 - 0.1, s * P / 2))])
	# Cheminées
	for k: float in style["cheminees"]:
		var xk := l * k
		m.boite(["brique", Color(0.72, 0.66, 0.62)], Vector3(0.75, 1.9, 0.6), Vector3(xk, y + hf * 0.72, -p * 0.16), Vector3.ZERO, true)
		m.boite(style["pierre"], Vector3(0.9, 0.1, 0.75), Vector3(xk, y + hf * 0.72 + 0.95, -p * 0.16))
		for s in [-0.17, 0.17]:
			m.cylindre(["terre_cuite", Color(0.62, 0.33, 0.22)], 0.1, 0.35, Vector3(xk + s, y + hf * 0.72 + 1.0, -p * 0.16), false, 8)


func _details(m: Maillage, objets: Array, etat: String) -> void:
	var y := hauteur_totale() + SOL
	var bois := Meubles.BOIS_FONCE
	# Tuyau de descente
	m.cylindre(["metal", Color(0.28, 0.29, 0.28)], 0.05, y - 0.3, Vector3(-l / 2 + 0.25, 0, p / 2 + 0.09), false, 7)
	if etages > 1:
		m.boite(style["pierre"], Vector3(l + 0.06, 0.12, 0.08), Vector3(0, haut - 0.02, p / 2 + 0.02))
	if etat == "abandonnee":
		return
	# Lanterne près de la porte
	m.boite(["metal", Color(0.15, 0.15, 0.15)], Vector3(0.05, 0.05, 0.3), Vector3(porte.x + large / 2 + 0.4, 2.35, p / 2 + 0.15))
	m.boite(["braise", Color(1.0, 0.72, 0.36)], Vector3(0.13, 0.18, 0.13), Vector3(porte.x + large / 2 + 0.4, 2.2, p / 2 + 0.28))
	match type:
		"maison", "petite_maison", "boulangerie":
			if alea.randf() < 0.65:
				objets.append(["mobilier/bac_fleurs", Transform3D(Basis(), Vector3(porte.x - large / 2 - 1.25, 0.03, p / 2 + 0.36))])
		"mairie":
			# Fronton, horloge et drapeau
			m.polygone(style["pierre"], [Vector3(porte.x - 2.6, y - 0.1, p / 2 + 0.12), Vector3(porte.x + 2.6, y - 0.1, p / 2 + 0.12), Vector3(porte.x, y + 2.0, p / 2 + 0.12)])
			m.polygone(style["toit"], [Vector3(porte.x + 2.9, y - 0.2, p / 2 + 0.25), Vector3(porte.x + 2.9, y - 0.2, -0.5), Vector3(porte.x, y + 2.2, -0.5), Vector3(porte.x, y + 2.2, p / 2 + 0.25)])
			m.polygone(style["toit"], [Vector3(porte.x - 2.9, y - 0.2, -0.5), Vector3(porte.x - 2.9, y - 0.2, p / 2 + 0.25), Vector3(porte.x, y + 2.2, p / 2 + 0.25), Vector3(porte.x, y + 2.2, -0.5)])
			for k in 12:
				m.boite(["uni", Color(0.1, 0.1, 0.1)], Vector3(0.05, 0.12, 0.02), Vector3(porte.x, y + 0.75, p / 2 + 0.17) + Vector3(sin(k * TAU / 12), cos(k * TAU / 12), 0) * 0.45, Vector3(0, 0, -k * TAU / 12))
			for f in [[0.33, 0.9, 0.06], [0.42, 2.4, 0.04]]:
				m.boite(["uni", Color(0.1, 0.1, 0.1)], Vector3(f[2], f[0], 0.02), Vector3(porte.x, y + 0.75, p / 2 + 0.18) + Vector3(sin(f[1]), cos(f[1]), 0) * f[0] / 2, Vector3(0, 0, -f[1]))
			for s in [-1, 1]:
				m.cylindre(style["pierre"], 0.2, haut - 0.25, Vector3(porte.x + s * 1.35, 0, p / 2 + 1.0), true, 12, 0.17)
			m.boite(style["pierre"], Vector3(3.4, 0.22, 1.35), Vector3(porte.x, haut - 0.14, p / 2 + 0.6))
			m.cylindre(["metal", Color(0.4, 0.4, 0.4)], 0.04, 3.0, Vector3(porte.x, y + 2.0, p / 2 - 0.1), false, 6)
			m.boite(["tissu", Color(0.62, 0.36, 0.12)], Vector3(1.3, 0.8, 0.02), Vector3(porte.x + 0.7, y + 4.5, p / 2 - 0.1), Vector3(0, 0.12, -0.05))
		"chapelle":
			var cx := -l / 2 + 1.9
			for s in [-1, 1]:
				m.boite(style["mur"], Vector3(2.6, 3.6, 0.25), Vector3(cx, y + 2.6, s * 1.2))
				m.boite(style["mur"], Vector3(0.25, 3.6, 2.2), Vector3(cx + s * 1.2, y + 2.6, 0))
				m.boite(["uni", Color(0.05, 0.05, 0.05)], Vector3(0.9, 1.4, 0.05), Vector3(cx, y + 3.2, s * 1.33))
			var ch := y + 4.4
			for k in 4:
				var b2 := Basis(Vector3.UP, k * PI / 2)
				m.polygone(style["toit"], [Vector3(cx, ch, 0) + b2 * Vector3(-1.6, 0, 1.6), Vector3(cx, ch, 0) + b2 * Vector3(1.6, 0, 1.6), Vector3(cx, ch + 3.6, 0)])
			m.boite(bois, Vector3(0.1, 1.3, 0.1), Vector3(cx, ch + 4.1, 0))
			m.boite(bois, Vector3(0.75, 0.1, 0.1), Vector3(cx, ch + 4.3, 0))
		"taverne", "infirmerie", "forge", "ecole", "caserne", "entrepot", "grange", "dortoir":
			m.boite(["metal", Color(0.15, 0.15, 0.15)], Vector3(0.06, 0.06, 1.1), Vector3(porte.x - large / 2 - 0.6, 3.0, p / 2 + 0.55))
			if type == "infirmerie":
				m.boite(["bois_peint", Color(0.85, 0.83, 0.76)], Vector3(0.06, 0.8, 0.8), Vector3(porte.x - large / 2 - 0.6, 2.5, p / 2 + 0.65))
				for r in [Vector3(0.08, 0.55, 0.17), Vector3(0.08, 0.17, 0.55)]:
					m.boite(["bois_peint", Color(0.62, 0.12, 0.10)], r, Vector3(porte.x - large / 2 - 0.6, 2.5, p / 2 + 0.65))
			else:
				m.boite(["bois_peint", style["enseigne"]], Vector3(0.06, 0.6, 0.85), Vector3(porte.x - large / 2 - 0.6, 2.6, p / 2 + 0.65))
		_:
			_devanture(m, objets)
	if type in ["taverne", "entrepot", "grange"]:
		objets.append(["ville/tonneau", Transform3D(Basis(), Vector3(l / 2 - 0.9, 0.03, p / 2 + 0.7))])
		objets.append(["ville/caisses" if type != "taverne" else "ville/tonneau", Transform3D(Basis(Vector3.UP, 0.4), Vector3(-l / 2 + 1.2, 0.03, p / 2 + 0.85))])


## Ce qui distingue de dehors les bâtiments de l'éditeur : auvent, colonnes, balcon, store ou enseigne.
func _devanture(m: Maillage, objets: Array) -> void:
	var f := p / 2          # la façade
	var bois: Array = style["bois"]
	match type:
		"chalet", "cabane", "ferme", "pavillon":
			var a := -l / 2 if type in ["chalet", "cabane"] else porte.x - 1.7
			var b := l / 2 if type in ["chalet", "cabane"] else minf(porte.x + 1.7, l / 2)
			var large2 := b - a
			var fond := 1.7
			var mil := (a + b) / 2
			m.boite(["planches", Color(0.80, 0.70, 0.58)], Vector3(large2, 0.12, fond), Vector3(mil, -0.02, f + fond / 2), Vector3.ZERO, true)
			m.boite(style["toit"] if type != "cabane" else ["planches", Color(0.62, 0.52, 0.42)], Vector3(large2 + 0.4, 0.09, fond + 0.45), Vector3(mil, 2.63, f + fond / 2 + 0.1), Vector3(0.16, 0, 0))
			for k in 4 if large2 > 5.0 else 2:
				var x := lerpf(a + 0.12, b - 0.12, k / (3.0 if large2 > 5.0 else 1.0))
				m.boite(bois, Vector3(0.15, 2.45, 0.15), Vector3(x, 1.25, f + fond - 0.12), Vector3.ZERO, true)
			if large2 > 5.0:          # garde-corps, ouvert devant la porte
				for c: Array in [[a + 0.12, porte.x - 0.95], [porte.x + 0.95, b - 0.12]]:
					if c[1] - c[0] < 0.3:
						continue
					for y in [0.5, 0.92]:
						m.boite(bois, Vector3(c[1] - c[0], 0.07, 0.07), Vector3((c[0] + c[1]) / 2, y, f + fond - 0.12), Vector3.ZERO, y > 0.8)
			if type == "chalet":      # balcon de l'étage, pour l'œil
				m.boite(["planches", Color(0.72, 0.60, 0.46)], Vector3(l * 0.7, 0.1, 0.9), Vector3(0, haut + 0.08, f + 0.45))
				for y in [0.45, 0.9]:
					m.boite(bois, Vector3(l * 0.7, 0.16, 0.05), Vector3(0, haut + y, f + 0.88))
				for k in 9:
					m.boite(bois, Vector3(0.09, 0.9, 0.05), Vector3((k / 8.0 - 0.5) * l * 0.68, haut + 0.5, f + 0.86))
			if type == "ferme":
				objets.append(["ville/tonneau", Transform3D(Basis(), Vector3(-l / 2 + 1.0, 0.03, f + 0.6))])
		"manoir":
			for s in [-1, 1]:
				for d in [1.35, 2.3]:
					m.cylindre(style["pierre"], 0.2, haut - 0.2, Vector3(porte.x + s * d, 0, f + 1.7), true, 12, 0.17)
				m.boite(style["pierre"], Vector3(0.7, haut * etages, 0.18), Vector3(s * (l / 2 - 0.35), haut * etages / 2, f + 0.06))
			m.boite(style["pierre"], Vector3(5.4, 0.3, 2.2), Vector3(porte.x, haut - 0.05, f + 1.05))
			m.boite(style["pierre"], Vector3(5.4, 0.1, 2.2), Vector3(porte.x, 0.0, f + 1.05), Vector3.ZERO, true)
			for k in 8:
				m.cylindre(style["pierre"], 0.07, 0.75, Vector3(porte.x - 2.5 + k * 5.0 / 7, haut + 0.1, f + 2.0), false, 8, 0.05)
			m.boite(style["pierre"], Vector3(5.4, 0.12, 0.2), Vector3(porte.x, haut + 0.9, f + 2.0))
			for k in 3:               # lucarnes
				var x := (k - 1) * l * 0.27
				var y := hauteur_totale() + 0.9
				m.boite(style["mur"], Vector3(1.3, 1.5, 2.0), Vector3(x, y, f - 1.4))
				m.boite(["vitre"], Vector3(0.75, 0.9, 0.05), Vector3(x, y + 0.1, f - 0.38))
				m.boite(["uni", Color(0.05, 0.055, 0.06)], Vector3(0.75, 0.9, 0.02), Vector3(x, y + 0.1, f - 0.395))
				for s in [-1, 1]:
					m.boite(style["toit"], Vector3(1.0, 0.08, 2.4), Vector3(x + s * 0.4, y + 0.95, f - 1.35), Vector3(0, 0, -s * 0.7))
		"villa":
			m.boite(style["pierre"], Vector3(l * 0.62, 0.2, 2.2), Vector3(l * 0.17, haut - 0.02, f + 1.1))
			for x in [l * 0.17 - l * 0.29, l * 0.17 + l * 0.29]:
				m.boite(style["pierre"], Vector3(0.22, haut - 0.1, 0.22), Vector3(x, haut / 2 - 0.05, f + 2.0), Vector3.ZERO, true)
			m.boite(["vitre"], Vector3(l * 0.62, 0.85, 0.04), Vector3(l * 0.17, haut + 0.5, f + 2.12))
			m.boite(["metal", Color(0.3, 0.31, 0.32)], Vector3(l * 0.62, 0.05, 0.07), Vector3(l * 0.17, haut + 0.95, f + 2.12))
			m.boite(["planches", Color(0.62, 0.45, 0.30)], Vector3(l * 0.22, haut * 2 - 0.1, 0.06), Vector3(-l * 0.37, haut, f + 0.04))
		"hotel", "bureaux", "hopital":
			var large2 := 4.6
			m.boite(style["pierre"], Vector3(large2, 0.22, 2.2), Vector3(porte.x, 2.85, f + 1.1))
			for s in [-1, 1]:
				m.cylindre(["metal", Color(0.42, 0.43, 0.44)], 0.08, 2.8, Vector3(porte.x + s * (large2 / 2 - 0.2), 0, f + 2.0), true, 10)
			for e in range(1, etages):
				m.boite(style["pierre"], Vector3(l + 0.1, 0.14, 0.1), Vector3(0, e * haut - 0.02, f + 0.03))
				if type == "hotel":
					for k in 6:
						var x := (k + 0.5) * l / 6 - l / 2
						m.boite(["metal", Color(0.12, 0.12, 0.13)], Vector3(1.5, 0.05, 0.05), Vector3(x, e * haut + 0.95, f + 0.4))
						m.boite(style["pierre"], Vector3(1.6, 0.1, 0.5), Vector3(x, e * haut + 0.06, f + 0.22))
						for j in 6:
							m.boite(["metal", Color(0.12, 0.12, 0.13)], Vector3(0.03, 0.85, 0.03), Vector3(x - 0.7 + j * 0.28, e * haut + 0.5, f + 0.4))
			if type == "hopital":
				for r in [Vector3(1.7, 0.55, 0.12), Vector3(0.55, 1.7, 0.12)]:
					m.boite(["braise", Color(0.75, 0.10, 0.08)], r, Vector3(0, hauteur_totale() - 1.0, f + 0.1))
		"epicerie", "armurerie", "restaurant":
			m.boite(["bois_peint", style["enseigne"]], Vector3(l * 0.86, 0.6, 0.12), Vector3(0, haut + 0.05, f + 0.1))
			var n := 12
			for k in n:                # store rayé
				m.boite(["tissu", style["enseigne"] if k % 2 else Color(0.80, 0.77, 0.68)], Vector3(l * 0.86 / n, 0.04, 1.3), Vector3((k + 0.5) / n * l * 0.86 - l * 0.43, 2.55, f + 0.62), Vector3(0.32, 0, 0))
			if type == "epicerie":
				objets.append(["ville/caisses", Transform3D(Basis(), Vector3(-l / 2 + 1.6, 0.03, f + 0.7))])
			elif type == "restaurant":
				for k in 2:
					objets.append(["mobilier/table_terrasse", Transform3D(Basis(Vector3.UP, k), Vector3(-l / 2 + 2.2 + k * 3.2, 0.03, f + 2.4))])
		"commissariat":
			m.boite(["bois_peint", Color(0.10, 0.16, 0.30)], Vector3(l + 0.08, 0.5, 0.08), Vector3(0, haut - 0.02, f + 0.03))
			for s in [-1, 1]:
				m.boite(["braise", Color(0.15, 0.30, 0.95)], Vector3(0.24, 0.34, 0.24), Vector3(porte.x + s * 1.0, 2.55, f + 0.2))
		"bibliotheque":
			for k in 5:
				m.boite(style["pierre"], Vector3(0.4, haut * etages, 0.22), Vector3((k / 4.0 - 0.5) * (l - 0.4), haut * etages / 2, f + 0.08))
			m.boite(style["pierre"], Vector3(l + 0.3, 0.45, 0.4), Vector3(0, haut * etages - 0.15, f + 0.12))
		"atelier":
			m.boite(["metal", Color(0.42, 0.16, 0.10)], Vector3(l * 0.8, 0.8, 0.1), Vector3(0, haut - 0.35, f + 0.08))
			objets.append(["ressources/fuel-b-barrels", Transform3D(Basis(), Vector3(-l / 2 + 1.4, 0.03, f + 0.8))])


## De grands tapis réchauffent le milieu des pièces à vivre.
func _tapis(m: Maillage) -> void:
	if type in ["forge", "entrepot", "grange", "infirmerie", "ecole", "boulangerie", "epicerie", "armurerie", "hopital", "atelier", "restaurant"]:
		return
	var c: Color = [Color(0.62, 0.24, 0.18), Color(0.25, 0.36, 0.45), Color(0.40, 0.42, 0.25), Color(0.62, 0.45, 0.24)][alea.randi() % 4]
	for x: float in [0.0] if l < 11.5 else [-l * 0.19, l * 0.19]:
		var ou := Vector3(x, SOL + 0.012, 0.35)
		var t := Vector2(2.6, 1.9)
		m.boite(["tapis", c], Vector3(t.x, 0.016, t.y), ou)
		m.boite(["tapis", c.darkened(0.45)], Vector3(t.x - 0.3, 0.02, t.y - 0.3), ou)
		m.boite(["tapis", c.lightened(0.18)], Vector3(t.x - 0.5, 0.024, t.y - 0.5), ou)


func _gravats(m: Maillage, objets: Array) -> void:
	for k in 9:
		m.boite(["planches", Color(0.8, 0.75, 0.7)], Vector3(0.18, 0.04, alea.randf_range(0.8, 1.9)), Vector3(alea.randf_range(-l / 2 + 1.2, l / 2 - 1.2), 0.08 + k * 0.004, alea.randf_range(0.3, p / 2 - 1.2)), Vector3(0, alea.randf() * TAU, 0))
	for k in 6:
		objets.append(["ressources/stone-chunks-small", Transform3D(Basis(Vector3.UP, k).scaled(Vector3.ONE * 0.7), Vector3(alea.randf_range(-l / 2 + 1, l / 2 - 1), 0.03, alea.randf_range(-p / 2 + 2.6, p / 2 - 1)))])
	if meubles.size() > 0:
		objets.append(["mobilier/chaise", Transform3D(Basis.from_euler(Vector3(PI / 2, 0.7, 0)), Vector3(-l / 4, 0.3, p / 5))])


func _echafaudage(m: Maillage, objets: Array, limite: float) -> void:
	var h := minf(limite + 1.4, hauteur_totale() + 1.0)
	for x in [-l / 2 - 0.2, -l / 6, l / 6, l / 2 + 0.2]:
		for z in [p / 2 + 0.35, p / 2 + 1.35]:
			m.cylindre(Meubles.BOIS, 0.05, h, Vector3(x, 0, z), false, 6)
	var y := 1.9
	while y < h - 0.3:
		m.boite(["planches", Color(0.95, 0.88, 0.8)], Vector3(l + 0.5, 0.05, 1.0), Vector3(0, y, p / 2 + 0.85))
		m.boite(Meubles.BOIS, Vector3(l + 0.6, 0.07, 0.07), Vector3(0, y + 0.85, p / 2 + 1.4))
		y += 1.9
	objets.append(["ressources/wood-planks-stack-large", Transform3D(Basis(), Vector3(-l / 2 + 1.5, SOL, 0))])
	objets.append(["ressources/stone-bricks-stack-large", Transform3D(Basis(Vector3.UP, 0.3), Vector3(l / 2 - 2.2, SOL, 0.5))])
	objets.append(["ressources/wood-log-stack", Transform3D(Basis(), Vector3(-l / 2 - 1.4, 0.02, 0.5))])
