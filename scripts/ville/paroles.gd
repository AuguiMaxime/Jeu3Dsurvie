class_name Paroles
extends RefCounted
## Ce que disent les habitants des villes, selon l'état de la ville. Les phrases sont dans textes/ (voir Textes).

const LORE := 0.3                  # part des discussions où l'on glisse une phrase de lore, dès qu'il y en a


static func dire(g: Dictionary, s: Societe, nuit: bool, hostile: bool, jour: int, maitre := false) -> Array:
	if hostile:
		return [Textes.hasard("Habitant : tu es un ennemi")]
	if nuit and g["metier"] != "garde":
		return [Textes.hasard("Habitant : la nuit")]
	var r := []
	var ici: int = maxi(jour - g["depuis"], 0)
	r.append("%s. %s, %s." % [g["nom"], s.metier_de(g).capitalize().replace(" De La Chapelle", " de la chapelle"), "ici depuis aujourd'hui" if ici == 0 else "ici depuis %d jour%s" % [ici, "s" if ici > 1 else ""]])
	r.append(Textes.hasard("Métier : " + g["metier"]))
	if maitre:
		r.append(Textes.hasard("Habitant : la ville est à toi" + (", mécontent" if s.humeur < 0.4 else (", content" if s.humeur > 0.72 else ""))))
		return r
	var lore := Textes.suite("Lore : ce que racontent les habitants")
	if not lore.is_empty() and randf() < LORE:
		r.append(lore.pick_random())
		return r
	# Le dernier mort est dans toutes les conversations
	if not s.tombes.is_empty() and randf() < 0.6:
		r.append(Textes.hasard("Habitant : un voisin est mort", {"mort": s.tombes[-1]}))
	elif s.faim > 0 or s.jours_de_vivres() < 1.5:
		r.append(Textes.hasard("Habitant : la ville a faim"))
	elif s.peur > 0.35:
		r.append(Textes.hasard("Habitant : la ville a peur"))
	elif s.jours_de_vivres() > 7.0:
		r.append(Textes.hasard("Habitant : la ville va bien"))
	return r
