class_name Retouches
extends RefCounted
## Ce qu'un joueur a changé dans l'éditeur, par-dessus la carte générée.
## Une carte = une graine + des retouches : le fichier reste petit et s'envoie aux amis qui rejoignent.

const DOSSIER := "user://cartes/"
const OFFICIELLE := "res://cartes/jeu.carte"     # celle que tout nouveau monde utilise d'office
const BLOC := 32              # points de hauteur par côté d'un carreau retouché

var nom := ""
var graine := 0
var generation := 3          # version du générateur avec laquelle elle a été dessinée
var relief := {}              # carreau -> PackedFloat32Array (mètres ajoutés à la hauteur générée)
var sol := {}                 # carreau de 32 points -> PackedByteArray (4 milieux par point)
var routes := {}              # carreau de 32 points -> PackedByteArray
var arraches := {}            # ressources retirées : position arrondie -> vrai
var plantes: Array = []       # [type, modele, x, z, rot, ech]
var objets: Array = []        # {genre, modele, pos, rot, ech, ...} posés à la main ; null = retiré
var lieux: Array = []         # camps, grottes et hameaux ajoutés {type, nom, x, z}
var retires := {}             # choses générées enlevées : cle_objet -> vrai
var sous_sols := {}           # cartes souterraines creusées : id -> {sol, vide}
var sols := {}                # sols peints : "surface" ou id de carte souterraine -> tuiles, voir Peinture
var bagnes = null             # camps d'esclaves de cette carte (voir Bagnes) ; null = pas encore placés
var bourgs = null             # villes et arènes ajoutées à cette carte (voir Bourgs) ; null = pas encore placées
var deplaces := {}            # identifiant d'un lieu généré -> Vector2


static func cle(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x * 4.0), roundi(p.z * 4.0))


## Désigne une chose générée, même si le terrain a bougé dessous.
static func cle_objet(genre: String, p: Vector3) -> String:
	return "%s:%d:%d" % [genre, roundi(p.x * 4.0), roundi(p.z * 4.0)]


func vide() -> bool:
	return relief.is_empty() and sol.is_empty() and routes.is_empty() and arraches.is_empty() and plantes.is_empty() and objets.is_empty() and lieux.is_empty() and deplaces.is_empty() and retires.is_empty() and sous_sols.is_empty() and sols.is_empty()


func exporter() -> Dictionary:
	return {"version": 1, "nom": nom, "graine": graine, "generation": generation, "relief": relief, "sol": sol, "routes": routes, "arraches": arraches, "plantes": plantes, "objets": objets, "lieux": lieux, "deplaces": deplaces, "retires": retires, "sous_sols": sous_sols, "sols": sols, "bagnes": bagnes, "bourgs": bourgs}


static func importer(d: Dictionary) -> Retouches:
	var r := Retouches.new()
	for c: String in ["nom", "graine", "generation", "relief", "sol", "routes", "arraches", "plantes", "objets", "lieux", "deplaces", "retires", "sous_sols", "sols", "bagnes", "bourgs"]:
		if d.has(c):
			r.set(c, d[c])
	return r


## Version compressée, pour la sauvegarde d'un monde et pour les invités.
func paquet() -> PackedByteArray:
	var brut := var_to_bytes(exporter())
	var r := PackedByteArray()
	r.resize(4)
	r.encode_u32(0, brut.size())
	r.append_array(brut.compress(FileAccess.COMPRESSION_ZSTD))
	return r


static func depuis_paquet(p: PackedByteArray) -> Retouches:
	if p.size() < 8:
		return null
	var taille := p.decode_u32(0)
	if taille > 200_000_000:
		return null
	var v = bytes_to_var(p.slice(4).decompress(taille, FileAccess.COMPRESSION_ZSTD))
	return importer(v) if v is Dictionary else null


# --- Fichiers ---

static func chemin(n: String) -> String:
	return DOSSIER + n.validate_filename() + ".carte"


static func cartes() -> Array:
	var r := []
	var d := DirAccess.open(DOSSIER)
	if d:
		for f in d.get_files():
			if f.ends_with(".carte"):
				r.append(f.trim_suffix(".carte"))
	r.sort_custom(func(a, b): return FileAccess.get_modified_time(chemin(a)) > FileAccess.get_modified_time(chemin(b)))
	return r


## Met une carte à la corbeille. Rend "corbeille", "efface" ou "echec".
static func supprimer(n: String) -> String:
	var f := chemin(n)
	if not FileAccess.file_exists(f):
		return "echec"
	if OS.move_to_trash(ProjectSettings.globalize_path(f)) == OK and not FileAccess.file_exists(f):
		return "corbeille"
	return "efface" if DirAccess.remove_absolute(f) == OK else "echec"


static func lire(n: String) -> Retouches:
	return depuis_paquet(FileAccess.get_file_as_bytes(chemin(n))) if FileAccess.file_exists(chemin(n)) else null


## La carte du jeu, faite par Max, ou null tant qu'il n'y en a pas.
static func officielle() -> Retouches:
	return depuis_paquet(FileAccess.get_file_as_bytes(OFFICIELLE)) if FileAccess.file_exists(OFFICIELLE) else null


func offrir() -> bool:
	return _ecrire(ProjectSettings.globalize_path(OFFICIELLE))


func ecrire() -> bool:
	return _ecrire(chemin(nom))


func _ecrire(ou: String) -> bool:
	DirAccess.make_dir_recursive_absolute(ou.get_base_dir())
	var tmp := ou + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(paquet())
	f.close()
	return DirAccess.rename_absolute(tmp, ou) == OK
