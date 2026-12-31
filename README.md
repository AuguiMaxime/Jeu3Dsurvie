# The Forest en mieux

Jeu de survie 3D en monde ouvert, fait avec Godot 4.7.2. Solo et coop jusqu'à 6.

## Jouer

Double-clique sur `JOUER.bat`. Le premier lancement prépare les modèles pendant environ une minute.

| Touche | Action |
|---|---|
| Z Q S D | Bouger |
| Maj / Espace / Ctrl | Courir / sauter / s'accroupir |
| Clic gauche / clic droit | Frapper / viser |
| R | Recharger ; avec un arc, changer de flèches |
| C | Roulade (esquive les coups) |
| E | Utiliser, ramasser, parler, ouvrir ; sur ton animal, ton blob, ta recrue ou un habitant de ta ville (même à quelques mètres, en le visant) : panneau d'ordres |
| Tab | Sac et fabrication |
| B / M | Construction / carte |
| F | En visant un ennemi, ton compagnon l'attaque ; sinon il attend ou te suit |
| Alt | Montrer la souris, pour cliquer les boutons près de la vie de ton animal |
| 1 à 8, molette | Choisir un objet |
| G | Jeter l'objet en main |
| Échap | Pause et réglages |

Toutes ces touches se changent dans Réglages > Changer les raccourcis (menu principal ou Échap en jeu).

## La grande carte et son éditeur

- Tout nouveau monde se joue sur la grande carte (4 × 4 km, cinq milieux, quatre factions), au hasard ou retouchée : « Carte : » dans l'écran « Jouer seul ». Une partie commencée sur la première île la garde.
- « Éditeur de carte », dans le menu principal, ouvre la carte vue d'en haut : relief, sol, routes, nature, maisons, objets, loot, véhicules, zombies, humains, animaux et lieux. Les maisons posées ont déjà leurs caisses et leurs meubles à fouiller. On enregistre, puis « Jouer pour essayer » lance une partie dessus.
- Sols, murs, clôtures et objets se posent en restant appuyé ; les pièces de labo de 4 m s'emboîtent. La gomme (X) enlève ce qui est en rouge. L'onglet « Sol » peint herbe, sable, terre, carrelage, parquet... par cases de 2 m, aussi sous terre (`peinture.gd` : ne jamais changer les numéros). Une carte se supprime depuis le menu « Éditeur de carte ».
- L'onglet « Labos entiers » (famille Labo) pose d'un clic un laboratoire vide : murs, salles, portes automatiques, étage, néons, toit. Sous terre, il creuse sa place dans la roche. Ce ne sont que des pièces de 4 m : chacune se gomme ou se remplace. Deux labos ou couloirs voisins s'alignent. Le bouton « Toits des labos » cache toits et étages dans l'éditeur seulement, pour voir et remplir l'intérieur.
- L'onglet « Camps » pose, déplace, donne à une faction ou supprime un camp d'esclaves ; gardes et esclaves s'y ajoutent, aux couleurs du propriétaire, et la gomme enlève chaque pièce. Une carte d'avant les camps les reçoit à l'ouverture, loin de ce qui y est posé (`Retouches.bagnes`). Contrôle d'une carte sans l'écrire : `godot --headless --path . res://tests/verifier_carte.tscn -- fichier.carte`.
- « Ouvrir une carte... », dans l'éditeur, passe aux cartes souterraines : cinq grandes grottes vides et la ville souterraine. On y creuse la roche, on règle sol et plafond, on y pose du matériel de labo, du sang, des corps, des lumières et des blobs ennemis. L'onglet « Accès », à la surface, pose la porte de chaque carte et sa carte d'accès. Une grotte n'existe en jeu que si sa porte est posée. La ville souterraine reste fermée en partie normale (`SousSols.ouvrir_ville()` l'ouvrira) ; « Jouer pour essayer » permet de la visiter.
- « En faire la carte du jeu » range la carte ouverte dans `cartes/jeu.carte`, dans le dossier du jeu : elle est alors proposée d'office pour tout nouveau monde. C'est ce fichier qu'il faut ajouter au dépôt pour la garder (et l'inclure si on exporte le jeu un jour).
- Une carte retouchée est un petit fichier `.carte` dans le dossier `cartes` à côté des sauvegardes. Dans une partie déjà commencée, la carte ne change plus : les retouches suivantes servent aux nouvelles parties.

## Armes

Une soixantaine, à fabriquer (Tab), à trouver dans les caisses et sur les morts, ou à acheter au marché. Chaque fiche dit ce que l'arme a de particulier.
- Corps à corps : couteau (triple dégâts dans le dos d'un zombie qui ne t'a pas vu), battes, haches, épées, masse qui assomme, tronçonneuse qui marche à l'essence...
- Tir : arcs et arbalètes silencieux ; pistolets, fusils, automatiques et lunette, avec chargeur. Une balle dans la tête fait double. Plus l'arme est bruyante, plus les zombies viennent de loin.
- À lancer : couteaux, haches et javelots se récupèrent en passant dessus ; grenades, cocktails Molotov, fumigènes, réveil qui attire les zombies, mines. Clic droit montre où ça tombera.
Code : `scripts/monde/combat.gd` (règles, côté hôte), `scripts/entites/projectile.gd`, `scripts/auto/armurerie.gd` (modèles faits par le code). Les réglages de chaque arme sont dans `DB.OBJETS`, avec leur légende.

### Pièges de la base

Construction, Défense : barbelés, tapis de pointes, mâchoires, tronc balancier, alarme, baril incendiaire, mine enterrée. Ils visent zombies et ennemis (le gibier aussi pour barbelés, pointes et mâchoires), jamais les joueurs ni leurs alliés ; seul le feu du baril brûle tout le monde. Les mâchoires et le tronc se retendent avec E.

Code : `scripts/monde/pieges.gd`, réglages dans la clé `piege` de `DB.CONSTRUCTIONS`. Essais : `tests/lancer.sh pieges`. Images : `etabli pieges` avec `--fixed-fps 60`.

## Événements au hasard

- En ville, de temps en temps : un ivrogne qui veut se battre, un sans-abri, un défi contre des zombies dans l'arène, un fêtard qui paie sa tournée à l'auberge, quelqu'un qui crie une quête. Sur les routes, un inconnu peut proposer un marché : lui dire non peut mal finir.
- Tous ceux qui donnent une quête peuvent être tués : Mado, les voyageurs des bivouacs, les demandeurs des villes et des routes. L'onglet « Regrets » apparaît alors à côté de Carte, avec la quête principale ou secondaire de chacun, et permet de les ressusciter.
- Des brigands ou une faction peuvent réclamer de l'argent avant d'attaquer.
- Jamais deux fois de suite le même événement. Réglages en haut de `scripts/monde/evenements.gd`.
- Bière et gnôle, dans certaines auberges : la vue tangue, et le verre de trop ressort.

## Tenues

- Construction, « Production » : la machine à coudre. On y fabrique casque, torse, gants, jambières et bottes, en tissu (le plus chaud), en cuir ou en ferraille (la plus solide). Le manteau se porte par-dessus.
- Tab, « Sac » : glisse une pièce sur son emplacement ou sur le personnage, ou clic droit dessus. Un objet glissé hors des cases tombe au sol (Ctrl : la moitié).
Armes et tenues s'usent, sans réparation possible : une arme (ou un outil) seulement en touchant un ennemi, une pièce de tenue seulement quand on reçoit des dégâts. À zéro, l'objet disparaît. Une barre dans la case montre l'état ; un objet usé se vend moins cher. Réglages : `DB.SOLIDITE`.

Code : `scripts/entites/tenue.gd` (dessin des pièces, taillées sur le corps par le code), `scripts/ui/vestiaire.gd`. Protection et chaleur dans `DB.OBJETS`, emplacements dans `DB.EMPLACEMENTS`.

## Potager et eau de pluie

- Construction, onglet « Cultures ». Potager : E pour semer (carottes, blé, maïs, citrouilles, baies, fleurs médicinales), arroser et récolter. Une graine suffit par potager ; la récolte en rend. On en trouve dans les hautes herbes et chez Basile.
- La terre garde l'eau une journée de jeu, moitié moins au désert. Sèche, la plante attend sans mourir. Dans la neige, elle pousse deux fois moins vite.
- Récupérateur d'eau de pluie : eau potable pour dix gourdes, à poser à ciel ouvert. Il sert aussi à arroser à moins de 15 m.
- Il pleut environ un jour sur deux, plus au marais, rarement au désert.
- Un blob « Jardinier » sème, arrose et récolte ; il ressème la dernière plante de chaque potager, ou les graines des coffres. « Éleveur » garnit les mangeoires et soigne les bêtes. « Tout faire » choisit lui-même.
Code : `scripts/monde/cultures.gd` (réglages en haut du fichier), plantes dans `DB.CULTURES`, pluie dans `scripts/monde/ciel.gd`.

## Véhicules

Vélo, scooter, moto, voiture, pick-up, avion et hélicoptère. E pour monter et descendre, Z Q S D pour conduire, Espace pour le frein à main, clic gauche pour le klaxon, F pour les phares. Hélicoptère : Espace monte, Ctrl descend. Avion : Z et S règlent les gaz, Espace lève le nez, Ctrl le baisse.
L'essence se trouve dans les épaves (E pour les fouiller), les caisses et au marché ; jerrican en main, maintenir E près du véhicule. La trousse à outils répare.
Code : `scripts/entites/vehicule.gd` (mouvement) et `scripts/monde/garage.gd` (règles, côté hôte). Réglages dans `DB.VEHICULES`.

## Coop

L'hôte choisit « Héberger une partie » ; les autres « Rejoindre un ami » avec son adresse IP.
En dehors du même réseau, l'hôte doit ouvrir le port UDP 24545 sur sa box, ou tout le monde peut utiliser un réseau privé du type Tailscale ou Radmin VPN.

En hébergeant, le bouton « Mode » choisit coop ou PvP ; l'hôte peut encore changer dans le menu Échap. En PvP :

- Coups, balles, flèches, explosifs, pièges, véhicules et compagnons blessent les autres joueurs, à 60 % des dégâts habituels (`PVP` dans `scripts/monde/combat.gd`).
- Tué par un joueur, on laisse son sac sur place et on se relève au point de départ, protégé 40 secondes ou jusqu'à son premier coup.
- Les autres joueurs n'apparaissent pas sur la carte. Leurs portes sont verrouillées et leurs constructions ne se démontent pas : il faut les faire sauter. Leurs coffres s'ouvrent si on arrive jusqu'à eux.

## Changer les dialogues

Menu du jeu, « Modifier les dialogues » : le dossier `DIALOGUES` s'ouvre (à côté de `JOUER.bat`, créé au premier lancement). Chaque fichier regroupe des personnages, chaque titre entre crochets une situation. On modifie, on enregistre, on reparle au personnage : pas besoin de relancer. Le mode d'emploi est dans `0 - LIRE D'ABORD.txt`. Ce dossier n'est pas dans le dépôt : une mise à jour n'y touche pas, elle ajoute seulement les nouveaux titres.

## Ajouter ses sons

Dépose un fichier `.ogg`, `.wav` ou `.mp3` dans `assets/sons` avec l'un des noms de [la liste](assets/sons/LISTE.md). Il est joué automatiquement.

## Organisation du code

- `scripts/auto/db.gd` : objets, recettes, constructions, créatures, quêtes. C'est là qu'on ajoute du contenu.
- `textes/*.txt` : les phrases d'origine de tous les personnages, lues par `scripts/auto/textes.gd`. Un nouveau dialogue s'écrit là, sous un titre, jamais dans le code : `Textes.hasard("Titre", {"prix": 5})`. L'essai `textes` vérifie que tout se répond. Pour un jeu exporté, ajouter `textes/*.txt` aux fichiers à inclure.
- `scripts/monde/` : génération de l'île, règles, sauvegarde. L'hôte décide de tout, les invités demandent.
- `scripts/entites/` : joueur, zombies, animaux, habitants.
- `scripts/entites/apparence.gd` : visages, coiffures, tenues et couleurs du survivant.
- `scripts/auto/commandes.gd` : actions et touches. Dans un texte, `{interagir}` affiche la touche du joueur.
- `scripts/monde/commerce.gd` : marchés, prix, achat et vente. Valeurs de base dans `db.gd` (`VALEURS`).
- `scripts/monde/elevage.gd` : blessures, soins, repas, production et naissances des animaux, compagnon unique et retour à la base. Les durées sont en haut du fichier.
- `scripts/ville/` : la grande ville. `plan_ville.gd` (rues et terrains), `batiment.gd` et `meubles.gd` (murs et intérieurs), `societe.gd` (population et ressources, sans affichage), `ville.gd` (les relie au monde), `paroles.gd` (ce que disent les habitants, selon la ville).
- `scripts/ui/` : interface.
- `tools/icones.tscn` : refait les icônes après l'ajout d'un objet.
- `tools/personnages_realistes.py` puis `.tscn` : refabrique têtes, vêtements, coiffures et barbes des survivants ; `tools/corps_realistes.py` puis `.tscn` : les zombies (réglages dans `corps_catalogue.py`). Il faut le paquet npm `ara3d-data` 1.4.0 (variable `ARA3D_DATA`, vers son dossier `assets`).
- `scripts/monde/regrets.gd` : donneurs de quêtes tués et onglet « Regrets ». Un `Pnj` créé avec `"cle"` (nom unique) et `"quete": {"genre": "principale" ou "annexe", "titre"}` devient tuable, regretté et ressuscitable ; c'est la place prévue pour les personnages de l'histoire.
- `scripts/monde/factions.gd` : relations, dettes, dons, guerres. `scripts/ville/gouvernement.gd` : achat, conquête, réglages du maître, défenses, assauts. `scripts/entites/soldat.gd` : hommes en armes. `scripts/ui/page_royaume.gd` : l'onglet « Royaume ». Les prix et les seuils sont en haut de ces fichiers et de `societe.gd`.
- `scripts/monde/crochetage.gd` : compétence de crochetage (durée, chance, bruit par sorte de serrure). Les coffres fermés des maisons sont le dernier meuble de `batiment.gd` (`_coffre`) et s'ouvrent par `fouille.gd`.
- `scripts/monde/nations.gd` : la vie du monde sans le joueur (PIB, équipement des gardes selon la richesse, commerce entre voisines, guerres entre factions, villes éteintes puis repeuplées). Tous les réglages sont en haut du fichier.
- `scripts/monde/bagnes.gd` : les camps d'esclaves (place, capture, ordres, évasion, révolte), avec `scripts/entites/geolier.gd` et `esclave.gd`. Réglages en haut du fichier.
- `scripts/ville/prison.gd` : la prison de chaque ville (cellule, gardien, affaires saisies, évasion, amende) et les boîtes aux lettres devant ses portes, où on paie la faction. Les durées et les prix sont en haut du fichier.
- `scripts/ville/chantiers.gd` : ce que le maître d'une ville y bâtit et démolit (coûts dans `db.gd`, `BATISSES`). `scripts/monde/fondations.gd` : fonder une ville. `scripts/monde/recrues.gd` et `scripts/entites/survivant.gd` : rescapés à aider, habitants enlevés.
- Le catalogue de l'éditeur (`catalogue.gd`, `catalogue_donnees.gd`, `assets/models/packs`) est fabriqué par `tools/catalogue_assets.py` puis `.mjs`, et les images par `tools/vignettes.tscn`. Une carte retient le nom du modèle : ne jamais enlever ni redimensionner une ligne existante, seulement en ajouter. Les images sont à refaire après chaque ajout.
- `scripts/monde/labos.gd` : les plans des labos entiers, dessinés en lettres (légende en haut du fichier). Bâtiments où l'on entre : `Batiment.PLANS` et `PlanVille.STYLES` ; leur ordre donne leur graine, donc ajouter seulement à la fin.
- `scripts/monde/generateur_monde.gd` : la grande carte (relief, milieux, routes, emplacement des lieux). `retouches.gd` : ce que l'éditeur y change. `editeur.gd` : l'éditeur. `presences.gd` : les créatures qu'on y a posées, vivantes en jeu. Un nouveau véhicule, zombie, animal ou butin ajouté à `DB` apparaît tout seul dans l'éditeur.
- `scripts/monde/sous_sol.gd` : forme des cartes souterraines (ne jamais modifier une ligne existante de `PLANS`, en ajouter à la fin). `sous_sols.gd` : portes, cartes d'accès, chargement. `labo.gd` : labo, horreur, lumières, portes.
- `scripts/monde/terrain.gd`, `nature.gd`, `paysage.gd` : affichent le sol, la végétation, puis les maisons, tours et grottes, morceau par morceau autour des joueurs. `plan_grotte.gd` et `tour.gd` fabriquent grottes et immeubles éventrés.
- Les monstres des grottes sont dans `DB.ZOMBIES` (`"boss": true`), leur comportement à la fin de `scripts/entites/zombie.gd`.
- `tests/perf.tscn` : images par seconde ; `-- monde` fait le tour des milieux.
- `scripts/monde/negoce.gd` et `scripts/entites/acheteur.gd` : visiteurs qui achètent aux villes des joueurs (`scripts/ui/rayon_commerce.gd` : ce qu'on met en vente).
- `tests/lancer.sh` : essais automatiques (`tests/lancer.sh coop` pour un seul groupe).

Les licences des modèles et polices sont dans [CREDITS.md](CREDITS.md).
