class_name Histoire
extends RefCounted
## Textes de l'histoire et des habitants. À enrichir librement.

const HABITANTS := [
	{"role": "mado", "nom": "Mado", "modele": "personnages/hooded_adventurer", "pos": Vector2(2.2, 3.6), "rot": 0.6},
	{"role": "ilyes", "nom": "Ilyès", "modele": "personnages/adventurer", "pos": Vector2(-5.0, -4.4), "rot": 0.4},
	{"role": "nour", "nom": "Nour", "modele": "personnages/hooded_adventurer", "pos": Vector2(11.0, -1.2), "rot": 3.6, "soigneur": "village"},
	{"role": "basile", "nom": "Basile", "modele": "personnages/worker", "pos": Vector2(1.0, -12.9), "rot": 0.0, "rayon": "Ressources"},
	{"role": "zora", "nom": "Zora", "modele": "personnages/hooded_adventurer", "pos": Vector2(5.9, -10.95), "rot": 0.0, "rayon": "Blobs"},
	{"role": "leonie", "nom": "Léonie", "modele": "personnages/hooded_adventurer", "pos": Vector2(-4.4, -13.6), "rot": 0.2, "rayon": "Fruits et légumes", "genre": "primeur", "etal": "PRIMEUR"},
	{"role": "gustave", "nom": "Gustave", "modele": "personnages/worker", "pos": Vector2(-10.6, -10.8), "rot": 0.8, "rayon": "Viandes", "genre": "boucher", "etal": "BOUCHERIE"},
	{"role": "honorine", "nom": "Honorine", "modele": "personnages/hooded_adventurer", "pos": Vector2(-8.0, 1.6), "rot": 1.2, "rayon": "À manger, à boire", "genre": "auberge"},
	{"role": "sacha", "nom": "Sacha", "modele": "personnages/adventurer", "pos": Vector2(-4.6, 2.4), "rot": 1.2, "diplomate": true},
]


static func dialogue(role: String, f: Dictionary) -> Array:
	match role:
		"mado":
			if f["quete"] == 0:
				return [
					"Doucement... Tu as dormi longtemps. Trop longtemps. Bienvenue au Refuge des Cendres.",
					"Le monde que tu connaissais n'existe plus. Ils sont arrivés du ciel : des blobs, par milliers. Pas des conquérants, non... des esclaves. On ne sait toujours pas de qui.",
					"On les reconnaît de loin : une bouche ronde, un fer au poignet, et un seul mot, « blob ». Ils sont doux comme des agneaux et bêtes comme leurs pieds. Rien ne les tue, et les zombies ne les regardent même pas.",
					"Ils portaient un virus, sans le savoir. Au début, quelques malades. Puis des villes entières. Aujourd'hui, huit humains sur dix sont devenus des zombies.",
					"Méfie-toi de la nuit : c'est là qu'ils chassent. Et du bruit, qui les attire de loin.",
					"Si tu tombes, ils ne te tueront pas tout de suite. Ils te ramèneront à leur camp... pour te garder au frais.",
					"Commence par ramasser des branches, des pierres et de la fibre autour du village. {menu} ouvre ton sac et tout ce que tu peux fabriquer.",
				]
			if f["quete"] == _retour_mado():
				return [
					"La Brute est tombée ? Alors c'est toi, le vacarme qu'on a entendu cette nuit.",
					"D'autres camps existent, plus loin. Et d'autres villages aussi. Certains nous aideront, d'autres nous vendraient pour une boîte de conserve.",
					"Tu as gagné ta place ici. Maintenant, il te faut des bras. Les blobs ne courent plus la forêt : les marchands les ont tous ramassés. Zora en a en cage, au fond du village. Ils comprennent tout ce qu'on leur dit, et ils obéissent. Pourquoi, on préfère ne pas y penser.",
					"Vends d'abord à Basile ce que tu as de trop, puis choisis-en un et fais-le blober pour toi. Ici, tout s'achète et tout se vend, en éclats de leurs vaisseaux.",
				]
			if f["quete"] >= DB.QUETES.size():
				return ["Repose-toi, renforce ta base. Ce monde n'a pas fini de changer."]
			return ["Continue comme ça. Ce que tu dois faire maintenant : %s." % DB.QUETES[f["quete"]]["titre"]]
		"ilyes":
			return [
				["Les zombies entendent mieux qu'ils ne voient. Accroupis-toi et ils te rateront à dix pas.", "Un coup de fusil, et tout le camp rapplique. L'arc, c'est la vie."],
				["Le camp des Affamés ? J'y ai vu un blob, avant que les marchands les ramassent tous. Il se promenait au milieu des zombies, et aucun ne le touchait. Il m'a regardé, il a dit « blob », et je suis parti en courant."],
				["J'ai tiré sur un blob, une fois. Il a rebondi. Il s'est relevé, il a dit « blob ». J'ai eu honte."],
				["Pose des pieux et des palissades avant la nuit. Une base éclairée et bruyante finit toujours par être trouvée."],
			].pick_random()
		"nour":
			return [
				["Ton animal est à terre ? Il n'est pas forcément perdu. Prends-le sur tes épaules et amène-le-moi : un peu de paille, un peu de temps, et il remarchera.", "Mais ne traîne pas. Deux jours sans soins, et même moi je n'y peux rien."],
				["Il y a des chiens errants autour des vieilles maisons. Ils avaient des maîtres, avant. Approche doucement, collier en main : ils n'attendent que ça."],
				["Une mangeoire pleine, un mâle, une femelle, et de la patience. C'est comme ça que le monde d'avant a commencé."],
				["Les loups ne sont pas nos ennemis. Garde ton calme, ne cours pas, et passe-lui un collier. Il te suivra jusqu'au bout."],
				["Un cerf apprivoisé t'apportera des baies et de la fibre, si tu lui laisses un coffre à portée."],
				["Fais bouillir ton eau. Et cuis ta viande. J'ai enterré trop de gens pressés."],
				["Blober ? Personne ne sait ce que ça veut dire. Mais dis-leur « va blober du bois », et tu auras du bois."],
			].pick_random()
	return ["..."]


## Rang de la quête où l'on revient voir Mado.
static func _retour_mado() -> int:
	for i in range(1, DB.QUETES.size()):
		if DB.QUETES[i]["evt"] == "parler" and DB.QUETES[i]["cible"] == "mado":
			return i
	return -1


## Ce que dit Basile, qui vend un peu de tout. Les autres : Boutiques.accueil.
static func accueil() -> String:
	return [
		"Basile : « Alors, ça blobe ? Pose tes affaires, je te fais un prix. »",
		"Basile : « Plus j'en ai, moins je paie. C'est pas moi, c'est l'économie. »",
		"Basile : « Rien n'est volé. Enfin, plus personne n'est là pour le dire. »",
	].pick_random()
