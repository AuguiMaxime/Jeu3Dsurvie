class_name LangueBlob
extends RefCounted
## Les blobs ne savent dire qu'un mot. Personne ne sait vraiment ce que « blober » veut dire.

const NOMS := ["Blobert", "Blobette", "Bloub", "Blobinou", "Globule", "Bloblo", "Blobi", "Blobzo", "Blobiche", "Bloboss", "Blobus", "Blobard",
	"Bloberline", "Blobaque", "Bob Lob", "Blobinet", "Blobure", "Blobissime", "Blobounet", "Blobide", "Bloblote", "Blobric", "Blobale", "Blobeau"]
const PHRASES := {
	"calme": ["Blob.", "Blob ?", "Blob blob.", "Bloob...", "Blob, blob."],
	"salut": ["Blob !", "Blob blob !", "Bloooob !"],
	"travail": ["Blob, blob, blob...", "Blob !", "Ho blob !", "Blob hisse !"],
	"fier": ["BLOB !", "Blob blob blob !", "Blobiblob !"],
	"peur": ["BLOOOB !", "Blob ! Blob ! BLOB !", "BLOB ?!"],
	"mal": ["Blob !?", "Bl... blob ?", "Blob.", "BLOBE !"],
	"dodo": ["Bloo... zzz...", "Zzz... blob... zzz"],
	"triste": ["Bloob...", "Blob blob..."],
}


static func phrase(humeur: String) -> String:
	return PHRASES[humeur].pick_random()


static func nom() -> String:
	return NOMS.pick_random()
