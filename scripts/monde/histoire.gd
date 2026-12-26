class_name Histoire
extends RefCounted
## Textes de l'histoire et des habitants. À enrichir librement.

const HABITANTS := [
	{"role": "mado", "nom": "Mado", "modele": "personnages/hooded_adventurer", "pos": Vector2(2.2, 3.6), "rot": 0.6},
	{"role": "ilyes", "nom": "Ilyès", "modele": "personnages/adventurer", "pos": Vector2(-5.0, -4.4), "rot": 0.4},
	{"role": "nour", "nom": "Nour", "modele": "personnages/hooded_adventurer", "pos": Vector2(11.0, -1.2), "rot": 3.6},
]


static func dialogue(role: String, f: Dictionary) -> Array:
	match role:
		"mado":
			if f["quete"] == 0:
				return [
					"Doucement... Tu as dormi longtemps. Trop longtemps. Bienvenue au Refuge des Cendres.",
					"Le monde que tu connaissais n'existe plus. Ils sont arrivés du ciel : des blobs, par milliers. Pas des conquérants, non... des esclaves. On ne sait toujours pas de qui.",
					"Ils portaient un virus. Au début, quelques malades. Puis des villes entières. Aujourd'hui, huit humains sur dix sont devenus des zombies.",
					"Méfie-toi de la nuit : c'est là qu'ils chassent. Et du bruit, qui les attire de loin.",
					"Si tu tombes, ils ne te tueront pas tout de suite. Ils te ramèneront à leur camp... pour te garder au frais.",
					"Commence par ramasser des branches, des pierres et de la fibre autour du village. {menu} ouvre ton sac et tout ce que tu peux fabriquer.",
				]
			if f["quete"] == DB.QUETES.size() - 1:
				return [
					"La Brute est tombée ? Alors c'est toi, le vacarme qu'on a entendu cette nuit.",
					"D'autres camps existent, plus loin. Et d'autres villages aussi. Certains nous aideront, d'autres nous vendraient pour une boîte de conserve.",
					"Tu as gagné ta place ici. La suite, on l'écrira ensemble.",
				]
			if f["quete"] >= DB.QUETES.size():
				return ["Repose-toi, renforce ta base. Ce monde n'a pas fini de changer."]
			return ["Continue comme ça. Ce que tu dois faire maintenant : %s." % DB.QUETES[f["quete"]]["titre"]]
		"ilyes":
			return [
				["Les zombies entendent mieux qu'ils ne voient. Accroupis-toi et ils te rateront à dix pas.", "Un coup de fusil, et tout le camp rapplique. L'arc, c'est la vie."],
				["Le camp des Affamés ? Il y a un blob là-bas. Vivant. Ils lui obéissent, ou c'est lui qui leur obéit. Je n'ai pas osé rester pour savoir."],
				["Pose des pieux et des palissades avant la nuit. Une base éclairée et bruyante finit toujours par être trouvée."],
			].pick_random()
		"nour":
			return [
				["Les loups ne sont pas nos ennemis. Affaiblis-en un, garde ton calme, et passe-lui un collier. Il te suivra jusqu'au bout."],
				["Un cerf apprivoisé t'apportera des baies et de la fibre, si tu lui laisses un coffre à portée."],
				["Fais bouillir ton eau. Et cuis ta viande. J'ai enterré trop de gens pressés."],
			].pick_random()
	return ["..."]
