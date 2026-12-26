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
var apparence := {}       # dernier survivant créé, vide si jamais choisi

signal change
signal touches_changees


func _ready() -> void:
	var touches: Variant = {}
	var cfg := ConfigFile.new()
	if cfg.load(CHEMIN) == OK:
		sensibilite = cfg.get_value("jeu", "sensibilite", sensibilite)
		qualite = cfg.get_value("jeu", "qualite", qualite)
		plein_ecran = cfg.get_value("jeu", "plein_ecran", plein_ecran)
		volume = cfg.get_value("jeu", "volume", volume)
		pseudo = cfg.get_value("profil", "pseudo", pseudo)
		identifiant = cfg.get_value("profil", "identifiant", "")
		derniere_ip = cfg.get_value("profil", "derniere_ip", derniere_ip)
		var a: Variant = cfg.get_value("profil", "apparence", {})
		if a is Dictionary and not a.is_empty():
			apparence = Apparence.nettoyer(a)
		touches = cfg.get_value("jeu", "touches", {})
	Commandes.installer(touches if touches is Dictionary else {})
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
	cfg.set_value("profil", "apparence", apparence)
	cfg.set_value("jeu", "touches", Commandes.choix())
	cfg.save(CHEMIN)


func changer_touche(action: String, touche: String) -> String:
	var autre := Commandes.changer(action, touche)
	enregistrer()
	touches_changees.emit()
	return autre


func touches_par_defaut() -> void:
	Commandes.installer()
	enregistrer()
	touches_changees.emit()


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
