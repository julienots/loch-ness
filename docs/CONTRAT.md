# Contrat commun

Responsable : Claude (intégration). Une modification passe par lui, dans un commit séparé qui met à jour ce fichier et les essais.

**Repères.** Mètres, secondes, radians. Y vers le haut, eau moyenne à y = 0, nord = -Z, est = +X. Cap 0 = nord, positif vers l'est. Le temps du jeu est `Horloge.temps` (simulation à 60 pas par seconde, figée en pause), jamais l'heure du système.

| Donnée | Type | Qui la produit | Qui la lit | Interdit |
|---|---|---|---|---|
| État physique | `EtatCorps`, par `nessie.etat_corps()` | Corps (Claude) | Capteurs, photo | Le donner au pilote ou à la mémoire |
| Indice | `Indice`, signal `BusMonde.indice_emis` | Corps, coque | Capteurs | Modifier `origine` après émission |
| Observation | `Observation`, signal `observation_creee` | Capteurs (Codex) | Mémoire, réactions | La faire suivre Nessie |
| Changement d'état | `ChangementEtat`, signal `etat_equipage_change` | Mémoire (Codex) | Pilote, son, essais | Émettre sans `motif` |
| Résultat de photo | `ResultatPhoto`, signal `photo_prise` | Appareil (Codex) | Album, radio | Émettre deux fois le même `identifiant` |
| Réplique | signal `replique_dite(locuteur, texte, origine)` | Équipage (Codex) | Sous-titres | Donner la position du joueur |

**Règle centrale.** Un capteur voit la vérité, vérifie portée, angle et obstacles, puis en tire une estimation figée. Tout ce qui vient après ne connaît que cette estimation.

## Points d'accroche du Travail B

- Entrée : `res://scenes/equipage/equipage_dores.tscn`. Si elle existe, `dores.gd` la charge, l'ajoute à la barque et appelle `installer(dores: Dores)` sur sa racine.
- Conduite : `dores.barque.aller_vers(point, allure)`, `arreter()`, `cap`, `allure`, `moteur`, signal `heurtee(force)`. La barque gère seule son rayon de virage et les hauts-fonds.
- Personnages : `dores.barque.calum` et `.isla` (`Marionnette`). On écrit `posture` (`REPOS, PECHE, GUETTE, JUMELLES, APPAREIL, SURSAUT, PENCHE`) et `regard` (point du monde, `Vector3.INF` = libre). On lit `position_oeil()`, `direction_regard()`, `regarde_le_point()`.
- Vue : rayon avec le masque `Couches.OPAQUE`, en excluant la barque du témoin. `EtatCorps.points` donne onze zones du corps avec leur rayon, leur hauteur hors de l'eau et leur poids dans l'image.
- Surface et relief : `Vagues.hauteur(x, z)`, `Relief.hauteur(x, z)`. Portée par temps donné : `dores.conditions.portee_visuelle`.
- Son : `dores.son.jouer(nom, position, bus)`. `declencheur` et `vhf_ouverture` sont prêts.
- Rejeu : `Rejeu.charger(chemin)` puis `installer(nessie)`. Quatre trajectoires dans `tests/trajectoires/`.

« Continuer » et « Album » n'existent pas au menu : ils arriveront avec la sauvegarde du Travail B, pas avant.
