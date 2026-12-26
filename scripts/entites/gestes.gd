class_name Gestes
extends RefCounted
## Gestes du haut du corps, décrits par quelques poses clés de la main droite.
## Repère : x à droite, y en haut, z devant, en mètres pour un personnage de 1,80 m.
## Une clé : [temps, poids, position de la main, direction de l'objet, direction du tranchant, torsion, inclinaison]
## Torsion positive : l'épaule droite avance. Les coups portent à 0,28 s, comme le décompte des dégâts.

const PORTE := 0.28

const TOUS := {
	# Coup de biais, de l'épaule droite vers la gauche
	"hache": {"deux_mains": 0.24, "cles": [
		[0.0, 0.0, Vector3(0.35, 1.2, 0.2), Vector3(0.2, 0.8, 0.3), Vector3(-0.8, 0.2, 0.4), 0.0, 0.0],
		[0.17, 1.0, Vector3(0.36, 1.58, -0.06), Vector3(0.45, 0.65, -0.6), Vector3(-0.7, 0.7, 0.2), -0.75, -0.1],
		[0.28, 1.0, Vector3(0.06, 1.16, 0.5), Vector3(-0.15, 0.1, 0.98), Vector3(-0.95, -0.3, -0.1), 0.35, 0.3],
		[0.37, 1.0, Vector3(-0.16, 0.98, 0.42), Vector3(-0.75, -0.25, 0.6), Vector3(-0.6, -0.3, -0.75), 0.6, 0.36],
		[0.68, 0.0, Vector3(0.2, 1.0, 0.35), Vector3(-0.2, 0.5, 0.8), Vector3(-0.9, 0.0, -0.2), 0.0, 0.0]]},
	# Par-dessus la tête, à deux mains
	"pioche": {"deux_mains": 0.26, "cles": [
		[0.0, 0.0, Vector3(0.3, 1.2, 0.25), Vector3(0.0, 0.9, 0.3), Vector3(0.0, 0.3, -0.9), 0.0, 0.0],
		[0.17, 1.0, Vector3(0.16, 1.78, 0.02), Vector3(0.05, 0.5, -0.85), Vector3(0.0, 0.85, 0.5), -0.25, -0.22],
		[0.28, 1.0, Vector3(0.05, 1.08, 0.52), Vector3(0.0, -0.05, 1.0), Vector3(0.0, -1.0, -0.05), 0.12, 0.42],
		[0.38, 1.0, Vector3(0.04, 0.88, 0.46), Vector3(0.0, -0.45, 0.9), Vector3(0.0, -0.9, -0.45), 0.15, 0.55],
		[0.72, 0.0, Vector3(0.2, 1.05, 0.4), Vector3(0.0, 0.5, 0.8), Vector3(0.0, -0.8, 0.5), 0.0, 0.0]]},
	"tranche": {"cles": [
		[0.0, 0.0, Vector3(0.35, 1.2, 0.2), Vector3(0.2, 0.8, 0.3), Vector3(-0.8, 0.2, 0.4), 0.0, 0.0],
		[0.17, 1.0, Vector3(0.42, 1.62, -0.05), Vector3(0.5, 0.7, -0.5), Vector3(-0.7, 0.7, 0.2), -0.8, -0.08],
		[0.28, 1.0, Vector3(0.05, 1.2, 0.6), Vector3(-0.2, 0.0, 0.98), Vector3(-0.9, -0.45, -0.1), 0.4, 0.28],
		[0.35, 1.0, Vector3(-0.26, 0.98, 0.4), Vector3(-0.9, -0.2, 0.35), Vector3(-0.3, -0.4, -0.85), 0.7, 0.3],
		[0.56, 0.0, Vector3(0.1, 1.0, 0.35), Vector3(-0.3, 0.5, 0.8), Vector3(-0.9, 0.0, -0.3), 0.0, 0.0]]},
	# Le revers, qui repart de la gauche
	"revers": {"cles": [
		[0.0, 0.0, Vector3(0.1, 1.2, 0.35), Vector3(-0.3, 0.6, 0.6), Vector3(0.9, 0.0, 0.3), 0.0, 0.0],
		[0.17, 1.0, Vector3(-0.24, 1.42, 0.22), Vector3(-0.85, 0.45, -0.2), Vector3(0.3, 0.2, 0.9), 0.75, 0.05],
		[0.28, 1.0, Vector3(0.16, 1.22, 0.62), Vector3(0.1, 0.0, 1.0), Vector3(0.98, -0.1, -0.1), -0.1, 0.2],
		[0.35, 1.0, Vector3(0.5, 1.12, 0.36), Vector3(0.9, -0.05, 0.4), Vector3(0.4, -0.1, -0.9), -0.6, 0.15],
		[0.56, 0.0, Vector3(0.4, 1.05, 0.3), Vector3(0.4, 0.5, 0.7), Vector3(0.8, 0.0, -0.5), 0.0, 0.0]]},
	"estoc": {"deux_mains": 0.42, "cles": [
		[0.0, 0.0, Vector3(0.32, 1.1, 0.1), Vector3(-0.1, 0.3, 0.95), Vector3(-0.5, -0.8, 0.0), 0.0, 0.0],
		[0.17, 1.0, Vector3(0.3, 1.2, -0.2), Vector3(-0.14, 0.04, 1.0), Vector3(-0.5, -0.8, 0.0), -0.65, 0.0],
		[0.28, 1.0, Vector3(0.12, 1.26, 0.46), Vector3(-0.04, 0.02, 1.0), Vector3(-0.5, -0.8, 0.0), 0.45, 0.3],
		[0.36, 1.0, Vector3(0.12, 1.26, 0.44), Vector3(-0.04, 0.02, 1.0), Vector3(-0.5, -0.8, 0.0), 0.45, 0.3],
		[0.64, 0.0, Vector3(0.3, 1.15, 0.0), Vector3(-0.1, 0.2, 1.0), Vector3(-0.5, -0.8, 0.0), 0.0, 0.0]]},
	# Fauchage à deux mains : batte, pelle, hache de guerre
	"balayage": {"deux_mains": 0.17, "cles": [
		[0.0, 0.0, Vector3(0.3, 1.2, 0.2), Vector3(0.3, 0.8, 0.2), Vector3(-0.8, 0.2, 0.4), 0.0, 0.0],
		[0.17, 1.0, Vector3(0.34, 1.36, -0.02), Vector3(0.62, 0.62, -0.5), Vector3(-0.6, 0.3, 0.7), -0.95, 0.0],
		[0.28, 1.0, Vector3(0.04, 1.2, 0.48), Vector3(0.1, 0.05, 1.0), Vector3(-1.0, -0.05, 0.1), 0.3, 0.2],
		[0.38, 1.0, Vector3(-0.28, 1.24, 0.3), Vector3(-0.95, 0.15, 0.2), Vector3(-0.2, 0.0, -1.0), 0.95, 0.12],
		[0.7, 0.0, Vector3(0.1, 1.1, 0.35), Vector3(-0.2, 0.7, 0.6), Vector3(-0.9, 0.0, -0.3), 0.0, 0.0]]},
	# Le même, qui repart de la gauche
	"balayage_retour": {"deux_mains": 0.17, "cles": [
		[0.0, 0.0, Vector3(0.0, 1.2, 0.35), Vector3(-0.3, 0.7, 0.4), Vector3(0.9, 0.0, 0.3), 0.0, 0.0],
		[0.17, 1.0, Vector3(-0.22, 1.34, 0.22), Vector3(-0.8, 0.5, -0.35), Vector3(0.4, 0.2, 0.9), 0.9, 0.0],
		[0.28, 1.0, Vector3(0.08, 1.18, 0.5), Vector3(0.05, 0.05, 1.0), Vector3(1.0, -0.05, -0.05), -0.05, 0.2],
		[0.38, 1.0, Vector3(0.36, 1.2, 0.3), Vector3(0.9, 0.1, 0.35), Vector3(0.35, 0.0, -0.95), -0.7, 0.12],
		[0.7, 0.0, Vector3(0.3, 1.1, 0.3), Vector3(0.3, 0.7, 0.6), Vector3(0.8, 0.0, -0.5), 0.0, 0.0]]},
	# Coup de pointe rapide, d'une seule main
	"pique": {"cles": [
		[0.0, 0.0, Vector3(0.3, 1.1, 0.15), Vector3(-0.1, 0.3, 0.95), Vector3(-0.6, -0.5, 0.5), 0.0, 0.0],
		[0.17, 1.0, Vector3(0.32, 1.22, -0.08), Vector3(-0.2, 0.35, 1.0), Vector3(-0.6, -0.5, 0.5), -0.6, 0.0],
		[0.28, 1.0, Vector3(0.06, 1.28, 0.62), Vector3(-0.15, 0.3, 1.0), Vector3(-0.6, -0.5, 0.5), 0.6, 0.25],
		[0.35, 1.0, Vector3(0.06, 1.27, 0.6), Vector3(-0.15, 0.3, 1.0), Vector3(-0.6, -0.5, 0.5), 0.6, 0.25],
		[0.58, 0.0, Vector3(0.3, 1.1, 0.2), Vector3(-0.1, 0.2, 1.0), Vector3(-0.6, -0.5, 0.5), 0.0, 0.0]]},
	# Le bras part de derrière l'épaule et l'objet quitte la main à l'impact
	"lancer": {"cles": [
		[0.0, 0.0, Vector3(0.35, 1.2, 0.2), Vector3(0.1, 0.9, 0.2), Vector3(-0.3, 0.2, 0.9), 0.0, 0.0],
		[0.17, 1.0, Vector3(0.38, 1.68, -0.22), Vector3(0.1, 0.6, -0.8), Vector3(-0.1, 0.8, 0.6), -0.85, -0.18],
		[0.28, 1.0, Vector3(0.12, 1.62, 0.5), Vector3(0.0, 0.5, 0.85), Vector3(0.0, -0.85, 0.5), 0.45, 0.25],
		[0.4, 1.0, Vector3(-0.12, 1.1, 0.5), Vector3(-0.1, -0.4, 0.9), Vector3(0.0, -0.9, -0.4), 0.7, 0.4],
		[0.72, 0.0, Vector3(0.2, 1.0, 0.3), Vector3(0.0, 0.4, 0.8), Vector3(0.0, -0.8, 0.4), 0.0, 0.0]]},
	"avaler": {"doux": true, "cles": [
		[0.0, 0.0, Vector3(0.2, 1.2, 0.35), Vector3.UP, Vector3.RIGHT, 0.0, 0.0],
		[0.3, 1.0, Vector3(0.08, 1.46, 0.25), Vector3(0.0, 0.85, -0.5), Vector3.RIGHT, 0.0, -0.05],
		[0.75, 1.0, Vector3(0.07, 1.52, 0.23), Vector3(0.0, 0.1, -1.0), Vector3.RIGHT, 0.0, -0.18],
		[1.05, 0.0, Vector3(0.2, 1.2, 0.35), Vector3.UP, Vector3.RIGHT, 0.0, 0.0]]},
	"ramasser": {"doux": true, "bas": 0.85, "cles": [
		[0.0, 0.0, Vector3(0.2, 1.0, 0.4), Vector3.UP, Vector3.RIGHT, 0.0, 0.0],
		[0.24, 1.0, Vector3(0.16, 0.5, 0.42), Vector3(0.0, 0.3, 1.0), Vector3.RIGHT, 0.25, 0.45],
		[0.36, 1.0, Vector3(0.14, 0.52, 0.4), Vector3(0.0, 0.3, 1.0), Vector3.RIGHT, 0.25, 0.45],
		[0.68, 0.0, Vector3(0.2, 1.0, 0.3), Vector3.UP, Vector3.RIGHT, 0.0, 0.0]]},
	"utiliser": {"doux": true, "cles": [
		[0.0, 0.0, Vector3(0.2, 1.0, 0.4), Vector3.UP, Vector3.RIGHT, 0.0, 0.0],
		[0.2, 1.0, Vector3(0.12, 1.15, 0.5), Vector3(0.0, 0.7, 0.7), Vector3.RIGHT, 0.2, 0.12],
		[0.32, 1.0, Vector3(0.12, 1.12, 0.52), Vector3(0.0, 0.6, 0.8), Vector3.RIGHT, 0.2, 0.12],
		[0.6, 0.0, Vector3(0.2, 1.0, 0.3), Vector3.UP, Vector3.RIGHT, 0.0, 0.0]]},
	# Va chercher l'objet dans le dos
	"sortir": {"doux": true, "cles": [
		[0.0, 1.0, Vector3(0.3, 1.45, -0.22), Vector3(0.3, 0.8, -0.5), Vector3.RIGHT, -0.3, 0.0],
		[0.32, 0.0, Vector3(0.3, 1.2, 0.2), Vector3(0.1, 0.8, 0.5), Vector3.RIGHT, 0.0, 0.0]]},
	# Zombies : les deux bras s'abattent (dégâts à 0,4 s)
	"griffer": {"miroir": true, "cles": [
		[0.0, 0.0, Vector3(0.22, 1.3, 0.4), Vector3.FORWARD, Vector3.RIGHT, 0.0, 0.0],
		[0.26, 1.0, Vector3(0.28, 1.78, 0.1), Vector3.UP, Vector3.RIGHT, -0.15, -0.3],
		[0.4, 1.0, Vector3(0.1, 1.15, 0.62), Vector3.BACK, Vector3.RIGHT, 0.1, 0.5],
		[0.5, 1.0, Vector3(0.08, 0.95, 0.5), Vector3.BACK, Vector3.RIGHT, 0.1, 0.55],
		[0.85, 0.0, Vector3(0.2, 1.1, 0.4), Vector3.BACK, Vector3.RIGHT, 0.0, 0.0]]},
	"gifler": {"cles": [
		[0.0, 0.0, Vector3(0.3, 1.2, 0.3), Vector3.BACK, Vector3.RIGHT, 0.0, 0.0],
		[0.26, 1.0, Vector3(0.52, 1.42, -0.1), Vector3.RIGHT, Vector3.UP, -0.9, 0.0],
		[0.4, 1.0, Vector3(-0.02, 1.25, 0.62), Vector3.BACK, Vector3.UP, 0.6, 0.3],
		[0.48, 1.0, Vector3(-0.28, 1.12, 0.4), Vector3.LEFT, Vector3.UP, 0.85, 0.32],
		[0.8, 0.0, Vector3(0.1, 1.1, 0.4), Vector3.BACK, Vector3.UP, 0.0, 0.0]]},
}

## Façon de frapper selon l'objet tenu. Plusieurs gestes : ils se suivent.
const COUPS := {
	"hache_pierre": "hache", "hache_fer": "hache", "pioche_pierre": "pioche", "pioche_fer": "pioche",
	"massue": "pioche", "lance": "estoc", "epieu": "estoc", "torche": ["tranche", "revers"], "filet": "hache",
	"faux": "hache", "hallebarde": "estoc", "hache_ecorcheur": "pioche", "lame_noyee": ["tranche", "revers"], "masse_chantier": "pioche",
	"couteau": ["pique", "tranche", "pique", "revers"], "rapiere": ["pique", "pique", "revers"], "fourche": "estoc", "matraque_electrique": ["pique", "tranche"],
	"batte": ["balayage", "balayage_retour"], "batte_barbelee": ["balayage", "balayage_retour"], "pelle": ["balayage", "pioche"],
	"pied_de_biche": ["hache", "revers"], "masse": ["pioche", "balayage"], "hache_guerre": ["hache", "balayage_retour"],
	"espadon": ["balayage", "balayage_retour", "pioche"], "katana": ["hache", "balayage_retour", "tranche"],
}

## Gestes qui laissent un voile dans l'air.
const TRANCHANTS := ["hache", "pioche", "tranche", "revers", "estoc", "balayage", "balayage_retour", "pique"]


## Le n-ième coup donné avec cet objet.
static func coup(objet: String, n: int) -> String:
	if DB.OBJETS.get(objet, {}).get("type", "") == "jet":
		return "lancer"
	var g = COUPS.get(objet, ["tranche", "revers"])
	return g if g is String else g[posmod(n, g.size())]


static func duree(nom: String) -> float:
	return TOUS[nom]["cles"][-1][0]


## Pose à l'instant t : {poids, pos, axe, arete, torsion, penche}
static func pose(nom: String, t: float) -> Dictionary:
	var cles: Array = TOUS[nom]["cles"]
	var i := 0
	while i < cles.size() - 2 and t > cles[i + 1][0]:
		i += 1
	var a: Array = cles[i]
	var b: Array = cles[i + 1]
	var f := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	if TOUS[nom].get("doux", false) or b[1] < 1.0 or i == 0:
		f = smoothstep(0.0, 1.0, f)
	elif i == 1:
		f = f * f          # le coup accélère jusqu'à l'impact
	else:
		f = 1.0 - (1.0 - f) * (1.0 - f)
	return {
		"poids": lerpf(a[1], b[1], f),
		"pos": (a[2] as Vector3).lerp(b[2], f),
		"axe": _tourner(a[3], b[3], f),
		"arete": _tourner(a[4], b[4], f),
		"torsion": lerpf(a[5], b[5], f),
		"penche": lerpf(a[6], b[6], f),
	}


static func _tourner(a: Vector3, b: Vector3, f: float) -> Vector3:
	var u := a.normalized()
	var v := b.normalized()
	return v if u.dot(v) > 0.999 or u.dot(v) < -0.999 else u.slerp(v, f)
