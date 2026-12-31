extends Node
## Joue un son s'il existe dans assets/sons. Sinon, silence : le jeu marche sans.
## Pour ajouter un son : déposer par exemple "hache.ogg" (ou .wav, .mp3) dans assets/sons.
## Plusieurs variantes possibles : hache_1.ogg, hache_2.ogg... jusqu'à 8.

const DOSSIER := "res://assets/sons/"
const VOIX := 40                 # sons en même temps, au plus ; les bruits de pas s'arrêtent avant

## Volume de chaque son, en décibels : 0 = tel quel, -6 = deux fois moins fort. Les autres sont à -4.
const VOLUMES := {
	"pas": -8.0, "pas_neige": -7.0, "pas_dur": -8.0, "pas_bois": -8.0, "pas_sable": -9.0, "pas_boue": -8.0, "pas_eau": -8.0, "pas_zombie": -8.0,
	"frappe": -9.0, "impact_chair": -3.0, "ramasser": -11.0, "clic": -14.0, "vide": -8.0, "joueur_blesse": -7.0,
	"zombie_rale": -12.0, "zombie_repere": -7.0, "zombie_attaque": -8.0, "zombie_mort": -7.0, "zombie_hurlement": -3.0, "horde": 2.0,
	"fusil": -1.0, "silencieux": -6.0, "recharger": -8.0, "tir_pistolet": -3.0, "tir_mitraillette": -4.0, "tir_revolver": -1.0, "tir_fusil_assaut": -2.0,
	"tir_carabine": -1.0, "tir_mitrailleuse": -1.0, "tir_fusil": 0.0, "tir_fusil_double": 1.0, "tir_canon_scie": 1.0, "tir_fusil_precision": 2.0,
	"explosion": 5.0, "cloche": 3.0, "pluie": -10.0, "derapage": -8.0, "demarreur": -8.0,
}
const ORDINAIRE := -4.0

var _cache := {}
var _en_cours := 0
@onready var _muet := DisplayServer.get_name() == "headless"


func _ready() -> void:
	var limite := AudioEffectHardLimiter.new()      # beaucoup de bruits à la fois ne grésillent pas
	limite.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limite)


func _trouver(nom: String) -> Array:
	if not _cache.has(nom):
		var liste := []
		for i in 9:
			var base := nom if i == 0 else "%s_%d" % [nom, i]
			for ext in [".ogg", ".wav", ".mp3"]:
				if ResourceLoader.exists(DOSSIER + base + ext):
					liste.append(load(DOSSIER + base + ext))
		_cache[nom] = liste
	return _cache[nom]


## Le même son en boucle, pour un moteur. Rien si le fichier manque.
func boucle(nom: String) -> AudioStream:
	var liste := _trouver(nom)
	if liste.is_empty():
		return null
	var s: AudioStream = liste[0].duplicate()
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	else:
		s.set("loop", true)
	return s


## Joue le son propre à cette arme, ou à défaut un son plus général.
func varier(precis: String, sinon: String, pos = null, portee := 40.0) -> void:
	jouer(precis if not _trouver(precis).is_empty() else sinon, pos, portee)


## force : décibels en plus ou en moins ; hauteur : 0,7 = voix grave, 1,2 = voix aiguë.
func jouer(nom: String, pos = null, portee := 40.0, force := 0.0, hauteur := 1.0) -> void:
	if _muet or _en_cours >= (VOIX / 2 if nom.begins_with("pas") else VOIX):
		return
	if pos is Vector3:            # trop loin pour être entendu : rien à créer
		var cam := get_viewport().get_camera_3d()
		if cam and cam.global_position.distance_squared_to(pos) > portee * portee:
			return
	var liste := _trouver(nom)
	if liste.is_empty():
		return
	var lecteur: Node
	if pos is Vector3:
		lecteur = AudioStreamPlayer3D.new()
		lecteur.max_distance = portee
		lecteur.unit_size = clampf(portee * 0.1, 6.0, 22.0)      # un coup de feu porte bien plus loin qu'un pas
		lecteur.max_db = 6.0
	else:
		lecteur = AudioStreamPlayer.new()
	lecteur.stream = liste.pick_random()
	lecteur.pitch_scale = randf_range(0.93, 1.07) * hauteur
	lecteur.volume_db = VOLUMES.get(nom, ORDINAIRE) + force
	get_tree().root.add_child(lecteur)
	if pos is Vector3:
		lecteur.global_position = pos
	_en_cours += 1
	lecteur.tree_exited.connect(func(): _en_cours -= 1)
	lecteur.finished.connect(lecteur.queue_free)
	lecteur.play()
