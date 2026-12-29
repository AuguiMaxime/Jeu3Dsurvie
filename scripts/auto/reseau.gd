extends Node
## Connexion : solo, hôte ou invité. Le solo est simplement un hôte sans invités,
## donc tout le jeu passe par le même code et marche en coop.

const PORT := 24545
var port := PORT
const JOUEURS_MAX := 6
const SCENE_MONDE := "res://scenes/monde.tscn"
const SCENE_MENU := "res://scenes/menu_principal.tscn"

var sauvegarde := ""      # nom du monde à charger ou à créer
var graine := 0           # graine de génération d'un nouveau monde
var message_menu := ""    # message affiché au retour au menu
var en_ligne := false
var pvp := false          # choisi en hébergeant : les joueurs peuvent se blesser et se tuer
var carte: Retouches              # carte faite dans l'éditeur pour le nouveau monde, ou null
var petite_ile := false           # nouvelle partie sur l'ancienne île de 1 km (essais)
var essai := ""                   # partie lancée depuis l'éditeur : la carte où commencer, « surface » ou une grotte
var edition: Retouches            # carte ouverte dans l'éditeur, ou null

signal connexion_echouee


func _ready() -> void:
	multiplayer.connected_to_server.connect(func(): get_tree().change_scene_to_file(SCENE_MONDE))
	multiplayer.connection_failed.connect(func():
		fermer()
		connexion_echouee.emit())
	multiplayer.server_disconnected.connect(func(): retour_menu("L'hôte a fermé la partie."))


func jouer_solo(nom_monde: String, g: int) -> void:
	fermer()
	edition = null
	sauvegarde = nom_monde
	graine = g
	get_tree().change_scene_to_file(SCENE_MONDE)


func editer(c: Retouches) -> void:
	fermer()
	edition = c
	sauvegarde = ""
	get_tree().change_scene_to_file(SCENE_MONDE)


func heberger(nom_monde: String, g: int) -> Error:
	fermer()
	var pair := ENetMultiplayerPeer.new()
	var err := pair.create_server(port, JOUEURS_MAX - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = pair
	en_ligne = true
	edition = null
	sauvegarde = nom_monde
	graine = g
	get_tree().change_scene_to_file(SCENE_MONDE)
	return OK


func rejoindre(ip: String) -> Error:
	fermer()
	var pair := ENetMultiplayerPeer.new()
	var err := pair.create_client(ip, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = pair
	en_ligne = true
	return OK


func fermer() -> void:
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	en_ligne = false


func retour_menu(message := "") -> void:
	edition = null
	message_menu = message
	fermer()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(SCENE_MENU)


## Identifiant du joueur qui a envoyé l'appel réseau en cours.
func expediteur() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()
