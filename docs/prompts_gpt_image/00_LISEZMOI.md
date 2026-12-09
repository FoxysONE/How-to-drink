# Prompts GPT Image : HOW TO DRINK

Ce dossier contient tous les prompts pour générer avec **GPT Image** les images de référence de chaque asset du jeu.
Ces images servent à trois choses :
1. **Refaire les modèles 3D** proprement, dans Blender ou via un outil « image vers 3D ».
2. Produire l'**interface** (icônes) et le **marketing Steam**.
3. Garder une **direction artistique unique** pour tout le jeu.

## Fichiers
| Fichier | Contenu | Nb de prompts |
|---|---|---|
| 01_ville_batiments.md | Bâtiments de la ville : façades, saloon extérieur, bâtiments utilitaires | 22 |
| 02_saloon_architecture.md | Modules du saloon : murs, sols, portes, escaliers, bar, scène | 16 |
| 03_mobilier_props.md | Meubles et objets interactifs ou décoratifs | 40 |
| 04_personnages.md | Joueur, clients, employés, PNJ, pièces modulaires | 26 |
| 05_decor_nature.md | Désert, végétation, rochers, chariots, animaux | 20 |
| 06_cave_salle_secrete.md | Cave, tonneaux de collection, salle secrète, mini-jeux | 22 |
| 07_interface_icones.md | Icônes HUD, boissons, améliorations, rôles, émotions, succès | 18 planches |
| 08_textures_materiaux.md | Textures optionnelles (trim sheets, sol, ciel) | 8 |
| 09_steam_marketing.md | Capsules Steam, key art, captures promo | 9 |

## Comment utiliser un prompt
1. Ouvrez GPT Image et **joignez `assets/logo/logo.png` comme image de référence de style** (recommandé : c'est notre ancre visuelle).
2. Copiez le **BLOC DE STYLE** ci-dessous, puis collez le prompt de l'asset à la suite.
3. Formats : **1024×1024** pour un objet seul, **1536×1024** pour une planche (turnaround ou plusieurs vues).
4. Enregistrez l'image retenue sous **`assets/concepts/<catégorie>/<ID>.png`** (ex. `assets/concepts/ville/V01_saloon_facade.png`).
   Je reprends ensuite chaque concept pour construire le modèle 3D.

### Deux types de prompts
- **[FICHE]** : une planche avec vues de face, de côté, de dos et 3/4. Idéale pour remodeler à la main dans Blender.
- **[3/4]** : un seul objet en vue 3/4, isolé. Idéal pour les outils image vers 3D (Tripo, Meshy, Hunyuan3D…), qui veulent une seule vue propre.

Pour un asset important, générez les deux.

## BLOC DE STYLE (à coller en tête de chaque prompt)
```
Style: stylized low-poly 3D game asset, faceted flat-shaded polygons, chunky simple shapes with slightly
caricatural proportions, clean readable silhouette, matte materials, no realistic texture detail, subtle
color variation per face only. Warm cozy Wild West mood, soft warm studio lighting from top-left, soft
contact shadow, gentle ambient occlusion. Color palette limited to: wood brown #6B4226, dark wood #4A2C1A,
light wood #9C6B3F, sand beige #E8D5B0, ochre #C8892E, brick red #A4452C, sage green #8FA37E,
charcoal #2B2724, golden yellow #E0B54A, cream #EFE3C8. Plain light warm-grey background (#D9D2C5),
centered, full object visible, no cropping, no text, no watermark, no logo, no people unless asked.
Same art style as the attached "How to Drink" logo.
```

### Ajout pour une [FICHE] (à coller après le prompt)
```
Layout: orthographic model reference sheet, 4 views of the SAME object side by side on one row:
front view, left side view, back view, 3/4 perspective view. Identical scale and design in every view,
evenly spaced, thin neutral ground line, no labels.
```

### Ajout pour un [3/4] (à coller après le prompt)
```
Single object only, 3/4 top-front perspective view (about 30° from above), isolated on the plain
background, entire object in frame with margin, no ground clutter.
```

## Règles à respecter (important pour Steam et la cohérence)
- **Aucune marque, aucun logo existant, aucun jeu existant** cité dans les prompts : on ne copie personne.
- **Boissons 100 % fictives** : pas de marques réelles, pas d'étiquettes d'alcool réelles, pas de procédé de fabrication réel.
- **Pas de violence graphique** : les armes restent des accessoires décoratifs ou des jouets (pistolets à bouchon, pistolets à eau).
- **Pas de jeux d'argent** : cartes, dés et jetons sont décoratifs, sans mises.
- Le **texte dans les images** est à éviter (GPT Image se trompe souvent). Les enseignes sont ajoutées en 3D dans le jeu.
- Les visuels générés par IA doivent être **déclarés sur Steam** (voir ASSET_LICENSES.md).

## Échelle de référence (pour la 3D)
Porte : 2,2 m · étage : 4 m · personnage : environ 1,8 m (tête volontairement grosse) · table : 0,78 m · comptoir : 1,07 m · chaise (assise) : 0,46 m.

## Modèles de référence existants
Voir `assets/ref-models/REF_MODELS.md`. La colonne **Réf** de chaque prompt indique le modèle déjà disponible qu'on peut réutiliser ou découper (licence CC-BY à confirmer et à créditer).
