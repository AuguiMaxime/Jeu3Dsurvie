class_name Bandit
extends Soldat
## Pillard sans faction : il tient un repaire, ou se cache près d'un faux appel à l'aide (voir Annexes).

const TENUES := [{"haut": 1, "c_haut": 2, "bas": 1, "c_bas": 2, "chaussures": 1, "gants": 1, "sac": 0}, {"haut": 2, "c_haut": 4, "bas": 0, "c_bas": 0, "chaussures": 1, "gants": 0, "sac": 0}, {"haut": 1, "c_haut": 0, "bas": 0, "c_bas": 4, "chaussures": 1, "gants": 1, "sac": 0}]
const LAISSE := 48.0             # distance de son repaire où il abandonne la poursuite

var chef := false
var cache := false               # embusqué : accroupi, il attend le signal
var _poste := Vector3.INF        # sa place au repaire
var _nom_visible: Label3D


func initialiser() -> void:
	chef = donnees.get("chef", false)
	cache = donnees.get("cache", false)
	super()
	_poste = donnees.get("poste", Vector3.INF)
	force = 17.0 if chef else 10.0
	if chef:
		pv_max = 190.0
		pv = donnees.get("pv", pv_max)
	for l in get_children():
		if l is Label3D:
			_nom_visible = l
	if cache:
		etat = "accroupi"


func _uniforme() -> Dictionary:
	return {"soldat": "Chef des pillards" if chef else "Pillard", "couleur": Color(0.85, 0.25, 0.20), "tenue": TENUES[0 if chef else eid % TENUES.size()]}


func _physics_process(delta: float) -> void:
	if gesir(delta):
		return
	_nom_visible.visible = etat != "accroupi"
	if posture:
		posture.bas = lerpf(posture.bas, 1.0 if etat == "accroupi" else 0.0, 1.0 - exp(-8.0 * delta))
	if cache and simule() and not mort:
		animer(delta)
		if not is_on_floor():
			avancer(global_position, 0.0, delta)
		etat = "accroupi"
		return
	super(delta)


## Le piège se referme.
func surgir(proie_: String) -> void:
	cache = false
	donnees["cache"] = false         # pour ceux qui rejoignent la partie ensuite
	etat = "repos"
	proie = proie_
	_penser = randf_range(0.0, 0.3)


func suivre(p: Vector3) -> void:
	super(p)
	_poste = p


func hait(e: Entite) -> bool:
	if _poste != Vector3.INF and e.global_position.distance_to(_poste) > LAISSE:
		return false
	if e is Joueur:
		return not e.en_cage and not e.protege() and not monde.evenements.epargne(self, e.ident)
	if e is Animal:
		return not e.sauvage() and not e.a_vendre() and not monde.evenements.epargne(self, e.maitre)
	if e is Survivant:
		return e.maitre != "" and not e.a_terre() and not monde.evenements.epargne(self, e.maitre)
	if e is Voyageur:
		return true
	return e is Zombie and global_position.distance_to(e.global_position) < (14.0 if allure > 0.0 else 9.0)


func _reflechir() -> void:
	super()
	if _ennemi == null and proie == "" and _poste != Vector3.INF:
		but = _poste


func blesser(degats: float, source: Entite, infos := {}) -> void:
	if cache:
		surgir(source.ident if source is Joueur else "")
	monde.evenements.rompre(self, source)
	super(degats, source, infos)


func _tomber(source: Entite) -> void:
	monde.entites.mort_bandit(self, source)
