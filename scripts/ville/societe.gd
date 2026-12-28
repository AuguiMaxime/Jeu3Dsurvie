class_name Societe
extends RefCounted
## La population et l'économie d'une ville, sans rien d'affiché : seul l'hôte la fait vivre.
## Tout part de vraies réserves : si on les pille la ville a faim, si on les remplit elle grandit.

# Ce que vaut un objet en repas d'une journée
const RATIONS := {"legumes": 1.0, "mais": 1.0, "citrouille": 2.0, "pain": 2.0, "baies": 0.25, "champignon": 0.2, "viande_crue": 0.5, "viande_cuite": 2.0, "soupe": 2.0}
# Métiers : nom au masculin, au féminin, lieu de travail
const METIERS := {
	"maire": ["maire", "maire", "mairie"], "garde": ["garde", "garde", "caserne"], "fermier": ["fermier", "fermière", "champs"], "boulanger": ["boulanger", "boulangère", "boulangerie"],
	"aubergiste": ["aubergiste", "aubergiste", "taverne"], "soignant": ["soignant", "soignante", "infirmerie"], "forgeron": ["forgeron", "forgeronne", "forge"], "marchand": ["marchand", "marchande", "halle"],
	"instituteur": ["instituteur", "institutrice", "ecole"], "pretre": ["gardien de la chapelle", "gardienne de la chapelle", "chapelle"], "magasinier": ["magasinier", "magasinière", "entrepot"],
	"macon": ["maçon", "maçonne", "chantier"], "bucheron": ["bûcheron", "bûcheronne", "bois"], "ferrailleur": ["ferrailleur", "ferrailleuse", "epaves"],
}
const PRENOMS_F := ["Alma", "Inès", "Jeanne", "Lucie", "Salomé", "Maya", "Odile", "Rose", "Sarah", "Yasmine", "Clara", "Élise", "Fatou", "Agathe", "Hélène", "Lina", "Margot", "Nina", "Paula", "Solène", "Thaïs", "Violette", "Zoé", "Aïcha", "Berthe", "Camille", "Diane", "Esther", "Flora", "Irène"]
const PRENOMS_H := ["Adam", "Basile", "Cédric", "Denis", "Émile", "Farid", "Gaspard", "Hugo", "Isaac", "Jules", "Karim", "Léon", "Marcel", "Noé", "Oscar", "Paul", "Quentin", "Rémi", "Samuel", "Théo", "Ulysse", "Victor", "Walid", "Yann", "Zacharie", "Armand", "Bastien", "Côme", "Félix", "Gabin"]
const NOMS := ["Arnaud", "Besson", "Caron", "Delmas", "Estève", "Faure", "Garnier", "Hamdi", "Imbert", "Joly", "Kessler", "Lambert", "Marchal", "Naudin", "Ollivier", "Perrin", "Quentel", "Roussel", "Savary", "Tessier", "Urbain", "Vasseur", "Weber", "Benali", "Charpin", "Diallo", "Fontaine", "Guérin", "Leclerc", "Moreau", "Nguyen", "Pasquier", "Renard", "Simon", "Traoré", "Vidal"]
const COFFRE := 24
const COFFRES := 7          # réserves d'une ville ; chaque grenier ajouté en apporte cinq
# Ce que la forge fabrique : [combien en garder, ce que ça coûte]
const ATELIER := {"hache_fer": [2, {"ferraille": 4, "bois": 2}], "pioche_fer": [2, {"ferraille": 4, "bois": 2}], "machette": [2, {"ferraille": 5}], "massue": [2, {"bois": 6}],
	"lance": [3, {"bois": 4}], "fleche": [60, {"bois": 1}], "epee": [1, {"ferraille": 7}], "carreau": [30, {"bois": 1}], "balle_pistolet": [48, {"ferraille": 1}], "armure": [1, {"ferraille": 8, "tissu": 2}], "torche": [6, {"bois": 2}], "planche": [40, {"bois": 1}]}
# Ce que la forge d'une ville possédée sait fondre en plus
const FONTE := {"lingot_fer": [40, {"minerai_fer": 2, "bois": 1}], "lingot_cuivre": [40, {"minerai_cuivre": 2, "bois": 1}]}
const PAR_LOT := {"fleche": 10, "planche": 6, "carreau": 10, "balle_pistolet": 10}
# Heures de travail d'un forgeron pour un lot ; les armes et les outils en demandent PIECE_LONGUE
const FACONS := {"lingot_fer": 0.5, "lingot_cuivre": 0.5, "planche": 1.0, "fleche": 1.0, "carreau": 1.0, "balle_pistolet": 1.0, "torche": 1.0}
const PIECE_LONGUE := 3.5
# Ce que les marchands ramènent de leurs tournées : [combien en garder, combien par voyage]
const IMPORTS := {"cartouche": [30, 6], "balle_fusil": [40, 10], "poudre": [12, 4], "mecanisme": [3, 1], "arbalete": [1, 1], "revolver": [1, 1], "carabine": [1, 1], "mitraillette": [1, 1], "fusil_assaut": [1, 1], "grenade": [4, 1], "mine": [2, 1], "katana": [1, 1], "arc": [2, 1], "manteau": [2, 1], "collier": [3, 1], "gourde_vide": [4, 1], "eau_propre": [6, 2], "antidote": [3, 1], "bandage": [10, 2], "corde": [14, 3], "tissu": [24, 4], "cuir": [12, 2], "lingot_fer": [12, 2]}
const COUT_MAISON := {"bois": 40, "pierre": 25}
const COUT_RENOVATION := {"bois": 15}
const ADULTE := 8          # jours de jeu pour qu'un enfant grandisse

# --- Gouvernement ---
# Impôt : [nom, éclats par adulte et par jour, effet sur l'humeur]
const IMPOTS := [["Aucun", 0, 0.12], ["Léger", 2, 0.05], ["Normal", 4, 0.0], ["Lourd", 7, -0.32]]
# Rations : [nom, part d'un repas normal, effet sur l'humeur]
const PORTIONS := [["Réduites", 0.7, -0.22], ["Normales", 1.0, 0.0], ["Généreuses", 1.3, 0.12]]
const SOLDE := 6           # éclats par garde et par jour
const TRESOR_LIBRE := 3000 # une ville sans propriétaire n'entasse pas au-delà
const HUMEUR := 0.7
const REVOLTE := 0.18      # sous ce niveau trois jours de suite, la ville chasse son propriétaire
const REGLABLES := ["garde", "bucheron", "macon", "ferrailleur", "forgeron", "marchand", "boulanger", "soignant"]
const MAX_POSTES := 24
# Ce qu'un blob sait faire en ville : tout, sauf monter la garde (les zombies l'ignorent et il aime tout le monde)
const CORVEES := ["fermier", "bucheron", "macon", "ferrailleur", "boulanger", "forgeron", "soignant", "aubergiste", "magasinier", "instituteur", "marchand"]
const BRAS_PAR_CHAMP := 8

# --- Champs d'une ville possédée : semer, arroser, récolter, heure par heure ---
# Plante : [heures pour mûrir, récolte d'un champ]
const PLANTES := {"legumes": [22.0, 26.0], "mais": [30.0, 36.0], "citrouille": [36.0, 21.0], "ble": [26.0, 40.0]}
const SEMIS := 16.0          # heures de travail d'un fermier pour semer un champ
const RECOLTE := 24.0        # et pour le récolter
const SOIF := 45.0           # % d'eau sous lequel on arrose
const SECHE := 100.0 / 24.0  # % d'eau perdus par heure
const PLUIE_TERRE := 40.0    # % d'eau gagnés par heure de forte pluie
const ARROSAGE := 10.0       # eau pour rendre 50 % à un champ
const CITERNE := 120.0       # ce que contient un récolteur d'eau
const PLUIE_CITERNE := 14.0  # par heure de forte pluie
const ROSEE := 0.8           # par heure, même par temps sec
# Naissances : [nom, facteur]
const NAISSANCES := [["Attendre", 0.0], ["Laisser faire", 1.0], ["Encourager", 2.2]]
const PETIT_BOURG := 6     # en dessous, une ville neuve n'attire ni horde ni révolte
const ACCUEIL := 4.0       # heures de marche d'un nouveau venu envoyé en ville
# Structures défensives : un niveau par porte de la ville
const DEFENSES := {
	"archers": {"nom": "Postes d'archers", "max": 3, "cout": {"bois": 40, "ferraille": 10}, "prix": 180, "desc": "Des archers en haut des tours tirent sur les zombies et les ennemis. Une porte par niveau."},
	"pieux": {"nom": "Pieux devant les portes", "max": 3, "cout": {"bois": 35}, "prix": 60, "desc": "Des rangées de pieux blessent les assaillants. Une porte par niveau."},
	"palissade": {"nom": "Palissade", "max": 1, "cout": {"bois": 80}, "prix": 0, "desc": "Une enceinte de rondins avec deux portails. Les zombies ne se promènent plus en ville, et les archers ont où se poster."},
	"cloche": {"nom": "Cloche d'alarme", "max": 1, "cout": {"ferraille": 25, "bois": 15}, "prix": 120, "desc": "Dès qu'une attaque arrive, tous les gardes accourent. Face à des soldats, les habitants s'enferment."},
}

var nom := "Hauteroche"
var proprietaire := ""      # identifiant du joueur qui possède la ville ; vide = elle se gouverne seule
var faction := "libres"     # sa faction d'origine ; elle la retrouve quand son propriétaire s'en va
var tresor := 400           # éclats de la ville : impôts, solde des gardes, travaux
var impot := 2
var portion := 1
var humeur := HUMEUR        # ce que les habitants pensent de leur propriétaire
var colere := 0             # jours d'humeur noire d'affilée
var voulus := {}            # postes fixés par le propriétaire : métier -> nombre ; les autres se règlent seuls
var commande := ""          # parties d'avant : ce que la forge fabriquait en priorité
var commandes: Array = []   # ce que la forge fabrique tant qu'il y a de quoi ; vide = ce qui manque
var blobs := 0              # blobs qui vivent ici ; recompté par Gouvernement
var defenses := {}          # structure -> niveau
var travaux := {}           # structure en construction : {quoi, avance}
var partage := true         # les compagnons du propriétaire se servent aussi dans les réserves
var bilan := {}             # recettes et dépenses de la veille
var nb_portes := 3
var fondee := false         # partie de rien : elle n'a que ce que son fondateur bâtit
var comptoirs: Array = []   # métier de chaque commerce, du premier à ouvrir au dernier (voir Boutiques)
var marchands_venus := false     # les marchands spécialisés se sont installés (parties d'avant)
var champs_plus := 0        # parcelles ajoutées par le propriétaire
var etals_plus := 0
var ouvriers := {}          # métier -> force des blobs qui travaillent ici ; recompté par Ville
var en_route: Array = []    # [heure d'arrivée, fiche] : ceux qu'on a envoyés ici
var gens := {}              # id -> fiche d'habitant
var enfants := {}           # id -> fiche, comme les habitants ; « age » est en jours, jusqu'à ADULTE
var cultures := {}          # champ -> {plante, phase (semer, pousse, recolte), avance, pousse, eau}
var choix_plantes := {}     # champ -> plante voulue par le propriétaire
var eau := 0.0              # dans les récolteurs d'eau
var citernes := 0
var naissances := 1
var produit := {}           # ce qui est entré dans les réserves aujourd'hui
var produit_hier := {}
var meteo := func(_h: float) -> float: return 0.0       # force de la pluie à une heure donnée ; voir Ville
var champs_origine := 0
var richesse := 1.0          # selon son PIB, et l'équipement de ses gardes (voir Nations)
var armement := 1
var eteinte := false         # plus personne : elle attend qu'une faction la reprenne
var pieces_eau := 0         # récupérateurs posés en ville par les joueurs
var lots: Array = []        # un par terrain : {etat, avance, vide}, et {maitre, nom} pour une maison achetée par un joueur
var maisons_a_vendre := 0           # maisons que la ville propose aux joueurs, celles déjà achetées comprises
var coffres: Array = []     # réserves : trois coffres de vivres, deux de matériaux, deux pour l'arrière-boutique du marché
var journal: Array = []     # [jour, texte]
var histoire: Array = []    # [jour, habitants, jours de vivres]
var tombes: Array = []      # noms des morts
var peur := 0.0             # massacres et pillages : la ville met du temps à s'en remettre
var faim := 0               # jours de famine d'affilée
var fait := 0.0             # heure absolue jusqu'où la vie a été simulée
var ventes := {}            # visiteurs du jour : {jour, argent, hier, objets, heures} (voir Negoce)
var en_vente := {}          # objet -> vrai ou faux, quand le propriétaire en a décidé lui-même
var _suivant := 1
var _reste := {}            # fractions de production

# Ce qui a changé depuis la dernière lecture, pour l'affichage
var arrives: Array = []
var partants: Array = []
var changes: Array = []
var grandis: Array = []     # enfants dont la taille a changé, ou devenus adultes

var _lits: Array = []       # lits par terrain
var _types: Array = []
var _logement: Array = []


func preparer(plan: PlanVille) -> void:
	nb_portes = plan.portes.size()
	fondee = plan.modele == "fondee"
	maisons_a_vendre = {"ville": 4, "village": 2}.get(plan.modele, 0)
	champs_origine = plan.champs.size()
	reprendre_comptoirs(plan)
	for t in plan.terrains:
		decrire_lot(t)


## Lits et usage d'un terrain, déduits de son plan.
func decrire_lot(t: Dictionary) -> void:
	var n := 0
	for p in Batiment.creer(t).places:
		n += int(p["genre"] == "lit")
	_lits.append(n)
	_types.append(t["type"])
	_logement.append(t["logement"])


func ajouter_lot(t: Dictionary) -> void:
	decrire_lot(t)
	lots.append({"etat": "chantier", "avance": 0.0, "vide": 0})
	changes.append(lots.size() - 1)


## Une ville neuve : une mairie, des caisses vides et personne encore.
func fonder_vide(jour: int, heure: float) -> void:
	fait = jour * 24.0 + heure
	tresor = 0
	for i in COFFRES:
		coffres.append(Inventaire.vide(COFFRE))
	for i in _types.size():
		lots.append({"etat": "habitee", "avance": 1.0, "vide": 0})
	noter(jour, "La ville est fondée. Il reste tout à bâtir.")
	histoire.append([jour, 0, 0.0])


## Cinq caisses de plus par grenier ajouté.
func agrandir_reserves(terrains: Array) -> void:
	var greniers := 0
	for i in terrains.size():
		greniers += int(terrains[i]["type"] == "entrepot")
	var voulu := COFFRES + 5 * (greniers - int(not fondee))
	while coffres.size() < voulu:
		coffres.append(Inventaire.vide(COFFRE))


func compter_parcelles(l: Array) -> void:
	champs_plus = l.filter(func(p): return p["genre"] == "champ").size()
	etals_plus = l.filter(func(p): return p["genre"] == "etal").size()
	citernes = l.filter(func(p): return p["genre"] == "citerne").size()
	eau = minf(eau, eau_max())
	var cles := PlanVille.cles_champs(champs_origine, l)
	for cle: String in cultures.keys():
		if not cle in cles:
			cultures.erase(cle)
			choix_plantes.erase(cle)
	for cle: String in cles:
		if not cultures.has(cle):
			cultures[cle] = {"plante": PLANTE_ORIGINE[int(cle) % 4] if cle.is_valid_int() else "legumes", "phase": "semer", "avance": 0.0, "pousse": 0.0, "eau": 60.0}


## Bâtiments debout de ce type.
func debout(type: String) -> int:
	var n := 0
	for i in lots.size():
		n += int(_types[i] == type and lots[i]["etat"] == "habitee")
	return n


## Y a-t-il de quoi exercer ce métier ?
func praticable(metier: String) -> bool:
	match METIERS[metier][2]:
		"halle":
			return not fondee or etals_plus > 0
		"caserne":                     # un village a ses gardes, même sans caserne
			return not fondee or debout("caserne") > 0
		"champs", "chantier", "bois", "epaves":
			return true
	return debout(METIERS[metier][2]) > 0


## Force de travail d'un métier : habitants et blobs, chacun selon son ardeur.
func bras(metier: String) -> float:
	var n: float = ouvriers.get(metier, 0.0)
	for g in gens.values():
		if g["metier"] == metier:
			n += rendement(g)
	return n


## Ce que vaut une journée de cet habitant. Sans propriétaire, tout le monde se vaut.
func rendement(g: Dictionary) -> float:
	if proprietaire == "":
		return 1.0
	if g.get("refus", -1) == int(fait) / 24:
		return 0.0
	var r := 1.0
	if g["logis"] < 0:         # une nuit dehors, et la journée est longue
		r = 0.85
	if g.get("tache", "") != "":
		r *= {aime(g): 1.3, deteste(g): 0.6}.get(g["metier"], 1.0)
	return r * (1.0 - 0.5 * g.get("captif", 0.0))


## Chacun a un métier qu'il aime et un qu'il déteste, pour toute la vie.
static func aime(g: Dictionary) -> String:
	return GOUTS[hash(g["nom"]) % GOUTS.size()]


static func deteste(g: Dictionary) -> String:
	return GOUTS[(hash(g["nom"]) % GOUTS.size() + 1 + hash(g["nom"] + "!") % (GOUTS.size() - 1)) % GOUTS.size()]


const GOUTS := ["fermier", "garde", "bucheron", "macon", "ferrailleur", "forgeron", "marchand", "boulanger", "soignant"]
# Tout ce que le propriétaire peut confier à quelqu'un
const TACHES := GOUTS + ["aubergiste", "magasinier", "instituteur", "pretre"]


## Le propriétaire donne une tâche ; vide = il choisit lui-même. Renvoie ce qu'il répond.
func confier(id: int, metier: String) -> String:
	var g: Dictionary = gens[id]
	if metier == "":
		g.erase("tache")
		g.erase("refus")
		_embaucher()
		return "%s fera ce qu'il y a à faire." % g["nom"]
	if not praticable(metier):
		return "Il faut d'abord un bâtiment pour ce métier : %s." % LIEUX.get(METIERS[metier][2], METIERS[metier][2])
	g["tache"] = metier
	g.erase("refus")
	_embaucher()
	var titre := metier_de(g)
	if metier == deteste(g):
		return "%s devient %s, mais en traînant les pieds." % [g["nom"], titre]
	return "%s devient %s%s." % [g["nom"], titre, " avec plaisir" if metier == aime(g) else ""]


const LIEUX := {"halle": "un étal", "caserne": "une caserne", "boulangerie": "une boulangerie", "taverne": "une auberge", "infirmerie": "une infirmerie", "forge": "une forge", "ecole": "une école", "chapelle": "une chapelle", "entrepot": "un grenier"}


## Métiers qu'on ne peut pas encore confier, et ce qu'il faut bâtir.
func metiers_fermes() -> Array:
	return TACHES.filter(func(m): return not praticable(m)).map(func(m): return [m, LIEUX.get(METIERS[m][2], "")])


## Quelqu'un vient vivre ici : trouvé, aidé ou enlevé. Il garde son nom et son visage.
func accueillir(fiche: Dictionary, jour: int, captif := false) -> int:
	var id := _suivant
	_suivant += 1
	var g := fiche.duplicate(true)
	for cle in ["tache", "refus", "mission", "captif"]:
		g.erase(cle)
	g.merge({"id": id, "metier": "", "logis": -1, "lit": -1, "depuis": jour}, true)
	if captif:
		g["captif"] = 1.0
	gens[id] = g
	arrives.append(id)
	_loger()
	_embaucher()
	noter(jour, "%s est amené%s ici de force." % [g["nom"], "e" if g["femme"] else ""] if captif else "%s s'installe en ville." % g["nom"])
	return id


## Une fiche neuve, sans la faire vivre ici : pour ceux qu'on rencontre dehors.
static func fiche_neuve() -> Dictionary:
	var s := Societe.new()
	var id := s._naturaliser(randi_range(18, 58), 0)
	return s.gens[id]


## Ceux qu'on a enlevés s'habituent, ou s'enfuient. Ceux à qui on a donné une tâche peuvent bouder.
func _caracteres(jour: int) -> void:
	for id: int in gens.keys():
		var g: Dictionary = gens[id]
		if g.get("mission", false):
			continue
		var c: float = g.get("captif", 0.0)
		if c > 0.0:
			if randf() < 0.22 * c * (1.3 - humeur) / (1.0 + effectif("garde") * 0.5):
				noter(jour, "%s s'est enfui%s pendant la nuit." % [g["nom"], "e" if g["femme"] else ""])
				gens.erase(id)
				partants.append([id, "depart"])
				continue
			c -= 0.12 + 0.2 * humeur
			if c <= 0.05:
				g.erase("captif")
				noter(jour, "%s ne pense plus à partir : c'est chez lui, maintenant." % g["nom"] if not g["femme"] else "%s ne pense plus à partir : c'est chez elle, maintenant." % g["nom"])
			else:
				g["captif"] = c
		if g.get("tache", "") == "":
			continue
		var envie := 0.03 + (0.17 if g["metier"] == deteste(g) else 0.0) + 0.3 * c + maxf(0.5 - humeur, 0.0) * 0.5
		if g["metier"] == aime(g):
			envie *= 0.3
		if randf() < envie:
			g["refus"] = jour
			noter(jour, "%s refuse de travailler aujourd'hui." % g["nom"])


func fonder(graine: int, jour: int, heure: float) -> void:
	seed(graine)
	fait = jour * 24.0 + heure
	for i in 7:
		coffres.append(Inventaire.vide(COFFRE))
	for o: Array in [["legumes", 380], ["pain", 40], ["baies", 40], ["bois", 110], ["pierre", 70], ["ferraille", 45], ["planche", 30], ["tissu", 20], ["bandage", 6]]:
		deposer(o[0], o[1])
	for o: String in ATELIER:
		deposer(o, ATELIER[o][0])
	for o: String in IMPORTS:
		deposer(o, IMPORTS[o][0])
	# Une partie des maisons attend encore des habitants
	var maisons := []
	for i in _types.size():
		lots.append({"etat": "habitee", "avance": 1.0, "vide": 0})
		if _logement[i] and _types[i] != "immeuble":
			maisons.append(i)
	maisons.shuffle()
	var part := 1.0 if maisons.size() > 15 else maisons.size() / 24.0      # un village a moins de ruines et de monde
	for k in maisons.size():
		if k < int(7 * part):
			lots[maisons[k]]["etat"] = "abandonnee"
		elif k < int(11 * part):
			lots[maisons[k]] = {"etat": "libre", "avance": 0.0, "vide": 0}
		elif k == int(11 * part):
			lots[maisons[k]] = {"etat": "chantier", "avance": 0.4, "vide": 0}
	marchands_venus = true
	for k in (58 if part == 1.0 else 17) + comptoirs.size() / 2:
		_naturaliser(randi_range(19, 68), jour - randi_range(5, 400))
	for age in [2, 3, 5, 6, 7, 1, 4]:
		_naitre(age, jour - age)
	_loger()
	_embaucher()
	arrives.clear()
	changes.clear()
	noter(jour, "La ville tient bon derrière ses remparts.")
	histoire.append([jour, population(), jours_de_vivres()])
	randomize()


func population() -> int:
	return gens.size() + enfants.size()


func noter(jour: int, texte: String) -> void:
	journal.append([jour, texte])
	if journal.size() > 40:
		journal.pop_front()


# ============================================================ Réserves

func stock(objet: String) -> int:
	var n := 0
	for c in coffres:
		n += Inventaire.compter(c, objet)
	return n


## Range des objets dans les réserves. Renvoie ce qui n'a pas trouvé de place.
func deposer(objet: String, n: int) -> int:
	var ordre: Array = [0, 1, 2, 3, 4, 5, 6] if RATIONS.has(objet) else ([5, 6, 4, 3] if ATELIER.has(objet) or IMPORTS.has(objet) else [3, 4, 5, 6, 2])
	ordre += range(COFFRES, coffres.size())
	if fondee and not RATIONS.has(objet):
		ordre += [1, 0]            # quelques caisses pour tout ranger : on se serre
	for i: int in ordre:
		if n > 0:
			n = Inventaire.ajouter(coffres[i], objet, n)
	return n


## Sort des objets des réserves. Renvoie combien ont vraiment été pris.
func prelever(objet: String, n: int) -> int:
	var reste := n
	for c in coffres:
		reste = Inventaire.retirer(c, objet, reste)
	return n - reste


func rations() -> float:
	var r := 0.0
	for o: String in RATIONS:
		r += stock(o) * RATIONS[o]
	return r


func besoin_par_jour() -> float:
	return maxf(gens.size() + enfants.size() * 0.5, 0.5) * PORTIONS[portion][1]


func jours_de_vivres() -> float:
	return rations() / besoin_par_jour()


func _payer(cout: Dictionary) -> bool:
	for o: String in cout:
		if stock(o) < cout[o]:
			return false
	for o: String in cout:
		prelever(o, cout[o])
	return true


# --- Ce que la ville vend aux visiteurs ---

const JOURS_GARDES := 5.0        # vivres qu'on ne vend jamais
const GARDER := {"bois": 60, "pierre": 40, "ferraille": 25, "planche": 20}

## Vivres et matériaux se vendent d'office ; le reste, seulement si le propriétaire le décide.
func vend(o: String) -> bool:
	return en_vente.get(o, RATIONS.has(o) or GARDER.has(o))


## Objet -> combien d'exemplaires un visiteur peut emporter.
func a_vendre() -> Dictionary:
	var r := {}
	var trop := rations() - besoin_par_jour() * JOURS_GARDES
	for x: Array in _inventaire():
		var o: String = x[0]
		if not vend(o):
			continue
		var n: int = x[1] - GARDER.get(o, 0)
		if RATIONS.has(o):
			n = mini(x[1], int(maxf(trop, 0.0) / RATIONS[o]))
			trop -= n * RATIONS[o]
		if n > 0:
			r[o] = n
	return r


## [objet, nombre] de tout ce qui a un prix dans les réserves.
func _inventaire() -> Array:
	var n := {}
	for c: Array in coffres:
		for x in c:
			if x != null and DB.VALEURS.has(x["id"]):
				n[x["id"]] = n.get(x["id"], 0) + x["n"]
	var r := []
	for o: String in DB.VALEURS:
		if n.has(o):
			r.append([o, n[o]])
	return r


func dossier_commerce() -> Dictionary:
	var dispo := a_vendre()
	var etal := {}
	for x: Array in _inventaire():
		etal[x[0]] = [x[1], dispo.get(x[0], 0), vend(x[0])]
	return {"argent": ventes.get("argent", 0), "hier": ventes.get("hier", 0), "etal": etal}


# ============================================================ Habitants

func _naturaliser(age: int, depuis: int) -> int:
	var femme := randf() < 0.5
	var id := _suivant
	_suivant += 1
	var prenoms := PRENOMS_F if femme else PRENOMS_H
	var complet := ""
	for essai in 30:
		complet = "%s %s" % [prenoms.pick_random(), NOMS.pick_random()]
		if not complet in tombes and not gens.values().any(func(g): return g["nom"] == complet):
			break
	gens[id] = {"id": id, "nom": complet, "femme": femme, "age": age, "metier": "", "logis": -1, "lit": -1, "depuis": depuis,
		"apparence": _apparence(femme, age),
		"taille": randf_range(1.60, 1.74) if femme else randf_range(1.70, 1.87), "pv": 60.0}
	arrives.append(id)
	return id


## Un visage à soi, gardé toute la vie.
func _apparence(femme: bool, age: int) -> Dictionary:
	var a := Apparence.hasard()
	a["visage"] = 1 if femme else (2 if age > 42 else 0)
	a["barbe"] = 0 if femme or randf() < 0.4 else randi_range(1, 4)
	a["coiffure"] = [1, 2, 3, 3, 4, 4, 5, 5, 7].pick_random() if femme else [0, 1, 1, 2, 2, 7].pick_random()
	a["cheveux"] = [7, 8].pick_random() if age > 55 else randi() % 7
	a["haut"] = [0, 1, 1].pick_random()
	a["sac"] = 0
	a["gants"] = 0
	a["taille"] = 1.0
	return a


func _lits_pris(i: int) -> Array:
	var r := []
	for g in gens.values() + enfants.values():
		if g["logis"] == i:
			r.append(g["lit"])
	return r


func lits_total() -> int:
	var n := 0
	for i in lots.size():
		if habitable(i) and (_logement[i] or _types[i] == "caserne"):
			n += _lits[i]
	return n


func sans_lit() -> int:
	return (gens.values() + enfants.values()).filter(func(g): return g["logis"] < 0).size()


## Un lit que personne n'occupe : [terrain, lit], hors de ceux déjà promis. Pour les blobs.
func lit_vide(promis: Array) -> Array:
	for i in lots.size():
		if habitable(i) and (_logement[i] or _types[i] == "caserne"):
			var pris := _lits_pris(i)
			for k: int in _lits[i]:
				if not k in pris and not [i, k] in promis:
					return [i, k]
	return []


func habitable(i: int) -> bool:
	return lots[i]["etat"] == "habitee" and _lits[i] > 0


func lits_libres() -> int:
	var n := 0
	for i in lots.size():
		if habitable(i) and _logement[i]:
			n += _lits[i] - _lits_pris(i).size()
	return n


## Lits où quelqu'un de plus peut s'installer : un blob compte comme un habitant.
func places_libres() -> int:
	return maxi(mini(lits_libres(), lits_total() - gens.size() - enfants.size() - blobs), 0)


func blobs_dehors() -> int:
	return clampi(blobs - (lits_total() - gens.size() - enfants.size() + sans_lit()), 0, blobs)


## Marchands, humains et blobs.
func marchands() -> int:
	return effectif("marchand") + roundi(ouvriers.get("marchand", 0.0) / 0.6)


## Donne un lit à chacun. Les gardes dorment à la caserne (les autres aussi, faute de mieux, si le propriétaire manque de place), l'aubergiste et le boulanger au-dessus de leur salle.
func _loger() -> void:
	for g in gens.values() + enfants.values():
		if g["logis"] >= 0 and not habitable(g["logis"]):
			g["logis"] = -1
	for g in gens.values() + enfants.values():
		if g["logis"] >= 0:
			continue
		var parent: Dictionary = gens.get(g.get("mere", -1), {})      # un enfant dort chez sa mère s'il y a de la place
		var choix := []
		for i in lots.size():
			if habitable(i) and (_logement[i] or (_types[i] == "caserne" and (g["metier"] == "garde" or proprietaire != ""))):
				var libres := _lits[i] - _lits_pris(i).size() as int
				if libres > 0:
					# On remplit d'abord les maisons déjà habitées
					choix.append([float(libres) / _lits[i] - ((2.0 if g["metier"] == "garde" else -2.0) if _types[i] == "caserne" else 0.0) - (3.0 if parent.get("logis", -1) == i else 0.0) + g["id"] % 7 * 0.01, i])
		if choix.is_empty():
			continue
		choix.sort()
		g["logis"] = choix[0][1]
		var pris := _lits_pris(g["logis"])
		for k in _lits[g["logis"]]:
			if not k in pris:
				g["lit"] = k
				break


func effectif(metier: String) -> int:
	return gens.values().filter(func(g): return g["metier"] == metier).size()


## Combien de bras par métier pour cette population. Les champs prennent tous les autres.
func _postes() -> Dictionary:
	var n := gens.size()
	if fondee:
		return _postes_neufs(n)
	var r := {"maire": 1, "garde": clampi(int(n / 9.0 * (richesse if proprietaire == "" else 1.0)), 1, 18), "soignant": clampi(n / 25, 1, 3), "boulanger": clampi(n / 25, 1, 3), "aubergiste": clampi(n / 30, 1, 2), "magasinier": 1,
		"macon": clampi(n / 25, 1, 3), "bucheron": clampi(n / 18, 1, 5), "forgeron": clampi(n / 30, 0, 2), "marchand": _marchands_voulus(), "ferrailleur": clampi(n / 28, 0, 3), "instituteur": int(n > 25), "pretre": int(n > 35)}
	# Ce que le propriétaire a fixé passe avant, tant qu'il reste des bras
	var libres := n - 1
	for m: String in REGLABLES:
		if voulus.has(m):
			r[m] = clampi(voulus[m], 0, maxi(libres, 0))
		if not praticable(m):
			r[m] = 0
		libres -= r[m]
	return r


## Une ville neuve n'a pas tous les métiers : il faut des bras, et le bâtiment qui va avec.
func _postes_neufs(n: int) -> Dictionary:
	var ouvrage := not travaux.is_empty() or lots.any(func(l): return l["etat"] == "chantier")
	var r := {"maire": int(n >= 8), "garde": n / 6, "soignant": clampi(n / 10, int(n >= 5), 3), "boulanger": clampi(n / 12, int(n >= 6), 3), "aubergiste": int(n >= 10), "magasinier": int(n >= 14),
		"macon": clampi(n / 6, 1, 4) if ouvrage and n >= 2 else 0, "bucheron": clampi(n / 6, int(n >= 4), 5), "forgeron": clampi(n / 14, int(n >= 7), 2), "marchand": clampi(n / 10, int(n >= 5), 4),
		"ferrailleur": clampi(n / 12, 0, 3), "instituteur": int(n >= 16), "pretre": int(n >= 20)}
	var libres := n
	for m: String in r:
		if voulus.has(m):
			r[m] = clampi(voulus[m], 0, libres)
		if not praticable(m):
			r[m] = 0
		r[m] = mini(r[m], maxi(libres, 0))
		libres -= r[m]
	return r


## Répartit le travail en changeant le moins de monde possible.
func _embaucher() -> void:
	for g in gens.values():
		var t: String = g.get("tache", "")
		if t != "" and not g.get("mission", false):
			g["metier"] = t if praticable(t) else "fermier"
	var postes := _postes()
	var disette := jours_de_vivres() < 3.0
	for m: String in postes:
		var ouverts: int = postes[m]
		if disette and not voulus.has(m) and not m in ["maire", "garde", "boulanger", "soignant"]:
			ouverts = mini(ouverts, 1 if m != "marchand" or proprietaire != "" else ceili(ouverts / 2.0))       # tout le monde aux champs
		# Partis en mission ou nommés par le propriétaire : ceux-là gardent leur place
		var garde := func(g: Dictionary) -> bool: return g.get("mission", false) or g.get("tache", "") == m
		var la := gens.values().filter(func(g): return g["metier"] == m)
		la.sort_custom(func(a, b): return garde.call(a) and not garde.call(b))
		while la.size() > ouverts and not garde.call(la[-1]):
			la.pop_back()["metier"] = ""
		if la.size() < ouverts:
			for g in gens.values():
				if g["metier"] in ["", "fermier"] and g.get("tache", "") == "" and la.size() < ouverts and not (m == "maire" and g["age"] < 35):
					g["metier"] = m
					la.append(g)
	for g in gens.values():
		if g["metier"] == "":
			g["metier"] = "fermier"
	_tenir_comptoirs()


# ============================================================ Commerces

func reprendre_comptoirs(plan: PlanVille) -> void:
	comptoirs = plan.boutiques().map(func(b): return b["genre"])


## Plus la ville est peuplée, plus elle a de commerces ouverts.
func _marchands_voulus() -> int:
	return clampi(gens.size() * 2 / 7, 0, comptoirs.size())


## Chaque marchand garde son commerce ; un nouveau prend le premier qui est fermé.
func _tenir_comptoirs() -> void:
	var pris := {}
	var sans := []
	for g in gens.values():
		if g["metier"] != "marchand":
			g.erase("comptoir")
		elif g.get("comptoir", -1) in range(comptoirs.size()) and not pris.has(g["comptoir"]):
			pris[g["comptoir"]] = true
		else:
			g.erase("comptoir")
			sans.append(g)
	for k in comptoirs.size():
		if not pris.has(k) and not sans.is_empty():
			sans.pop_front()["comptoir"] = k


## Une ville d'une partie commencée avant les marchands spécialisés : quelques-uns viennent s'y installer, une seule fois.
func installer_marchands(jour: int) -> void:
	if marchands_venus:
		return
	marchands_venus = true
	if not fondee and proprietaire == "" and gens.size() >= 8:
		for k in clampi(_marchands_voulus() - effectif("marchand"), 0, lits_libres()):
			_naturaliser(randi_range(22, 60), jour)
		_loger()
		noter(jour, "Des marchands se sont installés en ville.")
	_embaucher()


## Un habitant meurt, pour toujours.
func deces(id: int, jour: int, cause: String) -> void:
	if not gens.has(id):
		return
	var g: Dictionary = gens[id]
	gens.erase(id)
	tombes.append(g["nom"])
	peur = minf(peur + (0.12 if cause != "faim" else 0.03), 1.0)
	humeur = maxf(humeur - 0.03, 0.0)
	noter(jour, {"faim": "%s est mort%s de faim.", "zombie": "%s a été tué%s par les zombies.", "meurtre": "%s a été assassiné%s.", "guerre": "%s est tombé%s au combat."}.get(cause, "%s est mort%s.") % [g["nom"], "e" if g["femme"] else ""])


# ============================================================ Le temps qui passe

## Fait vivre la ville jusqu'à cette heure. Une nuit de sommeil du joueur est rattrapée ici.
func avancer(jour: int, heure: float) -> void:
	var but := jour * 24.0 + heure
	if but - fait > 24.0 * 30:
		fait = but - 24.0 * 30
	while fait + 1.0 <= but:
		fait += 1.0
		for e: Array in en_route.duplicate():
			if fait >= e[0]:
				en_route.erase(e)
				accueillir(e[1], int(fait) / 24)
		_heure(int(fait) % 24, int(fait) / 24)


func _produire(objet: String, n: float) -> void:
	_reste[objet] = _reste.get(objet, 0.0) + n
	var entier := int(_reste[objet])
	if entier > 0:
		_reste[objet] -= entier
		deposer(objet, entier)
		produit[objet] = produit.get(objet, 0) + entier


# ============================================================ Champs

const PLANTE_ORIGINE := ["ble", "mais", "legumes", "citrouille"]


func eau_max() -> float:
	return citernes * CITERNE + pieces_eau * Cultures.CUVE + (0.0 if fondee else CITERNE)


## Un champ d'une grande ville occupe plus de monde que ceux du propriétaire.
func _ampleur(cle: String) -> float:
	return 44.0 / BRAS_PAR_CHAMP / maxi(champs_origine, 1) if cle.is_valid_int() and not fondee else 1.0


## Une ville qui vient de changer de mains a des champs à tous les stades.
func _reprendre_champs() -> void:
	for cle: String in cultures:
		var c: Dictionary = cultures[cle]
		c.merge({"phase": "pousse", "avance": 0.0, "pousse": randf_range(0.3, 0.95), "eau": randf_range(50.0, 90.0)}, true)


## Pluie, soif et pousse : jour et nuit.
func _pousser() -> void:
	var pluie: float = meteo.call(fait)
	eau = minf(eau + citernes * (PLUIE_CITERNE * pluie + ROSEE) + (0.0 if fondee else 12.0), eau_max())
	for cle: String in cultures:
		var c: Dictionary = cultures[cle]
		if c["phase"] == "pousse" and c["eau"] > 0.0:
			c["pousse"] = minf(c["pousse"] + 1.0 / PLANTES[c["plante"]][0], 1.0)
			if c["pousse"] >= 1.0:
				c["phase"] = "recolte"
				c["avance"] = 0.0
		c["eau"] = clampf(c["eau"] + PLUIE_TERRE * pluie - SECHE, 0.0, 100.0)


## Une heure de travail aux champs. Renvoie les bras qui n'y ont rien trouvé à faire.
func _cultiver(force: float) -> float:
	var ordre := cultures.keys()
	ordre.sort_custom(func(a, b): return _urgence(cultures[a]) > _urgence(cultures[b]))
	for cle: String in ordre:
		var c: Dictionary = cultures[cle]
		var ampleur := _ampleur(cle)
		if c["eau"] < SOIF and c["phase"] == "pousse" and force > 0.0 and eau >= ARROSAGE * ampleur:
			eau -= ARROSAGE * ampleur
			c["eau"] = minf(c["eau"] + 50.0, 100.0)
			force = maxf(force - ampleur, 0.0)
		if c["phase"] == "pousse" or force <= 0.0:
			continue
		var total := (RECOLTE if c["phase"] == "recolte" else SEMIS) * ampleur
		var n := minf(minf(force, BRAS_PAR_CHAMP * ampleur), (1.0 - c["avance"]) * total)
		force -= n
		c["avance"] += n / total
		if c["phase"] == "recolte":
			_produire(c["plante"], PLANTES[c["plante"]][1] * ampleur * n / total * (1.0 + 0.15 * debout("grange") if fondee else 1.0))
		if c["avance"] >= 0.999:
			c["avance"] = 0.0
			if c["phase"] == "recolte":
				c["phase"] = "semer"
				c["plante"] = choix_plantes.get(cle, c["plante"])
			else:
				c["phase"] = "pousse"
				c["pousse"] = 0.0
	return force


func _urgence(c: Dictionary) -> float:
	return {"recolte": 2.0, "semer": 1.0}.get(c["phase"], 3.0 if c["eau"] < SOIF else 0.0) + c["avance"] * 0.5


## Les champs où il y a quelque chose à faire.
func champs_a_travailler() -> Array:
	return cultures.keys().filter(func(cle): return _urgence(cultures[cle]) >= 1.0 and (cultures[cle]["phase"] != "pousse" or eau >= ARROSAGE))


## Ce qu'on voit d'un champ : [plante, étape de pousse, dixièmes du champ debout]. Vide : ville sans propriétaire, toujours mûr.
func vue_champ(cle: String) -> Array:
	if proprietaire == "":
		return []
	var c: Dictionary = cultures[cle]
	match c["phase"]:
		"semer": return [c["plante"], 0, int(c["avance"] * 10.0)]
		"recolte": return [c["plante"], 3, int(c["avance"] * 10.0) - 10]
	return [c["plante"], Cultures.stade(c["pousse"]), 10]


func _heure(h: int, jour: int) -> void:
	if proprietaire != "":
		_pousser()
	if h >= 7 and h < 18:                 # onze heures de travail
		var ardeur := (1.0 - peur * 0.4) / 11.0
		if proprietaire != "":        # une ville heureuse travaille mieux
			ardeur *= 0.65 + humeur * 0.5
		_travailler_aux_defenses(jour)
		if proprietaire != "":
			_avancer_chantiers(jour)
		# Un champ occupe huit fermiers ; ceux qui n'en ont pas glanent de quoi ne pas mourir de faim
		var fermiers := bras("fermier")
		if proprietaire != "":        # de vrais champs, avec leurs saisons
			var oisifs := _cultiver(fermiers * ardeur * 11.0)
			if fondee:
				_produire("baies", oisifs / 11.0 * 2.6)
		else:
			var aux_champs := minf(fermiers, champs_plus * BRAS_PAR_CHAMP + (0 if fondee else 44))
			_produire("legumes", aux_champs * 2.35 * ardeur * (1.0 + 0.15 * debout("grange") if fondee else 1.0))
			if fondee:
				_produire("baies", (fermiers - aux_champs) * 2.6 * ardeur)
		_produire("bois", bras("bucheron") * 5.0 * ardeur)
		_produire("pierre", bras("macon") * 4.0 * ardeur)
		_produire("ferraille", bras("ferrailleur") * 3.0 * ardeur)
		if proprietaire != "":
			_forger(bras("forgeron") * ardeur * 11.0)
		# Le pain nourrit mieux que les légumes dont il est fait
		var fours := int(bras("boulanger"))
		while fours > 0 and stock("ble") >= 2:      # le blé d'abord : deux gerbes, une miche
			prelever("ble", 2)
			_produire("pain", 1.0)
			fours -= 1
		var fournee := mini(fours, stock("legumes") / 2)
		if fournee > 0 and stock("legumes") > gens.size():
			prelever("legumes", fournee)
			_produire("pain", fournee * 0.8)
	if h in [8, 12, 19]:
		_repas(besoin_par_jour() / 3.0)
	if h == 21:
		prelever("bois", int(ceil(gens.size() * 0.08)))
	if h == 6:
		_nouveau_jour(jour)


## Dans une ville possédée, les maçons et les blobs avancent les chantiers heure par heure, l'un après l'autre.
func _avancer_chantiers(jour: int) -> void:
	for i in lots.size():
		if lots[i]["etat"] == "chantier":
			batir_un_peu(i, bras("macon") * 0.03, jour)
			return


## Avance un chantier. Un grand bâtiment demande plus de travail qu'une maison.
func batir_un_peu(i: int, n: float, jour: int) -> void:
	var l: Dictionary = lots[i]
	l["avance"] += n * (1.0 if _types[i] in ["petite_maison", "maison"] else 0.65)
	if l["avance"] >= 0.999:
		l["etat"] = "habitee"
		l["avance"] = 1.0
		l["vide"] = 0
		noter(jour, "%s : le chantier est terminé." % Batiment.PLANS[_types[i]]["nom"])
		_loger()
		_embaucher()
	changes.append(i)


## Les maçons avancent la structure défensive en cours.
func _travailler_aux_defenses(jour: int) -> void:
	if travaux.is_empty():
		return
	travaux["avance"] += 0.035 * bras("macon")
	if travaux["avance"] >= 1.0:
		var quoi: String = travaux["quoi"]
		defenses[quoi] = defenses.get(quoi, 0) + 1
		travaux = {}
		noter(jour, "%s : c'est prêt." % DEFENSES[quoi]["nom"])


func niveau_max(quoi: String) -> int:
	if quoi == "palissade":
		return int(fondee)
	return mini(DEFENSES[quoi]["max"], nb_portes)


## Lance une structure défensive. Renvoie ce qui l'empêche, ou "".
func batir_defense(quoi: String) -> String:
	if not DEFENSES.has(quoi):
		return "?"
	var d: Dictionary = DEFENSES[quoi]
	if not travaux.is_empty():
		return "Les maçons ont déjà un chantier de défense."
	if defenses.get(quoi, 0) >= niveau_max(quoi):
		return "Tout est déjà construit."
	if fondee and quoi in ["archers", "pieux"] and defenses.get("palissade", 0) == 0:
		return "Il faut d'abord une palissade."
	if tresor < d["prix"]:
		return "Il manque %d %s dans le trésor de la ville." % [d["prix"] - tresor, "éclats"]
	if not _payer(d["cout"]):
		return "Il manque des matériaux dans les réserves de la ville."
	tresor -= d["prix"]
	travaux = {"quoi": quoi, "avance": 0.0}
	return ""


## Impôts le matin, puis solde des gardes. Une fois par jour.
func _finances(jour: int) -> void:
	var recettes: int = gens.size() * IMPOTS[impot][1]
	var solde := effectif("garde") * SOLDE
	tresor += recettes
	bilan = {"impots": recettes, "solde": mini(solde, tresor)}
	if tresor >= solde:
		tresor -= solde
	else:
		tresor = 0
		if proprietaire != "":
			humeur = maxf(humeur - 0.08, 0.0)
			var payes := maxi(effectif("garde") - 2, 0)
			voulus["garde"] = payes
			noter(jour, "Le trésor est vide : des gardes quittent leur poste.")
	if proprietaire == "":
		tresor = mini(tresor, TRESOR_LIBRE)


func humeur_visee() -> float:
	var h: float = HUMEUR + IMPOTS[impot][2] + PORTIONS[portion][2] - peur * 0.5
	if faim > 0:
		h -= 0.35
	elif jours_de_vivres() > 6.0:
		h += 0.08
	if gens.values().any(func(g): return g["logis"] < 0):
		h -= 0.06
	if fondee:           # la vie n'est pas faite que de travail
		h += 0.06 * mini(debout("taverne"), 1) + 0.04 * mini(debout("chapelle"), 1) + 0.04 * mini(debout("ecole"), 1)
	return clampf(h, 0.0, 1.0)


## L'humeur suit doucement la façon dont la ville est tenue.
func _juger(jour: int) -> void:
	humeur = lerpf(humeur, humeur_visee(), 0.3)
	if proprietaire == "":
		colere = 0
		return
	colere = colere + 1 if humeur < REVOLTE and (not fondee or gens.size() >= PETIT_BOURG) else 0
	if colere == 1:
		noter(jour, "La colère gronde : sans changement, la ville chassera son propriétaire.")


func revoltee() -> bool:
	return proprietaire != "" and colere >= 3


## La ville change de mains. Vide = elle se gouverne de nouveau seule.
func changer_de_mains(ident: String, jour: int, texte: String) -> void:
	if proprietaire == "" and ident != "":
		_reprendre_champs()
	proprietaire = ident
	colere = 0
	voulus = {}
	commande = ""
	commandes = []
	impot = 2
	portion = 1
	noter(jour, texte)
	mettre_en_vente()
	_loger()
	_embaucher()


# ============================================================ Attaques lointaines

## Gardes en ville, sans ceux partis en expédition.
func gardes_presents() -> Array:
	return gens.keys().filter(func(id): return gens[id]["metier"] == "garde" and not gens[id].get("mission", false))


func force_de_defense() -> float:
	return gardes_presents().size() * Nations.EQUIPEMENT[armement][2] * (1.0 + 0.15 * defenses.get("cloche", 0)) + 2.0 * defenses.get("archers", 0) + 1.2 * defenses.get("pieux", 0) + 2.0 * defenses.get("palissade", 0)


## Assaut que personne ne voit : le calcul remplace le combat. Renvoie les morts et si la ville a tenu.
func subir(force: float, jour: int, cause: String) -> Dictionary:
	var defense := force_de_defense() * randf_range(0.8, 1.2)
	var tenu := defense >= force
	var n := 0
	if tenu:
		n = int(randf() < force / maxf(defense, 1.0) * 0.6)
	else:
		n = clampi(ceili((force - defense) * randf_range(0.35, 0.6)), 1, maxi(gens.size() / 6, 1))
	n = mini(n, maxi(gens.size() - 4, 0))
	var ids := gens.keys().filter(func(id): return not gens[id].get("mission", false))
	ids.shuffle()
	n = mini(n, ids.size())
	# Les gardes sont en première ligne
	ids.sort_custom(func(a, b): return gens[a]["metier"] == "garde" and gens[b]["metier"] != "garde")
	var premiers := ids.slice(0, ceili(n * 0.6))
	var autres := ids.slice(premiers.size())
	autres.shuffle()
	var morts := []
	for id: int in premiers + autres.slice(0, n - premiers.size()):
		morts.append(gens[id]["nom"])
		deces(id, jour, cause)
		partants.append([id, cause])
	var pille := 0
	if not tenu:
		pille = tresor / 4 if cause == "guerre" else 0
		tresor -= pille
	return {"tenu": tenu, "morts": morts, "pille": pille}


## Ce que coûte un lot : dans la forge d'une ville possédée.
static func facon(o: String) -> Dictionary:
	return (ATELIER[o] if ATELIER.has(o) else FONTE[o])[1]


func place(objet: String) -> int:
	return coffres.reduce(func(n: int, c: Array) -> int: return n + Inventaire.place(c, objet), 0)


func a_de_quoi(cout: Dictionary) -> bool:
	return cout.keys().all(func(o: String) -> bool: return stock(o) >= cout[o])


## Heure par heure dans une ville possédée : la forge fait ce qu'on lui a demandé tant que les réserves ont de quoi, le moins fourni d'abord.
func _forger(force: float) -> void:
	if force <= 0.0:
		return
	_reste["forge"] = _reste.get("forge", 0.0) + force
	while true:
		var liste := commandes if not commandes.is_empty() else (FONTE.keys() + ATELIER.keys()).filter(func(o): return stock(o) < (ATELIER[o] if ATELIER.has(o) else FONTE[o])[0])
		var choix := liste.filter(func(o): return a_de_quoi(facon(o)) and place(o) >= PAR_LOT.get(o, 1))
		if choix.is_empty():
			_reste["forge"] = 0.0          # rien à faire : on ne prend pas d'avance
			return
		choix.sort_custom(func(a, b): return stock(a) < stock(b))
		var o: String = choix[0]
		var heures: float = FACONS.get(o, PIECE_LONGUE)
		if _reste["forge"] < heures:
			return
		_reste["forge"] -= heures
		_payer(facon(o))
		var n: int = PAR_LOT.get(o, 1)
		deposer(o, n)
		produit[o] = produit.get(o, 0) + n


## La forge travaille la ferraille, les marchands rentrent de tournée.
func _garnir_etals() -> void:
	for k in int(bras("forgeron") * 3.0) if proprietaire == "" else 0:        # sinon, voir _forger
		var manque := ATELIER.keys().filter(func(o): return stock(o) < ATELIER[o][0])
		if manque.is_empty():
			break
		var o: String = manque.pick_random()
		if _payer(ATELIER[o][1]):
			deposer(o, PAR_LOT.get(o, 1))
	for k in mini(int(bras("marchand") * 2.0), 10):
		var manque := IMPORTS.keys().filter(func(o): return stock(o) < IMPORTS[o][0])
		if manque.is_empty() or peur > 0.6:
			break
		var o: String = manque.pick_random()
		deposer(o, IMPORTS[o][1])


func _repas(besoin: float) -> void:
	_reste["faim"] = _reste.get("faim", 0.0) + besoin
	for o: String in RATIONS:
		var n := mini(int(_reste["faim"] / RATIONS[o]), stock(o))
		if n > 0:
			_reste["faim"] -= prelever(o, n) * RATIONS[o]
	if _reste["faim"] > besoin * 0.6 and rations() < 1.0:
		_reste["manque"] = _reste.get("manque", 0.0) + _reste["faim"] / besoin / 3.0
		_reste["faim"] = 0.0


func _nouveau_jour(jour: int) -> void:
	peur = maxf(peur * 0.82 - 0.01, 0.0)
	produit_hier = produit
	produit = {}
	_eduquer(jour)
	var manque: float = _reste.get("manque", 0.0)
	_reste["manque"] = 0.0
	if manque > 0.3:
		faim += 1
		_famine(jour)
	else:
		faim = 0
		if proprietaire != "":
			_naissances(jour)
		_grandir(jour)
	_finances(jour)
	_juger(jour)
	_batir(jour)
	mettre_en_vente()
	_caracteres(jour)
	_garnir_etals()
	_loger()
	_embaucher()
	histoire.append([jour, population(), jours_de_vivres()])
	if histoire.size() > 60:
		histoire.pop_front()


## D'abord des familles s'en vont, puis on meurt.
func _famine(jour: int) -> void:
	if faim == 1:
		noter(jour, "Les réserves sont vides. La ville a faim.")
	var n := ceili(gens.size() * (0.06 if faim < 3 else 0.1))
	var ids := gens.keys()
	ids.shuffle()
	for id: int in ids.slice(0, n):
		if gens.size() <= 4 and not fondee:
			return              # un noyau s'accroche : une ville ne disparaît pas toute seule
		if faim >= 3 and randf() < 0.45:
			deces(id, jour, "faim")
			partants.append([id, "faim"])
		else:
			noter(jour, "%s quitte la ville pour chercher à manger." % gens[id]["nom"])
			gens.erase(id)
			partants.append([id, "depart"])


## Une ville qui mange bien attire du monde, sauf si la peur y règne.
func _grandir(jour: int) -> void:
	var vivres := jours_de_vivres()
	var libres := places_libres()
	if eteinte or vivres < 3.5 or libres <= 0:
		return
	var elan := clampf((vivres - 2.5) / 5.0, 0.2, 1.3) * (1.0 - peur) * (0.4 + humeur * 0.857 if proprietaire != "" else richesse)
	if randf() < peur * 1.2:
		return
	var n := mini(int(elan * (0.8 + gens.size() * 0.02) + randf()), mini(libres, 4))
	for k in n:
		var id := _naturaliser(randi_range(18, 55), jour)
		noter(jour, "%s arrive en ville et s'y installe." % gens[id]["nom"])
	if proprietaire == "" and gens.size() >= 6 and randf() < elan * gens.size() * 0.008:
		_naitre(0, jour)
		noter(jour, "Une naissance ! La ville fête un nouveau-né.")


# ============================================================ Enfants

func _peut_enfanter(g: Dictionary) -> bool:
	return g["age"] >= 18 and g["age"] <= (45 if g["femme"] else 60) and g.get("captif", 0.0) <= 0.0 and not g.get("mission", false) and g["logis"] >= 0


## Un homme et une femme qui ont un toit : autant de couples possibles.
func couples() -> int:
	var libres := gens.values().filter(_peut_enfanter)
	var meres := libres.filter(func(g): return g["femme"]).size()
	return mini(meres, libres.size() - meres)


## Il faut de quoi manger, un lit de plus et une ville calme.
func empeche_naissances() -> String:
	if naissances == 0:
		return "Tu as demandé d'attendre."
	if couples() == 0:
		return "Il faut au moins un homme et une femme qui ont chacun un lit."
	if places_libres() <= 0:
		return "Plus un lit libre."
	if jours_de_vivres() < 2.5:
		return "Pas assez de vivres."
	return "La ville a trop peur." if peur > 0.5 else ("Les habitants sont trop malheureux." if humeur < 0.35 else "")


## Chances de naissance par jour.
func fecondite() -> float:
	return 0.0 if empeche_naissances() != "" else couples() * 0.10 * NAISSANCES[naissances][1] * (0.5 + humeur)


func _naissances(jour: int) -> void:
	var n := mini(int(fecondite() + randf()), mini(places_libres(), 3)) if fecondite() > 0.0 else 0
	for k in n:
		var libres := gens.values().filter(_peut_enfanter)
		var mere: Dictionary = libres.filter(func(g): return g["femme"]).pick_random()
		var pere: Dictionary = libres.filter(func(g): return not g["femme"]).pick_random()
		var e := _naitre(0, jour, mere, pere)
		noter(jour, "%s et %s ont %s : %s." % [mere["nom"].get_slice(" ", 0), pere["nom"].get_slice(" ", 0), "une fille" if e["femme"] else "un fils", e["nom"].get_slice(" ", 0)])


func _naitre(age: float, jour: int, mere := {}, pere := {}) -> Dictionary:
	var id := _naturaliser(18, jour)
	arrives.erase(id)
	var e: Dictionary = gens[id]
	gens.erase(id)
	e.merge({"metier": "enfant", "age": float(age)}, true)
	e["apparence"]["barbe"] = 0
	if not mere.is_empty():
		e["mere"] = mere["id"]
		e["pere"] = pere["id"]
		e["parents"] = "%s et %s" % [mere["nom"].get_slice(" ", 0), pere["nom"].get_slice(" ", 0)]
		e["nom"] = "%s %s" % [e["nom"].get_slice(" ", 0), pere["nom"].get_slice(" ", 1)]
		for trait_ in ["peau", "cheveux"]:
			if e["apparence"].has(trait_):
				e["apparence"][trait_] = [mere, pere].pick_random()["apparence"].get(trait_, e["apparence"][trait_])
	enfants[id] = e
	return e


## Habitant ou enfant, par son numéro ; vide s'il n'est plus là.
func qui(id: int) -> Dictionary:
	return gens.get(id, enfants.get(id, {}))


## Un nouveau-né reste au berceau ; ensuite on le voit courir partout.
func visible_en_ville(id: int) -> bool:
	return gens.has(id) and not gens[id].get("mission", false) or enfants.has(id) and enfants[id]["age"] >= 1.0


static func taille_de(g: Dictionary) -> float:
	return g["taille"] if g["metier"] != "enfant" else lerpf(0.85, g["taille"] * 0.9, clampf(g["age"] / ADULTE, 0.0, 1.0))


## Un jour de plus ; avec une école et quelqu'un pour la tenir, on grandit plus vite.
func _eduquer(jour: int) -> void:
	var pas_ := 1.5 if proprietaire != "" and debout("ecole") > 0 and bras("instituteur") > 0.0 else 1.0
	for id: int in enfants.keys():
		var e: Dictionary = enfants[id]
		if gens.is_empty():          # plus personne pour s'en occuper : des voisins l'emmènent
			enfants.erase(id)
			partants.append([id, "depart"])
			continue
		var bebe: bool = e["age"] < 1.0
		e["age"] += pas_
		if bebe:
			arrives.append(id)
		else:
			grandis.append(id)
		if e["age"] >= ADULTE:
			enfants.erase(id)
			e.merge({"metier": "", "age": 18, "depuis": jour - ADULTE}, true)
			gens[id] = e
			noter(jour, "%s a grandi et commence à travailler." % e["nom"])


func _batir(jour: int) -> void:
	var macons := effectif("macon")
	var en_cours := false
	for i in lots.size():
		var l: Dictionary = lots[i]
		if l["etat"] == "chantier":
			en_cours = true
			if proprietaire != "":         # voir _avancer_chantiers
				continue
			l["avance"] += 0.18 * macons
			if l["avance"] >= 1.0:
				l["etat"] = "habitee"
				l["avance"] = 1.0
				noter(jour, "Une nouvelle maison est terminée.")
			changes.append(i)
		elif l["etat"] == "habitee" and _logement[i] and not fondee and _types[i] != "dortoir":
			# Une maison vide trop longtemps se dégrade
			l["vide"] = l["vide"] + 1 if _lits_pris(i).is_empty() else 0
			if l["vide"] >= 3 and lits_libres() > 12:
				l["etat"] = "abandonnee"
				l["vide"] = 0
				noter(jour, "Une maison restée vide est abandonnée.")
				changes.append(i)
	var sans_toit := gens.values().any(func(g): return g["logis"] < 0)
	if en_cours or macons == 0 or jours_de_vivres() < 3.0 or (lits_libres() >= 4 and not sans_toit):
		return
	for cas: Array in [["abandonnee", COUT_RENOVATION, 0.7, "On répare une maison abandonnée."], ["libre", COUT_MAISON, 0.1, "Un nouveau chantier commence."]]:
		for i in lots.size():
			if lots[i]["etat"] == cas[0] and _logement[i]:
				if _payer(cas[1]):
					lots[i] = {"etat": "chantier", "avance": cas[2], "vide": 0}
					changes.append(i)
					noter(jour, cas[3])
				return


# ============================================================ Maisons à vendre

## Une ville libre garde quelques maisons vides à vendre. Si elle a un maître, elles servent à loger ses habitants.
func mettre_en_vente() -> void:
	if proprietaire != "":
		for i in lots.size():
			if lots[i]["etat"] == "vente":
				lots[i]["etat"] = "habitee"
				changes.append(i)
		return
	var deja := []
	for i in lots.size():
		if lots[i]["etat"] in Batiment.EN_VENTE:
			deja.append(_types[i])
	while deja.size() < maisons_a_vendre:
		var choix := []
		for i in lots.size():
			if not _types[i] in ["petite_maison", "maison"] or not lots[i]["etat"] in ["habitee", "abandonnee"]:
				continue
			var gens_ici := _lits_pris(i).size()
			if lots[i]["etat"] == "habitee" and lits_libres() - (_lits[i] - gens_ici) < gens_ici:
				continue          # ses habitants n'auraient plus où aller
			# Un peu de chaque taille, les maisons abandonnées d'abord, puis les moins habitées
			choix.append([deja.count(_types[i]) * 100 + int(lots[i]["etat"] == "habitee") * 50 + gens_ici, i])
		if choix.is_empty():
			return
		choix.sort()
		var elu: int = choix[0][1]
		lots[elu] = {"etat": "vente", "avance": 1.0, "vide": 0}
		deja.append(_types[elu])
		changes.append(elu)
		_loger()


# ============================================================ Sauvegarde

const CHAMPS := ["nom", "proprietaire", "faction", "gens", "enfants", "lots", "coffres", "journal", "histoire", "tombes", "peur", "faim", "fait", "_suivant", "_reste",
	"tresor", "impot", "portion", "humeur", "colere", "voulus", "commande", "commandes", "defenses", "travaux", "partage", "bilan", "en_route", "ventes", "en_vente",
	"cultures", "choix_plantes", "eau", "naissances", "produit", "produit_hier", "marchands_venus"]

func exporter() -> Dictionary:
	var r := {}
	for c: String in CHAMPS:
		r[c] = get(c)
	return r


func importer(d: Dictionary) -> void:
	for c: String in CHAMPS:
		if d.has(c) and not (c == "enfants" and d[c] is Array):
			set(c, d[c])
	if commande != "":
		commandes = [commande]
		commande = ""
	if d.get("enfants") is Array:          # partie d'avant : les enfants n'étaient que des âges
		for age: int in d["enfants"]:
			_naitre(age, int(fait) / 24 - age)
		_loger()
	if not d.has("cultures") and proprietaire != "":
		_reprendre_champs()


func metier_de(g: Dictionary) -> String:
	if g["metier"] == "enfant":
		return "enfant"
	if g["metier"] == "marchand" and g.get("comptoir", -1) in range(comptoirs.size()):
		return Boutiques.GENRES[comptoirs[g["comptoir"]]]["titres"][1 if g["femme"] else 0]
	return METIERS[g["metier"]][1 if g["femme"] else 0] if METIERS.has(g["metier"]) else "sans travail"


## Ce qu'on lit dans le registre de la mairie.
func resume() -> Dictionary:
	var metiers := {}
	for m: String in METIERS:
		metiers[m] = effectif(m)
	var compte := {}
	for i in lots.size():
		if _logement[i]:
			compte[lots[i]["etat"]] = compte.get(lots[i]["etat"], 0) + 1
	return {"nom": nom, "habitants": population(), "enfants": enfants.size(), "vivres": jours_de_vivres(), "rations": int(rations()), "peur": peur, "faim": faim, "metiers": metiers, "maisons": compte,
		"lits": lits_libres(), "morts": tombes.size(), "journal": journal.slice(-9), "histoire": histoire.slice(-30), "stock": {"bois": stock("bois"), "pierre": stock("pierre"), "ferraille": stock("ferraille")}, "proprietaire": proprietaire}


## Tout ce qu'il faut pour gouverner : le registre, plus les réglages.
func dossier() -> Dictionary:
	var r := resume()
	r.merge({"tresor": tresor, "impot": impot, "portion": portion, "humeur": humeur, "humeur_visee": humeur_visee(), "colere": colere, "voulus": voulus.duplicate(), "commandes": commandes.duplicate(), "blobs": blobs, "places": places_libres(),
		"defenses": defenses.duplicate(), "travaux": travaux.duplicate(), "partage": partage, "bilan": bilan.duplicate(), "force": force_de_defense(), "faction": faction, "gardes": gardes_presents().size(), "niveaux": DEFENSES.keys().reduce(func(d, q):
			d[q] = niveau_max(q)
			return d, {}), "adultes": gens.size(), "fondee": fondee, "chantiers": lots.filter(func(l): return l["etat"] == "chantier").size(), "en_route": en_route.size(), "stats": _stats(),
		"produits": {"vivres": rations(), "bois": stock("bois"), "pierre": stock("pierre"), "ferraille": stock("ferraille"), "planche": stock("planche")}})
	return r


## Tout ce que montre le bureau de la mairie en plus des réglages.
func _stats() -> Dictionary:
	var champs := []
	for cle: String in cultures:
		var c: Dictionary = cultures[cle]
		champs.append({"cle": cle, "plante": c["plante"], "phase": c["phase"], "part": roundi((c["pousse"] if c["phase"] == "pousse" else c["avance"]) * 100.0), "eau": roundi(c["eau"]), "voulue": choix_plantes.get(cle, c["plante"])})
	var stocks := {}
	for coffre in coffres:
		for o in coffre:
			if o != null:
				stocks[o["id"]] = stocks.get(o["id"], 0) + o["n"]
	var petits := []
	for e: Dictionary in enfants.values():
		petits.append({"nom": e["nom"], "age": e["age"], "parents": e.get("parents", "")})
	return {"champs": champs, "eau": roundi(eau), "eau_max": roundi(eau_max()), "citernes": citernes + pieces_eau, "stocks": stocks, "produit": produit.duplicate(), "hier": produit_hier.duplicate(), "besoin": besoin_par_jour(),
		"lits": lits_total(), "sans_lit": sans_lit(), "blobs_dehors": blobs_dehors(), "petits": petits, "couples": couples(), "naissances": naissances, "fecondite": fecondite(), "non_naissance": empeche_naissances(),
		"blobs": ouvriers.duplicate(), "praticables": TACHES.filter(praticable)}
