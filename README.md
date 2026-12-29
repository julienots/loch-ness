# Nessie — Hors champ

*Octobre 1987, Écosse. Tu es Nessie. Vingt paires de jumelles scrutent la mauvaise baie. Tu es juste sous leurs pieds.*

Projet de jeu d’aventure 3D en monde ouvert pour Android, pensé pour le Samsung Galaxy A26 5G. Tu incarnes Nessie. Pêcheurs, photographes et scientifiques te cherchent dans tout le loch. À toi de disparaître dans les profondeurs, de les envoyer sur une fausse piste ou de sortir la tête de l’eau juste le temps de faire la une.

![Nessie surgit devant les photographes à Dores](docs/nessie.jpg)

## Version jouable 0.1

C’est une première aventure courte. Tu peux nager où tu veux, suivre les neuf étapes de la campagne ou laisser les photographes te courir après. Le losange doré indique la prochaine étape. Ouvre la carte pour situer les bateaux. La partie reprend après le générique.

| Action | Téléphone en paysage | Clavier |
| --- | --- | --- |
| Nager et tourner | Joystick gauche | Flèches ou ZQSD / WASD |
| Regarder autour de soi | Glisser à droite hors des boutons | Glisser avec la souris |
| Plonger et remonter | Flèches près des vagues | C et E |
| Créer une diversion | Bouton vague | Espace |
| Accélérer | Double flèche | Maj |
| Suspendre | Pause ou retour Android | Échap |

**Essaie trois passages à Dores.** Plonge sous la barque et remonte derrière le rocher. Lors d’une deuxième visite, frappe l’eau puis change de cap en plongée. Enfin, sors le cou bien en face de l’équipage et consulte le cliché dans l’album.

![Point de départ de la première mission](docs/dores.jpg)

## Construire la version hors ligne

Depuis la racine du dépôt avec Node.js 22 ou 24 et npm, installe les dépendances verrouillées puis génère le fichier autonome.

```sh
npm ci
npm test
npm run build
```

Ouvre `dist/index.html` dans un navigateur récent compatible WebGL 2 ou lance `python3 -m http.server 4127 --bind 127.0.0.1 --directory dist`. Le jeu inclut Three.js et les polices Anton et IBM Plex Mono. Le code de génération du décor, des modèles et du son se trouve dans `src/`. Le stockage local est lié au navigateur et à l’origine du jeu.

### Android

Avec un JDK 17 ou 21, un SDK Android comprenant `platforms;android-35` et `build-tools;35.0.0`, Bash, zip et unzip, renseigne `ANDROID_HOME` puis lance la construction.

```sh
bash android/build.sh
```

Tu obtiens `dist/Nessie.apk` signé avec une clé de **test** locale. Le script vérifie la signature et compare le jeu empaqueté avec le HTML produit. Il accepte aussi les chemins explicites `BUILD_TOOLS`, `ANDROID_JAR`, `DEBUG_KEY` et, en l’absence de javac, `ECJ_JAR`. La clé reste hors du dépôt. Garde la même clé pour mettre à jour une installation de test sans perdre les données.

L’application fonctionne en paysage sur Android avec un WebView récent et WebGL 2. Elle ne demande aucune permission réseau. L’APK et le navigateur conservent leurs parties séparément.

Consulte le [rapport des essais](RAPPORT-QUALITE.md) pour les limites de cette version. Le Galaxy A26 5G reste à vérifier sur appareil réel.

## Continuer avec Claude

Le [prompt complet](PROMPT-CLAUDE.md) présente la vision du jeu et les fins possibles. La [note de collaboration](docs/COOPERATION.md) indique ce qui a déjà été développé.

```text
Lis PROMPT-CLAUDE.md, docs/COOPERATION.md et RAPPORT-QUALITE.md
dans la branche codex/dores de julienots/loch-ness.
Je joue Nessie et les humains me cherchent.
Choisis qui fait quoi entre toi et Codex à partir de cette version.
Donne-moi la mission de Codex prête à copier et commence ta partie.
```
