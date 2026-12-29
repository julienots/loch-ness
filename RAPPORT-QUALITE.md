# Rapport qualité de Nessie — Hors champ v0.1.0

Examen du 29 décembre 2026 dans l’environnement de construction. Jeu solo 3D en français, HTML autonome et hôte Android. Tests de simulation sous Node.js 24 et essais tactiles synthétiques dans Chromium 156 sous Linux avec rendu logiciel. Le test APK porte sur le fichier et sa signature. Aucun téléphone ou émulateur Android n’était connecté.

## Évaluation pour une publication sur le Play Store

**26 sur 60 (43 %) au regard des critères de publication.** Version d’essai, pas prête pour une publication commerciale. L’évaluation utilise 0 pour absent, 1 pour partiel, 2 pour le minimum atteint et 3 pour une finition avancée. Les domaines hors périmètre restent exclus du total.

| N° | Domaine | Note | Preuve et limite |
|---|---|---|---|
| 1 | Concept | 2 | README et scène de Dores. Le joueur reste dans le rôle de Nessie. |
| 2 | Boucle de jeu | 2 | Trois comportements reproductibles dans `tests/lake.test.mjs:8–37`. |
| 3 | Progression | 1 | Neuf étapes et trois exploits dans `src/lake.js:29–46` et `97–198`. Peu de variations persistantes. |
| 4 | Commandes | 2 | `tests/mobile.cjs` active joystick et plongée simultanément. Confort réel à vérifier. |
| 5 | Caméra | 1 | `src/renderer.js:41–90` corrige la distance aux rochers. Tester les contacts sous les embarcations. |
| 6 | Sensations | 1 | `src/models.js` articule le cou et la queue. Latence tactile et vibrations à travailler. |
| 7 | Monde | 1 | `tests/lake.test.mjs:84` traverse six secteurs. Les trajets et décors sont condensés. |
| 8 | Difficulté | 1 | Deux modes et remontée assistée vérifiée en simulation. Équilibrage avec des joueurs à faire. |
| 9 | Économie | N/A | Aucune monnaie ou boutique. |
| 10 | Prise en main | 1 | `src/app.js:109` propose un panneau d’aide et des rappels. Pas de test avec débutant. |
| 11 | Interface | 2 | Menu, carte, album et pause visités. Captures dans `docs/`. Autres découpes d’écran à vérifier. |
| 12 | Direction artistique | 2 | `docs/nessie.jpg` et `docs/dores.jpg` montrent le rendu réel de la scène sous Chromium. |
| 13 | Audio | 1 | `src/sound.js:2–52` synthétise eau, moteur, musique et signaux. Écoute sur téléphone à vérifier. |
| 14 | Narration | 1 | `src/app.js:210–237` et `tests/lake.test.mjs:72`. Trois conclusions calculées. Les dialogues sont courts. |
| 15 | Sauvegarde | 2 | Rechargement pendant une plongée, état rejeté si incomplet, copie de secours dans `src/app.js:24–50`. Tester la fermeture Android forcée. |
| 16 | Performances | 1 | `src/app.js:270` limite le jeu à 30 images/s et adapte la résolution. Débit réel et chauffe inconnus. |
| 17 | Stabilité | 1 | Aucun message d’erreur lors du parcours tactile dans Chromium. Cycle Android à vérifier. |
| 18 | Accessibilité | 1 | Aide, mode Promenade, sous-titres radio, libellés accessibles. Réglages gaucher et taille du texte absents. |
| 19 | Langue | 1 | Français intégré à `src/app.js` et `src/lake.js`. Pas d’autre langue. |
| 20 | Monétisation | N/A | Jeu gratuit sans publicité ni achat. |
| 21 | Mesure d’audience | N/A | Jeu local sans télémétrie. |
| 22 | Assurance qualité | 1 | Neuf tests de simulation réussis et un parcours tactile. Il manque la validation matérielle. |
| 23 | Publication | 1 | Signature de test v2 et v3 validée par apksigner. Lancement vérifié dans le manifeste par aapt2. Aucune soumission. |
| 24 | Exploitation en ligne | N/A | Pas de service distant. |

## À traiter

| Priorité | Action | Domaine | Effort |
|---|---|---|---|
| P0 avant publication | Installer l’APK sur le Galaxy A26 5G, vérifier la reprise et mesurer la stabilité à chaud. | Android | M |
| P1 | Approfondir les conséquences des témoignages et différencier les missions. | Jeu et récit | L |
| P1 | Vérifier les collisions du cou, des quais et des rives en plongée. | Caméra | M |
| P2 | Ajouter une disposition gaucher, des textes réglables et des volumes séparés. | Accessibilité | M |

## Reproduire les essais

1. Lance `npm ci`, `npm run build` et `npm test`. La simulation parcourt toutes les étapes sans téléportation. Le calcul des autres fins est couvert séparément. Ce parcours automatisé ne mesure pas le temps de jeu humain.
2. Pour l’essai tactile facultatif, prépare Playwright et Chromium, puis sers `dist` sur la boucle locale au port 4127 selon le README. Lance `node tests/mobile.cjs`. La variable `CHROMIUM` accepte le chemin d’un Chromium déjà installé. Le script vérifie les deux contacts, la sauvegarde, la reprise, la carte, le déclencheur photo, l’album et la perte de focus.
3. Lance `bash android/build.sh`. Le script compare le HTML embarqué octet par octet. La version testée utilise la plateforme et les outils Android 35, Java 21 et ECJ 3.40.
4. Sur le Samsung, tester le premier lancement en mode avion, la mise en veille, le retour Android et la fermeture du processus. Jouer cinq minutes à Dores, cinq en plongée, cinq sous la pluie puis cinq au sondeur. Relever les temps d’image, les pauses de plus de 100 ms et la mémoire au départ puis à chaud. Vérifier la lisibilité et la réactivité dans les deux orientations du paysage.
