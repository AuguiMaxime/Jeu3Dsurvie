extends Node
## Prend des images du jeu pour vérifier l'apparence :
##   godot --path . res://tests/captures.tscn -- <dossier> [noms...]

var m: Monde
var dossier := "/tmp"
var voulues := []


func _ready() -> void:
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	dossier = a[0]
	voulues = a.slice(1)
	DirAccess.remove_absolute(Monde.chemin("captures"))
	Reseau.jouer_solo("captures", 42)
	while not (get_tree().current_scene is Monde and get_tree().current_scene.charge):
		await get_tree().process_frame
	m = get_tree().current_scene
	seed(5)
	for nom in ["village", "foret", "camp", "base", "nuit", "zombies", "animaux", "mer", "sac", "craft", "construction", "carte", "dialogue", "main", "portraits", "fond", "boussole", "postures", "marche", "blobs", "travail", "commerce"]:
		if voulues.is_empty() or nom in voulues:
			await call("_" + nom)
	DirAccess.remove_absolute(Monde.chemin("captures"))
	get_tree().quit()


func aller(p: Vector3, vers: Vector3, tangage := -0.12) -> void:
	p.y = m.gen.hauteur(p.x, p.z) + 0.1
	m.actions.teleporter(m.local, p)
	m.local.lacet = atan2(-(vers.x - p.x), -(vers.z - p.z))
	m.local.rotation.y = m.local.lacet + PI
	m.local.tangage = tangage
	m.local.cam_pivot.global_position = p + Vector3.UP * 1.62


func photo(nom: String, images := 6) -> void:
	for i in images:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dossier, nom], 0.9)
	print("photo ", nom)


func donner(o: Dictionary) -> void:
	for id in o:
		m.actions.donner(m.local, id, o[id], false)


func _village() -> void:
	m.ciel.heure = 9.5
	var v: Vector3 = m.lieu("village")["pos"]
	aller(v + Vector3(9, 0, 13), v, -0.1)
	await photo("village", 9)


func _foret() -> void:
	m.ciel.heure = 16.0
	var mieux := Vector3.ZERO
	var n := 0
	for k in 300:
		var p := Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		var c := m.nature.autour(p, 18.0, ["arbre"]).size()
		if c > n and m.nature.autour(p, 3.0).is_empty():
			n = c
			mieux = p
	aller(mieux, mieux + Vector3(10, 0, 4), -0.05)
	await photo("foret", 9)


func _camp() -> void:
	m.ciel.heure = 18.6
	var c: Vector3 = m.lieu("camp")["pos"]
	aller(c + Vector3(24, 0, 1), c, -0.12)
	m.local.en_cage = true
	await photo("camp", 9)
	m.local.en_cage = false


func _base() -> void:
	m.ciel.heure = 11.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var v: Vector3 = m.lieu("village")["pos"]
	var p := v + Vector3(0, 0, 50)
	for k in 500:
		p = Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		var h := m.gen.hauteur(p.x, p.z)
		if h > 3 and h < 20 and m.gen.normale(p.x, p.z).y > 0.997 and m.gen._libre(p.x, p.z, 40):
			break
	for i in m.nature.autour(p, 13.0):
		m.nature.recolter(i)
	p.y = m.gen.hauteur(p.x, p.z) + 0.3
	var s := m.structures
	var t := Transform3D(Basis(), p)
	for d in [Vector3.ZERO, Vector3(3, 0, 0)]:
		s.poser("fondation", t.translated(d))
	for w in [["mur_porte", 0, 1.5, 0], ["mur_fenetre", 3, 1.5, 0], ["mur", 0, -1.5, 0], ["mur", 3, -1.5, 0], ["mur", -1.5, 0, 1], ["mur_fenetre", 4.5, 0, 1]]:
		s.poser(w[0], Transform3D(Basis(Vector3.UP, w[3] * PI / 2), p + Vector3(w[1], 0, w[2])))
	s.poser("toit", t.translated(Vector3(0, 2.8, 0)))
	s.poser("etage", t.translated(Vector3(3, 2.8, 0)))
	var k := 0
	for q in [["feu", 0, 5], ["etabli", -4, 3], ["four", 7.5, 3], ["coffre", -4, 0], ["torchere", 2, 4.5], ["lit", 7.5, -1], ["escalier", 4, 6.5]]:
		var o := Vector3(p.x + q[1], 0, p.z + q[2])
		o.y = m.gen.hauteur(o.x, o.z)
		s.poser(q[0], Transform3D(Basis(), o))
	for i in 3:
		for piece in [["palissade", -8.0], ["pieux", -10.0]]:
			var o := Vector3(p.x + piece[1], 0, p.z - 3 + i * 3)
			o.y = m.gen.hauteur(o.x, o.z)
			s.poser(piece[0], Transform3D(Basis(Vector3.UP, -PI / 2), o))
	aller(p + Vector3(-3, 0, 5), p + Vector3(1, 0, 0), -0.1)
	await get_tree().create_timer(2.0).timeout
	await photo("base", 8)


func _nuit() -> void:
	m.ciel.heure = 23.5
	donner({"torche": 1})
	for i in 8:
		if m.local.fiche["inv"][i] != null and m.local.fiche["inv"][i]["id"] == "torche":
			m.actions.choisir(i)
	await photo("nuit", 9)


func _zombies() -> void:
	m.ciel.heure = 13.0
	var p := m.local.global_position
	var f := m.local.avant_camera()
	var i := 0
	for t in ["rodeur", "coureur", "brute"]:
		var q := p + f * 4.5 + f.cross(Vector3.UP) * (i - 0.6) * 1.9
		q.y = m.gen.hauteur(q.x, q.z) + 0.1
		var z := m.entites.creer("zombie", {"type": t}, q, m.local.lacet)
		z.set_physics_process(false)
		z.action(z.clips["marche"], 1.0)
		i += 1
	m.local.en_cage = true
	await photo("zombies", 9)


func _animaux() -> void:
	m.ciel.heure = 13.0
	for z in m.entites.de_genre("zombie"):
		m.entites.retirer(z.eid)
	var p := m.local.global_position
	var f := m.local.avant_camera()
	var i := 0
	for t in ["loup", "cerf", "biche"]:
		var q := p + f * 5.0 + f.cross(Vector3.UP) * (i - 0.8) * 2.4
		q.y = m.gen.hauteur(q.x, q.z) + 0.1
		var a := m.entites.creer("animal", {"type": t, "maitre": m.local.ident, "ordre": "rester", "poste": q}, q, m.local.lacet + 0.9)
		a.poste = q
		i += 1
	await photo("animaux", 9)


func _mer() -> void:
	m.ciel.heure = 7.2
	for k in 4000:
		var p := Vector3(randf_range(-450, 450), 0, randf_range(-450, 450))
		if absf(m.gen.hauteur(p.x, p.z) - 1.2) < 0.2 and p.length() > 380 and m.gen.hauteur(p.x * 1.05, p.z * 1.05) < -2.0:
			aller(p, p * 1.3, -0.1)
			break
	await photo("mer", 9)


func _remplir() -> void:
	donner({"bois": 34, "pierre": 21, "fibre": 18, "branche": 12, "hache_pierre": 1, "pioche_pierre": 1, "machette": 1, "arc": 1, "fleche": 30, "fusil": 1, "cartouche": 8, "viande_cuite": 3, "eau_propre": 1, "antidote": 1, "collier": 2, "cuir": 6, "ferraille": 9, "lingot_fer": 4, "manteau": 1, "tissu": 3, "champignon": 5, "fleur": 4, "planche": 10, "corde": 5})


func _sac() -> void:
	_remplir()
	await get_tree().create_timer(0.5).timeout
	m.interface.ouvrir_menu("Sac")
	m.interface._montrer_objet("machette")
	await photo("sac")


func _craft() -> void:
	m.interface.ouvrir_menu("Fabrication")
	m.interface._cat["Fabrication"] = "Armes"
	m.interface._maj_page()
	await photo("craft")


func _construction() -> void:
	m.interface.ouvrir_menu("Construction")
	await photo("construction")


func _carte() -> void:
	m.interface.ouvrir_menu("Carte")
	await photo("carte")
	m.interface.fermer_menu()


func _dialogue() -> void:
	m.ciel.heure = 9.0
	var mado: Entite = m.entites.de_genre("pnj")[0]
	aller(mado.global_position + mado.avant() * 2.2, mado.global_position, -0.08)
	m.actions._parler(m.local, mado)
	await photo("dialogue", 9)
	m.interface._dialogue.visible = false


## Gros plans pour vérifier les mains et les créatures.
func _cam(de: Vector3, vers: Vector3) -> Camera3D:
	var c := Camera3D.new()
	c.fov = 45
	m.add_child(c)
	c.look_at_from_position(de, vers)
	c.make_current()
	return c


func _main() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	var c := _cam(j.global_position + j.avant() * 2.4 + Vector3.UP * 1.3 - j.avant().cross(Vector3.UP) * -1.4, j.global_position + Vector3.UP * 1.0)
	j.set_physics_process(false)
	for id in ["hache_pierre", "torche", "arc", "fusil", "machette", "lance"]:
		j.tenir(id)
		j.viser = id in ["arc", "fusil"]
		for k in 20:
			j.animer(0.1)
		await photo("main_" + id, 5)
	c.queue_free()
	m.interface._hud.visible = true


func _portraits() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var p := m.local.global_position + Vector3(0, 0, 8)
	var i := 0
	for t in ["rodeur", "coureur", "brute", "loup"]:
		var q := p + Vector3(i * 1.7, 0, 0)
		q.y = m.gen.hauteur(q.x, q.z)
		var e := m.entites.creer("zombie" if t != "loup" else "animal", {"type": t}, q, 0.0)
		e.set_physics_process(false)
		e.action(e.clips["marche" if i % 2 == 0 else "attaque"], 1.0)
		i += 1
	_cam(p + Vector3(2.6, 2.0, 6.2), p + Vector3(2.6, 1.0, 0))
	await photo("portraits", 8)


## Image du menu principal (à faire après "base") : copier fond.jpg dans assets/fond_menu.jpg
func _fond() -> void:
	m.ciel.heure = 19.35
	m.interface._hud.visible = false
	var p := m.local.global_position
	m.local.lacet += 0.0
	var a := m.local.avant_camera()
	var c := _cam(p - a * 3.4 - a.cross(Vector3.UP) * 4.2 + Vector3.UP * 1.7, p + a * 6.0 - a.cross(Vector3.UP) * 3.4 + Vector3.UP * 1.9)
	c.fov = 62
	await photo("fond", 12)
	c.queue_free()


## Le camp et le village dans la même direction : leurs noms ne doivent pas se superposer.
func _boussole() -> void:
	m.ciel.heure = 10.0
	for i in m.gen.lieux.size():
		m.interface.carte.decouverts[i] = true
	var v: Vector3 = m.lieu("village")["pos"]
	var c: Vector3 = m.lieu("camp")["pos"]
	aller(v + (v - c).normalized() * 60.0, v, -0.1)
	await photo("boussole", 9)


## Une même vue de côté pour chaque posture du joueur.
func _postures() -> void:
	m.ciel.heure = 11.0
	m.interface._hud.visible = false
	var j := m.local
	var p := j.global_position
	j.set_physics_process(false)
	j.tenir("hache_pierre")
	j.rotation.y = PI / 2
	j.lacet = j.rotation.y - PI
	var c := _cam(p + Vector3(0.8, 1.1, 3.0), p + Vector3(0, 0.85, 0))
	for cas: Array in [["debout", 0.0, false, ""], ["accroupi", 0.0, true, ""], ["accroupi_marche", 1.7, true, ""], ["marche", 1.9, false, ""], ["trot", 3.3, false, ""], ["course", 5.9, false, ""], ["recul", -1.9, false, ""], ["coup1", 0.0, false, "attaque"], ["coup2", 0.0, false, "-"], ["coup_fini", 0.0, false, "-"]]:
		j.accroupi = cas[2]
		if cas[3] == "attaque":
			j.action(j.clips["attaque"], 1.25)
		# Rien n'est dessiné pendant l'attente : lancer avec --fixed-fps 60 pour garder la bonne durée.
		RenderingServer.render_loop_enabled = false
		for k in 24 if cas[3] == "" else (9 if cas[0] != "coup_fini" else 60):
			j._avant = j.position - j.avant() * cas[1] / 60.0
			j.animer(1.0 / 60.0)
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await photo("p_" + cas[0], 1)
	c.queue_free()
	j.set_physics_process(true)
	m.interface._hud.visible = true


## Le coin du marché, avec Basile, Zora et les blobs à vendre.
func _marche() -> void:
	m.ciel.heure = 10.5
	var v: Vector3 = m.lieu("village")["pos"]
	aller(v + Vector3(3.5, 0, -3.5), v + Vector3(4.2, 0, -12), -0.1)
	await get_tree().create_timer(1.5).timeout
	await photo("marche", 6)
	m.interface._hud.visible = false
	var c := _cam(v + Vector3(6, 26, -4), v + Vector3(3, 0, -9))
	await photo("marche_dessus", 4)
	c.queue_free()
	m.interface._hud.visible = true


func _exemple(t: String, yeux: int, p: Vector3, d := {}) -> Blob:
	p.y = m.gen.hauteur(p.x, p.z) + 0.1
	var x := {"nom": LangueBlob.nom(), "teinte": t, "yeux": yeux, "antennes": 1 + yeux % 2, "taille": 1.0, "don": "bois", "zone": p}
	x.merge(d, true)
	return m.entites.creer("blob", x, p, m.local.lacet)


## Un groupe sauvage, curieux du joueur.
func _blobs() -> void:
	m.ciel.heure = 15.5
	var p := m.local.global_position
	for k in 600:
		p = Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))
		if m.gen.hauteur(p.x, p.z) > 3 and m.gen.normale(p.x, p.z).y > 0.99 and m.gen._libre(p.x, p.z, 40) and m.nature.autour(p, 9.0, ["arbre", "rocher"]).is_empty():
			break
	aller(p, p + Vector3(4, 0, 6), -0.16)
	var f := m.local.avant_camera()
	var d := f.cross(Vector3.UP)
	var i := 0
	for x: Array in [["violet", 1], ["vert", 2], ["orange", 3], ["bleu", 1], ["rose", 2]]:
		var b := _exemple(x[0], x[1], p + f * (3.0 + (i % 2) * 0.9) + d * (i - 1.6) * 1.05)
		b.changer_ordre("suivre", b.global_position)
		b.set_physics_process(false)
		b.etat = ["repos", "salue", "repos", "course", "assomme"][i]
		b.rotation.y = m.local.lacet + randf_range(-0.4, 0.4)
		for k in 60:
			b.corps.animer(1.0 / 60.0, b.etat, 3.0, 0)
		if i in [0, 1]:
			b.dire(["Blob ?", "Blob blob !"][i])
			b.corps.animer(0.1, b.etat, 0.0, 0)
			b._bulle.scale = Vector3.ONE
		i += 1
	await photo("blobs", 6)


## Chacun son métier, en gros plan.
func _travail() -> void:
	m.ciel.heure = 11.0
	for b in m.entites.de_genre("blob"):
		if b.global_position.distance_to(m.local.global_position) < 40.0:
			m.entites.retirer(b.eid)
	var p := m.local.global_position + m.local.avant_camera() * 5.0
	var i := 0
	for x: Array in [["orange", 1, "bois", "frappe", 0], ["bleu", 2, "mine", "frappe", 0], ["jaune", 3, "cueillette", "cueille", 1], ["gris", 1, "atelier", "repos", 0], ["vert", 2, "entretien", "salue", 2], ["violet", 1, "bois", "dort", 0]]:
		var b := _exemple(x[0], x[1], p + Vector3((i - 2.5) * 1.25, 0, 0.4 * (i % 2)), {"maitre": m.local.ident, "ordre": x[2]})
		b.set_physics_process(false)
		b.rotation.y = 0.5 - i * 0.2
		for k in 70:
			b.corps.animer(1.0 / 60.0, x[3], 1.4, x[4])
		i += 1
	m.interface._hud.visible = false
	var c := _cam(p + Vector3(0, 1.7, 7.0), p + Vector3(0, 0.6, 0))
	await photo("travail", 6)
	c.queue_free()
	m.interface._hud.visible = true
	m.interface.ouvrir_menu("Blobs")
	await photo("page_blobs", 5)
	m.interface.fermer_menu()


func _commerce() -> void:
	m.local.fiche["argent"] = 640
	_remplir()
	var b: Pnj = m.entites.de_genre("pnj").filter(func(x): return x.donnees.get("rayon", "") == "Ressources")[0]
	aller(b.global_position + Vector3(0, 0, 2.8), b.global_position)
	_exemple("rose", 2, b.global_position + Vector3(-1.5, 0, 3.5), {"maitre": m.local.ident, "niveau": 3})
	await get_tree().create_timer(0.4).timeout
	m.commerce.ouvrir(m.local, "village", "Ressources")
	await photo("commerce", 5)
	m.commerce.ouvrir(m.local, "village", "Blobs")
	await photo("commerce_blobs", 5)
	m.interface.commerce.fermer()
