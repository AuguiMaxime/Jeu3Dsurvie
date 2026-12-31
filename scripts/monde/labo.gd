class_name Labo
extends Pieces
## Tout ce qui garnit les cartes souterraines : matériel de laboratoire, sang, cadavres, lumières et portes.
## Fabriqué par le code, sans fichier à charger. Nom affiché dans l'éditeur -> nom du décor.

const MATOS := {
	"Paillasse": "#l_paillasse", "Paillasse à fioles": "#l_paillasse_fioles", "Table à microscope": "#l_microscope", "Bureau et ordinateur": "#l_ordinateur", "Console de contrôle": "#l_console", "Mur d'écrans": "#l_ecrans",
	"Cuve vide": "#l_cuve", "Cuve : liquide vert": "#l_cuve_verte", "Cuve : blob conservé": "#l_cuve_blob", "Cuve : corps humain": "#l_cuve_corps", "Cuve brisée": "#l_cuve_brisee", "Caisson cryogénique": "#l_cryo",
	"Table d'opération": "#l_operation", "Fauteuil à sangles": "#l_fauteuil", "Brancard": "#l_brancard", "Perfusion": "#l_perfusion", "Chariot d'instruments": "#l_chariot", "Bras robotisé": "#l_bras",
	"Armoire à fioles": "#l_armoire", "Étagère de bocaux": "#l_bocaux", "Tiroirs de morgue": "#l_morgue", "Casiers": "#l_casiers", "Centrifugeuse": "#l_centrifugeuse", "Générateur": "#l_generateur", "Bouteilles de gaz": "#l_gaz",
	"Cage d'expérience": "#l_cage", "Baril toxique": "#l_baril", "Barils renversés": "#l_barils", "Caisse de transport": "#l_caisse", "Grand tuyau": "#l_tuyau", "Câbles au sol": "#l_cables", "Panneau danger": "#l_danger",
	"Mur de labo (4 m)": "#l_mur", "Mur vitré (4 m)": "#l_mur_vitre", "Mur avec passage (4 m)": "#l_mur_porte", "Grillage (4 m)": "#l_grillage", "Sol carrelé (4 × 4 m)": "#l_sol", "Plafond (4 × 4 m)": "#l_plafond", "Pilier de béton": "#l_pilier", "Passerelle (4 m)": "#l_passerelle", "Escalier": "#l_escalier",
	"Porte automatique (4 m)": "#l_porte_auto", "Mur vitré avec passage (4 m)": "#l_mur_vitre_porte", "Grand passage (4 m)": "#l_mur_large", "Façade en béton (4 m)": "#l_facade", "Façade avec fenêtre (4 m)": "#l_facade_fenetre", "Façade avec passage (4 m)": "#l_facade_porte",
	"Façade avec porte automatique (4 m)": "#l_facade_auto", "Façade avec grand passage (4 m)": "#l_facade_large", "Angle de façade": "#l_coin", "Toit de labo (4 × 4 m)": "#l_toit", "Plancher d'étage (4 × 4 m)": "#l_dalle_etage"}
const COULISSANTES := ["#l_porte_auto", "#l_facade_auto"]        # s'ouvrent devant qui s'approche
const TOITS := ["#l_toit", "#l_plafond"]
const HORREUR := {
	"Flaque de sang": "#l_sang_flaque", "Grande mare de sang": "#l_sang_mare", "Traînée de sang": "#l_sang_trainee", "Gouttes de sang": "#l_sang_gouttes", "Éclaboussure sur un mur": "#l_sang_mur", "Mains sanglantes sur un mur": "#l_sang_mains",
	"Corps décapité": "#l_mort_decapite", "Corps décapité en blouse": "#l_mort_blouse", "Corps décapité assis": "#l_mort_assis", "Corps pendu par les pieds": "#l_mort_pendu", "Corps entier": "#l_mort_entier", "Tas de corps": "#l_mort_tas", "Corps sous un drap": "#l_drap", "Sac mortuaire": "#l_sac",
	"Tête coupée": "#l_tete", "Tête sur une pique": "#l_pique", "Membres coupés": "#l_membres", "Crâne et ossements": "#l_os", "Crochets et chaînes": "#l_crochets", "Blob disséqué": "#l_dissection", "Œufs de blob": "#l_oeufs", "Excroissance de chair": "#l_chair"}
const LUMIERES := {
	"Néon blanc": "#l_neon", "Néon qui clignote": "#l_neon_clignote", "Lampe d'opération": "#l_scialytique", "Gyrophare rouge": "#l_gyrophare", "Lampe rouge": "#l_lampe_rouge", "Lampe verte": "#l_lampe_verte", "Projecteur de chantier": "#l_projecteur", "Lampadaire allumé": "#l_lampadaire",
	"Torche plantée": "#l_torche", "Bougies": "#l_bougies", "Cristaux violets": "#l_cristaux_violets", "Cristaux bleus": "#l_cristaux_bleus", "Cristaux verts": "#l_cristaux_verts", "Champignons lumineux": "#l_champignons", "Brume": "#l_brume", "Fuite de vapeur": "#l_vapeur"}
## Se posent d'eux-mêmes sous la voûte ou à bonne hauteur : hauteur proposée par l'éditeur.
const EN_HAUTEUR := {"#l_neon": 3.0, "#l_neon_clignote": 3.0, "#l_scialytique": 2.3, "#l_plafond": 3.0, "#l_toit": 3.0, "#l_dalle_etage": 3.0, "#l_sang_mur": 1.3, "#l_sang_mains": 1.3, "#l_crochets": 3.2, "#l_tuyau": 2.6, "#l_ecrans": 0.0}
const LUEURS := {
	"#l_neon": [Color(0.90, 0.97, 1.0), 11.0, Vector3(0, -0.4, 0), 2.0], "#l_neon_clignote": [Color(0.85, 0.95, 1.0), 10.0, Vector3(0, -0.4, 0), 2.0, "panne"], "#l_scialytique": [Color(1.0, 0.97, 0.88), 7.0, Vector3(0, -0.5, 0), 2.6],
	"#l_gyrophare": [Color(1.0, 0.08, 0.04), 13.0, Vector3(0, 0.5, 0), 3.0, "tourne"], "#l_lampe_rouge": [Color(1.0, 0.12, 0.08), 9.0, Vector3(0, 2.2, 0.3), 2.2], "#l_lampe_verte": [Color(0.3, 1.0, 0.35), 9.0, Vector3(0, 2.2, 0.3), 1.9],
	"#l_projecteur": [Color(1.0, 0.93, 0.78), 18.0, Vector3(0, 2.1, 1.0), 3.0], "#l_lampadaire": [Color(1.0, 0.84, 0.58), 20.0, Vector3(0, 5.2, 1.2), 3.0], "#l_bougies": [Color(1.0, 0.62, 0.25), 5.0, Vector3(0, 0.6, 0), 1.3, "flamme"],
	"#l_cristaux_violets": [Color(0.7, 0.35, 1.0), 10.0, Vector3(0, 1.3, 0), 2.2], "#l_cristaux_bleus": [Color(0.3, 0.65, 1.0), 10.0, Vector3(0, 1.3, 0), 2.2], "#l_cristaux_verts": [Color(0.35, 1.0, 0.4), 10.0, Vector3(0, 1.3, 0), 2.0], "#l_champignons": [Color(0.3, 0.95, 0.85), 6.0, Vector3(0, 0.8, 0), 1.4],
	"#l_cuve_verte": [Color(0.35, 1.0, 0.35), 6.0, Vector3(0, 1.4, 0), 1.4], "#l_cuve_blob": [Color(0.4, 0.9, 1.0), 6.0, Vector3(0, 1.4, 0), 1.4], "#l_cuve_corps": [Color(0.5, 1.0, 0.45), 6.0, Vector3(0, 1.4, 0), 1.4], "#l_cryo": [Color(0.5, 0.8, 1.0), 4.0, Vector3(0, 1.4, 0.9), 1.0],
	"#l_ecrans": [Color(0.4, 0.8, 1.0), 6.0, Vector3(0, 1.6, 1.0), 1.2], "#l_ordinateur": [Color(0.4, 0.9, 0.7), 3.0, Vector3(0, 1.2, 0.7), 0.7], "#l_console": [Color(0.5, 0.8, 1.0), 3.5, Vector3(0, 1.4, 0.7), 0.8], "#l_oeufs": [Color(0.85, 0.4, 0.8), 4.0, Vector3(0, 0.9, 0), 0.9]}
const TRAVERSABLES := ["#l_perfusion", "#l_cables", "#l_neon", "#l_neon_clignote", "#l_scialytique", "#l_tete", "#l_membres", "#l_os", "#l_crochets", "#l_bougies", "#l_champignons", "#l_brume", "#l_vapeur", "#l_drap", "#l_sac"]

const INOX := Color(0.60, 0.63, 0.65)
const BLANC := Color(0.80, 0.82, 0.82)
const SOMBRE := Color(0.13, 0.14, 0.16)
const BETON := Color(0.44, 0.45, 0.45)
const SANG := Color(0.27, 0.010, 0.012)
const CHAIR := Color(0.48, 0.12, 0.13)
const IVOIRE := Color(0.78, 0.73, 0.60)
const PEAU := Color(0.62, 0.55, 0.47)
const VITRE := Color(0.65, 0.88, 0.92, 0.22)
const ALERTE := Color(0.85, 0.62, 0.08)

var _brille := {}            # couleur -> intensité


static func connait(nom: String) -> bool:
	return nom.begins_with("#l_")


static func traversable(nom: String) -> bool:
	return nom.begins_with("#l_sang") or nom.begins_with("#l_mort") or nom in TRAVERSABLES or Catalogue.a(nom, "x")


# ============================================================ Pose

static func poser(paysage: Paysage, n: Node3D, nom: String, ech: float) -> void:
	var muet := paysage.monde.headless
	if nom.begins_with("#l_sang"):
		if not muet:
			_tacher(n, nom, ech)
		return
	if nom.begins_with("#l_mort"):
		if not muet:
			_etendre(n, nom, ech)
		return
	var p := Pieces.obtenir(nom)
	if not traversable(nom) and not p["boites"].is_empty():
		var corps := StaticBody3D.new()
		corps.collision_layer = 1
		corps.collision_mask = 0
		n.add_child(corps)
		for b: Array in p["boites"]:
			var c := CollisionShape3D.new()
			var f := BoxShape3D.new()
			f.size = b[0] * ech
			c.shape = f
			c.transform = Transform3D(b[1].basis, b[1].origin * ech)
			corps.add_child(c)
	if muet:
		return
	var tout := Node3D.new()
	n.add_child(tout)
	tout.scale = Vector3.ONE * ech
	if p["maille"].get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = p["maille"]
		mi.visibility_range_end = 0.0 if nom.begins_with("#l_facade") or nom in ["#l_toit", "#l_coin"] else 190.0
		tout.add_child(mi)
	if LUEURS.has(nom):
		var l: Array = LUEURS[nom]
		n.add_child(lueur(l[0], l[1] * ech, l[2] * ech, l[3], l[4] if l.size() > 4 else ""))
	match nom:
		"#l_torche":
			var f := Effets.flamme(0.8)
			f.position.y = 1.62
			tout.add_child(f)
			n.add_child(lueur(Color(1.0, 0.6, 0.25), 9.0 * ech, Vector3(0, 1.9, 0) * ech, 1.8, "flamme"))
		"#l_brume": tout.add_child(_fumee(14, 5.0, 0.12, 9.0))
		"#l_vapeur": tout.add_child(_fumee(20, 0.15, 1.6, 2.2))
		"#l_cuve_blob", "#l_dissection":
			var b := CorpsBlob.new()
			tout.add_child(b)
			b.teinte_libre = Color(0.42, 0.50, 0.52)
			b.construire("", 2, 1)
			if nom == "#l_cuve_blob":
				b.position.y = 0.85
			else:
				b.rotation = Vector3(-PI / 2, 0, 0)
				b.position = Vector3(0, 1.12, 0.5)
				_tacher(n, "#l_sang_flaque", ech * 0.8)
			for i in 20:
				b.animer(0.1, "dort" if nom == "#l_cuve_blob" else "assomme", 0.0, 0)
			b.bascule.rotation = Vector3.ZERO
			meurtrir(b, {"sang": 5}, b.couleur, RandomNumberGenerator.new())
		"#l_cuve_corps":
			var c := _personne(tout, "adventurer", "Idle", 0.0, true, Color(0.62, 0.64, 0.58))
			c.position.y = 0.55


static func lueur(c: Color, portee: float, ou: Vector3, force: float, vie := "") -> OmniLight3D:
	var l := Vacille.new()
	l.vie = vie
	l.force = force
	l.light_color = c
	l.light_energy = force
	l.omni_range = portee
	l.omni_attenuation = 1.1
	l.light_specular = 0.4
	l.position = ou
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	return l


class Vacille extends OmniLight3D:
	var vie := ""
	var force := 1.0
	var _t := randf() * 10.0

	func _ready() -> void:
		set_process(vie != "")

	func _process(delta: float) -> void:
		_t += delta
		match vie:
			"panne": light_energy = force * (0.05 if fposmod(_t, 3.7) > 2.9 and sin(_t * 47.0) > -0.2 or fposmod(_t, 6.1) < 0.25 else 1.0)
			"tourne": light_energy = force * maxf(sin(_t * 4.2), 0.03)
			"flamme": light_energy = force * (0.86 + sin(_t * 11.0) * 0.07 + sin(_t * 27.0) * 0.07)


static func _fumee(nb: int, large: float, vitesse: float, duree: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = nb
	p.lifetime = duree
	p.preprocess = duree
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(large, 0.15, large)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = vitesse * 0.5
	p.initial_velocity_max = vitesse
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (3.4 if large > 1.0 else 0.9)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.62, 0.68, 0.66)
	var d := Gradient.new()
	d.set_color(0, Color.WHITE)
	d.set_color(1, Color(1, 1, 1, 0))
	var rond := GradientTexture2D.new()
	rond.gradient = d
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(1.0, 0.5)
	mat.albedo_texture = rond
	mat.proximity_fade_enabled = true
	q.material = mat
	p.mesh = q
	p.position.y = 0.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 80.0
	return p


# ============================================================ Sang

static var _taches := {}

## Projeté sur ce qui se trouve là : il épouse la roche, le carrelage ou le mur.
static func _tacher(n: Node3D, nom: String, ech: float) -> void:
	var d := Decal.new()
	var genre := nom.trim_prefix("#l_sang_")
	d.texture_albedo = _tache(genre)
	var t: Vector2 = {"flaque": Vector2(1.8, 1.8), "mare": Vector2(4.6, 4.6), "trainee": Vector2(1.3, 5.0), "gouttes": Vector2(2.4, 2.4), "mur": Vector2(2.6, 2.6), "mains": Vector2(1.6, 1.6)}[genre]
	var mural := genre in ["mur", "mains"]
	d.size = Vector3(t.x * ech, 1.8 if mural else 1.0, t.y * ech)
	if mural:
		d.rotation.x = PI / 2
	d.normal_fade = 0.35
	d.upper_fade = 0.02
	d.lower_fade = 0.02
	d.distance_fade_enabled = true
	d.distance_fade_begin = 60.0
	d.distance_fade_length = 15.0
	n.add_child(d)


static func _tache(genre: String) -> Texture2D:
	if _taches.has(genre):
		return _taches[genre]
	const N := 192
	var b := FastNoiseLite.new()
	b.seed = hash(genre) & 0xffff
	b.frequency = 0.018
	b.fractal_octaves = 3
	var a := RandomNumberGenerator.new()
	a.seed = hash(genre)
	var ronds := []           # [centre, rayon, étirement vers le bas]
	match genre:
		"flaque", "mare":
			ronds.append([Vector2.ZERO, 0.55, 0.0])
			for i in 7:
				ronds.append([Vector2.from_angle(a.randf() * TAU) * a.randf_range(0.35, 0.8), a.randf_range(0.04, 0.22), 0.0])
		"gouttes":
			for i in 26:
				ronds.append([Vector2.from_angle(a.randf() * TAU) * sqrt(a.randf()) * 0.85, a.randf_range(0.015, 0.09), 0.0])
		"mur":
			for i in 34:
				var r := a.randf_range(0.015, 0.16)
				ronds.append([Vector2.from_angle(a.randf() * TAU) * pow(a.randf(), 0.8) * 0.62 + Vector2(0, -0.25), r, a.randf_range(0.1, 0.75) if r > 0.05 else 0.0])
		"mains":
			for m: Vector2 in [Vector2(-0.45, -0.35), Vector2(0.4, -0.15)]:
				ronds.append([m, 0.16, 0.55])
				for k in 5:
					for u in 4:
						ronds.append([m + Vector2.from_angle(-PI / 2 + (k - 2) * 0.42) * (0.17 + u * 0.055), 0.036, 0.0])
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := Vector2(x, y) / N * 2.0 - Vector2.ONE
			var q := p + Vector2(b.get_noise_2d(x, y), b.get_noise_2d(x + 400, y)) * (0.16 if genre != "mains" else 0.03)
			var f := -1.0
			if genre == "trainee":
				f = 0.42 + b.get_noise_2d(x * 3.0, y * 0.25) * 0.75 - absf(q.x) - maxf(absf(p.y) - 0.72, 0.0) * 2.0
			for r: Array in ronds:
				var v: Vector2 = q - r[0]
				if r[2] > 0.0 and v.y > 0.0:        # coulure
					f = maxf(f, minf(r[1] * 0.28 - absf(v.x), r[2] - v.y))
				f = maxf(f, r[1] - v.length())
			var plein := smoothstep(0.0, 0.03, f)
			var epais := smoothstep(0.02, 0.25, f)
			var c := Color(0.50, 0.018, 0.016).lerp(Color(0.22, 0.006, 0.008), epais * 0.8 + b.get_noise_2d(x * 2.0, y * 2.0) * 0.2)
			img.set_pixel(x, y, Color(c, plein * 0.94 * smoothstep(1.0, 0.9, maxf(absf(p.x), absf(p.y)))))
	img.generate_mipmaps()
	_taches[genre] = ImageTexture.create_from_image(img)
	return _taches[genre]


# ============================================================ Cadavres

static func _etendre(n: Node3D, nom: String, ech: float) -> void:
	var tout := Node3D.new()
	n.add_child(tout)
	tout.scale = Vector3.ONE * ech
	match nom:
		"#l_mort_decapite":
			_personne(tout, "adventurer", "Death", 9.0, true)
			_tacher(tout, "#l_sang_mare", 0.62)
		"#l_mort_blouse":
			_personne(tout, "adventurer", "Death", 9.0, true, PEAU, Color(0.72, 0.74, 0.74))
			_tacher(tout, "#l_sang_mare", 0.62)
		"#l_mort_entier":
			_personne(tout, "adventurer", "Death", 9.0, false)
			_tacher(tout, "#l_sang_flaque", 1.0)
		"#l_mort_assis":
			_personne(tout, "worker", "Man_Sitting", 9.0, true)
			_tacher(tout, "#l_sang_flaque", 1.0)
		"#l_mort_pendu":
			var p := _personne(tout, "adventurer", "Idle", 0.0, true)
			p.rotation.z = PI
			p.position.y = 2.75
			var corde := MeshInstance3D.new()
			corde.mesh = Modeles._cyl(0.025, 0.025, 5.0)
			corde.material_override = Modeles.materiau(Color(0.33, 0.27, 0.18))
			corde.position.y = 5.1
			tout.add_child(corde)
			_tacher(tout, "#l_sang_flaque", 1.0)
		"#l_mort_tas":
			for i in 6:
				var p := _personne(tout, "adventurer", "Death", 9.0, i % 3 != 2)
				p.rotation = Vector3(0.12 * (i % 3 - 1), i * 1.13, 0.1 * (i % 2))
				p.position = Vector3(sin(i * 2.1) * 0.5, 0.17 * i, cos(i * 2.1) * 0.5)
			_tacher(tout, "#l_sang_mare", 1.0)


const MORTS := ["rodeur_1", "rodeur_3", "coureur_1", "rodeur_6", "rodeur_4"]
## Un corps figé dans une pose. Sans tête si on le demande : le cou s'arrête net.
static func _personne(parent: Node3D, modele: String, clip: String, instant: float, sans_tete: bool, peau := PEAU, habits := Color.TRANSPARENT) -> Node3D:
	var p := Node3D.new()
	parent.add_child(p)
	var m := Modeles.scene("personnages/" + modele)
	p.add_child(m)
	var b := Modeles.boite(m)
	m.scale *= 1.78 / maxf(b.size.y, 0.01)
	var epee := m.find_child("Sword", true, false)
	if epee:
		epee.free()
	var sq: Skeleton3D = m.find_child("Skeleton3D", true, false)
	var a: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	a.play(clip)
	a.seek(minf(instant, a.current_animation_length - 0.01), true)
	a.pause()
	a.process_mode = Node.PROCESS_MODE_DISABLED
	if modele == "adventurer":
		var mort: String = MORTS[(parent.get_child_count() + int(sans_tete)) % MORTS.size()]
		var c := Corps.vetir(m, mort)
		c.visibility_range_end = 70.0
		if habits.a > 0.0:
			c.set_instance_shader_parameter("ton_habit", habits)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if modele == "adventurer":
			break
		mi.visibility_range_end = 70.0
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			if mat is BaseMaterial3D:
				var nom := mat.resource_name.to_lower()
				var c: Color = mat.albedo_color.lerp(Color(0.20, 0.12, 0.10), 0.45)
				if nom.contains("skin"):
					c = peau
				elif habits.a > 0.0 and not nom.contains("eye") and not nom.contains("hair") and not nom.contains("black"):
					c = habits
				mi.set_surface_override_material(s, Modeles.materiau(c))
	if sans_tete:
		sq.set_bone_pose_scale(sq.find_bone("Head"), Vector3.ONE * 0.001)
		var attache := BoneAttachment3D.new()
		sq.add_child(attache)
		attache.bone_name = "Neck"
		var e := 1.0 / maxf((m.scale.y * sq.scale.y), 0.0001) / _echelle_entre(m, sq)
		for q: Array in [[0.075, Vector3(0, 0.055, 0), SANG], [0.030, Vector3(0, 0.115, -0.012), IVOIRE]]:
			var mi := MeshInstance3D.new()
			mi.mesh = Modeles._sphere(q[0])
			mi.material_override = Modeles.materiau(q[2])
			mi.scale = Vector3.ONE * e
			mi.position = q[1] * e
			mi.visibility_range_end = 70.0
			attache.add_child(mi)
	return p


## Agrandissement des nœuds entre le modèle et son squelette.
static func _echelle_entre(m: Node3D, sq: Node3D) -> float:
	var r := 1.0
	var x := sq.get_parent()
	while x != m and x is Node3D:
		r *= x.scale.y
		x = x.get_parent()
	return r


# ============================================================ Blobs malades

## Ajoute à un corps de blob ce que les expériences lui ont fait.
static func meurtrir(corps: CorpsBlob, b: Dictionary, peau: Color, a: RandomNumberGenerator) -> void:
	var sur := func(y: float, angle: float) -> Vector3:
		var r := CorpsBlob.rayon(y)
		return Vector3(sin(angle) * r, y, cos(angle) * r)
	for i in b.get("sang", 0):
		var y := a.randf_range(0.2, 0.86)
		var m := corps._piece(corps.tete, CorpsBlob._boule(0.05), sur.call(y, a.randf() * TAU), false, Modeles.materiau(SANG))
		m.scale = Vector3(a.randf_range(0.6, 1.5), a.randf_range(0.6, 2.0), a.randf_range(0.6, 1.5)) * 0.8
	for i in b.get("tumeurs", 0):
		var r := a.randf_range(0.035, 0.095)
		var angle := a.randf_range(0.7, TAU - 0.7)
		var ou: Vector3 = sur.call(a.randf_range(0.18, 0.88), angle)
		corps._piece(corps.tete, CorpsBlob._boule(snappedf(r, 0.01)), ou, false, Modeles.materiau(peau.lerp(CHAIR, a.randf() * 0.7)))
		if i % 4 == 0:            # un œil qui n'a rien à faire là
			var dir := (ou * Vector3(1, 0, 1)).normalized()
			corps._piece(corps.tete, CorpsBlob._boule(0.045), ou + dir * r * 0.75, false, Modeles.materiau(Color(0.90, 0.87, 0.70)))
			corps._piece(corps.tete, CorpsBlob._boule(0.02), ou + dir * (r * 0.75 + 0.033), false, Modeles.materiau(Color(0.4, 0.02, 0.02)))
	for i in b.get("membres", 0):
		var bras := Node3D.new()
		corps.tete.add_child(bras)
		bras.position = sur.call(a.randf_range(0.3, 0.75), a.randf_range(1.0, TAU - 1.0))
		bras.rotation = Vector3(a.randf_range(-1.6, 0.4), 0, signf(bras.position.x) * a.randf_range(0.5, 1.9))
		corps._piece(bras, CorpsBlob._capsule(0.032, a.randf_range(0.18, 0.34)), Vector3(0, -0.1, 0))
	for i in b.get("pointes", 0):
		var ou: Vector3 = sur.call(0.42 + 0.09 * (i / 2), PI + (0.35 if i % 2 else -0.35))
		var p := corps._piece(corps.tete, Modeles._cyl(0.0, 0.035, 0.24), ou * 1.05, false, Modeles.materiau(IVOIRE))
		p.basis = Basis(Quaternion(Vector3.UP, ((ou * Vector3(1, 0, 1)).normalized() + Vector3.UP * 0.6).normalized()))
	if b.get("couronne", false):
		var or_ := Modeles.materiau(Color(0.80, 0.58, 0.14), 0.25)
		var t := TorusMesh.new()
		t.inner_radius = 0.125
		t.outer_radius = 0.175
		corps._piece(corps.tete, t, Vector3(0, 0.885, -0.02), false, or_)
		for i in 8:
			corps._piece(corps.tete, Modeles._cyl(0.0, 0.035, 0.16), Vector3(sin(i * TAU / 8) * 0.153, 0.96, cos(i * TAU / 8) * 0.153 - 0.02), false, or_)


# ============================================================ Formes

func _finir() -> ArrayMesh:
	var m := ArrayMesh.new()
	for c: Color in _st:
		_st[c].commit(m)
		var mat := Modeles.materiau(c, _brille.get(c, 0.0))
		if c.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.08
			mat.metallic_specular = 0.8
		elif c in [INOX, SANG]:
			mat.roughness = 0.35
			mat.metallic = 0.45 if c == INOX else 0.0
		m.surface_set_material(m.get_surface_count() - 1, mat)
	return m


func _vif(c: Color, force := 1.5) -> Color:
	_brille[c] = force
	return c


func _cy(r: float, h: float, p: Vector3, c: Color, rot := Vector3.ZERO, r2 := -1.0, cotes := 14) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r2 < 0.0 else r2
	m.height = h
	m.radial_segments = cotes
	m.rings = 1
	_ajout(m, Transform3D(Basis.from_euler(rot), p), c)


func _bo(r: float, p: Vector3, c: Color, ech := Vector3.ONE, rot := Vector3.ZERO) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 7
	_ajout(m, Transform3D(Basis.from_euler(rot) * Basis.from_scale(ech), p), c)


## Dalles d'un plafond, vues d'en dessous.
func _panneaux(y: float) -> void:
	for i in 16:
		_boite(Vector3(0.97, 0.02, 0.97), Vector3(-1.5 + i % 4, y, -1.5 + i / 4), BLANC.darkened(0.15 * float((i * 7) % 5 == 0)))


## Pan de 4 m percé d'une porte. dehors : seulement son parement intérieur, la façade fait le reste.
func _cadre(dehors: bool) -> void:
	var ep := 0.18 if dehors else 0.2
	for x in [-1.4, 1.4]:
		_boite(Vector3(1.2, 1.9, ep), Vector3(x, 2.05, 0), BLANC)
		_boite(Vector3(1.2, 1.1, ep + 0.02), Vector3(x, 0.55, 0), Color(0.26, 0.40, 0.38))
		_solide(Vector3(1.2, 3.0, 0.22), Vector3(x, 1.5, 0))
	_boite(Vector3(1.6, 0.6, ep), Vector3(0, 2.7, 0), BLANC)
	_solide(Vector3(1.6, 0.6, 0.22), Vector3(0, 2.7, 0))
	var c := 0.6 if dehors else 0.28          # l'encadrement traverse toute l'épaisseur
	for x in [-0.8, 0.8]:
		_boite(Vector3(0.08, 2.4, c), Vector3(x, 1.2, 0.05 if dehors else 0.0), SOMBRE)
	_boite(Vector3(1.68, 0.08, c), Vector3(0, 2.4, 0.05 if dehors else 0.0), SOMBRE)


## Presque tout le pan est ouvert : un chariot ou une voiture passe.
func _cadre_large(dehors: bool) -> void:
	var c := 0.6 if dehors else 0.28
	for x in [-1.875, 1.875]:
		_boite(Vector3(0.25, 3.0, 0.2), Vector3(x, 1.5, 0), BLANC)
		_boite(Vector3(0.1, 2.7, c), Vector3(x * 0.925, 1.35, 0.05 if dehors else 0.0), ALERTE)
		_solide(Vector3(0.3, 3.0, 0.24), Vector3(x * 0.985, 1.5, 0))
	_boite(Vector3(4.0, 0.3, 0.2), Vector3(0, 2.85, 0), BLANC)
	_boite(Vector3(3.6, 0.08, c), Vector3(0, 2.7, 0.05 if dehors else 0.0), ALERTE)
	_solide(Vector3(4.0, 0.3, 0.24), Vector3(0, 2.85, 0))


## Mur extérieur : béton dehors (+Z), parement de labo dedans. Il descend un peu sous le sol et dépasse du toit.
func _facade(genre: String) -> void:
	var z := 0.17
	var trou := {"": Rect2(), "fenetre": Rect2(-1.4, 1.35, 2.8, 0.95), "porte": Rect2(-0.8, 0.0, 1.6, 2.4), "auto": Rect2(-0.8, 0.0, 1.6, 2.4), "large": Rect2(-1.75, 0.0, 3.5, 2.7)}[genre] as Rect2
	var bande := func(a: float, b: float, y0: float, y1: float) -> void:
		if b - a > 0.01 and y1 - y0 > 0.01:
			_boite(Vector3(b - a, y1 - y0, 0.14), Vector3((a + b) / 2, (y0 + y1) / 2, z), BETON)
	if trou.size == Vector2.ZERO:
		bande.call(-2.0, 2.0, -0.25, 3.5)
	else:
		bande.call(-2.0, trou.position.x, -0.25, 3.5)
		bande.call(trou.end.x, 2.0, -0.25, 3.5)
		bande.call(trou.position.x, trou.end.x, -0.25, trou.position.y)
		bande.call(trou.position.x, trou.end.x, trou.end.y, 3.5)
	# Joints du béton, socle et couvertine
	for x in [-1.985, 1.985]:
		_boite(Vector3(0.03, 3.5, 0.02), Vector3(x, 1.75, z + 0.066), SOMBRE)
	for b: Vector2 in [Vector2(-2.0, 2.0)] if trou.position.y > 0.0 or genre == "" else [Vector2(-2.0, trou.position.x), Vector2(trou.end.x, 2.0)]:
		_boite(Vector3(b.y - b.x, 0.6, 0.06), Vector3((b.x + b.y) / 2, 0.05, z + 0.07), BETON.darkened(0.35))
	_boite(Vector3(4.0, 0.12, 0.05), Vector3(0, 3.05, z + 0.07), ALERTE.darkened(0.25))
	_boite(Vector3(4.0, 0.08, 0.24), Vector3(0, 3.5, z), SOMBRE)
	match genre:
		"":
			_boite(Vector3(4.0, 1.9, 0.18), Vector3(0, 2.05, 0), BLANC)
			_boite(Vector3(4.0, 1.1, 0.2), Vector3(0, 0.55, 0), Color(0.26, 0.40, 0.38))
			_solide(Vector3(4.0, 3.75, 0.34), Vector3(0, 1.625, 0.07))
		"fenetre":
			_boite(Vector3(4.0, 1.1, 0.2), Vector3(0, 0.55, 0), Color(0.26, 0.40, 0.38))
			_boite(Vector3(4.0, 0.25, 0.18), Vector3(0, 1.225, 0), BLANC)
			_boite(Vector3(4.0, 0.7, 0.18), Vector3(0, 2.65, 0), BLANC)
			for s in [-1, 1]:
				_boite(Vector3(0.6, 0.95, 0.18), Vector3(s * 1.7, 1.825, 0), BLANC)
			_boite(Vector3(2.8, 0.95, 0.04), Vector3(0, 1.825, 0.1), VITRE)
			for x in [-1.38, 0.0, 1.38]:
				_boite(Vector3(0.06, 0.95, 0.12), Vector3(x, 1.825, 0.1), SOMBRE)
			for y in [1.37, 2.28]:
				_boite(Vector3(2.8, 0.06, 0.36), Vector3(0, y, 0.08), SOMBRE)
			_solide(Vector3(4.0, 3.75, 0.34), Vector3(0, 1.625, 0.07))
		"large":
			_cadre_large(true)
			_solide(Vector3(4.0, 0.8, 0.14), Vector3(0, 3.1, z))
		_:
			_cadre(true)
			_boite(Vector3(2.2, 0.1, 0.9), Vector3(0, 2.62, 0.6), SOMBRE)                    # petit auvent éclairé
			_boite(Vector3(0.9, 0.05, 0.12), Vector3(0, 2.55, 0.6), _vif(Color(0.95, 0.90, 0.75), 2.0))
			_solide(Vector3(4.0, 1.1, 0.14), Vector3(0, 2.95, z))
			for x in [-1.4, 1.4]:
				_solide(Vector3(1.2, 3.75, 0.14), Vector3(x, 1.625, z))
			if genre == "auto":
				for zz in [-0.115, 0.255]:
					_boite(Vector3(0.1, 0.16, 0.03), Vector3(0.97, 1.25, zz), _vif(Color(0.25, 0.85, 0.45), 1.2))


## Les deux vantaux d'une porte automatique : [corps, sens], comme les battants d'une maison.
static func vantaux(n: Node3D, ech: float, visible: bool) -> Array:
	var r := []
	for s: float in [-1.0, 1.0]:
		var corps := AnimatableBody3D.new()
		corps.sync_to_physics = false
		corps.collision_layer = 1
		corps.collision_mask = 0
		corps.set_meta("battant", true)
		var p := Pieces.obtenir("#l_vantail")
		var c := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = p["boites"][0][0] * ech
		c.shape = f
		c.position = p["boites"][0][1].origin * ech
		corps.add_child(c)
		if visible:
			var mi := MeshInstance3D.new()
			mi.mesh = p["maille"]
			mi.scale = Vector3.ONE * ech
			mi.visibility_range_end = 190.0
			corps.add_child(mi)
		n.add_child(corps)
		r.append([corps, s])
	glisser({"battants": r, "angle": 0.0, "glisse": ech})
	return r


static func glisser(p: Dictionary) -> void:
	for b: Array in p["battants"]:
		b[0].position.x = b[1] * (0.4 + 0.76 * ease(p["angle"], 0.6)) * p["glisse"]


func _pieds(l: float, p: float, h: float, c: Color, e := 0.06) -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			_boite(Vector3(e, h, e), Vector3(x * (l / 2 - e), h / 2, z * (p / 2 - e)), c)


## Tuyau ou membre entre deux points.
func _barre(a: Vector3, b: Vector3, r: float, c: Color, cotes := 8) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r
	m.height = a.distance_to(b)
	m.radial_segments = cotes
	m.rings = 1
	_ajout(m, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0), c)


func _fiole(p: Vector3, i: int) -> void:
	var c: Color = [Color(0.25, 0.85, 0.35), Color(0.85, 0.20, 0.18), Color(0.25, 0.55, 0.95), Color(0.90, 0.75, 0.20), Color(0.70, 0.35, 0.90)][i % 5]
	_cy(0.05, 0.13, p + Vector3(0, 0.065, 0), _vif(c, 0.35), Vector3.ZERO, 0.045, 8)
	_cy(0.018, 0.10, p + Vector3(0, 0.17, 0), VITRE, Vector3.ZERO, -1.0, 6)


func _cuve(liquide: Color, brisee := false) -> void:
	_cy(0.85, 0.35, Vector3(0, 0.175, 0), SOMBRE)
	_cy(0.78, 0.14, Vector3(0, 0.42, 0), INOX)
	if brisee:
		for i in 9:
			var a := i * TAU / 9
			_boite(Vector3(0.45, 0.5 + 0.55 * absf(sin(i * 2.3)), 0.02), Vector3(sin(a) * 0.68, 0.72, cos(a) * 0.68), VITRE, Vector3(0, a, 0))
			_boite(Vector3(0.2, 0.012, 0.13), Vector3(sin(a * 1.7) * 1.2, 0.02, cos(a * 1.7) * 1.2), VITRE, Vector3(0, a * 3.0, 0))
	else:
		_cy(0.68, 2.0, Vector3(0, 1.48, 0), VITRE, Vector3.ZERO, -1.0, 24)
		if liquide.a > 0.0:
			_cy(0.64, 1.82, Vector3(0, 1.40, 0), _vif(liquide, 0.5), Vector3.ZERO, -1.0, 24)
		_cy(0.78, 0.3, Vector3(0, 2.62, 0), INOX)
		_cy(0.55, 0.25, Vector3(0, 2.88, 0), SOMBRE)
		_barre(Vector3(0.3, 2.9, 0), Vector3(0.3, 3.5, -0.4), 0.06, SOMBRE)
	for i in 3:
		_boite(Vector3(0.07, 0.07, 0.03), Vector3(-0.15 + i * 0.15, 0.24, 0.85), _vif([Color(0.2, 1.0, 0.3), Color(1.0, 0.7, 0.1), Color(1.0, 0.15, 0.1)][i], 1.6))
	_solide(Vector3(1.4, 0.6 if brisee else 3.0, 1.4), Vector3(0, 0.3 if brisee else 1.5, 0))


func _cristaux(c: Color) -> void:
	for i in 9:
		var h := 0.5 + 1.3 * absf(sin(i * 1.9 + 0.4))
		var r := Vector3(sin(i * 2.4) * 0.45, i * 0.7, cos(i * 2.4) * 0.45)
		var ou := Vector3(sin(i * 2.4) * -0.4, h * 0.42, cos(i * 1.7) * 0.4)
		_cy(0.11, h, ou, _vif(c, 0.9), r, 0.02, 5)
	_solide(Vector3(0.9, 1.0, 0.9), Vector3(0, 0.5, 0))


func _tete(p: Vector3, rot := Vector3.ZERO) -> void:
	var t := Transform3D(Basis.from_euler(rot), p)
	var pose := func(r: float, ou: Vector3, c: Color, e: Vector3) -> void:
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 14
		m.rings = 7
		_ajout(m, t * Transform3D(Basis.from_scale(e), ou), c)
	pose.call(0.12, Vector3(0, 0.13, 0), PEAU, Vector3(0.88, 1.15, 1.0))
	pose.call(0.125, Vector3(0, 0.17, -0.02), Color(0.10, 0.08, 0.06), Vector3(0.93, 1.0, 1.0))
	for x in [-0.042, 0.042]:
		pose.call(0.022, Vector3(x, 0.145, 0.105), Color(0.85, 0.83, 0.76), Vector3.ONE)
		pose.call(0.010, Vector3(x, 0.152, 0.124), SOMBRE, Vector3.ONE)
	pose.call(0.022, Vector3(0, 0.115, 0.122), PEAU.darkened(0.1), Vector3(0.8, 1.3, 1.0))
	pose.call(0.030, Vector3(0, 0.065, 0.098), SANG, Vector3(1.0, 0.7, 0.5))
	pose.call(0.075, Vector3(0, 0.0, -0.01), SANG, Vector3(1.0, 0.6, 1.0))


## Porte blindée dans un éperon de roche ; un liseré et un lecteur de la couleur de sa carte.
func _entree(id: String) -> void:
	var c: Color = DB.CARTES_ACCES[SousSol.PLANS[id]["carte"]]
	var roc := Color(0.27, 0.26, 0.25)
	for i in 13:
		var a := lerpf(-0.15, PI + 0.15, i / 12.0)
		var m := SphereMesh.new()
		m.radius = 1.55 + 0.35 * sin(i * 2.7)
		m.height = m.radius * 2.0
		m.radial_segments = 7
		m.rings = 4
		_ajout(m, Transform3D(Basis.from_euler(Vector3(i, i * 1.7, i * 0.6)) , Vector3(cos(a) * 3.7, sin(a) * 3.9 - 0.2, -1.2 - 2.0 * maxf(sin(a), 0.0) + 0.4 * sin(i * 1.3))), roc if i % 3 else roc.darkened(0.15))
	_bo(3.7, Vector3(0, 0.6, -3.3), roc, Vector3(1.15, 1.0, 0.8))
	_boite(Vector3(5.4, 0.6, 1.0), Vector3(0, 4.0, 0), BETON)
	for x in [-2.4, 2.4]:
		_boite(Vector3(0.6, 4.0, 1.0), Vector3(x, 2.0, 0), BETON)
	_boite(Vector3(4.2, 3.7, 0.3), Vector3(0, 1.85, -0.1), Color(0.24, 0.26, 0.28))
	_boite(Vector3(0.06, 3.7, 0.34), Vector3(0, 1.85, -0.1), SOMBRE)
	for x in [-1.05, 1.05]:
		for y in [0.8, 1.9, 3.0]:
			_boite(Vector3(1.7, 0.16, 0.38), Vector3(x, y, -0.1), Color(0.31, 0.33, 0.35))
	for i in 10:
		_boite(Vector3(0.28, 0.28, 0.04), Vector3(-1.89 + i * 0.42, 0.24, 0.07), ALERTE if i % 2 else SOMBRE, Vector3(0, 0, 0.6))
	_boite(Vector3(4.2, 0.10, 0.06), Vector3(0, 3.62, 0.53), _vif(c, 2.2))
	for x in [-2.06, 2.06]:
		_boite(Vector3(0.08, 3.6, 0.06), Vector3(x, 1.8, 0.53), _vif(c, 2.2))
	_boite(Vector3(0.40, 0.60, 0.16), Vector3(2.42, 1.35, 0.55), SOMBRE)
	_boite(Vector3(0.28, 0.20, 0.03), Vector3(2.42, 1.46, 0.64), _vif(c, 2.2))
	_boite(Vector3(0.28, 0.03, 0.05), Vector3(2.42, 1.22, 0.64), INOX)
	_solide(Vector3(5.4, 4.4, 1.0), Vector3(0, 2.2, -0.1))
	_solide(Vector3(7.6, 3.6, 4.4), Vector3(0, 1.6, -3.0))
	for x in [-3.8, 3.8]:
		_solide(Vector3(2.4, 3.0, 2.2), Vector3(x, 1.4, -1.2))


func _construire(type: String) -> void:
	if type.begins_with("#entree_"):
		_entree(type.trim_prefix("#entree_"))
		return
	match type.trim_prefix("#l_"):
		"paillasse", "paillasse_fioles", "microscope":
			_boite(Vector3(2.4, 0.06, 0.8), Vector3(0, 0.93, 0), INOX)
			_boite(Vector3(2.3, 0.75, 0.7), Vector3(0, 0.52, -0.02), BLANC)
			for x in [-0.77, 0.0, 0.77]:
				_boite(Vector3(0.7, 0.62, 0.02), Vector3(x, 0.52, 0.345), BLANC.darkened(0.12))
				_boite(Vector3(0.2, 0.025, 0.03), Vector3(x, 0.74, 0.37), SOMBRE)
			_solide(Vector3(2.4, 0.96, 0.8), Vector3(0, 0.48, 0))
			if type == "#l_paillasse_fioles":
				for i in 9:
					_fiole(Vector3(-1.0 + i * 0.25, 0.96, 0.15 * sin(i * 2.0)), i)
				_boite(Vector3(1.2, 0.05, 0.2), Vector3(0.3, 1.4, -0.28), INOX)
				for i in 6:
					_fiole(Vector3(-0.2 + i * 0.2, 1.425, -0.28), i + 2)
				for x in [-0.28, 0.88]:
					_boite(Vector3(0.04, 0.45, 0.04), Vector3(x, 1.18, -0.28), INOX)
			elif type == "#l_microscope":
				_boite(Vector3(0.26, 0.05, 0.32), Vector3(-0.4, 0.985, 0), SOMBRE)
				_boite(Vector3(0.07, 0.42, 0.09), Vector3(-0.4, 1.2, -0.12), BLANC)
				_cy(0.045, 0.34, Vector3(-0.4, 1.35, 0.02), SOMBRE, Vector3(0.45, 0, 0))
				_boite(Vector3(0.2, 0.02, 0.2), Vector3(-0.4, 1.10, 0.04), INOX)
				for i in 4:
					_boite(Vector3(0.12, 0.012, 0.09), Vector3(0.25 + i * 0.17, 0.968, 0.1 * (i % 2)), _vif(Color(0.75, 0.15, 0.18) if i % 2 else Color(0.35, 0.75, 0.45), 0.2))
				_boite(Vector3(0.34, 0.02, 0.26), Vector3(0.8, 0.97, -0.2), Color(0.86, 0.84, 0.76), Vector3(0, 0.3, 0))
		"ordinateur":
			_boite(Vector3(1.6, 0.05, 0.75), Vector3(0, 0.75, 0), BETON)
			_pieds(1.6, 0.75, 0.73, SOMBRE)
			for x in [-0.36, 0.36]:
				_boite(Vector3(0.62, 0.40, 0.04), Vector3(x, 1.14, -0.15), SOMBRE, Vector3(0, -x * 0.5, 0))
				_boite(Vector3(0.56, 0.34, 0.02), Vector3(x * 0.985, 1.14, -0.125), _vif(Color(0.20, 0.75, 0.55), 1.1), Vector3(0, -x * 0.5, 0))
				_boite(Vector3(0.08, 0.18, 0.08), Vector3(x, 0.86, -0.17), SOMBRE)
			_boite(Vector3(0.5, 0.025, 0.17), Vector3(0, 0.79, 0.17), SOMBRE)
			_boite(Vector3(0.22, 0.45, 0.45), Vector3(0.6, 0.24, -0.05), SOMBRE)
			_solide(Vector3(1.6, 0.78, 0.75), Vector3(0, 0.39, 0))
		"console":
			_boite(Vector3(2.6, 0.85, 0.6), Vector3(0, 0.42, -0.1), Color(0.34, 0.37, 0.40))
			_boite(Vector3(2.6, 0.08, 0.8), Vector3(0, 0.93, 0.02), INOX, Vector3(0.35, 0, 0))
			for i in 24:
				_boite(Vector3(0.07, 0.03, 0.06), Vector3(-1.1 + (i % 12) * 0.2, 0.94 + (i / 12) * 0.09, 0.2 - (i / 12) * 0.24), _vif([Color(1.0, 0.2, 0.12), Color(0.25, 1.0, 0.35), Color(1.0, 0.75, 0.15)][(i * 7) % 3], 1.4), Vector3(0.35, 0, 0))
			_boite(Vector3(2.6, 0.7, 0.1), Vector3(0, 1.45, -0.35), SOMBRE)
			for x in [-0.84, 0.0, 0.84]:
				_boite(Vector3(0.76, 0.56, 0.02), Vector3(x, 1.45, -0.29), _vif(Color(0.16, 0.45, 0.75), 1.1))
			_solide(Vector3(2.6, 1.8, 0.8), Vector3(0, 0.9, -0.05))
		"ecrans":
			_boite(Vector3(4.2, 2.5, 0.15), Vector3(0, 1.65, -0.1), SOMBRE)
			for i in 12:
				var c: Color = [Color(0.14, 0.42, 0.70), Color(0.12, 0.55, 0.42), Color(0.62, 0.14, 0.12), Color(0.10, 0.12, 0.14)][(i * 5) % 4]
				_boite(Vector3(0.96, 0.72, 0.03), Vector3(-1.53 + (i % 4) * 1.02, 0.86 + (i / 4) * 0.79, -0.01), _vif(c, 1.0))
			_solide(Vector3(4.2, 2.9, 0.3), Vector3(0, 1.45, -0.1))
		"cuve": _cuve(Color(0, 0, 0, 0))
		"cuve_verte": _cuve(Color(0.30, 0.95, 0.35, 0.45))
		"cuve_blob": _cuve(Color(0.35, 0.85, 0.95, 0.28))
		"cuve_corps": _cuve(Color(0.45, 0.95, 0.40, 0.28))
		"cuve_brisee": _cuve(Color(0, 0, 0, 0), true)
		"cryo":
			_boite(Vector3(1.1, 2.5, 0.9), Vector3(0, 1.25, -0.1), BLANC)
			_boite(Vector3(0.8, 1.9, 0.08), Vector3(0, 1.35, 0.38), _vif(Color(0.55, 0.85, 1.0, 0.5), 0.35))
			_bo(0.13, Vector3(0, 1.95, 0.36), PEAU.lerp(Color(0.5, 0.7, 0.9), 0.5), Vector3(0.9, 1.2, 0.5))
			_boite(Vector3(0.9, 0.12, 0.12), Vector3(0, 0.3, 0.4), SOMBRE)
			_solide(Vector3(1.1, 2.5, 1.0), Vector3(0, 1.25, -0.05))
		"operation", "dissection":
			_boite(Vector3(0.85, 0.10, 2.1), Vector3(0, 0.90, 0), INOX)
			_boite(Vector3(0.78, 0.06, 2.0), Vector3(0, 0.96, 0), Color(0.22, 0.36, 0.34))
			_cy(0.13, 0.75, Vector3(0, 0.5, 0), INOX)
			_boite(Vector3(0.6, 0.12, 1.1), Vector3(0, 0.06, 0), SOMBRE)
			for z in [-0.6, 0.1, 0.75]:
				_boite(Vector3(0.88, 0.02, 0.08), Vector3(0, 0.995, z), Color(0.28, 0.17, 0.10))
			for i in 5:
				_bo(0.11, Vector3(sin(i * 2.2) * 0.24, 0.985, cos(i * 1.4) * 0.7), SANG, Vector3(1.0, 0.12, 1.4))
			_solide(Vector3(0.85, 1.0, 2.1), Vector3(0, 0.5, 0))
		"fauteuil":
			_boite(Vector3(0.7, 0.12, 0.7), Vector3(0, 0.55, 0), Color(0.26, 0.15, 0.11))
			_boite(Vector3(0.7, 1.05, 0.12), Vector3(0, 1.1, -0.34), Color(0.26, 0.15, 0.11), Vector3(-0.12, 0, 0))
			for x in [-0.4, 0.4]:
				_boite(Vector3(0.12, 0.08, 0.7), Vector3(x, 0.85, 0), INOX)
				_boite(Vector3(0.15, 0.03, 0.09), Vector3(x, 0.90, 0.22), Color(0.36, 0.22, 0.12))
				_boite(Vector3(0.06, 0.3, 0.06), Vector3(x, 0.68, 0.25), INOX)
			_boite(Vector3(0.44, 0.09, 0.03), Vector3(0, 1.5, -0.28), Color(0.36, 0.22, 0.12))
			_cy(0.17, 0.07, Vector3(0, 1.78, -0.3), INOX)
			_barre(Vector3(0, 1.8, -0.3), Vector3(0.5, 2.2, -0.6), 0.02, SOMBRE)
			_cy(0.14, 0.5, Vector3(0, 0.25, 0), INOX)
			_cy(0.42, 0.06, Vector3(0, 0.03, 0), SOMBRE)
			_bo(0.16, Vector3(0.1, 0.615, 0.1), SANG, Vector3(1, 0.1, 1.2))
			_solide(Vector3(0.9, 1.7, 0.9), Vector3(0, 0.85, -0.05))
		"brancard":
			_boite(Vector3(0.7, 0.12, 1.95), Vector3(0, 0.80, 0), BLANC)
			_boite(Vector3(0.5, 0.09, 0.35), Vector3(0, 0.90, -0.75), BLANC.darkened(0.1))
			for x in [-0.36, 0.36]:
				_barre(Vector3(x, 0.98, -0.9), Vector3(x, 0.98, 0.9), 0.018, INOX)
				_barre(Vector3(x, 0.74, -0.8), Vector3(x, 0.12, 0.7), 0.02, INOX)
				_barre(Vector3(x, 0.74, 0.8), Vector3(x, 0.12, -0.7), 0.02, INOX)
				for z in [-0.7, 0.7]:
					_cy(0.07, 0.04, Vector3(x, 0.07, z), SOMBRE, Vector3(0, 0, PI / 2))
			_bo(0.2, Vector3(0.05, 0.862, 0.1), SANG, Vector3(1, 0.05, 1.8))
			_solide(Vector3(0.75, 0.95, 1.95), Vector3(0, 0.47, 0))
		"perfusion":
			_cy(0.025, 1.95, Vector3(0, 0.98, 0), INOX)
			for a in 4:
				_barre(Vector3(0, 0.12, 0), Vector3(sin(a * PI / 2) * 0.3, 0.03, cos(a * PI / 2) * 0.3), 0.018, INOX)
			_barre(Vector3(-0.2, 1.94, 0), Vector3(0.2, 1.94, 0), 0.015, INOX)
			_boite(Vector3(0.15, 0.24, 0.05), Vector3(-0.18, 1.78, 0), _vif(Color(0.60, 0.05, 0.06), 0.1))
			_boite(Vector3(0.15, 0.24, 0.05), Vector3(0.18, 1.78, 0), Color(0.75, 0.90, 0.70, 0.6))
			_barre(Vector3(-0.18, 1.66, 0), Vector3(-0.35, 0.7, 0.3), 0.008, SANG)
		"chariot":
			for y in [0.35, 0.85]:
				_boite(Vector3(0.9, 0.03, 0.5), Vector3(0, y, 0), INOX)
			_pieds(0.9, 0.5, 0.95, INOX, 0.03)
			for i in 7:
				_boite(Vector3(0.02, 0.012, 0.18 + 0.04 * (i % 3)), Vector3(-0.32 + i * 0.09, 0.873, 0.02), INOX.lightened(0.2), Vector3(0, 0.1 * sin(i * 3.0), 0))
			_boite(Vector3(0.22, 0.05, 0.16), Vector3(0.3, 0.89, -0.05), SANG)
			_boite(Vector3(0.3, 0.02, 0.22), Vector3(0.28, 0.875, -0.05), INOX.darkened(0.2))
			for i in 3:
				_fiole(Vector3(-0.25 + i * 0.2, 0.365, 0), i)
			_solide(Vector3(0.9, 0.95, 0.5), Vector3(0, 0.47, 0))
		"bras":
			_cy(0.4, 0.3, Vector3(0, 0.15, 0), SOMBRE)
			_cy(0.25, 0.5, Vector3(0, 0.5, 0), ALERTE)
			_bo(0.24, Vector3(0, 0.85, 0), SOMBRE)
			_barre(Vector3(0, 0.85, 0), Vector3(0, 1.95, -0.45), 0.13, ALERTE, 12)
			_bo(0.2, Vector3(0, 1.95, -0.45), SOMBRE)
			_barre(Vector3(0, 1.95, -0.45), Vector3(0, 1.75, 0.75), 0.10, ALERTE, 12)
			_bo(0.13, Vector3(0, 1.75, 0.75), SOMBRE)
			for x in [-0.08, 0.08]:
				_barre(Vector3(x, 1.72, 0.78), Vector3(x * 0.4, 1.38, 0.86), 0.025, INOX)
			_solide(Vector3(0.8, 2.0, 0.8), Vector3(0, 1.0, 0))
		"armoire", "bocaux":
			var ouvert := type == "#l_bocaux"
			for x in [-0.72, 0.72]:
				_boite(Vector3(0.05, 2.1, 0.45), Vector3(x, 1.05, 0), INOX if ouvert else BLANC)
			_boite(Vector3(1.45, 2.1, 0.04), Vector3(0, 1.05, -0.21), INOX.darkened(0.3) if ouvert else BLANC)
			for k in 5:
				var y := 0.12 + k * 0.48
				_boite(Vector3(1.45, 0.04, 0.45), Vector3(0, y, 0), INOX if ouvert else BLANC)
				if k == 4:
					break
				for i in (4 if ouvert else 7):
					if not ouvert:
						_fiole(Vector3(-0.58 + i * 0.19, y + 0.02, 0.02), i + k * 2)
						continue
					var q := Vector3(-0.51 + i * 0.34, y + 0.17, 0.0)
					var jus: Color = [Color(0.55, 0.75, 0.30, 0.45), Color(0.80, 0.65, 0.30, 0.45), Color(0.45, 0.80, 0.75, 0.45)][(i + k) % 3]
					_cy(0.12, 0.28, q, _vif(jus, 0.25))
					_cy(0.125, 0.04, q + Vector3(0, 0.16, 0), SOMBRE)
					match (i * 3 + k) % 4:
						0: _bo(0.07, q, CHAIR, Vector3(1, 0.9, 1.2))
						1:
							_bo(0.055, q, Color(0.90, 0.88, 0.80))
							_bo(0.024, q + Vector3(0, 0, 0.045), Color(0.1, 0.2, 0.3))
						2: _bo(0.06, q, IVOIRE, Vector3(0.9, 1.2, 1))
						3: _bo(0.05, q, Color(0.40, 0.27, 0.53), Vector3(1, 1.6, 1))
			if not ouvert:
				_boite(Vector3(1.4, 2.0, 0.02), Vector3(0, 1.08, 0.225), VITRE)
			_solide(Vector3(1.5, 2.1, 0.5), Vector3(0, 1.05, 0))
		"morgue":
			_boite(Vector3(3.0, 2.5, 1.0), Vector3(0, 1.25, -0.6), INOX.darkened(0.35))
			for i in 9:
				var q := Vector3(-0.98 + (i % 3) * 0.98, 0.45 + (i / 3) * 0.8, -0.08)
				if i == 4:           # un tiroir est resté ouvert
					_boite(Vector3(0.8, 0.05, 2.0), q + Vector3(0, -0.2, 0.9), INOX)
					_bo(0.3, q + Vector3(0, -0.08, 0.7), BLANC, Vector3(0.85, 0.45, 2.6))
					_bo(0.14, q + Vector3(0, -0.12, 1.72), PEAU, Vector3(1.2, 0.6, 0.7))
				else:
					_boite(Vector3(0.9, 0.72, 0.06), q, INOX)
					_boite(Vector3(0.28, 0.04, 0.05), q + Vector3(0, 0.05, 0.05), SOMBRE)
			_solide(Vector3(3.0, 2.5, 1.0), Vector3(0, 1.25, -0.55))
		"casiers":
			for i in 5:
				var x := -0.9 + i * 0.45
				_boite(Vector3(0.43, 1.95, 0.5), Vector3(x, 0.98, 0), Color(0.24, 0.34, 0.38) if i != 3 else Color(0.21, 0.29, 0.33))
				for k in 4:
					_boite(Vector3(0.24, 0.015, 0.02), Vector3(x, 1.6 + k * 0.05, 0.255), SOMBRE)
				_boite(Vector3(0.03, 0.14, 0.03), Vector3(x + 0.15, 1.0, 0.26), INOX)
			_solide(Vector3(2.25, 1.95, 0.5), Vector3(0, 0.98, 0))
		"centrifugeuse":
			_cy(0.5, 0.85, Vector3(0, 0.43, 0), BLANC)
			_cy(0.45, 0.08, Vector3(0, 0.88, 0), SOMBRE)
			_bo(0.44, Vector3(0, 0.90, 0), Color(0.65, 0.88, 0.92, 0.3), Vector3(1, 0.5, 1))
			for i in 6:
				_cy(0.035, 0.16, Vector3(sin(i * TAU / 6) * 0.24, 0.96, cos(i * TAU / 6) * 0.24), _vif(Color(0.75, 0.10, 0.12), 0.2), Vector3(cos(i * TAU / 6) * 0.5, 0, -sin(i * TAU / 6) * 0.5))
			_boite(Vector3(0.3, 0.16, 0.05), Vector3(0, 0.6, 0.49), _vif(Color(0.20, 0.75, 0.55), 1.0))
			_solide(Vector3(0.95, 1.1, 0.95), Vector3(0, 0.55, 0))
		"generateur":
			_boite(Vector3(2.6, 1.3, 1.2), Vector3(0, 0.75, 0), Color(0.56, 0.42, 0.10))
			_boite(Vector3(2.8, 0.12, 1.3), Vector3(0, 0.08, 0), SOMBRE)
			for i in 8:
				_boite(Vector3(0.05, 0.8, 0.03), Vector3(-1.05 + i * 0.14, 0.75, 0.61), SOMBRE)
			_boite(Vector3(0.7, 0.5, 0.05), Vector3(0.8, 0.9, 0.61), SOMBRE)
			for i in 3:
				_cy(0.05, 0.03, Vector3(0.6 + i * 0.2, 1.0, 0.65), _vif([Color(0.2, 1.0, 0.3), Color(1.0, 0.7, 0.1), Color(1.0, 0.15, 0.1)][i], 1.6), Vector3(PI / 2, 0, 0))
			_cy(0.09, 1.0, Vector3(-0.9, 1.85, -0.3), SOMBRE)
			_solide(Vector3(2.7, 1.5, 1.3), Vector3(0, 0.75, 0))
		"gaz":
			for i in 4:
				var q := Vector3(-0.54 + i * 0.36, 0, 0.05 * (i % 2))
				var c: Color = [Color(0.18, 0.36, 0.55), Color(0.52, 0.12, 0.10), Color(0.20, 0.42, 0.24), INOX][i]
				_cy(0.16, 1.35, q + Vector3(0, 0.68, 0), c)
				_bo(0.16, q + Vector3(0, 1.35, 0), c)
				_cy(0.04, 0.16, q + Vector3(0, 1.56, 0), SOMBRE)
			_boite(Vector3(1.5, 0.06, 0.05), Vector3(0, 1.0, 0.2), SOMBRE)
			_solide(Vector3(1.45, 1.6, 0.4), Vector3(0, 0.8, 0))
		"cage":
			_boite(Vector3(2.4, 0.12, 2.4), Vector3(0, 0.06, 0), SOMBRE)
			_boite(Vector3(2.4, 0.10, 2.4), Vector3(0, 2.45, 0), SOMBRE)
			for i in 11:
				for s in [-1.15, 1.15]:
					_cy(0.025, 2.35, Vector3(-1.15 + i * 0.23, 1.25, s), INOX, Vector3.ZERO, -1.0, 6)
					_cy(0.025, 2.35, Vector3(s, 1.25, -1.15 + i * 0.23), INOX, Vector3.ZERO, -1.0, 6)
			_boite(Vector3(0.16, 0.24, 0.12), Vector3(0.45, 1.2, 1.18), ALERTE)
			_solide(Vector3(2.4, 2.5, 2.4), Vector3(0, 1.25, 0))
		"baril", "barils":
			var debout := [Vector3.ZERO] if type == "#l_baril" else [Vector3(-0.8, 0, -0.3)]
			for q: Vector3 in debout:
				_cy(0.32, 0.95, q + Vector3(0, 0.475, 0), ALERTE)
				for y in [0.02, 0.33, 0.63, 0.94]:
					_cy(0.335, 0.035, q + Vector3(0, y, 0), SOMBRE)
				_boite(Vector3(0.24, 0.24, 0.02), q + Vector3(0, 0.48, 0.32), SOMBRE, Vector3(0, 0, PI / 4))
				_solide(Vector3(0.6, 0.95, 0.6), q + Vector3(0, 0.475, 0))
			if type == "#l_barils":
				for k in 2:
					var q := Vector3(0.1 + k * 0.75, 0.32, 0.35 * k - 0.1)
					_cy(0.32, 0.95, q, ALERTE, Vector3(PI / 2, k * 0.7, 0))
					_cy(0.335, 0.035, q, SOMBRE, Vector3(PI / 2, k * 0.7, 0))
					_solide(Vector3(0.6, 0.6, 0.95), q, Vector3(0, k * 0.7, 0))
				_bo(0.8, Vector3(0.5, 0.02, 0.9), _vif(Color(0.40, 0.95, 0.15), 0.9), Vector3(1.2, 0.03, 0.8))
		"caisse":
			_boite(Vector3(1.6, 1.1, 1.1), Vector3(0, 0.55, 0), Color(0.25, 0.30, 0.26))
			for x in [-0.72, 0.72]:
				_boite(Vector3(0.12, 1.14, 1.16), Vector3(x, 0.56, 0), SOMBRE)
			_boite(Vector3(1.64, 0.06, 1.14), Vector3(0, 0.82, 0), SOMBRE)
			_boite(Vector3(0.3, 0.3, 0.02), Vector3(0, 0.45, 0.56), ALERTE, Vector3(0, 0, PI / 4))
			_solide(Vector3(1.6, 1.12, 1.12), Vector3(0, 0.56, 0))
		"tuyau":
			_cy(0.28, 4.0, Vector3.ZERO, INOX.darkened(0.3), Vector3(0, 0, PI / 2))
			for x in [-1.95, 0.0, 1.95]:
				_cy(0.34, 0.12, Vector3(x, 0, 0), SOMBRE, Vector3(0, 0, PI / 2))
			_solide(Vector3(4.0, 0.56, 0.56), Vector3.ZERO)
		"cables":
			for k in 5:
				var c: Color = [SOMBRE, Color(0.45, 0.10, 0.08), SOMBRE, Color(0.12, 0.22, 0.40), ALERTE][k]
				for i in 12:
					var f := func(u: float) -> Vector3: return Vector3(-2.0 + u / 3.0, 0.03, sin(u * 0.5 + k * 1.3) * 0.28 + (k - 2) * 0.09)
					_barre(f.call(i), f.call(i + 1.0), 0.022, c, 5)
		"danger":
			_cy(0.03, 1.4, Vector3(0, 0.7, -0.03), INOX)
			_boite(Vector3(0.75, 0.75, 0.03), Vector3(0, 1.55, 0), SOMBRE)
			_boite(Vector3(0.69, 0.69, 0.03), Vector3(0, 1.55, 0.008), ALERTE)
			for i in 3:
				var a := i * TAU / 3
				var t := TorusMesh.new()
				t.inner_radius = 0.075
				t.outer_radius = 0.115
				_ajout(t, Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(1, 1, 0.25)), Vector3(sin(a) * 0.12, 1.54 + cos(a) * 0.12, 0.028)), SOMBRE)
			_solide(Vector3(0.7, 1.9, 0.12), Vector3(0, 0.95, 0))
		"mur", "mur_vitre", "mur_porte":
			var bas := Color(0.26, 0.40, 0.38)
			if type == "#l_mur":
				_boite(Vector3(4.0, 1.9, 0.2), Vector3(0, 2.05, 0), BLANC)
				_boite(Vector3(4.0, 1.1, 0.22), Vector3(0, 0.55, 0), bas)
				_solide(Vector3(4.0, 3.0, 0.22), Vector3(0, 1.5, 0))
			elif type == "#l_mur_vitre":
				_boite(Vector3(4.0, 1.0, 0.22), Vector3(0, 0.5, 0), bas)
				_boite(Vector3(4.0, 0.3, 0.22), Vector3(0, 2.85, 0), BLANC)
				_boite(Vector3(3.9, 1.7, 0.05), Vector3(0, 1.85, 0), VITRE)
				for x in [-1.95, 0.0, 1.95]:
					_boite(Vector3(0.1, 1.75, 0.16), Vector3(x, 1.85, 0), SOMBRE)
				_solide(Vector3(4.0, 3.0, 0.22), Vector3(0, 1.5, 0))
			else:
				for x in [-1.4, 1.4]:
					_boite(Vector3(1.2, 1.9, 0.2), Vector3(x, 2.05, 0), BLANC)
					_boite(Vector3(1.2, 1.1, 0.22), Vector3(x, 0.55, 0), bas)
					_solide(Vector3(1.2, 3.0, 0.22), Vector3(x, 1.5, 0))
				_boite(Vector3(1.6, 0.6, 0.2), Vector3(0, 2.7, 0), BLANC)
				for x in [-0.8, 0.8]:
					_boite(Vector3(0.08, 2.4, 0.28), Vector3(x, 1.2, 0), SOMBRE)
				_boite(Vector3(1.68, 0.08, 0.28), Vector3(0, 2.4, 0), SOMBRE)
				_solide(Vector3(1.6, 0.6, 0.22), Vector3(0, 2.7, 0))
		"porte_auto":
			_cadre(false)
			for x in [-0.95, 0.95]:
				for z in [-0.12, 0.12]:
					_boite(Vector3(0.1, 0.16, 0.03), Vector3(x, 1.25, z), _vif(Color(0.25, 0.85, 0.45), 1.2))
		"mur_vitre_porte":
			for x in [-1.4, 1.4]:
				_boite(Vector3(1.2, 1.0, 0.22), Vector3(x, 0.5, 0), Color(0.26, 0.40, 0.38))
				_boite(Vector3(1.15, 1.7, 0.05), Vector3(x, 1.85, 0), VITRE)
				_solide(Vector3(1.2, 3.0, 0.22), Vector3(x, 1.5, 0))
			_boite(Vector3(4.0, 0.3, 0.22), Vector3(0, 2.85, 0), BLANC)
			_boite(Vector3(1.6, 0.3, 0.05), Vector3(0, 2.55, 0), VITRE)
			for x in [-1.95, -0.8, 0.8, 1.95]:
				_boite(Vector3(0.1, 2.75, 0.24), Vector3(x, 1.375, 0), SOMBRE)
			_boite(Vector3(1.6, 0.08, 0.2), Vector3(0, 2.4, 0), SOMBRE)
			_solide(Vector3(1.6, 0.6, 0.22), Vector3(0, 2.7, 0))
		"mur_large":
			_cadre_large(false)
		"facade", "facade_fenetre", "facade_porte", "facade_auto", "facade_large":
			_facade(type.trim_prefix("#l_facade").trim_prefix("_"))
		"coin":
			_boite(Vector3(0.28, 3.75, 0.28), Vector3(0, 1.625, 0), BETON.darkened(0.12))
			_boite(Vector3(0.34, 0.1, 0.34), Vector3(0, 3.5, 0), SOMBRE)
			_solide(Vector3(0.28, 3.75, 0.28), Vector3(0, 1.625, 0))
		"vantail":
			_boite(Vector3(0.79, 2.36, 0.06), Vector3(0, 1.18, 0), INOX)
			for z in [-0.034, 0.034]:
				_boite(Vector3(0.5, 0.55, 0.01), Vector3(0, 1.65, z), SOMBRE)
				_boite(Vector3(0.79, 0.12, 0.01), Vector3(0, 1.05, z), ALERTE)
			_solide(Vector3(0.79, 2.36, 0.08), Vector3(0, 1.18, 0))
		"toit":
			_boite(Vector3(4.0, 0.2, 4.0), Vector3(0, 0.1, 0), Color(0.36, 0.38, 0.38))
			_boite(Vector3(4.0, 0.03, 4.0), Vector3(0, 0.21, 0), Color(0.27, 0.27, 0.26))
			for x in [-1, 1]:              # joints d'étanchéité
				_boite(Vector3(0.06, 0.06, 4.0), Vector3(x, 0.25, 0), SOMBRE)
			_panneaux(-0.005)
			_solide(Vector3(4.0, 0.22, 4.0), Vector3(0, 0.11, 0))
		"dalle_etage":
			_boite(Vector3(4.0, 0.18, 4.0), Vector3(0, -0.055, 0), Color(0.36, 0.38, 0.38))
			for i in 16:
				_boite(Vector3(0.97, 0.02, 0.97), Vector3(-1.5 + i % 4, 0.045, -1.5 + i / 4), BLANC if (i % 4 + i / 4) % 2 else Color(0.55, 0.62, 0.61))
			_panneaux(-0.15)
			_solide(Vector3(4.0, 0.2, 4.0), Vector3(0, -0.045, 0))
		"grillage":
			for i in 33:
				_boite(Vector3(0.015, 2.8, 0.015), Vector3(-2.0 + i * 0.125, 1.4, 0), INOX)
			for i in 23:
				_boite(Vector3(4.0, 0.015, 0.015), Vector3(0, i * 0.125, 0), INOX)
			for x in [-1.96, 1.96]:
				_cy(0.05, 3.0, Vector3(x, 1.5, 0), SOMBRE)
			_solide(Vector3(4.0, 3.0, 0.1), Vector3(0, 1.5, 0))
		"sol", "plafond":
			_boite(Vector3(4.0, 0.2, 4.0), Vector3(0, -0.06 if type == "#l_sol" else 0.1, 0), Color(0.36, 0.38, 0.38))
			for i in 16:
				if type == "#l_sol":
					_boite(Vector3(0.97, 0.02, 0.97), Vector3(-1.5 + i % 4, 0.045, -1.5 + i / 4), BLANC if (i % 4 + i / 4) % 2 else Color(0.55, 0.62, 0.61))
				else:
					_boite(Vector3(0.97, 0.02, 0.97), Vector3(-1.5 + i % 4, -0.005, -1.5 + i / 4), BLANC.darkened(0.15 * float((i * 7) % 5 == 0)))
			_solide(Vector3(4.0, 0.2, 4.0), Vector3(0, -0.045 if type == "#l_sol" else 0.09, 0))
		"pilier":
			_boite(Vector3(0.8, 6.0, 0.8), Vector3(0, 3.0, 0), BETON)
			for y in [0.3, 5.7]:
				_boite(Vector3(1.1, 0.6, 1.1), Vector3(0, y, 0), BETON.darkened(0.15))
			_solide(Vector3(0.9, 6.0, 0.9), Vector3(0, 3.0, 0))
		"passerelle":
			_boite(Vector3(4.0, 0.1, 1.8), Vector3(0, -0.05, 0), INOX.darkened(0.35))
			for z in [-0.88, 0.88]:
				for y in [0.55, 1.05]:
					_barre(Vector3(-2, y, z), Vector3(2, y, z), 0.025, ALERTE)
				for x in [-1.9, 0.0, 1.9]:
					_cy(0.03, 1.05, Vector3(x, 0.52, z), ALERTE)
				_solide(Vector3(4.0, 1.1, 0.06), Vector3(0, 0.55, z))
			_solide(Vector3(4.0, 0.1, 1.8), Vector3(0, -0.05, 0))
		"escalier":
			for i in 12:
				_boite(Vector3(1.8, 0.25, 0.4), Vector3(0, 0.125 + i * 0.25, 1.4 - i * 0.36), INOX.darkened(0.35))
			var pente := atan2(3.0, 4.32)
			_solide(Vector3(1.8, 0.2, 5.26), Vector3(0, 1.5, -0.5), Vector3(pente, 0, 0))
		"drap":
			_bo(0.3, Vector3(0, 0.14, 0.1), BLANC, Vector3(0.95, 0.75, 2.9))
			_bo(0.15, Vector3(0, 0.17, -0.82), BLANC, Vector3(1.0, 1.1, 1.2))
			_bo(0.14, Vector3(0, 0.18, 0.86), BLANC, Vector3(1.4, 1.3, 0.9))
			_bo(0.17, Vector3(0.02, 0.215, -0.80), SANG, Vector3(0.9, 0.75, 0.9))
			_bo(0.17, Vector3(0.05, 0.30, 0.05), SANG, Vector3(1.0, 0.4, 1.5))
		"sac":
			_bo(0.34, Vector3(0, 0.17, 0), Color(0.07, 0.07, 0.08), Vector3(0.95, 0.62, 2.9))
			_boite(Vector3(0.02, 0.012, 1.6), Vector3(0, 0.385, 0), INOX)
			_boite(Vector3(0.09, 0.005, 0.06), Vector3(0.08, 0.39, -0.6), Color(0.85, 0.80, 0.60))
		"tete":
			_tete(Vector3(0, 0.02, 0), Vector3(-0.2, 0.3, 0.5))
			_bo(0.2, Vector3(0.05, 0.012, 0), SANG, Vector3(1.4, 0.03, 1.1))
		"pique":
			_cy(0.035, 1.9, Vector3(0, 0.95, 0), BOIS3, Vector3.ZERO, 0.02, 7)
			_barre(Vector3(0, 1.55, 0.03), Vector3(0.01, 1.1, 0.035), 0.02, SANG)
			_tete(Vector3(0, 1.78, 0), Vector3(0.15, 0.1, 0.1))
			_solide(Vector3(0.15, 1.9, 0.15), Vector3(0, 0.95, 0))
		"membres":
			for k in 2:                 # une jambe et un bras
				var q := Vector3(k * 0.45 - 0.2, 0.08, 0.1 * k)
				var r := 0.075 - k * 0.025
				var plie := Vector3(0.12 - k * 0.35, 0.0, 0.42 - k * 0.12)
				_barre(q, q + plie, r, PEAU, 10)
				_bo(r, q + plie, PEAU)
				_barre(q + plie, q + plie + Vector3(-0.1 + k * 0.3, 0, 0.35 - k * 0.1), r * 0.8, PEAU, 10)
				_bo(r * 1.0, q + plie + Vector3(-0.1 + k * 0.3, 0, 0.38 - k * 0.1), PEAU, Vector3(1, 0.7, 1.6))
				_bo(r * 1.1, q, SANG)
				_bo(r * 0.4, q - plie.normalized() * r, IVOIRE)
			_bo(0.3, Vector3(0, 0.012, 0.05), SANG, Vector3(1.5, 0.03, 1.1))
		"os":
			_bo(0.13, Vector3(0.1, 0.13, 0), IVOIRE, Vector3(0.9, 1.0, 1.1))
			_boite(Vector3(0.11, 0.06, 0.09), Vector3(0.1, 0.035, 0.08), IVOIRE)
			for x in [-0.045, 0.045]:
				_bo(0.033, Vector3(0.1 + x, 0.125, 0.115), SOMBRE)
			for i in 7:
				var q := Vector3(sin(i * 2.4) * 0.45, 0.03, cos(i * 1.8) * 0.4)
				var d := Vector3(sin(i * 1.1), 0, cos(i * 1.1)) * 0.17
				_barre(q - d, q + d, 0.018, IVOIRE, 6)
				_bo(0.03, q - d, IVOIRE)
				_bo(0.03, q + d, IVOIRE)
		"crochets":
			_barre(Vector3(-1.2, 0, 0), Vector3(1.2, 0, 0), 0.05, SOMBRE)
			for x in [-0.8, 0.0, 0.8]:
				for i in 8:
					var t := TorusMesh.new()
					t.inner_radius = 0.022
					t.outer_radius = 0.04
					t.rings = 8
					t.ring_segments = 4
					_ajout(t, Transform3D(Basis.from_euler(Vector3(PI / 2, (i % 2) * PI / 2, 0)), Vector3(x, -0.08 - i * 0.065, 0)), INOX.darkened(0.3))
				for i in 6:
					var a := -0.2 + i * 0.6
					_barre(Vector3(x + sin(a) * 0.09, -0.74 - cos(a) * 0.09 + 0.09, 0), Vector3(x + sin(a + 0.6) * 0.09, -0.74 - cos(a + 0.6) * 0.09 + 0.09, 0), 0.016, INOX if i > 2 else SANG, 6)
		"oeufs":
			for i in 9:
				var h := 0.28 + 0.16 * absf(sin(i * 1.7))
				_bo(h * 0.62, Vector3(sin(i * 2.4) * 0.17 * sqrt(i) * 1.6, h * 0.6, cos(i * 2.4) * 0.17 * sqrt(i) * 1.6), _vif(Color(0.55, 0.26, 0.48) if i % 3 else Color(0.70, 0.38, 0.50), 0.25), Vector3(1, 1.35, 1))
			_bo(1.0, Vector3(0, 0.02, 0), CHAIR, Vector3(1.1, 0.07, 1.0))
			_solide(Vector3(1.3, 0.7, 1.3), Vector3(0, 0.35, 0))
		"chair":
			for i in 22:
				var r := 0.42 - i * 0.012
				_bo(r, Vector3(sin(i * 2.4) * 0.16 * sqrt(i), 0.12 + 0.10 * i * absf(cos(i * 1.3)), cos(i * 2.4) * 0.16 * sqrt(i)), [CHAIR, CHAIR.darkened(0.3), Color(0.55, 0.22, 0.24)][i % 3])
			for i in 5:
				var a := i * TAU / 5 + 0.4
				_barre(Vector3(sin(a) * 0.5, 0.15, cos(a) * 0.5), Vector3(sin(a + 0.3) * 1.7, 0.02, cos(a + 0.3) * 1.7), 0.07, CHAIR.darkened(0.3))
			_bo(0.13, Vector3(0.1, 1.15, 0.55), Color(0.88, 0.84, 0.66))
			_bo(0.055, Vector3(0.11, 1.16, 0.66), SOMBRE)
			_solide(Vector3(1.4, 1.6, 1.4), Vector3(0, 0.8, 0))
		"neon", "neon_clignote":
			_boite(Vector3(1.5, 0.07, 0.3), Vector3(0, -0.035, 0), INOX)
			for z in [-0.07, 0.07]:
				_cy(0.025, 1.4, Vector3(0, -0.09, z), _vif(Color(0.93, 0.98, 1.0), 3.0), Vector3(0, 0, PI / 2), -1.0, 8)
		"scialytique":
			_cy(0.03, 0.7, Vector3(0, 0.35, 0), INOX)
			_cy(0.42, 0.10, Vector3(0, -0.03, 0), BLANC)
			for i in 6:
				_cy(0.09, 0.03, Vector3(sin(i * TAU / 6) * 0.26, -0.09, cos(i * TAU / 6) * 0.26), _vif(Color(1.0, 0.97, 0.88), 3.0))
		"gyrophare":
			_cy(0.16, 0.10, Vector3(0, 0.05, 0), SOMBRE)
			_cy(0.12, 0.24, Vector3(0, 0.22, 0), _vif(Color(0.95, 0.10, 0.06), 2.0), Vector3.ZERO, 0.09)
			_solide(Vector3(0.3, 0.35, 0.3), Vector3(0, 0.17, 0))
		"lampe_rouge", "lampe_verte":
			_cy(0.03, 2.2, Vector3(0, 1.1, 0), SOMBRE)
			_cy(0.18, 0.05, Vector3(0, 0.025, 0), SOMBRE)
			_bo(0.13, Vector3(0, 2.25, 0), _vif(Color(1.0, 0.14, 0.08) if type == "#l_lampe_rouge" else Color(0.25, 1.0, 0.35), 2.0))
			_solide(Vector3(0.2, 2.3, 0.2), Vector3(0, 1.15, 0))
		"projecteur":
			for a in 3:
				_barre(Vector3(0, 1.5, 0), Vector3(sin(a * TAU / 3) * 0.6, 0, cos(a * TAU / 3) * 0.6), 0.025, SOMBRE)
			_cy(0.03, 0.7, Vector3(0, 1.75, 0), SOMBRE)
			for x in [-0.27, 0.27]:
				_boite(Vector3(0.44, 0.32, 0.14), Vector3(x, 2.1, 0), ALERTE)
				_boite(Vector3(0.38, 0.26, 0.02), Vector3(x, 2.1, 0.08), _vif(Color(1.0, 0.95, 0.82), 3.0))
			_solide(Vector3(0.7, 2.2, 0.7), Vector3(0, 1.1, 0))
		"lampadaire":
			_cy(0.10, 5.6, Vector3(0, 2.8, 0), SOMBRE, Vector3.ZERO, 0.06)
			_cy(0.22, 0.4, Vector3(0, 0.2, 0), SOMBRE)
			_barre(Vector3(0, 5.5, 0), Vector3(0, 5.75, 1.2), 0.05, SOMBRE)
			_boite(Vector3(0.3, 0.12, 0.7), Vector3(0, 5.7, 1.3), SOMBRE)
			_boite(Vector3(0.22, 0.04, 0.6), Vector3(0, 5.63, 1.3), _vif(Color(1.0, 0.86, 0.62), 3.0))
			_solide(Vector3(0.3, 5.6, 0.3), Vector3(0, 2.8, 0))
		"torche":
			_cy(0.045, 1.6, Vector3(0, 0.8, 0), BOIS3, Vector3.ZERO, 0.055, 7)
			_cy(0.08, 0.16, Vector3(0, 1.62, 0), SOMBRE)
			_solide(Vector3(0.15, 1.7, 0.15), Vector3(0, 0.85, 0))
		"bougies":
			for i in 6:
				var h := 0.12 + 0.05 * (i * 5 % 4)
				var q := Vector3(sin(i * 2.4) * 0.2, 0, cos(i * 2.4) * 0.2)
				_cy(0.045, h, q + Vector3(0, h / 2, 0), Color(0.82, 0.76, 0.60), Vector3.ZERO, -1.0, 8)
				_bo(0.018, q + Vector3(0, h + 0.035, 0), _vif(Color(1.0, 0.70, 0.25), 3.0), Vector3(1, 2.0, 1))
		"cristaux_violets": _cristaux(Color(0.45, 0.18, 0.85))
		"cristaux_bleus": _cristaux(Color(0.15, 0.42, 0.90))
		"cristaux_verts": _cristaux(Color(0.15, 0.75, 0.25))
		"champignons":
			for i in 7:
				var h := 0.25 + 0.35 * absf(sin(i * 1.9))
				var q := Vector3(sin(i * 2.4) * 0.13 * i, 0, cos(i * 2.4) * 0.13 * i) * 0.7
				_cy(0.04, h, q + Vector3(0, h / 2, 0), IVOIRE, Vector3.ZERO, 0.03, 7)
				_bo(0.16, q + Vector3(0, h, 0), _vif(Color(0.15, 0.70, 0.62), 0.9), Vector3(1, 0.5, 1))
