# Noms de sons reconnus

Un fichier par nom, en .ogg, .wav ou .mp3. Variantes possibles : `pas_1.ogg`, `pas_2.ogg` jusqu'à 8. Les volumes se règlent dans `scripts/auto/sons.gd`.

Pour remplacer un bruit, déposer le nouveau sous le même nom (et supprimer les anciennes variantes `_1`, `_2`...). Presque tout est fourni par `tools/sons.py` ; **il manque encore** : blob, blobage, blob_frappe, blob_capture, vomi, captif_appel, appel, embuscade, objectif, cerf, biche, alpaga, apprivoise.

| Nom | Quand |
|---|---|
| pas, pas_neige, pas_dur, pas_bois, pas_sable, pas_boue, pas_eau | Chaque pas, selon le sol (`pas` = herbe et terre, `pas_dur` = route, ruine, grotte) |
| pas_zombie | Pas traînant des zombies sur l'herbe |
| zombie_rale | Râle d'un zombie, de temps en temps ; plus souvent quand il court après quelqu'un |
| demarreur, derapage | Voiture qui démarre, pneus qui crissent sur la route |
| frappe | Coup dans le vide ou début d'attaque |
| impact_chair | Coup reçu par une créature ou un joueur |
| coup_bois, coup_pierre | Hache sur un arbre, pioche sur un rocher |
| arbre_tombe, roche_cassee | Fin de la récolte |
| ramasser | Ramassage au sol |
| arc, fleche_plantee, fusil | Tir |
| tir_pistolet, tir_revolver, tir_mitraillette, tir_fusil_assaut, tir_carabine, tir_fusil_precision, tir_mitrailleuse, tir_fusil (à pompe), tir_fusil_double, tir_canon_scie | Le son propre à chaque arme à feu. S'il manque, le jeu joue `fusil` |
| tir_arc, tir_arc_long, tir_arbalete, tir_arbalete_poing, tir_fronde | Pareil pour les armes à corde. Sinon, `arc` |
| tir_lance_grenades, tir_lance_roquettes, tir_lance_flammes | Lanceurs. Sinon, `arc`, `explosion` et `feu` |
| silencieux | Pistolet à silencieux |
| recharger, vide | Rechargement (ou `recharger_pistolet`, `recharger_revolver`...), détente quand il n'y a plus rien |
| lancer, rebond | Objet lancé, grenade qui rebondit |
| explosion, brasier, feu | Explosion, cocktail Molotov qui s'enflamme, flammes |
| leurre | Sonnerie du réveil piégé |
| piege_machoires, piege_balancier, piege_declic, piege_tendu | Mâchoires qui claquent, tronc qui part, déclic d'une mine ou d'un baril, piège qu'on retend. Sinon, `coup_bois` |
| alarme | Boîtes de conserve qui s'entrechoquent quand un ennemi touche la ficelle |
| tronconneuse | Tronçonneuse qui coupe |
| construction, destruction, porte, coffre, cage | Base et camp |
| pluie | La pluie qui tombe, en boucle (un son régulier de quelques secondes ; le jeu le baisse sous un toit) |
| fabriquer, manger, boire, eau | Craft et survie |
| joueur_blesse, joueur_mort | Joueur |
| zombie_repere, zombie_attaque, zombie_mort, horde | Zombies |
| captif_appel | Quelqu'un attaché à un poteau appelle à l'aide |
| prout_1 à prout_7 | Un joueur se baisse (sons de Max, déjà en place). Le nombre est réglé par `SONS` dans `scripts/monde/prouts.gd` |
| assomme | Coup sourd par derrière, le corps tombe |
| zombie_hurlement, zombie_acide | Cri de la hurleuse, jet acide et gonflé qui éclate |
| loup_attaque, chien_attaque, cerf_attaque, biche_attaque, renard_attaque, sanglier_attaque, puma_attaque, panthere_attaque, tigre_attaque, ours_attaque, ours_blanc_attaque, cheval_attaque, ane_attaque, vache_attaque, taureau_attaque, alpaga_attaque, chien_alerte (il grogne), animal_mort, apprivoise | Animaux |
| blob | Un blob dit « blob » (prévois plusieurs variantes, c'est le son qu'on entendra le plus) |
| blobage | Bruits absurdes derrière la porte fermée à clé quand un habitant « blobe » (casserole, canard, ressort... jamais rien d'explicite) |
| blob_frappe, blob_capture | Blob qui prend un coup, blob capturé ou acheté |
| vente, achat | Marché |
| clic, objectif | Interface |
| soldat_mort, cloche | Guerre : soldat abattu, cloche d'alarme d'une ville |
| bandit_mort, voyageur_mort, appel, embuscade | Pillards : l'un d'eux abattu, quelqu'un crie « À l'aide ! », le piège se referme |
| moteur_scooter, moteur_moto, moteur_voiture, moteur_pickup, moteur_avion, moteur_helico | Moteur, joué en boucle (prévois un son régulier de quelques secondes ; le jeu le rend plus aigu quand on accélère) |
| moteur_velo | Roue libre et chaîne du vélo, en boucle |
| portiere, enfourcher | Monter ou descendre d'un véhicule |
| klaxon, sonnette, choc_vehicule | Klaxon, sonnette du vélo, choc ou créature renversée |
| essence, siphon, reparer | Verser un jerrican, fouiller une épave, réparer |
| vomi | On a trop bu |
| arene | Le gong et la foule au début d'un combat d'arène |
