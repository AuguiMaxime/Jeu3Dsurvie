class_name Ville
extends Node3D
## La grande ville : ses bâtiments à l'écran, les trajets de ses habitants, et le lien avec sa Societe.
## L'hôte fait vivre la population ; chez les invités, seuls l'état des maisons et les portes sont reçus.

const VUE := 150.0           # au-delà, les habitants ne sont plus simulés un par un
const PRESENCE := 300.0      # au-delà, ils n'existent plus que dans la Societe
const APPROCHE := 620.0      # distance où l'on commence à dresser les bâtiments
const TRAJETS := 2           # trajets calculés au plus par image
const PANNEAU_MAX := 40     # lettres sur le panneau d'une maison achetée
const PANNEAU := "Propriété privée"
const DEDANS := 50.0         # distance où l'on cesse de dessiner l'intérieur des maisons
const LOIN := 170.0          # au-delà, un bâtiment n'est plus qu'un volume aux couleurs unies
const SOL_PORTE := 0.04

var monde: Monde
var plan: PlanVille
var societe: Societe         # seulement chez l'hôte
var etals: Array[Transform3D] = []    # places des marchands sous la halle
var etats: Array = []        # état affiché de chaque terrain : [etat, avance]
var maitres := {}           # maison achetée par un joueur -> [identité, nom, texte de son panneau]
var portes: Array = []       # par terrain : {battants, ouverte, t, x} ou null
var verrous := {}            # maisons fermées à clé en ce moment (voir Blobage)
var coffres := {}            # numéro de réserve -> position de sa caisse
var registre := Vector3.INF
var coffre_mairie := Vector3.INF     # il donne accès à toutes les réserves, pour le maître de la ville
var bureaux: Array[Vector3] = []     # à la mairie, là où l'on s'assoit pour diriger la ville
var vus := {}                # champ -> ce qu'on en voit (voir Societe.vue_champ)
var _plants := {}            # champ -> ses plantes à l'écran
var _couches := {}           # blob -> [terrain, lit]
var enclos := Vector3.INF     # blobs à vendre, sur la place
var ennemis := {}            # joueur -> heure absolue où la ville lui pardonne
var _torts := {}             # joueur -> dégâts faits aux habitants
var _batis: Array[Node3D] = []
var _plans: Array[Batiment] = []
var _lampes: Array = []      # [lumière, terrain]
var _grille := AStarGrid2D.new()
var _chemins := {}           # terrain -> AStar3D
var _places := {}            # "terrain:place" -> habitant
var _corps := {}             # habitant -> Citoyen
var _eveillee := false
var _presente := false       # ses habitants existent autour des joueurs
var _file: Array = []        # habitants à faire apparaître, quelques-uns par image
var dressee := 0             # 0 = pas encore construite, 1 = en cours, 2 = debout
var _pres := false           # un joueur est dans le coin
var _morts: Array = []       # noms gravés au cimetière
var _budget := 0
var _tour := 0
var _chez := -1              # bâtiment où se trouve la caméra
var _t := 0.0
var _t_porte := 0.0
var _tombes: Array[Node3D] = []
var _compte := 0             # objets en réserve avant le mouvement en cours
var _valeur := 0             # et leur valeur
var mairie := Gouvernement.new()     # propriétaire, réglages, défenses
var chantiers := Chantiers.new()     # ce que le propriétaire bâtit lui-même
var prison := Prison.new()           # cellule, affaires saisies, boîtes aux lettres
var _mur: Node3D              # palissade
var _objets := {}             # numéro de décor -> ses noeuds
var _tex_sol: ImageTexture


func _ready() -> void:
	mairie.name = "Mairie"
	mairie.ville = self
	add_child(mairie)
	chantiers.name = "Chantiers"
	chantiers.ville = self
	add_child(chantiers)
	prison.name = "Prison"
	prison.ville = self
	add_child(prison)


# ============================================================ Construction (chez tout le monde)

func construire(progres: Callable) -> void:
	for t in plan.terrains:
		_plans.append(Batiment.creer(t))
		_batis.append(null)
		portes.append(null)
		etats.append(["habitee", 1.0])
	for e in plan.etals:
		etals.append(Transform3D(Basis(Vector3.UP, e["rot"]), plan.monde(e["pos"], 0.04)))
	enclos = plan.monde(plan.enclos) if plan.modele != "fondee" else Vector3.INF
	_reperer_reserves()
	if multiplayer.is_server():
		societe = Societe.new()
		societe.nom = plan.nom
		societe.faction = plan.faction
		societe.preparer(plan)
		var ici := monde.gen.milieux(plan.centre.x, plan.centre.z)
		societe.meteo = func(h: float) -> float: return monde.ciel.pluie_a(h, ici)
		_tracer_trajets()
	# Une ville proche du départ se dresse pendant le chargement, les autres quand on s'en approche
	if monde.gen.depart.distance_to(plan.centre) < APPROCHE:
		await dresser(progres)


## Construit les bâtiments, un peu à chaque image pour ne pas figer le jeu.
func dresser(progres := Callable()) -> void:
	if dressee > 0:
		return
	dressee = 1
	for f: Callable in [_sol, _remparts, _place_et_halle if plan.modele != "fondee" else _place_fondee, _decor]:
		f.call()
		if not progres.is_valid():
			await get_tree().process_frame
	var faits := {}
	var i := -1
	while i + 1 < plan.terrains.size():        # un bâtiment peut s'ajouter pendant qu'on dresse les autres
		i += 1
		if not progres.is_valid() and not monde.headless:
			# Le calcul des murs se fait à côté, l'affichage au retour
			var tache := WorkerThreadPool.add_task(func(): faits[i] = [etats[i].duplicate(), _plans[i].batir(etats[i][0], etats[i][1])] if not etats[i][0] in ["libre", "rien"] else [])
			while not WorkerThreadPool.is_task_completed(tache):
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(tache)
			_pret = faits[i][1] if not faits[i].is_empty() and faits[i][0] == etats[i] else {}
		_poser(i)
		_pret = {}
		if progres.is_valid():
			if i % 4 == 3:
				progres.call(float(i) / plan.terrains.size())
				await get_tree().process_frame
		else:
			await get_tree().process_frame
	dressee = 2
	_enterrer(_morts)


var _pret := {}


## Caisses dehors d'une ville neuve et grenier d'origine : 0 à 4. Chaque grenier ajouté en apporte cinq de plus.
func _reperer_reserves() -> void:
	coffres.clear()
	bureaux.clear()
	for k in plan.reserves.size():
		coffres[k] = plan.monde(plan.reserves[k], 0.05)
	var rang := 0 if plan.reserves.is_empty() else 1
	for i in _plans.size():
		var k := 0 if rang == 0 else Societe.COFFRES + (rang - 1) * 5
		for p in _plans[i].places:
			if p["genre"] == "reserve":
				if etats[i][0] in ["habitee", "abandonnee"]:
					coffres[k] = plan.repere(plan.terrains[i]) * p["pos"]
				k += 1
			elif p["genre"] == "registre":
				registre = plan.repere(plan.terrains[i]) * p["pos"]
			elif p["meuble"] == "bureau" and plan.terrains[i]["type"] == "mairie" and p["pos"].y < 1.0:
				bureaux.append(plan.repere(plan.terrains[i]) * p["pos"])
		if plan.terrains[i]["type"] == "mairie":
			coffre_mairie = plan.repere(plan.terrains[i]) * _place_coffre(_plans[i])
		rang += int(plan.terrains[i]["type"] == "entrepot")


## Le coffre de la mairie, à droite en entrant. Repère du bâtiment.
func _place_coffre(b: Batiment) -> Vector3:
	return b.degager(Vector3(b.porte.x + 2.6, Batiment.SOL, b.p / 2 - 1.05), "habitee", 0.7)


func _poser_coffre(b: Batiment, racine: Node3D) -> void:
	var t := Transform3D(Basis(Vector3.UP, PI), _place_coffre(b))
	var m := Maillage.new()
	m.boites.append([Vector3(1.2, 0.8, 0.8), t * Transform3D(Basis(), Vector3(0, 0.4, 0))])
	_ajouter(m, racine)
	if monde.headless:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = Pieces.obtenir("coffre")["maille"]
	mi.transform = t
	mi.layers = 3
	mi.visibility_range_end = DEDANS
	racine.add_child(mi)
	var n := Label3D.new()
	n.text = "Coffre de la ville"
	n.font = Style.police(700, true)
	n.font_size = 44
	n.pixel_size = 0.0035
	n.outline_size = 12
	n.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	n.visibility_range_end = 9.0
	n.position = t.origin + Vector3(0, 1.25, 0)
	racine.add_child(n)


func _sol() -> void:
	if monde.headless:
		return
	_tex_sol = ImageTexture.create_from_image(plan.image_sol())
	var p := PlaneMesh.new()
	p.size = Vector2(plan.dx * 2 + 32, plan.dz * 2 + 32)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/paves.gdshader")
	mat.set_shader_parameter("masque", _tex_sol)
	mat.set_shader_parameter("beton", load(Matieres.DOSSIER + "beton_c.webp"))
	p.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = plan.centre + Vector3.UP * 0.025


func _ajouter(m: Maillage, parent: Node3D, couches := 1, portee := 0.0, des := 0.0, ombre := true) -> void:
	if not m.boites.is_empty():
		var corps := StaticBody3D.new()
		corps.collision_layer = 1
		corps.collision_mask = 0
		m.solidifier(corps)
		parent.add_child(corps)
	if monde.headless or m.vide():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = m.finir()
	mi.layers = couches
	mi.visibility_range_begin = des
	mi.visibility_range_end = portee
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if portee == 0.0:
		mi.visibility_range_end = LOIN
		if ombre:
			var loin := MeshInstance3D.new()
			loin.mesh = m.finir_loin()
			loin.visibility_range_begin = LOIN
			loin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(loin)
	if ombre:
		var o := MeshInstance3D.new()
		o.mesh = m.finir_ombre()
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		o.visibility_range_end = 220.0
		parent.add_child(o)


func _modele(parent: Node3D, nom: String, t: Transform3D, couches := 1, portee := 60.0, dimension := 0.0, ombre := true) -> void:
	if monde.headless:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.maille(nom)
	mi.transform = t
	if dimension > 0.0:
		var b := mi.mesh.get_aabb()
		mi.scale = Vector3.ONE * dimension / b.size[b.size.max_axis_index()]
		mi.position -= mi.basis * b.get_center()
	if nom.begins_with("props/"):
		mi.material_overlay = monde._patine(nom)
	mi.layers = couches
	mi.visibility_range_end = portee
	if not ombre:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Construit (ou reconstruit) un terrain selon son état.
func _poser(i: int) -> void:
	if _batis[i]:
		_batis[i].queue_free()
		_lampes = _lampes.filter(func(l): return l[1] != i)
	var t: Dictionary = plan.terrains[i]
	var racine := Node3D.new()
	add_child(racine)
	racine.global_transform = plan.repere(t)
	_batis[i] = racine
	portes[i] = null
	var etat: String = etats[i][0]
	if etat == "rien":          # rasé par le propriétaire
		return
	if etat == "libre":
		_terrain_vague(racine, t)
		return
	var b := _plans[i]
	var r := _pret if not _pret.is_empty() else b.batir(etat, etats[i][1])
	_ajouter(r["dehors"], racine)
	# L'intérieur ne se dessine que de près ; plus loin, un fond sombre derrière les vitres suffit
	_ajouter(r["dedans"], racine, 3, DEDANS, 0.0, false)
	_ajouter(r["fonds"], racine, 1, 0.0, DEDANS, false)
	for o: Array in r["objets"]:
		_modele(racine, o[0], o[1], 3, 28.0, o[2] if o.size() > 2 else 0.0, false)
	if etat != "chantier":
		_porte(i, b, racine, etat)
	if t["type"] == "mairie" and etat == "habitee":
		_poser_coffre(b, racine)
	if etat in Batiment.EN_VENTE:
		_enseigne_maison(i, b, racine)
	if etat in ["habitee", "vente", "vendue"] and not monde.headless:
		for e in b.etages:
			for x: float in [0.0] if b.l < 9.5 else [-b.l / 4, b.l / 4]:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.78, 0.52)
				l.omni_range = 9.0
				l.omni_attenuation = 0.7
				l.light_specular = 0.3
				l.light_cull_mask = 2
				l.distance_fade_enabled = true
				l.distance_fade_begin = DEDANS - 14.0
				l.distance_fade_length = 12.0
				l.position = Vector3(x, b.y_etage(e) + b.haut - 0.7, 0.4)
				racine.add_child(l)
				_lampes.append([l, i])
				_modele(racine, "mobilier/lampe", Transform3D(Basis().scaled(Vector3.ONE * 0.6), l.position + Vector3(0, -0.35, 0)), 3, 28.0, 0.0, false)
	if (not t["logement"] or t["type"] == "dortoir") and not monde.headless:
		var n := Label3D.new()
		n.text = t["nom"]
		n.font = Style.police(700, true)
		n.font_size = 64
		n.pixel_size = 0.0045
		n.modulate = Color(0.93, 0.86, 0.70)
		n.outline_modulate = Color(0.10, 0.08, 0.06)
		n.outline_size = 14
		n.visibility_range_end = 60.0
		n.position = Vector3(b.porte.x, 2.5 if t["type"] != "mairie" else 2.62, b.p / 2 + (0.16 if t["type"] != "mairie" else 1.32))
		racine.add_child(n)


## Pied du panneau d'une maison, à droite de sa porte. Repère du bâtiment.
func _pied_panneau(b: Batiment) -> Vector3:
	return Vector3(b.porte.x + b.large / 2 + 1.35, 0, b.p / 2 + 0.75)


## Devant une maison à vendre, un écriteau avec son prix ; devant une maison achetée, ce que son maître y a écrit.
func _enseigne_maison(i: int, b: Batiment, racine: Node3D) -> void:
	if monde.headless:
		return
	var o := _pied_panneau(b)
	var a_vendre: bool = etats[i][0] == "vente"
	var m := Maillage.new()
	m.dehors = 1.0
	m.boite(Meubles.BOIS_FONCE, Vector3(0.09, 1.75, 0.09), o + Vector3(0, 0.87, 0))
	m.boite(Meubles.BOIS, Vector3(1.3, 0.66, 0.05), o + Vector3(0, 1.45, 0.06))
	_ajouter(m, racine)
	for l: Array in ([["À VENDRE", 54, 1.58], ["%d %s" % [prix_maison(i), DB.MONNAIE], 38, 1.33]] if a_vendre else [[texte_panneau(i), 48, 1.45]]):
		var n := Label3D.new()
		n.text = l[0]
		n.font = Style.police(700, true)
		n.font_size = l[1]
		n.pixel_size = 0.0045
		n.modulate = Color(0.97, 0.90, 0.72)
		n.outline_modulate = Color(0.10, 0.08, 0.06)
		n.outline_size = 12
		n.visibility_range_end = 60.0
		n.position = o + Vector3(0, l[2], 0.1)
		if not a_vendre:
			n.name = "Panneau"
			_ecrire(n, l[0])
		racine.add_child(n)


## Plus le texte est long, plus les lettres sont petites, pour tenir sur la planche.
func _ecrire(n: Label3D, texte: String) -> void:
	n.text = texte
	n.width = 1.2 / n.pixel_size
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.line_spacing = -6.0
	n.font_size = 60
	while n.font_size > 24:
		var place := n.font.get_multiline_string_size(texte, HORIZONTAL_ALIGNMENT_CENTER, n.width, n.font_size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		if place.x <= n.width and place.y * n.pixel_size <= 0.62:
			break
		n.font_size -= 4


func texte_panneau(i: int) -> String:
	return maitres[i][2] if maitres.has(i) and maitres[i].size() > 2 and maitres[i][2] != "" else PANNEAU


func _terrain_vague(racine: Node3D, t: Dictionary) -> void:
	var m := Maillage.new()
	m.dehors = 1.0
	var pierre: Array = t["style"]["pierre"]
	for s: Array in [[Vector3(t["l"], 0.35, 0.3), Vector3(0, 0.12, t["p"] / 2)], [Vector3(t["l"] * 0.6, 0.6, 0.3), Vector3(-t["l"] * 0.2, 0.25, -t["p"] / 2)], [Vector3(0.3, 0.45, t["p"]), Vector3(t["l"] / 2, 0.17, 0)]]:
		m.boite(pierre, s[0], s[1], Vector3.ZERO, true)
	m.boite(Meubles.BOIS_FONCE, Vector3(0.1, 1.5, 0.1), Vector3(0, 0.75, t["p"] / 2 + 0.7))
	m.boite(Meubles.BOIS, Vector3(1.5, 0.6, 0.06), Vector3(0, 1.35, t["p"] / 2 + 0.76))
	_ajouter(m, racine)
	_modele(racine, "decor/rubble-half", Transform3D(Basis(Vector3.UP, 0.8).scaled(Vector3.ONE * 0.6), Vector3(-1.5, 0, -1)))
	_modele(racine, "foret/bush-1-e", Transform3D(Basis(), Vector3(2, 0, 1)))
	_modele(racine, "foret/bush-1-c", Transform3D(Basis(), Vector3(-2.6, 0, 1.8)))
	if not monde.headless:
		var n := Label3D.new()
		n.text = "Terrain à bâtir"
		n.font_size = 48
		n.pixel_size = 0.0045
		n.modulate = Color(0.12, 0.09, 0.06)
		n.outline_size = 0
		n.visibility_range_end = 30.0
		n.position = Vector3(0, 1.35, t["p"] / 2 + 0.8)
		racine.add_child(n)


func _porte(i: int, b: Batiment, racine: Node3D, etat: String) -> void:
	var battants := b.battants(racine, not monde.headless, "%s:%d" % [plan.id, i])
	# Les portes des maisons abandonnées pendent, entrouvertes
	portes[i] = {"battants": battants, "ouverte": etat == "abandonnee", "angle": 0.0, "centre": racine.global_transform * Vector3(b.porte.x, 0, b.p / 2)}



## Palissade de rondins d'un village, avec deux portails sous une traverse.
func _palissade() -> void:
	if _mur:
		_mur.queue_free()
	_mur = Node3D.new()
	add_child(_mur)
	var m := Maillage.new()
	m.dehors = 1.0
	var alea := RandomNumberGenerator.new()
	alea.seed = monde.gen.graine
	var rondin := ["bois", Color(0.50, 0.38, 0.27)]
	var pts := plan.enceinte
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var long := a.distance_to(b)
		var dir := (b - a) / long
		var n := int(long / 0.42)
		var debut := -1.0
		for k in n + 1:
			var q := a + dir * (k * long / n)
			var ouvert := k == n or plan.portes.any(func(g): return q.distance_to(g["pos"]) < plan.ouverture / 2 + 0.6)
			if not ouvert:
				var h := alea.randf_range(2.7, 3.2)
				m.cylindre(rondin, 0.2, h, plan.monde(q, -0.4), false, 5, 0.17)
				m.cylindre(["bois", Color(0.62, 0.50, 0.36)], 0.17, 0.35, plan.monde(q, h - 0.4), false, 5, 0.01)
				if debut < 0.0:
					debut = k * long / n
			if ouvert and debut >= 0.0:
				var fin := (k - 1) * long / n
				var base := Transform3D(Basis(Vector3.UP, atan2(-dir.y, dir.x)), plan.monde(a + dir * (debut + fin) / 2))
				m.boites.append([Vector3(fin - debut + 0.4, 4.0, 0.45), base * Transform3D(Basis(), Vector3(0, 1.4, 0))])
				for y in [0.9, 2.1]:
					m.boite(Meubles.BOIS_FONCE, Vector3(fin - debut, 0.14, 0.1), Vector3(0, y, 0.22), Vector3.ZERO, false, base)
				debut = -1.0
	for g in plan.portes:
		var base := Transform3D(Basis(Vector3.UP, g["rot"]), plan.monde(g["pos"]))
		for c in [-1, 1]:
			var x: float = c * (plan.ouverture / 2 + 0.3)
			m.cylindre(rondin, 0.3, 5.4, base * Vector3(x, -0.4, 0), true, 8, 0.25)
			m.boite(rondin, Vector3(0.16, 2.7, 2.8), Vector3(c * (plan.ouverture / 2 - 0.1), 1.4, -1.7), Vector3.ZERO, true, base)
			# Plancher de guet derrière la palissade : les archers s'y tiennent
			var guet := Vector3(c * (plan.ouverture / 2 + 1.5), Gouvernement.GUET_VILLAGE, -0.35)
			m.boite(Meubles.BOIS, Vector3(1.5, 0.12, 1.3), guet + Vector3(0, -0.06, 0), Vector3.ZERO, false, base)
			for px in [-0.65, 0.65]:
				m.boite(rondin, Vector3(0.14, 3.3, 0.14), guet + Vector3(px, -1.6, -0.5), Vector3.ZERO, false, base)
				m.boite(rondin, Vector3(0.08, 1.0, 0.08), guet + Vector3(px, 0.5, -0.6), Vector3.ZERO, false, base)
			m.boite(rondin, Vector3(1.4, 0.08, 0.08), guet + Vector3(0, 0.95, -0.6), Vector3.ZERO, false, base)
			if not monde.headless:
				var f := Effets.flamme(0.8)
				_mur.add_child(f)
				f.position = base * Vector3(x, 2.6, 0.5)
				m.cylindre(["metal", Color(0.2, 0.2, 0.2)], 0.05, 0.35, base * Vector3(x, 2.3, 0.5), false, 6, 0.14)
		m.boite(rondin, Vector3(plan.ouverture + 1.6, 0.4, 0.4), Vector3(0, 4.7, 0), Vector3.ZERO, false, base)
		m.boite(Meubles.BOIS, Vector3(3.6, 0.8, 0.08), Vector3(0, 4.0, 0.12), Vector3.ZERO, false, base)
		if not monde.headless:
			for face in 2:
				var n := Label3D.new()
				n.text = plan.nom
				n.font = Style.police(700, true)
				n.font_size = 90
				n.pixel_size = 0.0055
				n.modulate = Color(0.12, 0.09, 0.06)
				n.outline_size = 0
				n.visibility_range_end = 90.0
				_mur.add_child(n)
				n.transform = base * Transform3D(Basis(Vector3.UP, face * PI), Vector3(0, 4.0, 0.18 if face == 0 else 0.06))
	_ajouter(m, _mur)


func _remparts() -> void:
	if plan.modele == "village":
		_palissade()
		return
	if plan.modele == "fondee":
		if mairie.palissade():
			_palissade()
		return
	var m := Maillage.new()
	m.dehors = 1.0
	var pierre := ["beton", Color(0.60, 0.56, 0.49)]
	var tole := ["metal", Color(0.33, 0.25, 0.20)]
	var alea := RandomNumberGenerator.new()
	alea.seed = monde.gen.graine
	var pts := plan.enceinte
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var coupes := [[a, b]]
		for g in plan.portes:
			var p: Vector2 = g["pos"]
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 0.1:
				var d := (b - a).normalized() * (plan.ouverture / 2 + 1.6)
				coupes = [[a, p - d], [p + d, b]]
		for s: Array in coupes:
			var long: float = s[0].distance_to(s[1])
			var n := ceili(long / 6.0)
			for k in n:
				var q: Vector2 = s[0].lerp(s[1], (k + 0.5) / n)
				var dir: Vector2 = (s[1] - s[0]).normalized()
				var base := Transform3D(Basis(Vector3.UP, atan2(-dir.y, dir.x)), plan.centre + Vector3(q.x, 0, q.y))
				var h := 4.0 + alea.randf_range(-0.12, 0.12)
				var lg := long / n
				m.boite(pierre, Vector3(lg + 0.02, h + 1.0, 0.7), Vector3(0, h / 2 - 0.5, 0), Vector3.ZERO, true, base)
				m.boite(pierre, Vector3(0.9, h + 0.35, 1.0), Vector3(-lg / 2, h / 2 + 0.1, 0), Vector3.ZERO, false, base)
				m.boite(["beton", Color(0.50, 0.47, 0.42)], Vector3(lg + 0.1, 0.22, 0.95), Vector3(0, h + 0.05, 0), Vector3.ZERO, false, base)
				if alea.randf() < 0.45:      # réparé avec ce qu'on a trouvé
					m.boite(tole, Vector3(alea.randf_range(1.6, 3.0), alea.randf_range(1.6, 2.6), 0.05), Vector3(alea.randf_range(-1, 1), 1.6, alea.randf_range(0.36, 0.4) * (1 if alea.randf() < 0.5 else -1)), Vector3(0, 0, alea.randf_range(-0.05, 0.05)), false, base)
				for e in 4:
					m.cylindre(["bois", Color(0.55, 0.42, 0.30)], 0.07, 1.1, base * Vector3(-lg / 2 + (e + 0.5) * lg / 4, h + 0.1, -0.15), false, 5, 0.01)
	for g in plan.portes:
		var base := Transform3D(Basis(Vector3.UP, g["rot"]), plan.monde(g["pos"]))
		for c in [-1, 1]:
			var x: float = c * (plan.ouverture / 2 + 1.5)
			m.boite(pierre, Vector3(3.0, 7.4, 3.0), Vector3(x, 2.9, 0), Vector3.ZERO, true, base)
			m.boite(["beton", Color(0.50, 0.47, 0.42)], Vector3(3.4, 0.35, 3.4), Vector3(x, 6.6, 0), Vector3.ZERO, false, base)
			for k in 4:
				m.boite(Meubles.BOIS_FONCE, Vector3(0.18, 1.9, 0.18), Vector3(x + (k % 2 - 0.5) * 2.7, 7.6, (k / 2 - 0.5) * 2.7), Vector3.ZERO, false, base)
			for k in 4:
				var r := Basis(Vector3.UP, k * PI / 2)
				m.polygone(["tuiles", Color(0.24, 0.24, 0.25), 0.3], [base * (Vector3(x, 8.4, 0) + r * Vector3(-2.0, 0, 2.0)), base * (Vector3(x, 8.4, 0) + r * Vector3(2.0, 0, 2.0)), base * Vector3(x, 10.2, 0)])
			# Lourds vantaux, ouverts contre les tours
			m.boite(["bois", Color(0.62, 0.48, 0.34)], Vector3(0.18, 4.1, 3.2), Vector3(c * (plan.ouverture / 2 - 0.1), 2.1, -3.1), Vector3.ZERO, true, base)
			for y in [0.8, 2.1, 3.4]:
				m.boite(["metal", Color(0.2, 0.2, 0.2)], Vector3(0.24, 0.14, 3.2), Vector3(c * (plan.ouverture / 2 - 0.1), y, -3.1), Vector3.ZERO, false, base)
		m.boite(pierre, Vector3(plan.ouverture, 0.9, 1.4), Vector3(0, 5.3, 0), Vector3.ZERO, true, base)
		if not monde.headless:
			for c in [-1, 1]:
				var f := Effets.flamme(1.0)
				add_child(f)
				f.position = base * Vector3(c * 3.9, 2.9, 1.75)
				m.cylindre(["metal", Color(0.2, 0.2, 0.2)], 0.05, 0.35, base * Vector3(c * 3.9, 2.55, 1.75), false, 6, 0.16)
				for face in [0, 1]:
					if c > 0:
						continue
					var n := Label3D.new()
					n.text = plan.nom.to_upper()
					n.font = Style.police(700, true)
					n.font_size = 110
					n.pixel_size = 0.0065
					n.modulate = Color(0.16, 0.12, 0.09)
					n.outline_size = 0
					n.visibility_range_end = 120.0
					add_child(n)
					n.transform = base * Transform3D(Basis(Vector3.UP, face * PI), Vector3(0, 5.3, 0.72 if face == 0 else -0.72))
	_ajouter(m, self)


func _place_et_halle() -> void:
	var m := Maillage.new()
	m.dehors = 1.0
	var c := plan.centre
	var pierre := ["beton", Color(0.70, 0.66, 0.58)]
	# Fontaine
	var f := c + Vector3(4, 0, 0)
	for k in 12:
		var b := Transform3D(Basis(Vector3.UP, k * TAU / 12), f)
		m.boite(pierre, Vector3(1.55, 0.6, 0.35), Vector3(0, 0.3, 2.7), Vector3.ZERO, true, b)
		m.boite(["beton", Color(0.55, 0.52, 0.46)], Vector3(1.62, 0.1, 0.48), Vector3(0, 0.63, 2.7), Vector3.ZERO, false, b)
	m.cylindre(["uni", Color(0.13, 0.22, 0.23)], 2.6, 0.38, f, false, 24)
	m.cylindre(pierre, 0.45, 1.5, f, true, 12, 0.3)
	m.cylindre(pierre, 0.3, 0.3, f + Vector3.UP * 1.5, false, 16, 1.15)
	m.cylindre(["uni", Color(0.16, 0.27, 0.28)], 1.05, 0.02, f + Vector3.UP * 1.79, false, 16)
	m.cylindre(pierre, 0.16, 1.3, f + Vector3.UP * 1.8, false, 10, 0.1)
	# Halle du marché
	var r := plan.halle
	var h := 3.4
	for i in 4:
		for x in [r.position.x, r.end.x]:
			var pied := c + Vector3(x, 0, lerpf(r.position.y, r.end.y, i / 3.0))
			m.boite(pierre, Vector3(0.5, 0.6, 0.5), pied + Vector3.UP * 0.3)
			m.boite(Meubles.BOIS_FONCE, Vector3(0.28, h - 0.5, 0.28), pied + Vector3.UP * (h / 2 + 0.25), Vector3.ZERO, true)
	var milieu := c + Vector3(r.get_center().x, 0, r.get_center().y)
	for x in [r.position.x, r.end.x]:
		m.boite(Meubles.BOIS_FONCE, Vector3(0.25, 0.3, r.size.y + 0.8), Vector3(c.x + x, c.y + h, milieu.z))
	for i in 5:
		m.boite(Meubles.BOIS_FONCE, Vector3(r.size.x, 0.22, 0.2), Vector3(milieu.x, c.y + h, c.z + lerpf(r.position.y, r.end.y, i / 4.0)))
	var hf := 2.7
	var lx := r.size.x / 2 + 0.8
	var lz := r.size.y / 2 + 0.7
	for s in [-1, 1]:
		var bas1 := milieu + Vector3(s * lx, h, s * lz)
		var bas2 := milieu + Vector3(s * lx, h, -s * lz)
		var haut1 := milieu + Vector3(0, h + hf, s * lz)
		var haut2 := milieu + Vector3(0, h + hf, -s * lz)
		m.polygone(["tuiles", Color(0.40, 0.21, 0.14), 0.35], [bas1, bas2, haut2, haut1])
		m.polygone(["planches", Color(1.1, 0.95, 0.8)], [bas2 - Vector3.UP * 0.1, bas1 - Vector3.UP * 0.1, haut1 - Vector3.UP * 0.1, haut2 - Vector3.UP * 0.1])
	for i in etals.size():
		var ici := plan.boutiques().filter(func(b): return b["etal"] == i)
		_etal(m, self, etals[i], ici[0]["genre"] if not ici.is_empty() else "")
	var boutique := StaticBody3D.new()
	boutique.collision_layer = 1
	boutique.collision_mask = 0
	add_child(boutique)
	boutique.transform = repere_boutique()
	Structures._habiller(boutique, "#enclos_blobs")
	if not monde.headless:
		Boutiques.eclairer_boutique(boutique, Transform3D())
	if plan.vend_des_betes():
		var t := repere_parc()
		Boutiques.parc(m, t)
		if not monde.headless:
			Boutiques.ecrire(self, "ANIMAUX", t * Transform3D(Basis(), Vector3(-1.6, 1.62, Boutiques.PARC.y / 2 + 0.06)), 0.0045)
	_eclairer(m)
	_grille_du_cimetiere(m)
	_ajouter(m, self)


## Le cœur d'une ville neuve : un feu, des caisses, quatre lampadaires et un coin pour les morts.
func _place_fondee() -> void:
	var m := Maillage.new()
	m.dehors = 1.0
	for q in plan.reserves:
		var t := Transform3D(Basis(Vector3.UP, plan.angle()), plan.monde(q))
		m.boite(Meubles.BOIS, Vector3(1.2, 0.8, 0.8), Vector3(0, 0.42, 0), Vector3.ZERO, true, t)
		m.boite(Meubles.BOIS_FONCE, Vector3(1.28, 0.1, 0.88), Vector3(0, 0.86, 0), Vector3.ZERO, false, t)
		for x in [-0.45, 0.45]:
			m.boite(Meubles.BOIS_FONCE, Vector3(0.1, 0.82, 0.84), Vector3(x, 0.42, 0), Vector3.ZERO, false, t)
	if not monde.headless:
		var f := Effets.flamme(1.5)
		add_child(f)
		f.position = plan.monde(plan.tourne(Vector2(0, 1)), 0.25)
	_eclairer(m)
	_grille_du_cimetiere(m)
	_ajouter(m, self)


## La boutique de blobs et l'enclos des animaux, dans le monde.
func repere_boutique() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), plan.monde(plan.enclos))


func repere_parc() -> Transform3D:
	return Transform3D(Basis(), plan.monde(plan.parc))


## Un étal et son écriteau. genre : ce qui s'y vend, vide s'il n'a pas de marchand.
func _etal(m: Maillage, parent: Node3D, place: Transform3D, genre: String) -> void:
	var fiche: Dictionary = Boutiques.GENRES.get(genre, {"toile": Color(0.42, 0.38, 0.30)})
	var b := place * Transform3D(Basis(), Vector3(0, 0, 0.95))
	m.boite(Meubles.BOIS, Vector3(2.4, 0.06, 0.9), Vector3(0, 0.88, 0), Vector3.ZERO, false, b)
	m.boite(["tissu", fiche["toile"]], Vector3(2.42, 0.6, 0.03), Vector3(0, 0.6, 0.45), Vector3.ZERO, false, b)
	m.boites.append([Vector3(2.4, 0.95, 0.9), b * Transform3D(Basis(), Vector3(0, 0.47, 0))])
	for x in [-1.12, 1.12]:
		m.boite(Meubles.BOIS_FONCE, Vector3(0.07, 0.9, 0.8), Vector3(x, 0.45, 0), Vector3.ZERO, false, b)
	if genre == "":
		return
	_modele(parent, fiche["etal"][0], b * Transform3D(Basis(), Vector3(-0.6, 0.91, 0)), 1, 60.0)
	_modele(parent, fiche["etal"][1], b * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.45, 0.91, 0)), 1, 60.0)
	for x in [-0.95, 0.95]:
		m.boite(Meubles.BOIS_FONCE, Vector3(0.06, 1.45, 0.06), Vector3(x, 1.6, 0.36), Vector3.ZERO, false, b)
	m.boite(Meubles.BOIS, Vector3(2.05, 0.34, 0.05), Vector3(0, 2.18, 0.36), Vector3.ZERO, false, b)
	if not monde.headless:
		for face in 2:
			Boutiques.ecrire(parent, fiche["enseigne"], b * Transform3D(Basis(Vector3.UP, face * PI), Vector3(0, 2.18, 0.39 if face == 0 else 0.33)), 0.0032)


func _eclairer(m: Maillage) -> void:
	for i in plan.lampadaires.size():
		var q := plan.monde(plan.lampadaires[i])
		var fer := ["metal", Color(0.13, 0.14, 0.14)]
		m.cylindre(fer, 0.13, 0.5, q, false, 8, 0.09)
		m.cylindre(fer, 0.055, 3.0, q + Vector3.UP * 0.5, true, 8)
		m.cylindre(fer, 0.10, 0.12, q + Vector3.UP * 3.5, false, 6, 0.17)
		m.cylindre(["braise", Color(1.0, 0.72, 0.36)], 0.11, 0.3, q + Vector3.UP * 3.62, false, 6, 0.15)
		m.cylindre(fer, 0.22, 0.2, q + Vector3.UP * 3.92, false, 6, 0.02)
		if not monde.headless and i % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.70, 0.40)
			l.omni_range = 11.0
			l.distance_fade_enabled = true
			l.distance_fade_begin = 70.0
			l.distance_fade_length = 20.0
			l.position = q + Vector3.UP * 3.6
			add_child(l)
			_lampes.append([l, -1])


func _grille_du_cimetiere(m: Maillage) -> void:
	var k := plan.cimetiere
	for s: Array in [[Vector2(k.position.x, k.position.y), Vector2(k.end.x, k.position.y)], [Vector2(k.end.x, k.position.y), Vector2(k.end.x, k.end.y)], [Vector2(k.position.x, k.position.y), Vector2(k.position.x, k.end.y)]]:
		var long: float = s[0].distance_to(s[1])
		var dir: Vector2 = (s[1] - s[0]) / long
		var b := Transform3D(Basis(Vector3.UP, atan2(-dir.y, dir.x)), plan.monde((s[0] + s[1]) / 2))
		m.boite(["beton", Color(0.55, 0.52, 0.46)], Vector3(long, 0.35, 0.25), Vector3(0, 0.17, 0), Vector3.ZERO, false, b)
		m.boites.append([Vector3(long, 1.3, 0.2), b * Transform3D(Basis(), Vector3(0, 0.65, 0))])
		for i in int(long / 0.3):
			m.boite(["metal", Color(0.14, 0.14, 0.14)], Vector3(0.03, 1.0, 0.03), Vector3(-long / 2 + i * 0.3, 0.8, 0), Vector3.ZERO, false, b)
		m.boite(["metal", Color(0.14, 0.14, 0.14)], Vector3(long, 0.04, 0.04), Vector3(0, 1.15, 0), Vector3.ZERO, false, b)


func _decor() -> void:
	var groupes := {}
	for k in plan.decor.size():
		var d := plan.decor[k]
		if d.get("retire", false) or d.has("champ"):
			continue
		var t := Transform3D(Basis(Vector3.UP, d["rot"]).scaled(Vector3.ONE * d["ech"]), plan.monde(Vector2(d["x"], d["z"]), 0.03))
		if d["solide"]:
			var corps := StaticBody3D.new()
			corps.collision_layer = 1
			corps.collision_mask = 0
			corps.position = t.origin
			corps.basis = Basis(Vector3.UP, d["rot"])
			var c := CollisionShape3D.new()
			var b := Modeles.maille(d["modele"]).get_aabb()
			var f := BoxShape3D.new()
			var arbre: bool = d["modele"].begins_with("foret/tree")
			f.size = Vector3(0.5, 5, 0.5) if arbre else b.size * d["ech"]
			c.shape = f
			c.position = Vector3(0, 2.5, 0) if arbre else b.get_center() * d["ech"]
			corps.add_child(c)
			if not d["modele"].begins_with("foret/bush"):
				add_child(corps)
			var n := Node3D.new()
			add_child(n)
			_modele(n, d["modele"], t, 1, 140.0)
			_objets[k] = [corps, n]
		else:
			if not groupes.has(d["modele"]):
				groupes[d["modele"]] = []
			groupes[d["modele"]].append(t)
	_semer(groupes, self)
	for i in plan.champs.size():
		if plan.cles[i].is_valid_int():
			planter(plan.cles[i], plan.champs[i])


# ============================================================ Champs

## Dessine les plantes d'un champ telles qu'elles sont : semées, en herbe, mûres ou à moitié récoltées.
func planter(cle: String, r: Rect2) -> void:
	oublier_champ(cle)
	if monde.headless:
		return
	var n := Node3D.new()
	add_child(n)
	_plants[cle] = n
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(cle) + monde.gen.graine
	var vue: Array = vus.get(cle, [])
	var genre: int = int(cle.trim_prefix("p")) % 4
	if not vue.is_empty():
		genre = 0 if vue[0] in ["ble", "mais"] else 2
	var plants := PlanVille.cultures(r, genre, alea)
	var groupes := {}
	var voile = null
	if vue.is_empty():
		for d in plants:
			groupes.get_or_add(d["modele"], []).append(_pied(d, 1.0))
	else:
		var etape: Array = DB.CULTURES[vue[0]]["etapes"][vue[1]]
		voile = etape[2] if etape.size() > 2 else null
		var debut: int = 0 if vue[2] >= 0 else plants.size() * (10 + vue[2]) / 10
		var fin: int = plants.size() * vue[2] / 10 if vue[2] >= 0 else plants.size()
		for k in range(debut, fin):
			groupes.get_or_add(etape[0], []).append(_pied(plants[k], etape[1] * 1.15))
	_semer(groupes, n)
	if voile != null:
		for mi: MultiMeshInstance3D in n.get_children():
			mi.material_overlay = Modeles._voile(voile)


func _pied(d: Dictionary, ech: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, d["rot"]).scaled(Vector3.ONE * d["ech"] * ech), plan.monde(Vector2(d["x"], d["z"]), 0.03))


func oublier_champ(cle: String) -> void:
	if _plants.has(cle):
		_plants[cle].queue_free()
		_plants.erase(cle)


@rpc("authority", "call_local", "reliable")
func _montrer_champs(d: Dictionary) -> void:
	if plan == null:
		return
	var avant := vus
	vus = d
	for i in plan.champs.size():
		var cle: String = plan.cles[i]
		if avant.get(cle, []) != d.get(cle, []) and (dressee > 0 or not cle.is_valid_int()):
			planter(cle, plan.champs[i])


## Les champs vus de tous, et les potagers et récupérateurs que les joueurs ont posés en ville : les fermiers s'en chargent aussi.
func _suivre_champs(heures: int) -> void:
	var d := {}
	for cle: String in societe.cultures:
		d[cle] = societe.vue_champ(cle)
	if d != vus:
		_montrer_champs.rpc(d)
	if heures <= 0 or societe.proprietaire == "":
		return
	var potagers := []
	var cuves := []
	for sid: int in monde.structures.pieces:
		var s: Dictionary = monde.structures.pieces[sid]
		if s["type"] in ["potager", "recuperateur"] and contient(s["t"].origin):
			(potagers if s["type"] == "potager" else cuves).append(sid)
	societe.pieces_eau = cuves.size()
	for sid: int in cuves:          # leur eau sert aux champs, moins une réserve pour les gourdes
		var n := minf(monde.structures.pieces[sid]["eau"] - 10.0, societe.eau_max() - societe.eau)
		if n >= 1.0 and monde.cultures.tirer(sid, n):
			societe.eau += n
	var h := int(societe.fait) % 24
	if h < 7 or h >= 18:
		return
	var gestes := int(societe.bras("fermier") * 3.0 * heures)
	for sid: int in potagers:
		var c: Dictionary = monde.structures.pieces[sid]["culture"]
		if gestes <= 0:
			break
		if Cultures.mure(monde.structures.pieces[sid]):
			var butin := monde.cultures.cueillir(sid)
			for o: String in butin:
				societe._produire(o, butin[o])
			gestes -= 1
		if c["plante"] == "":
			monde.cultures.planter(sid, c["avant"] if c["avant"] != "" else "legumes")
			gestes -= 1
		if c["eau"] < Societe.SOIF and societe.eau >= 1.0:
			societe.eau -= 1.0
			monde.cultures.mouiller(sid)
			gestes -= 1


## Le propriétaire a bâti par-dessus : ce qui traînait là disparaît.
func debarrasser() -> void:
	for k: int in _objets.keys():
		if plan.decor[k].get("retire", false):
			for n: Node3D in _objets[k]:
				n.queue_free()
			_objets.erase(k)


func _semer(groupes: Dictionary, parent: Node3D) -> void:
	if monde.headless:
		return
	for nom: String in groupes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.maille(nom)
		mm.instance_count = groupes[nom].size()
		for i in groupes[nom].size():
			mm.set_instance_transform(i, groupes[nom][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_end = 160.0
		parent.add_child(mi)


## Une pierre par habitant perdu, avec son nom.
@rpc("authority", "call_local", "reliable")
func _enterrer(noms: Array) -> void:
	_morts = noms.duplicate()
	if plan == null or dressee < 2:
		return
	for n in _tombes:
		n.queue_free()
	_tombes.clear()
	if monde.headless:
		return
	var r := plan.cimetiere.grow(-1.4)
	var cols := int(r.size.x / 1.9)
	var debut := maxi(noms.size() - cols * 5, 0)     # les plus anciennes s'effacent
	for i in range(debut, noms.size()):
		var k := i - debut
		var q := plan.monde(r.position + Vector2((k % cols + 0.5) * 1.9, (k / cols + 0.5) * 2.1))
		var m := Maillage.new()
		m.dehors = 1.0
		m.boite(["beton", Color(0.60, 0.58, 0.54)], Vector3(0.7, 0.95, 0.14), Vector3(0, 0.45, 0), Vector3(0.04 * (i % 3 - 1), 0, 0.03 * (i % 5 - 2)))
		m.boite(["terre_cuite", Color(0.24, 0.17, 0.11)], Vector3(0.8, 0.16, 1.5), Vector3(0, 0.06, 0.85))
		var n := Node3D.new()
		add_child(n)
		n.position = q
		_ajouter(m, n, 1, 90.0)
		var l := Label3D.new()
		l.text = noms[i].replace(" ", "\n")
		l.font_size = 30
		l.pixel_size = 0.0042
		l.modulate = Color(0.10, 0.09, 0.08)
		l.outline_size = 0
		l.visibility_range_end = 14.0
		l.position = Vector3(0, 0.62, 0.09)
		n.add_child(l)
		_tombes.append(n)


# ============================================================ Trajets (hôte)

func _case(q: Vector2) -> Vector2i:
	return Vector2i(floori(q.x), floori(q.y))


func _tracer_trajets() -> void:
	_grille.region = Rect2i(-int(plan.dx) - 16, -int(plan.dz) - 16, int(plan.dx) * 2 + 32, int(plan.dz) * 2 + 32)
	_grille.cell_size = Vector2.ONE
	_grille.offset = Vector2(0.5, 0.5)
	_grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grille.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grille.update()
	_grille.fill_solid_region(_grille.region, false)
	_grille.fill_weight_scale_region(_grille.region, 2.4)
	for r in plan.rues.map(func(x: Rect2): return x.intersection(Rect2(_grille.region))):
		_grille.fill_weight_scale_region(Rect2i(_case(r.position), Vector2i(r.size)), 1.0)
	# Remparts, sauf aux portes
	var clos: bool = plan.modele != "fondee" or societe.defenses.get("palissade", 0) > 0
	for z in range(_grille.region.position.y, _grille.region.end.y):
		for x in range(_grille.region.position.x, _grille.region.end.x):
			var q := Vector2(x + 0.5, z + 0.5)
			if clos and plan.dedans(q, -1.2) and not plan.dedans(q, 1.2) and not plan.portes.any(func(g): return q.distance_to(g["pos"]) < plan.ouverture / 2 - 0.4):
				_grille.set_point_solid(Vector2i(x, z))
	for i in plan.terrains.size():
		if etats[i][0] != "rien":
			_boucher(plan._emprise(plan.terrains[i]).grow(0.15))
	for e in plan.etals:
		_boucher(Rect2(e["pos"] + Vector2(sin(e["rot"]), cos(e["rot"])) * 0.95 - Vector2(0.5, 1.6), Vector2(1.0, 3.2)))
	_boucher(plan.cimetiere)
	for r in prison.emprises():
		_boucher(r)
	for q in plan.citernes:
		_boucher(Rect2(q - Vector2.ONE * 1.4, Vector2.ONE * 2.8))
	if plan.modele == "fondee":
		for q in plan.reserves:
			_boucher(Rect2(q - Vector2.ONE * 0.8, Vector2.ONE * 1.6))
	else:
		_boucher(Rect2(0.9, -3.1, 6.2, 6.2))
		for r: Rect2 in [Rect2(-2.7, -2.5, 5.4, 1.6), Rect2(-2.9, -2.5, 0.9, 3.0), Rect2(2.0, -2.5, 0.9, 3.0), Rect2(-2.7, 1.0, 2.0, 0.9), Rect2(-2.9, 1.8, 0.9, 0.9), Rect2(2.0, 1.8, 0.9, 0.9)]:
			_boucher(Rect2(plan.enclos - r.end, r.size))          # la façade regarde le nord : tout est retourné
		if plan.vend_des_betes():
			_boucher(Rect2(plan.parc - Boutiques.PARC / 2, Boutiques.PARC).grow(0.2))
	for d in plan.decor:
		if d["solide"] and not d.get("retire", false):
			var b := Modeles.maille(d["modele"]).get_aabb().size * d["ech"] as Vector3
			var r := clampf(maxf(b.x, b.z) / 2, 0.3, 2.6) if not d["modele"].begins_with("foret/tree") else 0.4
			_boucher(Rect2(Vector2(d["x"], d["z"]) - Vector2.ONE * r, Vector2.ONE * r * 2))
	for i in 4 if plan.halle.has_area() else 0:           # poteaux de la halle
		for x in [plan.halle.position.x, plan.halle.end.x]:
			_boucher(Rect2(x - 0.6, lerpf(plan.halle.position.y, plan.halle.end.y, i / 3.0) - 0.6, 1.2, 1.2))
	for g in plan.portes if clos else []:  # vantaux ouverts et tours
		var b := Transform2D(-g["rot"], g["pos"])
		for c in [-1, 1]:
			var r := b * Rect2(c * plan.ouverture / 2 - 0.8, -4.9, 1.6, 6.6)
			_boucher(r)
	for q in plan.lampadaires:
		_boucher(Rect2(q - Vector2.ONE * 0.5, Vector2.ONE))
	for s: Dictionary in monde.structures.pieces.values():
		boucher_piece(s["type"], s["t"])
	for x in plan.boutiques():
		_grille.set_point_solid(_case(x["pos"]), false)
	# Le pas des portes reste toujours libre
	for i in plan.terrains.size():
		if etats[i][0] == "rien":
			continue
		var devant := plan.local(plan.repere(plan.terrains[i]) * _plans[i].noeuds[0])
		_grille.set_point_solid(_case(devant), false)


func _boucher(r: Rect2) -> void:
	var a := Vector2i(floori(r.position.x + 0.3), floori(r.position.y + 0.3))
	var b := Vector2i(ceili(r.end.x - 0.3), ceili(r.end.y - 0.3))
	_grille.fill_solid_region(Rect2i(a, b - a).intersection(_grille.region))


## Ce qu'un joueur pose en ville fait un détour de plus pour les habitants.
func boucher_piece(type: String, t: Transform3D) -> void:
	if not contient(t.origin, 14.0) or absf(t.origin.y - plan.centre.y) > 2.0:
		return
	if type in ["potager", "balancier"]:      # on marche dessus, ou au travers
		return
	if type == "garage":       # trois murs, ouvert devant
		for k in range(-8, 9):
			for q: Vector3 in [Vector3(k * 0.5, 0, -Structures.GARAGE_Z), Vector3(Structures.GARAGE_X, 0, k * 0.48), Vector3(-Structures.GARAGE_X, 0, k * 0.48)]:
				_grille.set_point_solid(_case(plan.local(t * q)))
		return
	if type == "cellule":
		for x in range(-3, 4):
			for z in range(-3, 4):
				_grille.set_point_solid(_case(plan.local(t * Vector3(x * 0.5, 0, z * 0.5))))
		return
	match DB.CONSTRUCTIONS[type]["accroche"]:
		"sol", "toit":
			return
		"fondation", "escalier":
			_boucher(Rect2(plan.local(t.origin) - Vector2.ONE * 1.8, Vector2.ONE * 3.6))
		_:
			var demi := 1.5 if DB.CONSTRUCTIONS[type]["accroche"] == "mur" or type in Structures.EN_LIGNE else 0.4
			for k in range(-3, 4):
				_grille.set_point_solid(_case(plan.local(t * Vector3(k * demi / 3.0, 0, 0))))


var _a_retracer := false
## Refait la carte des trajets, une seule fois même si dix pièces tombent ensemble.
func retracer() -> void:
	if plan and multiplayer.is_server() and not _a_retracer:
		_a_retracer = true
		_retracer.call_deferred()


func _retracer() -> void:
	_a_retracer = false
	if not is_inside_tree():        # la partie vient de se fermer
		return
	_tracer_trajets()
	# On vient de bâtir en travers de leur route : ceux-là cherchent un autre chemin
	for c: Citoyen in _corps.values():
		if c.pas < c.chemin.size() and _barre(c):
			c.chemin = PackedVector3Array()
			c.but = {}


func _barre(c: Citoyen) -> bool:
	var a := c.global_position
	for k in range(c.pas, c.chemin.size()):
		var b := c.chemin[k]
		if batiment_a(a) < 0 and batiment_a(b) < 0 and not _voie_libre(a, b):
			return true
		a = b
	return false


## Case libre la plus proche.
func _case_libre(q: Vector2) -> Vector2i:
	var c := _case(q)
	for r in 7:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c + Vector2i(dx, dz)
				if maxi(absi(dx), absi(dz)) == r and _grille.is_in_boundsv(k) and not _grille.is_point_solid(k):
					return k
	return c


## Sol sous un point de la ville. Passé l'enceinte, c'est le relief, qui monte et descend.
func _au_sol(q: Vector2) -> Vector3:
	var p := plan.monde(q, 0.03)
	if not plan.dedans(q):
		p.y = maxf(monde.gen.hauteur(p.x, p.z), -0.9) + 0.03
	return p


## La case libre la plus proche d'où l'on voit p : jamais de l'autre côté d'un mur.
func _case_en_vue(p: Vector3) -> Vector2i:
	var c := _case(plan.local(p))
	var essais := 0
	for r in 5:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c + Vector2i(dx, dz)
				if maxi(absi(dx), absi(dz)) != r or not _grille.is_in_boundsv(k) or _grille.is_point_solid(k):
					continue
				essais += 1
				if _voie_libre(p, _au_sol(Vector2(k) + Vector2(0.5, 0.5))):
					return k
				if essais > 24:
					return _case_libre(plan.local(p))
	return _case_libre(plan.local(p))


var _coupe := false          # le dernier trajet dehors s'arrête avant le but

## `du_mur` : on part de n'importe où, pas du pas d'une porte. `jusqu_au_but` : le but est dehors, pas une porte.
func _dehors(a: Vector3, b: Vector3, du_mur := true, jusqu_au_but := true) -> PackedVector3Array:
	var r := PackedVector3Array()
	var depart := _case_en_vue(a) if du_mur else _case_libre(plan.local(a))
	var fin := _case_en_vue(b) if jusqu_au_but else _case_libre(plan.local(b))
	var cases := _grille.get_id_path(depart, fin, true)
	_coupe = cases.is_empty() or cases[-1] != fin
	var i := 0
	while i < cases.size():
		r.append(_au_sol(Vector2(cases[i]) + Vector2(0.5, 0.5)))
		if i == cases.size() - 1:
			break
		# On coupe tout droit tant que rien ne gêne
		var saut := 1
		for k in [14, 9, 5, 3]:
			if i + k < cases.size() and _ligne_libre(cases[i], cases[i + k]):
				saut = k
				break
		i += saut
	if not _coupe:
		if _voie_libre(r[-1], b):
			r.append(b)
		else:
			_coupe = true
	return r


func _ligne_libre(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	var poids := _grille.get_point_weight_scale(a)
	for k in range(1, n + 1):
		var q := Vector2(a).lerp(Vector2(b), float(k) / n)
		for c in [Vector2i(q.floor()), Vector2i(q.ceil()), Vector2i(floori(q.x), ceili(q.y)), Vector2i(ceili(q.x), floori(q.y))]:
			if _grille.is_point_solid(c) or _grille.get_point_weight_scale(c) > poids:
				return false
	return true


func _reseau(i: int) -> AStar3D:
	if not _chemins.has(i):
		var a := AStar3D.new()
		var t := plan.repere(plan.terrains[i])
		var b := _plans[i]
		for k in b.noeuds.size():
			a.add_point(k, t * b.noeuds[k])
		for l in b.liens:
			a.connect_points(l.x, l.y)
		_chemins[i] = a
	return _chemins[i]


## Trajet complet : sortir du bâtiment, traverser la ville, entrer dans l'autre.
## On part de là où il se trouve vraiment : surpris en route, il n'est plus là où il allait ni d'où il venait.
## Si rien ne mène au but, `vers` devient l'endroit atteignable le plus proche.
func trajet(de: Vector3, vers: Dictionary) -> PackedVector3Array:
	var r := PackedVector3Array()
	var ici := batiment_a(de)
	var la: int = vers["lieu"]
	if la >= 0 and not vers.has("n"):
		var fin := _entree(la, vers["pos"])
		vers["n"] = fin[1].x
		vers["entree"] = fin[0]
	if ici >= 0:
		r.append_array(_par_le_reseau(ici, de, vers["n"] if la == ici else 0))
	if ici != la or ici < 0:
		r.append_array(_dehors(r[-1] if ici >= 0 else de, _reseau(la).get_point_position(0) if la >= 0 else vers["pos"], ici < 0, la < 0))
		if _coupe:
			vers.merge({"lieu": -1, "pos": r[-1] if not r.is_empty() else de, "etat": "repos", "cle": ""}, true)
			vers.erase("porte")
			return r
		if la >= 0:
			r.append_array(_reseau(la).get_point_path(0, vers["n"]))
	if la >= 0:
		if vers.has("entree"):
			r.append(vers["entree"])
		r.append(vers["pos"])
	return r


## Dans un bâtiment : rejoint l'allée ou l'escalier le plus proche sans couper un mur, puis va au point n.
func _par_le_reseau(i: int, de: Vector3, n: int) -> PackedVector3Array:
	var a := _reseau(i)
	var e := _entree(i, de)
	var mieux := PackedVector3Array()
	var court := INF
	for k: int in [e[1].x, e[1].y]:
		var c := a.get_point_path(k, n)
		if c.is_empty():
			continue
		var long := (e[0] as Vector3).distance_to(c[0])
		for q in range(1, c.size()):
			long += c[q].distance_to(c[q - 1])
		if long < court:
			court = long
			mieux = c
	var r := PackedVector3Array([e[0]])
	r.append_array(mieux)
	return r


## [point, liaison] : là où l'on rejoint le réseau d'un bâtiment depuis p, au même étage et sans mur entre les deux.
func _entree(i: int, p: Vector3) -> Array:
	var a := _reseau(i)
	var choix := []
	for l in _plans[i].liens:
		var q := Geometry3D.get_closest_point_to_segment(p, a.get_point_position(l.x), a.get_point_position(l.y))
		choix.append([Vector2(q.x - p.x, q.z - p.z).length() + absf(q.y - p.y) * 6.0, q, l])
	choix.sort_custom(func(x, y): return x[0] < y[0])
	for c: Array in choix.slice(0, 10):
		if _voie_libre(p, c[1]):
			return [c[1], c[2]]
	return [choix[0][1], choix[0][2]]


## Aucun mur entre ces deux points ? À hauteur de tête : on passe au-dessus des meubles et sous les linteaux.
func _voie_libre(a: Vector3, b: Vector3) -> bool:
	if a.distance_squared_to(b) < 0.01:
		return true
	var q := PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.85, b + Vector3.UP * 1.85, 1 | 2)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Chemin d'un garde vers celui qu'il poursuit, même dans une maison.
func piste(c: Entite, e: Entite) -> PackedVector3Array:
	return piste_vers(c, e.global_position)


func piste_vers(c: Entite, p: Vector3) -> PackedVector3Array:
	if _budget <= 0 or not _grille.is_in_boundsv(_case(plan.local(p))) or not _grille.is_in_boundsv(_case(plan.local(c.global_position))):
		return PackedVector3Array()
	_budget -= 1
	# Le but est au sol, même si celui qu'on poursuit a sauté sur un toit ou une caisse
	var but := Vector3(p.x, sol(p) if contient(p) else _au_sol(plan.local(p)).y, p.z)
	return trajet(c.global_position, {"lieu": batiment_a(p), "pos": but})


## Bâtiment qui contient ce point, ou -1.
func batiment_a(p: Vector3) -> int:
	if plan == null or not plan.dedans(plan.local(p)):
		return -1
	for i in plan.terrains.size():
		if etats[i][0] in ["libre", "rien"]:
			continue
		var q := plan.repere(plan.terrains[i]).affine_inverse() * p
		if absf(q.x) < _plans[i].l / 2 and absf(q.z) < _plans[i].p / 2 and q.y < _plans[i].hauteur_totale() + 0.5:
			return i
	return -1


func a_debout(type: String) -> bool:
	return range(plan.terrains.size()).any(func(i: int): return plan.terrains[i]["type"] == type and etats[i][0] == "habitee")


## Devant la porte de l'infirmerie, côté rue : c'est là qu'on soignera les animaux.
func devant_infirmerie() -> Vector3:
	for i in plan.terrains.size():
		if plan.terrains[i]["type"] == "infirmerie" and etats[i][0] == "habitee":
			var q := plan.repere(plan.terrains[i]) * Vector3(_plans[i].porte.x, 0, _plans[i].p / 2 + 3.0)
			return plan.monde(Vector2(_case_libre(plan.local(q))) + Vector2(0.5, 0.5), 0.03)
	return plan.centre


## Là où se réveille un joueur tombé en ville : devant l'infirmerie, ou sur la place.
## Celui que la ville tient pour ennemi se réveille dehors, à l'écart d'une porte.
func reveil(j: Joueur) -> Vector3:
	if ennemi_public(j):
		var g: Dictionary = plan.portes.pick_random()
		var p := plan.monde((g["pos"] as Vector2) + Vector2(sin(g["rot"]), cos(g["rot"])) * 45.0)
		p.y = maxf(monde.gen.hauteur(p.x, p.z), 0.0)
		return p
	if a_debout("infirmerie"):
		return devant_infirmerie()
	return plan.monde(Vector2(_case_libre(Vector2(0, 8))) + Vector2(0.5, 0.5), 0.03)


## Une maison habitée protège du froid.
func abri(p: Vector3) -> bool:
	var i := batiment_a(p)
	return (i >= 0 and etats[i][0] == "habitee") or prison.dans_cellule(p)


func sol(p: Vector3) -> float:
	var i := batiment_a(p)
	if i < 0:
		return plan.centre.y + 0.03
	var e := clampi(floori((p.y - plan.centre.y + 0.6) / _plans[i].haut), 0, _plans[i].etages - 1)
	return plan.centre.y + _plans[i].y_etage(e)


func contient(p: Vector3, marge := 0.0) -> bool:
	return plan != null and plan.dedans(plan.local(p), -marge)


# ============================================================ Population (hôte)

func demarrer(sauvegarde: Dictionary) -> void:
	chantiers.importer(sauvegarde.get("chantiers", {}))
	if sauvegarde.is_empty() and plan.modele == "fondee":
		societe.fonder_vide(monde.ciel.jour, monde.ciel.heure)
	elif sauvegarde.is_empty():
		societe.fonder(monde.gen.graine, monde.ciel.jour, monde.ciel.heure)
	else:
		societe.importer(sauvegarde["societe"])
		ennemis = sauvegarde.get("ennemis", {})
		societe.installer_marchands(monde.ciel.jour)
	societe.agrandir_reserves(plan.terrains)
	societe.mettre_en_vente()
	for i in societe.lots.size():
		_changer_lot(i)
	_enterrer.rpc(societe.tombes)
	prison.demarrer(sauvegarde.get("prison", {}))
	var cibles := {"legumes": 260, "pain": 40, "baies": 40, "viande_cuite": 15, "viande_crue": 15, "bois": 110, "pierre": 80, "ferraille": 45, "minerai_fer": 20, "fibre": 30}
	for t: Dictionary in [Societe.ATELIER, Societe.IMPORTS]:
		for o: String in t:
			cibles[o] = t[o][0]
	retracer()
	mairie.maj()
	var arrivages := {}
	for g: String in ["auberge"] + societe.comptoirs:
		var a := Boutiques.arrivage(g, plan.id, plan.faction, plan.modele == "ville")
		for o: String in a:
			arrivages[o] = maxi(arrivages.get(o, 0), a[o])
	for o: String in arrivages:
		cibles[o] = cibles.get(o, 0) + arrivages[o]
	monde.commerce.creer_marche(plan.id, "Marché de " + societe.nom, cibles, repere_boutique() if enclos != Vector3.INF else null, self, arrivages)


func exporter() -> Dictionary:
	for id: int in _corps:
		if societe.gens.has(id):
			societe.gens[id]["pv"] = _corps[id].pv
	return {"societe": societe.exporter(), "ennemis": ennemis, "chantiers": chantiers.exporter(), "prison": prison.exporter()}


func _incarner(id: int) -> Citoyen:
	var g: Dictionary = societe.qui(id)
	var c := monde.entites.creer("citoyen", {"ville": plan.id, "id": id, "nom": g["nom"], "metier": g["metier"], "comptoir": g.get("comptoir", -1), "titre": societe.metier_de(g), "apparence": g["apparence"], "taille": Societe.taille_de(g), "arme": Nations.arme(societe.armement, id)}, plan.monde(Vector2(0, 8), 0.05)) as Citoyen
	_corps[id] = c
	c.set_physics_process(_eveillee)
	return c


## Les habitants apparaissent quand un joueur approche, et redeviennent de simples fiches quand il s'éloigne.
func _reveiller() -> void:
	var proche := monde.joueur_proche(plan.centre, PRESENCE)
	if proche != _presente:
		_presente = proche
		_file.clear()
		if proche:
			_file = (societe.gens.keys() + societe.enfants.keys()).filter(func(id): return not _corps.has(id) and societe.visible_en_ville(id))
		else:
			for id: int in _corps:
				if societe.gens.has(id):
					societe.gens[id]["pv"] = _corps[id].pv
				monde.entites.retirer(_corps[id].eid)
			_corps.clear()
			_places.clear()


func _faire_venir(nb: int) -> void:
	while nb > 0 and not _file.is_empty():
		var id: int = _file.pop_back()
		if societe.visible_en_ville(id) and not _corps.has(id):
			_placer(_incarner(id))
			nb -= 1


func _changer_lot(i: int) -> void:
	var l: Dictionary = societe.lots[i]
	var avance: float = snappedf(l["avance"], 0.25) if l["etat"] == "chantier" else 1.0
	if etats[i] != [l["etat"], avance]:
		_lot.rpc(i, l["etat"], avance, [l["maitre"], l["nom"], l.get("texte", "")] if l["etat"] == "vendue" else [])


@rpc("authority", "call_local", "reliable")
func _lot(i: int, etat: String, avance: float, maitre := []) -> void:
	if plan == null or etats[i] == [etat, avance]:
		return
	maitres.erase(i)
	if not maitre.is_empty():
		maitres[i] = maitre
	var avant: String = etats[i][0]
	etats[i] = [etat, avance]
	if avant != etat:
		_reperer_reserves()
		if plan.terrains[i]["type"] == "infirmerie" and etat == "habitee" and monde.charge:
			monde.elevage.ajouter_soigneur(plan.id, "l'infirmerie", devant_infirmerie())
		if etat == "rien":
			_chemins.erase(i)
	if dressee == 2 or _batis[i]:
		_poser(i)


func _heure_abs() -> float:
	return monde.ciel.jour * 24.0 + monde.ciel.heure


func _physics_process(delta: float) -> void:
	if not monde.charge or plan == null:
		return
	if _pres:
		_t_porte -= delta
		if _t_porte <= 0.0:
			_t_porte = 0.15
			_ouvrir_devant()
		_battre_portes(delta)
	_t_pres -= delta
	if _t_pres <= 0.0:
		_t_pres = 0.5
		_pres = monde.joueur_proche(plan.centre, VUE + 60.0)
		if dressee == 0 and monde.joueur_proche(plan.centre, APPROCHE):
			dresser()
	if not multiplayer.is_server():
		return
	if not _file.is_empty():
		_faire_venir(3)
	_budget = TRAJETS
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var avant := societe.fait
	societe.avancer(monde.ciel.jour, monde.ciel.heure)
	if societe.fait != avant:
		for i: int in coffres:
			monde.actions.conteneur_change("v:%s:%d" % [plan.id, i])
	_reveiller()
	mairie.battement(1.0)
	prison.battement()
	_suivre_champs(int(societe.fait - avant))
	_appliquer()
	monde.blobage.peupler(self)
	if plan.vend_des_betes():
		monde.commerce.montrer_betes(plan.id, repere_parc(), _presente and dressee == 2)
	var proche := monde.joueur_proche(plan.centre, VUE)
	if proche != _eveillee:
		_eveillee = proche
		if proche:
			_placer_tous()
		for c: Citoyen in _corps.values():
			c.set_physics_process(proche or c.assomme > 0.0)
	if _eveillee:
		_monter_la_garde()
		_reconnaitre()
	# Quand la faim menace, la ville paie les vivres presque le double
	var besoins: Dictionary = monde.commerce.marches[plan.id]["besoins"]
	if societe.jours_de_vivres() < 3.0 and not besoins.has("legumes"):
		for o in ["legumes", "viande_cuite", "pain", "baies"]:
			besoins[o] = {"facteur": 1.8, "fin": monde.ciel.jour + 1, "texte": "La ville a faim : les vivres sont payés presque le double."}


## Un habitant sauvé par un joueur le salue quand il passe, une fois par jour.
func _reconnaitre() -> void:
	for j in monde.entites.joueurs():
		if not contient(j.global_position) or ennemi_public(j):
			continue
		for id: int in _corps:
			var g: Dictionary = societe.gens.get(id, {})
			if g.get("sauve_par", "") != j.ident or g.get("salue", -1) == monde.ciel.jour:
				continue
			var c: Citoyen = _corps[id]
			if c.mort or c.sort != "routine" or c.etat in ["dort", "assis"] or c.global_position.distance_to(j.global_position) > 9.0:
				continue
			g["salue"] = monde.ciel.jour
			c.ecouter(j)
			monde.entites.montrer_action(c, "salut")
			monde.actions.prevenir(j, "%s te reconnaît et te salue." % c.nom)


## Répercute à l'écran ce que la simulation a changé.
func _appliquer() -> void:
	for i: int in societe.changes:
		_changer_lot(i)
	societe.changes.clear()
	for id: int in societe.arrives:
		if _presente and societe.enfants.has(id) and not _corps.has(id):
			_placer(_incarner(id))
		elif _presente and societe.gens.has(id) and not _corps.has(id):
			var c := _incarner(id)
			var g: Dictionary = plan.portes.pick_random()
			var q: Vector2 = g["pos"] + (g["pos"] as Vector2).normalized() * 9.0
			c.placer(_au_sol(q))
			c.sort = "arrivee"
	societe.arrives.clear()
	for p: Array in societe.partants:
		var c: Citoyen = _corps.get(p[0])
		if c == null:
			continue
		_corps.erase(p[0])
		_liberer(c)
		if p[1] == "depart" and _eveillee:
			c.sort = "depart"
			c.but = {}
		else:
			monde.entites.retirer(c.eid)
	if not societe.partants.is_empty():
		_enterrer.rpc(societe.tombes)
	societe.partants.clear()
	for id: int in societe.grandis:       # un jour de plus, quelques centimètres aussi
		if _corps.has(id) and not societe.qui(id).is_empty():
			var ancien: Citoyen = _corps[id]
			_liberer(ancien)
			_placer(_incarner(id))
			monde.entites.retirer(ancien.eid)
	societe.grandis.clear()
	for id: int in _corps:
		var g: Dictionary = societe.qui(id)
		if g.is_empty():
			continue
		var c: Citoyen = _corps[id]
		if c.metier != g["metier"]:
			var vers_garde: bool = (c.metier == "garde") != (g["metier"] == "garde")
			c.metier = g["metier"]
			if vers_garde:      # la tenue change : on recrée le personnage au même endroit
				var p := c.global_position
				var ancien := c.eid
				_liberer(c)
				var neuf := _incarner(id)
				neuf.placer(p, c.rotation.y)
				neuf.lieu = c.lieu
				monde.entites.retirer(ancien)
			else:
				_titre.rpc(c.eid, g["metier"], societe.metier_de(g), g.get("comptoir", -1))
		elif c.donnees.get("comptoir", -1) != g.get("comptoir", -1):
			_titre.rpc(c.eid, g["metier"], societe.metier_de(g), g.get("comptoir", -1))
			c.but = {}
			c.attente = 0.0


@rpc("authority", "call_local", "reliable")
func _titre(eid: int, metier: String, titre: String, comptoir := -1) -> void:
	var c = monde.entites.liste.get(eid)
	if c is Citoyen:
		c.metier = metier
		c.donnees["metier"] = metier
		c.donnees["comptoir"] = comptoir
		c.maj_titre(titre)


func _placer_tous() -> void:
	_places.clear()
	for c: Citoyen in _corps.values():
		_placer(c)


func _placer(c: Citoyen) -> void:
	if not c.mort and c.assomme <= 0.0 and c.sort != "combat":
		c.sort = "routine"
		var b := _choisir(c)
		if not b.is_empty():
			_reserver(c, b)
			c.placer_au_but(b)


var _t_pres := 0.0


# --- Où va chacun ---

## Ce que fait un habitant à cette heure : dort, travaille, mange ou se promène.
func activite(c: Citoyen) -> String:
	if c.id == prison.gardien:
		return "travail"
	var g: Dictionary = societe.qui(c.id)
	if g["metier"] == "enfant":
		var hc := fposmod(monde.ciel.heure + (c.id * 37 % 100) / 200.0, 24.0)
		if hc < 7.2 or hc > 20.6:
			return "dort"
		return "travail" if hc > 8.5 and hc < 16.0 and a_debout("ecole") else "loisir"
	if g.get("refus", -1) == monde.ciel.jour:          # il boude : personne ne le fera travailler aujourd'hui
		return "loisir" if monde.ciel.heure > 7.0 and monde.ciel.heure < 22.0 else "dort"
	var h := fposmod(monde.ciel.heure + (c.id * 37 % 100) / 100.0 * 1.2 - 0.6, 24.0)
	if g["metier"] == "garde" and c.id % 2 == 0:       # la moitié des gardes veille la nuit
		if h > 19.0 or h < 7.5:
			return "travail"
		return "dort" if h < 15.0 else "loisir"
	if g["metier"] == "aubergiste":           # il reçoit tard le soir, et sert le petit déjeuner
		return "dort" if h > 1.5 and h < 5.0 else "travail"
	if h < 6.3 or h > 22.0:
		return "dort"
	if g["metier"] == "marchand":             # les étals restent ouverts toute la journée
		return "travail" if h > 7.0 and h < 20.5 else "loisir"
	if (h > 7.3 and h < 12.0) or (h > 13.6 and h < 18.2):
		# Chacun son tour, on fait une course en ville : les rues ne sont jamais vides
		if not g["metier"] in ["garde", "marchand", "boulanger", "soignant"] and (c.id * 7 + int(h * 1.5)) % 4 == 0:
			return "loisir"
		return "travail"
	return "loisir"


func decider(c: Citoyen) -> void:
	if c.sort == "depart":
		if c.but.is_empty():
			if _budget <= 0:
				return
			_budget -= 1
			var g: Dictionary = plan.portes.pick_random()
			var fin := {"lieu": -1, "pos": _au_sol(g["pos"] + (g["pos"] as Vector2).normalized() * 12.0), "rot": 0.0, "etat": "repos"}
			c.aller(fin, trajet(c.global_position, fin))
		elif c.pas >= c.chemin.size():
			monde.entites.retirer(c.eid)
		return
	if c.sort == "verifie":
		_inspecter(c)
		return
	if societe.qui(c.id).is_empty():
		return
	var fuit := c.sort == "fuite"
	var a := "dort" if fuit else activite(c)
	var en_route := c.pas < c.chemin.size()
	if fuit and c.but.get("refuge", false):
		if not en_route and c.attente <= 0.0:
			c.sort = "routine"
		return
	if c.but.get("activite", "") == a and (en_route or c.attente > 0.0) and not fuit and c.sort != "arrivee":
		return
	if _budget <= 0:
		c._penser = 0.1
		return
	var b := _choisir(c, a)
	if b.is_empty():
		c.attente = 5.0
		return
	if fuit:
		b["refuge"] = true
		b["duree"] = 45.0
		if b["etat"] == "dort":
			b["etat"] = "repos"
			b["pos"] = _point_du_noeud(b)
	elif c.sort == "arrivee":
		c.sort = "routine"
	if b.get("cle", "") != "" and b.get("cle") == c.but.get("cle", "-"):
		c.attente = 25.0
		c.but["activite"] = a
		return
	_budget -= 1
	_reserver(c, b)
	if c.etat in ["dort", "assis"]:
		lever(c)
	c.aller(b, trajet(c.global_position, b), fuit or (c.enfant() and a == "loisir" and randf() < 0.6))


## Il se lève, au pied de son lit ou de sa chaise.
func lever(c: Citoyen) -> void:
	var p := c.global_position
	p.y = sol(p)
	var i := batiment_a(p)
	if i >= 0 and c.etat == "dort":
		p = _entree(i, p)[0]
	c.placer(p, c.rotation.y)
	c.etat = "repos"


func _point_du_noeud(b: Dictionary) -> Vector3:
	return _reseau(b["lieu"]).get_point_position(b["n"])


## Après un combat, il retrouve son chemin d'où qu'il soit.
func reprendre(c: Citoyen) -> void:
	c.lieu = batiment_a(c.global_position)
	_liberer(c)
	c.but = {}
	c.chemin = PackedVector3Array()


## Numéro de celui qui occupe une place : un blob n'a pas le même registre que les habitants.
static func numero(e: Entite) -> int:
	return e.id if e is Citoyen else -e.eid


func _liberer(c: Entite) -> void:
	for k in _places.keys():
		if _places[k] == numero(c):
			_places.erase(k)


func _reserver(c: Entite, b: Dictionary) -> void:
	_liberer(c)
	if b.get("cle", "") != "":
		_places[b["cle"]] = numero(c)


func _choisir(c: Citoyen, a := "") -> Dictionary:
	if a == "":
		a = activite(c)
	var g: Dictionary = societe.qui(c.id)
	var b := {}
	match a:
		"dort":
			if g["logis"] >= 0 and not verrous.has(g["logis"]):
				b = _lit(g["logis"], g["lit"])
			if b.is_empty():
				b = _dans("taverne", ["assis", "debout"], c)
		"travail":
			b = _au_travail(c, g["metier"]) if g["metier"] != "enfant" else _dans("ecole", ["assis"], c)
		_:
			var r := randf() + (0.6 if c.enfant() else 0.0)      # les petits jouent dehors
			if r < 0.35:
				b = _dans("taverne", ["assis", "assis", "debout"], c)
			elif r < 0.5 and g["logis"] >= 0:
				b = _dans_lieu(g["logis"], ["assis", "debout", "travail"], c)
			elif r < 0.56:
				b = _dans("chapelle", ["assis"], c)
			elif r < 0.6:
				b = _dans("mairie", ["assis", "debout"], c)
	if b.is_empty():
		b = _sur_la_place(c)
	b["activite"] = a
	return b


func _but(i: int, k: int) -> Dictionary:
	var p: Dictionary = _plans[i].places[k]
	var t := plan.repere(plan.terrains[i])
	return {"lieu": i, "n": p["n"], "pos": t * (p["pos"] as Vector3), "rot": p["rot"] + plan.terrains[i]["rot"], "cle": "%d:%d" % [i, k],
		"etat": {"lit": "dort", "assis": "assis", "travail": "travaille"}.get(p["genre"], "repos"), "duree": 40.0}


func _lit(i: int, n: int) -> Dictionary:
	for k in _plans[i].places.size():
		if _plans[i].places[k]["genre"] == "lit":
			if n == 0:
				return _but(i, k)
			n -= 1
	return {}


func _dans(type: String, genres: Array, c: Entite) -> Dictionary:
	for i in plan.terrains.size():
		if plan.terrains[i]["type"] == type:
			var b := _dans_lieu(i, genres, c)
			if not b.is_empty():
				return b
	return {}


func _dans_lieu(i: int, genres: Array, c: Entite) -> Dictionary:
	if etats[i][0] != "habitee" or verrous.has(i):
		return {}
	var choix := []
	for k in _plans[i].places.size():
		var p: Dictionary = _plans[i].places[k]
		if p["genre"] in genres and p["pos"].y < 1.0 and _places.get("%d:%d" % [i, k], numero(c)) == numero(c):
			choix.append(k)
	return {} if choix.is_empty() else _but(i, choix.pick_random())


func _point(q: Vector2, rot: float, etat := "travaille", duree := 30.0) -> Dictionary:
	var k := _case(q)
	if _grille.is_in_boundsv(k) and _grille.is_point_solid(k):      # on a bâti ici depuis
		q = Vector2(_case_libre(q)) + Vector2(0.5, 0.5)
	return {"lieu": -1, "pos": _au_sol(q), "rot": rot, "etat": etat, "duree": duree}


## Où travaille cet habitant ou ce blob : à son poste, puis à la réserve avec ce qu'il a récolté.
func _au_travail(c: Entite, metier: String) -> Dictionary:
	var ou: String = Societe.METIERS[metier][2]
	var fait: Dictionary = c.but if c is Citoyen else c.but_ville
	if fait.get("rapporte", false) and randf() < 0.7:
		var l := _livraison(c)
		if not l.is_empty():
			return l
	if metier == "fermier" and fait.get("puise", "") != "" and plan.cles.has(fait["puise"]):       # de la cuve au champ
		return _au_champ(fait["puise"]).merged({"porte": "porte_eau"})
	if metier == "marchand" and c is Blob:
		var k := _comptoir_blob(c)
		var e: Dictionary = plan.boutiques()[k] if k >= 0 else {}
		return _point(e["pos"], e["rot"], "repos", 90.0) if k >= 0 else _point(plan.groupes[c.eid % plan.groupes.size()], randf() * TAU, "repos")
	var dehors := poste_dehors(c.id if c is Citoyen else c.eid, ou)
	if not dehors.is_empty():
		return dehors
	var b := _dans(ou, ["travail"], c)
	return b if not b.is_empty() else _dans(ou, ["debout", "assis", "soin"], c)


## Le commerce que tient un blob : le premier que n'occupe aucun habitant, dans l'ordre d'arrivée des blobs. -1 : tous pris.
func _comptoir_blob(b: Blob) -> int:
	var pris := societe.gens.values().map(func(g): return g.get("comptoir", -1))
	var libres := range(plan.boutiques().size()).filter(func(k): return not k in pris)
	var eux := monde.entites.de_genre("blob").filter(func(x): return x.cite == plan.id and x.tache == "marchand").map(func(x): return x.eid)
	eux.sort()
	var rang := eux.find(b.eid)
	return libres[rang] if rang >= 0 and rang < libres.size() else -1


## Le commerce que tient ce blob en ce moment, ou "".
func commerce_du_blob(b: Blob) -> String:
	if plan == null or b.cite != plan.id or b.tache != "marchand":
		return ""
	for x: Dictionary in plan.boutiques():
		if plan.local(b.global_position).distance_to(x["pos"]) < 1.0:
			return x["genre"]
	return ""


## Le poste de ceux qui travaillent dehors, habitants ou blobs. Rien pour ceux qui travaillent dans un bâtiment.
func poste_dehors(id: int, ou: String) -> Dictionary:
	match ou:
		"champs":
			if plan.champs.is_empty():        # sans champ, on cherche des baies et des racines le long de l'enceinte
				return _point(Vector2.from_angle(randf() * TAU) * randf_range(26.0, 34.0), randf() * TAU)
			var ouvrage := societe.champs_a_travailler() if societe.proprietaire != "" else []
			if ouvrage.is_empty():
				return _au_champ(plan.cles[id % plan.cles.size()])
			var cle: String = ouvrage[id % ouvrage.size()]
			if societe.cultures[cle]["phase"] == "pousse":       # il a soif : on passe d'abord par la cuve
				var source := plan.citernes[id % plan.citernes.size()] + Vector2(0, 2.0).rotated(randf_range(-1.2, 1.2)) if not plan.citernes.is_empty() else Vector2(4, 4.2)
				var b := _point(source, PI, "travaille", 5.0)
				b["puise"] = cle
				return b
			return _au_champ(cle)
		"halle":
			var k: int = societe.gens.get(id, {}).get("comptoir", -1)
			if k < 0 or k >= plan.boutiques().size():
				return _point(plan.groupes[id % plan.groupes.size()], randf() * TAU, "repos")
			var e := plan.boutiques()[k]
			return _point(e["pos"], e["rot"], "repos", 90.0)
		"caserne":
			if id == prison.gardien:
				return prison.poste()
			var poste := id / 2 % 9
			if poste < 6:
				var p: Dictionary = plan.portes[poste % plan.portes.size()]
				var lateral := Vector2(cos(p["rot"]), -sin(p["rot"])) * (2.3 if poste < 3 else -2.3)
				var b := _point(p["pos"] + lateral - (p["pos"] as Vector2).normalized() * 0.5, p["rot"], "repos", 60.0)
				if randf() < (0.4 if monde.ciel.nuit() else 0.75):      # la nuit, les portes sont moins gardées
					return b
			# Ronde le long des rues
			return _point(plan.rondes.pick_random() + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)), randf() * TAU, "repos", 6.0)
		"chantier":
			for i in plan.terrains.size():
				if etats[i][0] == "chantier":
					var t := plan.repere(plan.terrains[i])
					return _point(plan.local(t * Vector3(randf_range(-0.4, 0.4) * plan.terrains[i]["l"], 0, plan.terrains[i]["p"] / 2 + 2.0)), plan.terrains[i]["rot"] + PI)
			return _point(plan.postes["chantier"] + Vector2(randf_range(-2, 2), 0), PI).merged({"rapporte": true})
		"bois":
			return _point(plan.postes["bois"] + Vector2(randf_range(-2.0, 1.5), 0), 0.0).merged({"rapporte": true})
		"epaves":
			return _rapporter(plan.postes["epaves"][id % plan.postes["epaves"].size()] + Vector2(randf_range(-0.5, 0.5), 0), PI / 2 * (1 if id % 3 != 1 else -1))
	return {}


## Le récolteur avance avec les rangs : là où il est, il y a quelque chose à faire.
func _au_champ(cle: String) -> Dictionary:
	var r := plan.champs[plan.cles.find(cle)].grow(-1.0)
	var c: Dictionary = societe.cultures.get(cle, {})
	var z := randf_range(r.position.y, r.end.y)
	if societe.proprietaire != "" and c.get("phase", "pousse") != "pousse":
		z = clampf(lerpf(r.position.y, r.end.y, c["avance"]) + randf_range(-0.8, 1.2), r.position.y, r.end.y)
	var b := _point(Vector2(randf_range(r.position.x, r.end.x), z), randf() * TAU)
	b["rapporte"] = c.get("phase", "") == "recolte"
	return b


func _rapporter(q: Vector2, rot: float) -> Dictionary:
	return _point(q, rot).merged({"rapporte": true})


## Le chemin d'une réserve, sa hotte sur le dos.
func _livraison(c: Entite) -> Dictionary:
	var b := _dans("entrepot", ["reserve"], c)
	if b.is_empty() and not plan.reserves.is_empty():
		b = _point(plan.reserves.pick_random() + Vector2.from_angle(randf() * TAU) * 1.3, 0.0, "repos")
	if not b.is_empty():
		b["porte"] = "porte"
		b["duree"] = 3.0
		b["cle"] = ""
	return b


## Un lit pour ce blob, s'il en reste une fois tous les habitants couchés ; sinon une place près du feu.
func couche(b: Blob) -> Dictionary:
	var deja: Array = _couches.get(b.eid, [])
	if not deja.is_empty() and (not societe.habitable(deja[0]) or deja[1] in societe._lits_pris(deja[0])):
		deja = []
	if deja.is_empty():
		_couches.erase(b.eid)
		for eid: int in _couches.keys():
			var x = monde.entites.liste.get(eid)
			if not x is Blob or x.cite != plan.id:
				_couches.erase(eid)
		deja = societe.lit_vide(_couches.values())
	if not deja.is_empty():
		var lit := _lit(deja[0], deja[1])
		if not lit.is_empty():
			_couches[b.eid] = deja
			return lit
	return _point(plan.groupes[b.eid % plan.groupes.size()] + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5)), 0.0, "dort")


## Petits groupes qui bavardent sur la place et le long de la grand-rue.
func _sur_la_place(c: Citoyen) -> Dictionary:
	var groupes := plan.groupes
	for essai in 8:
		var k := randi() % groupes.size()
		var s := randi() % 4
		var cle := "g%d:%d" % [k, s]
		if _places.has(cle):
			continue
		var a := s * TAU / 4 + k
		var b := _point(groupes[k] + Vector2(sin(a), cos(a)) * 0.85, a + PI, "repos", 25.0)
		b["cle"] = cle
		return b
	if plan.modele == "fondee":
		return _point(Vector2.from_angle(randf() * TAU) * randf_range(5.0, 9.0), randf() * TAU, "repos", 12.0)
	return _point(Vector2(randf_range(-15, 15), randf_range(-11, -4)), randf() * TAU, "repos", 12.0)


# ============================================================ Portes

## Une porte s'ouvre toute seule devant un habitant, et se referme derrière lui.
func _ouvrir_devant() -> void:
	for i in portes.size():
		if portes[i]:
			portes[i]["passage"] = false
	for e: Entite in monde.entites.liste.values():
		if (e is Citoyen and e.ville == self and not e.mort or e is Blob and e.ordre in ["blober", "flane"]) and e.is_physics_processing() and e.etat in ["marche", "course", "porte", "porte_eau"]:
			for i in portes.size():
				if portes[i] and not verrous.has(i) and e.global_position.distance_squared_to(portes[i]["centre"]) < 3.2:
					if portes[i]["angle"] == 0.0 and not portes[i]["passage"]:
						portes[i]["cote"] = Batiment.cote_libre(portes[i], e.global_position)
					portes[i]["passage"] = true


func _battre_portes(delta: float) -> void:
	for p in portes:
		if p == null:
			continue
		var voulu := 1.0 if p["ouverte"] or p.get("passage", false) else 0.0
		if absf(p["angle"] - voulu) < 0.001:
			continue
		p["angle"] = move_toward(p["angle"], voulu, delta * 2.6)
		Batiment.tourner(p)


## La porte s'ouvre à l'opposé de celui qui la pousse.
func basculer_porte(i: int, qui: Vector3) -> void:
	if i >= 0 and i < portes.size() and portes[i]:
		_porte_ouverte.rpc(i, not portes[i]["ouverte"], Batiment.cote_libre(portes[i], qui))


## Ferme une maison à clé, ou la rouvre. Appelé chez tout le monde.
func verrouiller(i: int, oui: bool) -> void:
	if not oui:
		verrous.erase(i)
	elif i < portes.size() and portes[i]:
		verrous[i] = true
		portes[i]["ouverte"] = false
		portes[i]["passage"] = false
		Sons.jouer("porte", portes[i]["centre"])


func forcer_porte(i: int, qui: Vector3) -> void:
	if i >= 0 and i < portes.size() and portes[i] and not portes[i]["ouverte"]:
		_porte_ouverte.rpc(i, true, Batiment.cote_libre(portes[i], qui))


@rpc("authority", "call_local", "reliable")
func _porte_ouverte(i: int, ouverte: bool, cote: float) -> void:
	if plan and portes[i]:
		portes[i]["ouverte"] = ouverte
		if ouverte and portes[i]["angle"] == 0.0:
			portes[i]["cote"] = cote
		Sons.jouer("porte", portes[i]["centre"])


# ============================================================ Ce que le joueur peut faire

## Cible proche du joueur : réserves de la ville ou registre. Tourne chez le joueur, pour l'affichage.
func cible(p: Vector3, dir: Vector3) -> Dictionary:
	if not contient(p):
		return {}
	var meilleur := {}
	var note := 2.0
	for i: int in coffres:
		var v: Vector3 = coffres[i] - p
		if v.length() < note and absf(v.y) < 2.0 and (v.length() < 0.7 or dir.angle_to(-_sens_reserve(i)) < 1.4 or (dir.angle_to(v) < 0.7 and v.length() < 1.6)):
			note = v.length()
			meilleur = {"genre": "conteneur", "id": "v:%s:%d" % [plan.id, i], "texte": "Ouvrir la réserve : " + ("vivres" if i < 3 else "matériaux")}
	if meilleur.is_empty():
		var i := chantiers.a_cote(p)
		if i >= 0:
			meilleur = {"genre": "chantier", "id": "%s:%d" % [plan.id, i], "maintenir": 2.2,
				"texte": "Aider au chantier : %s (%d %%)" % [plan.terrains[i]["nom"].to_lower(), roundi(etats[i][1] * 100)]}
	if registre.distance_to(p) < note:
		meilleur = {"genre": "registre", "id": plan.id, "texte": "Lire le registre de la ville"}
	if coffre_mairie.distance_to(p) < 1.7:
		meilleur = {"genre": "coffre_ville", "id": plan.id, "texte": "Ouvrir le coffre de la ville"}
	for b in bureaux:
		if b.distance_to(p) < 1.6:
			meilleur = {"genre": "registre", "id": plan.id, "texte": "Bureau de la mairie : diriger la ville"}
	if meilleur.is_empty():
		for i: int in maitres:
			if monde.local and maitres[i][0] == monde.local.ident and _devant_panneau(i, p):
				return {"genre": "ecriteau", "id": "%s:%d" % [plan.id, i], "texte": "Écrire sur ton panneau"}
		for i in etats.size():
			if etats[i][0] == "vente" and _devant_maison(i, p):
				return {"genre": "maison", "id": "%s:%d" % [plan.id, i], "maintenir": 1.2, "texte": "Maintenir pour acheter cette maison : %d %s" % [prix_maison(i), DB.MONNAIE]}
	return meilleur


func _sens_reserve(i: int) -> Vector3:
	if i < plan.reserves.size():
		return Basis(Vector3.UP, plan.angle()) * Vector3.BACK
	for t in plan.terrains:
		if t["type"] == "entrepot":
			return Basis(Vector3.UP, t["rot"]) * Vector3.BACK
	return Vector3.BACK


func stock(objet: String) -> int:
	return societe.stock(objet)


func deposer(objet: String, n: int) -> int:
	return societe.deposer(objet, n)


func prelever(objet: String, n: int) -> int:
	return societe.prelever(objet, n)


## Ce qui empêche ce joueur de poser une pièce ici, ou "". Seuls le maître des lieux et ses compagnons bâtissent en ville.
## Tourne aussi chez l'invité, qui ne sait pas à qui est la ville : l'hôte tranchera.
func empeche_piece(type: String, t: Transform3D, p: Vector3, j: Joueur) -> String:
	if plan == null or not contient(p, 2.0):
		return ""
	if plan.prison.has_area() and plan.prison.grow(2.0).has_point(plan.local(p)):
		return "Laisse la prison dégagée."
	var ici := batiment_a(p)
	if maitres.has(ici):
		if maitres[ici][0] != j.ident:
			return "Cette maison est à %s." % maitres[ici][1]
		if not DB.PETITES.has(type):
			return "Dans une maison de ville, il n'y a de place que pour les petites structures : %s." % ", ".join(DB.PETITES.keys().map(func(x): return DB.CONSTRUCTIONS[x]["nom"].to_lower()))
		return _plans[ici].empeche_meuble(plan.repere(plan.terrains[ici]).affine_inverse() * t, DB.PETITES[type])
	if societe and not est_chez_lui(j):
		return "On ne bâtit pas dans une ville qui n'est pas à toi. Achète une maison à vendre, ou la ville entière."
	var q := plan.local(p)
	for i in plan.terrains.size():
		if etats[i][0] in ["rien", "libre"]:
			continue
		var r := plan._emprise(plan.terrains[i])
		if PlanVille.seuil(r, plan.terrains[i]["rot"]).has_point(q):
			return "Tu boucherais la porte d'un bâtiment."
	for g in plan.portes:
		if g["pos"].distance_to(q) < plan.ouverture / 2:
			return "Laisse la porte de la ville libre."
	if plan.modele != "fondee" and (Rect2(plan.enclos - Vector2.ONE * 3.2, Vector2.ONE * 6.4).has_point(q) or (plan.vend_des_betes() and Rect2(plan.parc - Boutiques.PARC / 2, Boutiques.PARC).grow(1.2).has_point(q))):
		return "Laisse la place aux marchands."
	return ""


# ============================================================ Maisons achetées par les joueurs

func prix_maison(i: int) -> int:
	return roundi((1000 if plan.terrains[i]["type"] == "maison" else 600) * (0.75 if plan.modele == "village" else 1.0) / 10.0) * 10


## Devant la porte ou à l'intérieur.
func _devant_maison(i: int, p: Vector3) -> bool:
	var q := plan.repere(plan.terrains[i]).affine_inverse() * p
	var b := _plans[i]
	return absf(q.y) < b.hauteur_totale() and ((absf(q.x) < b.l / 2 and absf(q.z) < b.p / 2) or Vector2(q.x - b.porte.x, q.z - b.p / 2).length() < 2.6)


## Numéro de la maison de ce joueur où se trouve ce point, ou -1.
func maison_de(j: Joueur, p: Vector3) -> int:
	var i := batiment_a(p) if not maitres.is_empty() else -1
	return i if maitres.has(i) and maitres[i][0] == j.ident else -1


## Dans sa maison, un petit meuble se range tout seul d'aplomb, contre les murs s'il le faut.
func caler(i: int, type: String, t: Transform3D) -> Transform3D:
	var repere := plan.repere(plan.terrains[i])
	return repere * _plans[i].caler(repere.affine_inverse() * t, DB.PETITES[type])


## Hôte : un joueur achète une maison à vendre.
func acheter_maison(j: Joueur, i: int) -> void:
	if plan == null or i < 0 or i >= etats.size() or etats[i][0] != "vente" or not _devant_maison(i, j.global_position):
		return
	var a := monde.actions
	var prix := prix_maison(i)
	if ennemi_public(j) or monde.factions.hostile(j.ident, societe.faction):
		a.prevenir(j, "On ne vend pas de maison à un ennemi de la ville.")
		return
	if j.fiche["argent"] < prix:
		a.prevenir(j, "Il te manque %d %s pour acheter cette maison." % [prix - j.fiche["argent"], DB.MONNAIE])
		return
	monde.commerce._payer(j, -prix)
	societe.tresor += prix
	societe.lots[i].merge({"etat": "vendue", "maitre": j.ident, "nom": j.nom}, true)
	societe.noter(monde.ciel.jour, "%s achète une maison en ville." % j.nom)
	_changer_lot(i)
	Sons.jouer("achat", j.global_position)
	a.prevenir(j, "La maison est à toi ! Elle est vide : pose un lit, un coffre, un établi... ({menu}, Construction)")


func _devant_panneau(i: int, p: Vector3) -> bool:
	return (plan.repere(plan.terrains[i]) * _pied_panneau(_plans[i])).distance_to(p) < 1.7


## Hôte : le maître de la maison veut changer le texte de son panneau.
func ouvrir_panneau(j: Joueur, i: int) -> void:
	if plan and maitres.has(i) and maitres[i][0] == j.ident and _devant_panneau(i, j.global_position):
		_saisir_panneau.rpc_id(j.pair, i)


@rpc("authority", "call_local", "reliable")
func _saisir_panneau(i: int) -> void:
	monde.interface.ecriteau.ouvrir(texte_panneau(i), func(t: String): ecrire_panneau.rpc_id(1, i, t))


@rpc("any_peer", "call_local", "reliable")
func ecrire_panneau(i: int, texte: String) -> void:
	var j := monde.actions._joueur()
	if j == null or plan == null or not maitres.has(i) or maitres[i][0] != j.ident:
		return
	texte = texte.replace("\n", " ").strip_edges().left(PANNEAU_MAX)
	societe.lots[i]["texte"] = texte
	_panneau.rpc(i, texte)


@rpc("authority", "call_local", "reliable")
func _panneau(i: int, texte: String) -> void:
	if plan == null or not maitres.has(i):
		return
	maitres[i] = [maitres[i][0], maitres[i][1], texte]
	var n: Label3D = _batis[i].get_node_or_null("Panneau") if _batis[i] else null
	if n:
		_ecrire(n, texte_panneau(i))


func largeur_porte() -> float:
	return plan.ouverture


## Cases d'une réserve, si le joueur est devant.
func reserve(i: int, p: Vector3) -> Variant:
	if not coffres.has(i) or i >= societe.coffres.size() or coffres[i].distance_to(p) > 6.0:
		return null
	_compte = _compter_reserves()
	_valeur = _valeur_reserves()
	return societe.coffres[i]


func _compter_reserves() -> int:
	var n := 0
	for c in societe.coffres:
		for o in c:
			n += o["n"] if o != null else 0
	return n


func _valeur_reserves() -> int:
	var n := 0
	for c in societe.coffres:
		for o in c:
			n += o["n"] * int(DB.VALEURS.get(o["id"], 5)) if o != null else 0
	return n


func batiment(i: int) -> Batiment:
	return _plans[i]


## Est-ce sa ville ? Un invité, qui n'a pas la société, ne reconnaît que celles qu'il a fondées ; l'hôte tranche.
func appartient(j: Joueur) -> bool:
	if societe:
		return societe.proprietaire == j.ident
	return monde.gen.fondees.any(func(f): return f["id"] == plan.id and f["par"] == j.ident)


## Le propriétaire se sert librement ; ses compagnons aussi, s'il le veut bien.
func est_chez_lui(j: Joueur) -> bool:
	return societe != null and societe.proprietaire != "" and (societe.proprietaire == j.ident or (societe.partage and not ennemi_public(j)))


## Appelé après chaque mouvement dans une réserve : prendre devant témoin, c'est voler.
func reserve_changee(j: Joueur) -> void:
	var avant := _compte
	var apres := _compter_reserves()
	if apres > avant:
		societe.peur = maxf(societe.peur - 0.01, 0.0)
	elif apres < avant:
		vol(j, maxi(_valeur - _valeur_reserves(), 0))


## Se servir sans être chez soi. Renvoie vrai si quelqu'un l'a vu.
func vol(j: Joueur, valeur: int) -> bool:
	if est_chez_lui(j):
		return false
	if delit(j, "vol", valeur):
		return true
	if not ennemi_public(j):
		monde.actions.prevenir(j, "Personne ne t'a vu te servir.")
	return false


const CURIEUX := 3            # habitants qui se dérangent pour un même bruit

## Un bruit suspect : les plus proches viennent voir. On ne réveille un dormeur que de tout près, une fois sur deux.
## suspect : le joueur qu'il ne faut pas trouver là, si c'est un cambriolage.
func verifier(p: Vector3, rayon: float, suspect: Joueur = null) -> void:
	var qui := []
	for c: Citoyen in _corps.values():
		var d := c.global_position.distance_to(p)
		if c.curieux() and c.id != prison.gardien and d < rayon and (c.etat != "dort" or (d < rayon * 0.5 and randf() < 0.5)):
			qui.append([d if c.metier == "garde" else d + 4.0, c])      # d'abord les gardes
	qui.sort_custom(func(a, b): return a[0] < b[0])
	for q: Array in qui.slice(0, CURIEUX):
		var c: Citoyen = q[1]
		var lieu := batiment_a(p)
		var b := {}
		if lieu >= 0:
			var n := _reseau(lieu).get_closest_point(p)
			b = {"lieu": lieu, "n": n, "pos": _reseau(lieu).get_point_position(n), "rot": 0.0, "etat": "repos"}
		else:
			b = _point(plan.local(p) + Vector2.from_angle(randf() * TAU) * 1.6, 0.0, "repos")
		b["rot"] = atan2(p.x - b["pos"].x, p.z - b["pos"].z)
		b["duree"] = 8.0
		c.verifier(b, suspect)


## Il cherche d'où venait le bruit ; un cambrioleur encore sur place est pris sur le fait.
func _inspecter(c: Citoyen) -> void:
	if is_instance_valid(c.suspect) and not c.suspect.mort and c.but.has("pos") and c.suspect.global_position.distance_to(c.but["pos"]) < 5.0 and c.remarque(c.suspect):
		var j := c.suspect
		c.suspect = null
		if not ennemi_public(j):
			delit(j, "vol", 0, "Qu'est-ce que tu fais là ?")
			return
	if c.pas >= c.chemin.size() and c.attente <= 0.0:
		c.sort = "routine"
		reprendre(c)


## Un mauvais coup dans la ville : si quelqu'un le voit, il crie, et les gardes accourent. Renvoie le témoin, ou null.
## genre : voir Factions.CRIMES ; victime : elle ne compte pas comme témoin.
func delit(j: Joueur, genre: String, valeur := 0, cri := "Au voleur !", victime: Entite = null) -> Citoyen:
	if est_chez_lui(j):
		return null
	for c: Citoyen in _corps.values():
		if c != victime and not c.mort and c.etat != "dort" and c.global_position.distance_to(j.global_position) < 14.0 and c.remarque(j):
			monde.actions.prevenir(j, "« %s » %s t'a vu." % [cri, c.nom])
			if societe.proprietaire == "":
				monde.factions.crime(j, societe.faction, genre, valeur)
			prison.rompre_treve(j)
			_declarer_ennemi(j)
			_alerter(j.global_position, j)
			_appeler_gardes(j)
			return c
	return null


## Le commerce que tient cet habitant en ce moment (voir Boutiques), ou "" : un marchand à sa place, l'aubergiste dans son auberge.
func commerce_de(c: Citoyen) -> String:
	if c.mort or c.assomme > 0.0 or c.etat == "dort":
		return ""
	if c.metier == "aubergiste":
		var i := batiment_a(c.global_position)
		return "auberge" if i >= 0 and plan.terrains[i]["type"] == "taverne" else ""
	var k: int = c.donnees.get("comptoir", -1)
	if c.metier != "marchand" or k < 0 or k >= plan.boutiques().size():
		return ""
	var b := plan.boutiques()[k]
	return b["genre"] if plan.local(c.global_position).distance_to(b["pos"]) < 1.0 else ""


func a_son_etal(c: Citoyen) -> bool:
	return commerce_de(c) != ""


## Sans marchand vivant à son étal, ou fâchée avec le joueur, la ville ne commerce pas. genre vide : n'importe quel commerce.
func marche_ouvert(j: Joueur, genre := "") -> bool:
	var sert := func(e: Entite, g: String) -> bool: return g != "" and (genre == "" or g == genre) and e.global_position.distance_to(j.global_position) < Commerce.PORTEE + (14.0 if genre == "" else 1.0)
	return not ennemi_public(j) and (_corps.values().any(func(c: Citoyen): return sert.call(c, commerce_de(c)))
		or monde.entites.de_genre("blob").any(func(b: Blob): return sert.call(b, commerce_du_blob(b))))


## Pourquoi personne ne sert ce joueur ici.
func pourquoi_ferme(j: Joueur, genre: String) -> String:
	if ennemi_public(j):
		return "Personne ne veut te servir ici."
	if not genre in ["auberge"] and (monde.ciel.heure < 7.5 or monde.ciel.heure > 20.0):
		return "C'est fermé. Les marchands sont là de 8 h à 20 h. La nuit, essaie l'auberge."
	return "Il n'y a personne pour te servir en ce moment. Reviens un peu plus tard."


func parler(j: Joueur, c: Citoyen) -> void:
	if c.mort or c.assomme > 0.0 or societe.qui(c.id).is_empty():
		return
	var hostile := ennemi_public(j)
	if not hostile and not c.enfant() and activite(c) != "dort" and monde.recrues.retrouver(j, c):
		c.ecouter(j)
		return
	if not hostile and a_son_etal(c):
		c.ecouter(j)
		monde.entites.montrer_action(c, "salut")
		monde.commerce.ouvrir(j, plan.id, "", commerce_de(c), c.nom)
		return
	if not hostile and c.metier == "maire" and c.etat != "dort":
		c.ecouter(j)
		monde.entites.montrer_action(c, "salut")
		monde.factions.envoyer(j, plan.id)
		return
	if not hostile and c.sort == "routine":
		c.ecouter(j)
		if c.etat == "repos":
			monde.entites.montrer_action(c, "salut")
	monde.actions.montrer_dialogue(j, c.nom, Paroles.dire(societe.qui(c.id), societe, activite(c) == "dort", hostile, monde.ciel.jour, societe.proprietaire == j.ident))


func lire_registre(j: Joueur) -> void:
	if registre.distance_to(j.global_position) > 5.0 and not au_bureau(j.global_position):
		return
	if societe.proprietaire == j.ident:         # le maître s'assoit et dirige
		monde.factions.envoyer(j, plan.id)
		return
	var d := societe.resume()
	d.merge({"id": plan.id, "maitre": monde.fiches.get(societe.proprietaire, {}).get("nom", "quelqu'un")})
	if j.local:
		_registre(d)
	else:
		_registre.rpc_id(j.pair, d)


## Le coffre de la mairie n'obéit qu'au maître des lieux.
func ouvrir_coffre(j: Joueur) -> void:
	if coffre_mairie.distance_to(j.global_position) > 4.0:
		return
	if societe.proprietaire == j.ident:
		monde.factions.envoyer(j, plan.id + ":Coffre")
	else:
		monde.actions.prevenir(j, "Il est fermé à clé : seul le maître de la ville peut l'ouvrir.")


func au_bureau(p: Vector3) -> bool:
	return bureaux.any(func(b): return b.distance_to(p) < 3.0)


@rpc("authority", "call_remote", "reliable")
func _registre(d: Dictionary) -> void:
	monde.interface.montrer_registre(d)


# ============================================================ Violence (hôte)

## Fâchée pour la journée, ou à cause de tout ce que ce joueur a fait à la faction.
func ennemi_public(j: Joueur) -> bool:
	if societe.proprietaire == j.ident:
		return false
	return ennemis.get(j.ident, 0.0) > _heure_abs() or (societe.proprietaire == "" and monde.factions.hostile(j.ident, societe.faction))


func est_ennemi(e: Entite) -> bool:
	return (e is Zombie and not e.captif) or (e is Soldat and (e.ville == self or monde.factions.en_guerre(societe.proprietaire, e.faction))) or (e is Joueur and ennemi_public(e) and not e.en_cage and not e.protege() and not prison.treve(e))


func _declarer_ennemi(j: Joueur) -> void:
	if not ennemi_public(j):
		monde.actions.prevenir(j, "%s te prend pour ennemi. Les gardes arrivent !" % societe.nom)
	ennemis[j.ident] = _heure_abs() + 24.0


## Un habitant est frappé : les autres fuient, les gardes accourent.
func agression(victime: Citoyen, source: Entite, degats: float) -> void:
	var j := monde.entites._tueur(source)
	if j and societe.proprietaire == j.ident:
		societe.humeur = maxf(societe.humeur - 0.04, 0.0)      # le maître frappe les siens
	elif j:
		prison.rompre_treve(j)
		_torts[j.ident] = _torts.get(j.ident, 0.0) + degats
		if _torts[j.ident] > 30.0:
			if not ennemi_public(j) and societe.proprietaire == "":
				monde.factions.crime(j, societe.faction, "coup")
			_declarer_ennemi(j)
		elif not ennemi_public(j):
			monde.actions.prevenir(j, "Encore un coup et la ville entière sera contre toi.")
	_alerter(victime.global_position, source if source and est_ennemi(source) else (j if j and ennemi_public(j) else null))
	if source is Zombie and victime.brave():
		victime.attaquer(source)
	elif victime.metier != "garde" and victime.sort != "fuite" and victime.sort != "combat":
		if victime.etat in ["dort", "assis"]:
			lever(victime)
		victime.fuir()


func _alerter(p: Vector3, coupable: Entite) -> void:
	for c: Citoyen in _corps.values():
		if c.mort or c.global_position.distance_to(p) > (60.0 if c.metier == "garde" else 14.0):
			continue
		if c.metier == "garde":
			if coupable:
				c.attaquer(coupable)
		elif c.etat != "dort":
			if coupable is Zombie and c.brave():
				c.attaquer(coupable)
			else:
				c.fuir()


func mort_habitant(c: Citoyen, source: Entite) -> void:
	var j := monde.entites._tueur(source)
	societe.deces(c.id, monde.ciel.jour, "meurtre" if j else ("guerre" if source is Soldat else "zombie"))
	_corps.erase(c.id)
	_liberer(c)
	monde.entites._mourir.rpc(c.eid)
	monde.entites._butin(c)
	monde.entites._enlever_plus_tard(c.eid, 90.0)
	_enterrer.rpc(societe.tombes)
	if j and societe.proprietaire == j.ident:
		societe.humeur = maxf(societe.humeur - 0.12, 0.0)
	elif j:
		_declarer_ennemi(j)
		if societe.proprietaire == "":
			monde.factions.crime(j, societe.faction, "meurtre")
	if j:
		monde.actions.prevenir(j, "%s est mort%s. Personne ne prendra sa place." % [c.nom, "e" if societe_femme(c) else ""])
	_alerter(c.global_position, source if source and est_ennemi(source) else j)


func societe_femme(c: Citoyen) -> bool:
	return c.nom.get_slice(" ", 0) in Societe.PRENOMS_F


const RENFORT := 35.0        # un zombie entré en ville attire les habitants jusqu'à cette distance
const MELEE := 8             # habitants au plus contre un même zombie

## Les gardes surveillent : zombies et ennemis de la ville. Contre un zombie, tout le monde s'y met.
func _monter_la_garde() -> void:
	var menaces := []
	for e: Entite in monde.entites.liste.values():
		if not e.mort and est_ennemi(e) and contient(e.global_position, 14.0):
			menaces.append(e)
	if menaces.is_empty():
		return
	var signales := {}
	var contre := {}
	for c: Citoyen in _corps.values():
		if c.sort == "combat" and not c.mort:
			contre[c._ennemi] = contre.get(c._ennemi, 0) + 1
	for c: Citoyen in _corps.values():
		if c.mort or c.sort == "combat":
			continue
		for e: Entite in menaces:
			var d := c.global_position.distance_to(e.global_position)
			if c.metier == "garde":
				if c.remarque(e) if e is Joueur else (d < 26.0 and (d < 8.0 or c.voit(e))):
					c.attaquer(e)
					break
			elif e is Zombie and c.brave():
				if contre.get(e, 0) >= MELEE or d > RENFORT or not contient(e.global_position, 3.0):
					continue
				if c.etat != "dort" or d < 6.0:      # un dormeur ne se lève que si le zombie est chez lui
					contre[e] = contre.get(e, 0) + 1
					c.attaquer(e)
					break
			elif d < 18.0 and c.etat != "dort" and (c.remarque(e) if e is Joueur else c.voit(e)):
				signales[e] = true
				if d < 9.0:
					c.fuir()
				break
	# Un zombie dans les murs s'entend de loin ; un ennemi, il faut que quelqu'un le voie et crie
	for e: Entite in menaces:
		if signales.has(e) or (not e is Joueur and contient(e.global_position)):
			_appeler_gardes(e)


## Où se trouve l'habitant le plus proche, pour un zombie entré en ville.
func proie_pour(p: Vector3) -> Vector3:
	var ou := Vector3.INF
	for c: Citoyen in _corps.values():
		if not c.mort and not c.enfant() and (ou == Vector3.INF or c.global_position.distance_squared_to(p) < ou.distance_squared_to(p)):
			ou = c.global_position
	return ou


## Les deux gardes les plus proches accourent, où qu'ils soient en ville.
func _appeler_gardes(e: Entite) -> void:
	var gardes: Array = _corps.values().filter(func(c): return c.metier == "garde" and not c.mort)
	gardes.sort_custom(func(a, b): return a.global_position.distance_squared_to(e.global_position) < b.global_position.distance_squared_to(e.global_position))
	if e is Soldat:         # assaut : chaque ennemi occupe deux autres gardes, tous finissent par se battre
		gardes = gardes.filter(func(c): return c.sort != "combat" or c._ennemi == e)
	for c: Citoyen in gardes.slice(0, 2):
		if c.sort != "combat":
			c.attaquer(e)


# ============================================================ Fluidité et lumières

## Chaque habitant n'est animé et dessiné qu'autant qu'on peut le voir. Un sur huit est revu à chaque image.
func _alleger() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_tour = (_tour + 1) % 8
	var oeil := cam.global_position
	if _tour == 0:
		_chez = batiment_a(oeil)
	for eid: int in monde.entites.liste:
		if eid % 8 != _tour:
			continue
		var c := monde.entites.liste[eid] as Citoyen
		if c and c.ville == self:
			var d := oeil.distance_to(c.global_position)
			var cache := false
			if d > 26.0 and d < Citoyen.PORTEE:
				var ou := batiment_a(c.global_position)
				cache = ou >= 0 and ou != _chez
			c.detailler(d, cache)


func _process(_delta: float) -> void:
	if plan == null or monde.headless or not _pres:
		return
	_alleger()
	var nuit := 1.0 - monde.ciel.clarte()
	var h := monde.ciel.heure
	for l: Array in _lampes:
		var i: int = l[1]
		if i < 0:
			l[0].light_energy = 1.6 * nuit
			l[0].visible = nuit > 0.05
		else:
			# Les maisons s'éteignent quand on dort ; la taverne reste allumée plus tard
			var tard := h > 22.3 + (i * 13 % 10) * 0.12 or h < 5.6
			var veille: bool = plan.terrains[i]["type"] in ["taverne", "caserne", "infirmerie"] or etats[i][0] == "vendue"
			l[0].light_energy = 1.7 + nuit * (0.6 if not tard or veille else -1.65)


# ============================================================ Arrivée d'un joueur

func etat_pour_invite() -> Dictionary:
	return {"chantiers": chantiers.exporter(), "nom": plan.nom, "lots": etats, "maitres": maitres, "portes": portes.map(func(p): return p.get("cote", 1.0) if p != null and p["ouverte"] else 0.0), "tombes": societe.tombes, "champs": vus, "mairie": mairie.etat(), "prison": prison.etat_pour_invite()}


func recevoir_etat(d: Dictionary) -> void:
	chantiers.importer(d["chantiers"])
	renommer(d["nom"])
	for i in d["lots"].size():
		_lot(i, d["lots"][i][0], d["lots"][i][1], d["maitres"].get(i, []))
		if portes[i]:
			portes[i]["ouverte"] = d["portes"][i] != 0.0
			portes[i]["cote"] = d["portes"][i] if d["portes"][i] != 0.0 else 1.0
	_montrer_champs(d["champs"])
	_enterrer(d["tombes"])
	mairie._montrer(d["mairie"]["couleur"], d["mairie"]["defenses"])
	prison.recevoir_etat(d["prison"])


## Nouveau nom, choisi par le propriétaire.
func renommer(nom: String) -> void:
	if plan == null or plan.nom == nom:
		return
	plan.nom = nom
	if societe:
		societe.nom = nom
	var l := monde.lieu_par_id(plan.id)
	if not l.is_empty():
		l["nom"] = nom
	if _mur:
		_palissade()
	for f: Dictionary in monde.gen.fondees:
		if f["id"] == plan.id:
			f["nom"] = nom
