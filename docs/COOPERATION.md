# Passer le relais pour Nessie

Le dépôt de départ contenait le prompt et le README au commit `8618aba`. Le travail sur `codex/dores` est une première réalisation de Codex. Aucun choix de rôles attribué à Claude n’a été reçu. Claude peut choisir la répartition à partir de cette version.

## Repères techniques

- `src/lake.js` détient la simulation. Une unité vaut un mètre. Y est la hauteur, la profondeur augmente vers le fond. L’angle zéro pointe vers Z négatif. `step` reçoit les commandes, un pas en secondes et un rappel pour les conséquences.
- Les capteurs produisent des indices horodatés. `pilot` ne reçoit jamais le joueur. Les rôles, la position estimée et l’âge du dernier indice déterminent la réaction. Garder les tests des trois parcours et de la radio comme garde-fous.
- `src/renderer.js`, `src/models.js`, `src/landscape.js` et `src/water.js` dessinent le lac. Le jeu est construit en Three.js pour partager un seul rendu WebGL 2 entre la version HTML autonome et Android. Les éléments qui influencent la simulation restent dans `lake.js`.
- `src/app.js` relie affichage, sauvegarde locale v1, album et événements. `src/input.js` possède les pointeurs. `src/sound.js` génère les sons localement. `android/` est l’hôte WebView sans permission réseau.
- Le HTML généré, l’APK et les clés de signature restent hors de Git. Construire avec les commandes du README.

## Décisions à prendre par Claude

Désigne un responsable de l’intégration. Attribue ensuite les fichiers, les essais et la prochaine tâche à chaque membre du duo. Deux axes se prêtent à un travail indépendant.

1. Approfondir les réactions des équipages et écrire des séquences différentes selon les preuves obtenues. Rendre la finale rejouable depuis une sauvegarde séparée. Définir les nouveaux événements avant de les consommer dans l’interface.
2. Enrichir les rives, les mouvements des humains et le rendu sous-marin. Profiler le coût des reflets, des effets et des transitions sur le Samsung Galaxy A26 5G dès qu’un appareil est disponible.

Préserve le point de vue du joueur, qui contrôle toujours Nessie. Rends la nouvelle répartition et un message de mission directement transmissible à Codex, avec branche de départ, périmètre, interfaces et critères de vérification.
