class_name Textes
extends RefCounted
## Tout ce que disent les personnages. Les textes d'origine sont dans textes/*.txt ; au premier lancement, le jeu les copie
## dans le dossier DIALOGUES, que Max modifie à sa guise. Ce dossier n'est pas dans le dépôt : une mise à jour n'y touche jamais.
## Un titre absent, vide ou abîmé reprend le texte d'origine : une faute de frappe n'empêche rien.
## Ajouter un dialogue : une section [Titre] dans textes/, puis Textes.hasard("Titre", {"prix": 5}).

const BASE := "res://textes/"
const COPIE := "user://dialogues_copie/"       # dernière copie de ses fichiers, si le dossier disparaît
const AIDE := "0 - LIRE D'ABORD.txt"
const RAPPORT := "A VERIFIER.txt"
const RELIRE := 2000                           # millisecondes entre deux coups d'œil aux fichiers

static var dossier := "?"                      # "" : seulement les textes d'origine (essais sans fenêtre)
static var problemes: Array[String] = []
static var _base := {}                         # clé -> {titre, fichier, brut, lignes}
static var _a_lui := {}
static var _cles := {}                         # titre écrit dans le code -> clé
static var _dates := {}
static var _vu := -RELIRE


# ============================================================ Pour le jeu

## Une ligne tirée au hasard.
static func hasard(titre: String, mots := {}) -> String:
	var l := suite(titre, mots)
	return "..." if l.is_empty() else l.pick_random()


## Toutes les lignes, dans l'ordre.
static func suite(titre: String, mots := {}) -> Array:
	return _lignes(titre).filter(func(x): return x != "").map(func(x): return x.format(mots))


## Un paragraphe tiré au hasard : ses lignes, dans l'ordre.
static func scene(titre: String, mots := {}) -> Array:
	var tous := [[]]
	for x: String in _lignes(titre):
		if x != "":
			tous[-1].append(x.format(mots))
		elif not tous[-1].is_empty():
			tous.append([])
	if tous[-1].is_empty():
		tous.pop_back()
	return ["..."] if tous.is_empty() else tous.pick_random()


## Les réponses proposées au joueur : toujours le nombre prévu, quoi qu'il y ait dans le fichier.
static func boutons(titre: String, mots := {}) -> Array:
	var l := suite(titre, mots)
	var prevu: Array = _pleines(_base.get(_cle(titre), {}))
	for i in range(l.size(), prevu.size()):
		l.append(prevu[i].format(mots))
	return l.slice(0, prevu.size())


## Le dossier à ouvrir pour écrire.
static func ou() -> String:
	_rafraichir()
	return dossier


# ============================================================ Lecture

static func _lignes(titre: String) -> Array:
	_rafraichir()
	var c := _cle(titre)
	if not _base.has(c):
		push_error("Dialogue sans texte d'origine : " + titre)
	var s: Dictionary = _a_lui.get(c, {})
	return s["lignes"] if not _pleines(s).is_empty() else _base.get(c, {}).get("lignes", [])


static func _pleines(s: Dictionary) -> Array:
	return s.get("lignes", []).filter(func(x): return x != "")


## Majuscules, accents et espaces en trop ne comptent pas dans un titre.
static func _cle(titre: String) -> String:
	if not _cles.has(titre):
		var t := titre.to_lower().replace("’", "'").replace(char(0xA0), " ").replace(char(0x202F), " ").replace(":", " : ")
		for p in ["àâä a", "éèêë e", "îï i", "ôö o", "ùûü u", "ç c"]:
			for x in p.get_slice(" ", 0):
				t = t.replace(x, p.get_slice(" ", 1))
		_cles[titre] = " ".join(t.split(" ", false))
	return _cles[titre]


static func _rafraichir() -> void:
	if Time.get_ticks_msec() - _vu < RELIRE:
		return
	var premiere := _base.is_empty()
	_vu = Time.get_ticks_msec()
	if premiere:
		for f in _fichiers(BASE):
			_decouper(f, _lire(BASE + f), _base, [])
	if dossier == "?":
		dossier = "" if DisplayServer.get_name() == "headless" else (OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("res://").trim_suffix("/")) + "/DIALOGUES/"
		premiere = true
	if dossier == "":
		return
	if premiere:
		installer()
		return
	var d := _etat()
	if d != _dates:
		_charger()


static func _etat() -> Dictionary:
	var r := {}
	for f in _fichiers(dossier):
		r[f] = FileAccess.get_modified_time(dossier + f)
	return r


## Les fichiers de textes, ceux du jeu en premier : une copie laissée à côté ne doit pas passer devant.
static func _fichiers(d: String) -> Array:
	var l := Array(DirAccess.get_files_at(d)).filter(func(f): return f.to_lower().ends_with(".txt") and f != AIDE and f != RAPPORT)
	var a_nous := Array(DirAccess.get_files_at(BASE))
	l.sort_custom(func(a, b): return a < b if (a in a_nous) == (b in a_nous) else a in a_nous)
	return l


## Bloc-notes et autres éditeurs enregistrent de plusieurs façons : UTF-8, UTF-16 ou l'ancien codage de Windows.
static func _lire(chemin: String) -> String:
	var b := FileAccess.get_file_as_bytes(chemin)
	if b.size() >= 2 and b[0] == 0xFF and b[1] == 0xFE:
		return b.slice(2).get_string_from_utf16().replace("\r", "")
	if b.size() >= 3 and b[0] == 0xEF and b[1] == 0xBB and b[2] == 0xBF:
		b = b.slice(3)
	if not _utf8(b):
		var t := ""
		for x in b:
			t += char({0x85: 0x2026, 0x91: 0x2018, 0x92: 0x2019, 0x93: 0x201C, 0x94: 0x201D, 0x96: 0x2013, 0x97: 0x2014, 0x9C: 0x153, 0x8C: 0x152, 0x80: 0x20AC}.get(x, x))
		return t.replace("\r", "")
	return b.get_string_from_utf8().replace("\r", "")


static func _utf8(b: PackedByteArray) -> bool:
	var suivent := 0
	for x in b:
		if suivent > 0:
			if x & 0xC0 != 0x80:
				return false
			suivent -= 1
		elif x >= 0x80:
			if x < 0xC2 or x > 0xF4:
				return false
			suivent = 1 if x < 0xE0 else (2 if x < 0xF0 else 3)
	return suivent == 0


static func _decouper(fichier: String, texte: String, dans: Dictionary, soucis: Array) -> void:
	var s := {}
	var n := 0
	for brute: String in texte.split("\n"):
		n += 1
		var x := brute.strip_edges()
		if x.begins_with("["):
			var titre := x.trim_prefix("[").trim_suffix("]").strip_edges()
			var c := _cle(titre)
			s = {"titre": titre, "fichier": fichier, "brut": x + "\n", "lignes": []}
			if not x.ends_with("]"):
				soucis.append("%s, ligne %d : il manque le crochet ] à la fin du titre « %s »." % [fichier, n, titre])
			if dans.has(c):
				soucis.append("%s, ligne %d : le titre « %s » existe déjà dans « %s ». Seul le premier est lu." % [fichier, n, titre, dans[c]["fichier"]])
			else:
				dans[c] = s
			continue
		if s.is_empty():
			if x != "" and not x.begins_with("#"):
				soucis.append("%s, ligne %d : cette phrase n'est sous aucun titre, le jeu ne la lit pas." % [fichier, n])
			continue
		s["brut"] += x + "\n"
		if not x.begins_with("#"):
			s["lignes"].append(x)


# ============================================================ Le dossier de Max

## Au lancement : crée les fichiers qui manquent, ajoute en bas les titres apparus avec une mise à jour, garde une copie.
## Ensuite, le jeu ne fait plus que lire : il n'écrit jamais dans un fichier que Max est en train de modifier.
static func installer() -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	DirAccess.make_dir_recursive_absolute(COPIE)
	if not FileAccess.file_exists(dossier + ".gdignore"):
		_ecrire(dossier + ".gdignore", "")
	_ecrire(dossier + AIDE, _lire(BASE + AIDE))
	for f in _fichiers(BASE):
		if not FileAccess.file_exists(dossier + f) and FileAccess.file_exists(COPIE + f):
			DirAccess.copy_absolute(COPIE + f, dossier + f)
	_charger()
	var manque := {}
	for c: String in _base:
		if not _a_lui.has(c):
			manque[_base[c]["fichier"]] = manque.get(_base[c]["fichier"], []) + [c]
	for f: String in manque:
		if not FileAccess.file_exists(dossier + f):
			var tout: bool = manque[f].size() == _base.values().filter(func(s): return s["fichier"] == f).size()
			_ecrire(dossier + f, _lire(BASE + f) if tout else "\n\n".join(manque[f].map(func(c): return _base[c]["brut"].strip_edges() + "\n")))
			continue
		var texte := _lire(dossier + f)
		if texte == "" and FileAccess.get_file_as_bytes(dossier + f).is_empty() and FileAccess.get_open_error() != OK:
			continue                       # illisible en ce moment : ne pas l'écraser
		_ecrire(dossier + f, texte.strip_edges(false, true) + "\n\n\n# ----- Ajouté par le jeu -----\n\n" + "\n\n".join(manque[f].map(func(c): return _base[c]["brut"].strip_edges() + "\n")))
	if not manque.is_empty():
		_charger()
	for f in _fichiers(dossier):
		if not FileAccess.get_file_as_bytes(dossier + f).is_empty():
			DirAccess.copy_absolute(dossier + f, COPIE + f)


## Avec la marque UTF-8 et les fins de ligne de Windows, pour que le Bloc-notes l'affiche bien.
static func _ecrire(chemin: String, texte: String) -> void:
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f:
		f.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]) if texte != "" else PackedByteArray())
		f.store_string(texte.replace("\n", "\r\n"))


static func _charger() -> void:
	_dates = _etat()
	_a_lui = {}
	problemes = []
	for f in _fichiers(dossier):
		_decouper(f, _lire(dossier + f), _a_lui, problemes)
	var mot := RegEx.create_from_string("\\{([^{}]*)\\}")
	for c: String in _a_lui:
		var s: Dictionary = _a_lui[c]
		if c.begins_with("notes"):
			continue
		if not _base.has(c):
			problemes.append("%s : le jeu ne connaît pas le titre « %s », ses phrases ne sont pas lues." % [s["fichier"], s["titre"]])
			continue
		var brut: String = _base[c]["brut"]
		var l := _pleines(s)
		if l.is_empty() and not _pleines(_base[c]).is_empty():
			problemes.append("%s, « %s » : vide, le jeu dit la phrase d'origine." % [s["fichier"], s["titre"]])
		elif brut.contains("\n# Boutons") and l.size() != _pleines(_base[c]).size():
			problemes.append("%s, « %s » : il faut %d boutons, il y en a %d." % [s["fichier"], s["titre"], _pleines(_base[c]).size(), l.size()])
		for x: String in l:
			for r in mot.search_all(x):
				if not brut.contains(r.get_string()) and not r.get_string(1) in Commandes.actions():
					problemes.append("%s, « %s » : le mot %s n'existe pas ici, il s'affichera tel quel." % [s["fichier"], s["titre"], r.get_string()])
			if x.count("{") != x.count("}"):
				problemes.append("%s, « %s » : une accolade n'est pas fermée dans « %s »." % [s["fichier"], s["titre"], x.left(60)])
	if not problemes.is_empty():
		_ecrire(dossier + RAPPORT, "À VÉRIFIER DANS TES DIALOGUES\n(le jeu marche quand même)\n\n- " + "\n- ".join(problemes) + "\n")
	elif FileAccess.file_exists(dossier + RAPPORT):
		DirAccess.remove_absolute(dossier + RAPPORT)
