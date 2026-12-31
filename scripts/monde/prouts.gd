class_name Prouts
extends Node
## Chaque fois qu'un joueur se baisse, il risque de lâcher un prout, et les zombies ont l'ouïe fine.
## Les flageolets augmentent la chance ; l'effet passe avec la digestion. L'hôte décide.

const CHANCE := 0.02             # à chaque fois qu'on se baisse
const CHANCE_MAX := 0.6          # même gavé de flageolets
const DIGESTION := 0.0003        # chance perdue par seconde : une boîte (0.15) passe en un peu plus de huit minutes
const BRUIT := 30.0              # en mètres : bien plus que des pas de course, bien moins qu'un coup de feu
const SONS := 7                  # assets/sons/prout_1.ogg à prout_7.ogg

var monde: Monde
var imposee := -1.0              # chance imposée par les essais automatiques
var _baisses := {}               # pair -> accroupi à l'image d'avant


func chance(f: Dictionary) -> float:
	return minf(CHANCE + f.get("gaz", 0.0), CHANCE_MAX)


func manger(j: Joueur, gaz: float) -> void:
	j.fiche["gaz"] = minf(j.fiche.get("gaz", 0.0) + gaz, CHANCE_MAX - CHANCE)
	monde.actions.prevenir(j, "Ton ventre gargouille... Évite de te baisser près des zombies.")


func _physics_process(delta: float) -> void:
	if not monde.charge or not multiplayer.is_server():
		return
	for j: Joueur in monde.entites.joueurs():
		if j.fiche.get("gaz", 0.0) > 0.0:
			j.fiche["gaz"] = maxf(j.fiche["gaz"] - DIGESTION * delta, 0.0)
		var avant: bool = _baisses.get(j.pair, false)
		_baisses[j.pair] = j.accroupi
		if j.accroupi and not avant and not j.mort and randf() < (chance(j.fiche) if imposee < 0.0 else imposee):
			lacher(j)


func lacher(j: Joueur) -> void:
	_entendre.rpc(j.global_position + Vector3.UP * 0.6, randi_range(1, SONS))
	monde.bruit(j.global_position, BRUIT)


## Tout le monde entend le même.
@rpc("authority", "call_local", "reliable")
func _entendre(p: Vector3, lequel: int) -> void:
	Sons.jouer("prout_%d" % lequel, p, BRUIT * 1.5, 5.0)
