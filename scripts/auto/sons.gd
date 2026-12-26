extends Node
## Joue un son s'il existe dans assets/sons. Sinon, silence : le jeu marche sans.
## Pour ajouter un son : déposer par exemple "hache.ogg" (ou .wav, .mp3) dans assets/sons.
## Plusieurs variantes possibles : hache_1.ogg, hache_2.ogg...

const DOSSIER := "res://assets/sons/"
var _cache := {}


func _trouver(nom: String) -> Array:
	if not _cache.has(nom):
		var liste := []
		for base in [nom, nom + "_1", nom + "_2", nom + "_3", nom + "_4"]:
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


func jouer(nom: String, pos = null, portee := 40.0) -> void:
	var liste := _trouver(nom)
	if liste.is_empty():
		return
	var lecteur: Node
	if pos is Vector3:
		lecteur = AudioStreamPlayer3D.new()
		lecteur.max_distance = portee
		lecteur.unit_size = 6.0
	else:
		lecteur = AudioStreamPlayer.new()
	lecteur.stream = liste.pick_random()
	lecteur.pitch_scale = randf_range(0.93, 1.07)
	get_tree().root.add_child(lecteur)
	if pos is Vector3:
		lecteur.global_position = pos
	lecteur.finished.connect(lecteur.queue_free)
	lecteur.play()
