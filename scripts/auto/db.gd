extends Node
## Toutes les données du jeu : objets, recettes, constructions, créatures, quêtes.
## Pour ajouter un objet ou une recette, il suffit d'ajouter une ligne ici.

const TAILLE_INVENTAIRE := 32
const TAILLE_BARRE := 8
const TAILLE_COFFRE := 24
const RAYON_BASE := 30.0

# type : ressource, conso (se consomme), outil, arme, tir, jet (se lance), munition, equip, special
# taille : longueur en mètres quand l'objet est tenu en main (inutile pour les modèles « armurerie/ »)
# Corps à corps. rythme : vitesse du geste ; cibles : combien d'ennemis par coup ; recule : force de la poussée ;
#   saigne, sonne : secondes ; feu : secondes de flammes ; moteur : frappe en continu et consomme le chargeur
# Tir. prise : façon de tenir (arc, epaule, poing, hanche, roquette) ; appui : main gauche, en mètres devant la droite ;
#   chargeur et recharge (s) ; auto : tire tant qu'on appuie ; plombs ; ecart : dispersion en radians ; vitesse 0 = balle instantanée ;
#   porte : mètres ; recul : secousse ; zoom : champ de vision en visant ; bruit : distance où les zombies l'entendent
# explosion : [rayon, dégâts] ; reprise : chances de récupérer le projectile ; meche : secondes avant l'effet, 0 = au choc
# Tenues. emplacement : voir EMPLACEMENTS ; armure : part des dégâts arrêtée ; chaleur : degrés gagnés ; dessin dans tenue.gd
const EMPLACEMENTS := {"tete": "Tête", "armure": "Torse", "corps": "Manteau", "gants": "Mains", "jambes": "Jambes", "pieds": "Pieds"}
# Solidité : coups portés à un ennemi pour une arme, points de dégâts reçus pour une tenue. À zéro, l'objet disparaît ;
# rien ne le répare. Celle qui n'est pas dans la liste prend SOLIDITE_ARME, sauf ce qui se lance.
const SOLIDITE_ARME := 200
const SOLIDITE := {
	"hache_pierre": 90, "pioche_pierre": 90, "hache_fer": 220, "pioche_fer": 220, "torche": 40,
	"massue": 130, "lance": 120, "epieu": 180, "machette": 240, "poing_americain": 350, "couteau": 220, "poele": 260, "tuyau": 220, "batte": 150,
	"batte_barbelee": 180, "pied_de_biche": 320, "matraque_electrique": 180, "sabre": 260, "epee": 300, "rapiere": 280, "katana": 320, "masse": 260,
	"hache_guerre": 280, "espadon": 300, "tronconneuse": 1200,
	"faux": 450, "hallebarde": 450, "hache_ecorcheur": 450, "lame_noyee": 500, "masse_chantier": 450,
	"fronde": 120, "arc": 150, "arc_long": 200, "arbalete_poing": 180, "arbalete": 200, "pistolet": 350, "pistolet_silencieux": 300, "revolver": 250,
	"canon_scie": 150, "fusil_double": 200, "fusil": 250, "mitraillette": 900, "fusil_assaut": 900, "carabine": 220, "fusil_precision": 200,
	"mitrailleuse": 1500, "lance_flammes": 1200, "lance_grenades": 60, "lance_roquettes": 40,
	"manteau": 700, "bonnet": 300, "veste_matelassee": 400, "mitaines": 300, "pantalon_matelasse": 350, "bottes_fourrees": 350,
	"casque_cuir": 650, "veste_cuir": 800, "gants_cuir": 600, "jambieres_cuir": 700, "bottes_cuir": 700,
	"casque_fer": 1300, "armure": 1600, "gantelets_fer": 1200, "jambieres_fer": 1400, "bottes_fer": 1400,
}
const OBJETS := {
	# --- Ressources ---
	"eclats": {"nom": "Éclats", "type": "ressource", "pile": 500, "modele": "ressources/iron-nuggets", "teinte": Color(0.45, 0.85, 0.95, 1.0), "desc": "La monnaie. Prends-les : ils rejoignent ta bourse."},
	"bois": {"nom": "Bois", "type": "ressource", "pile": 50, "modele": "ressources/wood-log-a", "desc": "Une bûche. La base de toute construction."},
	"branche": {"nom": "Branche", "type": "ressource", "pile": 50, "modele": "armes/wand-stick", "desc": "Se ramasse au sol ou en coupant des arbres."},
	"pierre": {"nom": "Pierre", "type": "ressource", "pile": 50, "modele": "ressources/stone-chunks-small", "desc": "Se ramasse au sol ou se mine."},
	"fibre": {"nom": "Fibre", "type": "ressource", "pile": 50, "modele": "foret/grass-2-c-singlesided", "desc": "Fibre végétale, pour les cordes et les tissus."},
	"minerai_fer": {"nom": "Minerai de fer", "type": "ressource", "pile": 50, "modele": "ressources/iron-nuggets", "teinte": Color(0.55, 0.25, 0.12, 1.0), "desc": "À fondre dans un four."},
	"lingot_fer": {"nom": "Lingot de fer", "type": "ressource", "pile": 50, "modele": "ressources/iron-bar", "desc": "Métal solide pour les bons outils."},
	"minerai_cuivre": {"nom": "Minerai de cuivre", "type": "ressource", "pile": 50, "modele": "ressources/iron-nuggets", "teinte": Color(0.25, 0.62, 0.48, 1.0), "desc": "On en trouve un peu dans les filons de fer. À fondre dans un four ou à la forge d'une ville."},
	"lingot_cuivre": {"nom": "Barre de cuivre", "type": "ressource", "pile": 50, "modele": "ressources/iron-bar", "teinte": Color(0.86, 0.45, 0.24, 1.0), "desc": "Un métal recherché : il se vend bien."},
	"planche": {"nom": "Planche", "type": "ressource", "pile": 50, "modele": "ressources/wood-plank-a", "desc": "Bois scié à l'établi."},
	"corde": {"nom": "Corde", "type": "ressource", "pile": 30, "modele": "ressources/textiles-c", "desc": "Trois fibres tressées."},
	"carte_alpha": {"nom": "Carte d'accès Alpha (verte)", "type": "cle", "pile": 1, "modele": "acces/carte_alpha", "desc": "Une carte magnétique. Elle ouvre la porte d'une grotte, quelque part."},
	"carte_beta": {"nom": "Carte d'accès Bêta (bleue)", "type": "cle", "pile": 1, "modele": "acces/carte_beta", "desc": "Une carte magnétique. Elle ouvre la porte d'une grotte, quelque part."},
	"carte_gamma": {"nom": "Carte d'accès Gamma (jaune)", "type": "cle", "pile": 1, "modele": "acces/carte_gamma", "desc": "Une carte magnétique. Elle ouvre la porte d'une grotte, quelque part."},
	"carte_delta": {"nom": "Carte d'accès Delta (violette)", "type": "cle", "pile": 1, "modele": "acces/carte_delta", "desc": "Une carte magnétique. Elle ouvre la porte d'une grotte, quelque part."},
	"carte_epsilon": {"nom": "Carte d'accès Epsilon (rouge)", "type": "cle", "pile": 1, "modele": "acces/carte_epsilon", "desc": "Une carte magnétique. Elle ouvre la porte d'une grotte, quelque part."},
	"carte_ville": {"nom": "Carte d'accès noire", "type": "cle", "pile": 1, "modele": "acces/carte_ville", "desc": "Noire, sans marque. Aucune porte connue ne la reconnaît."},
	"tissu": {"nom": "Tissu", "type": "ressource", "pile": 30, "modele": "ressources/textiles-b", "desc": "Trouvé dans les ruines ou tissé."},
	"cuir": {"nom": "Cuir", "type": "ressource", "pile": 30, "modele": "ressources/textiles-a", "desc": "Récupéré sur les animaux."},
	"ferraille": {"nom": "Ferraille", "type": "ressource", "pile": 50, "modele": "ressources/parts-pile-small", "desc": "Restes du monde d'avant."},
	"ramure": {"nom": "Ramure", "type": "ressource", "pile": 20, "modele": "decor/ramure", "desc": "Bois tombés d'un cerf bien nourri. Pour l'épieu, ou à vendre."},
	"pieces_moteur": {"nom": "Pièces de moteur", "type": "ressource", "pile": 20, "modele": "ressources/parts-pile-medium", "desc": "Pistons, bougies, engrenages. Se trouvent dans les épaves de voiture ou se forgent à l'établi. Pour construire un véhicule au garage."},
	"poudre": {"nom": "Poudre", "type": "ressource", "pile": 50, "modele": "armurerie/poudre", "desc": "Charbon et salpêtre broyés. Pour les munitions et les explosifs."},
	"mecanisme": {"nom": "Pièces d'arme", "type": "ressource", "pile": 20, "modele": "armurerie/mecanisme", "desc": "Ressort, culasse, percuteur. Se trouve dans les camps et les villes, ou se forge."},
	# --- Nourriture et soins ---
	"baies": {"nom": "Baies", "type": "conso", "pile": 20, "modele": "ressources/food-berry-blue", "faim": 8, "soif": 5, "desc": "Un peu de faim, un peu de soif."},
	"champignon": {"nom": "Champignon", "type": "conso", "pile": 20, "modele": "nature/mushroom-tan", "faim": 6, "infection": 3, "desc": "Comestible... à peu près. Sert aux antidotes."},
	"fleur": {"nom": "Fleur médicinale", "type": "ressource", "pile": 20, "modele": "nature/flower-purple-a", "desc": "Sert aux bandages et aux antidotes."},
	"viande_crue": {"nom": "Viande crue", "type": "conso", "pile": 20, "modele": "ressources/viande", "teinte": Color(0.8, 0.25, 0.25), "faim": 12, "infection": 15, "desc": "Risque d'infection ! Mieux vaut la cuire."},
	"legumes": {"nom": "Légumes", "type": "conso", "pile": 50, "modele": "nature/crop-carrot", "faim": 14, "soif": 3, "desc": "Cultivés derrière les remparts. La base de tout repas en ville."},
	"pain": {"nom": "Pain", "type": "conso", "pile": 20, "modele": "ressources/pain", "faim": 30, "desc": "Une vraie miche, croûte et tout."},
	"ble": {"nom": "Blé", "type": "ressource", "pile": 50, "modele": "nature/crops-wheat-stage-b", "teinte": Color(0.82, 0.58, 0.20), "desc": "Trois gerbes font une miche de pain, sur un feu de camp."},
	"mais": {"nom": "Maïs", "type": "conso", "pile": 50, "modele": "nature/crops-corn-stage-d", "faim": 18, "soif": 4, "desc": "Long à pousser, mais il remplit le ventre."},
	"citrouille": {"nom": "Citrouille", "type": "conso", "pile": 20, "modele": "nature/crop-pumpkin", "teinte": Color(0.85, 0.36, 0.06), "faim": 30, "soif": 10, "desc": "Lourde, juteuse, nourrissante."},
	"viande_cuite": {"nom": "Viande cuite", "type": "conso", "pile": 20, "modele": "ressources/viande", "teinte": Color(0.5, 0.28, 0.14), "faim": 45, "pv": 5, "desc": "Un vrai repas."},
	"soupe": {"nom": "Soupe forestière", "type": "conso", "pile": 10, "modele": "armes/mug-full", "faim": 35, "soif": 25, "chaleur": 25, "desc": "Nourrit, hydrate et réchauffe."},
	"flageolets": {"nom": "Boîte de flageolets", "type": "conso", "pile": 10, "modele": "ressources/flageolets", "faim": 32, "soif": 4, "gaz": 0.15, "desc": "Ça cale bien. Mais gare aux gaz en te baissant : les zombies ont l'ouïe fine."},
	"biere": {"nom": "Bière", "type": "conso", "pile": 10, "modele": "armes/mug-full", "teinte": Color(0.86, 0.62, 0.20), "soif": 14, "faim": 4, "alcool": 0.21, "desc": "Tiède, trouble, faite dans une baignoire. Au cinquième verre, tout ressort."},
	"gnole": {"nom": "Gnôle", "type": "conso", "pile": 10, "modele": "armes/potion-medium-orange", "teinte": Color(0.90, 0.78, 0.50), "soif": 4, "chaleur": 30, "alcool": 0.40, "desc": "Réchauffe d'un coup. Trois verres et tu vois double, si tu les gardes."},
	"lait": {"nom": "Lait", "type": "conso", "pile": 10, "modele": "armes/potion-medium-blue", "teinte": Color(0.96, 0.93, 0.84), "faim": 22, "soif": 30, "pv": 3, "desc": "Donné par les biches nourries dans un enclos."},
	"gourde_vide": {"nom": "Gourde vide", "type": "special", "pile": 5, "modele": "armes/potion-medium-orange", "desc": "Remplis-la au bord de l'eau ({interagir}) : une fois pleine, elle sert quatre fois."},
	"eau_sale": {"nom": "Gourde d'eau sale", "type": "conso", "pile": 1, "gorgees": 4, "modele": "armes/potion-medium-green", "soif": 45, "infection": 5, "rend": "gourde_vide", "desc": "À faire bouillir : approche-toi d'un feu de camp et appuie sur {interagir}."},
	"eau_propre": {"nom": "Gourde d'eau potable", "type": "conso", "pile": 1, "gorgees": 4, "modele": "armes/potion-medium-blue", "soif": 60, "rend": "gourde_vide", "desc": "Fraîche et sans danger."},
	"bandage": {"nom": "Bandage", "type": "conso", "pile": 10, "modele": "ressources/textiles-stack-small", "pv": 35, "desc": "Rend 35 points de vie. En main devant ton animal blessé, « {interagir} » le soigne."},
	"antidote": {"nom": "Antidote", "type": "conso", "pile": 10, "modele": "armes/potion-small-green", "infection": -60, "desc": "Fait reculer l'infection."},
	# --- Graines : une par potager ---
	"graines_legumes": {"nom": "Graines de carotte", "type": "ressource", "pile": 50, "modele": "decor/graines", "teinte": Color(0.85, 0.42, 0.12), "desc": "À semer dans un potager. Se trouvent dans les hautes herbes et au marché."},
	"graines_ble": {"nom": "Graines de blé", "type": "ressource", "pile": 50, "modele": "decor/graines", "teinte": Color(0.85, 0.70, 0.30), "desc": "À semer dans un potager. Se trouvent dans les hautes herbes et au marché."},
	"graines_mais": {"nom": "Graines de maïs", "type": "ressource", "pile": 50, "modele": "decor/graines", "teinte": Color(0.35, 0.60, 0.22), "desc": "À semer dans un potager. Se trouvent dans les hautes herbes et au marché."},
	"graines_citrouille": {"nom": "Graines de citrouille", "type": "ressource", "pile": 50, "modele": "decor/graines", "teinte": Color(0.70, 0.22, 0.10), "desc": "À semer dans un potager. Se trouvent dans les hautes herbes et au marché."},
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
	"poing_americain": {"nom": "Poing américain", "type": "arme", "pile": 1, "modele": "armurerie/poing_americain", "degats": 17, "bois": 1, "roche": 1, "cadence": 0.42, "portee": 2.1, "rythme": 1.35, "recule": 1.5, "desc": "Des coups de poing qui comptent. Le plus rapide de tous."},
	"couteau": {"nom": "Couteau de chasse", "type": "arme", "pile": 1, "modele": "armurerie/couteau", "degats": 19, "bois": 3, "roche": 1, "cadence": 0.42, "portee": 2.2, "rythme": 1.4, "saigne": 5.0, "surprise": 3.0, "desc": "Court et rapide. La victime saigne. Triple dégâts dans le dos d'un ennemi qui ne t'a pas vu."},
	"poele": {"nom": "Poêle en fonte", "type": "arme", "pile": 1, "modele": "armurerie/poele", "degats": 21, "bois": 1, "roche": 2, "cadence": 0.7, "portee": 2.4, "sonne": 1.2, "recule": 1.4, "desc": "Bong. Sonne l'ennemi une bonne seconde."},
	"tuyau": {"nom": "Tuyau de plomb", "type": "arme", "pile": 1, "modele": "armurerie/tuyau", "degats": 22, "bois": 3, "roche": 5, "cadence": 0.68, "portee": 2.6, "recule": 1.3, "desc": "Ramassé dans les ruines. Simple et solide."},
	"batte": {"nom": "Batte de baseball", "type": "arme", "pile": 1, "modele": "armurerie/batte", "degats": 25, "bois": 3, "roche": 2, "cadence": 0.75, "portee": 2.7, "cibles": 3, "recule": 2.4, "desc": "Un grand coup de côté qui repousse tout le monde."},
	"batte_barbelee": {"nom": "Batte barbelée", "type": "arme", "pile": 1, "modele": "armurerie/batte_barbelee", "degats": 36, "bois": 3, "roche": 2, "cadence": 0.78, "portee": 2.7, "cibles": 3, "recule": 2.2, "saigne": 6.0, "desc": "Du barbelé autour, des regrets en face. Repousse et fait saigner."},
	"pied_de_biche": {"nom": "Pied-de-biche", "type": "arme", "pile": 1, "modele": "armurerie/pied_de_biche", "degats": 30, "bois": 8, "roche": 10, "cadence": 0.65, "portee": 2.6, "recule": 1.2, "desc": "Fend les crânes et défonce les gravats."},
	"pelle": {"nom": "Pelle de tranchée", "type": "arme", "pile": 1, "modele": "armurerie/pelle", "degats": 27, "bois": 4, "roche": 12, "cadence": 0.78, "portee": 3.0, "sonne": 0.6, "recule": 1.6, "desc": "Longue, tranchante sur les bords, et utile pour creuser."},
	"fourche": {"nom": "Fourche", "type": "arme", "pile": 1, "modele": "armurerie/fourche", "degats": 29, "bois": 2, "roche": 1, "cadence": 0.75, "portee": 3.6, "saigne": 4.0, "desc": "Quatre dents pour garder les zombies à distance."},
	"matraque_electrique": {"nom": "Matraque électrique", "type": "arme", "pile": 1, "modele": "armurerie/matraque_electrique", "degats": 16, "bois": 1, "roche": 1, "cadence": 0.8, "portee": 2.5, "sonne": 3.0, "desc": "Peu de dégâts, mais l'ennemi reste paralysé trois secondes. Marche aussi sur les bêtes à apprivoiser."},
	"sabre": {"nom": "Sabre", "type": "arme", "pile": 1, "modele": "armes/sword-c", "taille": 1.05, "degats": 37, "bois": 6, "roche": 2, "cadence": 0.56, "portee": 2.8, "cibles": 2, "saigne": 3.0, "desc": "Lame courbe, coups vifs."},
	"epee": {"nom": "Épée", "type": "arme", "pile": 1, "modele": "armes/sword-b", "taille": 1.05, "degats": 42, "bois": 6, "roche": 2, "cadence": 0.62, "portee": 2.8, "cibles": 2, "desc": "Forgée dans des lames de ressort. Équilibrée."},
	"rapiere": {"nom": "Rapière", "type": "arme", "pile": 1, "modele": "armes/sword-d", "taille": 1.1, "degats": 33, "bois": 1, "roche": 1, "cadence": 0.45, "portee": 3.2, "rythme": 1.3, "saigne": 3.0, "desc": "Longue et légère : elle pique avant qu'on te touche."},
	"katana": {"nom": "Katana", "type": "arme", "pile": 1, "modele": "armurerie/katana", "degats": 48, "bois": 6, "roche": 1, "cadence": 0.52, "portee": 2.9, "rythme": 1.2, "cibles": 3, "saigne": 5.0, "desc": "Une vraie lame. Rapide, longue, sans pitié."},
	"masse": {"nom": "Masse de chantier", "type": "arme", "pile": 1, "modele": "armurerie/masse", "degats": 52, "bois": 4, "roche": 40, "cadence": 1.1, "portee": 2.8, "rythme": 0.85, "sonne": 1.0, "recule": 2.0, "desc": "Lente. Sonne ce qu'elle ne tue pas, et brise la roche."},
	"hache_guerre": {"nom": "Hache de guerre", "type": "arme", "pile": 1, "modele": "armes/axe-b", "taille": 1.15, "degats": 58, "bois": 34, "roche": 4, "cadence": 0.98, "portee": 2.9, "rythme": 0.9, "cibles": 3, "saigne": 5.0, "desc": "Double tranchant, à deux mains. Coupe aussi les arbres."},
	"espadon": {"nom": "Espadon", "type": "arme", "pile": 1, "modele": "armes/sword-b", "teinte": Color(0.34, 0.36, 0.40), "taille": 1.65, "degats": 64, "bois": 8, "roche": 3, "cadence": 1.05, "portee": 3.4, "rythme": 0.85, "cibles": 4, "recule": 1.6, "desc": "Une épée plus haute que toi. Balaie quatre ennemis d'un coup."},
	"tronconneuse": {"nom": "Tronçonneuse", "type": "arme", "pile": 1, "modele": "armurerie/tronconneuse", "prise": "hanche", "appui": 0.07, "appui_haut": 0.165, "appui_mode": "barre", "degats": 15, "bois": 14, "roche": 0, "cadence": 0.12, "portee": 2.5, "moteur": true, "cibles": 3, "saigne": 3.0, "munition": "essence", "chargeur": 300, "recharge": 2.4, "bruit": 55, "recul": 0.006, "desc": "Maintiens « {frapper} ». Dévore les zombies et les arbres, l'essence aussi. On t'entend de loin. {tourner} : faire le plein."},
	# --- Armes de tir ---
	"fronde": {"nom": "Lance-pierre", "type": "tir", "prise": "arc", "pile": 1, "modele": "armurerie/fronde", "degats": 14, "cadence": 0.7, "munition": "pierre", "vitesse": 34.0, "ecart": 0.012, "bruit": 5, "sonne": 0.5, "desc": "Se charge avec de simples pierres. Presque muet."},
	"arc": {"nom": "Arc", "type": "tir", "prise": "arc", "pile": 1, "modele": "armes/bow-with-string", "taille": 1.1, "degats": 32, "cadence": 0.9, "munition": "fleche", "munitions": ["fleche", "fleche_feu", "fleche_explosive"], "vitesse": 42.0, "ecart": 0.006, "bruit": 8, "desc": "Silencieux. Clic droit pour viser, {tourner} pour changer de flèches."},
	"arc_long": {"nom": "Arc long", "type": "tir", "prise": "arc", "pile": 1, "modele": "armes/bow-c-with-string", "taille": 1.45, "degats": 54, "cadence": 1.15, "munition": "fleche", "munitions": ["fleche", "fleche_feu", "fleche_explosive"], "vitesse": 58.0, "ecart": 0.004, "zoom": 42.0, "bruit": 9, "desc": "Plus lent à bander, mais la flèche file droit et loin. {tourner} pour changer de flèches."},
	"arbalete_poing": {"nom": "Arbalète de poing", "type": "tir", "prise": "poing", "pile": 1, "modele": "armes/crossbow-1handed", "taille": 0.5, "degats": 38, "cadence": 0.4, "munition": "carreau", "chargeur": 1, "recharge": 1.1, "vitesse": 46.0, "ecart": 0.012, "bruit": 7, "desc": "Petite, silencieuse, vite rechargée."},
	"arbalete": {"nom": "Arbalète", "type": "tir", "prise": "epaule", "appui": 0.26, "pile": 1, "modele": "armes/crossbow-2handed", "taille": 0.85, "degats": 78, "cadence": 0.5, "munition": "carreau", "chargeur": 1, "recharge": 1.9, "vitesse": 66.0, "ecart": 0.004, "zoom": 38.0, "bruit": 9, "desc": "Un seul carreau, mais il fait très mal. Silencieuse."},
	"pistolet": {"nom": "Pistolet", "type": "tir", "prise": "poing", "pile": 1, "modele": "armurerie/pistolet", "degats": 26, "cadence": 0.2, "munition": "balle_pistolet", "chargeur": 12, "recharge": 1.4, "vitesse": 0.0, "porte": 70, "ecart": 0.012, "recul": 0.018, "bruit": 65, "desc": "Douze coups, vite rechargé."},
	"pistolet_silencieux": {"nom": "Pistolet à silencieux", "type": "tir", "prise": "poing", "pile": 1, "modele": "armurerie/pistolet_silencieux", "degats": 24, "cadence": 0.24, "munition": "balle_pistolet", "chargeur": 12, "recharge": 1.5, "vitesse": 0.0, "porte": 60, "ecart": 0.010, "recul": 0.013, "bruit": 14, "silence": true, "desc": "On l'entend à peine : vide un camp sans le réveiller."},
	"revolver": {"nom": "Revolver", "type": "tir", "prise": "poing", "pile": 1, "modele": "armurerie/revolver", "degats": 58, "cadence": 0.48, "munition": "balle_pistolet", "chargeur": 6, "recharge": 2.4, "vitesse": 0.0, "porte": 80, "ecart": 0.009, "recul": 0.045, "bruit": 85, "desc": "Six balles, chacune fait un trou."},
	"canon_scie": {"nom": "Canon scié", "type": "tir", "prise": "poing", "pile": 1, "modele": "armurerie/canon_scie", "degats": 130, "plombs": 10, "cadence": 0.35, "munition": "cartouche", "chargeur": 2, "recharge": 1.9, "vitesse": 0.0, "porte": 22, "ecart": 0.095, "recul": 0.075, "bruit": 95, "recule": 2.4, "desc": "Deux coups. À bout portant, il ne reste rien."},
	"fusil_double": {"nom": "Fusil de chasse", "type": "tir", "prise": "epaule", "appui": 0.24, "pile": 1, "modele": "armurerie/fusil_double", "degats": 115, "plombs": 8, "cadence": 0.4, "munition": "cartouche", "chargeur": 2, "recharge": 2.1, "vitesse": 0.0, "porte": 45, "ecart": 0.036, "recul": 0.06, "bruit": 95, "recule": 1.8, "desc": "Deux canons, deux cartouches. Précis pour un fusil à plombs."},
	"fusil": {"nom": "Fusil à pompe", "type": "tir", "prise": "epaule", "appui": 0.34, "pompe": true, "pile": 1, "modele": "armurerie/fusil_pompe", "degats": 90, "plombs": 8, "cadence": 0.95, "munition": "cartouche", "chargeur": 5, "recharge": 2.6, "vitesse": 0.0, "porte": 40, "ecart": 0.045, "recul": 0.05, "bruit": 90, "recule": 1.8, "desc": "Dévastateur, mais attire tous les zombies du coin."},
	"mitraillette": {"nom": "Mitraillette", "type": "tir", "prise": "epaule", "appui": 0.22, "pile": 1, "modele": "armurerie/mitraillette", "degats": 17, "cadence": 0.085, "auto": true, "munition": "balle_pistolet", "chargeur": 30, "recharge": 1.8, "vitesse": 0.0, "porte": 55, "ecart": 0.024, "recul": 0.011, "bruit": 75, "desc": "Maintiens « {frapper} » pour vider le chargeur."},
	"fusil_assaut": {"nom": "Fusil d'assaut", "type": "tir", "prise": "epaule", "appui": 0.28, "pile": 1, "modele": "armurerie/fusil_assaut", "degats": 30, "cadence": 0.105, "auto": true, "munition": "balle_fusil", "chargeur": 30, "recharge": 2.1, "vitesse": 0.0, "porte": 110, "ecart": 0.014, "zoom": 40.0, "recul": 0.016, "bruit": 100, "desc": "Précis et automatique. Mange beaucoup de munitions."},
	"carabine": {"nom": "Carabine à verrou", "type": "tir", "prise": "epaule", "appui": 0.27, "verrou": true, "pile": 1, "modele": "armurerie/carabine", "degats": 88, "cadence": 1.05, "munition": "balle_fusil", "chargeur": 5, "recharge": 2.3, "vitesse": 0.0, "porte": 180, "ecart": 0.003, "zoom": 32.0, "recul": 0.045, "bruit": 95, "desc": "Une balle, un mort, si tu vises la tête."},
	"fusil_precision": {"nom": "Fusil de précision", "type": "tir", "prise": "epaule", "appui": 0.30, "verrou": true, "lunette": true, "pile": 1, "modele": "armurerie/fusil_precision", "degats": 165, "cadence": 1.5, "munition": "balle_fusil", "chargeur": 5, "recharge": 2.8, "vitesse": 0.0, "porte": 400, "ecart": 0.0006, "zoom": 11.0, "recul": 0.07, "bruit": 120, "desc": "Clic droit pour regarder dans la lunette. Traverse un crâne à 400 mètres."},
	"mitrailleuse": {"nom": "Mitrailleuse lourde", "type": "tir", "prise": "hanche", "appui": 0.25, "appui_haut": 0.138, "appui_mode": "manche", "pile": 1, "modele": "armurerie/mitrailleuse", "degats": 33, "cadence": 0.08, "auto": true, "munition": "balle_fusil", "chargeur": 100, "recharge": 4.2, "vitesse": 0.0, "porte": 120, "ecart": 0.030, "recul": 0.014, "lourd": 0.72, "bruit": 120, "desc": "Cent balles en huit secondes. Lourde : on avance lentement avec."},
	"lance_flammes": {"nom": "Lance-flammes", "type": "tir", "prise": "hanche", "appui": 0.24, "appui_mode": "poignee", "pile": 1, "modele": "armurerie/lance_flammes", "degats": 5, "cadence": 0.1, "auto": true, "munition": "essence", "chargeur": 100, "recharge": 3.0, "vitesse": 0.0, "jet_feu": true, "porte": 10, "ecart": 0.0, "feu": 6.0, "recul": 0.003, "lourd": 0.8, "bruit": 40, "desc": "Un jerrican donne dix secondes d'enfer. Ce qui brûle continue de brûler."},
	"lance_grenades": {"nom": "Lance-grenades", "type": "tir", "prise": "epaule", "appui": 0.18, "pile": 1, "modele": "armurerie/lance_grenades", "degats": 0, "cadence": 0.6, "munition": "obus", "chargeur": 1, "recharge": 2.2, "vitesse": 32.0, "chute": 12.0, "ecart": 0.008, "recul": 0.05, "bruit": 60, "desc": "Envoie une grenade à soixante mètres. Vise un peu au-dessus."},
	"lance_roquettes": {"nom": "Lance-roquettes", "type": "tir", "prise": "roquette", "appui": 0.2, "appui_mode": "poignee", "pile": 1, "modele": "armurerie/lance_roquettes", "degats": 0, "cadence": 0.8, "munition": "roquette", "chargeur": 1, "recharge": 3.4, "vitesse": 48.0, "chute": 0.8, "ecart": 0.004, "zoom": 38.0, "recul": 0.09, "lourd": 0.75, "bruit": 130, "desc": "Pour les boss, les hordes et les gens qui n'aiment pas la subtilité."},
	# --- À lancer, à poser ---
	"couteau_lancer": {"nom": "Couteau de lancer", "type": "jet", "pile": 20, "modele": "armurerie/couteau_lancer", "degats": 30, "cadence": 0.45, "rythme": 1.3, "vitesse": 27.0, "chute": 8.0, "reprise": 0.9, "saigne": 4.0, "bruit": 5, "desc": "Silencieux. Repasse dessus pour le récupérer."},
	"tomahawk": {"nom": "Hache de lancer", "type": "jet", "pile": 10, "modele": "armes/axe-a", "taille": 0.5, "degats": 52, "cadence": 0.75, "vitesse": 22.0, "chute": 9.0, "reprise": 0.9, "saigne": 5.0, "bruit": 6, "desc": "Tourne dans les airs et se plante. Repasse dessus pour la récupérer."},
	"javelot": {"nom": "Javelot", "type": "jet", "pile": 10, "modele": "armes/spear-a", "taille": 1.6, "degats": 66, "cadence": 0.95, "vitesse": 29.0, "chute": 8.0, "reprise": 0.85, "saigne": 4.0, "bruit": 6, "desc": "Porte loin et frappe fort. Se récupère."},
	"grenade": {"nom": "Grenade", "type": "jet", "pile": 10, "modele": "armurerie/grenade", "degats": 0, "cadence": 0.9, "vitesse": 17.0, "chute": 14.0, "meche": 2.8, "explosion": [6.5, 170], "bruit": 4, "desc": "Explose après trois secondes. Clic droit pour voir où elle tombera."},
	"bombe_tuyau": {"nom": "Bombe artisanale", "type": "jet", "pile": 10, "modele": "armurerie/bombe_tuyau", "degats": 0, "cadence": 0.9, "vitesse": 16.0, "chute": 14.0, "meche": 3.2, "explosion": [5.0, 115], "bruit": 4, "desc": "Un tuyau, de la poudre, une mèche. Brise aussi la roche et les filons."},
	"molotov": {"nom": "Cocktail Molotov", "type": "jet", "pile": 10, "modele": "armurerie/molotov", "degats": 8, "cadence": 0.9, "vitesse": 16.0, "chute": 14.0, "meche": 0.0, "brasier": [3.6, 9.0], "bruit": 12, "desc": "Couvre le sol de flammes pendant neuf secondes. Ne reste pas dedans."},
	"fumigene": {"nom": "Fumigène", "type": "jet", "pile": 10, "modele": "armurerie/fumigene", "degats": 0, "cadence": 0.9, "vitesse": 16.0, "chute": 14.0, "meche": 1.2, "fumee": [6.0, 14.0], "bruit": 3, "desc": "Personne ne te voit dans la fumée. Parfait pour s'enfuir."},
	"leurre": {"nom": "Réveil piégé", "type": "jet", "pile": 10, "modele": "armurerie/leurre", "degats": 0, "cadence": 0.9, "vitesse": 16.0, "chute": 14.0, "meche": 1.0, "leurre": [55.0, 14.0], "bruit": 2, "desc": "Sonne quinze secondes. Tous les zombies du coin iront voir."},
	"mine": {"nom": "Mine", "type": "jet", "pile": 10, "modele": "armurerie/mine", "degats": 0, "cadence": 1.0, "vitesse": 5.0, "chute": 14.0, "meche": 2.0, "piege": 1.7, "explosion": [5.5, 210], "bruit": 3, "desc": "Se pose devant toi et s'arme en deux secondes. Saute au passage d'un ennemi, jamais au tien."},
	# --- Munitions ---
	"fleche": {"nom": "Flèche", "type": "munition", "pile": 50, "modele": "armes/arrow-bow", "reprise": 0.7, "desc": "Munition pour les arcs. On en récupère une bonne partie."},
	"fleche_feu": {"nom": "Flèche enflammée", "type": "munition", "pile": 50, "modele": "armurerie/fleche_feu", "feu": 7.0, "desc": "Met le feu à ce qu'elle touche."},
	"fleche_explosive": {"nom": "Flèche explosive", "type": "munition", "pile": 30, "modele": "armurerie/fleche_explosive", "explosion": [3.2, 85], "desc": "Une petite charge au bout. Ne tire pas trop près."},
	"carreau": {"nom": "Carreau", "type": "munition", "pile": 50, "modele": "armes/arrow-crossbow", "reprise": 0.75, "desc": "Munition pour les arbalètes. On en récupère une bonne partie."},
	"balle_pistolet": {"nom": "Balles de pistolet", "type": "munition", "pile": 90, "modele": "armurerie/balle_pistolet", "desc": "Pour pistolets, revolver et mitraillette."},
	"balle_fusil": {"nom": "Balles de fusil", "type": "munition", "pile": 90, "modele": "armurerie/balle_fusil", "desc": "Pour carabine, fusils d'assaut et de précision, mitrailleuse."},
	"cartouche": {"nom": "Cartouche", "type": "munition", "pile": 30, "modele": "armurerie/cartouche", "desc": "Pour les fusils à plombs."},
	"obus": {"nom": "Grenade de 40", "type": "munition", "pile": 12, "modele": "armurerie/obus", "explosion": [5.5, 150], "desc": "Pour le lance-grenades. Explose au choc."},
	"roquette": {"nom": "Roquette", "type": "munition", "pile": 5, "modele": "armurerie/roquette", "explosion": [8.0, 420], "desc": "Pour le lance-roquettes."},
	# --- Équipement ---
	"manteau": {"nom": "Manteau de cuir", "type": "equip", "emplacement": "corps", "pile": 1, "modele": "tenue/manteau", "chaleur": 14, "armure": 0.08, "desc": "Long et doublé. Protège du froid de la nuit, par-dessus le reste de ta tenue."},
	"bonnet": {"nom": "Bonnet de laine", "type": "equip", "emplacement": "tete", "pile": 1, "modele": "tenue/bonnet", "chaleur": 4, "armure": 0.02, "desc": "Tient chaud aux oreilles. Contre une massue, compte plutôt sur tes jambes."},
	"veste_matelassee": {"nom": "Veste matelassée", "type": "equip", "emplacement": "armure", "pile": 1, "modele": "tenue/veste_matelassee", "chaleur": 9, "armure": 0.06, "desc": "Trois couches de tissu cousues ensemble. La plus chaude des tenues."},
	"mitaines": {"nom": "Mitaines", "type": "equip", "emplacement": "gants", "pile": 1, "modele": "tenue/mitaines", "chaleur": 2, "armure": 0.01, "desc": "Les paumes au chaud, les doigts libres."},
	"pantalon_matelasse": {"nom": "Pantalon matelassé", "type": "equip", "emplacement": "jambes", "pile": 1, "modele": "tenue/pantalon_matelasse", "chaleur": 5, "armure": 0.03, "desc": "Épais et rembourré aux genoux."},
	"bottes_fourrees": {"nom": "Bottes fourrées", "type": "equip", "emplacement": "pieds", "pile": 1, "modele": "tenue/bottes_fourrees", "chaleur": 4, "armure": 0.02, "desc": "Doublées de laine, pour marcher dans la neige."},
	"casque_cuir": {"nom": "Casque de cuir", "type": "equip", "emplacement": "tete", "pile": 1, "modele": "tenue/casque_cuir", "chaleur": 2, "armure": 0.05, "desc": "Un casque d'aviateur, avec ses lunettes et ses oreillettes."},
	"veste_cuir": {"nom": "Veste de cuir", "type": "equip", "emplacement": "armure", "pile": 1, "modele": "tenue/veste_cuir", "chaleur": 4, "armure": 0.14, "desc": "Cuir épais aux épaules renforcées. Les dents glissent dessus."},
	"gants_cuir": {"nom": "Gants de cuir", "type": "equip", "emplacement": "gants", "pile": 1, "modele": "tenue/gants_cuir", "chaleur": 1, "armure": 0.03, "desc": "Longs, serrés au poignet."},
	"jambieres_cuir": {"nom": "Jambières de cuir", "type": "equip", "emplacement": "jambes", "pile": 1, "modele": "tenue/jambieres_cuir", "chaleur": 2, "armure": 0.08, "desc": "Du cuir bouilli sur les cuisses, des genouillères dessous."},
	"bottes_cuir": {"nom": "Bottes de cuir", "type": "equip", "emplacement": "pieds", "pile": 1, "modele": "tenue/bottes_cuir", "chaleur": 2, "armure": 0.04, "desc": "Hautes et solides."},
	"casque_fer": {"nom": "Casque de ferraille", "type": "equip", "emplacement": "tete", "pile": 1, "modele": "tenue/casque_fer", "chaleur": 0, "armure": 0.1, "desc": "Une bonne marmite, des rivets et une visière. Ça résonne, mais ça tient."},
	"armure": {"nom": "Plastron de ferraille", "type": "equip", "emplacement": "armure", "pile": 1, "modele": "tenue/armure", "chaleur": 2, "armure": 0.25, "desc": "Des plaques de tôle sanglées sur le torse et les épaules."},
	"gantelets_fer": {"nom": "Gantelets de ferraille", "type": "equip", "emplacement": "gants", "pile": 1, "modele": "tenue/gantelets_fer", "chaleur": 0, "armure": 0.05, "desc": "Des plaques sur le dos de la main et l'avant-bras."},
	"jambieres_fer": {"nom": "Jambières de ferraille", "type": "equip", "emplacement": "jambes", "pile": 1, "modele": "tenue/jambieres_fer", "chaleur": 0, "armure": 0.13, "desc": "Cuisses, genoux et tibias derrière de la tôle."},
	"bottes_fer": {"nom": "Bottes ferrées", "type": "equip", "emplacement": "pieds", "pile": 1, "modele": "tenue/bottes_fer", "chaleur": 0, "armure": 0.07, "desc": "Coque d'acier sur les orteils. Les morsures basses n'y peuvent rien."},
	# --- Spécial ---
	"essence": {"nom": "Jerrican d'essence", "type": "special", "pile": 5, "modele": "ressources/fuel-a-jerrycan", "taille": 0.42, "desc": "Dix litres. Prends-le en main devant un véhicule et fais « {interagir} ». On en trouve dans les caisses et dans les épaves."},
	"colis": {"nom": "Colis à livrer", "type": "special", "pile": 5, "modele": "ressources/containers-box-small", "desc": "Confié par un voyageur. Porte-le au village indiqué sur ta carte."},
	"souvenir": {"nom": "Souvenir de famille", "type": "special", "pile": 5, "modele": "mobilier/cadre_a", "desc": "Quelqu'un t'a demandé de le lui rapporter. Son bivouac est sur ta carte."},
	"trousse_outils": {"nom": "Trousse à outils", "type": "special", "pile": 5, "modele": "ressources/parts-cog", "taille": 0.34, "desc": "Prends-la en main devant un véhicule abîmé et maintiens « {interagir} » : elle remet près de la moitié de son état."},
	"collier": {"nom": "Collier d'apprivoisement", "type": "special", "pile": 5, "modele": "decor/collier", "taille": 0.3, "desc": "Prends-le en main, approche un animal sans courir et appuie sur {interagir}. Reste près de lui 4 secondes et il est à toi."},
}

const CATEGORIES_CRAFT := ["Outils", "Corps à corps", "Arcs et arbalètes", "Armes à feu", "Munitions", "Explosifs et lancer", "Survie", "Matériaux", "Équipement"]
# L'image de chaque onglet ; sans elle, c'est la première recette de la catégorie
const IMAGES_CATEGORIES := {"Outils": "hache_fer", "Corps à corps": "epee", "Arcs et arbalètes": "arc", "Armes à feu": "fusil", "Munitions": "balle_fusil", "Explosifs et lancer": "grenade", "Survie": "bandage", "Matériaux": "planche", "Équipement": "armure",
	"Structure": "c_mur_porte", "Production": "c_etabli", "Rangement": "c_coffre", "Cultures": "c_potager", "Élevage": "c_elevage", "Défense": "c_palissade", "Confort": "c_lit", "Ville": "c_fonder"}
const STATIONS := ["feu", "etabli", "four", "couture"]
# station : "" (à la main) ou l'une de STATIONS
const RECETTES := {
	"hache_pierre": {"cat": "Outils", "cout": {"branche": 3, "pierre": 3, "fibre": 2}},
	"pioche_pierre": {"cat": "Outils", "cout": {"branche": 3, "pierre": 4, "fibre": 2}},
	"torche": {"cat": "Outils", "cout": {"branche": 2, "fibre": 3}},
	"collier": {"cat": "Outils", "cout": {"corde": 2, "cuir": 1, "baies": 3}},
	"trousse_outils": {"cat": "Outils", "station": "etabli", "cout": {"ferraille": 5, "lingot_fer": 1, "tissu": 1}},
	"pieces_moteur": {"cat": "Outils", "station": "etabli", "cout": {"ferraille": 6, "lingot_fer": 2}},
	"hache_fer": {"cat": "Outils", "station": "etabli", "cout": {"lingot_fer": 3, "planche": 2, "corde": 1}},
	"pioche_fer": {"cat": "Outils", "station": "etabli", "cout": {"lingot_fer": 4, "planche": 2, "corde": 1}},
	"lance": {"cat": "Corps à corps", "cout": {"branche": 5, "pierre": 2, "corde": 1}},
	"epieu": {"cat": "Corps à corps", "station": "etabli", "cout": {"ramure": 2, "planche": 2, "corde": 2}},
	"couteau": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 1, "branche": 1, "cuir": 1}},
	"batte": {"cat": "Corps à corps", "station": "etabli", "cout": {"bois": 4, "cuir": 1}},
	"batte_barbelee": {"cat": "Corps à corps", "station": "etabli", "cout": {"batte": 1, "ferraille": 5}},
	"tuyau": {"cat": "Corps à corps", "station": "etabli", "cout": {"ferraille": 5}},
	"pied_de_biche": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 2, "ferraille": 2}},
	"poing_americain": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 2}},
	"poele": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 2, "branche": 1}},
	"massue": {"cat": "Corps à corps", "station": "etabli", "cout": {"bois": 3, "ferraille": 3}},
	"pelle": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 2, "planche": 2}},
	"fourche": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 2, "branche": 4}},
	"machette": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 4, "cuir": 1}},
	"matraque_electrique": {"cat": "Corps à corps", "station": "etabli", "cout": {"mecanisme": 1, "ferraille": 6, "lingot_fer": 1}},
	"rapiere": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 5, "cuir": 1}},
	"sabre": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 5, "cuir": 1, "branche": 1}},
	"epee": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 6, "cuir": 1}},
	"masse": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 6, "planche": 3}},
	"hache_guerre": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 8, "planche": 3, "cuir": 2}},
	"espadon": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 10, "cuir": 2}},
	"katana": {"cat": "Corps à corps", "station": "etabli", "cout": {"lingot_fer": 10, "cuir": 2, "tissu": 1}},
	"tronconneuse": {"cat": "Corps à corps", "station": "etabli", "cout": {"mecanisme": 3, "lingot_fer": 4, "ferraille": 12}},
	"fronde": {"cat": "Arcs et arbalètes", "cout": {"branche": 2, "fibre": 3, "cuir": 1}},
	"arc": {"cat": "Arcs et arbalètes", "station": "etabli", "cout": {"branche": 6, "corde": 2}},
	"arc_long": {"cat": "Arcs et arbalètes", "station": "etabli", "cout": {"planche": 6, "corde": 3, "cuir": 2}},
	"arbalete_poing": {"cat": "Arcs et arbalètes", "station": "etabli", "cout": {"planche": 3, "corde": 2, "lingot_fer": 2}},
	"arbalete": {"cat": "Arcs et arbalètes", "station": "etabli", "cout": {"planche": 6, "corde": 3, "lingot_fer": 4}},
	"canon_scie": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 2, "lingot_fer": 4, "planche": 1}},
	"pistolet": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 2, "lingot_fer": 4, "ferraille": 4}},
	"pistolet_silencieux": {"cat": "Armes à feu", "station": "etabli", "cout": {"pistolet": 1, "ferraille": 6, "tissu": 2}},
	"revolver": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 3, "lingot_fer": 6, "planche": 1}},
	"fusil_double": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 2, "lingot_fer": 7, "planche": 3}},
	"fusil": {"cat": "Armes à feu", "station": "etabli", "cout": {"lingot_fer": 8, "ferraille": 12, "planche": 3}},
	"mitraillette": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 4, "lingot_fer": 7, "ferraille": 10}},
	"carabine": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 3, "lingot_fer": 8, "planche": 4}},
	"fusil_assaut": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 6, "lingot_fer": 12, "planche": 3}},
	"fusil_precision": {"cat": "Armes à feu", "station": "etabli", "cout": {"carabine": 1, "mecanisme": 5, "lingot_fer": 6}},
	"lance_flammes": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 4, "lingot_fer": 6, "ferraille": 20, "essence": 1}},
	"mitrailleuse": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 9, "lingot_fer": 20, "ferraille": 20}},
	"lance_grenades": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 5, "lingot_fer": 12, "planche": 3}},
	"lance_roquettes": {"cat": "Armes à feu", "station": "etabli", "cout": {"mecanisme": 8, "lingot_fer": 16, "ferraille": 20}},
	"fleche": {"cat": "Munitions", "nb": 5, "cout": {"branche": 2, "pierre": 1, "fibre": 1}},
	"fleche_feu": {"cat": "Munitions", "nb": 5, "cout": {"fleche": 5, "tissu": 1, "bois": 1}},
	"fleche_explosive": {"cat": "Munitions", "nb": 3, "station": "etabli", "cout": {"fleche": 3, "poudre": 2, "ferraille": 1}},
	"carreau": {"cat": "Munitions", "nb": 6, "station": "etabli", "cout": {"branche": 2, "ferraille": 1}},
	"balle_pistolet": {"cat": "Munitions", "nb": 8, "station": "etabli", "cout": {"ferraille": 1, "poudre": 1}},
	"balle_fusil": {"cat": "Munitions", "nb": 10, "station": "etabli", "cout": {"ferraille": 2, "poudre": 2}},
	"cartouche": {"cat": "Munitions", "nb": 4, "station": "etabli", "cout": {"ferraille": 2, "minerai_fer": 1}},
	"obus": {"cat": "Munitions", "nb": 2, "station": "etabli", "cout": {"ferraille": 3, "poudre": 3}},
	"roquette": {"cat": "Munitions", "station": "etabli", "cout": {"lingot_fer": 2, "ferraille": 4, "poudre": 6}},
	"couteau_lancer": {"cat": "Explosifs et lancer", "nb": 3, "station": "etabli", "cout": {"lingot_fer": 1}},
	"tomahawk": {"cat": "Explosifs et lancer", "cout": {"branche": 1, "pierre": 2, "corde": 1}},
	"javelot": {"cat": "Explosifs et lancer", "cout": {"branche": 3, "pierre": 1, "fibre": 1}},
	"bombe_tuyau": {"cat": "Explosifs et lancer", "station": "etabli", "cout": {"ferraille": 3, "poudre": 3, "fibre": 1}},
	"grenade": {"cat": "Explosifs et lancer", "station": "etabli", "cout": {"lingot_fer": 1, "poudre": 4, "ferraille": 1}},
	"molotov": {"cat": "Explosifs et lancer", "nb": 4, "cout": {"essence": 1, "tissu": 1}},
	"fumigene": {"cat": "Explosifs et lancer", "nb": 2, "station": "etabli", "cout": {"ferraille": 1, "poudre": 1, "fibre": 4}},
	"leurre": {"cat": "Explosifs et lancer", "nb": 3, "station": "etabli", "cout": {"ferraille": 3, "mecanisme": 1}},
	"mine": {"cat": "Explosifs et lancer", "station": "etabli", "cout": {"lingot_fer": 2, "poudre": 5, "ferraille": 2}},
	"bandage": {"cat": "Survie", "cout": {"tissu": 1, "fleur": 1}},
	"antidote": {"cat": "Survie", "nb": 2, "station": "feu", "cout": {"fleur": 3, "champignon": 2, "eau_propre": 1}, "rend": {"gourde_vide": 1}},
	"viande_cuite": {"cat": "Survie", "station": "feu", "cout": {"viande_crue": 1}},
	"pain": {"cat": "Survie", "station": "feu", "cout": {"ble": 3}},
	"soupe": {"cat": "Survie", "nb": 3, "station": "feu", "cout": {"champignon": 3, "baies": 3, "eau_propre": 1}, "rend": {"gourde_vide": 1}},
	"gourde_vide": {"cat": "Survie", "cout": {"cuir": 1, "corde": 1}},
	"eau_propre": {"cat": "Survie", "station": "feu", "cout": {"eau_sale": 1}},
	"corde": {"cat": "Matériaux", "cout": {"fibre": 3}},
	"tissu": {"cat": "Matériaux", "cout": {"fibre": 6}},
	"planche": {"cat": "Matériaux", "nb": 2, "station": "etabli", "cout": {"bois": 1}},
	"lingot_fer": {"cat": "Matériaux", "station": "four", "cout": {"minerai_fer": 2, "bois": 1}},
	"lingot_cuivre": {"cat": "Matériaux", "station": "four", "cout": {"minerai_cuivre": 2, "bois": 1}},
	"poudre": {"cat": "Matériaux", "nb": 4, "station": "four", "cout": {"bois": 2, "pierre": 2}},
	"mecanisme": {"cat": "Matériaux", "station": "etabli", "cout": {"lingot_fer": 2, "ferraille": 2}},
	"manteau": {"cat": "Équipement", "cout": {"cuir": 5, "corde": 2}},
	"bonnet": {"cat": "Équipement", "station": "couture", "cout": {"tissu": 2}},
	"veste_matelassee": {"cat": "Équipement", "station": "couture", "cout": {"tissu": 5, "fibre": 6, "corde": 1}},
	"mitaines": {"cat": "Équipement", "station": "couture", "cout": {"tissu": 1, "fibre": 2}},
	"pantalon_matelasse": {"cat": "Équipement", "station": "couture", "cout": {"tissu": 4, "fibre": 4}},
	"bottes_fourrees": {"cat": "Équipement", "station": "couture", "cout": {"tissu": 2, "cuir": 1}},
	"casque_cuir": {"cat": "Équipement", "station": "couture", "cout": {"cuir": 3, "corde": 1}},
	"veste_cuir": {"cat": "Équipement", "station": "couture", "cout": {"cuir": 7, "corde": 2}},
	"gants_cuir": {"cat": "Équipement", "station": "couture", "cout": {"cuir": 2}},
	"jambieres_cuir": {"cat": "Équipement", "station": "couture", "cout": {"cuir": 5, "corde": 1}},
	"bottes_cuir": {"cat": "Équipement", "station": "couture", "cout": {"cuir": 3, "corde": 1}},
	"casque_fer": {"cat": "Équipement", "station": "couture", "cout": {"ferraille": 6, "lingot_fer": 1, "cuir": 1}},
	"armure": {"cat": "Équipement", "station": "couture", "cout": {"ferraille": 10, "cuir": 3, "corde": 2}},
	"gantelets_fer": {"cat": "Équipement", "station": "couture", "cout": {"ferraille": 4, "cuir": 2}},
	"jambieres_fer": {"cat": "Équipement", "station": "couture", "cout": {"ferraille": 8, "cuir": 2, "corde": 1}},
	"bottes_fer": {"cat": "Équipement", "station": "couture", "cout": {"ferraille": 4, "cuir": 3}},
}

const CATEGORIES_CONSTRUCTION := ["Structure", "Production", "Rangement", "Cultures", "Élevage", "Défense", "Confort", "Ville"]
# accroche : libre (posé au sol), fondation, mur (sur un bord), sol (en haut des murs), toit, escalier
# piege : zone (demi-largeur, demi-profondeur) ou rayon, degats, puis tic (blesse sans arrêt) ou une_fois (à retendre) ou unique (disparaît).
#   usure (solidité perdue à chaque victime), saigne, sonne, retient, entrave (ralentit), pousse, delai, brasier, explosion, alarme (portée), betes (prend aussi le gibier)
const CONSTRUCTIONS := {
	"fondation": {"nom": "Fondation", "cat": "Structure", "accroche": "fondation", "pv": 400, "cout": {"bois": 6}, "desc": "Le sol de ta base. S'accroche aux autres fondations."},
	"mur": {"nom": "Mur", "cat": "Structure", "accroche": "mur", "pv": 250, "cout": {"bois": 4}, "desc": "Se pose au bord d'une fondation ou d'un étage."},
	"mur_fenetre": {"nom": "Mur avec fenêtre", "cat": "Structure", "accroche": "mur", "pv": 200, "cout": {"bois": 4}, "desc": "Pour surveiller dehors."},
	"mur_porte": {"nom": "Mur avec porte", "cat": "Structure", "accroche": "mur", "pv": 220, "cout": {"bois": 5}, "desc": "La porte s'ouvre avec {interagir}."},
	"etage": {"nom": "Plancher d'étage", "cat": "Structure", "accroche": "sol", "pv": 200, "cout": {"bois": 4}, "desc": "Se pose en haut des murs."},
	"toit": {"nom": "Toit en pente", "cat": "Structure", "accroche": "toit", "pv": 200, "cout": {"bois": 4, "fibre": 4}, "desc": "Se pose en haut des murs."},
	"escalier": {"nom": "Escalier", "cat": "Structure", "accroche": "escalier", "pv": 200, "cout": {"bois": 5}, "desc": "Pour monter à l'étage."},
	"feu": {"nom": "Feu de camp", "cat": "Production", "accroche": "libre", "pv": 80, "station": "feu", "cout": {"branche": 5, "pierre": 4}, "desc": "Cuit, fait bouillir, réchauffe et éclaire. {interagir} devant lui : eau, nourriture et remèdes."},
	"etabli": {"nom": "Établi", "cat": "Production", "accroche": "libre", "pv": 150, "station": "etabli", "cout": {"bois": 8, "pierre": 4, "fibre": 4}, "desc": "Armes, munitions, outils et matériaux, rangés par onglet. Le chiffre vert indique combien tu peux en fabriquer."},
	"couture": {"nom": "Machine à coudre", "cat": "Production", "accroche": "libre", "pv": 150, "station": "couture", "cout": {"planche": 4, "ferraille": 6, "corde": 2}, "desc": "Casques, vestes, gants, jambières et bottes, en tissu, en cuir ou en ferraille."},
	"four": {"nom": "Four en pierre", "cat": "Production", "accroche": "libre", "pv": 250, "station": "four", "cout": {"pierre": 20, "bois": 4}, "desc": "Fond le minerai de fer."},
	"garage": {"nom": "Garage", "cat": "Production", "accroche": "libre", "pv": 700, "cout": {"bois": 20, "planche": 12, "ferraille": 15, "lingot_fer": 4}, "desc": "Répare, repeins et construis tes véhicules. Deux voitures y tiennent, avions et hélicoptères restent devant. {interagir} près de l'atelier. À poser sur un terrain dégagé et presque plat."},
	"coffre": {"nom": "Coffre", "cat": "Rangement", "accroche": "libre", "pv": 150, "conteneur": true, "cout": {"bois": 6, "fibre": 2}, "desc": "Son contenu sert directement au craft près de la base."},
	"potager": {"nom": "Potager", "cat": "Cultures", "accroche": "libre", "pv": 150, "cout": {"bois": 4, "fibre": 4}, "desc": "Sème des graines, garde la terre humide, récolte. {interagir} devant lui. S'accroche aux autres potagers. La pluie l'arrose."},
	"recuperateur": {"nom": "Récupérateur d'eau de pluie", "cat": "Cultures", "accroche": "libre", "pv": 150, "cout": {"bois": 8, "planche": 4, "tissu": 1}, "desc": "La pluie le remplit d'eau potable : dix gourdes. Il sert aussi à arroser les potagers à moins de 15 m. À poser à ciel ouvert."},
	"elevage": {"nom": "Élevage", "cat": "Élevage", "accroche": "libre", "pv": 400, "conteneur": true, "cases": 16, "cout": {"bois": 24, "fibre": 12}, "desc": "Un enclos complet, avec abri et mangeoire. Installe un mâle et une femelle de la même espèce et nourris-les : ils ont un petit, qui grandit peu à peu. {interagir} devant la mangeoire."},
	"mangeoire": {"nom": "Mangeoire", "cat": "Élevage", "accroche": "libre", "pv": 120, "conteneur": true, "cases": 8, "cout": {"bois": 6, "fibre": 4}, "desc": "Le centre d'un enclos. Remplis-la de nourriture : les animaux produisent et font des petits."},
	"cloture": {"nom": "Clôture", "cat": "Élevage", "accroche": "libre", "pv": 120, "cout": {"bois": 2}, "desc": "Une barrière basse pour entourer l'enclos."},
	"palissade": {"nom": "Palissade", "cat": "Défense", "accroche": "libre", "pv": 350, "cout": {"bois": 5}, "desc": "Bloque les zombies."},
	"pieux": {"nom": "Pieux", "cat": "Défense", "accroche": "libre", "pv": 150, "piege": {"rayon": 1.9, "degats": 14, "tic": 0.6, "usure": 3}, "cout": {"bois": 3, "branche": 4}, "desc": "Bloque le passage et blesse les zombies qui s'y frottent."},
	"barbeles": {"nom": "Barbelés", "cat": "Défense", "accroche": "libre", "pv": 160, "piege": {"zone": Vector2(1.6, 0.75), "degats": 4, "tic": 0.6, "usure": 1.5, "entrave": 0.9, "betes": true}, "cout": {"ferraille": 4, "branche": 3}, "desc": "On passe au travers, mais au ralenti et en s'écorchant. À poser en ligne devant ta base."},
	"pointes": {"nom": "Tapis de pointes", "cat": "Défense", "accroche": "libre", "pv": 150, "piege": {"zone": Vector2(1.6, 0.85), "degats": 11, "tic": 0.6, "usure": 2.0, "saigne": 3.0, "betes": true}, "cout": {"planche": 4, "ferraille": 4}, "desc": "Des planches hérissées de clous, à plat sur le sol. Tout ce qui marche dessus saigne."},
	"machoires": {"nom": "Piège à mâchoires", "cat": "Défense", "accroche": "libre", "pv": 120, "piege": {"zone": Vector2(0.65, 0.65), "degats": 75, "usure": 10, "saigne": 8.0, "retient": 7.0, "une_fois": true, "betes": true}, "cout": {"lingot_fer": 3, "mecanisme": 1}, "desc": "Se referme sur une jambe : grosse blessure, et la victime reste prise sept secondes. À retendre avec {interagir}."},
	"balancier": {"nom": "Tronc balancier", "cat": "Défense", "accroche": "libre", "pv": 220, "piege": {"zone": Vector2(1.1, 1.3), "degats": 160, "usure": 12, "sonne": 2.0, "pousse": 16.0, "delai": 0.28, "une_fois": true}, "cout": {"bois": 8, "corde": 3, "branche": 4}, "desc": "Un tronc hérissé de pieux balaie le passage et projette tout ce qui s'y trouve. À placer dans une ouverture, à retendre avec {interagir}."},
	"alarme": {"nom": "Alarme à boîtes de conserve", "cat": "Défense", "accroche": "libre", "pv": 40, "piege": {"zone": Vector2(1.6, 0.6), "degats": 0, "usure": 0, "alarme": 90.0, "repos": 15.0}, "cout": {"corde": 2, "ferraille": 2}, "desc": "Une ficelle et des boîtes de conserve. Te prévient quand un ennemi la touche, et te dit de quel côté."},
	"fougasse": {"nom": "Baril incendiaire", "cat": "Défense", "accroche": "libre", "pv": 90, "piege": {"zone": Vector2(1.8, 1.8), "degats": 0, "brasier": [4.0, 12.0], "delai": 0.35, "unique": true}, "cout": {"essence": 1, "ferraille": 4, "corde": 1}, "desc": "S'enflamme dès qu'un zombie approche et brûle douze secondes. Ne sert qu'une fois. Ne reste pas à côté."},
	"mine_sol": {"nom": "Mine enterrée", "cat": "Défense", "accroche": "libre", "pv": 260, "piege": {"zone": Vector2(1.2, 1.2), "degats": 0, "explosion": [5.5, 210], "delai": 0.12, "unique": true}, "cout": {"lingot_fer": 2, "poudre": 5, "ferraille": 2}, "desc": "Saute sous le premier zombie. Ne sert qu'une fois. Pose-la à plus de cinq mètres de tes murs."},
	"poteau": {"nom": "Poteau", "cat": "Défense", "accroche": "libre", "pv": 300, "cout": {"bois": 6, "corde": 1}, "desc": "Assomme quelqu'un, emporte-le et attache-le ici. Ses cris attirent les zombies des environs : ils le dévorent, puis te laissent tranquille un moment."},
	"cellule": {"nom": "Cellule de prison", "cat": "Défense", "accroche": "libre", "pv": 600, "cout": {"ferraille": 14, "planche": 6, "pierre": 8}, "desc": "Trois places derrière les barreaux, dans ta base ou ta ville. {interagir} devant elle : nourrir, soudoyer, demander une rançon ou recruter celui qui a craqué."},
	"torchere": {"nom": "Torchère", "cat": "Défense", "accroche": "libre", "pv": 60, "cout": {"bois": 1, "branche": 2, "fibre": 3}, "desc": "Éclaire la base la nuit."},
	"lit": {"nom": "Lit", "cat": "Confort", "accroche": "libre", "pv": 80, "cout": {"bois": 5, "fibre": 10}, "desc": "Dors la nuit pour passer au matin ({interagir}). Un animal inconscient couché dedans se réveille en une minute."},
}

# Ce qui tient dans une maison achetée en ville : la moitié de sa largeur et de sa profondeur
const PETITES := {"lit": Vector2(0.61, 1.1), "coffre": Vector2(0.63, 0.43), "etabli": Vector2(1.0, 0.48), "couture": Vector2(0.75, 0.31), "four": Vector2(0.75, 0.73), "feu": Vector2(0.77, 0.77), "torchere": Vector2(0.13, 0.13)}

# Plantes d'un potager. heures : de jeu, terre humide ; rend : récolte, graines comprises ; rang : plantes par côté
# etapes : modèle, taille et parfois teinte, au semis, jeune pousse, presque prête, mûre
const CULTURES := {
	"legumes": {"nom": "Carottes", "graine": "graines_legumes", "heures": 24.0, "rend": {"legumes": [6, 9], "graines_legumes": [1, 2]}, "rang": 4,
		"etapes": [["nature/crops-dirt-single", 0.8], ["nature/crops-leafs-stage-a", 0.6], ["nature/crops-leafs-stage-a", 1.0], ["nature/crop-carrot", 1.0]]},
	"ble": {"nom": "Blé", "graine": "graines_ble", "heures": 30.0, "rend": {"ble": [7, 11], "graines_ble": [1, 2]}, "rang": 5,
		"etapes": [["nature/crops-dirt-single", 0.7], ["nature/crops-wheat-stage-a", 0.6], ["nature/crops-wheat-stage-a", 1.0], ["nature/crops-wheat-stage-b", 1.1, Color(0.82, 0.58, 0.20)]]},
	"mais": {"nom": "Maïs", "graine": "graines_mais", "heures": 40.0, "rend": {"mais": [7, 10], "graines_mais": [1, 2]}, "rang": 4,
		"etapes": [["nature/crops-dirt-single", 0.8], ["nature/crops-corn-stage-a", 0.9], ["nature/crops-corn-stage-b", 1.1], ["nature/crops-corn-stage-d", 1.35]]},
	"citrouille": {"nom": "Citrouilles", "graine": "graines_citrouille", "heures": 48.0, "rend": {"citrouille": [4, 6], "graines_citrouille": [1, 2]}, "rang": 3,
		"etapes": [["nature/crops-dirt-single", 1.0], ["nature/crops-leafs-stage-a", 0.7], ["nature/crops-leafs-stage-b", 0.8], ["nature/crop-pumpkin", 1.15, Color(0.85, 0.36, 0.06)]]},
	"baies": {"nom": "Baies", "graine": "baies", "heures": 30.0, "rend": {"baies": [8, 12]}, "rang": 3,
		"etapes": [["nature/crops-dirt-single", 1.0], ["foret/bush-1-e", 0.25], ["foret/bush-1-e", 0.45], ["foret/bush-1-e", 0.65]]},
	"fleur": {"nom": "Fleurs médicinales", "graine": "fleur", "heures": 36.0, "rend": {"fleur": [5, 8]}, "rang": 4,
		"etapes": [["nature/crops-dirt-single", 0.8], ["nature/crops-leafs-stage-a", 0.35], ["nature/crops-leafs-stage-a", 0.55], ["nature/flower-purple-a", 1.15]]},
}

# Ce qui se bâtit dans une ville à soi (voir Chantiers). plan : son nom dans Batiment.PLANS ou PlanVille.TAILLES
const BATISSES := {
	"fonder": {"nom": "Fonder une ville", "cat": "Ville", "cout": {"bois": 60, "pierre": 40, "planche": 20}, "desc": "Une mairie, une place et de la terre pour bâtir, là où tu veux. Tu en deviens le maître. Il faut un grand terrain, loin des autres lieux."},
	"petite_maison": {"nom": "Petite maison", "cat": "Ville", "cout": {"bois": 30, "pierre": 10}, "desc": "Un toit pour les premiers habitants. Sans lit, personne ne vient s'installer."},
	"maison": {"nom": "Maison", "cat": "Ville", "cout": {"bois": 45, "pierre": 25}, "desc": "Deux étages, plus de lits."},
	"immeuble": {"nom": "Immeuble", "cat": "Ville", "cout": {"bois": 80, "pierre": 60, "planche": 20}, "desc": "Trois étages de chambres."},
	"champ": {"nom": "Champ", "cat": "Ville", "cout": {"bois": 8, "fibre": 10}, "desc": "Les fermiers y sèment, arrosent, récoltent et rapportent tout dans les réserves. Tu choisis la plante à la mairie."},
	"citerne": {"nom": "Récolteur d'eau", "cat": "Ville", "cout": {"bois": 18, "planche": 6, "tissu": 2}, "desc": "Garde l'eau de pluie et la rosée pour arroser les champs. Il en faut environ un par champ."},
	"dortoir": {"nom": "Dortoir", "cat": "Ville", "cout": {"bois": 70, "pierre": 20}, "desc": "Deux étages de lits superposés : le moins cher pour coucher tout le monde, blobs compris."},
	"grange": {"nom": "Grange", "cat": "Ville", "cout": {"bois": 45, "pierre": 8}, "desc": "Dans une ville fondée, chaque grange donne 15 % de récolte en plus."},
	"entrepot": {"nom": "Grenier", "cat": "Ville", "cout": {"bois": 55, "pierre": 20}, "desc": "Cinq grandes caisses de plus pour les réserves de la ville."},
	"etal": {"nom": "Étal de marché", "cat": "Ville", "cout": {"bois": 10, "tissu": 2}, "desc": "Un marchand, humain ou blob, s'y installe : il vend ce que tu as choisi des réserves de la ville."},
	"forge": {"nom": "Forge", "cat": "Ville", "cout": {"bois": 35, "pierre": 50, "ferraille": 10}, "desc": "Les forgerons, humains ou blobs, font des barres de métal, des outils et des armes tant que les réserves ont de quoi."},
	"boulangerie": {"nom": "Boulangerie", "cat": "Ville", "cout": {"bois": 45, "pierre": 40}, "desc": "Le pain nourrit deux fois mieux que les légumes."},
	"caserne": {"nom": "Caserne", "cat": "Ville", "cout": {"bois": 60, "pierre": 50}, "desc": "Il en faut une pour avoir des gardes. Ils y dorment."},
	"infirmerie": {"nom": "Infirmerie", "cat": "Ville", "cout": {"bois": 50, "pierre": 30, "tissu": 8}, "desc": "Des soignants, et de quoi vous remettre sur pied, toi et tes animaux."},
	"taverne": {"nom": "Auberge", "cat": "Ville", "cout": {"bois": 70, "pierre": 30, "planche": 15}, "desc": "Les habitants y passent leurs soirées et sont plus heureux. L'aubergiste y vend à manger et à boire, et loue ses lits."},
	"ecole": {"nom": "École", "cat": "Ville", "cout": {"bois": 50, "pierre": 35}, "desc": "Avec un instituteur, les enfants grandissent plus vite. Les habitants sont plus heureux."},
	"chapelle": {"nom": "Chapelle", "cat": "Ville", "cout": {"bois": 40, "pierre": 60}, "desc": "Un lieu calme, près des tombes. Les habitants sont plus heureux."},
}

# Ressources naturelles du monde. outil : bois / roche / main
const NATURE := {
	"arbre": {"nom": "Arbre", "outil": "bois", "pv": 60, "rayon": 0.35, "repousse": 3.0, "butin": {"bois": [4, 6], "branche": [1, 3], "fibre": [2, 4]}, "xp": "recolte"},
	"arbre_mort": {"nom": "Arbre mort", "outil": "bois", "pv": 35, "rayon": 0.3, "repousse": 3.0, "butin": {"bois": [2, 3], "branche": [3, 5], "fibre": [1, 2]}, "xp": "recolte"},
	"rocher": {"nom": "Rocher", "outil": "roche", "pv": 70, "rayon": 0.9, "repousse": 3.0, "butin": {"pierre": [6, 9]}, "xp": "recolte"},
	"filon_fer": {"nom": "Filon de fer", "outil": "roche", "pv": 90, "rayon": 0.9, "repousse": 4.0, "butin": {"minerai_fer": [4, 6], "pierre": [2, 3], "minerai_cuivre": [1, 3]}, "xp": "recolte"},
	"branche": {"nom": "Branches", "outil": "main", "repousse": 1.0, "butin": {"branche": [1, 3]}},
	"caillou": {"nom": "Cailloux", "outil": "main", "repousse": 1.0, "butin": {"pierre": [1, 3]}},
	"herbe": {"nom": "Hautes herbes", "outil": "main", "repousse": 1.0, "graines": 0.2, "butin": {"fibre": [2, 4]}},
	"buisson": {"nom": "Buisson à baies", "outil": "main", "repousse": 1.0, "butin": {"baies": [2, 4], "fibre": [0, 1]}},
	"champignon": {"nom": "Champignon", "outil": "main", "repousse": 1.0, "butin": {"champignon": [1, 2]}},
	"cactus": {"nom": "Cactus", "outil": "bois", "pv": 30, "rayon": 0.35, "repousse": 3.0, "butin": {"fibre": [3, 6], "baies": [0, 2]}, "xp": "recolte"},
	"gravats": {"nom": "Gravats", "outil": "roche", "pv": 60, "rayon": 1.2, "repousse": 4.0, "butin": {"ferraille": [2, 5], "pierre": [2, 5]}, "xp": "recolte"},
	"nenuphar": {"nom": "Nénuphar", "outil": "main", "repousse": 1.0, "butin": {"fibre": [1, 2], "fleur": [0, 1]}},
	"fleur": {"nom": "Fleur médicinale", "outil": "main", "repousse": 1.5, "butin": {"fleur": [1, 2]}},
}

const CARTES_ACCES := {"carte_alpha": Color(0.25, 0.80, 0.35), "carte_beta": Color(0.25, 0.55, 1.0), "carte_gamma": Color(1.0, 0.80, 0.20), "carte_delta": Color(0.70, 0.35, 1.0), "carte_epsilon": Color(1.0, 0.25, 0.20), "carte_ville": Color(0.62, 0.62, 0.66)}

const ZOMBIES := {
	"rodeur": {"nom": "Rôdeur", "modele": "personnages/worker", "hauteur": 1.8, "pv": 60, "degats": 9, "vitesse": 1.5, "course": 2.9, "cadence": 1.4, "infection": 7, "peau": Color(0.42, 0.52, 0.36), "habits": Color(0.30, 0.28, 0.24), "butin": {"tissu": [0, 1], "ferraille": [0, 1]}},
	"coureur": {"nom": "Coureur", "modele": "personnages/adventurer", "hauteur": 1.75, "largeur": 0.9, "pv": 40, "degats": 7, "vitesse": 2.2, "course": 5.3, "cadence": 0.9, "infection": 6, "peau": Color(0.55, 0.55, 0.45), "habits": Color(0.35, 0.18, 0.16), "look": {"sac": 0, "bas": 0}, "butin": {"tissu": [0, 2]}},
	# rampe : au ras du sol ; hurle : portée du cri qui ameute les autres ; eclate : rayon de l'explosion à sa mort
	# crache : portée du jet acide ; armure : dégâts absorbés à chaque coup ; froid : chaleur perdue à chaque coup
	"rampant": {"nom": "Rampant", "modele": "personnages/adventurer", "hauteur": 1.75, "rampe": true, "pv": 35, "degats": 8, "vitesse": 0.8, "course": 1.9, "cadence": 1.3, "infection": 8, "peau": Color(0.50, 0.46, 0.40), "habits": Color(0.24, 0.20, 0.18), "look": {"sac": 0, "bas": 0}, "butin": {"tissu": [0, 1], "branche": [0, 1]}},
	"hurleur": {"nom": "Hurleuse", "modele": "personnages/adventurer", "hauteur": 1.72, "largeur": 0.88, "hurle": 45.0, "pv": 45, "degats": 6, "vitesse": 1.5, "course": 3.4, "cadence": 1.2, "infection": 6, "peau": Color(0.72, 0.72, 0.68), "habits": Color(0.55, 0.52, 0.48), "look": {"visage": 1, "coiffure": 3, "barbe": 0, "cheveux": 8, "haut": 1, "sac": 0}, "butin": {"tissu": [1, 2]}},
	"gonfle": {"nom": "Gonflé", "modele": "personnages/worker", "hauteur": 1.8, "largeur": 1.35, "eclate": 3.4, "pv": 110, "degats": 12, "vitesse": 1.0, "course": 2.0, "cadence": 1.7, "infection": 10, "peau": Color(0.56, 0.58, 0.30), "habits": Color(0.34, 0.30, 0.20), "butin": {"tissu": [0, 2], "champignon": [0, 2]}},
	"cracheur": {"nom": "Cracheur", "modele": "personnages/worker", "hauteur": 1.85, "largeur": 0.92, "crache": 14.0, "pv": 50, "degats": 8, "vitesse": 1.4, "course": 2.4, "cadence": 1.4, "infection": 9, "peau": Color(0.34, 0.50, 0.24), "habits": Color(0.18, 0.22, 0.14), "butin": {"tissu": [0, 1], "fleur": [0, 2]}},
	"blinde": {"nom": "Cuirassé", "modele": "personnages/adventurer", "hauteur": 1.88, "largeur": 1.12, "armure": 12.0, "pv": 100, "degats": 14, "vitesse": 1.3, "course": 2.6, "cadence": 1.6, "infection": 6, "peau": Color(0.44, 0.48, 0.42), "habits": Color(0.12, 0.13, 0.15), "look": {"haut": 1, "coiffure": 0, "sac": 0}, "butin": {"ferraille": [1, 4], "balle_pistolet": [0, 6]}},
	# Un par milieu : neige, marais, désert
	"gele": {"nom": "Gelé", "modele": "personnages/adventurer", "hauteur": 1.82, "froid": 12.0, "pv": 85, "degats": 11, "vitesse": 1.2, "course": 2.3, "cadence": 1.6, "infection": 5, "peau": Color(0.55, 0.72, 0.86), "habits": Color(0.55, 0.64, 0.74), "lueur": Color(0.55, 0.85, 1.0), "look": {"haut": 1, "coiffure": 7}, "butin": {"tissu": [0, 2], "cuir": [0, 1]}},
	"noye": {"nom": "Noyé", "modele": "personnages/worker", "hauteur": 1.8, "largeur": 1.1, "pv": 75, "degats": 9, "vitesse": 1.3, "course": 2.6, "cadence": 1.4, "infection": 14, "peau": Color(0.36, 0.52, 0.48), "habits": Color(0.12, 0.20, 0.15), "butin": {"fibre": [1, 3], "tissu": [0, 1]}},
	"desseche": {"nom": "Desséché", "modele": "personnages/adventurer", "hauteur": 1.85, "largeur": 0.78, "pv": 45, "degats": 8, "vitesse": 1.7, "course": 3.9, "cadence": 1.1, "infection": 5, "peau": Color(0.46, 0.32, 0.20), "habits": Color(0.66, 0.54, 0.36), "look": {"haut": 0, "coiffure": 0, "barbe": 0, "sac": 0}, "butin": {"tissu": [1, 3]}},
	"brute": {"nom": "Brute", "modele": "personnages/worker", "hauteur": 2.6, "largeur": 1.35, "pv": 240, "degats": 26, "vitesse": 1.3, "course": 3.2, "cadence": 2.0, "infection": 12, "peau": Color(0.38, 0.42, 0.44), "habits": Color(0.16, 0.14, 0.18), "butin": {"ferraille": [2, 4], "tissu": [1, 2], "cartouche": [0, 3]}},
	# Monstres des grottes : tresor = arme unique dans leur coffre, renforts = ceux qu'ils appellent
	"matriarche": {"nom": "La Matriarche", "boss": true, "modele": "personnages/hooded_adventurer", "hauteur": 3.1, "largeur": 1.25, "pv": 900, "degats": 26, "vitesse": 1.6, "course": 4.3, "cadence": 1.4, "infection": 10, "peau": Color(0.50, 0.42, 0.50), "habits": Color(0.20, 0.07, 0.16), "lueur": Color(0.8, 0.2, 0.9), "tresor": "faux", "renforts": "coureur", "butin": {"cuir": [4, 8], "tissu": [4, 8], "antidote": [1, 3]}},
	"roi_gele": {"nom": "Le Roi Gelé", "boss": true, "modele": "personnages/worker", "hauteur": 3.5, "largeur": 1.4, "pv": 1200, "degats": 32, "vitesse": 1.3, "course": 3.5, "cadence": 1.9, "infection": 8, "peau": Color(0.45, 0.66, 0.85), "habits": Color(0.10, 0.18, 0.32), "lueur": Color(0.3, 0.7, 1.0), "tresor": "hallebarde", "renforts": "rodeur", "butin": {"lingot_fer": [4, 8], "cuir": [4, 8], "antidote": [1, 3]}},
	"ecorcheur": {"nom": "L'Écorcheur", "boss": true, "modele": "personnages/worker", "hauteur": 3.2, "largeur": 1.5, "pv": 1050, "degats": 36, "vitesse": 1.5, "course": 4.0, "cadence": 1.8, "infection": 10, "peau": Color(0.62, 0.24, 0.16), "habits": Color(0.30, 0.16, 0.08), "lueur": Color(1.0, 0.45, 0.1), "tresor": "hache_ecorcheur", "renforts": "coureur", "butin": {"cuir": [6, 12], "cartouche": [6, 12], "antidote": [1, 3]}},
	"noyeur": {"nom": "Le Noyeur", "boss": true, "modele": "personnages/hooded_adventurer", "hauteur": 3.3, "largeur": 1.45, "pv": 950, "degats": 28, "vitesse": 1.4, "course": 3.9, "cadence": 1.5, "infection": 18, "peau": Color(0.28, 0.42, 0.26), "habits": Color(0.10, 0.14, 0.08), "lueur": Color(0.4, 1.0, 0.3), "tresor": "lame_noyee", "renforts": "rodeur", "butin": {"fleur": [4, 8], "champignon": [4, 8], "antidote": [2, 4]}},
	"contremaitre": {"nom": "Le Contremaître", "boss": true, "modele": "personnages/worker", "hauteur": 3.4, "largeur": 1.6, "pv": 1400, "degats": 38, "vitesse": 1.2, "course": 3.3, "cadence": 2.0, "infection": 10, "peau": Color(0.40, 0.42, 0.44), "habits": Color(0.55, 0.32, 0.05), "lueur": Color(1.0, 0.8, 0.2), "tresor": "masse_chantier", "renforts": "rodeur", "butin": {"ferraille": [10, 20], "lingot_fer": [4, 8], "antidote": [1, 3]}},
	# Blobs ennemis : ils ne vivent que là où on les pose. Le feu les dévore, le reste s'y enfonce.
	# blob : yeux, antennes, large, et ce que Labo.meurtrir y ajoute (sang, tumeurs, membres, pointes, couronne)
	"blob_zombie": {"nom": "Blob zombie", "blob": {"yeux": 1, "antennes": 1, "sang": 7, "tumeurs": 2}, "hauteur": 1.15, "pv": 70, "degats": 10, "vitesse": 1.4, "course": 3.9, "cadence": 1.2, "infection": 12, "peau": Color(0.34, 0.40, 0.27), "butin": {"tissu": [0, 1], "champignon": [0, 2]}},
	"blob_moyen": {"nom": "Blob moyen", "blob": {"yeux": 2, "antennes": 0, "large": 1.1, "sang": 5}, "hauteur": 1.8, "largeur": 1.1, "pv": 150, "degats": 16, "vitesse": 1.4, "course": 3.4, "cadence": 1.4, "infection": 8, "peau": Color(0.42, 0.20, 0.22), "butin": {"cuir": [0, 2], "champignon": [0, 2]}},
	"blob_gros": {"nom": "Gros blob", "blob": {"yeux": 1, "antennes": 0, "large": 1.45, "lourd": true, "sang": 9, "tumeurs": 5}, "hauteur": 2.7, "largeur": 1.7, "pv": 380, "degats": 30, "vitesse": 1.1, "course": 2.7, "cadence": 2.0, "infection": 10, "peau": Color(0.24, 0.27, 0.34), "butin": {"cuir": [1, 3], "antidote": [0, 1]}},
	"blob_malforme": {"nom": "Blob malformé", "blob": {"yeux": 3, "antennes": 2, "sang": 6, "tumeurs": 9, "membres": 4}, "hauteur": 1.6, "crache": 13.0, "pv": 110, "degats": 12, "vitesse": 1.2, "course": 2.9, "cadence": 1.3, "infection": 14, "peau": Color(0.52, 0.42, 0.34), "butin": {"fleur": [0, 2], "champignon": [0, 3]}},
	"blob_ecorche": {"nom": "Blob écorché", "blob": {"yeux": 2, "antennes": 0, "large": 0.8, "sang": 14, "membres": 2}, "hauteur": 1.4, "pv": 60, "degats": 14, "vitesse": 2.0, "course": 5.0, "cadence": 1.0, "infection": 9, "peau": Color(0.50, 0.09, 0.09), "butin": {"cuir": [0, 1]}},
	"sujet_zero": {"nom": "Le Sujet Zéro", "boss": true, "blob": {"yeux": 3, "antennes": 2, "large": 1.15, "sang": 14, "tumeurs": 14, "membres": 6}, "hauteur": 4.0, "largeur": 2.0, "crache": 15.0, "pv": 1500, "degats": 34, "vitesse": 1.4, "course": 3.8, "cadence": 1.6, "infection": 14, "peau": Color(0.46, 0.50, 0.30), "lueur": Color(0.6, 1.0, 0.3), "tresor": "lance_flammes", "renforts": "blob_malforme", "butin": {"mecanisme": [3, 6], "antidote": [2, 4]}},
	"pondeuse": {"nom": "La Pondeuse", "boss": true, "blob": {"yeux": 1, "antennes": 0, "large": 1.7, "lourd": true, "sang": 10, "tumeurs": 26}, "hauteur": 4.4, "largeur": 2.8, "pv": 2000, "degats": 38, "vitesse": 0.9, "course": 2.4, "cadence": 2.1, "infection": 18, "peau": Color(0.55, 0.30, 0.42), "lueur": Color(1.0, 0.35, 0.6), "tresor": "lance_flammes", "renforts": "blob_zombie", "butin": {"mecanisme": [3, 6], "antidote": [2, 4]}},
	"grand_blob": {"nom": "Le Grand Blob", "boss": true, "blob": {"yeux": 1, "antennes": 2, "large": 1.3, "couronne": true, "pointes": 10, "sang": 6}, "hauteur": 6.0, "largeur": 3.2, "pv": 4500, "degats": 48, "vitesse": 1.4, "course": 3.6, "cadence": 1.8, "infection": 12, "peau": Color(0.13, 0.09, 0.17), "lueur": Color(0.75, 0.25, 1.0), "tresor": "lance_flammes", "renforts": "blob_gros", "butin": {"mecanisme": [8, 14], "antidote": [4, 6]}},
}

# Qui rôde dehors : [poids, premier jour, milieu où il vit ("" = partout)]
const APPARITIONS := {
	"rodeur": [42, 1, ""], "coureur": [15, 1, ""], "rampant": [10, 1, ""], "hurleur": [7, 1, ""], "gonfle": [8, 1, ""], "cracheur": [8, 2, ""],
	"blinde": [5, 2, ""], "brute": [5, 3, ""], "gele": [40, 1, "neige"], "noye": [40, 1, "marais"], "desseche": [40, 1, "desert"],
}

# regime : ce qu'il mange (REGIMES) ; espece : avec qui il se reproduit ; petits : taille d'une portée
# produit : ce qu'il donne chaque jour dans un enclos s'il est nourri ; haut et carrure en mètres (1,4 et 0,4 par défaut)
# nombre : combien en vivent sur la petite île. Sur la grande carte, voir Monde.FAUNE
const ANIMAUX := {
	"chien": {"nom": "Chien", "modeles": ["animaux/husky", "animaux/shiba"], "longueurs": [1.35, 1.1], "pv": 80, "degats": 13, "vitesse": 2.0, "course": 6.9, "cadence": 0.95, "caractere": "familier", "vue": 18.0, "travail": ["branche", "caillou"], "butin": {}, "regime": "viande", "espece": "chien", "petits": [1, 3], "produit": {"viande_crue": [1, 2]}, "nombre": 6},
	"loup": {"nom": "Loup", "modele": "animaux/wolf", "longueur": 1.7, "pv": 70, "degats": 12, "vitesse": 2.0, "course": 6.4, "cadence": 1.1, "caractere": "agressif", "vue": 13.0, "travail": ["branche", "caillou"], "butin": {"viande_crue": [1, 2], "cuir": [1, 2]}, "regime": "viande", "espece": "loup", "petits": [1, 2], "produit": {"viande_crue": [1, 2], "cuir": [0, 1]}, "nombre": 12},
	"cerf": {"nom": "Cerf", "modele": "animaux/stag", "longueur": 2.1, "haut": 2.2, "pv": 80, "degats": 9, "vitesse": 1.6, "course": 7.0, "cadence": 1.4, "caractere": "craintif", "vue": 14.0, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [3, 4], "cuir": [2, 3]}, "regime": "plantes", "espece": "cerf", "sexe": "m", "petits": [1, 1], "produit": {"ramure": [1, 1]}, "nombre": 12},
	"biche": {"nom": "Biche", "modele": "animaux/deer", "longueur": 1.8, "pv": 50, "degats": 5, "vitesse": 1.6, "course": 7.2, "cadence": 1.6, "caractere": "craintif", "vue": 15.0, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [2, 3], "cuir": [1, 2]}, "regime": "plantes", "espece": "cerf", "sexe": "f", "petits": [1, 1], "produit": {"lait": [1, 3]}, "nombre": 12},
	"renard": {"nom": "Renard", "modele": "animaux/renard", "longueur": 1.15, "haut": 0.6, "carrure": 0.3, "pv": 45, "degats": 8, "vitesse": 1.8, "course": 7.2, "cadence": 0.9, "caractere": "craintif", "vue": 12.0, "travail": ["branche", "caillou"], "butin": {"viande_crue": [1, 1], "cuir": [1, 1]}, "regime": "tout", "espece": "renard", "petits": [2, 4], "produit": {"cuir": [0, 1]}, "nombre": 4},
	"sanglier": {"nom": "Sanglier", "modele": "animaux/sanglier", "longueur": 1.6, "haut": 1.2, "carrure": 0.45, "pv": 120, "degats": 15, "vitesse": 1.7, "course": 6.2, "cadence": 1.3, "caractere": "agressif", "vue": 9.0, "travail": ["champignon", "buisson"], "butin": {"viande_crue": [3, 5], "cuir": [1, 2]}, "regime": "tout", "espece": "sanglier", "petits": [2, 4], "produit": {"viande_crue": [1, 3]}, "nombre": 6},
	"puma": {"nom": "Puma", "modele": "animaux/puma", "longueur": 2.1, "haut": 1.0, "carrure": 0.4, "pv": 95, "degats": 17, "vitesse": 1.9, "course": 7.1, "cadence": 1.0, "caractere": "agressif", "vue": 14.0, "travail": ["branche", "caillou"], "butin": {"viande_crue": [1, 2], "cuir": [2, 3]}, "regime": "viande", "espece": "puma", "petits": [1, 3], "produit": {"viande_crue": [1, 2], "cuir": [0, 1]}, "nombre": 2},
	"panthere": {"nom": "Panthère noire", "modele": "animaux/panthere", "longueur": 2.1, "haut": 1.0, "carrure": 0.4, "pv": 100, "degats": 19, "vitesse": 1.9, "course": 7.2, "cadence": 1.0, "caractere": "agressif", "vue": 13.0, "travail": ["branche", "caillou"], "butin": {"viande_crue": [1, 2], "cuir": [2, 3]}, "regime": "viande", "espece": "panthere", "petits": [1, 2], "produit": {"viande_crue": [1, 2], "cuir": [0, 1]}, "nombre": 1},
	"tigre": {"nom": "Tigre", "modele": "animaux/tigre", "longueur": 2.7, "haut": 1.25, "carrure": 0.5, "pv": 170, "degats": 25, "vitesse": 2.0, "course": 7.0, "cadence": 1.2, "caractere": "agressif", "vue": 15.0, "travail": ["branche", "caillou"], "butin": {"viande_crue": [3, 4], "cuir": [3, 4]}, "regime": "viande", "espece": "tigre", "petits": [1, 3], "produit": {"viande_crue": [1, 3], "cuir": [0, 1]}, "nombre": 1},
	"ours": {"nom": "Ours brun", "modele": "animaux/ours", "longueur": 2.2, "haut": 1.3, "carrure": 0.6, "pv": 240, "degats": 28, "vitesse": 1.8, "course": 6.1, "cadence": 1.7, "caractere": "agressif", "vue": 12.0, "travail": ["branche", "buisson"], "butin": {"viande_crue": [4, 6], "cuir": [3, 4]}, "regime": "tout", "espece": "ours", "petits": [1, 2], "produit": {"viande_crue": [1, 2], "cuir": [1, 1]}, "nombre": 2},
	"ours_blanc": {"nom": "Ours polaire", "modele": "animaux/ours_blanc", "longueur": 2.5, "haut": 1.5, "carrure": 0.65, "pv": 280, "degats": 31, "vitesse": 1.9, "course": 6.2, "cadence": 1.7, "caractere": "agressif", "vue": 14.0, "travail": ["branche", "caillou"], "butin": {"viande_crue": [4, 6], "cuir": [3, 5]}, "regime": "viande", "espece": "ours_blanc", "petits": [1, 2], "produit": {"viande_crue": [1, 2], "cuir": [1, 1]}, "nombre": 0},
	"cheval": {"nom": "Cheval", "modeles": ["animaux/cheval", "animaux/cheval_blanc"], "longueurs": [2.45, 2.45], "haut": 2.1, "carrure": 0.45, "pv": 140, "degats": 14, "vitesse": 1.8, "course": 8.4, "cadence": 1.6, "caractere": "craintif", "vue": 15.0, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [4, 5], "cuir": [2, 3]}, "regime": "plantes", "espece": "cheval", "petits": [1, 1], "produit": {"fibre": [2, 4]}, "nombre": 4},
	"ane": {"nom": "Âne", "modele": "animaux/ane", "longueur": 1.9, "haut": 1.6, "carrure": 0.4, "pv": 110, "degats": 11, "vitesse": 1.6, "course": 6.6, "cadence": 1.5, "caractere": "craintif", "vue": 10.0, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [3, 4], "cuir": [2, 2]}, "regime": "plantes", "espece": "ane", "petits": [1, 1], "produit": {"fibre": [2, 3]}, "nombre": 2},
	"vache": {"nom": "Vache", "modele": "animaux/vache", "longueur": 2.4, "haut": 1.4, "carrure": 0.55, "pv": 150, "degats": 8, "vitesse": 1.2, "course": 5.4, "cadence": 1.8, "caractere": "craintif", "vue": 8.0, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [5, 7], "cuir": [3, 4]}, "regime": "plantes", "espece": "vache", "sexe": "f", "petits": [1, 1], "produit": {"lait": [2, 4]}, "nombre": 4},
	"taureau": {"nom": "Taureau", "modele": "animaux/taureau", "longueur": 2.6, "haut": 1.5, "carrure": 0.6, "pv": 210, "degats": 22, "vitesse": 1.4, "course": 6.3, "cadence": 1.6, "caractere": "agressif", "vue": 7.0, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [5, 8], "cuir": [3, 5]}, "regime": "plantes", "espece": "vache", "sexe": "m", "petits": [1, 1], "produit": {"cuir": [1, 1]}, "nombre": 1},
	"alpaga": {"nom": "Alpaga", "modele": "animaux/alpaga", "longueur": 1.5, "haut": 1.9, "carrure": 0.4, "pv": 85, "degats": 7, "vitesse": 1.5, "course": 6.6, "cadence": 1.5, "caractere": "craintif", "vue": 12.0, "travail": ["buisson", "herbe"], "butin": {"viande_crue": [2, 3], "cuir": [1, 2]}, "regime": "plantes", "espece": "alpaga", "petits": [1, 1], "produit": {"tissu": [1, 1]}, "nombre": 2},
}
const REGIMES := {"viande": ["viande_crue", "viande_cuite"], "plantes": ["baies", "champignon", "fibre", "fleur", "legumes", "ble", "mais", "citrouille", "pain"],
	"tout": ["viande_crue", "viande_cuite", "baies", "champignon", "legumes", "ble", "mais", "citrouille", "pain"]}
const ORDRES_ANIMAL := {"suivre": "Suivre", "rester": "Rester", "base": "Base", "travailler": "Récolter", "elevage": "Enclos"}
const ATTITUDES := {"defendre": ["Défensif", "Il te défend et mord ce qui s'approche"], "agressif": ["Agressif", "Il attaque tout ennemi en vue"], "passif": ["Passif", "Il n'attaque que si tu le lui demandes"]}
const NOMS_ANIMAUX := ["Rex", "Nova", "Cendre", "Brume", "Oslo", "Pixel", "Vega", "Rouille", "Tonnerre", "Mousse", "Fjord", "Écho", "Sirius", "Noisette", "Orage", "Luna", "Bandit", "Givre", "Ronce", "Kaya", "Tempête", "Biscuit", "Ombre", "Azur", "Fauve", "Plume", "Titan", "Miette"]

# Corvées que l'on confie à un blob. sources : ressources naturelles qu'il récolte
const METIERS := {
	"bois": {"nom": "Bûcheron", "desc": "coupe les arbres", "sources": ["arbre", "arbre_mort", "cactus"]},
	"mine": {"nom": "Mineur", "desc": "casse les rochers et le minerai", "sources": ["rocher", "filon_fer", "gravats"]},
	"cueillette": {"nom": "Cueilleur", "desc": "ramasse baies, fibre, fleurs, branches", "sources": ["buisson", "herbe", "champignon", "fleur", "branche", "caillou"]},
	"atelier": {"nom": "Atelier", "desc": "scie, fond et cuit ce qu'il y a dans les coffres"},
	"jardin": {"nom": "Jardinier", "desc": "sème, arrose et récolte les potagers"},
	"elevage": {"nom": "Éleveur", "desc": "remplit les mangeoires et soigne les animaux avec ce qu'il y a dans les coffres"},
	"entretien": {"nom": "Entretien", "desc": "ramasse les sacs oubliés et répare les murs avec du bois"},
	"blober": {"nom": "Blober", "desc": "flâne en ville, maquillé, et rapporte des éclats. Ce que c'est, blober ? Personne ne sait"},
	"tout": {"nom": "Tout faire", "desc": "fait lui-même la corvée la plus utile : bêtes, potagers, réparations, atelier, puis récolte"},
}
# Ce qu'un blob d'atelier fabrique, et la quantité en réserve à partir de laquelle il s'arrête
const CORVEES_ATELIER := {"viande_cuite": 20, "pain": 20, "eau_propre": 8, "lingot_fer": 40, "planche": 40}

# --- Commerce ---
const MONNAIE := "éclats"        # éclats de vaisseau : ils brillent dans le noir, impossible à imiter
const ARGENT_DEPART := 50
const VALEUR_BLOB := 220.0
const VALEUR_NIVEAU := 60.0
# Valeur de base de chaque objet. Le prix réel dépend de ce qu'il reste sur l'étal.
const VALEURS := {
	"bois": 5, "branche": 2, "pierre": 4, "fibre": 3, "minerai_fer": 9, "lingot_fer": 28, "minerai_cuivre": 8, "lingot_cuivre": 30, "planche": 4, "corde": 11, "tissu": 20, "cuir": 22, "ferraille": 14,
	"lait": 24, "flageolets": 14, "biere": 9, "gnole": 26, "ramure": 45, "epieu": 130,
	"baies": 3, "champignon": 5, "fleur": 7, "viande_crue": 10, "viande_cuite": 17, "soupe": 38, "gourde_vide": 36, "eau_sale": 37, "eau_propre": 45, "bandage": 32, "antidote": 60,
	"hache_pierre": 28, "pioche_pierre": 32, "hache_fer": 115, "pioche_fer": 140, "torche": 15,
	"legumes": 4, "pain": 11, "ble": 3, "mais": 4, "citrouille": 7,
	"graines_legumes": 6, "graines_ble": 6, "graines_mais": 8, "graines_citrouille": 10,
	"massue": 70, "lance": 35, "machette": 165, "faux": 420, "hallebarde": 460, "hache_ecorcheur": 480, "lame_noyee": 440, "masse_chantier": 460, "arc": 48, "fusil": 620, "fleche": 3, "cartouche": 13,
	"poing_americain": 60, "couteau": 62, "poele": 62, "tuyau": 62, "batte": 45, "batte_barbelee": 120, "pied_de_biche": 88, "pelle": 70, "fourche": 72, "matraque_electrique": 210, "sabre": 180, "epee": 205, "rapiere": 175, "katana": 350, "masse": 185, "hache_guerre": 290, "espadon": 345, "tronconneuse": 540, "fronde": 36, "arc_long": 110, "arbalete_poing": 100, "arbalete": 185, "pistolet": 350, "pistolet_silencieux": 480, "revolver": 440, "canon_scie": 300, "fusil_double": 390, "mitraillette": 720, "fusil_assaut": 1050, "carabine": 560, "fusil_precision": 1250, "mitrailleuse": 1900, "lance_flammes": 880, "lance_grenades": 980, "lance_roquettes": 1600, "couteau_lancer": 11, "tomahawk": 22, "javelot": 14, "grenade": 62, "bombe_tuyau": 60, "molotov": 20, "fumigene": 20, "leurre": 45, "mine": 105, "fleche_feu": 8, "fleche_explosive": 14, "carreau": 4, "balle_pistolet": 3, "balle_fusil": 4, "obus": 36, "roquette": 170, "poudre": 5, "mecanisme": 78,
	"bonnet": 44, "veste_matelassee": 145, "mitaines": 28, "pantalon_matelasse": 100, "bottes_fourrees": 68,
	"casque_cuir": 85, "veste_cuir": 190, "gants_cuir": 48, "jambieres_cuir": 132, "bottes_cuir": 85,
	"casque_fer": 145, "gantelets_fer": 108, "jambieres_fer": 180, "bottes_fer": 132,
	"manteau": 155, "armure": 250, "collier": 65, "essence": 42, "trousse_outils": 95, "pieces_moteur": 110,
}

# --- Véhicules ---
# genre : deux_roues, voiture, avion, helico. vitesse en m/s ; hors_route : part de la vitesse gardée dans l'herbe
# reservoir et conso en litres (par km), conso_h : litres par minute moteur tournant ; bruit : distance où les zombies l'entendent
# boite : carrosserie qui se cogne, garde : hauteur sous elle ; essieux : [avant, arrière] ; voie : écart des roues
# places : postures sur un véhicule ouvert, en mètres depuis le sol sous son milieu (x à gauche, z devant)
const LITRES_JERRICAN := 10.0
const VEHICULES := {
	"velo": {"nom": "Vélo", "genre": "deux_roues", "vitesse": 6.5, "sprint": 9.5, "accel": 3.2, "frein": 9.0, "hors_route": 0.75, "adherence": 7.0, "braque": 0.65, "reservoir": 0.0, "conso": 0.0, "pv": 120.0, "masse": 0.15, "bruit": 0.0, "coffre": 4, "coffre_devant": true, "camera": 4.0,
		"boite": Vector3(0.4, 0.75, 1.5), "garde": 0.4, "essieux": [0.51, -0.51], "voie": 0.0, "rayon": 0.35, "couleurs": [Color(0.10, 0.22, 0.38), Color(0.36, 0.08, 0.06), Color(0.10, 0.26, 0.16)],
		"places": [{"bassin": Vector3(0, 0.97, -0.33), "dos": 0.85, "mains": Vector3(0.26, 0.88, 0.46), "pieds": Vector3(0.12, 0.40, -0.05)}]},
	"scooter": {"nom": "Scooter", "genre": "deux_roues", "vitesse": 14.0, "accel": 4.5, "frein": 11.0, "hors_route": 0.55, "adherence": 7.0, "braque": 0.6, "reservoir": 5.0, "conso": 1.2, "pv": 160.0, "masse": 0.4, "bruit": 38.0, "coffre": 6, "camera": 4.4,
		"boite": Vector3(0.55, 0.75, 1.6), "garde": 0.4, "essieux": [0.68, -0.63], "voie": 0.0, "rayon": 0.235, "phares": [Vector3(0, 1.04, 0.78)], "couleurs": [Color(0.22, 0.44, 0.42), Color(0.50, 0.42, 0.28), Color(0.42, 0.10, 0.08)],
		"places": [{"bassin": Vector3(0, 0.78, -0.22), "dos": 0.16, "mains": Vector3(0.28, 1.05, 0.48), "pieds": Vector3(0.12, 0.50, 0.20)}, {"bassin": Vector3(0, 0.80, -0.60), "dos": 0.10, "mains": Vector3(0.19, 1.05, -0.24), "pieds": Vector3(0.24, 0.42, -0.24)}]},
	"moto": {"nom": "Moto", "genre": "deux_roues", "vitesse": 25.0, "accel": 8.0, "frein": 13.0, "hors_route": 0.8, "adherence": 6.0, "braque": 0.55, "reservoir": 10.0, "conso": 1.8, "pv": 200.0, "masse": 0.6, "bruit": 60.0, "coffre": 0, "camera": 4.8,
		"boite": Vector3(0.55, 0.8, 1.9), "garde": 0.45, "essieux": [0.73, -0.75], "voie": 0.0, "rayon": 0.36, "phares": [Vector3(0, 1.10, 0.55)], "couleurs": [Color(0.55, 0.28, 0.03), Color(0.12, 0.20, 0.12), Color(0.45, 0.06, 0.05)],
		"places": [{"bassin": Vector3(0, 0.97, -0.24), "dos": 0.34, "mains": Vector3(0.40, 1.27, 0.21), "pieds": Vector3(0.18, 0.60, -0.08)}, {"bassin": Vector3(0, 1.00, -0.58), "dos": 0.22, "mains": Vector3(0.19, 1.20, -0.20), "pieds": Vector3(0.22, 0.66, -0.36)}]},
	"voiture": {"nom": "Voiture", "genre": "voiture", "ferme": true, "nb_places": 4, "vitesse": 27.0, "accel": 6.5, "frein": 14.0, "hors_route": 0.55, "adherence": 6.5, "braque": 0.55, "reservoir": 35.0, "conso": 2.5, "pv": 400.0, "masse": 1.2, "bruit": 45.0, "coffre": 16, "camera": 6.4,
		"boite": Vector3(1.8, 1.05, 3.9), "garde": 0.42, "essieux": [1.30, -1.30], "voie": 1.52, "rayon": 0.32, "phares": [Vector3(0.62, 0.77, 2.05), Vector3(-0.62, 0.77, 2.05)], "couleurs": [Color(0.36, 0.07, 0.06), Color(0.12, 0.20, 0.30), Color(0.38, 0.36, 0.30), Color(0.13, 0.22, 0.14)]},
	"pickup": {"nom": "Pick-up", "genre": "voiture", "ferme": true, "nb_places": 4, "vitesse": 23.0, "accel": 5.5, "frein": 13.0, "hors_route": 0.8, "adherence": 6.0, "braque": 0.5, "reservoir": 50.0, "conso": 3.2, "pv": 550.0, "masse": 1.7, "bruit": 52.0, "coffre": 24, "camera": 7.6,
		"boite": Vector3(2.0, 1.3, 5.4), "garde": 0.58, "essieux": [1.80, -1.80], "voie": 1.62, "rayon": 0.42, "phares": [Vector3(0.82, 0.99, 2.8), Vector3(-0.82, 0.99, 2.8)], "couleurs": [Color(0.30, 0.31, 0.31), Color(0.33, 0.18, 0.08), Color(0.10, 0.15, 0.22)]},
	"avion": {"nom": "Avion", "genre": "avion", "ferme": true, "nb_places": 4, "vitesse": 46.0, "decollage": 19.0, "accel": 7.5, "frein": 8.0, "hors_route": 0.9, "adherence": 6.0, "braque": 0.5, "reservoir": 60.0, "conso": 4.0, "conso_h": 0.5, "pv": 300.0, "masse": 1.6, "bruit": 95.0, "coffre": 12, "camera": 13.0,
		"boite": Vector3(1.4, 1.7, 7.6), "garde": 0.75, "ailes": Vector3(10.8, 0.3, 1.6), "ailes_ou": Vector3(0, 2.55, 1.65), "essieux": [3.5, 1.35], "voie": 2.5, "rayon": 0.22, "phares": [Vector3(0, 0.95, 4.0)], "couleurs": [Color(0.42, 0.06, 0.06), Color(0.06, 0.16, 0.34)]},
	"helico": {"nom": "Hélicoptère", "genre": "helico", "ferme": true, "nb_places": 4, "vitesse": 30.0, "accel": 6.0, "frein": 6.0, "hors_route": 1.0, "adherence": 6.0, "braque": 0.5, "reservoir": 60.0, "conso": 4.0, "conso_h": 2.0, "pv": 320.0, "masse": 1.6, "bruit": 100.0, "coffre": 12, "camera": 13.0,
		"boite": Vector3(1.7, 2.0, 5.0), "boite_z": 2.6, "garde": 0.6, "queue": true, "essieux": [4.6, 1.8], "voie": 2.2, "rayon": 0.2, "phares": [Vector3(0, 0.85, 5.2)], "couleurs": [Color(0.42, 0.07, 0.06), Color(0.16, 0.22, 0.12), Color(0.45, 0.34, 0.06)]},
}

# Ce qu'il faut pour construire un véhicule au garage. Réparer en demande une petite part.
const COUT_VEHICULES := {
	"velo": {"ferraille": 6, "lingot_fer": 2, "cuir": 1},
	"scooter": {"pieces_moteur": 1, "ferraille": 14, "lingot_fer": 4, "cuir": 1},
	"moto": {"pieces_moteur": 2, "ferraille": 20, "lingot_fer": 8, "cuir": 2},
	"voiture": {"pieces_moteur": 4, "ferraille": 36, "lingot_fer": 12, "tissu": 4},
	"pickup": {"pieces_moteur": 5, "ferraille": 48, "lingot_fer": 16, "tissu": 4},
	"avion": {"pieces_moteur": 7, "ferraille": 45, "lingot_fer": 22, "tissu": 12, "planche": 12},
	"helico": {"pieces_moteur": 9, "ferraille": 60, "lingot_fer": 30, "tissu": 6},
}

# Pots de peinture du garage
const PEINTURES := [["Rouge", Color(0.45, 0.05, 0.04)], ["Orange", Color(0.62, 0.22, 0.03)], ["Jaune", Color(0.64, 0.46, 0.05)], ["Kaki", Color(0.17, 0.20, 0.08)], ["Vert", Color(0.05, 0.27, 0.10)],
	["Turquoise", Color(0.09, 0.37, 0.35)], ["Bleu nuit", Color(0.04, 0.12, 0.34)], ["Bleu ciel", Color(0.22, 0.43, 0.60)], ["Violet", Color(0.24, 0.08, 0.36)], ["Rose", Color(0.68, 0.24, 0.38)],
	["Blanc", Color(0.74, 0.74, 0.70)], ["Gris", Color(0.28, 0.29, 0.30)], ["Noir", Color(0.03, 0.03, 0.035)], ["Sable", Color(0.50, 0.42, 0.28)]]

const COMPETENCES := {
	"endurance": {"nom": "Endurance", "desc": "Monte en courant. Plus de souffle et un peu plus de vitesse."},
	"mains": {"nom": "Combat à main nue", "desc": "Monte en frappant sans arme. Coups de poing bien plus forts."},
	"force": {"nom": "Combat au corps à corps", "desc": "Monte en frappant avec une arme ou un outil. Plus de dégâts."},
	"tir": {"nom": "Combat à distance", "desc": "Monte en touchant avec un arc, une arme à feu ou une arme de jet. Plus de dégâts et de précision."},
	"resistance": {"nom": "Résistance", "desc": "Monte en encaissant. Moins de dégâts reçus et plus de vie."},
	"recolte": {"nom": "Récolte", "desc": "Monte en coupant et minant. Plus rapide."},
	"artisanat": {"nom": "Artisanat", "desc": "Monte en fabriquant et construisant. Chances d'économiser des matériaux."},
	"dressage": {"nom": "Dressage", "desc": "Monte en apprivoisant. Les prochains animaux sont plus forts dès le départ."},
	"discretion": {"nom": "Discrétion", "desc": "Monte en marchant accroupi près des ennemis. Moins repérable."},
	"assommage": {"nom": "Assommage", "desc": "Monte en assommant par derrière, accroupi. Plus de chances de réussir."},
	"crochetage": {"nom": "Crochetage", "desc": "Monte en crochetant cages, cellules et coffres. Plus rapide, plus sûr et moins bruyant."},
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
	{"titre": "Vendre des marchandises à un marchand, au village ou en ville", "evt": "vendre", "cible": "", "nb": 100},
	{"titre": "Acheter un blob : chaque ville et chaque village a sa boutique", "evt": "acheter_blob", "cible": "", "nb": 1},
	{"titre": "Donner un métier à ton blob, près d'un coffre ({interagir})", "evt": "employer", "cible": "", "nb": 1},
	{"titre": "Passer une nuit dans une auberge : chaque ville et chaque village a la sienne", "evt": "auberge", "cible": "", "nb": 1},
	{"titre": "Apprivoiser un chien errant, près du village ou des ruines", "evt": "apprivoiser", "cible": "chien", "nb": 1},
	{"titre": "Construire un élevage ({menu}, Construction)", "evt": "construire", "cible": "elevage", "nb": 1},
	{"titre": "Faire naître un petit : un mâle et une femelle nourris à l'élevage", "evt": "naissance", "cible": "", "nb": 1},
	{"titre": "Faire un don à une faction : vois Sacha, le messager du village", "evt": "donner", "cible": "", "nb": 100},
	{"titre": "Devenir maître d'une ville : achète-la à sa mairie, prends-la ou fonde la tienne", "evt": "gouverner", "cible": "", "nb": 1},
	{"titre": "Fouiller une épave de voiture pour trouver de l'essence (maintenir {interagir})", "evt": "siphonner", "cible": "", "nb": 1},
	{"titre": "Trouver un véhicule et le conduire", "evt": "conduire", "cible": "", "nb": 1},
	{"titre": "Décoller en avion ou en hélicoptère (il y en a sur les aérodromes)", "evt": "voler", "cible": "", "nb": 1},
	{"titre": "Bâtir dans ta ville ({menu}, Construction, Ville)", "evt": "batir_ville", "cible": "", "nb": 1},
	{"titre": "Aider un survivant perdu : ils se cachent dans les hameaux en ruine", "evt": "aider", "cible": "", "nb": 1},
	{"titre": "Construire un véhicule dans ton garage ({menu}, Construction)", "evt": "construire_vehicule", "cible": "", "nb": 1},
]

# Table de butin des caisses : [objet, min, max, poids]
const BUTIN_CAISSES := {
	"ruine": [["tissu", 1, 3, 5], ["ferraille", 1, 4, 6], ["corde", 1, 2, 3], ["bandage", 1, 1, 3], ["baies", 2, 4, 3], ["gourde_vide", 1, 1, 2], ["cartouche", 1, 3, 1], ["fleche", 3, 6, 2], ["essence", 1, 1, 3], ["trousse_outils", 1, 1, 1],
		["couteau", 1, 1, 1], ["tuyau", 1, 1, 1], ["batte", 1, 1, 1], ["poele", 1, 1, 1], ["balle_pistolet", 4, 10, 2], ["mecanisme", 1, 1, 1], ["leurre", 1, 1, 1], ["flageolets", 1, 2, 3]],
	"camp": [["ferraille", 3, 6, 6], ["lingot_fer", 1, 3, 4], ["cartouche", 2, 6, 4], ["bandage", 1, 2, 3], ["antidote", 1, 1, 3], ["cuir", 1, 3, 3], ["viande_crue", 1, 3, 2], ["essence", 1, 2, 3],
		["balle_pistolet", 6, 16, 4], ["balle_fusil", 5, 12, 3], ["mecanisme", 1, 2, 3], ["pied_de_biche", 1, 1, 1], ["batte_barbelee", 1, 1, 1], ["pistolet", 1, 1, 1], ["molotov", 1, 3, 2], ["grenade", 1, 2, 1], ["canon_scie", 1, 1, 1]],
	"ville": [["ferraille", 3, 7, 6], ["tissu", 2, 4, 4], ["lingot_fer", 1, 4, 3], ["cartouche", 2, 6, 4], ["bandage", 1, 3, 4], ["antidote", 1, 2, 3], ["corde", 1, 3, 2], ["fusil", 1, 1, 1], ["armure", 1, 1, 1], ["manteau", 1, 1, 1], ["casque_fer", 1, 1, 1], ["bottes_cuir", 1, 1, 1], ["essence", 1, 2, 4], ["trousse_outils", 1, 1, 2],
		["balle_pistolet", 8, 20, 5], ["balle_fusil", 6, 16, 4], ["mecanisme", 1, 3, 4], ["pistolet", 1, 1, 2], ["revolver", 1, 1, 1], ["mitraillette", 1, 1, 1], ["carabine", 1, 1, 1], ["katana", 1, 1, 1], ["matraque_electrique", 1, 1, 1], ["grenade", 1, 3, 2], ["fumigene", 1, 2, 2], ["obus", 1, 3, 1]],
	"hangar": [["essence", 2, 3, 6], ["trousse_outils", 1, 2, 4], ["ferraille", 3, 8, 4], ["lingot_fer", 1, 3, 2], ["corde", 1, 3, 2],
		["masse", 1, 1, 1], ["tronconneuse", 1, 1, 1], ["mecanisme", 1, 2, 2], ["roquette", 1, 1, 1], ["lance_flammes", 1, 1, 1]],
	# Beaux coffres : au fond des nids, chez le chef des pillards, dans les villages de zombies
	"nid": [["lingot_fer", 3, 7, 5], ["mecanisme", 2, 4, 5], ["antidote", 1, 3, 4], ["cartouche", 6, 14, 4], ["balle_fusil", 12, 30, 4], ["balle_pistolet", 15, 40, 4], ["grenade", 1, 3, 3], ["obus", 1, 3, 2], ["armure", 1, 1, 2], ["manteau", 1, 1, 1], ["casque_fer", 1, 1, 2], ["jambieres_fer", 1, 1, 2], ["trousse_outils", 1, 2, 2],
		["fusil", 1, 1, 2], ["fusil_double", 1, 1, 2], ["revolver", 1, 1, 2], ["mitraillette", 1, 1, 2], ["carabine", 1, 1, 2], ["katana", 1, 1, 2], ["hache_guerre", 1, 1, 1], ["pistolet_silencieux", 1, 1, 1], ["fusil_assaut", 1, 1, 1]],
	"chef": [["fusil", 1, 1, 1]],
}


## Usure qu'un objet supporte avant de disparaître ; 0 s'il ne s'use pas.
static func solidite(id: String) -> int:
	return SOLIDITE.get(id, SOLIDITE_ARME if OBJETS.get(id, {}).get("type", "") in ["arme", "tir"] else 0)


## Tout ce qu'une bête ou une autre peut manger.
func nourritures() -> Array:
	var r := []
	for l: Array in REGIMES.values():
		for o: String in l:
			if not o in r:
				r.append(o)
	return r


func nom_objet(id: String) -> String:
	return OBJETS[id]["nom"] if OBJETS.has(id) else id


func icone(id: String) -> Texture2D:
	var chemin := "res://assets/icones/%s.png" % id
	return load(chemin) if ResourceLoader.exists(chemin) else null


func xp_pour_niveau(niveau: int) -> float:
	return 20.0 * pow(niveau + 1, 1.45)


## L'image d'un onglet de fabrication ou de construction.
func icone_categorie(c: String) -> Texture2D:
	if IMAGES_CATEGORIES.has(c):
		return icone(IMAGES_CATEGORIES[c])
	for id: String in RECETTES:
		if RECETTES[id]["cat"] == c:
			return icone(id)
	return null
