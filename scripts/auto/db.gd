extends Node
## Toutes les données du jeu : objets, recettes, constructions, créatures, quêtes.
## Pour ajouter un objet ou une recette, il suffit d'ajouter une ligne ici.

const TAILLE_INVENTAIRE := 32
const TAILLE_BARRE := 8
const TAILLE_COFFRE := 24
const RAYON_BASE := 30.0

# type : ressource, conso (se consomme), outil, arme, tir, munition, equip, special
# taille : longueur en mètres quand l'objet est tenu en main
const OBJETS := {
	# --- Ressources ---
	"bois": {"nom": "Bois", "type": "ressource", "pile": 50, "modele": "ressources/wood-log-a", "desc": "Une bûche. La base de toute construction."},
	"branche": {"nom": "Branche", "type": "ressource", "pile": 50, "modele": "armes/wand-stick", "desc": "Se ramasse au sol ou en coupant des arbres."},
	"pierre": {"nom": "Pierre", "type": "ressource", "pile": 50, "modele": "ressources/stone-chunks-small", "desc": "Se ramasse au sol ou se mine."},
	"fibre": {"nom": "Fibre", "type": "ressource", "pile": 50, "modele": "foret/grass-2-c-singlesided", "desc": "Fibre végétale, pour les cordes et les tissus."},
	"minerai_fer": {"nom": "Minerai de fer", "type": "ressource", "pile": 50, "modele": "ressources/iron-nuggets", "teinte": Color(0.55, 0.25, 0.12, 1.0), "desc": "À fondre dans un four."},
	"lingot_fer": {"nom": "Lingot de fer", "type": "ressource", "pile": 50, "modele": "ressources/iron-bar", "desc": "Métal solide pour les bons outils."},
	"planche": {"nom": "Planche", "type": "ressource", "pile": 50, "modele": "ressources/wood-plank-a", "desc": "Bois scié à l'établi."},
	"corde": {"nom": "Corde", "type": "ressource", "pile": 30, "modele": "ressources/textiles-c", "desc": "Trois fibres tressées."},
	"tissu": {"nom": "Tissu", "type": "ressource", "pile": 30, "modele": "ressources/textiles-b", "desc": "Trouvé dans les ruines ou tissé."},
	"cuir": {"nom": "Cuir", "type": "ressource", "pile": 30, "modele": "ressources/textiles-a", "desc": "Récupéré sur les animaux."},
	"ferraille": {"nom": "Ferraille", "type": "ressource", "pile": 50, "modele": "ressources/parts-pile-small", "desc": "Restes du monde d'avant."},
	"ramure": {"nom": "Ramure", "type": "ressource", "pile": 20, "modele": "decor/ramure", "desc": "Bois tombés d'un cerf bien nourri. Pour l'épieu, ou à vendre."},
	# --- Nourriture et soins ---
	"baies": {"nom": "Baies", "type": "conso", "pile": 20, "modele": "ressources/food-berry-blue", "faim": 8, "soif": 5, "desc": "Un peu de faim, un peu de soif."},
	"champignon": {"nom": "Champignon", "type": "conso", "pile": 20, "modele": "nature/mushroom-tan", "faim": 6, "infection": 3, "desc": "Comestible... à peu près. Sert aux antidotes."},
	"fleur": {"nom": "Fleur médicinale", "type": "ressource", "pile": 20, "modele": "nature/flower-purple-a", "desc": "Sert aux bandages et aux antidotes."},
	"viande_crue": {"nom": "Viande crue", "type": "conso", "pile": 20, "modele": "ressources/viande", "teinte": Color(0.8, 0.25, 0.25), "faim": 12, "infection": 15, "desc": "Risque d'infection ! Mieux vaut la cuire."},
	"legumes": {"nom": "Légumes", "type": "conso", "pile": 50, "modele": "nature/crop-carrot", "faim": 14, "soif": 3, "desc": "Cultivés derrière les remparts. La base de tout repas en ville."},
	"pain": {"nom": "Pain", "type": "conso", "pile": 20, "modele": "ressources/pain", "faim": 30, "desc": "Une vraie miche, croûte et tout."},
	"viande_cuite": {"nom": "Viande cuite", "type": "conso", "pile": 20, "modele": "ressources/viande", "teinte": Color(0.5, 0.28, 0.14), "faim": 45, "pv": 5, "desc": "Un vrai repas."},
	"soupe": {"nom": "Soupe forestière", "type": "conso", "pile": 10, "modele": "armes/mug-full", "faim": 35, "soif": 25, "chaleur": 25, "desc": "Nourrit, hydrate et réchauffe."},
	"lait": {"nom": "Lait de biche", "type": "conso", "pile": 10, "modele": "armes/potion-medium-blue", "teinte": Color(0.96, 0.93, 0.84), "faim": 22, "soif": 30, "pv": 3, "desc": "Donné par les biches nourries dans un enclos."},
	"gourde_vide": {"nom": "Gourde vide", "type": "special", "pile": 5, "modele": "armes/potion-medium-orange", "desc": "Remplis-la au bord de l'eau ({interagir})."},
	"eau_sale": {"nom": "Gourde d'eau sale", "type": "conso", "pile": 5, "modele": "armes/potion-medium-green", "soif": 40, "infection": 12, "rend": "gourde_vide", "desc": "À faire bouillir sur un feu de camp."},
	"eau_propre": {"nom": "Gourde d'eau potable", "type": "conso", "pile": 5, "modele": "armes/potion-medium-blue", "soif": 60, "rend": "gourde_vide", "desc": "Fraîche et sans danger."},
	"bandage": {"nom": "Bandage", "type": "conso", "pile": 10, "modele": "ressources/textiles-stack-small", "pv": 35, "desc": "Rend 35 points de vie. En main devant ton animal blessé, « {interagir} » le soigne."},
	"antidote": {"nom": "Antidote", "type": "conso", "pile": 10, "modele": "armes/potion-small-green", "infection": -60, "desc": "Fait reculer l'infection."},
	# --- Outils ---
	"hache_pierre": {"nom": "Hache en pierre", "type": "outil", "pile": 1, "modele": "armes/axe-a", "taille": 0.75, "degats": 12, "bois": 18, "roche": 4, "cadence": 0.75, "portee": 2.6, "desc": "Pour couper les arbres."},
	"pioche_pierre": {"nom": "Pioche en pierre", "type": "outil", "pile": 1, "modele": "decor/pickaxe", "taille": 0.8, "degats": 11, "bois": 5, "roche": 18, "cadence": 0.8, "portee": 2.6, "desc": "Pour miner la roche et le fer."},
	"hache_fer": {"nom": "Hache en fer", "type": "outil", "pile": 1, "modele": "armes/axe-1handed", "taille": 0.8, "degats": 22, "bois": 36, "roche": 6, "cadence": 0.7, "portee": 2.7, "desc": "Deux fois plus efficace."},
	"pioche_fer": {"nom": "Pioche en fer", "type": "outil", "pile": 1, "modele": "decor/pickaxe", "taille": 0.9, "degats": 18, "bois": 8, "roche": 36, "cadence": 0.75, "portee": 2.7, "teinte": Color(0.75, 0.85, 1.0), "desc": "Deux fois plus efficace."},
	"torche": {"nom": "Torche", "type": "outil", "pile": 1, "modele": "decor/torch-lit", "taille": 0.6, "degats": 8, "bois": 3, "roche": 2, "cadence": 0.7, "portee": 2.4, "lumiere": true, "desc": "Éclaire et réchauffe un peu."},
	# --- Armes ---
	"massue": {"nom": "Massue cloutée", "type": "arme", "pile": 1, "modele": "armes/hammer-c", "taille": 0.85, "degats": 24, "bois": 4, "roche": 4, "cadence": 0.85, "portee": 2.6, "desc": "Lourde et brutale."},
	"lance": {"nom": "Lance", "type": "arme", "pile": 1, "modele": "armes/spear-a", "taille": 1.8, "degats": 20, "bois": 3, "roche": 2, "cadence": 0.7, "portee": 3.6, "desc": "Garde les zombies à distance."},
	"epieu": {"nom": "Épieu à ramure", "type": "arme", "pile": 1, "modele": "armes/spear-a", "teinte": Color(0.86, 0.78, 0.62), "taille": 1.9, "degats": 33, "bois": 3, "roche": 2, "cadence": 0.75, "portee": 3.7, "desc": "Une lance aux pointes de cerf, bien plus méchante."},
	"machette": {"nom": "Machette", "type": "arme", "pile": 1, "modele": "armes/skeleton-blade", "taille": 0.85, "degats": 34, "bois": 12, "roche": 2, "cadence": 0.55, "portee": 2.7, "desc": "Rapide et tranchante."},
	"faux": {"nom": "Faux de la Matriarche", "type": "arme", "pile": 1, "modele": "armes/scythe", "taille": 1.6, "degats": 52, "bois": 6, "roche": 2, "cadence": 0.8, "portee": 3.3, "desc": "Prise à la Matriarche. Fauche tout ce qui approche."},
	"hallebarde": {"nom": "Hallebarde du Roi Gelé", "type": "arme", "pile": 1, "modele": "armes/halberd", "teinte": Color(0.55, 0.80, 1.0), "taille": 2.0, "degats": 58, "bois": 10, "roche": 4, "cadence": 0.9, "portee": 4.0, "desc": "Le givre ne fond jamais sur sa lame."},
	"hache_ecorcheur": {"nom": "Hache de l'Écorcheur", "type": "arme", "pile": 1, "modele": "armes/axe-2handed", "taille": 1.4, "degats": 74, "bois": 55, "roche": 6, "cadence": 1.1, "portee": 3.0, "desc": "Lente et terrible. Abat aussi les arbres en deux coups."},
	"lame_noyee": {"nom": "Lame du Noyeur", "type": "arme", "pile": 1, "modele": "armes/sword-e", "teinte": Color(0.45, 0.80, 0.45), "taille": 1.1, "degats": 42, "bois": 8, "roche": 2, "cadence": 0.45, "portee": 2.9, "desc": "Couverte de vase, plus vive que toutes les autres."},
	"masse_chantier": {"nom": "Masse du Contremaître", "type": "arme", "pile": 1, "modele": "armes/hammer-d", "taille": 1.2, "degats": 66, "bois": 5, "roche": 60, "cadence": 1.0, "portee": 2.8, "desc": "Écrase les crânes et les rochers."},
	"arc": {"nom": "Arc", "type": "tir", "pile": 1, "modele": "armes/bow-with-string", "taille": 1.1, "degats": 32, "cadence": 0.9, "munition": "fleche", "vitesse": 42.0, "bruit": 8, "desc": "Silencieux. Clic droit pour viser."},
	"fusil": {"nom": "Fusil à pompe", "type": "tir", "pile": 1, "modele": "armes/shotgun", "taille": 0.78, "degats": 90, "cadence": 1.1, "munition": "cartouche", "vitesse": 0.0, "bruit": 90, "desc": "Dévastateur, mais attire tous les zombies du coin."},
	"fleche": {"nom": "Flèche", "type": "munition", "pile": 50, "modele": "armes/arrow-bow", "desc": "Munition pour l'arc."},
	"cartouche": {"nom": "Cartouche", "type": "munition", "pile": 30, "modele": "armes/potion-small-red", "desc": "Munition pour le fusil à pompe."},
	# --- Équipement ---
	"manteau": {"nom": "Manteau de cuir", "type": "equip", "emplacement": "corps", "pile": 1, "modele": "ressources/textiles-stack-large", "chaleur": 14, "armure": 0.08, "desc": "Protège du froid de la nuit."},
	"armure": {"nom": "Plastron de ferraille", "type": "equip", "emplacement": "armure", "pile": 1, "modele": "armes/shield-a", "chaleur": 2, "armure": 0.25, "desc": "Réduit les dégâts reçus de 25 %."},
	# --- Spécial ---
	"collier": {"nom": "Collier d'apprivoisement", "type": "special", "pile": 5, "modele": "decor/collier", "taille": 0.3, "desc": "Prends-le en main, approche un animal et maintiens « {frapper} ». Plus il est blessé, plus c'est facile."},
	"filet": {"nom": "Filet à blobs", "type": "outil", "pile": 1, "modele": "decor/filet", "taille": 1.15, "cadence": 1.0, "portee": 3.3, "desc": "Approche un blob et fais « {frapper} ». S'il est sonné ou endormi, c'est plus facile. Le filet n'est perdu que si la capture réussit."},
}

const CATEGORIES_CRAFT := ["Outils", "Armes", "Survie", "Matériaux", "Équipement"]
# station : "" (à la main), "feu", "etabli", "four"
const RECETTES := {
	"hache_pierre": {"cat": "Outils", "cout": {"branche": 3, "pierre": 3, "fibre": 2}},
	"pioche_pierre": {"cat": "Outils", "cout": {"branche": 3, "pierre": 4, "fibre": 2}},
	"torche": {"cat": "Outils", "cout": {"branche": 2, "fibre": 3}},
	"collier": {"cat": "Outils", "cout": {"corde": 2, "cuir": 1, "baies": 3}},
	"filet": {"cat": "Outils", "cout": {"corde": 3, "branche": 2}},
	"hache_fer": {"cat": "Outils", "station": "etabli", "cout": {"lingot_fer": 3, "planche": 2, "corde": 1}},
	"pioche_fer": {"cat": "Outils", "station": "etabli", "cout": {"lingot_fer": 4, "planche": 2, "corde": 1}},
	"lance": {"cat": "Armes", "cout": {"branche": 5, "pierre": 2, "corde": 1}},
	"epieu": {"cat": "Armes", "station": "etabli", "cout": {"ramure": 2, "planche": 2, "corde": 2}},
	"massue": {"cat": "Armes", "station": "etabli", "cout": {"bois": 3, "ferraille": 3}},
	"machette": {"cat": "Armes", "station": "etabli", "cout": {"lingot_fer": 4, "cuir": 1}},
	"arc": {"cat": "Armes", "station": "etabli", "cout": {"branche": 6, "corde": 2}},
	"fleche": {"cat": "Armes", "nb": 5, "cout": {"branche": 2, "pierre": 1, "fibre": 1}},
	"fusil": {"cat": "Armes", "station": "etabli", "cout": {"lingot_fer": 8, "ferraille": 12, "planche": 3}},
	"cartouche": {"cat": "Armes", "nb": 4, "station": "etabli", "cout": {"ferraille": 2, "minerai_fer": 1}},
	"bandage": {"cat": "Survie", "cout": {"tissu": 1, "fleur": 1}},
	"antidote": {"cat": "Survie", "station": "feu", "cout": {"fleur": 2, "champignon": 1, "eau_propre": 1}, "rend": {"gourde_vide": 1}},
	"viande_cuite": {"cat": "Survie", "station": "feu", "cout": {"viande_crue": 1}},
	"soupe": {"cat": "Survie", "station": "feu", "cout": {"champignon": 2, "baies": 2, "eau_propre": 1}, "rend": {"gourde_vide": 1}},
	"gourde_vide": {"cat": "Survie", "cout": {"cuir": 1, "corde": 1}},
	"eau_propre": {"cat": "Survie", "station": "feu", "cout": {"eau_sale": 1}},
	"corde": {"cat": "Matériaux", "cout": {"fibre": 3}},
	"tissu": {"cat": "Matériaux", "cout": {"fibre": 6}},
	"planche": {"cat": "Matériaux", "nb": 2, "station": "etabli", "cout": {"bois": 1}},
	"lingot_fer": {"cat": "Matériaux", "station": "four", "cout": {"minerai_fer": 2, "bois": 1}},
	"manteau": {"cat": "Équipement", "cout": {"cuir": 5, "corde": 2}},
	"armure": {"cat": "Équipement", "station": "etabli", "cout": {"ferraille": 10, "cuir": 3, "corde": 2}},
}

const CATEGORIES_CONSTRUCTION := ["Structure", "Production", "Rangement", "Élevage", "Défense", "Confort", "Ville"]
# accroche : libre (posé au sol), fondation, mur (sur un bord), sol (en haut des murs), toit, escalier
const CONSTRUCTIONS := {
	"fondation": {"nom": "Fondation", "cat": "Structure", "accroche": "fondation", "pv": 400, "cout": {"bois": 6}, "desc": "Le sol de ta base. S'accroche aux autres fondations."},
	"mur": {"nom": "Mur", "cat": "Structure", "accroche": "mur", "pv": 250, "cout": {"bois": 4}, "desc": "Se pose au bord d'une fondation ou d'un étage."},
	"mur_fenetre": {"nom": "Mur avec fenêtre", "cat": "Structure", "accroche": "mur", "pv": 200, "cout": {"bois": 4}, "desc": "Pour surveiller dehors."},
	"mur_porte": {"nom": "Mur avec porte", "cat": "Structure", "accroche": "mur", "pv": 220, "cout": {"bois": 5}, "desc": "La porte s'ouvre avec E."},
	"etage": {"nom": "Plancher d'étage", "cat": "Structure", "accroche": "sol", "pv": 200, "cout": {"bois": 4}, "desc": "Se pose en haut des murs."},
	"toit": {"nom": "Toit en pente", "cat": "Structure", "accroche": "toit", "pv": 200, "cout": {"bois": 4, "fibre": 4}, "desc": "Se pose en haut des murs."},
	"escalier": {"nom": "Escalier", "cat": "Structure", "accroche": "escalier", "pv": 200, "cout": {"bois": 5}, "desc": "Pour monter à l'étage."},
	"feu": {"nom": "Feu de camp", "cat": "Production", "accroche": "libre", "pv": 80, "station": "feu", "cout": {"branche": 5, "pierre": 4}, "desc": "Cuit, fait bouillir, réchauffe et éclaire."},
	"etabli": {"nom": "Établi", "cat": "Production", "accroche": "libre", "pv": 150, "station": "etabli", "cout": {"bois": 8, "pierre": 4, "fibre": 4}, "desc": "Débloque les armes, planches et outils en fer."},
	"four": {"nom": "Four en pierre", "cat": "Production", "accroche": "libre", "pv": 250, "station": "four", "cout": {"pierre": 20, "bois": 4}, "desc": "Fond le minerai de fer."},
	"coffre": {"nom": "Coffre", "cat": "Rangement", "accroche": "libre", "pv": 150, "conteneur": true, "cout": {"bois": 6, "fibre": 2}, "desc": "Son contenu sert directement au craft près de la base."},
	"mangeoire": {"nom": "Mangeoire", "cat": "Élevage", "accroche": "libre", "pv": 120, "conteneur": true, "cases": 8, "cout": {"bois": 6, "fibre": 4}, "desc": "Le centre d'un enclos. Remplis-la de nourriture : les animaux produisent et font des petits."},
	"cloture": {"nom": "Clôture", "cat": "Élevage", "accroche": "libre", "pv": 120, "cout": {"bois": 2}, "desc": "Une barrière basse pour entourer l'enclos."},
	"palissade": {"nom": "Palissade", "cat": "Défense", "accroche": "libre", "pv": 350, "cout": {"bois": 5}, "desc": "Bloque les zombies."},
	"pieux": {"nom": "Pieux", "cat": "Défense", "accroche": "libre", "pv": 150, "piege": 14, "cout": {"bois": 3, "branche": 4}, "desc": "Blesse les zombies qui s'y frottent."},
	"torchere": {"nom": "Torchère", "cat": "Défense", "accroche": "libre", "pv": 60, "cout": {"bois": 1, "branche": 2, "fibre": 3}, "desc": "Éclaire la base la nuit."},
	"lit": {"nom": "Lit", "cat": "Confort", "accroche": "libre", "pv": 80, "cout": {"bois": 5, "fibre": 10}, "desc": "Dors la nuit pour passer au matin ({interagir})."},
}

# Ce qui se bâtit dans une ville à soi (voir Chantiers). plan : son nom dans Batiment.PLANS ou PlanVille.TAILLES
const BATISSES := {
	"fonder": {"nom": "Fonder une ville", "cat": "Ville", "cout": {"bois": 60, "pierre": 40, "planche": 20}, "desc": "Une mairie, une place et de la terre pour bâtir, là où tu veux. Tu en deviens le maître. Il faut un grand terrain, loin des autres lieux."},
	"petite_maison": {"nom": "Petite maison", "cat": "Ville", "cout": {"bois": 30, "pierre": 10}, "desc": "Un toit pour les premiers habitants. Sans lit, personne ne vient s'installer."},
	"maison": {"nom": "Maison", "cat": "Ville", "cout": {"bois": 45, "pierre": 25}, "desc": "Deux étages, plus de lits."},
	"immeuble": {"nom": "Immeuble", "cat": "Ville", "cout": {"bois": 80, "pierre": 60, "planche": 20}, "desc": "Trois étages de chambres."},
	"champ": {"nom": "Champ", "cat": "Ville", "cout": {"bois": 8, "fibre": 10}, "desc": "Occupe huit fermiers. Sans champ, une ville neuve ne fait que glaner."},
	"grange": {"nom": "Grange", "cat": "Ville", "cout": {"bois": 45, "pierre": 8}, "desc": "Dans une ville fondée, chaque grange donne 15 % de récolte en plus."},
	"entrepot": {"nom": "Grenier", "cat": "Ville", "cout": {"bois": 55, "pierre": 20}, "desc": "Cinq grandes caisses de plus pour les réserves de la ville."},
	"etal": {"nom": "Étal de marché", "cat": "Ville", "cout": {"bois": 10, "tissu": 2}, "desc": "Un marchand s'y installe : tu peux acheter et vendre chez toi."},
	"forge": {"nom": "Forge", "cat": "Ville", "cout": {"bois": 35, "pierre": 50, "ferraille": 10}, "desc": "Les forgerons font des outils et des armes avec la ferraille des réserves."},
	"boulangerie": {"nom": "Boulangerie", "cat": "Ville", "cout": {"bois": 45, "pierre": 40}, "desc": "Le pain nourrit deux fois mieux que les légumes."},
	"caserne": {"nom": "Caserne", "cat": "Ville", "cout": {"bois": 60, "pierre": 50}, "desc": "Il en faut une pour avoir des gardes. Ils y dorment."},
	"infirmerie": {"nom": "Infirmerie", "cat": "Ville", "cout": {"bois": 50, "pierre": 30, "tissu": 8}, "desc": "Des soignants, et un endroit où guérir tes animaux blessés."},
	"taverne": {"nom": "Taverne", "cat": "Ville", "cout": {"bois": 70, "pierre": 30, "planche": 15}, "desc": "On y passe ses soirées. Les habitants sont plus heureux."},
	"ecole": {"nom": "École", "cat": "Ville", "cout": {"bois": 50, "pierre": 35}, "desc": "Pour les enfants. Les habitants sont plus heureux."},
	"chapelle": {"nom": "Chapelle", "cat": "Ville", "cout": {"bois": 40, "pierre": 60}, "desc": "Un lieu calme, près des tombes. Les habitants sont plus heureux."},
}

# Ressources naturelles du monde. outil : bois / roche / main
const NATURE := {
	"arbre": {"nom": "Arbre", "outil": "bois", "pv": 60, "rayon": 0.35, "repousse": 3.0, "butin": {"bois": [4, 6], "branche": [1, 3]}, "xp": "recolte"},
	"arbre_mort": {"nom": "Arbre mort", "outil": "bois", "pv": 35, "rayon": 0.3, "repousse": 3.0, "butin": {"bois": [2, 3], "branche": [3, 5]}, "xp": "recolte"},
	"rocher": {"nom": "Rocher", "outil": "roche", "pv": 70, "rayon": 0.9, "repousse": 3.0, "butin": {"pierre": [6, 9]}, "xp": "recolte"},
	"filon_fer": {"nom": "Filon de fer", "outil": "roche", "pv": 90, "rayon": 0.9, "repousse": 4.0, "butin": {"minerai_fer": [4, 6], "pierre": [2, 3]}, "xp": "recolte"},
	"branche": {"nom": "Branches", "outil": "main", "repousse": 1.0, "butin": {"branche": [1, 3]}},
	"caillou": {"nom": "Cailloux", "outil": "main", "repousse": 1.0, "butin": {"pierre": [1, 3]}},
	"herbe": {"nom": "Hautes herbes", "outil": "main", "repousse": 1.0, "butin": {"fibre": [2, 4]}},
	"buisson": {"nom": "Buisson à baies", "outil": "main", "repousse": 1.0, "butin": {"baies": [2, 4], "fibre": [0, 1]}},
	"champignon": {"nom": "Champignon", "outil": "main", "repousse": 1.0, "butin": {"champignon": [1, 2]}},
	"cactus": {"nom": "Cactus", "outil": "bois", "pv": 30, "rayon": 0.35, "repousse": 3.0, "butin": {"fibre": [3, 6], "baies": [0, 2]}, "xp": "recolte"},
	"gravats": {"nom": "Gravats", "outil": "roche", "pv": 60, "rayon": 1.2, "repousse": 4.0, "butin": {"ferraille": [2, 5], "pierre": [2, 5]}, "xp": "recolte"},
	"nenuphar": {"nom": "Nénuphar", "outil": "main", "repousse": 1.0, "butin": {"fibre": [1, 2], "fleur": [0, 1]}},
	"fleur": {"nom": "Fleur médicinale", "outil": "main", "repousse": 1.5, "butin": {"fleur": [1, 2]}},
}

const ZOMBIES := {
	"rodeur": {"nom": "Rôdeur", "modele": "personnages/worker", "hauteur": 1.8, "pv": 60, "degats": 9, "vitesse": 1.5, "course": 2.9, "cadence": 1.4, "infection": 7, "peau": Color(0.42, 0.52, 0.36), "habits": Color(0.30, 0.28, 0.24), "butin": {"tissu": [0, 1], "ferraille": [0, 1]}},
	"coureur": {"nom": "Coureur", "modele": "personnages/hooded_adventurer", "hauteur": 1.75, "pv": 40, "degats": 7, "vitesse": 2.2, "course": 5.3, "cadence": 0.9, "infection": 6, "peau": Color(0.55, 0.55, 0.45), "habits": Color(0.35, 0.18, 0.16), "butin": {"tissu": [0, 2]}},
	"brute": {"nom": "Brute", "modele": "personnages/worker", "hauteur": 2.6, "largeur": 1.35, "pv": 240, "degats": 26, "vitesse": 1.3, "course": 3.2, "cadence": 2.0, "infection": 12, "peau": Color(0.38, 0.42, 0.44), "habits": Color(0.16, 0.14, 0.18), "butin": {"ferraille": [2, 4], "tissu": [1, 2], "cartouche": [0, 3]}},
	# Monstres des grottes : tresor = arme unique dans leur coffre, renforts = ceux qu'ils appellent
	"matriarche": {"nom": "La Matriarche", "boss": true, "modele": "personnages/hooded_adventurer", "hauteur": 3.1, "largeur": 1.25, "pv": 900, "degats": 26, "vitesse": 1.6, "course": 4.3, "cadence": 1.4, "infection": 10, "peau": Color(0.50, 0.42, 0.50), "habits": Color(0.20, 0.07, 0.16), "lueur": Color(0.8, 0.2, 0.9), "tresor": "faux", "renforts": "coureur", "butin": {"cuir": [4, 8], "tissu": [4, 8], "antidote": [1, 3]}},
	"roi_gele": {"nom": "Le Roi Gelé", "boss": true, "modele": "personnages/worker", "hauteur": 3.5, "largeur": 1.4, "pv": 1200, "degats": 32, "vitesse": 1.3, "course": 3.5, "cadence": 1.9, "infection": 8, "peau": Color(0.45, 0.66, 0.85), "habits": Color(0.10, 0.18, 0.32), "lueur": Color(0.3, 0.7, 1.0), "tresor": "hallebarde", "renforts": "rodeur", "butin": {"lingot_fer": [4, 8], "cuir": [4, 8], "antidote": [1, 3]}},
	"ecorcheur": {"nom": "L'Écorcheur", "boss": true, "modele": "personnages/worker", "hauteur": 3.2, "largeur": 1.5, "pv": 1050, "degats": 36, "vitesse": 1.5, "course": 4.0, "cadence": 1.8, "infection": 10, "peau": Color(0.62, 0.24, 0.16), "habits": Color(0.30, 0.16, 0.08), "lueur": Color(1.0, 0.45, 0.1), "tresor": "hache_ecorcheur", "renforts": "coureur", "butin": {"cuir": [6, 12], "cartouche": [6, 12], "antidote": [1, 3]}},
	"noyeur": {"nom": "Le Noyeur", "boss": true, "modele": "personnages/hooded_adventurer", "hauteur": 3.3, "largeur": 1.45, "pv": 950, "degats": 28, "vitesse": 1.4, "course": 3.9, "cadence": 1.5, "infection": 18, "peau": Color(0.28, 0.42, 0.26), "habits": Color(0.10, 0.14, 0.08), "lueur": Color(0.4, 1.0, 0.3), "tresor": "lame_noyee", "renforts": "rodeur", "butin": {"fleur": [4, 8], "champignon": [4, 8], "antidote": [2, 4]}},
	"contremaitre": {"nom": "Le Contremaître", "boss": true, "modele": "personnages/worker", "hauteur": 3.4, "largeur": 1.6, "pv": 1400, "degats": 38, "vitesse": 1.2, "course": 3.3, "cadence": 2.0, "infection": 10, "peau": Color(0.40, 0.42, 0.44), "habits": Color(0.55, 0.32, 0.05), "lueur": Color(1.0, 0.8, 0.2), "tresor": "masse_chantier", "renforts": "rodeur", "butin": {"ferraille": [10, 20], "lingot_fer": [4, 8], "antidote": [1, 3]}},
}

# regime : ce qu'il mange (REGIMES) ; espece : avec qui il se reproduit ; petits : taille d'une portée
# produit : ce qu'il donne chaque jour dans un enclos s'il est nourri
const ANIMAUX := {
	"chien": {"nom": "Chien", "modeles": ["animaux/husky", "animaux/shiba"], "longueurs": [1.35, 1.1], "pv": 80, "degats": 13, "vitesse": 2.0, "course": 6.9, "cadence": 0.95, "caractere": "familier", "vue": 18.0, "difficulte": 0.9, "travail": ["branche", "caillou"], "butin": {}, "regime": "viande", "espece": "chien", "petits": [1, 3], "produit": {"viande_crue": [1, 2]}, "nombre": 6},
	"loup": {"nom": "Loup", "modele": "animaux/wolf", "longueur": 1.7, "pv": 70, "degats": 12, "vitesse": 2.0, "course": 6.4, "cadence": 1.1, "caractere": "agressif", "vue": 13.0, "difficulte": 0.45, "travail": ["branche", "caillou"], "butin": {"viande_crue": [1, 2], "cuir": [1, 2]}, "regime": "viande", "espece": "loup", "petits": [1, 2], "produit": {"viande_crue": [1, 2], "cuir": [0, 1]}, "nombre": 12},
	"cerf": {"nom": "Cerf", "modele": "animaux/stag", "longueur": 2.1, "pv": 80, "degats": 9, "vitesse": 1.6, "course": 7.0, "cadence": 1.4, "caractere": "craintif", "vue": 14.0, "difficulte": 0.6, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [3, 4], "cuir": [2, 3]}, "regime": "plantes", "espece": "cerf", "sexe": "m", "petits": [1, 1], "produit": {"ramure": [1, 1]}, "nombre": 12},
	"biche": {"nom": "Biche", "modele": "animaux/deer", "longueur": 1.8, "pv": 50, "degats": 5, "vitesse": 1.6, "course": 7.2, "cadence": 1.6, "caractere": "craintif", "vue": 15.0, "difficulte": 0.75, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [2, 3], "cuir": [1, 2]}, "regime": "plantes", "espece": "cerf", "sexe": "f", "petits": [1, 1], "produit": {"lait": [1, 3]}, "nombre": 12},
}
const REGIMES := {"viande": ["viande_crue", "viande_cuite"], "plantes": ["baies", "champignon", "fibre", "fleur"]}
const ORDRES_ANIMAL := {"suivre": "Suivre", "rester": "Rester", "travailler": "Récolter", "elevage": "Enclos"}
const NOMS_ANIMAUX := ["Rex", "Nova", "Cendre", "Brume", "Oslo", "Pixel", "Vega", "Rouille", "Tonnerre", "Mousse", "Fjord", "Écho", "Sirius", "Noisette", "Orage", "Luna", "Bandit", "Givre", "Ronce", "Kaya", "Tempête", "Biscuit", "Ombre", "Azur", "Fauve", "Plume", "Titan", "Miette"]

# Corvées que l'on confie à un blob. sources : ressources naturelles qu'il récolte
const METIERS := {
	"bois": {"nom": "Bûcheron", "desc": "coupe les arbres", "sources": ["arbre", "arbre_mort", "cactus"]},
	"mine": {"nom": "Mineur", "desc": "casse les rochers et le minerai", "sources": ["rocher", "filon_fer", "gravats"]},
	"cueillette": {"nom": "Cueilleur", "desc": "ramasse baies, fibre, fleurs, branches", "sources": ["buisson", "herbe", "champignon", "fleur", "branche", "caillou"]},
	"atelier": {"nom": "Atelier", "desc": "scie, fond et cuit ce qu'il y a dans les coffres"},
	"entretien": {"nom": "Entretien", "desc": "ramasse les sacs oubliés et répare les murs avec du bois"},
}
# Ce qu'un blob d'atelier fabrique, et la quantité en réserve à partir de laquelle il s'arrête
const CORVEES_ATELIER := {"viande_cuite": 20, "eau_propre": 8, "lingot_fer": 40, "planche": 40}

# --- Commerce ---
const MONNAIE := "éclats"        # éclats de vaisseau : ils brillent dans le noir, impossible à imiter
const ARGENT_DEPART := 50
const VALEUR_BLOB := 220.0
const VALEUR_NIVEAU := 60.0
# Valeur de base de chaque objet. Le prix réel dépend de ce qu'il reste sur l'étal.
const VALEURS := {
	"bois": 5, "branche": 2, "pierre": 4, "fibre": 3, "minerai_fer": 9, "lingot_fer": 28, "planche": 4, "corde": 11, "tissu": 20, "cuir": 22, "ferraille": 14,
	"lait": 24, "ramure": 45, "epieu": 130,
	"baies": 3, "champignon": 5, "fleur": 7, "viande_crue": 10, "viande_cuite": 17, "soupe": 38, "gourde_vide": 36, "eau_sale": 37, "eau_propre": 45, "bandage": 32, "antidote": 60,
	"hache_pierre": 28, "pioche_pierre": 32, "hache_fer": 115, "pioche_fer": 140, "torche": 15,
	"legumes": 4, "pain": 11,
	"massue": 70, "lance": 35, "machette": 165, "faux": 420, "hallebarde": 460, "hache_ecorcheur": 480, "lame_noyee": 440, "masse_chantier": 460, "arc": 48, "fusil": 620, "fleche": 3, "cartouche": 13,
	"manteau": 155, "armure": 250, "collier": 65, "filet": 48,
}

const COMPETENCES := {
	"endurance": {"nom": "Endurance", "desc": "Monte en courant. Plus de souffle et un peu plus de vitesse."},
	"force": {"nom": "Force", "desc": "Monte en frappant au corps à corps. Plus de dégâts."},
	"tir": {"nom": "Tir", "desc": "Monte en touchant à distance. Plus de dégâts."},
	"resistance": {"nom": "Résistance", "desc": "Monte en encaissant. Moins de dégâts reçus et plus de vie."},
	"recolte": {"nom": "Récolte", "desc": "Monte en coupant et minant. Plus rapide."},
	"artisanat": {"nom": "Artisanat", "desc": "Monte en fabriquant et construisant. Chances d'économiser des matériaux."},
	"dressage": {"nom": "Dressage", "desc": "Monte en apprivoisant. Capture plus rapide, animaux plus forts."},
	"discretion": {"nom": "Discrétion", "desc": "Monte en marchant accroupi près des ennemis. Moins repérable."},
}
const NIVEAU_MAX := 50

# Petites quêtes de départ, dans l'ordre. evt = type d'évènement, cible = objet visé
const QUETES := [
	{"titre": "Parler à Mado, l'ancienne du village", "evt": "parler", "cible": "mado", "nb": 1},
	{"titre": "Ramasser des branches au sol ({interagir})", "evt": "obtenir", "cible": "branche", "nb": 6},
	{"titre": "Ramasser des pierres au sol ({interagir})", "evt": "obtenir", "cible": "pierre", "nb": 6},
	{"titre": "Ramasser de la fibre dans les hautes herbes ({interagir})", "evt": "obtenir", "cible": "fibre", "nb": 6},
	{"titre": "Fabriquer une hache en pierre ({menu}, Fabrication)", "evt": "fabriquer", "cible": "hache_pierre", "nb": 1},
	{"titre": "Couper des arbres ({frapper})", "evt": "obtenir", "cible": "bois", "nb": 20},
	{"titre": "Construire un feu de camp ({menu}, Construction)", "evt": "construire", "cible": "feu", "nb": 1},
	{"titre": "Poser une fondation pour ta base", "evt": "construire", "cible": "fondation", "nb": 1},
	{"titre": "Construire un coffre", "evt": "construire", "cible": "coffre", "nb": 1},
	{"titre": "Construire un établi", "evt": "construire", "cible": "etabli", "nb": 1},
	{"titre": "Fabriquer un collier d'apprivoisement", "evt": "fabriquer", "cible": "collier", "nb": 1},
	{"titre": "Apprivoiser un animal", "evt": "apprivoiser", "cible": "", "nb": 1},
	{"titre": "Fabriquer une vraie arme : lance, massue, arc...", "evt": "fabriquer_type", "cible": "arme", "nb": 1},
	{"titre": "Éliminer la Brute du camp de zombies (crâne sur la carte)", "evt": "tuer", "cible": "brute", "nb": 1},
	{"titre": "Reparler à Mado", "evt": "parler", "cible": "mado", "nb": 1},
	{"titre": "Capturer un blob avec un filet ({menu}, Fabrication)", "evt": "capturer", "cible": "", "nb": 1},
	{"titre": "Donner un métier à ton blob, près d'un coffre ({interagir})", "evt": "employer", "cible": "", "nb": 1},
	{"titre": "Vendre des marchandises à Basile, au village", "evt": "vendre", "cible": "", "nb": 100},
	{"titre": "Acheter un blob à Zora, au village", "evt": "acheter_blob", "cible": "", "nb": 1},
	{"titre": "Apprivoiser un chien errant, près du village ou des ruines", "evt": "apprivoiser", "cible": "chien", "nb": 1},
	{"titre": "Construire une mangeoire pour ton enclos ({menu}, Construction)", "evt": "construire", "cible": "mangeoire", "nb": 1},
	{"titre": "Faire naître un petit : un mâle et une femelle nourris à l'enclos", "evt": "naissance", "cible": "", "nb": 1},
	{"titre": "Faire un don à une faction : vois Sacha, le messager du village", "evt": "donner", "cible": "", "nb": 100},
	{"titre": "Devenir maître d'une ville : achète-la à sa mairie, prends-la ou fonde la tienne", "evt": "gouverner", "cible": "", "nb": 1},
	{"titre": "Bâtir dans ta ville ({menu}, Construction, Ville)", "evt": "batir_ville", "cible": "", "nb": 1},
	{"titre": "Aider un survivant perdu : ils se cachent dans les hameaux en ruine", "evt": "aider", "cible": "", "nb": 1},
]

# Table de butin des caisses : [objet, min, max, poids]
const BUTIN_CAISSES := {
	"ruine": [["tissu", 1, 3, 5], ["ferraille", 1, 4, 6], ["corde", 1, 2, 3], ["bandage", 1, 1, 3], ["baies", 2, 4, 3], ["gourde_vide", 1, 1, 2], ["cartouche", 1, 3, 1], ["fleche", 3, 6, 2]],
	"camp": [["ferraille", 3, 6, 6], ["lingot_fer", 1, 3, 4], ["cartouche", 2, 6, 4], ["bandage", 1, 2, 3], ["antidote", 1, 1, 3], ["cuir", 1, 3, 3], ["viande_crue", 1, 3, 2]],
	"ville": [["ferraille", 3, 7, 6], ["tissu", 2, 4, 4], ["lingot_fer", 1, 4, 3], ["cartouche", 2, 6, 4], ["bandage", 1, 3, 4], ["antidote", 1, 2, 3], ["corde", 1, 3, 2], ["fusil", 1, 1, 1], ["armure", 1, 1, 1], ["manteau", 1, 1, 1]],
	"chef": [["fusil", 1, 1, 1]],
}


func nom_objet(id: String) -> String:
	return OBJETS[id]["nom"] if OBJETS.has(id) else id


func icone(id: String) -> Texture2D:
	var chemin := "res://assets/icones/%s.png" % id
	return load(chemin) if ResourceLoader.exists(chemin) else null


func xp_pour_niveau(niveau: int) -> float:
	return 20.0 * pow(niveau + 1, 1.45)
