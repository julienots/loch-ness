# Rapport de qualité, jalon 1, Travail A

| Preuve | État |
|---|---|
| Exécuté sur ordinateur | Oui : Linux, 4 cœurs, **sans carte graphique** (Vulkan simulé par llvmpipe) |
| APK construit, signé, contenu contrôlé | Oui, aussi depuis un clone neuf : arm64, Android 7 et plus, 47 Mo, seule permission : vibreur |
| Installé sur Android | **Non.** Aucun téléphone ni émulateur ici |
| Mesuré sur le Galaxy A26 5G | **Non.** Voir [le parcours](docs/PARCOURS-A26.md) |

## Essais automatiques réussis

`outils/essayer.sh`, environ 20 s, aucun échec.

| Exigence | Mesure |
|---|---|
| Glisse, croisière, pointe | 2,00, 6,00 et 12,0 m/s, pointe de 3,00 s |
| Réponse au pouce | la tête bouge dès les 100 premières ms |
| Profondeur tenue au relâchement | 9 mm de dérive en 4 s |
| Premier cran | tête seule hors de l'eau, dos 57 cm dessous, un seul souffle en 15 s |
| Caméra | aucune bascule air/eau en 15 s au ras de l'eau, jamais dans la barque |
| Sous la barque | franchie sans indice marqué |
| Derrière la pointe rocheuse | respire, ligne de vue coupée |
| Obstacles | 180 s d'errance au hasard, jamais bloquée ni sous le sol |
| Tactile | deux pouces, doigt volé, annulation, interruption, 48 dp minimum, mains inversées |
| Qualité d'image | économie et qualité donnent la même partie |
| Endurance | 10 min simulées, environ 155 Mio hors rendu, dérive de 0 à 4 Mio selon la passe |

## Relevé d'image sur ordinateur

| Vue | Appels (cible 150) | Triangles (cible 180 000) |
|---|---|---|
| Titre | 103 | 94 000 |
| Surface, cou sorti | 133 à 145 | sous la cible |
| Rive | 58 à 83 | 82 000 à 125 000 |
| Sous l'eau | 157 | 96 000 |
| Sous la barque | **179** | 116 000 |

La mémoire vidéo annoncée est de 103 Mio. Ces nombres dépendent de la scène, pas de la machine. Les images par seconde, si, et je n'en annonce donc aucune.

## Défauts et manques connus

- **Dépassement** : 157 à 179 appels de dessin sous l'eau et sous la barque.
- **Son jamais écouté.** Fichiers contrôlés par calcul seulement (saturation, raccord de boucle, composante continue). Mixage et beauté à juger à l'oreille.
- **Confort des commandes** jamais éprouvé avec de vrais pouces.
- **Mouvement jugé sur images fixes et mesures**, pas sur vidéo à pleine vitesse.
- Godot signale des ressources non libérées à la fermeture. Sans effet mesuré pendant la partie, cause non trouvée.
- L'équipage est décoratif tant que le Travail B n'est pas livré : personne ne voit Nessie, aucune photo, aucune sauvegarde de partie. Seules les options sont enregistrées.
- La clé d'essai est locale à la machine qui construit. Un APK construit ailleurs demandera de désinstaller le précédent.
