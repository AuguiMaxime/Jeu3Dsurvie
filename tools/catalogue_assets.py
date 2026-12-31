#!/usr/bin/env python3
"""Fabrique le catalogue de l'éditeur de carte : choisit, nomme et met à l'échelle les modèles CC0.

  python3 tools/catalogue_assets.py DOSSIER_NPM

DOSSIER_NPM contient les paquets npm décompressés nd (@nice2dev/assets-3d-games 1.1.0), n3 (@nice2dev/assets-3d 1.0.0),
nf (@netforge/asset-library-files 0.2.0) et tools/ (gltf-transform, meshoptimizer). Écrit scripts/monde/catalogue_donnees.gd
et choix.json, que tools/catalogue_assets.mjs transforme en assets/models/packs/*.glb.

Une carte enregistrée retient « packs/<pack>/<modèle> » : ne jamais enlever une ligne ni changer sa taille, seulement en ajouter.
"""
import fnmatch, json, os, sys

NPM = sys.argv[1]
ICI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIMS = json.load(open(NPM + "/dims.json"))

# pack -> (dossier d'origine, taille d'un modèle quand la ligne n'en donne pas)
PACKS = {
    "ville": "kaykit-city", "donjon": "kaykit-dungeon", "foret": "kaykit-forest", "village": "kaykit-hexagon", "cuisine": "kaykit-kitchen",
    "divers": "kaykit-props", "materiaux": "kaykit-resources", "armes": "kaykit-weapons", "voitures": "kenney-cars", "centre": "kenney-city-commercial",
    "usine": "kenney-city-industrial", "pavillon": "kenney-city-suburban", "chaine": "kenney-factory", "vivres": "kenney-food", "nature": "kenney-nature",
    "stand": "kenney-racing", "route": "kenney-roads", "train": "kenney-trains", "salon": "kaykit-furniture", "resto": "kaykit-restaurant",
    "maison": "kenney-furniture", "logis": "tiny-treats", "engins": "lowpoly"}

MOTS = {"blue": "bleu", "green": "vert", "red": "rouge", "yellow": "jaune", "orange": "orange", "white": "blanc", "brown": "marron", "grey": "gris", "tan": "beige", "purple": "violet",
        "rock": "roche", "stone": "pierre", "wood": "bois", "gold": "doré", "dark": "sombre", "fall": "automne", "dirty": "sale"}

# (onglet, filtre, nom, modèles, taille, options)
# Taille : nombre = facteur, "h2" = 2 m de haut, "l3" = 3 m dans sa plus grande longueur au sol.
# Options : d = dalle de 4 m, p = pan de mur de 4 m, l = se suit bout à bout, x = on passe à travers, D = dalle de 8 m, v = épave,
#           f:genre = se fouille (voir Butin), e:couleur = éclaire
L = []
def o(onglet, *lignes):
    for l in lignes:
        filtre, nom, modeles, taille = l[:4]
        L.append((onglet, filtre, nom, modeles, taille, l[4] if len(l) > 4 else ""))

o("Intérieur",
  ("Salon", "Canapé", "logis/sofa,logis/sofa-large,salon/sofa,salon/sofa-cushions", 1.0), ("Salon", "Canapé d'angle", "maison/corner-sofa", 1.2),
  ("Salon", "Fauteuil", "logis/armchair,logis/club-chair,salon/armchair,salon/armchair-cushions", 1.0), ("Salon", "Fauteuil à bascule", "logis/rocking-chair", 1.0), ("Salon", "Pouf", "logis/pouf", 1.0),
  ("Salon", "Table basse", "logis/coffee-table,salon/coffee-table,salon/coffee-table-decorated", 1.0), ("Salon", "Guéridon", "logis/side-table,salon/side-table", 1.0),
  ("Salon", "Cheminée", "logis/fireplace", 1.1, "e:feu"), ("Salon", "Meuble télé", "logis/tv-stand", 1.0, "f:bureau"), ("Salon", "Télévision", "logis/tv,maison/tv-flat", 0.9),
  ("Salon", "Radio", "maison/radio", 0.8), ("Salon", "Enceinte", "maison/speaker,maison/speaker-small", 1.0), ("Salon", "Horloge sur pied", "logis/standing-clock", "h2.2"),
  ("Salon", "Bibliothèque", "logis/bookcase", "h2.1", "f:bureau"), ("Salon", "Étagère basse", "logis/low-shelf", 1.0, "f:bureau"), ("Salon", "Radiateur", "logis/radiator", 1.0),
  ("Salon", "Porte-manteau", "maison/coat-stand", "h1.8"), ("Salon", "Patère", "maison/coat-rack", 1.0),
  ("Chambre", "Lit simple", "salon/bed-single-a,salon/bed-single-b,logis/bed", 1.0), ("Chambre", "Lit double", "salon/bed-double-a,salon/bed-double-b", 1.0), ("Chambre", "Lits superposés", "maison/bunk-bed", 1.1),
  ("Chambre", "Table de nuit", "logis/nightstand", "h0.65", "f:chevet"), ("Chambre", "Commode", "logis/chest-of-drawers,salon/cabinet-medium,salon/cabinet-medium-decorated", 1.0, "f:vetements"),
  ("Chambre", "Petit meuble", "salon/cabinet-small,salon/cabinet-small-decorated", 1.0, "f:chevet"), ("Chambre", "Penderie", "maison/wardrobe", "h2.0", "f:vetements"),
  ("Chambre", "Oreiller", "salon/pillow-a,salon/pillow-b", 1.0, "x"), ("Chambre", "Coussin", "logis/cushion", 0.8, "x"), ("Chambre", "Réveil", "logis/alarm-clock", 0.5, "x"), ("Chambre", "Ours en peluche", "logis/teddy-bear", "h0.45", "x"),
  ("Cuisine", "Réfrigérateur", "logis/fridge,resto/fridge,resto/fridge-b,resto/fridge-decorated", "h1.85", "f:cuisine"), ("Cuisine", "Cuisinière", "logis/stove,resto/range-cooker,resto/range-cooker-decorated,resto/stove-single", 1.0, "f:cuisine"),
  ("Cuisine", "Four", "resto/oven,resto/pizza-oven", 0.9, "f:cuisine"), ("Cuisine", "Hotte", "logis/extractor-hood,resto/extractor-hood", 0.9), ("Cuisine", "Évier", "logis/kitchen-sink,resto/counter-sink,resto/counter-sink-backsplash,resto/counter-sink-style-b", 1.1, "f:cuisine"),
  ("Cuisine", "Meuble de cuisine", "logis/kitchen-counter,logis/kitchen-corner-counter,logis/kitchen-drawers,logis/kitchen-drawers-wide", 1.15, "f:cuisine"),
  ("Cuisine", "Plan de travail", "resto/counter-a,resto/counter-b,resto/counter-a-style-b,resto/counter-b-style-b,resto/counter-a-decorated,resto/counter-decorated,resto/counter-a-decorated-style-b,resto/counter-decorated-style-b", 1.15, "f:cuisine"),
  ("Cuisine", "Plan de travail d'angle", "resto/counter-inner-corner,resto/counter-outer-corner,resto/counter-inner-corner-style-b,resto/counter-outer-corner-style-b", 1.15),
  ("Cuisine", "Table inox", "resto/prep-table-a,resto/prep-table-a-large,resto/prep-table-b,resto/prep-table-b-large,resto/prep-table-sink,resto/prep-table-sink-large", 1.15),
  ("Cuisine", "Placard mural", "logis/wall-cabinet,logis/wall-cabinet-small,resto/wall-cabinet,resto/wall-cabinet-half,resto/wall-cabinet-corner,resto/wall-cabinet-corner-half,resto/wall-cabinet-style-b,resto/wall-cabinet-half-style-b", 0.9, "f:cuisine"),
  ("Cuisine", "Table de cuisine", "logis/kitchen-table,salon/table,salon/table-long", 1.05), ("Cuisine", "Chaise", "logis/kitchen-chair,salon/chair-a,salon/chair-a-wood,salon/chair-b,salon/chair-b-wood,salon/chair-c,resto/chair-a,resto/chair-b", 1.05),
  ("Cuisine", "Tabouret", "salon/stool,salon/stool-wood", 1.1), ("Cuisine", "Étagère de cuisine", "logis/kitchen-shelf", 1.0, "x"), ("Cuisine", "Micro-ondes", "maison/microwave", 1.0), ("Cuisine", "Machine à café", "maison/coffee-machine", 1.0),
  ("Cuisine", "Grille-pain", "logis/toaster", 0.6, "x"), ("Cuisine", "Mixeur", "maison/blender", 1.0, "x"), ("Cuisine", "Bouilloire", "logis/kettle", 0.6, "x"), ("Cuisine", "Égouttoir", "logis/dish-rack,resto/dish-rack,resto/dish-rack-plates", 0.6, "x"),
  ("Cuisine", "Dérouleur d'essuie-tout", "resto/paper-towel-shelf,resto/paper-towel-shelf-decorated", 0.6, "x"),
  ("Salle de bain", "Baignoire", "logis/bathtub", 1.0), ("Salle de bain", "Douche", "logis/shower", "h2.1"), ("Salle de bain", "Toilettes", "logis/toilet", 1.0), ("Salle de bain", "Lavabo", "logis/vanity-unit", 1.0, "f:soins"),
  ("Salle de bain", "Miroir", "logis/bathroom-mirror", 1.0, "x"), ("Salle de bain", "Étagère de salle de bain", "logis/bathroom-shelf", 1.0, "x"), ("Salle de bain", "Papier toilette", "logis/toilet-roll-holder", 0.8, "x"),
  ("Salle de bain", "Serviettes", "logis/towel-stack,resto/towel-rail", 0.8, "x"), ("Salle de bain", "Corbeille", "logis/bathroom-bin", 1.0, "f:poubelle"), ("Salle de bain", "Canard en plastique", "logis/rubber-duck", "h0.12", "x"),
  ("Salle de bain", "Lave-linge", "maison/washing-machine", 1.0, "f:vetements"), ("Salle de bain", "Sèche-linge", "maison/dryer", 1.0, "f:vetements"), ("Salle de bain", "Colonne de lavage", "maison/washer-dryer-stack", 1.0, "f:vetements"),
  ("Bureau", "Bureau", "logis/desk,salon/desk,salon/desk-large,salon/desk-decorated,salon/desk-large-decorated", 1.05, "f:bureau"), ("Bureau", "Bureau d'angle", "maison/corner-desk", 1.05, "f:bureau"),
  ("Bureau", "Chaise de bureau", "logis/desk-chair,salon/desk-chair-a,salon/desk-chair-b", 1.05), ("Bureau", "Vieil ordinateur", "logis/computer", 0.7), ("Bureau", "Écran", "salon/monitor", 0.8), ("Bureau", "Ordinateur portable", "maison/laptop", 0.8, "x"),
  ("Bureau", "Clavier", "salon/keyboard", 0.8, "x"), ("Bureau", "Souris", "salon/mouse", 0.5, "x"), ("Bureau", "Console de jeu", "salon/game-console-handheld", 0.6, "x"), ("Bureau", "Pot à crayons", "salon/pencil-cup", 0.6, "x"),
  ("Bureau", "Livres", "logis/book-stack,salon/book,salon/book-set,donjon/book-brown,donjon/book-grey,donjon/book-tan", 0.7, "x"), ("Bureau", "Carton", "maison/cardboard-box,maison/cardboard-box-open,voitures/box", "h0.5", "f:caisses"),
  ("Bar et resto", "Comptoir de bar", "maison/breakfast-bar,donjon/bartop-a-*,donjon/bartop-b-*", 1.0), ("Bar et resto", "Bar en bois, droit", "donjon/bar-straight-*", 1.35, "f:cuisine"), ("Bar et resto", "Bar en bois, angle", "donjon/bar-innercorner,donjon/bar-outercorner", 1.35),
  ("Bar et resto", "Tabouret de bar", "resto/bar-stool", "h0.75"), ("Bar et resto", "Table ronde", "resto/round-table-a,resto/round-table-a-small,resto/round-table-b,resto/round-table-cloth-green,resto/round-table-cloth-red", 0.95),
  ("Bar et resto", "Machine à glaces", "resto/ice-cream-machine", 1.0), ("Bar et resto", "Ardoise du menu", "resto/menu-board", 1.0), ("Bar et resto", "Plaque de cuisson", "resto/cooktop,resto/cooktop-single", 0.7),
  ("Murs et portes", "Porte", "resto/door-a,resto/door-b", "h2.1"), ("Murs et portes", "Tableau", "logis/picture,salon/picture-*", 1.0, "x"), ("Murs et portes", "Photo encadrée", "salon/photo-frame-a,salon/photo-frame-b", 0.6, "x"), ("Murs et portes", "Rideau", "logis/curtain", "h2.2", "x"),
  ("Murs et portes", "Étagère murale", "salon/shelf-*", 1.0, "x"),
  ("Tapis", "Tapis", "logis/rug-*,logis/bedroom-rug,logis/bath-mat,salon/rug-a,salon/rug-b", 1.0, "x"), ("Tapis", "Tapis ovale", "salon/rug-oval-*", 1.0, "x"), ("Tapis", "Tapis rayé", "salon/rug-striped-*", 1.0, "x"), ("Tapis", "Paillasson", "logis/doormat", 1.0, "x"),
  ("Lampes", "Lampadaire de salon", "logis/floor-lamp,salon/floor-lamp", "h1.75", "e:chaud"), ("Lampes", "Lampe de table", "logis/table-lamp,logis/bedside-lamp,salon/table-lamp", 0.8, "e:chaud"), ("Lampes", "Lampe de bureau", "logis/desk-lamp,salon/desk-lamp", "h0.5", "e:chaud"),
  ("Lampes", "Suspension", "logis/ceiling-lamp", 0.9, "ex:chaud"), ("Lampes", "Applique", "maison/wall-lamp", 1.0, "ex:chaud"), ("Lampes", "Ventilateur de plafond", "maison/ceiling-fan", 1.2, "x"),
  ("Plantes", "Plante en pot", "logis/monstera,logis/monstera-small,logis/snake-plant,logis/yucca,logis/zz-plant,logis/pothos", 0.85, "x"), ("Plantes", "Cactus en pot", "logis/cactus-pot,salon/cactus-*", 0.8, "x"), ("Plantes", "Vase fleuri", "logis/flower-vase", 0.7, "x"),
  ("Plantes", "Pot vide", "logis/plant-pot,nature/pot-large,nature/pot-small", "h0.4"), ("Plantes", "Arrosoir", "logis/watering-can", 0.7, "x"))

o("Nourriture",
  ("Fruits et légumes", "Pomme", "vivres/apple,vivres/apple-half", 0.45, "x"), ("Fruits et légumes", "Banane", "vivres/banana", 0.45, "x"), ("Fruits et légumes", "Orange et citron", "vivres/orange,vivres/lemon,vivres/lemon-half", 0.45, "x"), ("Fruits et légumes", "Poire", "vivres/pear,vivres/pear-half", 0.45, "x"),
  ("Fruits et légumes", "Raisin et cerises", "vivres/grapes,vivres/cherries,vivres/strawberry", 0.45, "x"), ("Fruits et légumes", "Ananas, noix de coco", "vivres/pineapple,vivres/coconut,vivres/coconut-half", 0.5, "x"), ("Fruits et légumes", "Pastèque", "vivres/watermelon", 0.5, "x"), ("Fruits et légumes", "Citrouille", "vivres/pumpkin,vivres/pumpkin-basic", 0.7, "x"),
  ("Fruits et légumes", "Légume", "vivres/cabbage,vivres/cauliflower,vivres/broccoli,vivres/carrot,vivres/corn,vivres/eggplant,vivres/leek,vivres/onion,vivres/paprika,vivres/pepper,vivres/radish,vivres/beet,vivres/tomato,vivres/mushroom,vivres/avocado,vivres/celery-stick", 0.45, "x"),
  ("Fruits et légumes", "Cagette de légumes", "cuisine/crate-carrots,cuisine/crate-lettuce,cuisine/crate-mushrooms,cuisine/crate-onions,cuisine/crate-potatoes,cuisine/crate-tomatoes", 0.55, "f:cuisine"),
  ("Viande et poisson", "Viande", "vivres/meat-raw,vivres/meat-cooked,vivres/meat-ribs,vivres/meat-patty,vivres/meat-sausage,vivres/bacon-raw,vivres/bacon,vivres/turkey", 0.5, "x"), ("Viande et poisson", "Jambon", "vivres/whole-ham,vivres/wholer-ham", 0.6, "x"), ("Viande et poisson", "Saucisse", "vivres/sausage", 0.45, "x"),
  ("Viande et poisson", "Poisson", "vivres/fish", 0.5, "x"), ("Viande et poisson", "Arêtes", "vivres/fish-bones", 0.5, "x"), ("Viande et poisson", "Cagette de viande", "cuisine/crate-ham,cuisine/crate-steak,cuisine/crate-pepperoni", 0.55, "f:cuisine"),
  ("Pain et plats", "Pain", "vivres/bread,vivres/loaf,vivres/loaf-round,vivres/loaf-baguette,vivres/croissant", 0.45, "x"), ("Pain et plats", "Fromage", "vivres/cheese,vivres/cheese-cut", 0.45, "x"), ("Pain et plats", "Cagette de pain et fromage", "cuisine/crate-buns,cuisine/crate-cheese,cuisine/crate-dough", 0.55, "f:cuisine"),
  ("Pain et plats", "Bol servi", "vivres/bowl-broth,vivres/bowl-cereal,vivres/bowl-soup,vivres/salad", 0.45, "x"), ("Pain et plats", "Assiette servie", "cuisine/food-dinner,cuisine/food-stew,vivres/plate-dinner,vivres/plate-sauerkraut,donjon/plate-food-a,donjon/plate-food-b", 0.5, "x"),
  ("Pain et plats", "Pizza", "vivres/pizza,cuisine/food-pizza-*-plated", "l0.45", "x"), ("Pain et plats", "Burger et sandwich", "vivres/burger,vivres/burger-cheese,vivres/sandwich,vivres/hot-dog,vivres/taco,vivres/sub", 0.45, "x"), ("Pain et plats", "Gâteau", "vivres/cake,vivres/cake-birthday,vivres/pie,vivres/pancakes,vivres/muffin,vivres/donut,vivres/cookie", 0.45, "x"),
  ("Conserves et boissons", "Conserve", "vivres/can,vivres/can-small,vivres/can-open", 0.4, "x"), ("Conserves et boissons", "Canette", "vivres/soda-can,vivres/soda-can-crushed", 0.4, "x"), ("Conserves et boissons", "Bouteille", "vivres/bottle-*,vivres/soda-bottle,vivres/wine-red,vivres/wine-white,donjon/bottle-*", "h0.32", "x"),
  ("Conserves et boissons", "Bocal", "cuisine/jar-*", 0.5, "x"), ("Conserves et boissons", "Brique de lait", "vivres/carton,vivres/carton-small", 0.45, "x"), ("Conserves et boissons", "Sac de courses", "vivres/bag,vivres/bag-flat", 0.65, "x"), ("Conserves et boissons", "Sauce", "cuisine/ketchup,cuisine/mustard,vivres/honey,vivres/peanut-butter", "h0.2", "x"),
  ("Conserves et boissons", "Chope", "armes/mug-empty,armes/mug-full", 0.5, "x"), ("Conserves et boissons", "Tonnelet", "donjon/keg", 0.75, "f:tonneau"),
  ("Vaisselle", "Casserole", "vivres/pot,vivres/pot-stew,vivres/pan-stew,logis/cooking-pot,resto/pot,resto/stock-pot,cuisine/pot-a-stew", "l0.45", "x"), ("Vaisselle", "Poêle", "vivres/pan,vivres/frying-pan,resto/frying-pan", 0.5, "x"), ("Vaisselle", "Assiette", "vivres/plate,vivres/plate-deep,resto/plate,cuisine/plate-dirty,donjon/plate-stack", "l0.28", "x"), ("Vaisselle", "Assiette cassée", "vivres/plate-broken", "l0.28", "x"),
  ("Vaisselle", "Tasse", "vivres/mug,vivres/cup,vivres/cup-coffee,salon/mug-a,salon/mug-b", "h0.1", "x"), ("Vaisselle", "Verre", "vivres/glass,vivres/glass-wine", "h0.16", "x"), ("Vaisselle", "Couverts", "vivres/utensil-*", 0.4, "x"), ("Vaisselle", "Couteaux de cuisine", "vivres/knife-block,vivres/cooking-knife,vivres/cooking-knife-chopping,resto/knife", "l0.32", "x"),
  ("Vaisselle", "Planche à découper", "vivres/cutting-board,resto/cutting-board", "l0.45", "x"), ("Vaisselle", "Boîte à pizza", "cuisine/pizzabox-closed,cuisine/pizzabox-open,cuisine/pizzabox-stacked", 0.35, "x"), ("Vaisselle", "Essuie-tout", "cuisine/papertowel", "h0.28", "x"))

o("Rue",
  ("Voitures", "Berline abandonnée", "voitures/sedan,ville/car-sedan", "l4.4", "v"), ("Voitures", "Sportive abandonnée", "voitures/sedan-sports,voitures/hatchback-sports", "l4.2", "v"), ("Voitures", "Tout-terrain abandonné", "voitures/suv,voitures/suv-luxury", "l4.6", "v"),
  ("Voitures", "Camionnette abandonnée", "voitures/van,voitures/delivery,voitures/delivery-flat", "l5.4", "v"), ("Voitures", "Pick-up abandonné", "voitures/truck,voitures/truck-flat", "l5.0", "v"), ("Voitures", "Taxi abandonné", "voitures/taxi", "l4.6", "v"),
  ("Voitures", "Voiture de police abandonnée", "voitures/police,ville/car-police", "l4.7", "v"), ("Voitures", "Ambulance", "voitures/ambulance", "l5.8", "v"), ("Voitures", "Camion de pompiers", "voitures/firetruck", "l7.2", "v"), ("Voitures", "Camion poubelle", "voitures/garbage-truck", "l6.6", "v"),
  ("Voitures", "Tracteur", "voitures/tractor,voitures/tractor-shovel", "l4.0", "v"), ("Voitures", "Voiture de course", "voitures/race,voitures/race-future", "l4.4", "v"),
  ("Panneaux et feux", "Panneau routier", "route/road-sign-stop,route/road-sign-street,route/road-sign-warning,route/road-sign-empty,route/road-sign-empty-hanging", 5.5), ("Panneaux et feux", "Panneau d'autoroute", "route/sign-highway,route/sign-highway-wide,route/sign-highway-detailed", 8.0),
  ("Panneaux et feux", "Feu tricolore", "ville/trafficlight-a,ville/trafficlight-b,ville/trafficlight-c,route/traffic-light,route/traffic-light-hanging", "h4.2"),
  ("Éclairage", "Lampadaire", "ville/streetlight", "h5.5"), ("Éclairage", "Lampadaire allumé", "route/light-square,route/light-square-double,route/light-square-cross,route/light-curved,route/light-curved-double,route/light-curved-cross", "h6.2", "e:rue"), ("Éclairage", "Réverbère ancien", "ville/streetlight-old-single,ville/streetlight-old-double,logis/lamp-post", "h3.6", "e:rue"),
  ("Éclairage", "Poteau électrique", "route/electricity-pole,route/electricity-pole-wide,route/electricity-pole-single,route/electricity-side,route/electricity-side-wide,route/electricity-side-single", 14.0), ("Éclairage", "Fils électriques", "route/electricity-wires,route/electricity-wires-wide", 14.0, "x"),
  ("Chantier", "Barrière de chantier", "route/construction-barrier,route/construction-fence", "h1.1"), ("Chantier", "Cône", "voitures/cone,voitures/cone-flat,route/construction-cone", "l0.45"), ("Chantier", "Feu de chantier", "route/construction-light", "h1.1"),
  ("Mobilier de rue", "Banc public", "ville/bench,logis/garden-bench", "l1.6"), ("Mobilier de rue", "Bouche d'incendie", "ville/firehydrant", "h0.8"), ("Mobilier de rue", "Poubelle", "logis/outdoor-bin,divers/trashcan", "h0.95", "f:poubelle"), ("Mobilier de rue", "Benne", "ville/dumpster,route/dumpster", "l2.2", "f:poubelle"),
  ("Mobilier de rue", "Boîte aux lettres", "logis/mailbox", "h1.3"), ("Mobilier de rue", "Déchets", "ville/trash-a,ville/trash-b", 5.0, "x"), ("Mobilier de rue", "Extincteur", "divers/fire-extinguisher", "h0.6"), ("Mobilier de rue", "Château d'eau de toit", "ville/watertower", "h5"), ("Mobilier de rue", "Parasol", "centre/detail-parasol-a,centre/detail-parasol-b", "h2.6"),
  ("Mobilier de rue", "Auvent", "centre/detail-awning,centre/detail-awning-wide,centre/detail-overhang,centre/detail-overhang-wide", 5.0),
  ("Jardin", "Table de pique-nique", "logis/picnic-table", 1.0), ("Jardin", "Balançoire", "logis/swing", "h2.4"), ("Jardin", "Toboggan", "logis/slide", "h2.4"), ("Jardin", "Bac à sable", "logis/sandbox", 1.2), ("Jardin", "Haie", "logis/hedge", 1.2, "l"), ("Jardin", "Jardinière", "pavillon/planter", 4.0),
  ("Jardin", "Barrière de jardin", "logis/fence", 1.1, "l"), ("Jardin", "Portillon", "logis/garden-gate", 1.1), ("Jardin", "Clôture de pavillon", "pavillon/fence,pavillon/fence-low,pavillon/fence-1x2,pavillon/fence-1x3,pavillon/fence-1x4,pavillon/fence-2x2,pavillon/fence-2x3,pavillon/fence-3x2,pavillon/fence-3x3", 5.0),
  ("Jardin", "Allée pavée", "pavillon/path-stones-long,pavillon/path-stones-short,pavillon/path-stones-messy", 6.0, "x"),
  ("Parc", "Mur de parc", "ville/park-wall-straight,ville/park-wall-straight-decorated,ville/park-wall-entry,ville/park-wall-entry-decorated,ville/park-wall-inner-corner,ville/park-wall-outer-corner,ville/park-wall-inner-corner-decorated,ville/park-wall-outer-corner-decorated", 4.0, "D"),
  ("Parc", "Allée de parc", "ville/park-road-*", 4.0, "D"), ("Parc", "Pelouse de parc", "ville/park-base,ville/park-base-decorated-*", 4.0, "D"),
  ("Routes à emboîter", "Rue droite", "ville/road-straight,ville/road-straight-crossing", 4.0, "D"), ("Routes à emboîter", "Rue, virage", "ville/road-corner,ville/road-corner-curved", 4.0, "D"), ("Routes à emboîter", "Rue, croisement", "ville/road-junction,ville/road-tsplit", 4.0, "D"), ("Routes à emboîter", "Trottoir plein", "ville/base", 4.0, "D"),
  ("Routes à emboîter", "Route avec barrières", "route/road-straight-barrier,route/road-bend-barrier,route/road-intersection-barrier,route/road-crossroad-barrier,route/road-end-barrier", 8.0, "D"),
  ("Routes à emboîter", "Pont routier", "route/road-bridge,route/road-slant,route/road-slant-high,route/road-slant-barrier,route/road-slant-high-barrier,route/bridge-pillar,route/bridge-pillar-wide", 8.0, "D"))

o("Immeubles",
  ("Centre-ville", "Immeuble", "centre/building-[a-n]", 7.5), ("Centre-ville", "Gratte-ciel", "centre/building-skyscraper-*", 8.5), ("Centre-ville", "Immeuble de rue", "ville/building-[a-h]", 6.0),
  ("Pavillons", "Pavillon", "pavillon/building-type-*", 7.0),
  ("Usines", "Usine", "usine/building-*", 8.0), ("Usines", "Hangar", "engins/hangar", 5.5),
  ("Village ancien", "Chaumière", "village/building-home-a,village/building-home-b", 6.0), ("Village ancien", "Taverne ancienne", "village/building-tavern", 6.5), ("Village ancien", "Forge", "village/building-blacksmith", 6.0), ("Village ancien", "Marché", "village/building-market", 6.0), ("Village ancien", "Église", "village/building-church", 7.5),
  ("Village ancien", "Mairie ancienne", "village/building-townhall", 7.0), ("Village ancien", "Écuries", "village/building-stables", 6.0), ("Village ancien", "Scierie", "village/building-lumbermill", 6.0), ("Village ancien", "Atelier", "village/building-workshop", 6.0), ("Village ancien", "Moulin à vent", "village/building-windmill", 7.5), ("Village ancien", "Moulin à eau", "village/building-watermill", 6.5),
  ("Village ancien", "Puits", "village/building-well", 3.2), ("Village ancien", "Entrée de mine", "village/building-mine", 6.0), ("Village ancien", "Port de pêche", "village/building-docks,village/building-shipyard", 6.0), ("Village ancien", "Maison détruite", "village/building-destroyed", 6.0), ("Village ancien", "Maison en chantier", "village/building-stage-*,village/building-scaffolding", 6.0),
  ("Village ancien", "Yourte", "village/building-tent", 5.0), ("Village ancien", "Sanctuaire", "village/building-shrine", 5.0),
  ("Forteresse", "Château", "village/building-castle", 8.0), ("Forteresse", "Caserne", "village/building-barracks,village/building-archeryrange", 6.5), ("Forteresse", "Tour de pierre", "village/building-tower-*", 6.5), ("Forteresse", "Tour de guet", "village/building-watchtower", 5.5),
  ("Forteresse", "Rempart", "village/wall-straight,village/wall-straight-gate,village/wall-corner-*", 5.0), ("Forteresse", "Muret de pierre", "village/fence-stone-straight,village/fence-stone-straight-gate", 3.5, "l"), ("Forteresse", "Palissade", "village/fence-wood-straight,village/fence-wood-straight-gate", 4.0, "l"),
  ("Tribunes et stands", "Tribune", "stand/grand-stand*", 6.0), ("Tribunes et stands", "Garage de circuit", "stand/pits-*", 6.0), ("Tribunes et stands", "Chapiteau", "stand/tent*", 5.0))

o("Industrie",
  ("Conteneurs", "Conteneur maritime", "usine/shipping-container-*", "l6.1", "f:caisses"), ("Conteneurs", "Grande caisse grise", "materiaux/containers-crate-medium-grey,materiaux/containers-crate-small-grey", 1.3, "f:caisses"), ("Conteneurs", "Caisse de matériel", "materiaux/containers-crate-large,materiaux/containers-crate-medium-tan,materiaux/containers-crate-medium-wood,materiaux/containers-crate-small-green", 1.3, "f:caisses"),
  ("Conteneurs", "Tas de colis", "materiaux/containers-pile-small,materiaux/containers-pile-medium,materiaux/containers-pile-large", 1.3, "f:caisses"), ("Conteneurs", "Colis", "materiaux/containers-box-*", 1.2, "f:caisses"), ("Conteneurs", "Caisse ouverte", "village/crate-open,village/crate-long-a,village/crate-long-b,village/crate-long-c,village/crate-long-empty", 2.6, "f:cuisine"),
  ("Conteneurs", "Caisse en bois", "village/crate-a-big,village/crate-a-small,village/crate-b-big,village/crate-b-small,donjon/crate-large,donjon/crate-small", "h0.8", "f:caisses"), ("Conteneurs", "Palette", "materiaux/pallet-*,village/pallet", "l1.3"),
  ("Cuves et cheminées", "Cheminée d'usine", "usine/chimney-*", 8.0), ("Cuves et cheminées", "Cuve", "usine/detail-tank,usine/detail-tank-large", 6.0), ("Cuves et cheminées", "Château d'eau industriel", "usine/water-tower", 6.5),
  ("Énergie", "Éolienne", "usine/windmill,usine/windmill-low", 8.0), ("Énergie", "Panneau solaire", "usine/solar-panel-*", 3.0), ("Énergie", "Groupe électrogène", "engins/generator,engins/generator_large", 1.8, "f:atelier"), ("Énergie", "Antenne satellite", "engins/satellite_dish", "h3.5"),
  ("Énergie", "Baril de carburant", "materiaux/fuel-[abc]-barrel,materiaux/fuel-[abc]-barrel-dirty", 1.35, "f:bidon"), ("Énergie", "Barils de carburant", "materiaux/fuel-[abc]-barrels", 1.35, "f:bidon"), ("Énergie", "Jerrican", "materiaux/fuel-[abc]-jerrycan", 1.1, "f:bidon"),
  ("Tapis roulants", "Tapis roulant", "chaine/conveyor,chaine/conveyor-sides,chaine/conveyor-stripe,chaine/conveyor-stripe-sides,chaine/conveyor-corner,chaine/conveyor-cross,chaine/conveyor-junction-t", 2.0, "l"), ("Tapis roulants", "Long tapis roulant", "chaine/conveyor-long,chaine/conveyor-long-sides,chaine/conveyor-long-stripe,chaine/conveyor-long-stripe-sides", 2.0, "l"),
  ("Tapis roulants", "Rouleaux", "chaine/conveyor-bars,chaine/conveyor-bars-sides,chaine/conveyor-bars-high,chaine/conveyor-bars-fence,chaine/conveyor-bars-stripe", 2.0, "l"), ("Tapis roulants", "Rouleaux en pente", "chaine/conveyor-bars-high-slope,chaine/conveyor-bars-fence-slope", 2.0), ("Tapis roulants", "Carton d'usine", "chaine/box-*", 1.2, "f:caisses"),
  ("Matériaux", "Lingots de fer", "materiaux/iron-bar*", 1.0), ("Matériaux", "Lingots de cuivre", "materiaux/copper-bar*", 1.0), ("Matériaux", "Lingots d'argent", "materiaux/silver-bar*", 1.0), ("Matériaux", "Lingots d'or", "materiaux/gold-bar*", 1.0), ("Matériaux", "Minerai", "materiaux/*-nugget-large,materiaux/*-nuggets", 1.6),
  ("Matériaux", "Planches", "materiaux/wood-plank*", 1.4), ("Matériaux", "Rondins", "materiaux/wood-log-*,village/resource-lumber", "l1.6"), ("Matériaux", "Briques", "materiaux/stone-brick*,village/resource-stone", 1.3), ("Matériaux", "Pierres", "materiaux/stone-chunks-*", 1.2), ("Matériaux", "Pièces mécaniques", "materiaux/parts-*", 1.2, "f:atelier"), ("Matériaux", "Rouleaux de tissu", "materiaux/textiles-*", 1.2, "f:vetements"),
  ("Richesses", "Billets", "materiaux/money-bill*,materiaux/money-pile-*", 0.9, "x"), ("Richesses", "Pièces d'or", "materiaux/money-coins-*,donjon/coin-stack-*", 0.7, "x"), ("Richesses", "Pierres précieuses", "materiaux/gem-*,materiaux/gems-pile-*,materiaux/gems-sack", 0.9, "x"))

o("Transports",
  ("Trains", "Locomotive à vapeur", "train/train-locomotive-*", 3.0), ("Trains", "Locomotive diesel", "train/train-diesel-*", 3.0), ("Trains", "Train électrique", "train/train-electric-city-*,train/train-electric-square-*,train/train-electric-double-*", 3.0), ("Trains", "Train à grande vitesse", "train/train-electric-bullet-*", 3.0), ("Trains", "Métro", "train/train-electric-subway-*", 3.0), ("Trains", "Tramway", "train/train-tram-*", 3.0),
  ("Trains", "Wagon", "train/train-carriage-*", 3.0, "f:caisses"),
  ("Rails", "Rails droits", "train/railroad-straight", 3.0, "l"), ("Rails", "Rails courbes", "train/railroad-curve,train/railroad-corner-small,train/railroad-corner-large", 3.0), ("Rails", "Rails en pente", "train/railroad-straight-bend,train/railroad-straight-bend-large,train/railroad-straight-hill-beginning,train/railroad-straight-hill-end", 3.0),
  ("Rails", "Bosse de rails", "train/railroad-straight-bump-up,train/railroad-straight-bump-down,train/railroad-straight-hill-complete", 3.0),
  ("Bateaux", "Barque", "village/boat", 4.5), ("Bateaux", "Barque sur cales", "village/boatrack", 4.5), ("Bateaux", "Voilier", "village/ship", "h13"), ("Bateaux", "Canoë", "nature/canoe", "l4.2"), ("Bateaux", "Pagaie", "nature/canoe-paddle", "l1.6", "x"), ("Bateaux", "Cargo", "engins/cargo_ship", "l22"), ("Bateaux", "Ancre", "village/anchor", "h1.4"),
  ("Charrettes", "Charrette", "village/cart", 3.0, "f:caisses"), ("Charrettes", "Charrette de marchand", "village/cart-merchant", 3.0, "f:caisses"), ("Charrettes", "Brouette", "village/wheelbarrow", 2.6))

o("Ruines",
  ("Murs", "Mur de pierre", "donjon/wall,donjon/wall-cracked,donjon/wall-broken,donjon/wall-arched,donjon/wall-gated,donjon/wall-pillar,donjon/wall-shelves,donjon/wall-inset,donjon/wall-inset-candles,donjon/wall-inset-shelves,donjon/wall-inset-shelves-broken,donjon/wall-sloped,donjon/wall-scaffold", 1.42857, "p"),
  ("Murs", "Mur à fenêtre", "donjon/wall-window-*,donjon/wall-archedwindow-*", 1.42857, "p"), ("Murs", "Mur à porte", "donjon/wall-doorway,donjon/wall-doorway-scaffold,donjon/wall-open-scaffold", 1.42857, "p"), ("Murs", "Angle et croisement de mur", "donjon/wall-corner,donjon/wall-corner-small,donjon/wall-corner-gated,donjon/wall-corner-scaffold,donjon/wall-crossing,donjon/wall-tsplit,donjon/wall-tsplit-sloped,donjon/wall-doorway-tsplit", 1.42857),
  ("Murs", "Demi-mur", "donjon/wall-half,donjon/wall-half-endcap,donjon/wall-half-endcap-sloped,donjon/wall-endcap", 1.42857), ("Murs", "Mur carrelé", "cuisine/wall,cuisine/wall-tiles-a,cuisine/wall-tiles-b,cuisine/wall-decorated,cuisine/wall-decorated-style-b,cuisine/wall-doorway,cuisine/wall-window-open,cuisine/wall-window-closed,cuisine/wall-window-closed-curtains-*,cuisine/wall-orderwindow", 1.42857, "p"),
  ("Sols", "Dalle de pierre", "donjon/floor-tile-large,donjon/floor-tile-large-rocks", 1.42857, "d"), ("Sols", "Dalle à grille", "donjon/floor-tile-big-grate,donjon/floor-tile-big-grate-open,donjon/floor-tile-big-spikes", 1.42857, "d"), ("Sols", "Sol de terre", "donjon/floor-dirt-large,donjon/floor-dirt-large-rocky", 1.42857, "d"), ("Sols", "Parquet", "donjon/floor-wood-large,donjon/floor-wood-large-dark", 1.42857, "d"),
  ("Sols", "Carrelage", "cuisine/floor-kitchen,cuisine/floor-kitchen-style-b", 1.42857, "d"), ("Sols", "Petite dalle", "donjon/floor-tile-small,donjon/floor-tile-small-broken-*,donjon/floor-tile-small-weeds-*", 1.42857), ("Sols", "Petit parquet", "donjon/floor-wood-small,donjon/floor-wood-small-dark", 1.42857), ("Sols", "Faux plafond", "donjon/ceiling-tile", 1.42857, "d"),
  ("Escaliers", "Escalier de pierre", "donjon/stairs,donjon/stairs-narrow,donjon/stairs-wide,donjon/stairs-long,donjon/stairs-walled,donjon/stairs-wall-left,donjon/stairs-wall-right", 1.42857), ("Escaliers", "Escalier en bois", "donjon/stairs-wood", 1.42857), ("Escaliers", "Échelle", "village/ladder", "h3.2", "x"),
  ("Piliers et échafaudages", "Pilier", "donjon/pillar,donjon/column,donjon/post", 1.42857), ("Piliers et échafaudages", "Colonne antique", "nature/statue-column,engins/column,engins/column_broken", "h4"), ("Piliers et échafaudages", "Échafaudage", "donjon/scaffold-*", 1.42857), ("Piliers et échafaudages", "Statue antique", "nature/statue-block,nature/statue-ring,engins/obelisk", 5.0),
  ("Barrières", "Muret de donjon", "donjon/barrier,donjon/barrier-half,donjon/barrier-corner,donjon/barrier-column,donjon/barrier-colum-half", 1.42857), ("Gravats", "Éboulis", "donjon/rubble-large,donjon/rubble-half,donjon/rocks,donjon/rocks-small,donjon/rocks-gold", 1.0),
  ("Mobilier ancien", "Table en bois", "donjon/table-*", 1.1), ("Mobilier ancien", "Table cassée", "donjon/table-long-broken,donjon/table-medium-broken", 1.1), ("Mobilier ancien", "Siège en bois", "donjon/chair,donjon/bench,donjon/stool,donjon/stool-round", 1.0), ("Mobilier ancien", "Lit ancien", "donjon/bed-*", 1.0), ("Mobilier ancien", "Bibliothèque ancienne", "donjon/bookcase-*", 1.1, "f:bureau"),
  ("Mobilier ancien", "Étagère ancienne", "donjon/shelf-*,donjon/shelves", 1.1, "f:atelier"), ("Mobilier ancien", "Seau", "donjon/bucket,donjon/bucket-pickaxes,village/bucket-water,village/bucket-empty", "h0.42"),
  ("Coffres et barils", "Coffre ancien", "donjon/chest,donjon/chest-large,donjon/chest-gold,donjon/chest-large-gold", 1.0, "f:coffre"), ("Coffres et barils", "Coffre vivant", "donjon/chest-mimic", 1.0, "f:coffre"), ("Coffres et barils", "Malle", "donjon/trunk-*", 1.0, "f:vetements"), ("Coffres et barils", "Baril en bois", "donjon/barrel-*,village/barrel", "h1.0", "f:tonneau"), ("Coffres et barils", "Vieille caisse", "donjon/box-*,donjon/crates-stacked", 1.0, "f:caisses"),
  ("Coffres et barils", "Sac de toile", "village/sack", 3.0, "f:cuisine"), ("Coffres et barils", "Clés", "donjon/key,donjon/key-gold,donjon/keyring,donjon/keyring-hanging", 0.7, "x"),
  ("Bannières", "Bannière", "donjon/banner-*", 1.2, "x"), ("Bannières", "Drapeau", "village/flag,village/banner", "h3", "x"),
  ("Torches et bougies", "Torche éteinte", "donjon/torch,donjon/torch-mounted", 1.0, "x"), ("Torches et bougies", "Torche allumée", "donjon/torch-lit", 1.0, "ex:feu"), ("Torches et bougies", "Bougie éteinte", "donjon/candle,donjon/candle-thin,donjon/candle-melted", 0.5, "x"), ("Torches et bougies", "Bougie allumée", "donjon/candle-lit,donjon/candle-thin-lit,donjon/candle-triple", 0.5, "ex:bougie"), ("Torches et bougies", "Cloche", "divers/bell", 1.0))

o("Paysage",
  ("Arbres", "Grand feuillu", "foret/tree-[123]-?", 2.3), ("Arbres", "Sapin", "foret/tree-[45]-?", 2.2), ("Arbres", "Arbre fin", "foret/tree-[67]-?", 2.2), ("Arbres", "Arbre nu", "foret/tree-bare-*", 2.5), ("Arbres", "Palmier", "nature/tree-palm*", 5.0), ("Arbres", "Arbre d'automne", "nature/tree-*-fall", 5.0), ("Arbres", "Pin", "nature/tree-pine-tall-?-detailed,nature/tree-pine-default-?,nature/tree-pine-ground-?", 5.5), ("Arbres", "Petit pin", "nature/tree-pine-small-?", 5.0),
  ("Buissons et herbes", "Buisson", "foret/bush-*", 1.5, "x"), ("Buissons et herbes", "Touffe d'herbe", "foret/grass-*-singlesided", 1.35, "x"), ("Buissons et herbes", "Plante basse", "nature/plant-*", 3.0, "x"), ("Buissons et herbes", "Mousse pendante", "nature/hanging-moss", 4.0, "x"), ("Buissons et herbes", "Nénuphar", "village/waterlily-*,nature/lily-*", "l1.0", "x"), ("Buissons et herbes", "Roseaux", "village/waterplant-*", 3.0, "x"),
  ("Fleurs et champignons", "Fleur", "nature/flower-*", 2.0, "x"), ("Fleurs et champignons", "Champignon", "nature/mushroom-*", 2.0, "x"), ("Fleurs et champignons", "Champignon géant", "nature/mushroom-red-tall@,nature/mushroom-tan-tall@", "h4"),
  ("Rochers", "Rocher", "foret/rock-*", 2.4), ("Rochers", "Gros rocher", "nature/rock-large-*,nature/stone-large-*", 4.5), ("Rochers", "Pierre dressée", "nature/rock-tall-*,nature/stone-tall-*", 5.0), ("Rochers", "Petit rocher", "nature/rock-small-[a-i],nature/stone-small-[a-i]", 2.5), ("Rochers", "Pierre plate", "nature/rock-small-flat-*,nature/stone-small-flat-*", 3.0), ("Rochers", "Cristal", "engins/crystal,engins/crystal_rock", 1.3, "e:cristal"), ("Rochers", "Météorite", "engins/meteor", "l5"),
  ("Collines", "Butte", "foret/hill-[0-9]*", 3.0), ("Collines", "Montagne", "village/mountain-?", 12.0), ("Collines", "Montagne herbeuse", "village/mountain-?-grass", 12.0), ("Collines", "Colline", "village/hill-single-*,village/hills-?", 10.0),
  ("Falaises", "Falaise", "nature/cliff-rock,nature/cliff-stone,nature/cliff-large-rock,nature/cliff-large-stone,nature/cliff-top-rock,nature/cliff-top-stone", 4.0, "l"), ("Falaises", "Falaise, angle", "nature/cliff-corner-*", 4.0), ("Falaises", "Falaise, bloc", "nature/cliff-block-*", 4.0, "d"), ("Falaises", "Falaise, grotte", "nature/cliff-cave-*", 4.0), ("Falaises", "Falaise, marches", "nature/cliff-steps-*", 4.0), ("Falaises", "Falaise, cascade", "nature/cliff-waterfall-*", 4.0), ("Falaises", "Demi-falaise", "nature/cliff-half-*,nature/cliff-diagonal-*", 4.0),
  ("Bois mort", "Souche", "nature/stump-*", 3.0), ("Bois mort", "Bûche", "nature/log,nature/log-large,nature/log-stack,nature/log-stack-large", 2.8),
  ("Potager", "Culture", "nature/crop-*,nature/crops-corn-*,nature/crops-wheat-*,nature/crops-leafs-*,nature/crops-bamboo-*", 1.7, "x"), ("Potager", "Sillon de terre", "nature/crops-dirt-*", 3.0, "x"), ("Potager", "Champ de blé", "village/building-grain", 5.0, "x"), ("Potager", "Botte de foin", "village/haybale", 4.0), ("Potager", "Abreuvoir", "village/trough,village/trough-long", 4.0),
  ("Ponts et chemins", "Pont de bois", "nature/bridge-wood,nature/bridge-wood-narrow,nature/bridge-wood-round,nature/bridge-wood-round-narrow", 5.0, "l"), ("Ponts et chemins", "Pont de pierre", "nature/bridge-stone,nature/bridge-stone-narrow,nature/bridge-stone-round,nature/bridge-stone-round-narrow", 5.0, "l"), ("Ponts et chemins", "Pont de bois, morceau", "nature/bridge-side-wood,nature/bridge-center-wood,nature/bridge-side-wood-round,nature/bridge-center-wood-round", 5.0, "l"), ("Ponts et chemins", "Pont de pierre, morceau", "nature/bridge-side-stone,nature/bridge-center-stone,nature/bridge-side-stone-round,nature/bridge-center-stone-round", 5.0, "l"), ("Ponts et chemins", "Ponceau", "village/building-bridge-*", 6.0),
  ("Ponts et chemins", "Chemin de pierre", "nature/path-stone*", 3.0, "x"), ("Ponts et chemins", "Chemin de planches", "nature/path-wood*", 3.0, "x"),
  ("Clôtures", "Clôture de bois", "nature/fence-simple*,nature/fence-planks*,nature/fence-gate,nature/fence-corner,nature/fence-bend", 3.0, "l"),
  ("Camping", "Tente", "nature/tent-*", 3.6, "f:vetements"), ("Camping", "Foyer", "nature/campfire-*", 3.0), ("Camping", "Couchage de camp", "nature/bed,nature/bed-floor", 2.6), ("Camping", "Panneau de bois", "nature/sign", 3.6))

o("Militaire",
  ("Engins", "Char", "engins/tank,engins/tank_heavy", "l7", "f:armes"), ("Engins", "Tourelle", "engins/turret,engins/turret_double,armes/turret-base", "h1.8"), ("Engins", "Robot de combat", "engins/mech,engins/mech_heavy", "h4.5"), ("Engins", "Canon ancien", "village/cannon", "l2.4"), ("Engins", "Boulets de canon", "village/cannonball-pallet", "l1.0"), ("Engins", "Catapulte", "village/catapult", "l3.6"),
  ("Vaisseaux", "Fusée", "engins/rocket", "h14"), ("Vaisseaux", "Vaisseau", "engins/miner_ship,engins/racer_ship,engins/speeder_a,engins/speeder_b,engins/speeder_c", "l8"), ("Vaisseaux", "Astromobile", "engins/rover", "l3.5"),
  ("Munitions", "Caisse de munitions", "armes/ammo-crate,armes/ammo-crate-with-lid", 2.0, "f:armes"), ("Munitions", "Carquois et flèches", "armes/quiver,armes/arrow-bow-bundle,armes/arrow-crossbow-bundle,village/bucket-arrows", "h0.7", "x"), ("Munitions", "Fumigène", "armes/smokebomb", "h0.2", "x"),
  ("Entraînement", "Cible", "village/target,engins/target", "h1.6"), ("Entraînement", "Râtelier d'armes", "village/weaponrack", "h1.5", "f:armes"),
  ("Armes (décor)", "Épée", "armes/sword-*", 0.85, "x"), ("Armes (décor)", "Hache", "armes/axe-*,armes/halberd,armes/scythe", 0.85, "x"), ("Armes (décor)", "Marteau", "armes/hammer-*", 0.85, "x"), ("Armes (décor)", "Dague", "armes/dagger*", 0.6, "x"), ("Armes (décor)", "Lance", "armes/spear-*", 0.9, "x"), ("Armes (décor)", "Arc et arbalète", "armes/bow-*-with-string,armes/crossbow-1handed,armes/crossbow-2handed", 0.8, "x"),
  ("Armes (décor)", "Bouclier", "armes/shield-*", 0.9, "x"), ("Armes (décor)", "Arme d'os", "armes/skeleton-*", 0.85, "x"), ("Armes (décor)", "Fusil", "armes/shotgun,engins/blaster_[aefgp]", "l1.0", "x"), ("Armes (décor)", "Panoplie murale", "donjon/sword-shield*", 1.0, "x"),
  ("Alchimie", "Fiole", "armes/potion-*", 0.6, "x"), ("Alchimie", "Grimoire", "armes/spellbook-*", 0.8, "x"), ("Alchimie", "Bâton sculpté", "armes/staff-*,armes/druid-staff", 0.95, "x"))

# Modèles réalistes déjà dans le jeu (Poly Haven) et autres déjà présents : [onglet, filtre, nom, modèle, options]
DEJA = [("Réaliste", n, "mobilier/" + m, f) for n, m, f in [
    ("Buffet réaliste", "buffet", "f:cuisine"), ("Canapé réaliste", "canape", ""), ("Petit canapé réaliste", "canape_petit", ""), ("Fauteuil réaliste", "fauteuil", ""), ("Chaise réaliste", "chaise", ""), ("Chaise d'école", "chaise_ecole", ""),
    ("Chevet réaliste", "chevet", "f:chevet"), ("Étagère d'acier", "etagere_acier", "f:soins"), ("Étagère de chêne", "etagere_chene", "f:bureau"), ("Haute étagère", "etagere_haute", "f:atelier"), ("Lampe réaliste", "lampe", "x"), ("Livres réalistes", "livres", "x"),
    ("Plante réaliste", "plante", "x"), ("Petite plante réaliste", "plante_petite", "x"), ("Table basse réaliste", "table_basse", ""), ("Table ronde réaliste", "table_ronde", ""), ("Table de terrasse", "table_terrasse", ""), ("Tabouret réaliste", "tabouret", ""),
    ("Vase réaliste", "vase", "x"), ("Bac à fleurs", "bac_fleurs", ""), ("Tableau réaliste 1", "cadre_a", "x"), ("Tableau réaliste 2", "cadre_b", "x"), ("Tableau réaliste 3", "cadre_c", "x")]]

sortie, noms, manque, vus = {}, set(), [], set()
for onglet, filtre, nom, modeles, taille, opt in L:
    trouves = []
    for m in modeles.split(","):
        m = m.rstrip("@")
        pack, motif = m.split("/")
        src = PACKS[pack]
        l = sorted(k.split("/")[1] for k in DIMS if k.startswith(src + "/") and fnmatch.fnmatchcase(k.split("/")[1], motif))
        if not l:
            manque.append(m)
        trouves += [(pack, x) for x in l if (pack, x) not in trouves]
    # un modèle ne sert qu'une fois, sauf demandé dans deux tailles
    trouves = [t for t in trouves if (t, str(taille)) not in vus and not (t in [v[0] for v in vus] and not modeles.endswith("@"))]
    for i, (pack, x) in enumerate(trouves):
        vus.add(((pack, x), str(taille)))
        d = DIMS[PACKS[pack] + "/" + x]
        if isinstance(taille, str):
            v = float(taille[1:])
            ech = v / (d[1] if taille[0] == "h" else max(d[0], d[2]))
        else:
            ech = taille
        fin = [MOTS[w] for w in x.split("-")[1:] if w in MOTS]
        n = nom + (" %d" % (i + 1) if len(trouves) > 1 else "") + (" (%s)" % ", ".join(fin) if fin and len(trouves) > 1 else "")
        assert n not in noms, n
        noms.add(n)
        cle = "packs/%s/%s" % (pack, x) + ("@geant" if modeles.endswith("@") else "")
        assert cle not in sortie, cle
        sortie[cle] = [n, onglet, filtre, round(ech, 4), opt]
for filtre, n, cle, opt in DEJA:
    assert n not in noms, n
    noms.add(n)
    sortie[cle] = [n, "Intérieur", filtre, 1.0, opt]
if manque:
    sys.exit("introuvables : " + ", ".join(manque))

def gd(v):
    return json.dumps(v, ensure_ascii=False)
with open(ICI + "/scripts/monde/catalogue_donnees.gd", "w") as f:
    f.write("class_name CatalogueDonnees\n## Écrit par tools/catalogue_assets.py : ne pas modifier à la main. modèle -> [nom, onglet, filtre, échelle, options]\n\nconst CHOSES := {\n")
    for k, v in sortie.items():
        f.write("\t%s: %s,\n" % (gd(k), gd(v)))
    f.write("}\n")
packs = {}
for k in sortie:
    if k.startswith("packs/"):
        _, p, x = k.split("@")[0].split("/")
        if x not in packs.setdefault(p, []):
            packs[p].append(x)
json.dump({p: {"src": PACKS[p], "l": l} for p, l in packs.items()}, open(NPM + "/choix.json", "w"))
import collections
print(len(sortie), dict(collections.Counter(v[1] for v in sortie.values())))
print({p: len(l) for p, l in packs.items()})
