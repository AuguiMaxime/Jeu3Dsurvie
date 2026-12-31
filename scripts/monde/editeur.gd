class_name Editeur
extends Node3D
## L'éditeur de carte : on survole le monde généré et on le retouche à la souris.
## Tout ce qui change est noté dans une Retouches ; la carte d'origine peut toujours se recalculer.

const ARBRES := {
	"Sapins": ["arbre", GenerateurMonde.SAPINS, Vector2(0.9, 1.5)], "Sapins enneigés": ["arbre", ["foret/tree-4-a@neige", "foret/tree-5-a@neige", "foret/tree-5-c@neige", "foret/tree-5-e@neige"], Vector2(0.9, 1.5)],
	"Feuillus": ["arbre", GenerateurMonde.FEUILLUS, Vector2(0.9, 1.5)], "Arbres du marais": ["arbre", ["foret/tree-7-a@marais", "foret/tree-1-b@marais"], Vector2(0.9, 1.6)],
	"Palmiers": ["arbre", ["nature/tree-palm", "nature/tree-palm-bend", "nature/tree-palm-tall"], Vector2(0.9, 1.4)], "Arbres morts": ["arbre_mort", Generateur.MORTS, Vector2(0.9, 1.4)],
	"Cactus": ["cactus", ["nature/cactus-tall", "nature/cactus-short"], Vector2(0.7, 1.5)], "Rochers": ["rocher", ["foret/rock-3-a", "foret/rock-3-b", "foret/rock-3-c", "foret/rock-6-g"], Vector2(0.8, 1.8)],
	"Rochers de grès": ["rocher", ["foret/rock-3-a@gres", "foret/rock-3-b@gres", "foret/rock-6-g@gres"], Vector2(0.8, 1.8)], "Filons de fer": ["filon_fer", ["ressources/iron-nugget-large"], Vector2(0.9, 1.3)],
	"Gravats": ["gravats", ["decor/rubble-half", "decor/rubble-large"], Vector2(0.7, 1.1)], "Buissons à baies": ["buisson", ["foret/bush-1-e"], Vector2(0.8, 1.2)],
	"Hautes herbes": ["herbe", ["foret/grass-2-c-singlesided"], Vector2(0.9, 1.4)], "Branches": ["branche", ["nature/branches"], Vector2(0.8, 1.2)], "Cailloux": ["caillou", ["ressources/stone-chunks-small"], Vector2(0.8, 1.2)],
	"Champignons": ["champignon", ["nature/mushroom-tan-group"], Vector2(0.9, 1.4)], "Fleurs": ["fleur", ["nature/flower-purple-a"], Vector2(0.9, 1.3)]}
const DECORS := {"Lampadaire": "rue/streetlight", "Feu tricolore": "rue/trafficlight-a", "Château d'eau": "rue/watertower", "Obélisque": "nature/statue-obelisk", "Tête de pierre": "nature/statue-head", "Colonne brisée": "nature/statue-column-damaged",
	"Grand rocher": "foret/rock-6-d", "Feu de camp": "nature/campfire-stones", "Tronc couché": "nature/log", "Tas de bois": "nature/log-stack-large", "Table": "decor/table-medium", "Banc": "mobilier/banc", "Panneau": "nature/sign", "Clôture": "nature/fence-simple", "Palissade de pieux": "#palissade"}
# Décors où l'on trouve quelque chose : voir Butin.DECORS et Garage.EPAVES
const FOUILLES := {"Épave : berline": "props/sedan", "Épave : camionnette": "props/van", "Épave : camion": "props/truck", "Épave : voiture de police": "props/police_car", "Épave : taxi": "rue/car-taxi", "Épave : break": "rue/car-stationwagon", "Épave : citadine": "rue/car-hatchback",
	"Benne à ordures": "rue/dumpster", "Bidon d'essence": "ressources/fuel-a-barrel-dirty", "Bidons d'essence": "ressources/fuel-b-barrels", "Tonneau": "decor/barrel-large", "Caisses empilées": "decor/crates-stacked", "Cartons": "ressources/containers-pile-medium", "Grands cartons": "ressources/containers-pile-large",
	"Vivres": "ressources/food-pile-medium", "Réserve de vivres": "ressources/food-pile-large", "Grande tente": "nature/tent-detailed-open", "Petite tente": "nature/tent-small-open"}
const CAISSES := {"ruine": "Caisse", "camp": "Caisse militaire", "ville": "Caisse de ville", "hangar": "Caisse à outils et essence", "chef": "Coffre d'armes", "nid": "Beau coffre"}
const A_POSER := ["Maisons", "Objets", "Labos entiers", "Casino", "Labo", "Horreur", "Lumières", "Loot", "Accès", "Véhicules", "Zombies", "Blobs", "Humains", "Animaux", "Camps", "Intérieur", "Nourriture", "Rue", "Immeubles", "Industrie", "Transports", "Ruines", "Paysage", "Militaire"]
const CREATURES := ["Zombies", "Blobs", "Humains", "Animaux", "Camps"]
const REGLABLES := ["Objets", "Casino", "Labo", "Horreur", "Lumières", "Loot", "Intérieur", "Nourriture", "Rue", "Immeubles", "Industrie", "Transports", "Ruines", "Paysage", "Militaire"]      # on choisit leur hauteur et leur taille
const OTER_LABO := "Supprimer un labo entier"
const CASINO_GARNI := "Grand casino tout garni"
const OTER_CASINO := "Supprimer un casino garni"
const NEUVE := "Nouvelle arène"
const OTER_BOURG := "Supprimer une arène ou sa ville"
const CAMP_OUTILS := ["Nouveau camp", "Changer le propriétaire", "Supprimer le camp"]
const SURFACE := ["Camps", "Routes", "Nature", "Lieux"]                     # n'existent pas sous terre
const RELIEF_DESSOUS := ["Creuser la roche", "Reboucher", "Monter le sol", "Baisser le sol", "Aplanir le sol", "Lisser le sol", "Monter le plafond", "Baisser le plafond"]
const ETATS_VEHICULE := {"bon": "en bon état, réservoir plein", "use": "usé, un peu d'essence", "panne": "en panne, réservoir vide"}
const SOLS := {"Région de prairie": Vector4.ZERO, "Région enneigée": Vector4(1, 0, 0, 0), "Région de désert": Vector4(0, 1, 0, 0), "Région de marais": Vector4(0, 0, 1, 0), "Région de ville morte": Vector4(0, 0, 0, 1)}
# Pièces de 4 m qui s'emboîtent : dalles au centre des cases, pans de mur sur leurs bords
const DALLES := ["#l_sol", "#l_plafond", "#l_toit", "#l_dalle_etage"]
const PANS := ["#l_mur", "#l_mur_vitre", "#l_mur_porte", "#l_grillage", "#l_porte_auto", "#l_mur_vitre_porte", "#l_mur_large", "#l_facade", "#l_facade_fenetre", "#l_facade_porte", "#l_facade_auto", "#l_facade_large"]
const LIGNES := ["#palissade", "nature/fence-simple", "#l_passerelle"]      # se suivent bout à bout, dans n'importe quelle direction
const COTE := 4.0
# Les onglets, par famille. « Favoris » rassemble aussi ce qu'on vient de poser.
const FAMILLES := {
	"Terrain": ["Relief", "Sol", "Routes", "Nature", "Paysage", "Lieux"],
	"Bâtiments": ["Maisons", "Casino", "Immeubles", "Ruines", "Industrie", "Rue", "Transports"],
	"Objets": ["Intérieur", "Nourriture", "Loot", "Objets", "Militaire"],
	"Labo": ["Labos entiers", "Labo", "Horreur", "Lumières", "Accès"],
	"Vivants": ["Zombies", "Blobs", "Humains", "Animaux", "Camps", "Véhicules"],
	"Favoris": ["Favoris", "Récents"]}
# Pour la recherche : un mot d'une ligne trouve aussi les autres
const SYNONYMES := ["tonneau baril tonnelet bidon fut", "frigo refrigerateur", "voiture berline sportive tout-terrain taxi pick-up epave", "camion fourgon camionnette", "toilette wc", "tele television ecran", "armoire penderie commode placard",
	"rocher pierre caillou roche", "cadavre corps mort", "lampe lumiere lampadaire reverbere neon", "drapeau banniere", "baignoire bain", "caisse carton colis conteneur coffre malle", "arbre sapin pin feuillu palmier", "cloture barriere palissade muret grillage",
	"immeuble gratte-ciel tour", "maison pavillon chaumiere", "bateau barque voilier cargo canoe", "train locomotive wagon metro tramway", "fauteuil canape sofa", "chaise siege tabouret", "plante fleur pot", "fusil arme", "argent billet piece", "bougie torche", "pc ordinateur", "meuble etagere bibliotheque"]
const PREFS := "user://editeur.cfg"
const TUILE := Vector2(110, 118)
const B := Retouches.BLOC

var monde: Monde
var gen: GenerateurMonde
var r: Retouches
var cam: Camera3D
var outil := "Monter"
var categorie := "Relief"
var taille := 14.0
var force := 0.5
var rot := 0.0
var abandon := false            # maisons posées en ruine plutôt qu'habitées
var garni := true               # maisons posées avec leurs caisses de loot
var etat_vehicule := "bon"
var nombre := 1                 # créatures posées d'un clic
var heure := 10.0
var modifiee := false
var eleve := 0.0                # hauteur au-dessus du sol de ce qu'on pose
var grandeur := 1.0             # taille de ce qu'on pose
var dessous: SousSol            # carte souterraine ouverte, ou null à la surface

var _camera_surface := Transform3D()
var _cercle: MeshInstance3D     # taille du pinceau, sous terre

var _curseur := Vector3.INF
var _peint := false
var _t_pinceau := 0.0
var _niveau := 0.0              # hauteur visée par « Aplanir »
var _geste := {}                # geste en cours : tuiles d'avant et actions inverses
var _trait := {}                # objets posés bouton maintenu : où l'on en est
var proprio := "libres"         # à qui sera le camp qu'on pose
var _aimant := true             # les pièces de 4 m s'emboîtent
var _dernier_peint := Vector3.INF
var _vise := -1                 # chose sous la gomme
var _cadre: MeshInstance3D      # la montre en rouge
var _boites := {}               # noeud -> encombrement
var _avant_gomme := ["Relief", ""]
var _passe: Array = []          # gestes annulables
var _touches := {}              # carreaux de relief changés
var _touches_sol := {}
var _touches_route := {}
var _zone := Rect2()
var _fantome: MeshInstance3D
var _apercu: Node3D             # véhicule ou créature qu'on s'apprête à poser
var _ui: CanvasLayer
var _liste: GridContainer
var _onglets := {}
var _aide: Label
var _titre: LineEdit
var _etat: Label
var _curseurs: VBoxContainer
var _pause: PanelContainer
var _quitter_sur := false
var _ouvrir_sur: Label
var _lumiere: Button
var _toits := 1                 # 0 : tout visible, 1 : toits des labos cachés, 2 : étages aussi
var _t_toits := 0.0
var _labo_pose := Vector3.INF
var _aller: OptionButton
var _familles := {}             # famille -> bouton
var _famille := "Terrain"
var _filtre := ""               # rayon de l'onglet ouvert, "" pour tout
var _vue := ""                  # ce que montre la liste quand ce n'est pas l'onglet de l'outil : "Favoris", "Récents", "Recherche"
var _cherche: LineEdit
var _rayons: HFlowContainer
var _grille_onglets: GridContainer
var _defile: ScrollContainer
var _nom_outil: Label
var favoris: Array = []         # [onglet, nom]
var recents: Array = []


func _ready() -> void:
	gen = monde.gen
	r = Reseau.edition
	for c: Vector2i in r.relief:
		_touches[c] = true
	for c: Vector2i in r.sol:
		_touches_sol[c] = true
	for c: Vector2i in r.routes:
		_touches_route[c] = true
	cam = Camera3D.new()
	cam.fov = 65
	cam.far = 2600.0
	add_child(cam)
	cam.make_current()
	var d := gen.depart
	cam.position = d + Vector3(0, 45, 70)
	cam.rotation.x = -0.45
	_fantome = MeshInstance3D.new()
	_fantome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fantome)
	_apercu = Node3D.new()
	add_child(_apercu)
	_cercle = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.985
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 4
	var jaune := Modeles.materiau(Color(1.0, 0.75, 0.3), 2.0).duplicate()
	jaune.no_depth_test = true
	t.material = jaune
	_cercle.mesh = t
	_cercle.visible = false
	add_child(_cercle)
	_cadre = MeshInstance3D.new()
	_cadre.mesh = BoxMesh.new()
	var rouge := StandardMaterial3D.new()
	rouge.albedo_color = Color(1.0, 0.12, 0.08, 0.38)
	rouge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rouge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rouge.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cadre.material_override = rouge
	_cadre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cadre.visible = false
	add_child(_cadre)
	monde.interface.cacher()
	_creer_ui()
	_choisir("Relief", "Monter")


# ============================================================ Caméra et souris

func _process(delta: float) -> void:
	monde.ciel.heure = heure
	var tape := get_viewport().gui_get_focus_owner() is LineEdit
	if not tape and not _pause.visible:
		var v := Input.get_vector("gauche", "droite", "avant", "arriere")
		var dir := cam.global_basis * Vector3(v.x, 0, v.y)
		if Input.is_action_pressed("sauter"):
			dir.y += 1.0
		if Input.is_action_pressed("accroupi"):
			dir.y -= 1.0
		var haut := maxf(cam.position.y - gen.hauteur(cam.position.x, cam.position.z), 6.0)
		cam.position += dir * delta * clampf(haut * 1.1, 14.0, 160.0) * (3.0 if Input.is_action_pressed("courir") else 1.0)
	var milieu := dessous.centre if dessous else Vector3.ZERO
	var bord := dessous.demi if dessous else gen.demi
	cam.position.x = clampf(cam.position.x, milieu.x - bord, milieu.x + bord)
	cam.position.z = clampf(cam.position.z, milieu.z - bord, milieu.z + bord)
	cam.position.y = clampf(cam.position.y, maxf(gen.hauteur(cam.position.x, cam.position.z), 0.0) + (0.6 if dessous else 1.8), 700.0)
	for v: Ville in monde.villes.values():
		if v.dressee == 0 and v.plan.centre.distance_to(cam.position) < Ville.APPROCHE:
			v.dresser()
	_t_toits -= delta
	if _t_toits <= 0.0:
		_t_toits = 0.25
		_maj_toits()
	_viser()
	_t_pinceau -= delta
	if _peint and _curseur != Vector3.INF and _t_pinceau <= 0.0 and categorie in ["Relief", "Sol", "Routes", "Nature"]:
		_t_pinceau = 0.04 if categorie != "Nature" else 0.12
		_brosser()
	elif _peint and categorie == "Gomme":
		_gommer(true)
	elif _peint and not _trait.is_empty():
		var q := _sous_souris()
		if q != Vector3.INF:
			_prolonger(q)
	if _peint and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):       # relâché au-dessus d'un panneau
		_lacher()


## Point du sol sous la souris.
func _viser() -> void:
	_curseur = Vector3.INF
	var souris := get_viewport().get_mouse_position()
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and get_viewport().gui_get_hovered_control() == null and not _pause.visible:
		var de := cam.project_ray_origin(souris)
		var d := cam.project_ray_normal(souris)
		var t := 1.0
		while t < 900.0:
			var p := de + d * t
			if (not dessous.contient(p) and t > 2.0) if dessous else (absf(p.x) >= gen.demi or absf(p.z) >= gen.demi):
				break
			if p.y < gen.hauteur(p.x, p.z):
				var a := t - maxf(1.0, t * 0.02)
				for k in 9:
					var m := (a + t) / 2.0
					var q := de + d * m
					if q.y < gen.hauteur(q.x, q.z):
						t = m
					else:
						a = m
				_curseur = de + d * t
				break
			t += maxf(1.0, t * 0.02)
		# On peut aussi poser sur le plancher d'une maison où la caméra est entrée, ou sur un toit
		if categorie in A_POSER and categorie != "Maisons":
			var fin := _curseur if _curseur != Vector3.INF else de + d * 300.0
			var q := PhysicsRayQueryParameters3D.create(de, fin + d * 0.1, 1)
			var touche := get_world_3d().direct_space_state.intersect_ray(q)
			if not touche.is_empty() and touche["normal"].y > 0.7:
				_curseur = touche["position"]
			elif not touche.is_empty() and dessous:        # au pied de la paroi qu'on regarde
				var ou: Vector3 = touche["position"] + touche["normal"] * 0.3
				_curseur = Vector3(ou.x, gen.hauteur(ou.x, ou.z), ou.z)
	_montrer_vise()
	var pinceau := categorie in ["Relief", "Sol", "Routes", "Nature"]
	var large: float = taille if pinceau else ({"Camp de zombies": 34.0, "Grotte et son monstre": PlanGrotte.RAYON, "Hameau en ruine": 30.0, NEUVE: Bourgs.PETITE["rayon"], OTER_BOURG: 6.0}.get(outil, _rayon_deplace()) if categorie == "Lieux" else Bagnes.RAYON if _outil_camp() else 3.0)
	if monde.terrain.mat_sol:
		monde.terrain.mat_sol.set_shader_parameter("pinceau", Vector4(_curseur.x, _curseur.z, large, 1.0) if _curseur != Vector3.INF else Vector4.ZERO)
	_cercle.visible = dessous != null and pinceau and _curseur != Vector3.INF
	if _cercle.visible:
		_cercle.position = _curseur + Vector3.UP * 0.3
		_cercle.scale = Vector3(taille, 1.0, taille)
	_fantome.visible = _curseur != Vector3.INF and _fantome.mesh != null and not pinceau
	if _fantome.visible:
		var ou := _caler(_curseur)
		_fantome.position = ou[0] + Vector3.UP * _surelever()
		_fantome.rotation.y = ou[1]
		if categorie == "Labos entiers" and ou[0].distance_to(_labo_pose) < 5.0:       # ne pas cacher ce qu'on vient de poser
			_fantome.visible = false
	_apercu.visible = _curseur != Vector3.INF
	if _apercu.visible:
		_apercu.position = _curseur + Vector3.UP * _surelever()
		_apercu.rotation.y = rot


func _unhandled_input(e: InputEvent) -> void:
	if _pause.visible:
		return
	if e is InputEventMouseButton:
		get_viewport().gui_release_focus()
		if e.button_index == MOUSE_BUTTON_RIGHT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if e.pressed else Input.MOUSE_MODE_VISIBLE
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			var s := 1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			if categorie in ["Relief", "Sol", "Routes", "Nature"]:
				taille = clampf(taille * (1.0 + s * 0.12), _mini(), 80.0)
				_maj_curseurs()
			else:
				rot += s * PI / 12
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and (_curseur != Vector3.INF or _vise >= 0):
				_commencer()
				if categorie in ["Relief", "Sol", "Routes", "Nature"]:
					_peint = true
					_niveau = _curseur.y
				elif categorie == "Gomme":
					_peint = true
					_gommer(false)
				else:
					_cliquer()
					if _trait.is_empty():
						_finir()
					else:
						_peint = true
			elif not e.pressed and _peint:
				_lacher()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam.rotation.y -= e.relative.x * 0.003 * Reglages.sensibilite
		cam.rotation.x = clampf(cam.rotation.x - e.relative.y * 0.003 * Reglages.sensibilite, -1.5, 1.4)


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("echap"):
		get_viewport().set_input_as_handled()
		_pause.visible = not _pause.visible
	elif e is InputEventKey and e.pressed and e.ctrl_pressed:
		if e.keycode == KEY_Z:
			get_viewport().set_input_as_handled()
			annuler()
		elif e.keycode == KEY_S:
			get_viewport().set_input_as_handled()
			enregistrer()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_X and not get_viewport().gui_get_focus_owner() is LineEdit:
		if categorie == "Gomme":
			_choisir(_avant_gomme[0], _avant_gomme[1])
		else:
			_choisir("Gomme", "")
	elif e.is_action_pressed("tourner") and not get_viewport().gui_get_focus_owner() is LineEdit:
		rot += PI / 12


# ============================================================ Gestes et annulation

func _lacher() -> void:
	_peint = false
	_trait = {}
	_finir()


func _commencer() -> void:
	_trait = {}
	_dernier_peint = Vector3.INF
	_geste = {"relief": {}, "sol": {}, "route": {}, "inverse": []}
	_zone = Rect2(_curseur.x, _curseur.z, 0, 0)


func _finir() -> void:
	if _geste.is_empty():
		return
	if not _geste["relief"].is_empty() or _geste.has("creuse"):
		_reposer()
	elif categorie == "Nature":
		monde.nature.redessiner(_zone)
	if _geste.has("creuse") or not _geste.get("peint", [0, {}])[1].is_empty() or not _geste["relief"].is_empty() or not _geste["sol"].is_empty() or not _geste["route"].is_empty() or not _geste["inverse"].is_empty():
		_passe.append(_geste)
		if _passe.size() > 40:
			_passe.pop_front()
		modifiee = true
		_maj_etat()
	_geste = {}


## Garde une copie d'un carreau avant de le changer.
func _garder(quoi: String, c: Vector2i) -> void:
	if _geste[quoi].has(c):
		return
	_geste[quoi][c] = _lire(quoi, c)
	{"relief": _touches, "sol": _touches_sol, "route": _touches_route}[quoi][c] = true


func _lire(quoi: String, c: Vector2i) -> Variant:
	var cote := gen.cote_sol if quoi == "sol" else gen.points
	var pas := 4 if quoi == "sol" else 1
	var t = PackedFloat32Array() if quoi == "relief" else PackedByteArray()
	t.resize(B * B * pas)
	var source = {"relief": gen.hauteurs, "sol": gen.sol, "route": gen.masque_route}[quoi]
	for z in B:
		for x in B:
			var ix := c.x * B + x
			var iz := c.y * B + z
			if ix < cote and iz < cote:
				for k in pas:
					t[(z * B + x) * pas + k] = source[(iz * cote + ix) * pas + k]
	return t


func _ecrire(quoi: String, c: Vector2i, t: Variant) -> void:
	var cote := gen.cote_sol if quoi == "sol" else gen.points
	var pas := 4 if quoi == "sol" else 1
	for z in B:
		for x in B:
			var ix := c.x * B + x
			var iz := c.y * B + z
			if ix < cote and iz < cote:
				var i := (z * B + x)
				match quoi:
					"relief": gen.hauteurs[iz * cote + ix] = t[i]
					"route": gen.masque_route[iz * cote + ix] = t[i]
					_:
						for k in pas:
							gen.sol[(iz * cote + ix) * 4 + k] = t[i * 4 + k]


func annuler() -> void:
	if _passe.is_empty() or _peint:
		_dire("Rien à annuler.")
		return
	var g: Dictionary = _passe.pop_back()
	var inverses: Array = g["inverse"]
	inverses.reverse()
	for f: Callable in inverses:
		f.call()
	if g.has("creuse"):
		var s: SousSol = g["creuse"][0]
		var z := Rect2(s.centre.x - s.demi, s.centre.z - s.demi, s.taille, s.taille)
		var appuis := _appuis(z)
		s.sol = g["creuse"][1]
		s.vide = g["creuse"][2]
		_remettre(appuis)
		_zone = g["creuse"][3]
		monde.sous_sols.refaire(s, _zone)
		monde.paysage.redresser()
	if g.has("peint"):
		var s: SousSol = g["peint"][0]
		var grille: Peinture = s.peint if s else gen.peint
		for i: int in g["peint"][1]:
			grille.cases[i] = g["peint"][1][i]
		_montrer_peint(s)
		if s == null:
			monde.terrain.refaire_herbe(_curseur if _curseur != Vector3.INF else cam.position, 400.0)
	if not g["relief"].is_empty():
		var appuis := _appuis(_rect_tuiles(g["relief"].keys()))
		for c: Vector2i in g["relief"]:
			_ecrire("relief", c, g["relief"][c])
		_remettre(appuis)
		_zone = _rect_tuiles(g["relief"].keys())
		_reposer()
	for c: Vector2i in g["sol"]:
		_ecrire("sol", c, g["sol"][c])
	for c: Vector2i in g["route"]:
		_ecrire("route", c, g["route"][c])
	monde.terrain.rafraichir(not g["relief"].is_empty(), not g["sol"].is_empty() or not g["route"].is_empty())
	modifiee = true
	_maj_etat()
	_dire("Dernière action annulée.")


func _rect_tuiles(l: Array) -> Rect2:
	var a := Rect2()
	for c: Vector2i in l:
		var q := Rect2(Vector2(c) * B * Generateur.PAS - Vector2.ONE * gen.demi, Vector2.ONE * B * Generateur.PAS)
		a = q if a.size == Vector2.ZERO else a.merge(q)
	return a


# ============================================================ Pinceaux

func _brosser() -> void:
	var p := _curseur
	_zone = _zone.merge(Rect2(p.x - taille, p.z - taille, taille * 2, taille * 2))
	if categorie == "Sol" and not SOLS.has(outil):
		_peindre_cases(p, Peinture.SOLS.get(outil, 0))
		return
	if dessous:
		_creuser(p)
		return
	match categorie:
		"Relief": _sculpter(p, taille, func(h: float, f: float, i: int) -> float:
			match outil:
				"Monter": return h + f * force * 1.3
				"Creuser": return h - f * force * 1.3
				"Aplanir": return lerpf(h, _niveau, f * (0.1 + force * 0.5))
			var n := gen.points
			return lerpf(h, (gen.hauteurs[i - 1] + gen.hauteurs[i + 1] + gen.hauteurs[i - n] + gen.hauteurs[i + n]) / 4.0, f * (0.3 + force * 0.7)))
		"Sol": _peindre_sol(p)
		"Routes": _peindre_route(p)
		"Nature": _planter(p)


## Sous terre : creuse ou rebouche la roche, bouge le sol ou la voûte.
func _creuser(p: Vector3) -> void:
	var s := dessous
	if not _geste.has("creuse"):
		_geste["creuse"] = [s, s.sol.duplicate(), s.vide.duplicate(), Rect2()]
	s.modifie = true
	var cadre := Rect2(p.x - taille, p.z - taille, taille * 2, taille * 2)
	_geste["creuse"][3] = _zone
	var appuis := _appuis(cadre)
	var o := Vector2(s.centre.x - s.demi, s.centre.z - s.demi)
	var avant := s.sol.duplicate()
	for iz in range(maxi(int((cadre.position.y - o.y) / s.pas), 2), mini(int((cadre.end.y - o.y) / s.pas) + 1, s.n - 3) + 1):
		for ix in range(maxi(int((cadre.position.x - o.x) / s.pas), 2), mini(int((cadre.end.x - o.x) / s.pas) + 1, s.n - 3) + 1):
			var d := Vector2(ix * s.pas + o.x - p.x, iz * s.pas + o.y - p.z).length() / taille
			if d >= 1.0:
				continue
			var i := iz * s.n + ix
			var f := (1.0 - d * d) * (1.0 - d * d)
			match outil:
				"Creuser la roche":
					var h := (3.0 + force * maxf(taille, 6.0)) * (1.0 - pow(d, 4.0))
					if s.vide[i] < h and h > SousSol.ROC:
						s.vide[i] = h if s.vide[i] <= 0.0 else minf(s.vide[i] + 1.0 + force * 2.0, h)
				"Reboucher": s.vide[i] = 0.0
				"Monter le sol", "Baisser le sol":
					var dy := f * force * 0.9 * (1.0 if outil == "Monter le sol" else -1.0)
					dy = clampf(s.sol[i] + dy, 6.0, 140.0) - s.sol[i]
					if s.vide[i] > 0.0:                # la voûte ne bouge pas
						dy = minf(dy, s.vide[i] - SousSol.ROC - 0.4)
						s.vide[i] -= dy
					s.sol[i] += dy
				"Aplanir le sol", "Lisser le sol":
					var vers := _niveau
					if outil == "Lisser le sol":
						vers = (avant[i - 1] + avant[i + 1] + avant[i - s.n] + avant[i + s.n]) / 4.0
					var dy := (vers - s.sol[i]) * f * (0.15 + force * 0.6)
					if s.vide[i] > 0.0:
						dy = minf(dy, s.vide[i] - SousSol.ROC - 0.4)
						s.vide[i] -= dy
					s.sol[i] += dy
				_:
					if s.vide[i] > 0.0:
						s.vide[i] = clampf(s.vide[i] + f * force * (1.2 if outil == "Monter le plafond" else -1.2), SousSol.ROC + 0.8, 90.0)
	_remettre(appuis)
	monde.sous_sols.refaire(s, cadre)


## Ouvre une carte souterraine, ou revient à la surface ("").
func ouvrir(id: String) -> void:
	if dessous == null:
		_camera_surface = cam.transform
	dessous = monde.sous_sols.par_id(id)
	monde.sous_sols.ouvert_edition = id
	if dessous:
		monde.sous_sols.charger(dessous)
		cam.position = dessous.arrivee() + Vector3(0, 34, 22)
		cam.rotation = Vector3(-0.75, 0, 0)
	else:
		cam.transform = _camera_surface
	_ouvrir_sur.text = "Tu es dans : " + dessous.nom if dessous else "Tu es à la surface"
	_lumiere.visible = dessous != null
	_aller.visible = dessous == null
	_choisir("Relief" if categorie in SURFACE or categorie == "Relief" else categorie, "")


func _surelever() -> float:
	return (eleve if categorie in REGLABLES else 0.0) + (_ras_du_sol(_modele()) if categorie in Catalogue.ONGLETS else 0.0)


## Les dalles du catalogue ont leur dessus à zéro : un rien plus haut, elles ne se mélangent pas au terrain.
func _ras_du_sol(m: String) -> float:
	return 0.05 if Catalogue.CHOSES.has(m) and _est_dalle(m) else 0.0


## Applique f(hauteur, force du pinceau, indice) dans un cercle.
func _sculpter(p: Vector3, rayon: float, f: Callable) -> void:
	var appuis := _appuis(Rect2(p.x - rayon, p.z - rayon, rayon * 2, rayon * 2))
	var pas := Generateur.PAS
	for iz in range(maxi(int((p.z - rayon + gen.demi) / pas), 1), mini(int((p.z + rayon + gen.demi) / pas) + 2, gen.points - 1)):
		for ix in range(maxi(int((p.x - rayon + gen.demi) / pas), 1), mini(int((p.x + rayon + gen.demi) / pas) + 2, gen.points - 1)):
			var d := Vector2(ix * pas - gen.demi - p.x, iz * pas - gen.demi - p.z).length() / rayon
			if d >= 1.0:
				continue
			_garder("relief", Vector2i(ix / B, iz / B))
			var i := iz * gen.points + ix
			var v: float = f.call(gen.hauteurs[i], (1.0 - d * d) * (1.0 - d * d), i)
			gen.hauteurs[i] = clampf(v, -16.0, 260.0)
	_remettre(appuis)
	monde.terrain.rafraichir(true, false)


## Écart entre chaque chose posée et le sol, pour qu'elle suive le terrain.
func _appuis(z: Rect2) -> Array:
	var l := []
	for i in monde.nature.dans(z):
		var q := gen.nat_pos[i]
		l.append([i, q.y - gen.hauteur(q.x, q.z)])
	for c: Dictionary in monde.paysage.dans(z):
		var q: Vector3 = c["d"]["pos"]
		l.append([c["d"], q.y - gen.hauteur(q.x, q.z)])
	return l


func _remettre(l: Array) -> void:
	for a: Array in l:
		if a[0] is int:
			if gen.nat_type[a[0]] != "nenuphar":
				gen.nat_pos[a[0]].y = gen.hauteur(gen.nat_pos[a[0]].x, gen.nat_pos[a[0]].z) + a[1]
		else:
			a[0]["pos"].y = gen.hauteur(a[0]["pos"].x, a[0]["pos"].z) + a[1]


func _reposer() -> void:
	monde.nature.redessiner(_zone)
	monde.paysage.redresser()
	monde.terrain.refaire_herbe(Vector3(_zone.get_center().x, 0, _zone.get_center().y), _zone.size.length() / 2)


## Peint les cases de 2 m entre le dernier point et celui-ci : pas de trou quand la souris va vite.
func _peindre_cases(p: Vector3, sorte: int) -> void:
	if not _geste.has("peint"):
		_geste["peint"] = [dessous, {}]
	var grille: Peinture = dessous.peint if dessous else gen.peint
	var de := p if _dernier_peint == Vector3.INF else _dernier_peint
	var nb := maxi(ceili(Vector2(p.x - de.x, p.z - de.z).length() / maxf(taille * 0.5, 1.0)), 1)
	for k in nb:
		var q := de.lerp(p, float(k + 1) / nb)
		grille.peindre(Vector2(q.x, q.z), taille, sorte, _geste["peint"][1])
	_dernier_peint = p
	_montrer_peint(dessous)
	if dessous == null:
		monde.terrain.refaire_herbe((p + de) / 2.0, taille + p.distance_to(de) / 2.0)


func _montrer_peint(s: SousSol) -> void:
	if s:
		monde.sous_sols.rafraichir_sol(s)
	else:
		monde.terrain.peindre()


func _mini() -> float:
	return 1.0 if categorie == "Sol" else 3.0


func _peindre_sol(p: Vector3) -> void:
	_peindre_cases(p, 0)            # sinon un ancien sol peint cacherait la région
	var but: Vector4 = SOLS[outil]
	var pas := GenerateurMonde.PAS_SOL
	var rayon := maxf(taille, 7.0)
	for iz in range(maxi(int((p.z - rayon + gen.demi) / pas), 0), mini(int((p.z + rayon + gen.demi) / pas) + 2, gen.cote_sol)):
		for ix in range(maxi(int((p.x - rayon + gen.demi) / pas), 0), mini(int((p.x + rayon + gen.demi) / pas) + 2, gen.cote_sol)):
			var d := Vector2(ix * pas - gen.demi - p.x, iz * pas - gen.demi - p.z).length() / rayon
			if d >= 1.0:
				continue
			_garder("sol", Vector2i(ix / B, iz / B))
			var i := (iz * gen.cote_sol + ix) * 4
			for k in 4:
				gen.sol[i + k] = int(lerpf(gen.sol[i + k], but[k] * 255.0, (1.0 - d * d) * (0.15 + force * 0.6)) + 0.5 * signf(but[k] - 0.5) + 0.5)
	monde.terrain.rafraichir(false, true)
	monde.terrain.refaire_herbe(p, rayon)


func _peindre_route(p: Vector3) -> void:
	var pas := Generateur.PAS
	var rayon := clampf(taille, 3.0, 20.0)
	for iz in range(maxi(int((p.z - rayon + gen.demi) / pas), 0), mini(int((p.z + rayon + gen.demi) / pas) + 2, gen.points)):
		for ix in range(maxi(int((p.x - rayon + gen.demi) / pas), 0), mini(int((p.x + rayon + gen.demi) / pas) + 2, gen.points)):
			var d := Vector2(ix * pas - gen.demi - p.x, iz * pas - gen.demi - p.z).length()
			if d >= rayon + 1.5:
				continue
			_garder("route", Vector2i(ix / B, iz / B))
			var i := iz * gen.points + ix
			var v := int(255.0 * (1.0 - smoothstep(rayon - 1.2, rayon + 1.4, d)))
			gen.masque_route[i] = maxi(gen.masque_route[i], v) if outil == "Tracer une route" else mini(gen.masque_route[i], 255 - v)
	if outil == "Tracer une route":
		_arracher(p, rayon + 1.0, false)
	monde.terrain.rafraichir(false, true)
	monde.terrain.refaire_herbe(p, rayon)


func _planter(p: Vector3) -> void:
	if outil == "Tout arracher":
		_arracher(p, taille, true)
		return
	var a: Array = ARBRES[outil]
	var petit: bool = not DB.NATURE[a[0]].has("rayon")
	for essai in maxi(1, int(taille * taille * 0.006 * (0.4 + force * 1.6) * (2.0 if petit else 1.0))):
		var q := p + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * taille
		if absf(q.x) > gen.demi - 8 or absf(q.z) > gen.demi - 8 or not monde.nature.autour(q, 1.6 if petit else 3.4).is_empty():
			continue
		q.y = gen.hauteur(q.x, q.z)
		if q.y < 0.3:
			continue
		q = Vector3(snappedf(q.x, 0.25), q.y - 0.1, snappedf(q.z, 0.25))
		var ligne := [a[0], a[1].pick_random(), q.x, q.z, randf() * TAU, randf_range(a[2].x, a[2].y)]
		var i := monde.nature.ajouter(ligne[0], ligne[1], q, ligne[4], ligne[5])
		r.arraches.erase(Retouches.cle(q))
		r.plantes.append(ligne)
		_geste["inverse"].append(func():
			r.plantes.erase(ligne)
			_masquer(i))
	monde.nature.redessiner(Rect2(p.x - taille, p.z - taille, taille * 2, taille * 2))


func _masquer(i: int) -> void:
	monde.nature.vides[i] = INF
	monde.nature._montrer(i, false)


func _arracher(p: Vector3, rayon: float, tout: bool) -> void:
	for i in monde.nature.autour(p, rayon):
		if not tout and not DB.NATURE[gen.nat_type[i]].has("rayon"):
			continue
		var q := gen.nat_pos[i]
		var ligne = null
		for l: Array in r.plantes:
			if absf(l[2] - q.x) < 0.01 and absf(l[3] - q.z) < 0.01:
				ligne = l
		if ligne == null:
			r.arraches[Retouches.cle(q)] = true
		else:
			r.plantes.erase(ligne)
		_masquer(i)
		_geste["inverse"].append(func():
			if ligne == null:
				r.arraches.erase(Retouches.cle(q))
			else:
				r.plantes.append(ligne)
			monde.nature.vides.erase(i)
			monde.nature._montrer(i, true))


# ============================================================ Objets et lieux

func _cliquer() -> void:
	match categorie:
		_ when categorie in A_POSER:
			if outil == "Retirer":
				_retirer()
			else:
				_entamer()
		"Lieux":
			if outil == NEUVE or outil == OTER_BOURG:
				_gerer_bourg()
			elif outil.begins_with("Placer : ") or outil.begins_with("Déplacer"):
				_deplacer()
			else:
				_ajouter_lieu()


func _modele() -> String:
	return "" if categorie in ["Maisons", "Labos entiers"] or outil == "Retirer" else _choix().get("modele", "")


func _est_dalle(m: String) -> bool:
	return m in DALLES or Catalogue.a(m, "d") or Catalogue.a(m, "D")


func _est_pan(m: String) -> bool:
	return m in PANS or Catalogue.a(m, "p")


func _cote(m: String) -> float:
	return COTE * 2.0 if Catalogue.a(m, "D") else COTE


## Grille d'emboîtement au point visé : celle des pièces de 4 m déjà posées à côté, sinon une nouvelle.
func _repere(p: Vector3) -> Dictionary:
	var cote := _cote(_modele())
	var l := cote * grandeur
	var pan := _est_pan(_modele())
	var mieux := 1.6 * l
	var r0 := {"l": l, "rot": rot, "neuf": true, "o": p + (Vector3(0, 0, l / 2) if pan else Vector3.ZERO).rotated(Vector3.UP, rot)}
	if not _aimant:
		return r0
	for o in r.objets:
		if o == null or not (_est_dalle(o["modele"]) or _est_pan(o["modele"])) or _cote(o["modele"]) != cote or absf(o["ech"] - grandeur) > 0.05:
			continue
		var q: Vector3 = o["pos"]
		q.y -= Labo.EN_HAUTEUR.get(o["modele"], 0.0) + _ras_du_sol(o["modele"])
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < mieux and absf(q.y - p.y) < 1.2:
			mieux = d
			r0 = {"l": l, "rot": o["rot"], "neuf": false, "o": q + (Vector3(0, 0, l / 2) if _est_pan(o["modele"]) else Vector3.ZERO).rotated(Vector3.UP, o["rot"])}
	return r0


func _vers_grille(g: Dictionary, p: Vector3) -> Vector2:
	var v: Vector3 = (p - g["o"]).rotated(Vector3.UP, -g["rot"]) / g["l"]
	return Vector2(v.x, v.z)


func _de_grille(g: Dictionary, c: Vector2) -> Vector3:
	return g["o"] + Vector3(c.x, 0, c.y).rotated(Vector3.UP, g["rot"]) * g["l"]


## Où se posera la pièce visée : [position, angle].
func _caler(p: Vector3) -> Array:
	if categorie == "Labos entiers":
		return _caler_labo(p)
	var m := _modele()
	if not (_est_dalle(m) or _est_pan(m)):
		return [p, rot]
	var g := _repere(p)
	if g["neuf"]:
		return [p, rot]
	var c := _vers_grille(g, p)
	var case := c.round()
	if _est_dalle(m):
		return [_de_grille(g, case), g["rot"]]
	var f := c - case
	var r1 := [_de_grille(g, case + Vector2(0.5 * (1.0 if f.x >= 0 else -1.0), 0)), g["rot"] + PI / 2]
	if absf(f.y) >= absf(f.x):
		r1 = [_de_grille(g, case + Vector2(0, 0.5 * (1.0 if f.y >= 0 else -1.0))), g["rot"]]
	if m.begins_with("#l_facade") and cos(r1[1] - rot) < -0.01:       # une façade a un dehors : la molette choisit le côté
		r1[1] += PI
	return r1


## Premier objet d'un trait ; la suite se pose tant que le bouton reste enfoncé.
func _entamer() -> void:
	if categorie == "Labos entiers":
		if outil == OTER_LABO:
			_oter_labo()
		else:
			_poser_labo(_caler(_curseur))
		return
	if outil == OTER_CASINO:
		_oter_labo()
		return
	if outil == CASINO_GARNI:
		var tout := [["#c_salle", Vector3.ZERO, 0.0, 0]]
		for q: Array in MobilierCasino.garniture():
			tout.append([q[0], Vector3(q[1], q[4] + 0.05, q[2]), q[3], 0])
		_poser_ensemble(_curseur, rot, tout, MobilierCasino.demi("#c_salle") + Vector2(0, 5), MobilierCasino.SALLE.y)
		_dire("Casino posé. Chaque table se gomme ou se déplace à part.")
		return
	if _outil_camp():
		_gerer_camp()
		return
	if categorie == "Camps" and Bagnes.autour(gen, _curseur).is_empty():
		_dire("Gardes et esclaves se posent dans un camp d'esclaves, ou juste autour.")
		return
	var p := _curseur
	var m := _modele()
	var ou := _caler(p)
	if _est_dalle(m) or _est_pan(m):
		var g := _repere(p)
		_trait = {"genre": "dalle" if _est_dalle(m) else "pan", "g": g, "ici": _vers_grille(g, ou[0]), "axe": Vector2.RIGHT if absf(sin(ou[1] - g["rot"])) < 0.5 else Vector2.DOWN, "noeud": null}
		_emboiter(ou[0], ou[1])
		return
	_poser(p, rot)
	if categorie == "Accès":
		return
	if (m in LIGNES or Catalogue.a(m, "l")) and _fantome.mesh:
		_trait = {"genre": "ligne", "ici": p, "noeud": null, "l": _long()}
	else:
		_trait = {"genre": "libre", "ici": p, "l": _ecart()}


## Longueur d'une clôture, et l'angle à ajouter si son modèle est tourné.
func _long() -> float:
	var b := _fantome.mesh.get_aabb().size * grandeur
	return maxf(maxf(b.x, b.z), 0.5)


## Distance entre deux objets posés à la suite, d'après leur taille.
func _ecart() -> float:
	var o := {} if categorie == "Maisons" else _choix()
	if categorie == "Maisons":
		var t := _type_maison()
		return 32.0 if t == "tour" else maxf(Batiment.PLANS[t]["l"].max(), Batiment.PLANS[t]["p"].max()) + 6.0
	if categorie == "Véhicules":
		return 6.5
	if categorie in CREATURES:
		return 4.0 + nombre
	if o.get("genre", "") == "caisse" or _fantome.mesh == null:
		return 1.5 if o.get("genre", "") == "caisse" else 2.2 * grandeur
	var b := _fantome.mesh.get_aabb().size * grandeur
	return maxf(maxf(b.x, b.z) * 1.05, 0.6)


## Point visé pendant un trait. Les pièces emboîtées restent au niveau de la première.
func _sous_souris() -> Vector3:
	if _trait["genre"] in ["dalle", "pan"] and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		var s := get_viewport().get_mouse_position()
		var de := cam.project_ray_origin(s)
		var d := cam.project_ray_normal(s)
		if d.y < -0.02:
			var t: float = (_trait["g"]["o"].y - de.y) / d.y
			if t > 0.0 and t < 300.0:
				return de + d * t
	return _curseur


func _hauteur_pose(q: Vector3, vu: float) -> float:
	var h := gen.hauteur(q.x, q.z)
	return vu if vu - h > 0.5 else h


## Continue le trait jusqu'au point q.
func _prolonger(q: Vector3) -> void:
	match _trait["genre"]:
		"dalle":
			var g: Dictionary = _trait["g"]
			var de: Vector2 = _trait["ici"]
			var vers := _vers_grille(g, q)
			if (vers - de).abs()[(vers - de).abs().max_axis_index()] < 0.55:
				return
			vers = vers.round()
			var nb := mini(int(maxf(absf(vers.x - de.x), absf(vers.y - de.y))), 60)
			for k in nb:
				_trait["ici"] = de.lerp(vers, float(k + 1) / nb).round()
				_emboiter(_de_grille(g, _trait["ici"]), g["rot"])
		"pan":
			var g: Dictionary = _trait["g"]
			var c := _vers_grille(g, q)
			if _trait["noeud"] == null:
				if c.distance_to(_trait["ici"]) < 0.75:
					return
				var a: Vector2 = _trait["ici"] + _trait["axe"] * 0.5
				var b: Vector2 = _trait["ici"] - _trait["axe"] * 0.5
				_trait["noeud"] = a if c.distance_to(a) < c.distance_to(b) else b
			for k in 60:
				var v: Vector2 = c - _trait["noeud"]
				if maxf(absf(v.x), absf(v.y)) < 0.65:
					break
				var pas := Vector2(signf(v.x), 0) if absf(v.x) >= absf(v.y) else Vector2(0, signf(v.y))
				_emboiter(_de_grille(g, _trait["noeud"] + pas / 2.0), g["rot"] + (0.0 if pas.y == 0.0 else PI / 2))
				_trait["noeud"] += pas
		"ligne":
			var l: float = _trait["l"]
			var ici: Vector3 = _trait["ici"]
			if _trait["noeud"] == null:
				if Vector2(q.x - ici.x, q.z - ici.z).length() < l:
					return
				var b := _fantome.mesh.get_aabb()
				var bout := (Vector3.RIGHT if b.size.x >= b.size.z else Vector3.BACK).rotated(Vector3.UP, rot) * l / 2
				var milieu := ici + (b.get_center() * Vector3(1, 0, 1) * grandeur).rotated(Vector3.UP, rot)
				_trait["noeud"] = milieu + bout if q.distance_to(milieu + bout) < q.distance_to(milieu - bout) else milieu - bout
			for k in 60:
				var v: Vector3 = (q - _trait["noeud"]) * Vector3(1, 0, 1)
				if v.length() < l:
					break
				v = v.normalized()
				var b := _fantome.mesh.get_aabb()
				var angle := atan2(-v.z, v.x) + (0.0 if b.size.x >= b.size.z else PI / 2)
				var p: Vector3 = _trait["noeud"] + v * l / 2 - (b.get_center() * Vector3(1, 0, 1) * grandeur).rotated(Vector3.UP, angle)
				p.y = ici.y if _modele() == "#l_passerelle" else _hauteur_pose(p, q.y)
				_poser(p, angle)
				_trait["noeud"] += v * l
		"libre":
			for k in 60:
				var v: Vector3 = (q - _trait["ici"]) * Vector3(1, 0, 1)
				if v.length() < _trait["l"]:
					break
				var p: Vector3 = _trait["ici"] + v.normalized() * _trait["l"]
				p.y = _hauteur_pose(p, q.y)
				_trait["ici"] = p
				_poser(p, rot)


## Pose une pièce de 4 m. Une autre sorte déjà à cette place est remplacée ; la même n'est pas doublée.
func _emboiter(p: Vector3, angle: float) -> void:
	var m := _modele()
	var h := p.y + _surelever()
	for o in r.objets.duplicate():
		if o == null or not (o["modele"] == m or (_est_pan(m) and _est_pan(o["modele"]) and _cote(m) == _cote(o["modele"]))):
			continue
		if o["pos"].distance_to(Vector3(p.x, h, p.z)) < 0.5 * grandeur:
			if o["modele"] == m:
				return
			for k in monde.paysage._choses.size():
				var c: Dictionary = monde.paysage._choses[k]
				if not c.is_empty() and is_same(c["d"].get("source"), o):
					_enlever(k)
					break
	_poser(p, angle)


func _poser(p: Vector3, angle: float) -> void:
	var o := {"pos": p + Vector3.UP * _surelever(), "rot": angle, "ech": grandeur if categorie in REGLABLES else 1.0, "genre": "decor", "modele": ""}
	if categorie == "Accès" and outil.begins_with("Porte"):
		if dessous:
			_dire("Les portes des grottes se posent à la surface.")
			return
		_aplanir_sous(p, 7.0)
	if categorie == "Maisons":
		var type := _type_maison()
		if type == "tour":
			o["genre"] = "tour"
			o["etages"] = randi_range(4, 9)
			o["graine"] = randi() % 5
			_aplanir_sous(p, 13.0)
		else:
			o["genre"] = "maison"
			o["modele"] = type
			o["graine"] = randi() % 5
			o["etat"] = "abandonnee" if abandon else "habitee"
			_aplanir_sous(p, 9.5)
		o["loot"] = garni
	else:
		o.merge(_choix(), true)
	if o["genre"] == "maison":           # les plus grands débordent des 9 m habituels
		var plan: Dictionary = Batiment.PLANS[o["modele"]]
		var rayon := Vector2(plan["l"][0], plan["p"][0]).length() / 2.0
		if rayon > 9.5:
			_aplanir_sous(p, rayon + 0.5)
			_arracher(p, rayon, true)
	if o["genre"] in ["maison", "tour", "entree"]:
		_arracher(p, {"maison": 9.0, "tour": 12.0, "entree": 7.0}[o["genre"]], true)
	if o["modele"] == "#c_salle":
		_preparer_sol(p, angle, (MobilierCasino.demi("#c_salle") + Vector2(0, 5)) * grandeur, MobilierCasino.SALLE.y * grandeur)
		if dessous == null:
			_arracher(p, 27.0 * grandeur, true)
	if categorie == "Immeubles":          # comme une maison : terrain plat, et plus d'arbres dessous
		var t := Modeles.maille(o["modele"]).get_aabb().size * grandeur
		var rayon := maxf(t.x, t.z) / 2.0
		if rayon > 2.5:
			_aplanir_sous(p, rayon)
			_arracher(p, rayon, true)
	_retenir()
	if _est_dalle(o["modele"]) and dessous == null:
		monde.terrain.refaire_herbe(p, 4.0 * o["ech"])
	r.objets.append(o)
	var d := gen.poser_objet(o)
	monde.paysage.ajouter(d[0], d[1], -1)
	if o["genre"] in ["maison", "tour"]:
		for c in gen.equiper(d[1]):
			monde.paysage.ajouter("caisse", c, -1)
		monde.terrain.refaire_herbe(p, 14.0)
	_geste["inverse"].append(func():
		r.objets.erase(o)
		_effacer(d[0], d[1]))


## Ce que désigne l'outil choisi, hors maisons : {genre, modele, ...}.
func _choix() -> Dictionary:
	match categorie:
		"Véhicules":
			for t: String in DB.VEHICULES:
				if DB.VEHICULES[t]["nom"] == outil:
					return {"genre": "vehicule", "modele": t, "etat": etat_vehicule}
		"Zombies", "Blobs", "Humains", "Animaux", "Camps":
			if _outil_camp():
				return {}
			return {"genre": "presence", "modele": Presences.catalogue(categorie)[outil], "nombre": nombre}
		"Labo": return {"modele": Labo.MATOS[outil]}
		"Casino": return {"modele": MobilierCasino.MEUBLES.get(outil, "#c_salle")}
		"Horreur": return {"modele": Labo.HORREUR[outil]}
		"Lumières": return {"modele": Labo.LUMIERES[outil]}
		"Accès":
			for id: String in SousSol.PLANS:
				if outil == "Porte : " + SousSol.PLANS[id]["nom"]:
					return {"genre": "entree", "modele": id}
			for c: String in DB.CARTES_ACCES:
				if outil == DB.OBJETS[c]["nom"]:
					return {"genre": "caisse", "modele": c}
		"Loot":
			var t = _caisses().find_key(outil)
			if t != null:
				return {"genre": "caisse", "modele": t}
			return {"modele": FOUILLES[outil]}
		_ when categorie in Catalogue.ONGLETS: return {"modele": Catalogue.onglet(categorie)[outil]}
	return {"modele": DECORS[outil]}


## Table de butin -> nom affiché. Une table ajoutée au jeu apparaît d'elle-même.
static func _caisses() -> Dictionary:
	var c := {}
	for t: String in DB.BUTIN_CAISSES:
		c[t] = CAISSES.get(t, "Caisse : " + t)
	return c


func _liste_de(genre: String) -> Array:
	return {"maison": gen.batiments, "tour": gen.tours, "caisse": gen.caisses, "decor": gen.decors, "vehicule": gen.vehicules_poses, "presence": gen.presences, "entree": gen.entrees}[genre]


## Fait disparaître une chose de la carte et de l'écran, avec les caisses qu'elle contient.
func _effacer(genre: String, d: Dictionary) -> void:
	_oublier(genre, d)
	for k in monde.paysage._choses.size():
		var c: Dictionary = monde.paysage._choses[k]
		if not c.is_empty() and is_same(c["d"], d):
			monde.paysage.enlever(k)
	if genre in ["maison", "tour"]:
		for q in d.get("caisses", []):
			_effacer("caisse", q)


## Retire une chose des listes de la carte, sans confondre deux choses semblables.
func _oublier(genre: String, d: Dictionary) -> void:
	var l := _liste_de(genre)
	for i in l.size():
		if is_same(l[i], d):
			l.remove_at(i)
			return


func _aplanir_sous(p: Vector3, rayon: float) -> void:
	if dessous:
		return
	_zone = _zone.merge(Rect2(p.x - rayon * 1.7, p.z - rayon * 1.7, rayon * 3.4, rayon * 3.4))
	var large := rayon * 1.7
	_sculpter(p, large, func(h: float, f: float, _i: int) -> float:
		var d := sqrt(1.0 - sqrt(f)) * large
		return lerpf(p.y, h, smoothstep(rayon, large, d)))


# ============================================================ Labos entiers

## Où se posera le labo : aligné sur le labo ou le couloir voisin s'il y en a un.
func _caler_labo(p: Vector3) -> Array:
	if not _aimant or not Labos.PLANS.has(outil):
		return [p, rot]
	var n := Labos.cases(outil)
	var mieux := Vector2(n).length() * COTE / 2.0 + 5.0
	var pres = null
	for o in r.objets:
		if o == null or o["modele"] != "#l_sol" or absf(o["ech"] - 1.0) > 0.01 or absf(o["pos"].y - p.y) > 2.5:
			continue
		var d := Vector2(o["pos"].x - p.x, o["pos"].z - p.z).length()
		if d < mieux:
			mieux = d
			pres = o
	if pres == null:
		return [p, rot]
	var angle: float = pres["rot"] + roundf(angle_difference(pres["rot"], rot) / (PI / 2)) * PI / 2
	var v: Vector3 = (p - pres["pos"]).rotated(Vector3.UP, -angle) / COTE
	var decale := Vector2(0.5 * float(n.x % 2 == 0), 0.5 * float(n.y % 2 == 0))
	v = Vector3(roundf(v.x - decale.x) + decale.x, 0, roundf(v.z - decale.y) + decale.y)
	return [pres["pos"] + v.rotated(Vector3.UP, angle) * COTE, angle]


## Pose toutes les pièces d'un labo : un seul geste, donc un seul « annuler ».
func _poser_labo(ou: Array) -> void:
	var p: Vector3 = ou[0]
	var angle: float = ou[1]
	_poser_ensemble(p, angle, Labos.pieces(outil), Vector2(Labos.cases(outil)) * COTE / 2.0, Labos.PLANS[outil].size() * Labos.H)
	_labo_pose = p
	_dire("Labo posé." + (" Les toits sont cachés pour voir dedans." if _toits > 0 else ""))


## pieces : [modèle, position, rotation, étage], autour de p.
func _poser_ensemble(p: Vector3, angle: float, pieces: Array, demi: Vector2, haut: float) -> void:
	_preparer_sol(p, angle, demi, haut)
	if dessous == null:
		_arracher(p, demi.length() + 1.0, true)
	_retenir()
	var voisins := r.objets.filter(func(o): return o != null and (_est_pan(o["modele"]) or _est_dalle(o["modele"])) and o["pos"].distance_to(p) < demi.length() + 10.0)
	var id := "%d" % (Time.get_unix_time_from_system() * 1000.0)
	var repere := Transform3D(Basis(Vector3.UP, angle), p)
	var poses := []
	for q: Array in pieces:
		var ici: Vector3 = repere * q[1]
		var m: String = q[0]
		if voisins.any(func(o): return o["pos"].distance_to(ici) < 0.5 and _est_pan(o["modele"]) == _est_pan(m) and _est_dalle(o["modele"]) == _est_dalle(m)):
			continue               # un mur ou un sol voisin y est déjà
		var o := {"pos": ici, "rot": angle + q[2], "ech": 1.0, "genre": "decor", "modele": m, "labo": id, "etage": q[3]}
		r.objets.append(o)
		var d := gen.poser_objet(o)
		monde.paysage.ajouter(d[0], d[1], -1)
		poses.append(d[1])
	if dessous == null:
		monde.terrain.refaire_herbe(p, demi.length() + 4.0)
	_geste["inverse"].append(func(): _oter_pieces(poses))


## Enlève d'un coup beaucoup de pièces posées à la main.
func _oter_pieces(l: Array) -> void:
	for d: Dictionary in l:
		d["parti"] = true
		d["source"]["parti"] = true
	r.objets = r.objets.filter(func(o): return o == null or not o.has("parti"))
	for k in monde.paysage._choses.size():
		if monde.paysage._choses[k].get("d", {}).has("parti"):
			monde.paysage.enlever(k)
	for i in range(gen.decors.size() - 1, -1, -1):
		if gen.decors[i].has("parti"):
			gen.decors.remove_at(i)
	for d: Dictionary in l:
		d.erase("parti")
		d["source"].erase("parti")
	if dessous == null and not l.is_empty():
		monde.terrain.refaire_herbe(l[0]["pos"], 60.0)


## Tout ce qui reste des pièces du labo visé. Ce que Max a mis dedans ne bouge pas.
func _oter_labo() -> void:
	var id := ""
	var mieux := 6.0
	for d in gen.decors:
		if d.get("source", {}).has("labo") and absf(d["pos"].y - _curseur.y) < 8.0:
			var e := Vector2(d["pos"].x - _curseur.x, d["pos"].z - _curseur.z).length()
			if e < mieux:
				mieux = e
				id = d["source"]["labo"]
	if id == "":
		_dire("Rien à supprimer ici : clique au milieu d'un labo ou d'un casino posé en entier.")
		return
	var l := gen.decors.filter(func(d): return d.get("source", {}).get("labo", "") == id)
	_oter_pieces(l)
	_geste["inverse"].append(func():
		for d: Dictionary in l:
			r.objets.append(d["source"])
			gen.decors.append(d)
			monde.paysage.ajouter("decor", d, -1)
		gen._nb_dalles = -1)
	_dire("Supprimé. Ce que tu avais mis dedans est resté : gomme-le si besoin.")


## Terrain plat sous un rectangle ; sous terre, la roche est creusée assez haut pour contenir le bâtiment.
func _preparer_sol(p: Vector3, angle: float, demi: Vector2, haut: float) -> void:
	var ecart := func(x: float, z: float) -> float:          # distance au bord du rectangle
		var q := Vector2(x - p.x, z - p.z).rotated(angle).abs() - demi
		return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	var large := demi.length() + 18.0
	_zone = _zone.merge(Rect2(p.x - large, p.z - large, large * 2, large * 2))
	if dessous == null:
		_sculpter(p, large, func(h: float, _f: float, i: int) -> float:
			var d: float = ecart.call((i % gen.points) * Generateur.PAS - gen.demi, (i / gen.points) * Generateur.PAS - gen.demi)
			return lerpf(p.y, h, smoothstep(Generateur.PAS * 1.5, Generateur.PAS * 1.5 + 9.0, d)))
		return
	var s := dessous
	if not _geste.has("creuse"):
		_geste["creuse"] = [s, s.sol.duplicate(), s.vide.duplicate(), Rect2()]
	s.modifie = true
	_geste["creuse"][3] = _zone
	var cadre := Rect2(p.x - large, p.z - large, large * 2, large * 2)
	var appuis := _appuis(cadre)
	var o := Vector2(s.centre.x - s.demi, s.centre.z - s.demi)
	for iz in range(maxi(int((cadre.position.y - o.y) / s.pas), 2), mini(int((cadre.end.y - o.y) / s.pas) + 1, s.n - 3) + 1):
		for ix in range(maxi(int((cadre.position.x - o.x) / s.pas), 2), mini(int((cadre.end.x - o.x) / s.pas) + 1, s.n - 3) + 1):
			var d: float = ecart.call(ix * s.pas + o.x, iz * s.pas + o.y)
			var i := iz * s.n + ix
			var dy := (p.y - s.sol[i]) * (1.0 - smoothstep(s.pas * 1.5, s.pas * 1.5 + 5.0, d))
			if s.vide[i] > 0.0:                    # la voûte ne bouge pas, sauf si elle est trop basse
				s.vide[i] = maxf(s.vide[i] - dy, SousSol.ROC + 0.4)
			s.sol[i] += dy
			if d < s.pas * 2.0 + 1.0:
				s.vide[i] = maxf(s.vide[i], haut + 3.0)
	_remettre(appuis)
	monde.sous_sols.refaire(s, cadre)


## En édition seulement : toits et étages s'effacent pour voir et remplir l'intérieur. En jeu, ils sont là.
func _maj_toits() -> void:
	for k: int in monde.paysage._noeuds:
		var c: Dictionary = monde.paysage._choses[k]
		if c.get("genre", "") != "decor":
			continue
		var d: Dictionary = c["d"]
		var cache: bool = _toits > 0 and d["modele"] in Labo.TOITS or _toits > 1 and (d["modele"] == "#c_salle" or d.get("source", {}).get("etage", 0) > 0)
		var n: Node3D = monde.paysage._noeuds[k]
		if n.visible == cache:
			n.visible = not cache
			for corps: CollisionObject3D in n.find_children("*", "CollisionObject3D", true, false):
				corps.collision_layer = 0 if cache else 1


func _retirer() -> void:
	var k := monde.paysage.plus_proche(_curseur)
	if k < 0:
		_dire("Rien à retirer ici : vise une chose posée, au plus près.")
		return
	_enlever(k)


# ============================================================ Gomme

## Encombrement d'une chose affichée, dans son propre repère.
func _boite(n: Node3D) -> AABB:
	if _boites.has(n.get_instance_id()):
		return _boites[n.get_instance_id()]
	var tout := AABB()
	var inverse := n.global_transform.affine_inverse()
	for q: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):       # un corps : ses os disent sa vraie pose, pas son maillage
		for i in q.get_bone_count():
			var os := q.get_bone_name(i)
			if os in ["Root", "Bone"] or os.begins_with("Pole") or os.begins_with("PT") or os.contains("IK"):      # repères d'animation, loin du corps
				continue
			var p := inverse * q.global_transform * q.get_bone_global_pose(i).origin
			var b := AABB(p, Vector3.ZERO).grow(0.14)
			tout = b if tout.size == Vector3.ZERO else tout.merge(b)
	for v: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false):
		if v is Light3D or v is VisibleOnScreenNotifier3D or v is CPUParticles3D or v is GPUParticles3D or v is Label3D or (v is GeometryInstance3D and v.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY) or (v is MeshInstance3D and v.skin != null):
			continue
		if tout.size != Vector3.ZERO and v is Decal:
			continue                       # la mare sous un corps ne compte pas : on vise le corps
		var b := v.get_aabb()
		if v is Decal:                 # une tache n'a pas d'épaisseur
			b = AABB(Vector3(b.position.x, -0.05, b.position.z), Vector3(b.size.x, 0.1, b.size.z))
		b = inverse * v.global_transform * b
		tout = b if tout.size == Vector3.ZERO else tout.merge(b)
	if tout.size == Vector3.ZERO:
		tout = AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	if _boites.size() > 4000:
		_boites.clear()
	_boites[n.get_instance_id()] = tout
	return tout


## La première chose que touche un rayon, ou -1.
func _toucher(de: Vector3, d: Vector3, limite: float) -> int:
	var r0 := -1
	var dedans := -1                 # la caméra est tout contre
	var mieux := limite
	# Un bâtiment se vise par ses murs, et on ne voit rien au travers. Caméra dedans, il ne craint rien.
	var touche := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + d * limite, 1))
	if not touche.is_empty():
		for k: int in monde.paysage._noeuds:
			if monde.paysage._choses[k]["genre"] in ["maison", "tour"] and monde.paysage._noeuds[k].is_ancestor_of(touche["collider"]):
				mieux = de.distance_to(touche["position"]) + 0.3
				if not _boite(monde.paysage._noeuds[k]).has_point(monde.paysage._noeuds[k].global_transform.affine_inverse() * de):
					r0 = k
	for k: int in monde.paysage._noeuds:
		var genre: String = monde.paysage._choses[k]["genre"]
		var n: Node3D = monde.paysage._noeuds[k]
		if not n.visible or genre in ["grotte", "maison", "tour"] or n.global_position.distance_to(de) > mieux + 30.0:
			continue
		var inverse := n.global_transform.affine_inverse()
		var b := _boite(n)
		var ici := inverse * de
		if b.has_point(ici):
			dedans = k
			continue
		var t = b.intersects_ray(ici, inverse.basis * d)
		if t != null and ici.distance_to(t) < mieux:
			mieux = ici.distance_to(t)
			r0 = k
	return r0 if r0 >= 0 else dedans


func _montrer_vise() -> void:
	_vise = -1
	if categorie == "Gomme" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and get_viewport().gui_get_hovered_control() == null and not _pause.visible:
		var s := get_viewport().get_mouse_position()
		var de := cam.project_ray_origin(s)
		_vise = _toucher(de, cam.project_ray_normal(s), de.distance_to(_curseur) + 1.5 if _curseur != Vector3.INF else 300.0)
	_cadre.visible = _vise >= 0
	if _vise >= 0:
		var n: Node3D = monde.paysage._noeuds[_vise]
		var b := _boite(n).grow(0.04)
		_cadre.global_transform = n.global_transform * Transform3D(Basis.from_scale(b.size), b.get_center())


## En restant appuyé, la gomme n'emporte que ce que Max a posé ; une chose d'origine demande un clic à elle.
func _gommer(suite: bool) -> void:
	if _vise < 0:
		return
	var c: Dictionary = monde.paysage._choses[_vise]
	if c.is_empty() or (suite and not c["d"].has("source")):
		return
	_enlever(_vise)
	_vise = -1


func _enlever(k: int) -> void:
	var c: Dictionary = monde.paysage._choses[k]
	var d: Dictionary = c["d"]
	var genre: String = c["genre"]
	var dedans: Array = d.get("caisses", []).filter(func(q): return gen.caisses.any(func(x): return is_same(x, q)))
	var camp: Dictionary = monde.bagnes.par_id(d["bagne"]) if d.has("bagne") else {}
	if d.get("fixe", false):
		_dire("Les esclaves travaillent ici : ce rocher part seulement avec le camp entier.")
		return
	_effacer(genre, d)
	if d.has("source"):
		r.objets.erase(d["source"])
	elif not camp.is_empty():
		camp.get_or_add("sans", []).append(d["piece"])
	else:
		r.retires[Retouches.cle_objet(genre, d["pos"])] = true
	_geste["inverse"].append(func():
		if d.has("source"):
			r.objets.append(d["source"])
		elif d.has("bagne"):
			monde.bagnes.par_id(d["bagne"])["sans"].erase(d["piece"])
		else:
			r.retires.erase(Retouches.cle_objet(genre, d["pos"]))
		_liste_de(genre).append(d)
		monde.paysage.ajouter(genre, d, -1)
		for q in dedans:
			gen.caisses.append(q)
			monde.paysage.ajouter("caisse", q, -1))


# ============================================================ Camps d'esclaves

func _outil_camp() -> bool:
	return categorie == "Camps" and (outil in CAMP_OUTILS or outil.begins_with("Déplacer"))


func _proprio_nom() -> String:
	return "Pillards" if proprio == "pillards" else Factions.FACTIONS[proprio]["nom"]


func _gerer_camp() -> void:
	var p := _curseur
	var avant: Array = r.bagnes.duplicate(true)
	var bouges := []                 # [données, position, angle] d'avant
	var partis := []
	if outil == "Nouveau camp":
		if not _place_libre(p, Bagnes.RAYON + 3.0, ""):
			return
		r.bagnes.append(Bagnes.neuf(r.bagnes, proprio, p, rot))
		_dire("%s, tenu par : %s." % [r.bagnes[-1]["nom"], _proprio_nom()])
	elif outil.begins_with("Déplacer"):
		var l: Array = r.bagnes.filter(func(x): return x["nom"] == outil.trim_prefix("Déplacer : "))
		if l.is_empty() or not _place_libre(p, Bagnes.RAYON + 3.0, l[0]["id"]):
			return
		_suivre_camp(l[0], p, bouges)
		l[0]["pos"] = p
		l[0]["rot"] = rot
		_dire("%s déplacé, avec ce que tu avais posé dedans." % l[0]["nom"])
	else:
		var b := Bagnes.autour(gen, p, Bagnes.RAYON + 6.0)
		if b.is_empty():
			_dire("Vise un camp d'esclaves.")
			return
		if outil == "Changer le propriétaire":
			b["faction"] = proprio
			_dire("%s appartient maintenant à : %s." % [b["nom"], _proprio_nom()])
		else:
			for d: Dictionary in gen.presences.duplicate():
				if d["type"].begins_with("bagne/") and d.has("source") and is_same(Bagnes.autour(gen, d["pos"]), b):
					partis.append(d)
					r.objets.erase(d["source"])
					_oublier("presence", d)
			r.bagnes.erase(b)
			_dire("%s supprimé. Tes autres objets restent en place." % b["nom"])
	_refaire_camps()
	_geste["inverse"].append(func():
		r.bagnes.assign(avant)
		for q: Array in bouges:
			q[0]["pos"] = q[1]
			q[0]["rot"] = q[2]
		for d: Dictionary in partis:
			r.objets.append(d["source"])
			gen.presences.append(d)
		_refaire_camps())


## Ce que Max a posé dans un camp part avec lui.
func _suivre_camp(b: Dictionary, vers: Vector3, bouges: Array) -> void:
	var tour := rot - (b["rot"] as float)
	for l: Array in [gen.batiments, gen.tours, gen.caisses, gen.decors, gen.vehicules_poses, gen.presences]:
		for d: Dictionary in l:
			if not d.has("source") or Vector2(d["pos"].x - b["pos"].x, d["pos"].z - b["pos"].z).length() > (30.0 if d.get("type", "").begins_with("bagne/") else Bagnes.RAYON + 4.0) or absf(d["pos"].y - b["pos"].y) > 30.0:
				continue
			for q: Dictionary in [d] + d.get("caisses", []):
				if bouges.any(func(x): return is_same(x[0], q)):
					continue
				bouges.append([q, q["pos"], q["rot"]])
				var haut: float = q["pos"].y - gen.hauteur(q["pos"].x, q["pos"].z)
				var ou: Vector3 = vers + (q["pos"] - b["pos"]).rotated(Vector3.UP, tour)
				ou.y = gen.hauteur(ou.x, ou.z) + haut
				q["pos"] = ou
				q["rot"] += tour


func _refaire_camps() -> void:
	Bagnes.defaire(gen, monde.bagnes.journal)
	monde.bagnes.journal = Bagnes.appliquer(gen, true)
	monde.nature.retrier()
	monde.paysage.construire(monde)
	_boites.clear()
	_vise = -1
	monde.terrain.rafraichir(false, true)
	for b: Dictionary in gen.bagnes:
		monde.terrain.refaire_herbe(b["pos"], 24.0)
	monde.bagnes.construire()
	_maj_aller()
	if categorie == "Camps":
		_choisir.call_deferred("Camps", outil)


func _ajouter_lieu() -> void:
	var type: String = {"Camp de zombies": "camp", "Grotte et son monstre": "grotte", "Hameau en ruine": "ruine"}[outil]
	var rayon: float = {"camp": 34.0, "ruine": 30.0, "grotte": PlanGrotte.RAYON}[type]
	var p := _curseur
	if not _place_libre(p, rayon, ""):
		return
	p.y = maxf(p.y, 2.0)
	var n := r.lieux.filter(func(l): return l["type"] == type).size() + 1
	var l := {"type": type, "nom": "%s %d" % [{"camp": "Camp", "grotte": "Grotte", "ruine": "Hameau"}[type], n], "x": p.x, "y": p.y, "z": p.z}
	var bord := rayon + 52.0
	_zone = _zone.merge(Rect2(p.x - bord, p.z - bord, bord * 2, bord * 2))
	var z := Rect2(p.x - bord, p.z - bord, bord * 2, bord * 2)
	var appuis := _appuis(z)
	for iz in range(int((z.position.y + gen.demi) / 2) / B, int((z.end.y + gen.demi) / 2) / B + 1):
		for ix in range(int((z.position.x + gen.demi) / 2) / B, int((z.end.x + gen.demi) / 2) / B + 1):
			if ix >= 0 and iz >= 0 and ix <= gen.points / B and iz <= gen.points / B:
				_garder("relief", Vector2i(ix, iz))
	r.lieux.append(l)
	_geste["inverse"].append(func():
		r.lieux.erase(l)
		_dire("Lieu retiré. Enregistre puis rouvre la carte pour revoir les arbres d'origine."))
	gen.ajouter_lieu(l, r.lieux.size() - 1)
	for b in gen.batiments + gen.tours:
		if not b.has("caisses"):
			gen.equiper(b)
	_remettre(appuis.filter(func(a): return not a[0] is int or gen.nat_type[a[0]] != ""))
	monde.nature.retrier()
	monde.paysage.construire(monde)
	monde.terrain.rafraichir(true, false)
	_dire(l["nom"] + " ajouté.")


func _place_libre(p: Vector3, rayon: float, sauf: String) -> bool:
	if p.y < 0.5:
		_dire("Il faut un endroit au sec.")
		return false
	for l in gen.lieux:
		if l["id"] != sauf and Vector2(p.x - l["pos"].x, p.z - l["pos"].z).length() < rayon + l["rayon"] + 12.0:
			_dire("Trop près de : " + l["nom"])
			return false
	if maxf(absf(p.x), absf(p.z)) > gen.demi - rayon - 60.0:
		_dire("Trop près du bord du monde.")
		return false
	return true


func _rayon_deplace() -> float:
	var nom := outil.get_slice(" : ", 1)
	for l in gen.lieux:
		if l["nom"] == nom:
			return l["rayon"]
	return 30.0


## Ce que la carte retient des villes et arènes ajoutées. Le terrain doit se recalculer : on enregistre et on rouvre.
func _gerer_bourg() -> void:
	var avant: Array = gen.bourgs.duplicate(true)
	if outil == OTER_BOURG:
		var l: Array = gen.lieux.filter(func(x): return x.has("bourg") and Vector2(x["pos"].x - _curseur.x, x["pos"].z - _curseur.z).length() < x["rayon"])
		if l.is_empty():
			_dire("Vise une arène, ou la ville bâtie autour.")
			return
		for k in gen.bourgs.size():
			if gen.bourgs[k]["id"] == l[0]["id"]:
				if Bourgs.LISTE.any(func(f): return f["id"] == l[0]["id"]):
					gen.bourgs[k] = {"id": l[0]["id"], "absent": true}      # « Placer : ... » la remettra
				else:
					gen.bourgs.remove_at(k)
				break
	else:
		if not _place_libre(_curseur, Bourgs.PETITE["rayon"], ""):
			return
		var n := 1
		while gen.bourgs.any(func(x): return x["id"] == "arene_plus_%d" % n):
			n += 1
		gen.bourgs.append({"id": "arene_plus_%d" % n, "nom": "Arène %d" % n, "pos": Vector3(_curseur.x, maxf(_curseur.y, 1.5), _curseur.z), "rot": rot})
	_rouvrir(avant)


## Enregistre, puis recalcule la carte. « avant » : les places d'avant, si l'enregistrement échoue.
func _rouvrir(avant: Array) -> void:
	r.bourgs = gen.bourgs
	if enregistrer():
		Reseau.editer(Retouches.lire(r.nom))
	else:
		gen.bourgs = avant
		r.bourgs = avant


## Une ville ou un village change de place : les routes se retracent, il faut recalculer la carte.
func _deplacer() -> void:
	var nom := outil.trim_prefix("Déplacer : ").trim_prefix("Placer : ")
	for b: Dictionary in gen.bourgs:
		var f := Bourgs.fiche(b)
		if f["nom"] == nom:
			if _place_libre(_curseur, f["rayon"], f["id"]):
				var avant: Array = gen.bourgs.duplicate(true)
				b.erase("absent")
				b["pos"] = Vector3(_curseur.x, maxf(_curseur.y, 1.5), _curseur.z)
				b["rot"] = rot if f["genre"] == "arene" else 0.0
				_rouvrir(avant)
			return
	for l in gen.lieux:
		if l["nom"] == nom and not l["id"].contains("_plus_"):
			if not _place_libre(_curseur, l["rayon"], l["id"]):
				return
			r.deplaces[l["id"]] = Vector2(_curseur.x, _curseur.z)
			for b: Dictionary in gen.bourgs:         # son arène la suit
				if Bourgs.fiche(b).get("ville", "") == l["id"] and b.has("pos"):
					b["pos"] += Vector3(_curseur.x, maxf(gen.hauteur(_curseur.x, _curseur.z), 3.0), _curseur.z) - l["pos"]
			if enregistrer():
				Reseau.editer(Retouches.lire(r.nom))
			return


# ============================================================ Enregistrement

## Rassemble dans r tout ce qui diffère de la carte générée.
func rassembler() -> void:
	# Hauteurs de référence : la carte d'origine, avec les lieux ajoutés nivelés dans le même ordre qu'au chargement
	var miennes := gen.hauteurs
	gen.hauteurs = gen.base.duplicate()
	for l: Dictionary in r.lieux:
		var rayon: float = {"camp": 34.0, "ruine": 30.0, "grotte": PlanGrotte.RAYON}[l["type"]]
		gen._niveler(Vector3(l["x"], l["y"], l["z"]), rayon * 1.05, rayon + 50.0)
	var reference := {}
	for c: Vector2i in _touches:
		reference[c] = _lire("relief", c)
	gen.hauteurs = miennes
	r.relief = {}
	for c: Vector2i in _touches:
		var t: PackedFloat32Array = _lire("relief", c)
		var change := false
		for i in t.size():
			t[i] = snappedf(t[i] - reference[c][i], 0.01)
			change = change or t[i] != 0.0
		if change:
			r.relief[c] = t
	r.sol = {}
	for c: Vector2i in _touches_sol:
		r.sol[c] = _lire("sol", c)
	r.routes = {}
	if monde.grand:                  # la terre battue des camps n'est pas une route dessinée
		Bagnes.battre(gen, monde.bagnes.journal, false)
	for c: Vector2i in _touches_route:
		r.routes[c] = _lire("route", c)
	if monde.grand:
		Bagnes.battre(gen, monde.bagnes.journal, true)
	for s in gen.sous_sols:
		if s.modifie:
			r.sous_sols[s.id] = {"sol": s.sol.duplicate(), "vide": s.vide.duplicate()}
	r.sols = {}
	for q: Array in [["surface", gen.peint]] + gen.sous_sols.map(func(x): return [x.id, x.peint]):
		var t: Dictionary = q[1].exporter()
		if not t.is_empty():
			r.sols[q[0]] = t
	for l: Array in [gen.batiments, gen.tours, gen.caisses, gen.decors, gen.vehicules_poses, gen.presences, gen.entrees]:
		for d: Dictionary in l:
			if d.has("source"):
				d["source"]["pos"] = d["pos"]


func enregistrer() -> bool:
	var nom := _titre.text.strip_edges().validate_filename()
	if nom == "":
		_dire("Donne d'abord un nom à ta carte.")
		return false
	if nom != r.nom and nom in Retouches.cartes():
		_dire("Une autre carte porte déjà ce nom.")
		return false
	r.nom = nom
	rassembler()
	if not r.ecrire():
		_dire("Impossible d'enregistrer la carte.")
		return false
	modifiee = false
	_maj_etat()
	_dire("Carte « %s » enregistrée." % nom)
	return true


func tester() -> void:
	if not enregistrer():
		return
	# Le monde d'essai repart de zéro à chaque fois
	var nom := "Essai de " + r.nom
	DirAccess.remove_absolute(Monde.chemin(nom))
	Reseau.carte = Retouches.lire(r.nom)
	Reseau.essai = dessous.id if dessous else "surface"
	Reseau.jouer_solo(nom, r.graine)


## La carte devient celle du jeu : elle se range dans le dossier du jeu et sert d'office aux nouveaux mondes.
func donner() -> void:
	if not enregistrer():
		return
	if r.offrir():
		_dire("C'est fait : « %s » est maintenant la carte du jeu. Tes nouveaux mondes l'utilisent." % r.nom)
	else:
		_dire("Impossible d'écrire dans le dossier du jeu.")


func peut_quitter() -> bool:
	if modifiee and not _quitter_sur:
		_quitter_sur = true
		_pause.visible = true
		_dire("Ta carte n'est pas enregistrée. Ferme encore une fois pour quitter sans enregistrer.")
		return false
	return true


# ============================================================ Panneaux

const OUTILS := {
	"Gomme": ["Gomme"],
	"Relief": ["Monter", "Creuser", "Aplanir", "Lisser"], "Sol": [], "Routes": ["Tracer une route", "Effacer la route"],
	"Nature": [], "Maisons": [], "Objets": [], "Labos entiers": [], "Casino": [], "Labo": [], "Horreur": [], "Lumières": [], "Loot": [], "Accès": [], "Véhicules": [], "Zombies": [], "Blobs": [], "Humains": [], "Animaux": [], "Camps": [], "Lieux": [],
	"Intérieur": [], "Nourriture": [], "Rue": [], "Immeubles": [], "Industrie": [], "Transports": [], "Ruines": [], "Paysage": [], "Militaire": []}
const AIDES := {
	"Labos entiers": "Clic gauche : poser le labo vide      Molette ou R : tourner      Ensuite, chaque pièce se gomme et se remplace",
	"Camps": "Clic gauche : agir sur le camp visé, ou poser un garde aux couleurs de son propriétaire      Molette ou R : tourner      Gomme (X) : enlever une pièce du camp",
	"Gomme": "Clic gauche : enlever ce qui est en rouge      Maintenu : enlever tout ce que tu as posé et que tu survoles      X : quitter la gomme",
	"Relief": "Clic gauche maintenu : sculpter      Molette : taille du pinceau", "Sol": "Clic gauche maintenu : peindre le sol      Molette : taille du pinceau      Région : change aussi l'herbe et le climat", "Routes": "Clic gauche maintenu : tracer      Molette : largeur",
	"Nature": "Clic gauche maintenu : planter ou arracher      Molette : taille du pinceau", "Maisons": "Clic gauche : poser (le terrain s'aplanit dessous)      Molette ou R : tourner", "Objets": "Clic gauche, maintenu pour continuer : poser      Molette ou R : tourner", "Loot": "Clic gauche, maintenu pour continuer : poser      Molette ou R : tourner      Entre dans une maison pour poser sur son plancher",
	"Véhicules": "Clic gauche : garer le véhicule, à conduire en jeu      Molette ou R : tourner", "Zombies": "Clic gauche, maintenu pour continuer : poser      Tués, ils reviennent après 2 jours de jeu", "Humains": "Clic gauche, maintenu pour continuer : poser      Les pillards attaquent, les rescapés demandent de l'aide",
	"Casino": "Clic gauche : poser      Molette ou R : tourner      Chaque table et chaque machine se joue vraiment, où que tu la mettes",
	"Labo": "Clic gauche, maintenu pour continuer : poser      Molette ou R : tourner      Murs, sols et plafonds s'emboîtent", "Horreur": "Clic gauche, maintenu pour continuer : poser      Molette ou R : tourner      Le sang épouse le sol ou le mur qu'il touche",
	"Lumières": "Clic gauche, maintenu pour continuer : poser      Molette ou R : tourner      Règle la hauteur à gauche", "Accès": "Clic gauche : poser      Molette ou R : tourner      Chaque porte s'ouvre avec la carte de sa couleur",
	"Immeubles": "Clic gauche : poser (le terrain s'aplanit dessous)      Molette ou R : tourner      On n'entre pas dans ces bâtiments, sauf ceux de l'onglet Maisons",
	"Ruines": "Clic gauche, maintenu pour continuer : poser      Molette ou R : tourner      Murs et sols de 4 m s'emboîtent",
	"Blobs": "Clic gauche, maintenu pour continuer : poser      Blobs ennemis : seul le feu leur fait vraiment mal", "Animaux": "Clic gauche, maintenu pour continuer : poser      Ils vivent autour de cet endroit", "Lieux": "Clic gauche : placer le lieu"}


func _creer_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	var racine := Control.new()
	racine.theme = Style.theme()
	racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(racine)
	# Outils, à gauche
	var p := PanelContainer.new()
	racine.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	p.custom_minimum_size.x = 400
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var haut := HBoxContainer.new()
	v.add_child(haut)
	var enseigne := Style.label("Éditeur de carte", 24, Style.TEXTE, true)
	enseigne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(enseigne)
	var gomme := Style.bouton("Gomme (X)", func(): _choisir("Gomme", ""), 15)
	gomme.toggle_mode = true
	haut.add_child(gomme)
	_cherche = LineEdit.new()
	_cherche.placeholder_text = "Chercher : lit, tonneau, train..."
	_cherche.clear_button_enabled = true
	_cherche.text_changed.connect(func(_t): _chercher())
	_cherche.text_submitted.connect(func(_t): _cherche.release_focus())
	v.add_child(_cherche)
	var gf := _grille(v)
	for f: String in FAMILLES:
		var bf := _petit_bouton(f, func(): _ouvrir_famille(f), 15)
		gf.add_child(bf)
		_familles[f] = bf
	v.add_child(HSeparator.new())
	_grille_onglets = _grille(v)
	for f: String in FAMILLES:
		for c: String in FAMILLES[f]:
			var b := _petit_bouton(c, func(): _montrer_vue(c) if f == "Favoris" else _choisir(c, ""), 14)
			_grille_onglets.add_child(b)
			_onglets[c] = b
	_onglets["Gomme"] = gomme
	_rayons = HFlowContainer.new()
	_rayons.add_theme_constant_override("h_separation", 3)
	_rayons.add_theme_constant_override("v_separation", 3)
	v.add_child(_rayons)
	_nom_outil = Style.label("", 16, Style.ACCENT)
	_nom_outil.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(_nom_outil)
	_curseurs = VBoxContainer.new()
	_curseurs.add_theme_constant_override("separation", 1)
	v.add_child(_curseurs)
	_defile = ScrollContainer.new()
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_defile)
	_liste = GridContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("h_separation", 4)
	_liste.add_theme_constant_override("v_separation", 4)
	_defile.add_child(_liste)
	var prefs := ConfigFile.new()
	if prefs.load(PREFS) == OK:
		favoris = prefs.get_value("editeur", "favoris", [])
		recents = prefs.get_value("editeur", "recents", [])
	# Carte, à droite
	var d := PanelContainer.new()
	racine.add_child(d)
	var vd := VBoxContainer.new()
	vd.custom_minimum_size.x = 270
	vd.add_theme_constant_override("separation", 8)
	d.add_child(vd)
	vd.add_child(Style.label("Nom de la carte", 15, Style.DOUX))
	_titre = LineEdit.new()
	_titre.text = r.nom
	_titre.max_length = 30
	_titre.text_submitted.connect(func(_t): _titre.release_focus())
	vd.add_child(_titre)
	_etat = Style.label("", 15, Style.DOUX)
	vd.add_child(_etat)
	vd.add_child(Style.bouton("Enregistrer (Ctrl + S)", enregistrer, 17))
	vd.add_child(Style.bouton("Annuler (Ctrl + Z)", annuler, 17))
	vd.add_child(Style.bouton("Jouer pour essayer", tester, 17))
	vd.add_child(Style.bouton("En faire la carte du jeu", donner, 17))
	_ouvrir_sur = Style.label("Tu es à la surface", 17, Style.ACCENT)
	vd.add_child(_ouvrir_sur)
	var ouvrir_menu := OptionButton.new()
	ouvrir_menu.focus_mode = Control.FOCUS_NONE
	for t: String in ["Ouvrir une carte...", "Surface"] + SousSol.PLANS.values().map(func(x): return x["nom"]):
		ouvrir_menu.add_item(t)
	ouvrir_menu.item_selected.connect(func(i: int):
		ouvrir_menu.selected = 0
		if i > 0:
			ouvrir("" if i == 1 else SousSol.PLANS.keys()[i - 2]))
	vd.add_child(ouvrir_menu)
	_lumiere = Style.bouton("Lumière de travail : oui", func():
		monde.sous_sols.lumiere = not monde.sous_sols.lumiere
		_lumiere.text = "Lumière de travail : " + ("oui" if monde.sous_sols.lumiere else "non, comme en jeu"), 16)
	_lumiere.visible = false
	vd.add_child(_lumiere)
	var textes := ["Toits des labos : visibles", "Toits des labos : cachés", "Toits et étages : cachés"]
	var toits := Style.bouton(textes[_toits], func(): pass, 16)
	toits.pressed.connect(func():
		_toits = (_toits + 1) % 3
		toits.text = textes[_toits]
		_maj_toits())
	vd.add_child(toits)
	var aller := OptionButton.new()
	_aller = aller
	aller.focus_mode = Control.FOCUS_NONE
	aller.item_selected.connect(func(i: int):
		if i > 0:
			var l: Dictionary = gen.lieux[i - 1]
			cam.position = l["pos"] + Vector3(0, l["rayon"] * 0.8 + 14.0, l["rayon"] * 1.5 + 14.0)
			cam.rotation = Vector3(-0.5, 0, 0)
			aller.selected = 0)
	_maj_aller()
	vd.add_child(aller)
	vd.add_child(Style.label("Heure de la journée", 15, Style.DOUX))
	var h := HSlider.new()
	h.min_value = 0.0
	h.max_value = 23.9
	h.step = 0.1
	h.value = heure
	h.focus_mode = Control.FOCUS_NONE
	h.value_changed.connect(func(x: float): heure = x)
	vd.add_child(h)
	d.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	d.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	# Aide, en bas
	_aide = Style.ombre(Style.label("", 17))
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	racine.add_child(_aide)
	_aide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 18)
	_aide.offset_left = 440
	_aide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Échap
	_pause = PanelContainer.new()
	_pause.visible = false
	racine.add_child(_pause)
	var vp := VBoxContainer.new()
	vp.custom_minimum_size.x = 380
	vp.add_theme_constant_override("separation", 10)
	_pause.add_child(vp)
	vp.add_child(Style.label("Éditeur de carte", 28, Style.TEXTE, true))
	vp.add_child(Style.bouton("Continuer", func(): _pause.visible = false, 20))
	vp.add_child(Style.bouton("Enregistrer et quitter", func():
		if enregistrer():
			Reseau.retour_menu(), 20))
	vp.add_child(Style.bouton("Quitter sans enregistrer", func(): Reseau.retour_menu(), 20))
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	_maj_etat()


func _maj_aller() -> void:
	_aller.clear()
	_aller.add_item("Aller à...")
	for l in gen.lieux:
		_aller.add_item(l["nom"])


func _choisir(c: String, o: String) -> void:
	if c == "Gomme" and categorie != "Gomme":
		_avant_gomme = [categorie, outil]
	categorie = c
	taille = maxf(taille, _mini())
	_vue = ""
	if _cherche.text != "":
		_cherche.text = ""
	var l := outils_de(c)
	outil = o if o in l else l[0 if c in ["Gomme", "Relief", "Sol", "Routes", "Lieux", "Camps"] or c in Catalogue.ONGLETS else 1]
	if c in Catalogue.ONGLETS:
		_filtre = Catalogue.filtre(Catalogue.onglet(c)[outil]) if o in l else Catalogue.filtres(c)[0]
	_garnir()
	_proposer()
	_maj_curseurs()
	_maj_fantome()


## Tout ce qu'un onglet propose, quel que soit le rayon ouvert.
func outils_de(c: String) -> Array:
	match c:
		"Relief": return RELIEF_DESSOUS if dessous else OUTILS[c]
		"Labo": return ["Retirer"] + Labo.MATOS.keys()
		"Casino": return ["Retirer", OTER_CASINO, CASINO_GARNI] + MobilierCasino.MEUBLES.keys()
		"Labos entiers": return ["Retirer", OTER_LABO] + Labos.PLANS.keys()
		"Horreur": return ["Retirer"] + Labo.HORREUR.keys()
		"Lumières": return ["Retirer"] + Labo.LUMIERES.keys()
		"Accès": return ["Retirer"] + ([] if dessous else SousSol.PLANS.values().map(func(x): return "Porte : " + x["nom"])) + DB.CARTES_ACCES.keys().map(func(x): return DB.OBJETS[x]["nom"])
		"Sol": return Peinture.SOLS.keys() + ["Effacer le sol peint"] + ([] if dessous else SOLS.keys())
		"Nature": return ["Tout arracher"] + ARBRES.keys()
		"Maisons": return ["Retirer"] + Batiment.PLANS.values().map(func(x): return x["nom"]) + ["Tour en ruine"]
		"Objets": return ["Retirer"] + DECORS.keys()
		"Loot": return ["Retirer"] + _caisses().values() + FOUILLES.keys()
		"Véhicules": return ["Retirer"] + DB.VEHICULES.values().map(func(x): return x["nom"])
		"Zombies", "Blobs", "Humains", "Animaux": return ["Retirer"] + Presences.catalogue(c).keys()
		"Camps": return Presences.catalogue(c).keys() + CAMP_OUTILS + r.bagnes.map(func(x): return "Déplacer : " + x["nom"])
		"Lieux": return ["Camp de zombies", "Grotte et son monstre", "Hameau en ruine", NEUVE, OTER_BOURG] + gen.lieux.filter(func(x): return x["type"] in ["ville", "village", "metropole", "arene"]).map(func(x): return "Déplacer : " + x["nom"]) + gen.bourgs.filter(func(x): return x.get("absent", false)).map(func(x): return "Placer : " + Bourgs.fiche(x)["nom"])
	return Catalogue.onglet(c).keys() if c in Catalogue.ONGLETS else OUTILS[c]


func _grille(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	parent.add_child(g)
	return g


func _petit_bouton(texte: String, action: Callable, taille_texte: int) -> Button:
	var b := Style.bouton(texte, action, taille_texte)
	b.toggle_mode = true
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _ouvrir_famille(f: String) -> void:
	if f == "Favoris":
		_montrer_vue("Favoris")
	else:
		_choisir(categorie if categorie in FAMILLES[f] else FAMILLES[f][0], outil if categorie in FAMILLES[f] else "")


func _montrer_vue(v: String) -> void:
	_vue = v
	_garnir()


func _chercher() -> void:
	_vue = "Recherche" if _cherche.text.strip_edges().length() >= 2 else ""
	_garnir()


static func _simple(t: String) -> String:
	t = t.to_lower()
	for q: Array in [["éèêë", "e"], ["àâä", "a"], ["îï", "i"], ["ôö", "o"], ["ûùü", "u"], ["ç", "c"]]:
		for x: String in q[0]:
			t = t.replace(x, q[1])
	return t.replace("œ", "oe")


## Ce qui correspond à la recherche dans tous les onglets : [onglet, nom]. Le début du nom passe devant, puis le rayon.
func _trouver() -> Array:
	var mots := []                   # pour chaque mot tapé, ce qui convient
	for t in _simple(_cherche.text.strip_edges()).split(" ", false):
		var m := t.trim_suffix("s") if t.length() > 3 else t
		var l := [m]
		for ligne: String in SYNONYMES:
			if m.length() > 1 and m in ligne.split(" "):
				l.append_array(ligne.split(" "))
		mots.append(l)
	var devant := []
	var ensuite := []
	var enfin := []                  # seul le rayon convient, pas le nom
	for f: String in FAMILLES:
		for c: String in FAMILLES[f]:
			if not c in A_POSER and c != "Nature" or dessous and c in SURFACE:
				continue
			for n: String in outils_de(c):
				if n in ["Retirer", "Tout arracher", OTER_LABO, OTER_BOURG] or n in CAMP_OUTILS or n.begins_with("Déplacer"):
					continue
				var nom := _simple(n)
				var ou := nom + " " + _simple(c)
				if c in Catalogue.ONGLETS:
					ou += " " + _simple(Catalogue.filtre(Catalogue.onglet(c)[n]))
				var va := func(texte: String) -> bool:
					return mots.all(func(l): return l.any(func(m): return m in texte if m.length() > 3 else (" " + texte).contains(" " + m)))
				if va.call(ou):
					(devant if nom.begins_with(mots[0][0]) else ensuite if va.call(nom) else enfin).append([c, n])
	return (devant + ensuite + enfin).slice(0, 150)


## Remplit la liste : outils de l'onglet, favoris, récents ou recherche.
func _garnir() -> void:
	for f: String in FAMILLES:
		if _vue in ["Favoris", "Récents"]:
			_famille = "Favoris"
		elif categorie in FAMILLES[f]:
			_famille = f
	for f: String in _familles:
		_familles[f].set_pressed_no_signal(f == _famille)
	for c: String in _onglets:
		_onglets[c].set_pressed_no_signal(c == (_vue if _vue in ["Favoris", "Récents"] else categorie))
		if c != "Gomme":
			_onglets[c].visible = _vue != "Recherche" and c in FAMILLES[_famille] and not (dessous and c in SURFACE)
	var paires := []
	match _vue:
		"Favoris": paires = favoris.filter(_existe)
		"Récents": paires = recents.filter(_existe)
		"Recherche": paires = _trouver()
		_:
			for n: String in outils_de(categorie):
				if not categorie in Catalogue.ONGLETS or _dans_rayon(Catalogue.onglet(categorie)[n]):
					paires.append([categorie, n])
	Style.vider(_rayons)
	if _vue == "" and categorie in Catalogue.ONGLETS:
		for f: String in ["Tout"] + Catalogue.filtres(categorie) + ["À fouiller"]:
			if f == "À fouiller" and not Catalogue.onglet(categorie).values().any(Catalogue.fouillable):
				continue
			var b := Style.bouton(f, func():
				_filtre = "" if f == "Tout" else f
				_garnir(), 13)
			b.toggle_mode = true
			b.set_pressed_no_signal(f == ("Tout" if _filtre == "" else _filtre))
			_rayons.add_child(b)
	Style.vider(_liste)
	_defile.scroll_vertical = 0
	if paires.is_empty() and _vue != "":
		_liste.columns = 1
		_liste.add_child(Style.label({"Favoris": "Clic droit sur une image : l'ajouter ici.", "Récents": "Ce que tu poses apparaîtra ici."}.get(_vue, "Rien ne correspond."), 15, Style.DOUX))
		return
	var tuiles := paires.any(func(x): return _image(x[0], x[1]) != null)
	_liste.columns = 3 if tuiles else 1
	for x: Array in paires:
		_liste.add_child(_tuile(x[0], x[1], tuiles))
	_nom_outil.text = outil


func _dans_rayon(m: String) -> bool:
	if _filtre == "À fouiller":
		return Catalogue.fouillable(m)
	return _filtre == "" or Catalogue.filtre(m) == _filtre


func _existe(x: Array) -> bool:
	return (OUTILS.has(x[0]) and x[1] in outils_de(x[0])) and not (dessous and x[0] in SURFACE)


func _tuile(c: String, n: String, tuiles: bool) -> Button:
	var b := Style.bouton(n, func(): _prendre(c, n), 13 if tuiles else 17)
	b.toggle_mode = true
	b.set_pressed_no_signal(c == categorie and n == outil)
	b.set_meta("outil", [c, n])
	if not tuiles:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return b
	b.custom_minimum_size = TUILE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.tooltip_text = n + "\nClic droit : favori"
	b.add_theme_stylebox_override("normal", Style.boite(Color(0.13, 0.10, 0.07, 0.85), 4, 4))
	b.add_theme_stylebox_override("hover", Style.boite(Color(0.22, 0.17, 0.11, 0.95), 4, 4))
	b.add_theme_stylebox_override("pressed", Style.boite(Color(0.30, 0.21, 0.10, 0.95), 4, 4, Style.ACCENT))
	b.add_theme_stylebox_override("hover_pressed", Style.boite(Color(0.34, 0.24, 0.12, 0.95), 4, 4, Style.ACCENT))
	b.icon = _image(c, n)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 76)
	b.add_theme_constant_override("v_separation", 0)
	var etoile := Style.ombre(Style.label("★", 17, Style.ACCENT))
	etoile.position = Vector2(6, 2)
	etoile.visible = [c, n] in favoris
	b.add_child(etoile)
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			if [c, n] in favoris:
				favoris.erase([c, n])
			else:
				favoris.append([c, n])
			etoile.visible = [c, n] in favoris
			_garder_prefs())
	return b


## Prend un outil sans changer ce que montre la liste.
func _prendre(c: String, n: String) -> void:
	categorie = c
	outil = n
	for b in _liste.get_children():
		if b is Button:
			b.set_pressed_no_signal(b.get_meta("outil") == [c, n])
	_nom_outil.text = n
	_proposer()
	if c == "Camps" and n.begins_with("Déplacer"):
		for x: Dictionary in r.bagnes:
			if n == "Déplacer : " + x["nom"]:
				rot = x["rot"]
	_maj_curseurs()
	_maj_fantome()


func _retenir() -> void:
	var x := [categorie, outil]
	if recents.is_empty() or recents[0] != x:
		recents.erase(x)
		recents.push_front(x)
		recents.resize(mini(recents.size(), 45))
		_garder_prefs()


func _garder_prefs() -> void:
	var prefs := ConfigFile.new()
	prefs.set_value("editeur", "favoris", favoris)
	prefs.set_value("editeur", "recents", recents)
	prefs.save(PREFS)


## Image d'un outil, faite d'avance par tools/vignettes.gd, ou null.
func _image(c: String, n: String) -> Texture2D:
	return Vignettes.image(cle_image(c, n))


## Nom de l'image d'un outil : la chose posée, quel que soit son nom affiché.
func cle_image(c: String, n: String) -> String:
	if n in ["Retirer", "Tout arracher"] or not (c in A_POSER or c == "Nature") or n in CAMP_OUTILS or n.begins_with("Déplacer"):
		return ""
	if c in Catalogue.ONGLETS:
		return Catalogue.onglet(c)[n]
	if n in [OTER_LABO, OTER_CASINO]:
		return ""
	if c in ["Nature", "Maisons", "Labos entiers"]:
		return c + "/" + n
	var avant := [categorie, outil]
	categorie = c
	outil = n
	var o := _choix()
	categorie = avant[0]
	outil = avant[1]
	return o["modele"] if not o.has("genre") else o["genre"] + "/" + o["modele"]


## Un néon va au plafond, une éclaboussure à hauteur d'homme : l'éditeur propose, on règle ensuite.
func _proposer() -> void:
	if categorie in REGLABLES and outil != "Retirer":
		eleve = Labo.EN_HAUTEUR.get(_choix()["modele"], MobilierCasino.HAUTS.get(_choix()["modele"], 0.0))
		_maj_curseurs()


func _maj_curseurs() -> void:
	Style.vider(_curseurs)
	if categorie in ["Relief", "Sol", "Routes", "Nature"]:
		for q: Array in [["Taille : %d m" % roundi(taille), _mini(), 80.0, taille, func(x: float): taille = x], ["Force : %d %%" % roundi(force * 100), 0.05, 1.0, force, func(x: float): force = x]]:
			var t := Style.label(q[0], 15, Style.DOUX)
			_curseurs.add_child(t)
			var h := HSlider.new()
			h.min_value = q[1]
			h.max_value = q[2]
			h.step = 0.01
			h.value = q[3]
			h.focus_mode = Control.FOCUS_NONE
			h.value_changed.connect(func(x: float):
				q[4].call(x)
				t.text = "Taille : %d m" % roundi(taille) if q[2] > 2.0 else "Force : %d %%" % roundi(force * 100))
			_curseurs.add_child(h)
		if categorie == "Sol" and not SOLS.has(outil):       # un sol peint est franc : pas de force
			for k in 2:
				_curseurs.get_child(2 + k).visible = false
	elif categorie == "Maisons":
		var b := Style.bouton("État : " + ("abandonnée" if abandon else "habitée et meublée"), func():
			abandon = not abandon
			_maj_curseurs(), 16)
		_curseurs.add_child(b)
		_curseurs.add_child(Style.bouton("Caisses de loot dedans : " + ("oui" if garni else "non"), func():
			garni = not garni
			_maj_curseurs(), 16))
	elif categorie == "Véhicules":
		var b := Style.bouton(ETATS_VEHICULE[etat_vehicule], func():
			var l := ETATS_VEHICULE.keys()
			etat_vehicule = l[(l.find(etat_vehicule) + 1) % l.size()]
			_maj_curseurs(), 16)
		b.text = "État : " + b.text
		_curseurs.add_child(b)
	elif categorie in REGLABLES:
		for q: Array in [["Hauteur : %.1f m", 0.0, 30.0, eleve, func(x: float): eleve = x], ["Taille : x %.1f", 0.3, 5.0, grandeur, func(x: float): grandeur = x]]:
			var t := Style.label(q[0] % q[3], 15, Style.DOUX)
			_curseurs.add_child(t)
			var h := HSlider.new()
			h.min_value = q[1]
			h.max_value = q[2]
			h.step = 0.1
			h.value = q[3]
			h.focus_mode = Control.FOCUS_NONE
			h.value_changed.connect(func(x: float):
				q[4].call(x)
				t.text = q[0] % x
				_maj_fantome())
			_curseurs.add_child(h)
		if categorie == "Labo" or _est_dalle(_modele()) or _est_pan(_modele()):
			_curseurs.add_child(Style.bouton("Emboîter murs et sols : " + ("oui" if _aimant else "non"), func():
				_aimant = not _aimant
				_maj_curseurs(), 16))
	elif categorie == "Labos entiers":
		_curseurs.add_child(Style.bouton("S'aligner sur le labo voisin : " + ("oui" if _aimant else "non"), func():
			_aimant = not _aimant
			_maj_curseurs(), 16))
	elif _outil_camp():
		if not outil in ["Nouveau camp", "Changer le propriétaire"]:
			pass
		else:
			_curseurs.add_child(Style.bouton("À qui : " + _proprio_nom(), func():
				var l := Factions.FACTIONS.keys() + ["pillards"]
				proprio = l[(l.find(proprio) + 1) % l.size()]
				_maj_curseurs(), 16))
	elif categorie in CREATURES:
		var t := Style.label("Nombre par clic : %d" % nombre, 15, Style.DOUX)
		_curseurs.add_child(t)
		var h := HSlider.new()
		h.min_value = 1
		h.max_value = 12
		h.step = 1
		h.value = nombre
		h.focus_mode = Control.FOCUS_NONE
		h.value_changed.connect(func(x: float):
			nombre = int(x)
			t.text = "Nombre par clic : %d" % nombre
			_maj_fantome())
		_curseurs.add_child(h)
	_aide.text = AIDES.get(categorie, AIDES["Objets"]) + "\nClic droit maintenu : regarder      " + Commandes.texte("{avant} {gauche} {arriere} {droite} : voler      {sauter} / {accroupi} : monter, descendre      {courir} : plus vite")


func _type_maison() -> String:
	if outil == "Tour en ruine":
		return "tour"
	for t: String in Batiment.PLANS:
		if Batiment.PLANS[t]["nom"] == outil:
			return t
	return "maison"


## Silhouette de ce qu'on s'apprête à poser.
func _maj_fantome() -> void:
	_fantome.mesh = null
	_fantome.material_override = null
	_fantome.scale = Vector3.ONE
	for n in _apercu.get_children():
		n.queue_free()
	var voile := StandardMaterial3D.new()
	voile.albedo_color = Color(1.0, 0.75, 0.3, 0.45)
	voile.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if outil == "Retirer" or categorie == "Gomme":
		return
	if categorie == "Maisons":
		var t := _type_maison()
		var b := BoxMesh.new()
		b.size = Vector3(Tour.L, 24, Tour.P) if t == "tour" else Vector3(Batiment.PLANS[t]["l"][0], Batiment.PLANS[t]["etages"][0] * 3.0 + 2.0, Batiment.PLANS[t]["p"][0])
		# La façade regarde l'avant : une marque indique la porte
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
		var f := BoxMesh.new()
		f.size = Vector3(1.4, 2.3, 1.2)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(f, 0, Transform3D(Basis(), Vector3(0, 0, b.size.z / 2 + 0.6)))
		st.commit(m)
		_fantome.mesh = m
	elif _outil_camp():
		if outil == "Nouveau camp" or outil.begins_with("Déplacer"):      # montre de quel côté sera la porte
			var b := BoxMesh.new()
			b.size = Vector3(8.0, 3.0, 0.6)
			var m := SurfaceTool.new()
			m.begin(Mesh.PRIMITIVE_TRIANGLES)
			m.append_from(b, 0, Transform3D(Basis(), Vector3(0, 1.5, Bagnes.RAYON)))
			_fantome.mesh = m.commit()
	elif categorie == "Véhicules" or categorie in CREATURES:
		var o := _choix()
		var n := Node3D.new()
		_apercu.add_child(n)
		monde.paysage.figurer(n, o["genre"], {"type": o["modele"], "etat": o.get("etat", ""), "nombre": nombre, "pos": cam.position})
	elif categorie == "Labos entiers":
		if Labos.PLANS.has(outil):
			_fantome.mesh = Labos.silhouette(outil)
			_fantome.material_override = voile
			return
	elif categorie in A_POSER:
		var o := _choix()
		var n: String = "ressources/containers-crate-medium-wood" if o.get("genre", "") == "caisse" else o["modele"]
		if o.get("genre", "") == "entree":
			n = "#entree_" + n
		elif DB.CARTES_ACCES.has(o["modele"]):
			n = "acces/" + o["modele"]
		_fantome.scale = Vector3.ONE * (grandeur if categorie in REGLABLES else 1.0)
		if n.begins_with("#l_sang") or n.begins_with("#l_mort"):
			Labo.poser(monde.paysage, _apercu, n, grandeur)
		elif n.begins_with("#"):
			_fantome.mesh = Pieces.obtenir(n)["maille"]
		else:
			_fantome.mesh = Modeles.maille(n)
	_fantome.material_overlay = voile


func _maj_etat() -> void:
	_etat.text = "Modifications non enregistrées" if modifiee else "Enregistrée"
	_etat.add_theme_color_override("font_color", Style.ACCENT if modifiee else Style.DOUX)


func _dire(t: String) -> void:
	monde.interface.message(t)
