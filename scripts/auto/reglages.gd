extends Node
## Réglages et profil du joueur, enregistrés sur le PC.

const CHEMIN := "user://reglages.cfg"

var sensibilite := 1.0
var qualite := 2  # 0 basse, 1 moyenne, 2 haute, 3 ultra
var plein_ecran := false
var volume := 0.8
var pseudo := "Survivant"
var identifiant := ""
var derniere_ip := "127.0.0.1"

signal change


func _ready() -> void:
	Commandes.installer()
	var cfg := ConfigFile.new()
	if cfg.load(CHEMIN) == OK:
		sensibilite = cfg.get_value("jeu", "sensibilite", sensibilite)
		qualite = cfg.get_value("jeu", "qualite", qualite)
		plein_ecran = cfg.get_value("jeu", "plein_ecran", plein_ecran)
		volume = cfg.get_value("jeu", "volume", volume)
		pseudo = cfg.get_value("profil", "pseudo", pseudo)
		identifiant = cfg.get_value("profil", "identifiant", "")
		derniere_ip = cfg.get_value("profil", "derniere_ip", derniere_ip)
	if identifiant == "":
		randomize()
		identifiant = "%08x%08x" % [randi(), randi()]
		enregistrer()
	appliquer()


func enregistrer() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jeu", "sensibilite", sensibilite)
	cfg.set_value("jeu", "qualite", qualite)
	cfg.set_value("jeu", "plein_ecran", plein_ecran)
	cfg.set_value("jeu", "volume", volume)
	cfg.set_value("profil", "pseudo", pseudo)
	cfg.set_value("profil", "identifiant", identifiant)
	cfg.set_value("profil", "derniere_ip", derniere_ip)
	cfg.save(CHEMIN)


func appliquer() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if plein_ecran else DisplayServer.WINDOW_MODE_WINDOWED
		var actuel := DisplayServer.window_get_mode()
		if plein_ecran != (actuel == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(mode)
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][qualite]
	vp.scaling_3d_scale = [0.75, 1.0, 1.0, 1.0][qualite]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][qualite], true)
	change.emit()


func distance_vue() -> float:
	return [0.45, 0.7, 1.0, 1.4][qualite]
