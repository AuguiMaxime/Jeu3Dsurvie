class_name LangueBlob
extends RefCounted
## Les blobs ne savent dire qu'un mot. Personne ne sait vraiment ce que « blober » veut dire.

const NOMS := ["Blobert", "Blobette", "Bloub", "Blobinou", "Globule", "Bloblo", "Blobi", "Blobzo", "Blobiche", "Bloboss", "Blobus", "Blobard",
	"Bloberline", "Blobaque", "Bob Lob", "Blobinet", "Blobure", "Blobissime", "Blobounet", "Blobide", "Bloblote", "Blobric", "Blobale", "Blobeau"]
static func phrase(humeur: String) -> String:
	return Textes.hasard("Blob : " + humeur)


static func nom() -> String:
	return NOMS.pick_random()
