class_name Factions
extends Node
## Les factions : ce qu'elles pensent de chaque joueur, les dettes, les dons et les guerres.
## L'hôte décide. Les relations d'un joueur sont dans sa fiche, donc chez lui aussi et dans la sauvegarde.

# tenue : numéros d'Apparence imposés aux soldats
const FACTIONS := {
	"libres": {"nom": "Les Cités libres", "lieu": "Forêt", "couleur": Color(0.36, 0.58, 0.30), "soldat": "Milicien libre", "force": 24, "ami": "givre", "rival": "vase",
		"tenue": {"haut": 2, "c_haut": 1, "bas": 0, "c_bas": 0, "chaussures": 1, "gants": 1, "sac": 0}, "desc": "Des villes sans roi qui votent, se disputent et tiennent leurs remparts."},
	"givre": {"nom": "La Garde de Givre", "lieu": "Neige", "couleur": Color(0.45, 0.66, 0.82), "soldat": "Garde de Givre", "force": 30, "ami": "libres", "rival": "sables",
		"tenue": {"haut": 2, "c_haut": 9, "bas": 0, "c_bas": 8, "chaussures": 1, "gants": 1, "sac": 0}, "desc": "Une ancienne armée qui n'a jamais reçu l'ordre de s'arrêter."},
	"sables": {"nom": "Les Caravanes des Sables", "lieu": "Désert", "couleur": Color(0.85, 0.62, 0.30), "soldat": "Caravanier armé", "force": 26, "ami": "vase", "rival": "givre",
		"tenue": {"haut": 1, "c_haut": 7, "bas": 1, "c_bas": 4, "chaussures": 1, "gants": 1, "sac": 0}, "desc": "Ils vendent de tout, à tout le monde. Surtout les secrets."},
	"vase": {"nom": "Les Gens de la Vase", "lieu": "Marais", "couleur": Color(0.55, 0.40, 0.62), "soldat": "Pillard de la Vase", "force": 20, "ami": "sables", "rival": "libres",
		"tenue": {"haut": 1, "c_haut": 10, "bas": 1, "c_bas": 2, "chaussures": 1, "gants": 0, "sac": 0}, "desc": "Ils vivent où personne n'ose entrer, et prennent ce qui passe."},
	# Nées de villages qui se sont émancipés (voir Nations.EMANCIPES)
	"loups": {"nom": "Les Fils du Loup", "lieu": "Forêt", "couleur": Color(0.52, 0.36, 0.22), "soldat": "Fils du Loup", "force": 14, "ami": "veilleurs", "rival": "libres",
		"tenue": {"haut": 1, "c_haut": 3, "bas": 1, "c_bas": 0, "chaussures": 1, "gants": 0, "sac": 0}, "desc": "Des chasseurs qui ne paient plus d'impôts à personne, et qui le font savoir."},
	"veilleurs": {"nom": "Les Veilleurs Blancs", "lieu": "Neige", "couleur": Color(0.88, 0.90, 0.92), "soldat": "Veilleur Blanc", "force": 14, "ami": "loups", "rival": "givre",
		"tenue": {"haut": 2, "c_haut": 12, "bas": 0, "c_bas": 11, "chaussures": 1, "gants": 1, "sac": 0}, "desc": "Des déserteurs de la Garde. Ils brûlent leurs morts et ne dorment jamais tous en même temps."},
	"rouges": {"nom": "Les Lames Rouges", "lieu": "Désert", "couleur": Color(0.72, 0.20, 0.16), "soldat": "Lame Rouge", "force": 16, "ami": "brume", "rival": "sables",
		"tenue": {"haut": 1, "c_haut": 5, "bas": 1, "c_bas": 0, "chaussures": 1, "gants": 1, "sac": 0}, "desc": "Anciens gardes de caravane. Ils ont compris qu'il rapportait plus d'attaquer que de protéger."},
	"brume": {"nom": "Ceux de la Brume", "lieu": "Marais", "couleur": Color(0.26, 0.56, 0.54), "soldat": "Homme de la Brume", "force": 14, "ami": "rouges", "rival": "vase",
		"tenue": {"haut": 2, "c_haut": 8, "bas": 1, "c_bas": 2, "chaussures": 1, "gants": 0, "sac": 0}, "desc": "Des guérisseurs, disent-ils. Personne n'est revenu pour confirmer."},
}
const HOSTILE := -30
const ALLIE := 50
const CONFIANCE := 20            # à partir de là, on accepte de te vendre une ville
const TRAQUE := -60              # à partir de là, on envoie des hommes à tes trousses
const DON := 12.0                # éclats pour gagner un point
const TRIBUT := 120              # versé chaque jour par une faction soumise
# Crimes : [relation perdue, dette]. Le vol ajoute deux fois la valeur prise.
const CRIMES := {"coup": [-10, 40], "vol": [-14, 0], "meurtre": [-40, 350], "conquete": [-80, 1500], "enlevement": [-30, 250]}

var monde: Monde
var etats := {}                  # faction -> {force, soumise (joueur ou "")}
var guerres := {}                # "joueur|faction" -> {ident, faction, depuis, raid, victoires, expedition}
var _chasses := {}               # "joueur|faction" -> heure de la prochaine traque
var _jour := 0


func _ready() -> void:
	for f: String in FACTIONS:
		etats[f] = {"force": FACTIONS[f]["force"], "soumise": ""}


# ============================================================ Relations

static func relation_de(fiche: Dictionary, f: String) -> int:
	return fiche.get("relations", {}).get(f, 0)


static func dette_de(fiche: Dictionary, f: String) -> int:
	return fiche.get("dettes", {}).get(f, 0)


func relation(ident: String, f: String) -> int:
	return relation_de(monde.fiches.get(ident, {}), f)


func dette(ident: String, f: String) -> int:
	return dette_de(monde.fiches.get(ident, {}), f)


func en_guerre(ident: String, f: String) -> bool:
	return guerres.has(ident + "|" + f)


func hostile(ident: String, f: String) -> bool:
	return en_guerre(ident, f) or relation(ident, f) <= HOSTILE


func statut(ident: String, f: String) -> String:
	if en_guerre(ident, f):
		return "guerre"
	var r := relation(ident, f)
	return "hostile" if r <= HOSTILE else ("allié" if r >= ALLIE else "neutre")


## Change la relation. Plaire à une faction plaît un peu à son amie et déplaît à sa rivale.
func changer(ident: String, f: String, d: int, ricochet := true) -> void:
	var fiche: Dictionary = monde.fiches.get(ident, {})
	if fiche.is_empty() or not FACTIONS.has(f) or d == 0:
		return
	var avant := statut(ident, f)
	fiche.get_or_add("relations", {})[f] = clampi(relation(ident, f) + d, -100, 100)
	var apres := statut(ident, f)
	if apres != avant:
		_dire(ident, "%s : %s" % [FACTIONS[f]["nom"], {"hostile": "tu es maintenant leur ennemi.", "neutre": "ils te laissent tranquille.", "allié": "te voilà leur allié !"}[apres]])
	if ricochet:
		changer(ident, FACTIONS[f]["ami"], int(d * 0.2), false)
		changer(ident, FACTIONS[f]["rival"], int(-d * 0.2), false)
	_salir(ident)


func crime(j: Joueur, f: String, genre: String, valeur := 0) -> void:
	var c: Array = CRIMES[genre]
	var d := dette(j.ident, f) + int(c[1]) + valeur * 2
	j.fiche.get_or_add("dettes", {})[f] = d
	changer(j.ident, f, c[0])
	if d > 0:
		monde.actions.prevenir(j, "Dette envers %s : %d %s." % [_apres_envers(f), d, DB.MONNAIE])


## « Les Cités libres » -> « les Cités libres »
static func _apres_envers(f: String) -> String:
	var n: String = FACTIONS[f]["nom"]
	return n.left(1).to_lower() + n.substr(1)


func _dire(ident: String, texte: String) -> void:
	var j := monde.entites.joueur_par_id(ident)
	if j:
		monde.actions.prevenir(j, texte)


func _salir(ident: String) -> void:
	var j := monde.entites.joueur_par_id(ident)
	if j:
		monde.actions.salir(j)


# ============================================================ Dons et dettes

## Avec qui ce joueur peut-il négocier d'ici ? Le messager du village parle au nom de tous.
func interlocuteurs(j: Joueur) -> Dictionary:
	for e in monde.entites.de_genre("pnj"):
		if e.donnees.get("diplomate", false) and e.global_position.distance_to(j.global_position) < 7.0:
			return {"factions": FACTIONS.keys(), "ville": ""}
	var v := monde.ville_en(j.global_position)
	if v and v.mairie.a_portee(j):
		return {"factions": [v.societe.faction] if v.societe.proprietaire == "" else [], "ville": v.plan.id}
	return {"factions": [], "ville": ""}


func _peut_negocier(j: Joueur, f: String) -> bool:
	return j != null and not j.mort and f in interlocuteurs(j)["factions"]


## Ce qui est donné éponge d'abord la dette, puis améliore la relation.
func _recevoir(j: Joueur, f: String, valeur: int) -> void:
	var d := dette(j.ident, f)
	var paye := mini(d, valeur)
	if paye > 0:
		j.fiche["dettes"][f] = d - paye
		if d == paye:
			# Dette réglée : l'ardoise est effacée, sauf en temps de guerre
			if relation(j.ident, f) < 0:
				changer(j.ident, f, -relation(j.ident, f), false)
			monde.actions.prevenir(j, "Ta dette envers %s est payée." % _apres_envers(f))
	var reste := valeur - paye + int(j.fiche.get("dons", {}).get(f, 0))
	var points := int(reste / DON)
	j.fiche.get_or_add("dons", {})[f] = reste - int(points * DON)      # les petites sommes ne sont pas perdues
	changer(j.ident, f, points)
	if d == paye and not hostile(j.ident, f):      # plus rien à lui reprocher
		for v: Ville in monde.villes.values():
			if v.societe.faction == f and v.societe.proprietaire == "":
				v.ennemis.erase(j.ident)
				v._torts.erase(j.ident)
	monde.actions.evenement(j, "donner", f, valeur)
	monde.actions.salir(j)


@rpc("any_peer", "call_local", "reliable")
func donner_argent(f: String, n: int) -> void:
	var j := monde.actions._joueur()
	if not _peut_negocier(j, f):
		return
	n = clampi(n, 0, j.fiche["argent"])
	if n <= 0:
		return
	monde.commerce._payer(j, -n)
	_recevoir(j, f, n)
	Sons.jouer("vente", j.global_position)
	envoyer(j)


@rpc("any_peer", "call_local", "reliable")
func donner_objet(f: String, o: String, n: int) -> void:
	var j := monde.actions._joueur()
	if not _peut_negocier(j, f) or not DB.VALEURS.has(o):
		return
	n = clampi(n, 0, Inventaire.compter(j.fiche["inv"], o))
	if n <= 0:
		return
	Inventaire.retirer(j.fiche["inv"], o, n)
	monde.actions.maj_main(j)
	# En ville, les dons vont vraiment dans les réserves
	var ici: String = interlocuteurs(j)["ville"]
	if ici != "":
		monde.villes[ici].deposer(o, n)
	_recevoir(j, f, n * int(DB.VALEURS[o]))
	Sons.jouer("vente", j.global_position)
	envoyer(j)


# ============================================================ Guerre

func villes_de(ident: String) -> Array:
	return monde.villes.values().filter(func(v: Ville): return v.societe and v.societe.proprietaire == ident)


## Villes et villages qui se gouvernent encore au nom de cette faction, le moins défendu d'abord.
func villes_libres(f: String) -> Array:
	var r := monde.villes.values().filter(func(v: Ville): return v.societe.faction == f and v.societe.proprietaire == "")
	r.sort_custom(func(a, b): return a.societe.force_de_defense() < b.societe.force_de_defense())
	return r


## Combien d'hommes la faction peut aligner. Sans ville sur cette carte, c'est un simple compte.
func force(f: String) -> int:
	var vs := villes_libres(f)
	return int(etats[f]["force"]) if vs.is_empty() else int(vs.reduce(func(t, v): return t + v.societe.force_de_defense(), 0.0))


func heure() -> float:
	return monde.ciel.jour * 24.0 + monde.ciel.heure


## Seul celui qui possède une ville peut faire la guerre : sinon, avec quelle armée ?
func empeche_guerre(ident: String, f: String) -> String:
	if en_guerre(ident, f):
		return "La guerre est déjà déclarée."
	if etats[f]["soumise"] != "":
		return "Cette faction est déjà soumise."
	return "" if not villes_de(ident).is_empty() else "Il faut posséder une ville pour lever une armée."


@rpc("any_peer", "call_local", "reliable")
func declarer_guerre(f: String) -> void:
	var j := monde.actions._joueur()
	if j == null or not FACTIONS.has(f):
		return
	var non := empeche_guerre(j.ident, f)
	if non != "":
		monde.actions.prevenir(j, non)
		return
	_ouvrir_guerre(j.ident, f)
	monde.actions.annoncer("%s déclare la guerre : %s !" % [j.nom, FACTIONS[f]["nom"]])
	envoyer(j)


func _ouvrir_guerre(ident: String, f: String) -> void:
	changer(ident, f, -100)
	guerres[ident + "|" + f] = {"ident": ident, "faction": f, "depuis": monde.ciel.jour, "raid": heure() + randf_range(10.0, 20.0), "victoires": 0, "expedition": {}}


func prix_paix(ident: String, f: String) -> int:
	return maxi(300 + force(f) * 12 - int(guerres[ident + "|" + f]["victoires"]) * 200, 0)


@rpc("any_peer", "call_local", "reliable")
func faire_la_paix(f: String) -> void:
	var j := monde.actions._joueur()
	if j and en_guerre(j.ident, f) and payer_la_paix(j, f):
		envoyer(j)


## Chez l'hôte. Vrai si la paix est signée.
func payer_la_paix(j: Joueur, f: String) -> bool:
	var prix := prix_paix(j.ident, f)
	if j.fiche["argent"] < prix:
		monde.actions.prevenir(j, "Il te manque %d %s pour acheter la paix." % [prix - j.fiche["argent"], DB.MONNAIE])
		return false
	monde.commerce._payer(j, -prix)
	_finir_guerre(j.ident, f, -10)
	monde.actions.annoncer("La paix est signée : %s." % FACTIONS[f]["nom"])
	return true


func _finir_guerre(ident: String, f: String, nouvelle: int) -> void:
	var g: Dictionary = guerres.get(ident + "|" + f, {})
	guerres.erase(ident + "|" + f)
	if g.has("expedition") and not g["expedition"].is_empty():
		_retour(g["expedition"])
	if monde.fiches.has(ident):
		monde.fiches[ident].get_or_add("dettes", {})[f] = 0
		changer(ident, f, nouvelle - relation(ident, f), false)


## Des soldats de la faction sont tombés.
func pertes(f: String, n: int) -> void:
	if etats.has(f) and villes_libres(f).is_empty():
		etats[f]["force"] = maxi(etats[f]["force"] - n, 0)


func victoire(ident: String, f: String) -> void:
	if en_guerre(ident, f):
		guerres[ident + "|" + f]["victoires"] += 1
		_soumettre_si_brisee(ident, f)


func _soumettre_si_brisee(ident: String, f: String) -> void:
	if not villes_libres(f).is_empty() or etats[f]["force"] > 2 or etats[f]["soumise"] != "":
		return
	etats[f]["soumise"] = ident
	_finir_guerre(ident, f, 0)
	monde.actions.annoncer("%s : ils se rendent ! Ils verseront %d %s par jour." % [FACTIONS[f]["nom"], TRIBUT, DB.MONNAIE])
	verifier_roi(ident)


## Toutes les factions soumises ou leur ville conquise : le joueur règne sur le monde.
func verifier_roi(ident: String) -> bool:
	for f: String in FACTIONS:
		var tenue: bool = etats[f]["soumise"] == ident or (villes_libres(f).is_empty() and villes_de(ident).any(func(v: Ville): return monde.grand or v.societe.faction == f))
		if not tenue:
			return false
	var fiche: Dictionary = monde.fiches.get(ident, {})
	if not fiche.get("roi", false):
		fiche["roi"] = true
		monde.actions.annoncer("%s règne sur toutes les factions. Le monde a un roi !" % fiche.get("nom", ""))
	return true


## Une ville quitte les mains de quelqu'un.
func prevenir_perte(ident: String, v: Ville) -> void:
	if ident != "" and v.societe.proprietaire != ident:
		_dire(ident, "Tu as perdu %s." % v.plan.nom)


# --- Expéditions : des gardes partent se battre, on apprend le résultat à leur retour ---

const DUREE_EXPEDITION := 10.0

@rpc("any_peer", "call_local", "reliable")
func envoyer_expedition(f: String, id_ville: String, n: int) -> void:
	var j := monde.actions._joueur()
	if j == null or not en_guerre(j.ident, f) or not monde.villes.has(id_ville) or monde.villes[id_ville].societe.proprietaire != j.ident:
		return
	var g: Dictionary = guerres[j.ident + "|" + f]
	if not g["expedition"].is_empty():
		monde.actions.prevenir(j, "Une expédition est déjà en route.")
		return
	var s: Societe = monde.villes[id_ville].societe
	var gardes := s.gardes_presents()
	if n < 2 or n > gardes.size():
		monde.actions.prevenir(j, "Il n'y a pas assez de gardes dans la ville.")
		return
	gardes.shuffle()
	var ids := gardes.slice(0, n)
	for id: int in ids:
		s.gens[id]["mission"] = true
		s.partants.append([id, "depart"])
	g["expedition"] = {"ville": id_ville, "ids": ids, "retour": heure() + DUREE_EXPEDITION}
	s.noter(monde.ciel.jour, "%d gardes partent en guerre." % n)
	monde.actions.prevenir(j, "%d gardes se mettent en route. Retour dans environ %d minutes." % [n, DUREE_EXPEDITION])
	envoyer(j)


func _resoudre_expedition(g: Dictionary) -> void:
	var x: Dictionary = g["expedition"]
	g["expedition"] = {}
	var f: String = g["faction"]
	var v: Ville = monde.villes[x["ville"]]
	var s := v.societe
	var vivants: Array = x["ids"].filter(func(id): return s.gens.has(id))
	var n := vivants.size()
	var libres := villes_libres(f)
	var cible: Ville = null if libres.is_empty() else libres[0]
	var butin := 0
	var gagne := false
	if cible:
		var r := cible.societe.subir(n * randf_range(0.9, 1.5), monde.ciel.jour, "guerre")
		gagne = not r["tenu"]
		butin = r["pille"]
	else:
		var face := maxf(etats[f]["force"] * 0.3 * randf_range(0.7, 1.3), 1.0)
		gagne = n * randf_range(0.8, 1.2) >= face
		pertes(f, maxi(roundi(face * (randf_range(0.5, 0.8) if gagne else 0.3)), 1))
		butin = n * randi_range(40, 80) if gagne else 0
	var tombes := roundi(n * (randf_range(0.0, 0.25) if gagne else randf_range(0.35, 0.65)))
	vivants.shuffle()
	for id: int in vivants.slice(0, tombes):
		s.deces(id, monde.ciel.jour, "guerre")
	_retour(x)
	s.tresor += butin
	v._enterrer.rpc(s.tombes)
	var texte := "L'expédition contre %s %s. %s" % [_apres_envers(f), "a gagné et rapporte %d %s au trésor" % [butin, DB.MONNAIE] if gagne else "a été battue",
		"Tous sont revenus." if tombes == 0 else "%d gardes ne reviendront pas." % tombes if tombes > 1 else "Un garde ne reviendra pas."]
	s.noter(monde.ciel.jour, texte)
	_dire(g["ident"], texte)
	if gagne:
		if cible and cible.societe.effectif("garde") == 0:
			cible.mairie.prendre(g["ident"], "La ville est prise par l'armée de %s." % monde.fiches[g["ident"]]["nom"])
			g["victoires"] += 1
			if villes_libres(f).is_empty():
				etats[f]["force"] = 0
				_soumettre_si_brisee(g["ident"], f)
		else:
			victoire(g["ident"], f)


## Les survivants rentrent par la porte de la ville.
func _retour(x: Dictionary) -> void:
	var s: Societe = monde.villes[x["ville"]].societe
	for id: int in x["ids"]:
		if s.gens.has(id):
			s.gens[id].erase("mission")
			s.arrives.append(id)


# ============================================================ Le temps qui passe (hôte)

func battement() -> void:
	if _jour == 0:
		_jour = monde.ciel.jour
	while _jour < monde.ciel.jour:
		_jour += 1
		_nouveau_jour()
	for cle: String in guerres.keys():
		var g: Dictionary = guerres.get(cle, {})
		if not g.is_empty() and not g["expedition"].is_empty() and heure() >= g["expedition"]["retour"]:
			_resoudre_expedition(g)
	for cle: String in guerres.keys():
		var g: Dictionary = guerres[cle]
		_preparer_attaque(g)
	for j in monde.entites.joueurs():
		if j.mort or j.en_cage:
			_repit[j.ident] = heure() + REPIT
	for j in monde.entites.joueurs():
		for f: String in FACTIONS:
			var cle := j.ident + "|" + f
			if relation(j.ident, f) > TRAQUE or en_guerre(j.ident, f) or etats[f]["soumise"] != "":
				_chasses.erase(cle)
			elif not _chasses.has(cle):
				_chasses[cle] = heure() + randf_range(14.0, 26.0)
			elif heure() >= _chasses[cle]:
				_chasses[cle] = heure() + randf_range(40.0, 60.0)
				if peut_etre_traque(j):
					traquer(j, f, randi_range(2, 3))
	_ranger()


func _nouveau_jour() -> void:
	for f: String in FACTIONS:
		var e: Dictionary = etats[f]
		if e["soumise"] != "":
			var vs := villes_de(e["soumise"])
			if not vs.is_empty():
				vs[0].societe.tresor += TRIBUT
			elif monde.fiches.has(e["soumise"]):
				monde.fiches[e["soumise"]]["argent"] += TRIBUT
		elif e["force"] < FACTIONS[f]["force"]:
			e["force"] += 1
	# Une faction qui hait le maître d'une ville finit par lui déclarer la guerre
	for ident: String in monde.fiches:
		if villes_de(ident).is_empty():
			continue
		for f: String in FACTIONS:
			if relation(ident, f) <= -80 and empeche_guerre(ident, f) == "" and randf() < 0.35:
				_ouvrir_guerre(ident, f)
				monde.actions.annoncer("%s : ils déclarent la guerre à %s !" % [FACTIONS[f]["nom"], monde.fiches[ident]["nom"]])


func taille_raid(f: String) -> int:
	return clampi(3 + force(f) / 6, 3, 9)


## Entre deux attaques, en heures de jeu ; et le temps qu'il faut aux guetteurs pour les voir venir.
const ENTRE_ATTAQUES := [22.0, 38.0]
const ALERTE := 1.5
const REPIT := 6.0               # après une mort ou une capture, personne ne traque ce joueur
const VENGEANCE := 4.0           # chaque homme abattu avance leur prochaine attaque
var _repit := {}                 # joueur -> heure où l'on peut de nouveau le traquer


func peut_etre_traque(j: Joueur) -> bool:
	return j != null and not j.mort and not j.en_cage and j.fiche.get("bagne", "") == "" and heure() >= _repit.get(j.ident, -1.0)


## Ils visent une ville du joueur, ou le joueur lui-même. Une ville est prévenue un peu avant.
func _preparer_attaque(g: Dictionary) -> void:
	var ident: String = g["ident"]
	var f: String = g["faction"]
	if not g.has("cible") and heure() >= g["raid"] - ALERTE:
		var vs := villes_de(ident)
		g["cible"] = "" if vs.is_empty() or (randf() < 0.35 and peut_etre_traque(monde.entites.joueur_par_id(ident))) else vs.pick_random().plan.id
		if g["cible"] != "":
			var v: Ville = monde.villes[g["cible"]]
			v.societe.noter(monde.ciel.jour, "Des guetteurs ont vu une troupe approcher : %s." % FACTIONS[f]["nom"])
			_dire(ident, "Guetteurs de %s : une troupe approche, %s. Elle sera là dans une minute environ." % [v.societe.nom, _apres_envers(f)])
	if g.has("cible") and heure() >= g["raid"]:
		var cible: String = g["cible"]
		g.erase("cible")
		g["raid"] = heure() + randf_range(ENTRE_ATTAQUES[0], ENTRE_ATTAQUES[1])
		_attaquer(ident, f, cible)


## Un homme de cette faction tombe sous les coups du joueur : en guerre, ils se vengent plus tôt.
func venger(ident: String, f: String) -> void:
	if en_guerre(ident, f):
		var g: Dictionary = guerres[ident + "|" + f]
		if not g.has("cible"):
			g["raid"] = minf(g["raid"], maxf(g["raid"] - VENGEANCE, heure() + 3.0))


func _attaquer(ident: String, f: String, cible: String) -> void:
	var v: Ville = monde.villes.get(cible)
	if v == null or v.societe.proprietaire != ident:
		var j := monde.entites.joueur_par_id(ident)
		if peut_etre_traque(j):
			traquer(j, f, randi_range(3, 4))
		return
	var n := mini(taille_raid(f), 2 + v.societe.gens.size() / 6)
	if not monde.evenements.negocier_raid(ident, f, v, n):
		v.mairie.assaut(f, n)


## Quelques hommes partent aux trousses d'un joueur.
func traquer(j: Joueur, f: String, n: int) -> void:
	var p := monde._point_autour(j.global_position, 45.0, 60.0)
	if p == Vector3.INF or monde.ville_en(j.global_position, 5.0):
		return
	for k in n:
		recruter(f, p + Vector3(k * 1.3 - n * 0.6, 0, randf_range(-1, 1)), {"proie": j.ident})
	monde.actions.prevenir(j, "%s : %s" % [FACTIONS[f]["nom"], "ils viennent venger les leurs !" if en_guerre(j.ident, f) else "des hommes en armes sont sur tes traces !"])


func recruter(f: String, p: Vector3, d: Dictionary) -> Soldat:
	p.y = monde.gen.hauteur(p.x, p.z) + 0.2
	var a := Apparence.hasard()
	d.merge({"faction": f, "apparence": a, "taille": randf_range(1.70, 1.88), "arme": Nations.arme(monde.nations.armement(f), randi())})
	return monde.entites.creer("soldat", d, p, randf() * TAU) as Soldat


## Les chasseurs rentrent chez eux quand leur proie est hors d'atteinte ou pardonnée.
func _ranger() -> void:
	for s: Soldat in monde.entites.de_genre("soldat"):
		if s.mort or s.proie == "":
			continue
		var j := monde.entites.joueur_par_id(s.proie)
		if j == null or j.mort or not s.hait(j) or s.global_position.distance_to(j.global_position) > 130.0:
			monde.entites.retirer(s.eid)


# ============================================================ La page « Royaume »

@rpc("any_peer", "call_local", "reliable")
func demander(ouvrir: String) -> void:
	var j := monde.actions._joueur()
	if j:
		envoyer(j, ouvrir if monde.villes.has(ouvrir) else "")


func envoyer(j: Joueur, ouvrir := "") -> void:
	var d := page(j)
	d["ouvrir"] = ouvrir
	if j.local:
		_page(d)
	else:
		_page.rpc_id(j.pair, d)


@rpc("authority", "call_remote", "reliable")
func _page(d: Dictionary) -> void:
	monde.interface.montrer_royaume(d)


func page(j: Joueur) -> Dictionary:
	var ici := interlocuteurs(j)
	var fs := {}
	for f: String in FACTIONS:
		var x := {"relation": relation(j.ident, f), "dette": dette(j.ident, f), "statut": statut(j.ident, f), "force": force(f), "soumise": etats[f]["soumise"] == j.ident,
			"non_guerre": empeche_guerre(j.ident, f), "ici": f in ici["factions"], "monde": monde.nations.dossier(f)}
		if en_guerre(j.ident, f):
			var g: Dictionary = guerres[j.ident + "|" + f]
			x["guerre"] = {"depuis": g["depuis"], "victoires": g["victoires"], "paix": prix_paix(j.ident, f), "expedition": maxf(g["expedition"]["retour"] - heure(), 0.0) if not g["expedition"].is_empty() else -1.0}
		fs[f] = x
	var vs := {}
	for id: String in monde.villes:
		var v: Ville = monde.villes[id]
		if v.societe.proprietaire == j.ident or id == ici["ville"]:
			vs[id] = v.mairie.dossier(j)
	return {"factions": fs, "villes": vs, "ici": ici["ville"], "argent": j.fiche["argent"], "roi": j.fiche.get("roi", false)}


# ============================================================ Sauvegarde

func exporter() -> Dictionary:
	return {"etats": etats, "guerres": guerres, "chasses": _chasses, "jour": _jour}


func importer(d: Dictionary) -> void:
	etats.merge(d.get("etats", {}), true)       # une partie d'avant ne connaît pas les nouvelles factions
	guerres = d.get("guerres", {})
	_chasses = d.get("chasses", {})
	_jour = d.get("jour", 0)
