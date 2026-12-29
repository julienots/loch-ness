# Nessie — Hors champ

*Octobre 1987, Écosse. Tu es Nessie. Vingt paires de jumelles scrutent la mauvaise baie. Tu es juste sous leurs pieds.*

Projet de jeu d’aventure 3D en monde ouvert pour Android, pensé pour le Samsung Galaxy A26 5G. Tu incarnes Nessie. Pêcheurs, photographes et scientifiques te cherchent dans tout le loch. À toi de disparaître dans les profondeurs, de les envoyer sur une fausse piste ou de sortir la tête de l’eau juste le temps de faire la une.

## Démarrer la collaboration

Le [prompt complet pour Claude Opus 5.6](PROMPT-CLAUDE.md) contient l’histoire, les mécaniques, les objectifs de performance et le premier travail à répartir entre Claude et Codex. Il révèle les fins du jeu.

Dans une session Claude ayant accès à ce dépôt, colle ce message. Sans accès au dépôt, joins aussi le fichier Markdown.

```text
Lis tout le fichier PROMPT-CLAUDE.md dans julienots/loch-ness.
Je joue Nessie et les humains me cherchent.
Choisis qui fait quoi entre toi et Codex.
Donne-moi son message de mission prêt à copier.
Commence ta part du premier jalon à Dores.
Précise ce que tu as fait, testé et ce qui reste à vérifier.
```

## État actuel

La moitié « corps et baie » du premier jalon est jouable : nage tactile, plongée, narines, cou, pointe, coup de queue qui secoue la barque, rocher où respirer caché. **L’équipage ne voit rien encore** : le regard, la photo, l’album et la sauvegarde forment le travail de Codex. Rien n’a encore tourné sur un téléphone. Détail et chiffres dans le [rapport de qualité](RAPPORT-QUALITE.md).

## Lancer, essayer, construire

Moteur figé : **Godot 4.7.2 stable**, rendu Mobile.

```bash
godot --path . --import                 # une fois, après le clone
godot --path .                          # jouer sur ordinateur
outils/essayer.sh                       # tous les essais automatiques
outils/construire_apk.sh                # APK arm64 signé dans build/
```

L’APK demande les modèles d’export Godot 4.7.2, Java 17 ou plus, `apksigner`, `zipalign` et `adb`. Les clés restent hors du dépôt.

Au clavier : ZQSD ou flèches pour nager, espace pour monter, C pour plonger, E pour la queue, R pour le souffle, Maj pour la pointe. La souris remplace le doigt : glisser à droite tourne la vue.

## Documents

- [Répartition et suivi](docs/COOPERATION.md), [contrat commun](docs/CONTRAT.md)
- [Parcours d’essai sur le A26](docs/PARCOURS-A26.md)
- [Licences et origines](LICENCES.md)
