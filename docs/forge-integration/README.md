# Intégration progressive de l'Asset Forge V2

Pilote sur `asset-integration/v2`, base du jeu `4dce94f`, exports issus du commit Forge `71211c0`. La sélection a été faite à partir du handoff, des huit manifestes, du navigateur et des galeries de la Forge.

## Mobilier intégré

| Export | Utilisation | Vérification |
| --- | --- | --- |
| `bar_counter` | Deux segments droits du bar | Plateau à 1,10 m, test du collider et du service au robinet |
| `table_round` | Tables des clients | Pivot au sol, collider et accès aux places depuis le navmesh |
| `chair_saloon` | Chaises des tables et chaise isolée | Pivot au sol, collider des places et commande des clients |

Les nouveaux GLB sont installés dans `assets/forge_pilot/` à partir de Git par `tools/import_forge_pilot.py`. Le jeu active explicitement les couleurs de sommets pour la palette Forge. Les placements, les collisions, les points d'interaction et les identifiants de sauvegarde existants sont conservés. Le capuchon du bar, le meuble arrière, le tabouret et le tonneau restent sur leurs versions historiques. Vérification visuelle effectuée dans le saloon. [Avant](furniture-before.jpg) · [Après](furniture-after.jpg)

Pour revenir immédiatement au mobilier historique, lancer le jeu avec `HTD_LEGACY_FURNITURE=1`. Les fichiers historiques restent à leurs chemins habituels.

## Mesures dans le jeu

Godot Forward+, RTX 4060 Ti, 1600 × 900, qualité moyenne, VSync désactivée. Le banc charge `scenes/game.tscn`, place exactement 26, 35 puis 50 résidents dans le monde, et relève 240 images après 30 images d'échauffement par vue. Le planificateur et les arrivées sont suspendus pour maintenir les cohortes. La mesure porte sur le rendu dans le jeu à population contrôlée. Les variations de temps et de primitives de la rue peuvent inclure des éléments dynamiques.

| PNJ | Saloon appels | Saloon triangles | Saloon ms/image | Rue appels | Rue ms/image | VRAM rapportée |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 26 | 632 → 615 | 132 062 → 135 058 | 1,50 → 1,52 | 2 036 → 2 017 | 2,44 → 2,38 | 257 → 257 Mio |
| 35 | 632 → 615 | 132 062 → 135 058 | 1,62 → 1,53 | 2 067 → 2 048 | 2,59 → 2,60 | 259 → 259 Mio |
| 50 | 630 → 613 | 131 598 → 134 594 | 1,62 → 1,64 | 2 133 → 2 114 | 3,15 → 2,96 | 263 → 263 Mio |

Le mobilier réduit systématiquement les appels côté saloon. Les trois mesh swaps augmentent le nombre de triangles mesuré dans cette vue. Le temps par image ne montre pas de gain reproductible sur cet essai. Pour relancer, activer `HTD_FURNITURE_BENCHMARK=1` et `PERF_Q=1` puis exécuter `tools/perf_lab.ps1` avec et sans l'option de retour. Les captures sont écrites dans `builds/`.

## Prochains lots et retours à la Forge

- **Construction.** Le manifeste de 77 entrées couvre les meubles et les objets de service. Les 64 meubles ne sont pas publiés dans ce pilote. Le système actuel prend en charge sol et mur. Le plafond, les correspondances d'identifiants, les traductions, le prix, le confort et les variantes de matériaux doivent être validés avant d'activer les entrées. Conserver les clés historiques, dont `clock` et `frame`, lors du raccordement des icônes et des modèles. Les formes composées demandent une vérification par le placement et la navigation.
- **Personnages.** Le rendu courant regroupe déjà les personnages en une surface. Mesurer un pilote Forge qui utilise deux surfaces et inspecter les 14 clips ainsi que les changements de tenue avant remplacement.
- **Bâtiments.** Tester d'abord une entrée en bâtiment, le battement de la porte, le chemin jusqu'au point d'interaction et la continuité d'un étage avec le navmesh du jeu.
- **Animaux, environnement et sprites.** Intégration en attente. Tester les pivots animés et les gabarits en ville, puis les recadrages des sprites à leur taille réelle.
- **Mobilier.** Le bois baked adopte une finition mate différente des éléments texturés voisins. Harmoniser le capuchon et contrôler le raccord au meuble de service avant d'étendre le lot. Vérifier le dessus du comptoir et la hauteur d'assise lors du prochain playtest.
