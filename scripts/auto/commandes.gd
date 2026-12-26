class_name Commandes
extends RefCounted
## Touches du jeu, modifiables par le joueur. Par défaut on suit la position physique : Z Q S D sur un clavier français.
## Une touche est notée "p:code" (position), "l:code" (lettre) ou "s:bouton" (souris).
## Pour une nouvelle action : l'ajouter dans TOUCHES, puis lui donner un nom dans GROUPES.
## Dans les textes du jeu, {interagir} est remplacé par la touche choisie.

const TOUCHES := {
	"avant": KEY_W, "arriere": KEY_S, "gauche": KEY_A, "droite": KEY_D, "sauter": KEY_SPACE, "courir": KEY_SHIFT,
	"accroupi": KEY_CTRL, "esquive": KEY_C, "interagir": KEY_E, "menu": KEY_TAB, "construire": KEY_B, "tourner": KEY_R, "jeter": KEY_G,
	"ordre": KEY_F, "curseur": KEY_ALT, "echap": KEY_ESCAPE,
	"case_1": KEY_1, "case_2": KEY_2, "case_3": KEY_3, "case_4": KEY_4, "case_5": KEY_5, "case_6": KEY_6, "case_7": KEY_7, "case_8": KEY_8,
}
# M n'est pas à la même place sur AZERTY : on suit la lettre écrite sur la touche.
const LETTRES := {"carte": KEY_M}
const SOURIS := {"frapper": MOUSE_BUTTON_LEFT, "viser": MOUSE_BUTTON_RIGHT}
const FIXES := ["echap"]

const GROUPES := {
	"Se déplacer": {"avant": "Avancer", "arriere": "Reculer", "gauche": "Aller à gauche", "droite": "Aller à droite", "courir": "Courir", "sauter": "Sauter", "accroupi": "S'accroupir", "esquive": "Roulade"},
	"Agir": {"frapper": "Frapper, poser", "viser": "Viser, annuler", "interagir": "Utiliser, parler, ordres", "jeter": "Jeter l'objet", "ordre": "Animal : attaque, attendre ou suivre", "tourner": "Recharger, tourner la pièce"},
	"Menus": {"menu": "Sac, fabrication", "construire": "Construction", "carte": "Carte", "curseur": "Montrer la souris"},
	"Barre rapide": {"case_1": "Objet 1", "case_2": "Objet 2", "case_3": "Objet 3", "case_4": "Objet 4", "case_5": "Objet 5", "case_6": "Objet 6", "case_7": "Objet 7", "case_8": "Objet 8"},
}
const NOMS_TOUCHES := {KEY_SPACE: "Espace", KEY_SHIFT: "Maj", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_META: "Windows", KEY_TAB: "Tab", KEY_ENTER: "Entrée",
	KEY_KP_ENTER: "Entrée pavé", KEY_BACKSPACE: "Retour arrière", KEY_CAPSLOCK: "Verr. Maj", KEY_ESCAPE: "Échap", KEY_DELETE: "Suppr", KEY_INSERT: "Inser",
	KEY_HOME: "Début", KEY_END: "Fin", KEY_PAGEUP: "Page haut", KEY_PAGEDOWN: "Page bas", KEY_UP: "Flèche haut", KEY_DOWN: "Flèche bas", KEY_LEFT: "Flèche gauche", KEY_RIGHT: "Flèche droite"}
const NOMS_SOURIS := {MOUSE_BUTTON_LEFT: "Clic gauche", MOUSE_BUTTON_RIGHT: "Clic droit", MOUSE_BUTTON_MIDDLE: "Clic molette", MOUSE_BUTTON_XBUTTON1: "Souris 4", MOUSE_BUTTON_XBUTTON2: "Souris 5"}

static var _choix := {}      # action -> touche, seulement ce que le joueur a changé


static func actions() -> Array:
	return TOUCHES.keys() + LETTRES.keys() + SOURIS.keys()


static func defaut(a: String) -> String:
	if TOUCHES.has(a):
		return "p:%d" % TOUCHES[a]
	return "l:%d" % LETTRES[a] if LETTRES.has(a) else "s:%d" % SOURIS[a]


static func touche(a: String) -> String:
	return _choix.get(a, defaut(a))


## Prépare les actions avec les touches enregistrées.
static func installer(choix := {}) -> void:
	_choix = {}
	for a: Variant in choix:
		if a is String and a in actions() and not a in FIXES and _valide(choix[a]):
			_choix[a] = choix[a]
	for a: String in actions():
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.3)
		_brancher(a)


static func _brancher(a: String) -> void:
	InputMap.action_erase_events(a)
	Input.action_release(a)
	var t := touche(a)
	var code := t.substr(2).to_int()
	if t[0] == "s":
		var s := InputEventMouseButton.new()
		s.button_index = code as MouseButton
		InputMap.action_add_event(a, s)
		return
	var k := InputEventKey.new()
	if t[0] == "p":
		k.physical_keycode = code as Key
	else:
		k.keycode = code as Key
	InputMap.action_add_event(a, k)


static func _valide(t: Variant) -> bool:
	return t is String and t.length() > 2 and t.substr(0, 2) in ["p:", "l:", "s:"] and t.substr(2).is_valid_int() and t.substr(2).to_int() > 0


## Touche correspondant à un appui, ou "" si elle ne peut pas servir.
static func lire(ev: InputEvent) -> String:
	if ev is InputEventMouseButton and NOMS_SOURIS.has(ev.button_index):
		return "s:%d" % ev.button_index
	if ev is InputEventKey:
		if ev.physical_keycode != KEY_NONE:
			return "p:%d" % ev.physical_keycode
		if ev.keycode != KEY_NONE:
			return "l:%d" % ev.keycode
	return ""


## Change une touche. Si elle servait déjà, les deux actions échangent leurs touches :
## renvoie alors le nom de l'autre action.
static func changer(a: String, t: String) -> String:
	var avant := touche(a)
	if a in FIXES or not _valide(t) or _identite(t) == _identite(avant):
		return ""
	var autre := ""
	for b: String in actions():
		if b != a and _identite(touche(b)) == _identite(t):
			if b in FIXES:
				return ""
			autre = b
	_poser(a, t)
	if autre != "":
		_poser(autre, avant)
	return autre


static func _poser(a: String, t: String) -> void:
	if t == defaut(a):
		_choix.erase(a)
	else:
		_choix[a] = t
	_brancher(a)


static func choix() -> Dictionary:
	return _choix.duplicate()


## Deux notations de la même touche donnent la même identité.
static func _identite(t: String) -> String:
	return t if t[0] == "s" else "k:%d" % _lettre(t)


## Ce qui est écrit sur la touche, selon le clavier du joueur.
static func _lettre(t: String) -> int:
	var code := t.substr(2).to_int()
	if t[0] == "l" or DisplayServer.get_name() == "headless" or (code >= KEY_0 and code <= KEY_9):
		return code
	var l := DisplayServer.keyboard_get_label_from_physical(code as Key)
	return l if l != KEY_NONE else code


static func nom_touche(t: String) -> String:
	var code := t.substr(2).to_int()
	if t[0] == "s":
		return NOMS_SOURIS.get(code, "Souris %d" % code)
	var l := _lettre(t)
	return NOMS_TOUCHES.get(l, OS.get_keycode_string(l as Key).replace("Kp ", "Pavé "))


## Nom de la touche d'une action, comme « E » ou « Clic gauche ».
static func nom(a: String) -> String:
	return nom_touche(touche(a))


static func nom_action(a: String) -> String:
	for g: String in GROUPES:
		if GROUPES[g].has(a):
			return GROUPES[g][a]
	return a.capitalize()


## Remplace {interagir}, {menu}... par les touches du joueur.
static func texte(t: String) -> String:
	if not t.contains("{"):
		return t
	var noms := {}
	for a: String in actions():
		noms[a] = nom(a)
	return t.format(noms)


static func resume() -> String:
	return texte("{avant} {gauche} {arriere} {droite} : bouger      {courir} : courir      {sauter} : sauter      {accroupi} : s'accroupir      {esquive} : roulade
{frapper} : frapper      {viser} : viser      {tourner} : recharger      {interagir} : utiliser      {jeter} : jeter
{menu} : sac et fabrication      {construire} : construction      {carte} : carte      {interagir} sur un des tiens : ordres      {ordre} : attaque de l'animal      {curseur} : souris")
