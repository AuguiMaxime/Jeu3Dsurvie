class_name Crochetage
extends Node
## Crocheter une serrure : une chance de réussir, sinon on recommence. Plus on en fait, plus c'est rapide et sûr.
## Chaque essai fait du bruit : zombies, habitants et hommes en armes des alentours viennent vérifier.

# duree : secondes à maintenir pour un débutant ; chance : de réussir pour un débutant ; bruit : en mètres
const SERRURES := {
	"cage": {"duree": 4.0, "chance": 0.60, "bruit": 14.0},
	"cellule": {"duree": 5.0, "chance": 0.50, "bruit": 14.0},
	"coffre": {"duree": 6.0, "chance": 0.40, "bruit": 13.0},
}
const PAR_NIVEAU := 0.015        # chance gagnée à chaque niveau
const SUR := 0.97                # même un maître rate de temps en temps
const EXPERT := 0.35             # part de la durée et du bruit (au moins) qui reste au niveau maximum
const DISCRET := 0.55
const REUSSI := 45.0             # expérience
const RATE := 20.0

var monde: Monde
var imposee := -1.0              # chance imposée par les essais automatiques


func _part(j: Joueur) -> float:
	return clampf(j.niveau("crochetage") / float(DB.NIVEAU_MAX), 0.0, 1.0)


func duree(j: Joueur, sorte: String) -> float:
	return SERRURES[sorte]["duree"] * lerpf(1.0, EXPERT, _part(j))


func chance(j: Joueur, sorte: String) -> float:
	return minf(SERRURES[sorte]["chance"] + j.niveau("crochetage") * PAR_NIVEAU, SUR)


## Chez le joueur : ce qui s'affiche devant la serrure.
func usage(j: Joueur, genre: String, id: Variant, texte: String, sorte: String) -> Dictionary:
	return {"genre": genre, "id": id, "texte": "Maintenir pour crocheter %s (%d %%)" % [texte, roundi(chance(j, sorte) * 100.0)], "maintenir": duree(j, sorte)}


## Chez l'hôte, une fois la touche tenue assez longtemps. Vrai si la serrure cède.
## chez_eux : c'est un cambriolage, ceux qui viennent voir n'aimeront pas le trouver là.
func tenter(j: Joueur, sorte: String, p: Vector3, chez_eux := false) -> bool:
	var reussi := randf() < (chance(j, sorte) if imposee < 0.0 else imposee)
	monde.entites.montrer_action(j, "ramasser")
	monde.actions.gagner(j, "crochetage", REUSSI if reussi else RATE)
	if not reussi:
		monde.actions.prevenir(j, "Raté, la serrure résiste. Recommence, mais le bruit peut attirer du monde.")
	ameuter(p, SERRURES[sorte]["bruit"] * lerpf(1.0, DISCRET, _part(j)), j if chez_eux else null)
	return reussi


## Tous ceux qui entendent viennent voir.
func ameuter(p: Vector3, rayon: float, suspect: Joueur = null) -> void:
	monde.bruit(p, rayon)
	for e: Entite in monde.entites.liste.values():
		if e is Soldat and e.global_position.distance_to(p) < rayon:
			e.entendre(p)
	for v: Ville in monde.villes.values():
		if v.plan and v.contient(p, rayon):
			v.verifier(p, rayon, suspect)
