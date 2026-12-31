# Crédits et licences

Tout ce qui est utilisé ici autorise la vente du jeu. Presque tous les modèles sont en CC0 (domaine public) : citer les auteurs n'est pas obligatoire, on le fait quand même. Exception : les véhicules à conduire, sous licence Apache 2.0, dont il faut garder la mention et le fichier de licence dans le jeu vendu.

| Quoi | Auteur | Licence |
|---|---|---|
| Arbres, rochers, herbe (`foret`), ressources, armes et outils (`ressources`, `armes`), mobilier (`decor`) | Kay Lousberg, KayKit, www.kaylousberg.com | CC0 1.0 |
| Maisons (`maisons`), tentes, feux, plantes (`nature`) | Kenney, www.kenney.nl | CC0 1.0 |
| Meubles (`mobilier`) et textures de murs, sols et tissus de la ville (`textures/ville`) | Poly Haven, polyhaven.com : James Ray Cock, Kirill Sannikov, Patrik Pangerl, John Malcolm, Kuutti Siitonen, Rico Cilliers, Ulan Cabanilla, Fran Calvente, Flo Tasser, Amin, Ethan Place, Rob Tuytel, Charlotte Baglioni, Dimitrios Savva, Amal Kumar, Jenelle van Heerden, colormass | CC0 1.0 |
| Textures du sol : herbe, terre, roche, grès, neige (`textures/sol`) | Poly Haven (polyhaven.com) et ambientCG (ambientcg.com) | CC0 1.0 |
| Voitures, réverbères, feux, bennes, château d'eau (`rue`) | Kay Lousberg, KayKit, www.kaylousberg.com | CC0 1.0 |
| Grottes, immeubles en ruine, cristaux, relief et routes | Fabriqués par le code du jeu (`scripts/monde`) | Au projet |
| Bâtiments, remparts, pavés et autres meubles de la ville | Fabriqués par le code du jeu (`scripts/ville`) | Au projet |
| Blobs, étal, enclos, mangeoire, clôture, ramure | Fabriqués par le code du jeu (`scripts/entites/corps_blob.gd`) | Au projet |
| Grottes, ville souterraine, portes et cartes d'accès, matériel de labo, sang, blobs ennemis | Fabriqués par le code du jeu (`scripts/monde/labo.gd`, `sous_sol.gd`) | Au projet |
| Armes à feu, explosifs, munitions et plusieurs armes de mêlée | Fabriqués par le code du jeu (`scripts/auto/armurerie.gd`) | Au projet |
| Personnages, zombies, animaux | Quaternius, quaternius.com | CC0 1.0 |
| Tigre, puma, panthère noire (corps) | cdgramos, opengameart.org/content/tiger ; pelages dessinés par `tools/greffe_animaux.py`, squelette et animations du loup de Quaternius | CC0 1.0 |
| Ours brun, ours polaire (corps) | Phelippeau Rudy, opengameart.org/content/white-bear-low-poly ; même traitement | CC0 1.0 |
| Sanglier (corps) | opengameart.org/content/low-poly-3d-pig, remodelé ; même traitement | CC0 1.0 |
| Vélo, scooter, moto, voiture, pick-up, avion, hélicoptère (`vehicules`) | munimtechnologies, paquet npm `munim-maps-vehicles` 0.5.0 ; modèles découpés en pièces mobiles et recolorés (`tools/decoupe_vehicules.py`) | Apache 2.0, à citer (`assets/models/vehicules/LICENCE-APACHE-2.0.txt`) |
| Catalogue de l'éditeur (`packs`) : meubles, cuisine, rues, donjon, village, forêt, armes, matériaux | Kay Lousberg, KayKit, www.kaylousberg.com ; Isa Lousberg, Tiny Treats (`logis`) | CC0 1.0 |
| Catalogue de l'éditeur (`packs`) : immeubles, usines, routes, trains, voitures, nourriture, nature, meubles | Kenney, www.kenney.nl | CC0 1.0 |
| Catalogue de l'éditeur (`packs/engins`) : chars, robots, vaisseaux, cristaux | Quaternius et Kenney | CC0 1.0 |
| Épaves et accessoires (`props`) | Kenney et Quaternius | CC0 1.0 |
| Polices Barlow et Barlow Condensed | The Barlow Project Authors | SIL OFL 1.1 (`assets/polices/LICENCE-OFL.txt`) |
| Police Alegreya | The Alegreya Project Authors | SIL OFL 1.1 (`assets/polices/LICENCE-OFL.txt`) |
| Textures et pictogrammes de l'interface (`assets/interface`) | Faits pour le jeu (`tools/textures_interface.py`, `tools/pictos_interface.mjs`) | Aucune image extérieure |
| Bruits (`sons`) : pas, coups, tirs, zombies, portes, animaux... | Kenney (www.kenney.nl) et auteurs d'OpenGameArt et de Freesound, réunis par Chris Wu dans le paquet npm `game-sound-effects` 0.2.6 ; découpés, mélangés et retouchés par `tools/sons.py` | CC0 1.0 |
| Moteurs du vélo, du scooter, de la moto, de la voiture et du pick-up, tronçonneuse, cordes d'arc | Calculés par `tools/sons.py` | Au projet |
| Prouts | Max | Au projet |
| Moteur Godot | Godot Engine contributors | MIT |

Les modèles ont été récupérés dans les paquets npm `@nice2dev/assets-3d-games` 1.1.0 et `@netforge/asset-library-files` 0.2.0, qui redistribuent ces packs en indiquant leur licence CC0, puis convertis en GLB standard pour Godot. Le catalogue de l'éditeur (`packs`) en vient aussi, avec `@nice2dev/assets-3d` 1.0.0 ; ses couleurs sont assombries par `tools/catalogue_assets.mjs`. Les meubles et textures de Poly Haven viennent du paquet npm `fitout-assets` 1.2.0, les textures du sol du paquet `aframe-enviropacks` 0.10.0.

Les corps des zombies (`corps`) et des survivants (`humains`) viennent de MakeHuman : maillage de base, silhouettes, peaux, yeux, vêtements, chaussures et cheveux, CC0 1.0 (Data Collection AB, Joel Palmius, Jonas Hauquier ; paquets de la communauté : Margaret Toigo, Elvaerwyn, culturalibre, RehmanPolanski, aethelraed, mindfront, wdg). Récupérés dans le paquet npm `ara3d-data` 1.4.0 (sans ses animations CMU, qui ne sont pas CC0), puis transformés par `tools/corps_realistes.py` et `tools/personnages_realistes.py` : plaies, sang, déchirures, usure et barbes sont faits maison.
