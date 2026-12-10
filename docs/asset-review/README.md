# Revue des modèles 3D

Les 165 GLB ont été examinés individuellement sous deux angles dans Blender 5.0.1. Les 136 modèles dotés d'un budget de triangles le respectent. Godot 4.7.2 a chargé et instancié les 165 modèles avec leurs surfaces.

- [Inventaire modèle par modèle](models.csv)
- Planches de contrôle [01](models-01.jpg), [02](models-02.jpg), [03](models-03.jpg), [04](models-04.jpg), [05](models-05.jpg), [06](models-06.jpg) et [07](models-07.jpg)
- [Huit vues en jeu](in-game.jpg) sélectionnées parmi 60 captures

La référence visuelle est la lisibilité de *How to Fish* à distance de jeu. Les silhouettes restent simples, les facettes lisibles et les détails utiles (étiquettes, chapeaux, cornes, bord des verres) prennent peu de place. Les teintes du bois, du laiton et du désert appartiennent à la palette western du projet. Les planches Blender montrent les couleurs des matériaux. Le montage Godot montre l'éclairage, les textures et les pièces assemblées par le jeu. [Captures officielles de How to Fish](https://store.steampowered.com/app/4001890/How_to_Fish/)

## Corrections

- 27 modèles régénérés avec des corrections. Les animaux ont des attaches plus cohérentes et les fleurs du figuier de Barbarie sont fixées à leurs raquettes.
- Les chanfreins restent sous la demi-épaisseur de chaque boîte. Les assemblages du mobilier, de la fenêtre, du battant et de la mesa évitent les faces répétées identifiées.
- Les sept verres concernés suivent le profil de leur cavité. Le liquide possède son propre fond et conserve le pivot utilisé pour le remplissage.
- Les triangles de surface nulle ont été retirés des modèles de ville concernés. Le scan après génération en compte zéro sur l'ensemble des modèles.

## Limites du contrôle

L'inventaire relève encore des triangles coïncidents dans quatre modèles de référence. Ils ont une orientation, un matériau ou des UV différents. Le GLB des habitants superpose également des variantes que Godot sélectionne à l'instanciation. La planche montre une tenue assemblée. Le jeu complète la coque partielle de l'écurie avec son propre doublage, visible sur la capture intérieure.

L'inspection isolée porte sur deux angles par modèle. Les captures Godot couvrent des scènes représentatives, et les vérifications de navigation, de collision et d'animation proviennent des tests existants.
