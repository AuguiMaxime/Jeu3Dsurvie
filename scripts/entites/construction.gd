class_name Construction
extends Node3D
## Mode construction du joueur local : fantôme vert ou rouge, rotation, pose, démolition.
## Les pièces de base suivent Structures ; les bâtiments entiers d'une ville suivent Chantiers et Fondations.

var joueur: Joueur
var type := ""
var demolition := false
var _fantome: MeshInstance3D
var _rot := 0.0
var _pose := {}
var _attente := 0.0
var _vert: StandardMaterial3D
var _rouge: StandardMaterial3D
var _quart := 0                  # orientation d'un bâtiment, par quarts de tour
var _anneau: MeshInstance3D      # étendue de la ville à fonder
var _refus := ""                 # pourquoi on ne peut pas poser ici
var _verif := 0.0
var _vise := {}                  # bâtiment à démolir, à confirmer d'un second clic
static var _mailles := {}


func _ready() -> void:
	top_level = true
	_vert = _mat(Color(0.3, 1.0, 0.45, 0.45))
	_rouge = _mat(Color(1.0, 0.25, 0.2, 0.45))
	_fantome = MeshInstance3D.new()
	_fantome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantome.visible = false
	add_child(_fantome)
	_anneau = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = PlanVille.RAYON_FONDEE
	c.bottom_radius = PlanVille.RAYON_FONDEE
	c.height = 5.0
	c.radial_segments = 48
	c.cap_top = false
	c.cap_bottom = false
	_anneau.mesh = c
	_anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anneau.visible = false
	add_child(_anneau)


## Forme d'un bâtiment ou d'une parcelle de ville : pour le fantôme et pour les icônes.
static func maille_batisse(id: String) -> Mesh:
	if not _mailles.has(id):
		var genre := "mairie" if id == "fonder" else Chantiers.genre_de(id)
		var m := Maillage.new()
		if genre == "champ":
			m.boite(["uni", Color(0.34, 0.24, 0.16)], Vector3(12, 0.12, 9), Vector3(0, 0.06, 0))
			for k in 6:
				m.boite(["uni", Color(0.30, 0.46, 0.20)], Vector3(11, 0.45, 0.5), Vector3(0, 0.3, -3.6 + k * 1.44))
		elif genre == "citerne":
			Chantiers._citerne(m, Transform3D())
		elif genre == "etal":
			m.boite(Meubles.BOIS_FONCE, Vector3(2.4, 0.9, 0.8), Vector3(0, 0.45, -0.3))
			for x: float in [-1.3, 1.3]:
				m.boite(Meubles.BOIS_FONCE, Vector3(0.09, 2.2, 0.09), Vector3(x, 1.1, -1.0))
				m.boite(Meubles.BOIS_FONCE, Vector3(0.09, 2.5, 0.09), Vector3(x, 1.25, 1.1))
			m.boite(["tissu", Color(0.55, 0.20, 0.14)], Vector3(2.8, 0.05, 2.55), Vector3(0, 2.35, 0.05), Vector3(-0.18, 0, 0))
		else:
			m = Batiment.creer(PlanVille.fiche_terrain(genre, 0, 0, 0, 7)).batir("habitee", 1.0)["dehors"]
		_mailles[id] = m.finir()
	return _mailles[id]


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED      # on voit l'anneau de l'intérieur
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func active() -> bool:
	return type != "" or demolition


func commencer(t: String) -> void:
	if joueur.vehicule:
		joueur.monde.interface.message("Descends d'abord pour construire.")
		return
	type = t
	demolition = false
	_verif = 0.0
	_refus = ""
	_fantome.mesh = maille_batisse(t) if DB.BATISSES.has(t) else Pieces.obtenir(t)["maille"]
	_fantome.visible = true
	_anneau.visible = t == "fonder"
	joueur.monde.interface.aide_construction((DB.BATISSES if DB.BATISSES.has(t) else DB.CONSTRUCTIONS)[t]["nom"])


func demolir() -> void:
	type = ""
	demolition = true
	_vise = {}
	_fantome.visible = false
	_anneau.visible = false
	joueur.monde.interface.aide_construction("Démolition")


func arreter() -> void:
	if not active():
		return
	type = ""
	demolition = false
	_fantome.visible = false
	_anneau.visible = false
	joueur.monde.interface.aide_construction("")


func maj(delta: float) -> void:
	_attente -= delta
	if Input.is_action_just_pressed("viser"):
		arreter()
		return
	var vise := joueur.monde.actions.destructible(joueur, 9.0)
	joueur.monde.interface.invite(vise if demolition or joueur.maintien > 0.0 else {})
	joueur.appui_long(vise, delta)
	if joueur.maintien > 0.0:
		return
	if demolition:
		_maj_demolition()
		return
	if DB.BATISSES.has(type):
		_maj_batisse(delta)
		return
	if Input.is_action_just_pressed("tourner"):
		var chez := joueur.monde.ville_en(joueur.global_position)
		var droit := chez != null and chez.maison_de(joueur, joueur.global_position) >= 0      # le long des murs
		_rot += PI / 2 if droit or DB.CONSTRUCTIONS[type]["accroche"] in ["toit", "escalier", "mur"] else PI / 8
	var cam := joueur.camera
	var de := cam.global_position
	var vers := -cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(de, de + vers * 13.0, 1 | 2, [joueur.get_rid()])
	var r := joueur.get_world_3d().direct_space_state.intersect_ray(q)
	var p: Vector3 = r["position"] if not r.is_empty() else de + vers * 8.0
	if r.is_empty() and DB.CONSTRUCTIONS[type]["accroche"] in ["libre", "fondation"]:
		p.y = joueur.monde.gen.hauteur(p.x, p.z)
	_pose = joueur.monde.structures.accrocher(type, p, joueur.lacet * float(DB.CONSTRUCTIONS[type]["accroche"] in ["libre", "fondation"]) + _rot)
	var v := joueur.monde.ville_en(p)
	var maison := v.maison_de(joueur, p) if v and DB.PETITES.has(type) else -1
	if maison >= 0:
		var t := v.caler(maison, type, Transform3D(Basis(Vector3.UP, joueur.lacet + _rot), p))
		_pose = {"t": t, "ok": joueur.monde.structures.placement_valide(type, t)}
	_verif -= delta
	if _verif <= 0.0:
		_verif = 0.12
		_refus = joueur.monde.actions.refus_piece(type, _pose["t"], joueur)
	_fantome.global_transform = _pose["t"]
	_fantome.material_override = _vert if _pose["ok"] and _refus == "" else _rouge
	if Input.is_action_pressed("frapper") and _attente <= 0.0:
		_attente = 0.35
		if _refus != "":
			joueur.monde.interface.message(_refus)
		elif _pose["ok"]:
			joueur.monde.actions.construire.rpc_id(1, type, _pose["t"])
		else:
			joueur.monde.interface.message("Impossible de poser ici." if type != "garage" else "Il faut un terrain dégagé et presque plat, sans arbre ni véhicule.")


## Un bâtiment entier : posé au sol devant soi, aligné sur les rues de la ville.
func _maj_batisse(delta: float) -> void:
	var monde := joueur.monde
	if Input.is_action_just_pressed("tourner"):
		_quart = (_quart + 1) % 4
		_verif = 0.0
	var cam := joueur.camera
	var de := cam.global_position
	var vers := -cam.global_basis.z
	var loin := Chantiers.PORTEE
	var q := PhysicsRayQueryParameters3D.create(de, de + vers * (loin + 8.0), 1, [joueur.get_rid()])
	var r := joueur.get_world_3d().direct_space_state.intersect_ray(q)
	var p: Vector3 = r["position"] if not r.is_empty() else de + vers * loin
	var plat := (p - joueur.global_position) * Vector3(1, 0, 1)
	p = joueur.global_position + plat.limit_length(loin)
	_verif -= delta
	var t: Transform3D
	var envoyer := Callable()
	if type == "fonder":
		p = Vector3(roundf(p.x), 0, roundf(p.z))
		p.y = monde.gen.hauteur(p.x, p.z)
		var a := _quart * PI / 2
		# La mairie se dresse au bout de la place ; p est le centre de la ville
		t = Transform3D(Basis(Vector3.UP, a), p + Vector3(0, 0, -17.5).rotated(Vector3.UP, a))
		_anneau.global_position = p
		if _verif <= 0.0:
			_verif = 0.25
			_refus = monde.fondations.empeche(p, _quart)
		envoyer = func(): monde.fondations.fonder.rpc_id(1, p, _quart)
	else:
		var v := monde.ville_en(p, 6.0)
		if v == null or v.plan == null:
			p.y = monde.gen.hauteur(p.x, p.z)
			t = Transform3D(Basis(Vector3.UP, _quart * PI / 2), p)
			_refus = "Va dans une ville à toi, ou fonde la tienne (Construction, Ville)."
		else:
			var x := v.plan.local(p).snapped(Vector2(0.5, 0.5))
			t = Transform3D(Basis(Vector3.UP, _quart * PI / 2), v.plan.monde(x, 0.05))
			if _verif <= 0.0:
				_verif = 0.15
				_refus = v.chantiers.empeche(type, x.x, x.y, _quart, joueur)
			envoyer = func(): v.chantiers.batir.rpc_id(1, type, x.x, x.y, _quart)
	_fantome.global_transform = t
	_fantome.material_override = _vert if _refus == "" else _rouge
	_anneau.material_override = _fantome.material_override
	if Input.is_action_just_pressed("frapper"):
		if _refus != "":
			monde.interface.message(_refus)
			return
		envoyer.call()
		if type == "fonder" or not Actions.payable(joueur.fiche, DB.BATISSES[type]["cout"], 2):
			arreter()


func _maj_demolition() -> void:
	if not Input.is_action_just_pressed("frapper"):
		return
	var cam := joueur.camera
	var de := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(de, de - cam.global_basis.z * 12.0, 1 | 2 | Pieges.COUCHE, [joueur.get_rid()])
	var r := joueur.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and r["collider"].has_meta("sid"):
		joueur.monde.actions.demolir.rpc_id(1, r["collider"].get_meta("sid"))
		return
	# Un bâtiment entier de la ville : on demande confirmation
	var p: Vector3 = r["position"] if not r.is_empty() else de - cam.global_basis.z * 12.0
	var v := joueur.monde.ville_en(p)
	var x := v.chantiers.vise(p) if v else {}
	if x.is_empty():
		return
	if _vise == x:
		_vise = {}
		v.chantiers.demolir.rpc_id(1, x["genre"], x["id"])
	else:
		_vise = x
		joueur.monde.interface.message("Démolir : %s ? Clique encore pour confirmer." % x["nom"])
