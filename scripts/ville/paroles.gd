class_name Paroles
extends RefCounted
## Ce que disent les habitants des villes. À enrichir librement.

const METIER := {
	"maire": ["Notre ville n'appartient à personne. On vote, on se dispute, et le lendemain on se remet au travail.", "Tout est écrit dans le registre, à côté : les naissances, les départs, les morts. Surtout les morts."],
	"garde": ["Range ton arme en ville et tout ira bien.", "La nuit, on les entend gratter contre le mur. On s'y habitue. Presque.", "Touche à un habitant et tu auras toute la caserne sur le dos."],
	"fermier": ["La terre est fatiguée, mais elle nourrit encore son monde.", "Tant qu'il y a des bras aux champs, il y a de la soupe le soir.", "Si tu as des vivres en trop, le grenier est au bout de la grand-rue."],
	"boulanger": ["Du vrai pain ! Tu te rends compte ? Avant, on trouvait ça normal.", "Le four n'a pas refroidi depuis le premier hiver."],
	"aubergiste": ["Assieds-toi. Ici, on ne demande pas d'où tu viens.", "J'ai entendu un blob dire « blob » pendant trois heures. Personne n'a osé l'interrompre."],
	"soignant": ["Une morsure, ça se lave tout de suite. Après, il faut un antidote.", "Je n'ai pas sauvé tout le monde. Mais j'en ai sauvé."],
	"forgeron": ["Une bonne lame, c'est la moitié de la survie. L'autre moitié, c'est de courir.", "Ramène-moi de la ferraille et je te dirai ce qu'elle a été."],
	"marchand": ["Les étals se remplissent doucement. Repasse, il y aura du choix.", "Avant, je vendais des téléphones. Maintenant, des navets. On s'est bien moins disputés pour des téléphones."],
	"instituteur": ["Les petits ne sont jamais allés plus loin que le rempart. Je leur dessine la mer au tableau.", "Un enfant m'a demandé ce que voulait dire « blober ». Je lui ai dit d'aller blober ailleurs."],
	"pretre": ["Chaque nom gravé derrière la chapelle a été quelqu'un.", "On ne ramène personne. Alors on se souvient."],
	"magasinier": ["Tout ce que mange la ville sort de ces caisses. Compte-les bien.", "Tu peux déposer des vivres ici. Te servir, c'est une autre histoire."],
	"macon": ["On ne construit pas une maison, on parie que quelqu'un viendra y vivre.", "Il reste des maisons vides. Il suffirait que les gens reviennent."],
	"bucheron": ["Le bois, c'est la chaleur, les toits et les cercueils.", "Je ne m'éloigne plus des remparts. Les arbres, eux, ne bougent pas."],
	"ferrailleur": ["Cette voiture a fait trois cent mille kilomètres pour finir en casseroles.", "Sous la rouille, il y a toujours quelque chose qui sert."],
}
const NUIT := ["Il est tard. Rentre te mettre à l'abri.", "Chut... On dort, ici."]
const FAIM := ["On n'a plus rien à manger. Mes voisins font leurs sacs.", "Les réserves sont vides. Si ça continue, je pars aussi."]
const PEUR := ["Je ne sors plus sans regarder derrière moi.", "Trop de sang dans ces rues, ces jours-ci."]
const PROSPERE := ["Le grenier est plein. Ça faisait longtemps qu'on n'avait pas dormi tranquilles.", "De nouvelles têtes chaque semaine ! La ville revit."]
const MAITRE := ["Les greniers, les gardes, les impôts : tout passe par toi, maintenant.", "On t'a vu passer au registre. Ici, on parle déjà de toi."]
const CONTENT := ["Depuis que la ville est à toi, on respire. Continue comme ça.", "Ma famille mange à sa faim. Merci."]
const MECONTENT := ["Les impôts nous étranglent. Tu devrais écouter les gens, avant qu'ils crient.", "On ne travaille pas pour ton coffre. On en a chassé d'autres avant toi."]
const HOSTILE := ["Au secours ! C'est lui !", "Ne m'approche pas !"]


const ENFANT := ["On joue à attrape-zombie. C'est toujours moi le zombie.", "Le blob du champ m'a dit « blob ». Je crois qu'il m'aime bien.", "Quand je serai grand, j'aurai une hache comme la tienne.", "Maman dit qu'avant, il y avait des glaces dans des camions.", "Tu as déjà vu la mer ? En vrai ?"]


static func dire(g: Dictionary, s: Societe, nuit: bool, hostile: bool, jour: int, maitre := false) -> Array:
	if hostile:
		return [HOSTILE.pick_random()]
	if nuit and g["metier"] != "garde":
		return [NUIT.pick_random()]
	if g["metier"] == "enfant":
		var reste := ceili(Societe.ADULTE - g["age"])
		return ["%s, %s." % [g["nom"], "l'enfant de " + g["parents"] if g.has("parents") else "un enfant de la ville"] + (" Bientôt adulte !" if reste <= 2 else ""), ENFANT.pick_random()]
	var r := []
	var ici: int = maxi(jour - g["depuis"], 0)
	r.append("%s. %s, %s." % [g["nom"], s.metier_de(g).capitalize().replace(" De La Chapelle", " de la chapelle"), "ici depuis aujourd'hui" if ici == 0 else "ici depuis %d jour%s" % [ici, "s" if ici > 1 else ""]])
	r.append(METIER[g["metier"]].pick_random())
	if maitre:
		r.append((MECONTENT if s.humeur < 0.4 else (CONTENT if s.humeur > 0.72 else MAITRE)).pick_random())
		return r
	# Le dernier mort est dans toutes les conversations
	if not s.tombes.is_empty() and randf() < 0.6:
		r.append(["Tu as su, pour %s ? On vient de poser sa pierre derrière la chapelle.", "%s nous manque. Personne ne prendra sa place."].pick_random() % s.tombes[-1])
	elif s.faim > 0 or s.jours_de_vivres() < 1.5:
		r.append(FAIM.pick_random())
	elif s.peur > 0.35:
		r.append(PEUR.pick_random())
	elif s.jours_de_vivres() > 7.0:
		r.append(PROSPERE.pick_random())
	return r
