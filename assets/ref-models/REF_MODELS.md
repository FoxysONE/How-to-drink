# Modèles de référence (dossier fourni par le directeur créatif)

Les 12 archives viennent de Sketchfab et **ne contiennent aucun fichier de licence**.
Les licences ci-dessous ont été retrouvées le 2026-12-10 via l'API publique de Sketchfab, en cherchant par nom.
**« Probable »** signifie que plusieurs modèles portent le même nom : il faut **confirmer la page exacte** du téléchargement.

> **CC Attribution (CC-BY 4.0)** : usage commercial autorisé, modification autorisée, **crédit obligatoire** (auteur, titre, lien, licence) dans les crédits du jeu et sur la page Steam.
> Si l'un d'eux s'avère **NonCommercial (NC)**, il est **interdit** dans un jeu vendu.

Aperçus : `previews/<nom>.png`. Script d'aperçu et d'inventaire : `tools/refs/preview_ref.py`.

| Archive | Contenu (objets) | Triangles | Auteur / licence | Certitude | Utilisation conseillée |
|---|---|---|---|---|---|
| saloon.zip | Saloon 2 étages : murs, balcon (Emelet), escaliers (Lepcso), comptoir (Pult), étagère (Polc), toit, porte, fenêtres | 6 k | dddzzz ou BConnolly · CC-BY | Probable, à confirmer | **Base de la structure du saloon** (V01–V03, S06, S08–S10). Retexturer avec notre palette. |
| wild-west-town-low-poly.zip (CITY.fbx) | Ville entière : environ 970 objets (bâtiments, hôtel, rails, rochers, végétation, barils) | 129 k | arielalves · CC-BY | Probable (nom exact) | **Découper les bâtiments** (banque, hôtel, magasin…) et les rails. Textures manquantes : les recolorer. |
| low-poly-western.zip | Mountain 1-4, Cactus 1-4, Rock/BrownRock, Wagon, Barrel, Box, Cloud, Bird, Dynamite, arme | 17 k | gallacs · CC-BY | Probable (nom exact) | **Montagnes et falaises de fond**, cactus, rochers, chariot, nuages. Ne pas utiliser la dynamite ni l'arme. |
| old-west-fort-asset-pack.zip | fort-gate, fort-fence, stables, guard-tower, tents, barrel, crate, bucket, campfire, axe, knife, rifle, revolver, tnt | 70 k | jsabbott · CC-BY | Sûr (nom unique) | **Écurie** (V10), tonneau, caisse, seau, feu de camp. Les armes sont exclues (non létal). Le pack est lourd : à décimer. |
| low-poly-water-tower-rustic-wooden-structure.zip | Château d'eau | 2,2 k | marishka1611 · CC-BY | Sûr | **V17, à utiliser presque tel quel.** |
| low-poly-windmill.zip | Éolienne de pompage | 1,3 k | à confirmer · CC-BY | Incertain (nom ukrainien) | V18. |
| low-poly-broken-wooden-fence-rustic-barrier.zip | Clôture cassée | 80 | marishka1611 · CC-BY | Sûr | D06, limites du monde. |
| low-poly-sheriff-wild-west-character.zip | Shérif (1 mesh) | 1,9 k | marishka1611 · CC-BY | Sûr | Référence de proportions et de topologie seulement : style plus réaliste que notre charte (têtes surdimensionnées). |
| low-poly-farm-v2.zip | Ferme complète : grange, éolienne, clôtures, arbres, vaches, cochons, tracteur, potager | 49 k | Edwin3D · CC-BY | Probable | Clôtures, arbres, animaux. **Pas le tracteur** (anachronique). |
| low-poly-chicken.zip | Poulet | 1,3 k | pangolinbc · CC-BY | Probable | D11 (animaux de ville). |
| low-poly-duckling.zip | Caneton | 0,7 k | pangolinbc · CC-BY | Probable | D11. |
| beer-bottle-psx.zip | Bouteille style PSX | 0,2 k | à confirmer · CC-BY | Incertain | Forme de bouteille à retexturer en boisson fictive. |

## Action requise du directeur créatif
1. Pour chaque archive, retrouvez **l'URL Sketchfab exacte** du téléchargement (historique du navigateur) et notez-la ici.
2. Vérifiez que la licence affichée est bien **CC Attribution** (et non NonCommercial).

Tant que ce n'est pas confirmé, ces modèles restent des **références de travail** et ne doivent pas figurer dans une version publiée.

## Règles d'intégration
- Les originaux restent ici (zips). Les versions adaptées seront exportées en GLB dans `assets/models/` par un script de conversion reproductible (`tools/refs/`).
- Recoloration selon la palette d'ART_DIRECTION.md (matériaux nommés par clé de palette).
- Chaque modèle intégré reçoit une ligne dans `ASSET_LICENSES.md` avec le crédit complet.
