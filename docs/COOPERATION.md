# Répartition et suivi

Le développeur joue Nessie, les humains cherchent. Aucun travail ne peut inverser ça.

**Responsable de l'intégration : Claude.** Raison concrète : Claude dispose ici de Godot 4.7.2 avec rendu, de Blender et des outils de signature Android, donc peut assembler la scène finale et l'exporter.

| Domaine | Responsable | Vérifie |
|---|---|---|
| Nage, caméra, commandes tactiles | Claude | Codex |
| Monde, eau, rendu, modèles, audio | Claude | Codex |
| Coque et flottaison de la barque | Claude | Codex |
| Contrat commun, scène `dores`, menus | Claude | Codex |
| Export Android | Claude | Codex, par relecture |
| Regard, mémoire, états, conduite de l'équipage | Codex | Claude |
| Photo, réactions, répliques radio | Codex | Claude |
| Album, souvenirs, sauvegarde | Codex | Claude |
| Conception et scénario | Le développeur tranche, Codex écrit les répliques de Dores | Claude |
| Mesures sur le Galaxy A26 5G | Le développeur, seul à avoir le téléphone | Claude lit le relevé |

## Chemins réservés

- **Codex** : `scripts/equipage/`, `scenes/equipage/`, `scripts/souvenirs/`, `scenes/souvenirs/`, `tests/equipage/`, `docs/journal-codex.md`.
- **Claude** : tout le reste, dont `project.godot`, `scripts/commun/` et `scripts/interface/`.
- Besoin d'un fichier de l'autre : le demander dans `docs/journal-codex.md`, avec le changement exact voulu.

## Branches

`main` reste jouable. Codex part de la révision indiquée dans son message, sur `codex/dores-equipage`, et n'écrit pas sur `main`. Sans accès en écriture : `git format-patch origin/main --stdout > equipage.patch`, transmis par le développeur.

## Prochaine vérification commune

Les trois parties de Dores, chacune par trajectoire enregistrée puis au pouce :

1. **Fantôme** (`fantome.json`) : aucune photo, équipage resté en routine.
2. **Farceur** (`est_ouest.json`) : l'équipage cherche à l'est pendant que Nessie respire à l'ouest.
3. **Vedette** (`vedette.json`) : déclencheur entendu, réaction, souvenir présent après relance.

## Journal

- **Claude, jalon 1, Travail A** : corps, nage, caméra, eau, baie, son, interface et APK. État chiffré dans [RAPPORT-QUALITE.md](../RAPPORT-QUALITE.md).
