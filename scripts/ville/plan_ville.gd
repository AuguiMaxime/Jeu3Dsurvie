class_name PlanVille
extends RefCounted
## Plan de la ville, tiré de la graine : rues, terrains à bâtir, remparts, champs et décor.
## Tout est en mètres autour du centre ; chez tous les joueurs le plan est le même.

const RAYON := 90.0         # terrain aplani pour une grande ville
const RAYON_VILLAGE := 54.0
const PAS := 0.5            # finesse du masque de sol

const ENDUITS := [Color(0.80, 0.70, 0.52), Color(0.84, 0.78, 0.66), Color(0.72, 0.60, 0.46), Color(0.70, 0.67, 0.60), Color(0.78, 0.58, 0.45), Color(0.62, 0.64, 0.55), Color(0.60, 0.65, 0.68), Color(0.85, 0.74, 0.60)]
const VOLETS := [Color(0.22, 0.34, 0.30), Color(0.28, 0.36, 0.45), Color(0.45, 0.20, 0.15), Color(0.42, 0.38, 0.28), Color(0.24, 0.26, 0.22)]
const TOITS := [Color(0.42, 0.20, 0.13), Color(0.47, 0.25, 0.16), Color(0.36, 0.19, 0.14), Color(0.20, 0.22, 0.25), Color(0.26, 0.26, 0.27)]

const SPECIAUX := ["arene", "casino"]      # villes bâties autour d'une grande bâtisse : chacune a sa fonction « _tracer_... »

var id := "hauteroche"
var nom := "Hauteroche"
var faction := "libres"      # à qui elle appartient quand elle se gouverne seule
var modele := "ville"        # "ville" (remparts, 34 bâtiments), "village" (palissade, une quinzaine) ou "fondee" (une mairie, le joueur bâtit le reste)
var quart := 0               # une ville fondée peut être tournée : nombre de quarts de tour
var reserves: Array[Vector2] = []       # caisses de vivres et de matériaux posées dehors, avant qu'il y ait un grenier
var dx := 74.0               # demi-longueur de l'enceinte (est-ouest)
var dz := 61.0               # demi-largeur (nord-sud)
var coin := 18.0             # coins coupés
var ouverture := 7.0         # largeur des portes de la ville
var enclos := Vector2(13.4, 7.6)       # boutique de blobs, au bord de la place
var parc := Vector2(-14.0, -9.0)        # animaux à vendre ; seulement si un commerce les vend
var rondes: Array[Vector2] = [Vector2(38, 34), Vector2(-38, 34), Vector2(-38, -34), Vector2(38, -34), Vector2(0, 28), Vector2(55, 0), Vector2(-55, 0), Vector2(12, 0)]
var groupes: Array[Vector2] = [Vector2(-8.4, -4.6), Vector2(-3, 8), Vector2(8.4, 4.4), Vector2(13, -4), Vector2(-14, -2), Vector2(2, -10), Vector2(30, 1), Vector2(-30, -1), Vector2(0, 21), Vector2(-3, -5)]
var postes := {"chantier": Vector2(39, 48), "bois": Vector2(36.5, 42.4), "epaves": [Vector2(61.2, 38.0), Vector2(-60.4, -38.6), Vector2(57.6, -38.2)]}
var centre := Vector3.ZERO
var terrains: Array[Dictionary] = []    # {type, x, z, rot, l, p, etages, graine, style, nom, logement}
var rues: Array[Rect2] = []
var cours: Array[Rect2] = []
var champs: Array[Rect2] = []
var cles: Array = []          # nom de chaque champ, le même pour Societe et pour l'affichage
var citernes: Array[Vector2] = []       # récolteurs d'eau du propriétaire
var enceinte := PackedVector2Array()
var portes: Array[Dictionary] = []      # {pos, rot}
var etals: Array[Dictionary] = []       # {pos, rot} dans la halle du marché
var halle := Rect2()
var decor: Array[Dictionary] = []       # {modele, x, z, rot, ech, solide}
var lampadaires: Array[Vector2] = []
var cimetiere := Rect2()
var fontaine := true         # sur la place des villes et des villages
var masses: Array[Rect2] = []           # ce que la grande bâtisse d'une ville spéciale occupe au sol : on n'y marche pas, on n'y bâtit pas
var accueil := Vector2(0, 8)            # où l'on arrive en ville
var prison := Rect2()        # posée par Prison, une fois tout le reste en place
var _masque: Image
var _alea := RandomNumberGenerator.new()


func _init(graine: int, c: Vector3, genre := "ville", tour := 0) -> void:
	centre = c
	modele = genre
	quart = tour
	_alea.seed = graine * 31 + 7
	if modele == "village":
		_tracer_village()
		_retenir()
		return
	if modele == "fondee":
		_tracer_fondee()
		_retenir()
		return
	if modele in SPECIAUX:
		call("_tracer_" + modele)
		_retenir()
		return
	_tracer_rues()
	_tracer_enceinte()
	_placer_batiments()
	_placer_decor()
	_retenir()


## Un village : une place, une rue, une douzaine de maisons et des champs, derrière une palissade.
func _tracer_village() -> void:
	dx = 45.0
	dz = 38.0
	coin = 12.0
	ouverture = 6.0
	enclos = Vector2(11.5, 7.6)
	parc = Vector2(-10.4, -8.0)
	rondes = [Vector2(38, 0), Vector2(-38, 0), Vector2(-5, -9), Vector2(10, -8), Vector2(0, 13)]
	groupes = [Vector2(-4.5, -6), Vector2(-2, 8), Vector2(9, -5), Vector2(-13.5, -1), Vector2(1, -8), Vector2(26, 0), Vector2(-26, 0)]
	postes = {"chantier": Vector2(12.5, -8.5), "bois": Vector2(-37.5, 17.0), "epaves": [Vector2(37.0, 17.0), Vector2(36.0, 17.6)]}
	rues = [Rect2(-dx - 14, -3.5, dx * 2 + 28, 7), Rect2(-15, -11, 30, 22), Rect2(-15, 11, 30, 5)]
	_tracer_enceinte()
	portes.pop_back()          # deux portes seulement
	_batir("mairie", 0, -18.0, 0)
	_batir("taverne", 23.0, -10.6, 0)
	_batir("infirmerie", -23.0, -9.8, 0)
	_batir("forge", 22.5, 9.8, PI)
	_batir("entrepot", -24.0, 10.4, PI)
	halle = Rect2(-13.0, 3.0, 8.6, 7.0)
	for i in 2:
		for c in [-1, 1]:
			etals.append({"pos": Vector2(halle.get_center().x + c * 2.5, halle.position.y + 1.8 + i * 3.3), "rot": -PI / 2 if c > 0 else PI / 2})
	_rangee(["petite_maison"], 30.5, 41.0, -3.5, true)
	_rangee(["petite_maison"], -41.0, -30.8, -3.5, true)
	_rangee(["petite_maison"], 30.5, 41.0, 3.5, false)
	_rangee(["petite_maison"], -42.0, -32.0, 3.5, false)
	_rangee(["maison", "petite_maison", "maison"], -16.0, 16.0, 15.0, false)
	_rangee(["maison"], 11.0, 24.0, -20.0, true)
	_rangee(["petite_maison"], -23.5, -11.5, -20.0, true)
	cimetiere = Rect2(-7, -35, 14, 9)
	champs = [Rect2(-34, 19.5, 16, 12), Rect2(18, 19.5, 16, 12)]
	for t in terrains:
		cours.append(_emprise(t).grow(2.0))
	for x in [-34.0, -20.0, 20.0, 34.0]:
		lampadaires.append(Vector2(x, -3.3 if absf(x) < 30.0 else 3.3))
	lampadaires.append_array([Vector2(-14, -10), Vector2(14, -10), Vector2(-14, 12)])
	for k in 4:
		var a := k * PI / 2 + PI / 4
		_objet("mobilier/banc", 4.0 + cos(a) * 4.8, sin(a) * 4.8, atan2(-cos(a), -sin(a)), 1.25)
	_objet("props/van", 38.0, 20.0, 0.4, 1.0)
	_objet("ressources/wood-log-stack", -37.5, 19.5, 0.2, 1.2)
	for essai in 26:
		var q := Vector2(_alea.randf_range(-dx + 6, dx - 6), _alea.randf_range(-dz + 4, dz - 4))
		if _libre(q, 1.1) and dedans(q, 3.0) and not rues.any(func(r: Rect2): return r.grow(0.8).has_point(q)):
			_objet(["ville/tonneau", "ville/caisses", "ressources/pallet-wood", "foret/bush-1-e", "foret/tree-1-a"][_alea.randi() % 5], q.x, q.y, _alea.randf() * TAU, 0.85)
	_cultiver()


## La ville de l'arène : tout tourne autour d'elle. Une place ronde, les bâtiments de la cité face à la piste, trois avenues, des maisons et des champs.
func _tracer_arene() -> void:
	dx = 78.0
	dz = 63.0
	coin = 20.0
	ouverture = 7.0
	fontaine = false
	accueil = Vector2(0, 35.5)
	enclos = Vector2(-31.0, 31.0)
	parc = Vector2(-31.5, -30.0)
	rondes = [Vector2(35, 0), Vector2(26, 28), Vector2(0, 35), Vector2(-26, 25), Vector2(-35, 0), Vector2(-24, -26), Vector2(0, -35), Vector2(26, -27), Vector2(60, 0), Vector2(-60, 0), Vector2(0, 52)]
	groupes = [Vector2(9, 35.5), Vector2(-10, 35), Vector2(24, 24.5), Vector2(-23, 26), Vector2(35.5, 9), Vector2(-35.5, 8), Vector2(24, -26), Vector2(-24, -25), Vector2(10, -35.5), Vector2(50, 1), Vector2(-50, -1), Vector2(0, 48)]
	postes = {"chantier": Vector2(36.5, 33.0), "bois": Vector2(-66.0, 17.5), "epaves": [Vector2(66.0, 17.5), Vector2(-66.0, -18.5)]}
	rues = [Rect2(36, -4, dx - 22, 8), Rect2(-dx - 14, -4, dx - 22, 8), Rect2(-4, 36, 8, dz - 22), Rect2(-38, -38, 76, 76)]
	_tracer_enceinte()
	for z in range(-32, 32, 2):                 # l'arène elle-même (voir Colisees)
		var l := ceilf(sqrt(maxf(31.5 * 31.5 - minf(absf(z), absf(z + 2)) ** 2, 0.0)))
		masses.append(Rect2(-l, z, l * 2, 2))
	_batir("mairie", 0, -44.8, 0)
	_batir("taverne", 16.5, -44.2, 0)
	_batir("caserne", 31.5, -43.9, 0)
	terrains[-1]["nom"] = "École des gladiateurs"
	_batir("infirmerie", -16.0, -43.7, 0)
	_batir("boulangerie", -30.0, -43.8, 0)
	_batir("forge", 13.5, 43.6, PI)
	_batir("entrepot", 28.0, 44.2, PI)
	_rangee(["petite_maison", "maison"], -34.0, -6.0, 38.0, false)
	for nord in [true, false]:
		var bord := -4.0 if nord else 4.0
		_rangee(["maison", "petite_maison", "petite_maison"], 42.0, 73.0, bord, nord)
		_rangee(["petite_maison", "petite_maison", "maison"], -73.0, -42.0, bord, nord)
	halle = Rect2(25.6, 26.4, 8.6, 7.0)
	for i in 2:
		for c in [-1, 1]:
			etals.append({"pos": Vector2(halle.get_center().x + c * 2.5, halle.position.y + 1.8 + i * 3.3), "rot": -PI / 2 if c > 0 else PI / 2})
	cimetiere = Rect2(-7, -61.0, 14, 8)
	champs = [Rect2(43, -35, 18, 13), Rect2(-61, -35, 18, 13), Rect2(43, 21, 18, 13), Rect2(-61, 21, 18, 13)]
	for t in terrains:
		cours.append(_emprise(t).grow(2.0))
	for k in 8:
		var a := k * TAU / 8 + TAU / 16
		lampadaires.append(Vector2.from_angle(a) * 34.6)
	for x in [-68.0, -54.0, 54.0, 68.0]:
		lampadaires.append(Vector2(x, -3.7))
	lampadaires.append_array([Vector2(-3.7, 46), Vector2(3.7, 55)])
	for a in [0.35, 1.2, 1.95, 2.8, 4.3, 5.15]:
		var q := Vector2.from_angle(a) * 33.6
		_objet("mobilier/banc", q.x, q.y, atan2(cos(a), sin(a)), 1.25)
	_objet("props/van", 66.0, 20.5, 0.4, 1.0)
	_objet("props/truck", -66.0, -21.5, 1.2, 1.0)
	_objet("ressources/wood-log-stack", -66.0, 20.0, 0.2, 1.2)
	for essai in 50:
		var q := Vector2(_alea.randf_range(-dx + 6, dx - 6), _alea.randf_range(-dz + 4, dz - 4))
		if _libre(q, 1.1) and dedans(q, 3.0) and not rues.any(func(r: Rect2): return r.grow(0.8).has_point(q)):
			_objet(["ville/tonneau", "ville/caisses", "ressources/pallet-wood", "foret/bush-1-e", "foret/tree-1-a"][_alea.randi() % 5], q.x, q.y, _alea.randf() * TAU, 0.85)
	_cultiver()


## La ville du casino : le grand casino ferme la place, les commerces bordent la rue, les maisons sont derrière.
func _tracer_casino() -> void:
	dx = 62.0
	dz = 54.0
	coin = 14.0
	ouverture = 7.0
	accueil = Vector2(0, 14)
	enclos = Vector2(11.5, 7.6)
	rondes = [Vector2(40, 0), Vector2(-40, 0), Vector2(0, 13), Vector2(30, 32), Vector2(-30, 32), Vector2(0, 45), Vector2(-12, -5), Vector2(24, -21), Vector2(-24, -21)]
	groupes = [Vector2(-5, -6), Vector2(-2, 8), Vector2(9.5, -5), Vector2(-12, -3), Vector2(1, -7), Vector2(27, 0), Vector2(-27, 0), Vector2(47, 1), Vector2(-47, -1), Vector2(0, 32), Vector2(22, 32), Vector2(-20, 32)]
	postes = {"chantier": Vector2(36.0, 15.5), "bois": Vector2(-54.0, 13.0), "epaves": [Vector2(52.0, 25.5), Vector2(-52.0, 25.5)]}
	rues = [Rect2(-dx - 14, -3.5, dx * 2 + 28, 7), Rect2(-15, -11, 30, 22), Rect2(-3.5, 11, 7, dz + 3), Rect2(-48, 29, 96, 6)]
	_tracer_enceinte()
	const Z := -26.0                          # milieu du casino, façade au sud
	masses.append(Rect2(-20, Z - 13, 40, 26.2))
	for x in [-8.3, -3.8, 3.8, 8.3]:          # colonnes de l'auvent
		masses.append(Rect2(x - 0.6, Z + 16.1, 1.2, 1.2))
	_batir("taverne", -28.5, -10.6, 0)
	_batir("hotel", -46.0, -10.9, 0)
	_batir("mairie", 30.5, -11.2, 0)
	_batir("infirmerie", 48.0, -9.8, 0)
	_batir("forge", 22.5, 9.8, PI)
	_batir("restaurant", 37.0, 9.9, PI)
	_batir("armurerie", 51.5, 9.6, PI)
	_batir("entrepot", -24.0, 10.4, PI)
	_batir("epicerie", -40.0, 9.8, PI)
	_rangee(["maison", "petite_maison", "maison"], -36.0, -5.0, 29.0, true)
	_rangee(["petite_maison", "maison", "petite_maison"], 5.0, 36.0, 29.0, true)
	_rangee(["petite_maison", "maison", "petite_maison", "maison"], -45.0, -5.0, 35.0, false)
	_rangee(["maison", "petite_maison", "maison", "petite_maison"], 5.0, 45.0, 35.0, false)
	halle = Rect2(-13.0, 3.0, 8.6, 7.0)
	for i in 2:
		for c in [-1, 1]:
			etals.append({"pos": Vector2(halle.get_center().x + c * 2.5, halle.position.y + 1.8 + i * 3.3), "rot": -PI / 2 if c > 0 else PI / 2})
	cimetiere = Rect2(-7, -51.0, 14, 8)
	champs = [Rect2(-46, -44, 18, 13), Rect2(28, -44, 18, 13)]
	for t in terrains:
		cours.append(_emprise(t).grow(2.0))
	for x in [-55.0, -37.0, -20.0, 20.0, 38.5, 55.0]:
		lampadaires.append(Vector2(x, -3.4 if absf(x) < 40.0 else 3.4))
	lampadaires.append_array([Vector2(-14, 12), Vector2(14, 12), Vector2(-4.2, 24), Vector2(4.2, 38), Vector2(-28, 34.6), Vector2(28, 29.4)])
	for k in 4:
		var a := k * PI / 2 + PI / 4
		_objet("mobilier/banc", 4.0 + cos(a) * 4.8, sin(a) * 4.8, atan2(-cos(a), -sin(a)), 1.25)
	_objet("#c_salle", 0, Z, 0.0, 1.0)
	for o: Array in MobilierCasino.garniture():
		_objet(o[0], o[1], Z + o[2], o[3], 1.0)
		decor[-1]["y"] = o[4] + 0.05
	for o: Array in [["#c_enseigne", 8.5, 48.6, 0.0], ["#c_enseigne", 57.6, -7.0, PI / 2], ["#c_enseigne", -57.6, -7.0, -PI / 2], ["#c_neon_palmier", -11.5, -9.8, 0.0], ["#c_neon_palmier", 11.0, -9.8, 0.0], ["#c_neon_palmier", -5.4, 13.6, 0.0], ["#c_neon_palmier", 5.4, 13.6, 0.0]]:
		_objet(o[0], o[1], o[2], o[3], 1.0)
	for o: Array in [[-17.5, -9.5], [17.5, -9.5], [-15.6, 14.0], [15.6, 14.0], [-4.6, 19.5], [4.6, 19.5], [-4.6, 27.6], [4.6, 27.6], [-4.8, 42.0], [4.8, 42.0], [-55.0, 6.5], [57.5, 14.5], [-22.5, -36.0], [22.5, -36.0], [-51.0, 31.0], [51.0, 33.0]]:
		_objet(["nature/tree-palm", "nature/tree-palm-tall", "nature/tree-palm-bend"][_alea.randi() % 3], o[0], o[1], _alea.randf() * TAU, 1.15)
	_objet("rue/car-taxi", 20.5, 2.2, PI / 2, 1.0)
	_objet("props/sedan", -53.0, 21.5, 0.5, 1.0)
	_objet("props/van", 52.5, 21.5, 0.4, 1.0)
	_objet("ressources/wood-log-stack", -54.5, 15.5, 0.2, 1.2)
	for essai in 40:
		var q := Vector2(_alea.randf_range(-dx + 6, dx - 6), _alea.randf_range(-dz + 4, dz - 4))
		if _libre(q, 1.1) and dedans(q, 3.0) and not (rues + masses).any(func(r: Rect2): return r.grow(0.8).has_point(q)):
			_objet(["ville/tonneau", "ville/caisses", "ressources/pallet-wood", "nature/cactus-short"][_alea.randi() % 4], q.x, q.y, _alea.randf() * TAU, 0.85)
	_cultiver()


## Une ville qu'un joueur vient de fonder : une mairie, une place autour d'un feu, une rue et de la place pour bâtir.
func _tracer_fondee() -> void:
	dx = RAYON_FONDEE
	dz = RAYON_FONDEE
	coin = 14.0
	ouverture = 6.0
	rondes = _tournes([Vector2(33, 0), Vector2(-33, 0), Vector2(0, 14), Vector2(18, -6), Vector2(-18, -6)])
	groupes = _tournes([Vector2(-8, -6), Vector2(-3, 7), Vector2(8, 6), Vector2(-9, 3), Vector2(6, -6), Vector2(20, 0), Vector2(-20, 0)])
	postes = {"chantier": tourne(Vector2(13.0, -10.0)), "bois": tourne(Vector2(-36.0, 7.0)), "epaves": [tourne(Vector2(35.0, -8.0)), tourne(Vector2(36.5, -8.4))]}
	rues = [_tourne_rect(Rect2(-dx - 14, -3, dx * 2 + 28, 6)), _tourne_rect(Rect2(-12, -10, 24, 21))]
	_tracer_enceinte()
	portes = [{"pos": tourne(Vector2(dx, 0)), "rot": PI / 2 + angle()}, {"pos": tourne(Vector2(-dx, 0)), "rot": -PI / 2 + angle()}]
	var m := tourne(Vector2(0, -17.5))
	_batir("mairie", m.x, m.y, angle())
	cours.append(_emprise(terrains[0]).grow(2.0))
	for i in 5:
		reserves.append(tourne(Vector2(10.4 + i * 1.5, -13.6)))
	cours.append(_tourne_rect(Rect2(9, -16, 9, 6)))
	cimetiere = _tourne_rect(Rect2(-7, -38, 14, 9))
	lampadaires = _tournes([Vector2(-11.3, -9.3), Vector2(11.3, -9.3), Vector2(-11.3, 10.3), Vector2(11.3, 10.3)])
	for k in 4:
		var a := k * PI / 2 + PI / 4
		var q := tourne(Vector2(cos(a) * 3.6, 1.0 + sin(a) * 3.6))
		_objet("mobilier/banc", q.x, q.y, atan2(-cos(a), -sin(a)) + angle(), 1.25)
	for o: Array in [["nature/campfire-stones", Vector2(0, 1), 1.5], ["ressources/wood-log-stack", Vector2(-36, 9.5), 1.2], ["props/sedan", Vector2(36, -11), 1.0]]:
		var q := tourne(o[1])
		_objet(o[0], q.x, q.y, angle() + 0.2, o[2])


## Un point du plan d'origine, une fois la ville tournée. Même sens que Basis(Vector3.UP, angle()).
func tourne(q: Vector2) -> Vector2:
	return q.rotated(-angle()).snappedf(0.01)


func angle() -> float:
	return quart * PI / 2


func _tournes(l: Array) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for q: Vector2 in l:
		r.append(tourne(q))
	return r


func _tourne_rect(r: Rect2) -> Rect2:
	return Rect2(tourne(r.position), Vector2.ZERO).expand(tourne(r.end))


# ============================================================ Ce que le propriétaire ajoute

const RAYON_FONDEE := 42.0
const TAILLES := {"champ": Vector2(12, 9), "etal": Vector2(3, 3), "citerne": Vector2(3, 3), "prison": Vector2(5.4, 5.4)}     # parcelles : ni murs ni lits

var _origine := {}           # ce que la ville avait avant les parcelles du propriétaire


var _boutiques: Array[Dictionary] = []

## Les commerces de la ville, dans l'ordre où ils ouvrent (voir Boutiques).
func boutiques() -> Array[Dictionary]:
	if _boutiques.is_empty():
		_boutiques = Boutiques.pour(self)
	return _boutiques


func vend_des_betes() -> bool:
	return boutiques().any(func(b): return b["genre"] == "animaux")


func etals_origine() -> int:
	return _origine["etals"].size()


func _retenir() -> void:
	_origine = {"champs": champs.duplicate(), "etals": etals.duplicate()}
	cles = cles_champs(champs.size(), [])


## Champs d'origine : « 0 », « 1 »... Ceux du propriétaire : « p » et le numéro de la parcelle.
static func cles_champs(origine: int, parcelles: Array) -> Array:
	return range(origine).map(func(i): return str(i)) + parcelles.filter(func(p): return p["genre"] == "champ").map(func(p): return "p%d" % p["pid"])


## Fiche complète d'un bâtiment à partir de ce qui est sauvegardé : type, position, rotation et graine.
static func fiche_terrain(type: String, x: float, z: float, rot: float, g: int) -> Dictionary:
	var d: Dictionary = Batiment.PLANS[type]
	return {"type": type, "x": x, "z": z, "rot": rot, "l": float(d["l"][0]), "p": float(d["p"][0]), "etages": d["etages"][1], "graine": g, "style": _style(type, g),
		"nom": d["nom"], "logement": type in ["maison", "petite_maison", "immeuble", "dortoir"]}


## Ajoute un bâtiment et renvoie son numéro. Le petit bazar qui traînait là est débarrassé.
func ajouter_terrain(type: String, x: float, z: float, rot: float, g: int) -> int:
	var t := fiche_terrain(type, x, z, rot, g)
	terrains.append(t)
	cours.append(_emprise(t).grow(1.6))
	_debarrasser(_emprise(t).grow(0.8))
	if _masque:
		_remplir_sous(_masque, _emprise(t).grow(1.6), Color(0, 1, 0))
		_pas_de_porte(_masque, t)
	return terrains.size() - 1


func _debarrasser(r: Rect2) -> void:
	for d in decor:
		if r.has_point(Vector2(d["x"], d["z"])):
			d["retire"] = true


## Champs et étals du propriétaire, en plus de ceux d'origine.
func regler_parcelles(l: Array) -> void:
	champs.assign(_origine["champs"])
	etals.assign(_origine["etals"])
	citernes.clear()
	_boutiques.clear()
	cles = cles_champs(champs.size(), l)
	for p: Dictionary in l:
		if p["genre"] == "champ":
			champs.append(rect_de("champ", p["x"], p["z"], p["rot"]))
			_debarrasser(champs[-1].grow(0.4))
			if _masque:
				_remplir(_masque, champs[-1], Color(0, 0, 1))
		elif p["genre"] == "citerne":
			citernes.append(Vector2(p["x"], p["z"]))
		else:
			etals.append({"pos": Vector2(p["x"], p["z"]), "rot": p["rot"]})


## Une parcelle disparaît : il reste de la terre battue.
func rendre_a_la_terre(r: Rect2) -> void:
	if _masque:
		_remplir(_masque, r, Color(0, 1, 0))


## Place au sol d'un bâtiment ou d'une parcelle.
static func rect_de(type: String, x: float, z: float, rot: float) -> Rect2:
	var t: Vector2 = TAILLES[type] if TAILLES.has(type) else Vector2(Batiment.PLANS[type]["l"][0], Batiment.PLANS[type]["p"][0])
	if absf(sin(rot)) > 0.7:
		t = Vector2(t.y, t.x)
	return Rect2(Vector2(x, z) - t / 2, t)


## La bande devant la façade, à garder libre pour entrer et sortir.
static func seuil(r: Rect2, rot: float, large := 2.2) -> Rect2:
	var dir := Vector2(roundf(sin(rot)), roundf(cos(rot)))
	return Rect2(r.position + dir * r.size, r.size).intersection(r.grow(large))


## Ce qui empêche de bâtir ici, ou "". Même calcul chez le joueur (fantôme) et chez l'hôte.
func empeche(type: String, x: float, z: float, rot: float, etats: Array) -> String:
	var r := rect_de(type, x, z, rot)
	for c in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		if not dedans(c, 3.4):
			return "Reste à l'intérieur de la ville."
	var batiment := not TAILLES.has(type)
	var devant := seuil(r, rot) if type != "champ" else Rect2(r.position, Vector2.ZERO)
	for i in terrains.size():
		if etats[i][0] in ["libre", "rien"]:
			continue
		var e := _emprise(terrains[i])
		if e.grow(0.9).intersects(r) or e.intersects(devant):
			return "Trop près d'un autre bâtiment."
		if seuil(e, terrains[i]["rot"]).intersects(r):
			return "Tu boucherais la porte d'un bâtiment."
	for c in masses:
		if c.grow(0.6).intersects(r):
			return "La place est déjà prise."
	if type != "etal":
		for rue in rues:
			if rue.intersects(r):
				return "Laisse la rue et la place libres."
	elif rues[0].intersects(r):
		return "Laisse la rue libre."
	for c in champs + [cimetiere, halle, prison]:
		if c.has_area() and c.grow(0.3).intersects(r):
			return "La place est déjà prise."
	for e in etals:
		if Rect2(e["pos"] - Vector2.ONE * 1.6, Vector2.ONE * 3.2).intersects(r):
			return "La place est déjà prise."
	for q in citernes:
		if Rect2(q - Vector2.ONE * 1.6, Vector2.ONE * 3.2).intersects(r):
			return "La place est déjà prise."
	var points: Array = lampadaires + reserves + [postes["chantier"], postes["bois"]] + postes["epaves"]
	if modele == "fondee":
		points.append(tourne(Vector2(0, 1)))
	else:
		if (fontaine and Rect2(0.5, -3.5, 7, 7).intersects(r)) or Rect2(enclos - Vector2.ONE * 2.8, Vector2.ONE * 5.6).intersects(r):
			return "La place est déjà prise."
		if vend_des_betes() and Rect2(parc - Boutiques.PARC / 2, Boutiques.PARC + Vector2(0, 1.4)).grow(0.3).intersects(r):
			return "La place est déjà prise."
	for q: Vector2 in points:
		if r.grow(0.9).has_point(q):
			return "Quelque chose gêne ici : décale-toi un peu."
	if batiment:
		for g in portes:
			if g["pos"].distance_to(r.get_center()) < 9.0:
				return "Laisse la porte de la ville libre."
	return ""


func _tracer_rues() -> void:
	rues.append(Rect2(-dx - 14, -4.5, dx * 2 + 28, 9))           # grand-rue
	rues.append(Rect2(-4.5, 0, 9, dz + 14))                      # avenue du sud
	rues.append(Rect2(-19, -14, 38, 28))                         # place centrale
	for z in [-34.0, 34.0]:
		rues.append(Rect2(-dx + 6, z - 3, dx * 2 - 12, 6))
	for x in [-38.0, 38.0]:
		rues.append(Rect2(x - 3, -34, 6, 68))


func _tracer_enceinte() -> void:
	enceinte = PackedVector2Array([Vector2(-dx + coin, -dz), Vector2(dx - coin, -dz), Vector2(dx, -dz + coin), Vector2(dx, dz - coin),
		Vector2(dx - coin, dz), Vector2(-dx + coin, dz), Vector2(-dx, dz - coin), Vector2(-dx, -dz + coin)])
	portes = [{"pos": Vector2(dx, 0), "rot": PI / 2}, {"pos": Vector2(-dx, 0), "rot": -PI / 2}, {"pos": Vector2(0, dz), "rot": 0.0}]


func _placer_batiments() -> void:
	# Autour de la place
	_batir("mairie", 0, -21.5, 0)
	_batir("taverne", 26.5, -11.5, 0)
	_batir("infirmerie", -26.5, -10.8, 0)
	_batir("caserne", -26.5, 11.0, PI)
	_batir("boulangerie", 26.0, 11.0, PI)
	halle = Rect2(-15.5, 3.0, 9.5, 10.0)
	for i in 3:
		for c in [-1, 1]:
			etals.append({"pos": Vector2(halle.get_center().x + c * 2.7, halle.position.y + 1.9 + i * 3.1), "rot": -PI / 2 if c > 0 else PI / 2})
	# Grand-rue, puis les deux rues parallèles
	_rangee(["petite_maison", "forge", "petite_maison"], 41.5, 72, -4.5, true)
	_rangee(["immeuble", "maison"], -71, -42, -4.5, true)
	_rangee(["entrepot", "maison"], 42, 71, 4.5, false)
	_rangee(["petite_maison", "petite_maison", "petite_maison"], -71, -42, 4.5, false)
	_rangee(["ecole", "maison"], 5.5, 34.5, 31.0, true)
	_rangee(["maison", "maison"], -34.5, -5.5, 31.0, true)
	_rangee(["petite_maison", "maison"], 42, 70, 31.0, true)
	_rangee(["maison", "immeuble"], -70, -42, 31.0, true)
	_rangee(["maison", "maison"], 5.5, 34.5, 37.0, false)
	_rangee(["petite_maison", "maison"], -34.5, -5.5, 37.0, false)
	_rangee(["grange"], 42, 56, 37.0, false)
	_rangee(["maison", "maison", "petite_maison"], -34, 3, -37.0, true)
	_rangee(["chapelle"], 5, 20, -37.0, true)
	_rangee(["petite_maison"], 42, 54, -37.0, true)
	_rangee(["maison", "maison"], 41.5, 66, -31.0, false)
	_rangee(["petite_maison", "maison"], -66, -41.5, -31.0, false)
	_rangee(["petite_maison"], 11, 34.5, -31.0, false)
	_rangee(["maison"], -34.5, -11, -31.0, false)
	cimetiere = Rect2(21.5, -52, 15, 13)
	champs = [Rect2(-56, -56, 19, 17), Rect2(-56, 39.5, 19, 16.5), Rect2(-31, 48.5, 23, 9), Rect2(8, 48.5, 24, 9)]
	# Cours de terre derrière et entre les maisons
	for t in terrains:
		var d := _emprise(t)
		cours.append(d.grow(2.0))


## Aligne des bâtiments au bord d'une rue. nord = du côté nord de la rue, façade vers le sud.
func _rangee(types: Array, x0: float, x1: float, bord: float, nord: bool) -> void:
	var tailles := []
	var total := 0.0
	for t: String in types:
		var d: Dictionary = Batiment.PLANS[t]
		var taille := Vector2(snappedf(_alea.randf_range(d["l"][0], d["l"][1]), 0.1), snappedf(_alea.randf_range(d["p"][0], d["p"][1]), 0.1))
		if total + taille.x + 0.8 * types.size() > x1 - x0:
			taille.x = d["l"][0]
		tailles.append(taille)
		total += taille.x
	var jeu := (x1 - x0 - total) / types.size()
	var x := x0
	for i in types.size():
		var t: Vector2 = tailles[i]
		var recul := _alea.randf_range(0.7, 1.5)
		x += jeu / 2 + t.x / 2
		_batir(types[i], x, bord - recul - t.y / 2 if nord else bord + recul + t.y / 2, 0.0 if nord else PI, t)
		x += t.x / 2 + jeu / 2


func _batir(type: String, x: float, z: float, rot: float, taille := Vector2.ZERO) -> void:
	var d: Dictionary = Batiment.PLANS[type]
	if taille == Vector2.ZERO:
		taille = Vector2(d["l"][0], d["p"][0])
	var logement := type in ["maison", "petite_maison", "immeuble"]
	var g := _alea.randi()
	terrains.append({"type": type, "x": x, "z": z, "rot": rot, "l": taille.x, "p": taille.y, "etages": _alea.randi_range(d["etages"][0], d["etages"][1]),
		"graine": g, "style": _style(type, g), "nom": d["nom"], "logement": logement})


static func _style(type: String, g: int) -> Dictionary:
	var a := RandomNumberGenerator.new()
	a.seed = g
	var mur: Array
	var r := a.randf()
	if type in ["forge", "entrepot", "caserne"] or (r < 0.2 and type != "mairie"):
		mur = ["brique", Color(0.78, 0.70, 0.66)]
	elif type == "chapelle" or (r < 0.38 and type != "mairie"):
		mur = ["brique_blanche", Color(0.82, 0.77, 0.68)]
	else:
		mur = ["enduit", ENDUITS[a.randi() % ENDUITS.size()] if type != "mairie" else ENDUITS[1], snappedf(a.randf_range(0.2, 0.36), 0.04)]
	var d := {"graine": g, "mur": mur, "interieur": ["enduit", [Color(0.74, 0.69, 0.60), Color(0.68, 0.70, 0.64), Color(0.76, 0.66, 0.55)][a.randi() % 3]],
		"sol": ["carrelage", Color(0.72, 0.68, 0.62)] if type in ["infirmerie", "boulangerie", "mairie", "chapelle"] else (["beton_sol", Color(0.95, 0.90, 0.82)] if type in ["forge", "entrepot", "grange"] else ["parquet", Color(0.66, 0.62, 0.58)]),
		"pierre": ["beton", Color(0.62, 0.58, 0.51)], "bois": ["bois_peint", [Color(0.72, 0.69, 0.62), Color(0.38, 0.29, 0.20), Color(0.30, 0.36, 0.33)][a.randi() % 3]],
		"volets": VOLETS[a.randi() % VOLETS.size()] if type in ["maison", "petite_maison", "immeuble", "taverne", "boulangerie"] and a.randf() < 0.8 else null,
		"toit": ["tuiles", TOITS[a.randi() % 3] if type != "mairie" and type != "chapelle" else TOITS[3], snappedf(a.randf_range(0.2, 0.45), 0.05)],
		"pente": snappedf(a.randf_range(0.62, 0.85), 0.01), "croupe": 0.75 if type in ["mairie", "immeuble"] else 0.0,
		"cheminees": [] if type in ["grange", "chapelle", "entrepot"] else ([-0.32, 0.3] if type in ["immeuble", "taverne", "mairie"] else [0.3 if a.randf() < 0.5 else -0.3]),
		"enseigne": VOLETS[a.randi() % VOLETS.size()]}
	if STYLES.has(type):
		d.merge(STYLES[type], true)
		if type in ["villa", "pavillon", "maison_haute"]:
			d["mur"] = ["enduit", [Color(0.86, 0.85, 0.81), Color(0.78, 0.80, 0.80), Color(0.85, 0.78, 0.66), Color(0.74, 0.62, 0.52), Color(0.66, 0.72, 0.74)][g % 5], 0.16]
	return d


## Ce qui change pour les bâtiments de l'éditeur ; le reste se tire comme pour les autres.
const RONDINS := ["bois", Color(0.70, 0.50, 0.33)]
const CLAIR := ["enduit", Color(0.82, 0.82, 0.79), 0.16]
const PIERRE_CLAIRE := ["beton", Color(0.74, 0.71, 0.64)]
const STYLES := {
	"chalet": {"mur": RONDINS, "interieur": ["planches", Color(0.86, 0.74, 0.60)], "volets": Color(0.45, 0.20, 0.15), "pente": 0.98, "bois": ["bois_peint", Color(0.30, 0.20, 0.13)], "toit": ["tuiles", Color(0.24, 0.22, 0.21), 0.3], "croupe": 0.0},
	"cabane": {"mur": ["planches", Color(0.62, 0.50, 0.40)], "interieur": ["planches", Color(0.74, 0.62, 0.50)], "volets": null, "pente": 0.7, "bois": ["bois_peint", Color(0.30, 0.22, 0.15)], "toit": ["tuiles", Color(0.27, 0.25, 0.20), 0.45], "croupe": 0.0},
	"pavillon": {"pente": 0.52, "croupe": 0.9},
	"villa": {"plat": true, "volets": null, "cheminees": [], "pierre": ["beton", Color(0.46, 0.46, 0.45)], "bois": ["bois_peint", Color(0.14, 0.15, 0.16)], "sol": ["carrelage", Color(0.80, 0.77, 0.72)]},
	"manoir": {"mur": ["brique_blanche", Color(0.70, 0.66, 0.58)], "pierre": PIERRE_CLAIRE, "volets": null, "toit": ["tuiles", Color(0.19, 0.21, 0.25), 0.25], "pente": 0.85, "croupe": 0.7, "cheminees": [-0.3, 0.28], "bois": ["bois_peint", Color(0.72, 0.69, 0.62)]},
	"ferme": {"mur": ["brique_blanche", Color(0.80, 0.72, 0.60)], "volets": Color(0.24, 0.34, 0.27), "cheminees": [-0.38], "croupe": 0.0},
	"maison_haute": {"pente": 0.8},
	"hotel": {"mur": ["enduit", Color(0.78, 0.62, 0.48), 0.2], "pierre": PIERRE_CLAIRE, "volets": null, "plat": true, "cheminees": [], "sol": ["carrelage", Color(0.72, 0.68, 0.62)]},
	"epicerie": {"mur": CLAIR, "plat": true, "volets": null, "cheminees": [], "enseigne": Color(0.20, 0.42, 0.22), "sol": ["carrelage", Color(0.72, 0.70, 0.66)]},
	"armurerie": {"mur": ["brique", Color(0.60, 0.55, 0.52)], "plat": true, "volets": null, "cheminees": [], "enseigne": Color(0.30, 0.10, 0.08)},
	"restaurant": {"mur": ["brique", Color(0.80, 0.70, 0.64)], "plat": true, "volets": null, "cheminees": [0.3], "enseigne": Color(0.55, 0.17, 0.12)},
	"commissariat": {"mur": ["enduit", Color(0.70, 0.72, 0.74), 0.2], "plat": true, "volets": null, "cheminees": [], "sol": ["carrelage", Color(0.62, 0.62, 0.62)]},
	"hopital": {"mur": CLAIR, "plat": true, "volets": null, "cheminees": [], "sol": ["carrelage", Color(0.78, 0.80, 0.80)], "interieur": ["enduit", Color(0.76, 0.80, 0.77)], "bois": ["bois_peint", Color(0.80, 0.80, 0.78)]},
	"bibliotheque": {"mur": ["brique", Color(0.72, 0.62, 0.56)], "pierre": PIERRE_CLAIRE, "volets": null, "croupe": 0.75, "pente": 0.5, "cheminees": [], "toit": ["tuiles", Color(0.20, 0.22, 0.25), 0.25]},
	"bureaux": {"mur": ["beton", Color(0.60, 0.61, 0.61)], "plat": true, "volets": null, "cheminees": [], "bois": ["bois_peint", Color(0.14, 0.15, 0.16)], "sol": ["carrelage", Color(0.60, 0.60, 0.60)]},
	"atelier": {"mur": ["brique", Color(0.66, 0.58, 0.54)], "pente": 0.36, "volets": null, "cheminees": [], "sol": ["beton_sol", Color(0.80, 0.78, 0.74)], "toit": ["metal", Color(0.36, 0.38, 0.38)]}}


func _emprise(t: Dictionary) -> Rect2:
	var l: float = t["l"]
	var p: float = t["p"]
	if absf(sin(t["rot"])) > 0.7:
		l = t["p"]
		p = t["l"]
	return Rect2(t["x"] - l / 2, t["z"] - p / 2, l, p)


func _libre(q: Vector2, marge: float) -> bool:
	for t in terrains:
		if _emprise(t).grow(marge).has_point(q):
			return false
	for c in champs + [cimetiere, halle]:
		if c.grow(marge).has_point(q):
			return false
	return true


func _placer_decor() -> void:
	for x in [-62.0, -48.0, -24.0, 24.0, 48.0, 62.0]:
		lampadaires.append_array([Vector2(x, -4.0), Vector2(x + 6, 4.0)])
	for z in [22.0, 45.0]:
		lampadaires.append_array([Vector2(-4.2, z), Vector2(4.2, z + 6)])
	for x in [-55.0, -20.0, 20.0, 55.0]:
		lampadaires.append_array([Vector2(x, -31.3), Vector2(x, 31.3)])
	for q in [Vector2(-17.5, -12.5), Vector2(17.5, -12.5), Vector2(17.5, 12.5), Vector2(-17.5, 1.0)]:
		lampadaires.append(q)
	# Bancs autour de la fontaine
	for k in 4:
		var a := k * PI / 2 + PI / 4
		_objet("mobilier/banc", 4.0 + cos(a) * 5.6, sin(a) * 5.6, atan2(-cos(a), -sin(a)), 1.25)
	for q in [Vector2(9.5, -12.2), Vector2(-9.5, -12.2), Vector2(17.4, 5.0), Vector2(17.4, -6.0)]:
		_objet("mobilier/bac_fleurs", q.x, q.y, 0.0 if absf(q.x) < 12 else PI / 2, 1.4)
	for q in [Vector2(7.5, 11.5), Vector2(12.8, -8.5)]:
		_objet("mobilier/table_terrasse", q.x, q.y, 0.4, 1.0)
	# Épaves et réserves oubliées le long des remparts
	_objet("props/sedan", 63.5, 40.0, 0.5, 1.0)
	_objet("props/van", -63.0, -40.0, 2.2, 1.0)
	_objet("props/truck", 60.0, -40.5, 0.9, 1.0)
	_objet("ressources/wood-log-stack", 37.0, 44.0, 0.2, 1.2)
	_objet("ressources/wood-planks-stack-large", 39.0, 46.0, 1.2, 1.2)
	_objet("ressources/fuel-b-barrels", -46.0, 1.0 + 20.0, 0.2, 1.0)
	for essai in 60:
		var q := Vector2(_alea.randf_range(-dx + 8, dx - 8), _alea.randf_range(-dz + 5, dz - 5))
		if not _libre(q, 1.1) or not dedans(q, 4.0) or rues.any(func(r: Rect2): return r.grow(0.8).has_point(q)):
			continue
		_objet(["ville/tonneau", "ville/caisses", "ressources/pallet-wood", "ville/tonneau", "ville/caisses", "foret/bush-1-e", "foret/bush-1-e", "foret/tree-1-a"][_alea.randi() % 8], q.x, q.y, _alea.randf() * TAU, 0.85)
	_cultiver()


## Cultures en rangs.
func _cultiver() -> void:
	for i in champs.size():
		var plants := cultures(champs[i], i, _alea)
		for d in plants:
			d["champ"] = i
		decor.append_array(plants)


static func cultures(c: Rect2, i: int, alea: RandomNumberGenerator) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	var plante: String = ["nature/crops-wheat-stage-b", "nature/crops-corn-stage-c", "nature/crop-carrot", "nature/crop-pumpkin"][i]
	var pas := 0.9 if i < 2 else 1.1
	var z := c.position.y + 0.8
	while z < c.end.y - 0.4:
		var x := c.position.x + 0.7
		while x < c.end.x - 0.4:
			if fposmod(x - c.position.x, 6.0) > 1.3 and alea.randf() > 0.06:
				l.append({"modele": plante, "x": x, "z": z + alea.randf_range(-0.1, 0.1), "rot": alea.randf() * TAU, "ech": alea.randf_range(0.75, 1.0), "solide": false})
			x += pas
		z += 1.1
	return l


func _objet(modele: String, x: float, z: float, rot: float, ech: float) -> void:
	decor.append({"modele": modele, "x": x, "z": z, "rot": rot, "ech": ech, "solide": true})


## Ce qu'un décor solide occupe au sol, autour de son pied.
static func emprise_decor(d: Dictionary) -> Rect2:
	var c := Vector2(d["x"], d["z"])
	if MobilierCasino.connait(d["modele"]):
		var m: Vector2 = MobilierCasino.demi(d["modele"]) * d["ech"]
		var q := Vector2(absf(cos(d["rot"])) * m.x + absf(sin(d["rot"])) * m.y, absf(sin(d["rot"])) * m.x + absf(cos(d["rot"])) * m.y)
		return Rect2(c - q, q * 2)
	var b := Modeles.maille(d["modele"]).get_aabb().size * d["ech"] as Vector3
	var r := clampf(maxf(b.x, b.z) / 2, 0.3, 2.6) if not tronc(d["modele"]) else 0.4
	return Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2)


## Un arbre ne gêne que par son tronc.
static func tronc(modele: String) -> bool:
	return modele.begins_with("foret/tree") or modele.begins_with("nature/tree")


## Petite ville à palissade, avec les commerces d'un village.
func bourgade() -> bool:
	return modele == "village" or modele in SPECIAUX


## Le point (en mètres autour du centre) est-il dans les remparts ?
func dedans(q: Vector2, marge := 0.0) -> bool:
	return absf(q.x) < dx - marge and absf(q.y) < dz - marge and absf(q.x) + absf(q.y) < dx + dz - coin - marge * 1.4


## Rien de sauvage ne pousse ici : dans les murs, contre les remparts et devant les portes.
func occupe(q: Vector2) -> bool:
	if dedans(q, -7.0):
		return true
	return rues.any(func(r: Rect2): return r.grow(4.0).has_point(q))


## Là où l'herbe ne perce pas : pavés, terre battue, champs et maisons.
func sans_herbe(q: Vector2) -> bool:
	if absf(q.x) > dx + 16.0 or absf(q.y) > dz + 16.0:
		return false
	return image_sol().get_pixel(int((q.x + dx + 16.0) / PAS), int((q.y + dz + 16.0) / PAS)).v > 0.1


## Le masque du sol, gardé pour être retouché quand le propriétaire bâtit.
func image_sol() -> Image:
	if _masque == null:
		_masque = masque()
	return _masque


## Position du monde -> mètres autour du centre.
func local(p: Vector3) -> Vector2:
	return Vector2(p.x - centre.x, p.z - centre.z)


func monde(q: Vector2, y := 0.0) -> Vector3:
	return centre + Vector3(q.x, y, q.y)


## Repère d'un bâtiment dans le monde.
func repere(t: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, t["rot"]), monde(Vector2(t["x"], t["z"])))


## Image du sol : rouge = pavés, vert = terre, bleu = potager.
func masque() -> Image:
	var larg := int((dx * 2 + 32) / PAS)
	var haut := int((dz * 2 + 32) / PAS)
	var img := Image.create(larg, haut, false, Image.FORMAT_RGB8)
	for c in cours + [cimetiere.grow(1.0)] + ([prison.grow(1.0)] if prison.has_area() else []):
		_remplir(img, c, Color(0, 1, 0))
	# Chemin de ronde le long des remparts
	for z in haut:
		for x in larg:
			var q := Vector2(x * PAS - dx - 16, z * PAS - dz - 16)
			if dedans(q, 0.4) and not dedans(q, 3.2):
				img.set_pixel(x, z, Color(0, 1, 0))
	for r in rues:
		_remplir(img, r, Color(1, 0, 0))
	_remplir(img, halle, Color(1, 0, 0))
	# Pas de porte jusqu'à la rue
	for t in terrains:
		_pas_de_porte(img, t)
	for c in champs:
		_remplir(img, c, Color(0, 0, 1))
	return img


func _pas_de_porte(img: Image, t: Dictionary) -> void:
	var b := repere(t)
	var x := Batiment.creer(t).porte.x
	for k in 5:
		var q := local(b * Vector3(x, 0, t["p"] / 2 + k * 0.6))
		_remplir(img, Rect2(q - Vector2.ONE * 0.9, Vector2.ONE * 1.8), Color(1, 0, 0))


## Comme _remplir, mais sans effacer les pavés déjà posés.
func _remplir_sous(img: Image, r: Rect2, c: Color) -> void:
	var a := Vector2i(((r.position + Vector2(dx + 16, dz + 16)) / PAS).round())
	for z in range(a.y, a.y + int(r.size.y / PAS)):
		for x in range(a.x, a.x + int(r.size.x / PAS)):
			if img.get_pixel(x, z).r < 0.5:
				img.set_pixel(x, z, c)


func _remplir(img: Image, r: Rect2, c: Color) -> void:
	img.fill_rect(Rect2i(Vector2i(((r.position + Vector2(dx + 16, dz + 16)) / PAS).round()), Vector2i((r.size / PAS).round())), c)
