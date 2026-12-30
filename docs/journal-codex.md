# Dores · Journal de l’équipage Ross

**Travail B** sur `codex/dores-equipage`, à partir de `4240d95`. Le joueur incarne Nessie. Calum et Isla tentent de la retrouver dans la baie. La scène `res://scenes/equipage/equipage_dores.tscn` se branche par le mécanisme déjà présent dans `Dores`. Aucune modification du projet, de la baie, des menus ou des commandes de Claude.

## Comment les tromper

- **Passer en profondeur.** Les capteurs lisent un seul `EtatCorps` par pas de 0,1 s. Chaque marin regarde depuis son œil animé. Les jumelles resserrent le champ et allongent la portée. Les rayons utilisent `Couches.OPAQUE` et excluent la coque des Ross. Brume, pluie, luminosité et crêtes du loch affectent la visibilité. Le moteur et la pluie couvrent les petits bruits.
- **Faire diversion.** Calum peut entendre une frappe dans son dos. Les deux marins réagissent avec un décalage. Une observation contient une estimation fixe. Seule une nouvelle perception peut la remplacer. Le pilote et la mémoire ne reçoivent ni Nessie ni le squelette. Pendant la fouille, les deux regards balaient la surface à des rythmes différents. Le rayon d’incertitude augmente. Après 21 s sans indice, ils abandonnent puis reprennent la pêche.
- **Se laisser voir.** Un reflet sur le verre précède la photo. Un changement brusque de cadrage ou une frappe interrompt la mise au point. Le verdict tient compte des portions émergées et dégagées des onze zones, du cadre 3:2, du mouvement dans le viseur, de la lumière et de la distance. Une tête dissimulée exclut le portrait. Calum réagit à la VHF 0,82 s après le déclic. Le texte passe par le signal de sous-titres du jeu.

## Vérification

| Niveau de preuve | Résultat |
|---|---|
| Exécuté sur ordinateur | Linux x86-64, AMD EPYC 9V74, 3 processeurs logiques visibles, quota de 2 cœurs. Godot 4.7.2 stable officiel `ed1daf0bf`. Rendu logiciel sur Xorg, Mesa 25.0.7 llvmpipe, LLVM 19.1.7. Audio Dummy. |
| Installé sur Android | Non. Aucun Galaxy A26 5G ni émulateur utilisé. Aucun export Android du Travail B produit ici. |
| Relu uniquement | Rapport Android du Travail A, intégration future de la reprise au titre et des boutons de menu. Aucune conclusion sur les performances, le confort au pouce ou le mixage sur téléphone. |

La suite tourne sur une extraction propre de `7923357` avec des répertoires XDG isolés. `outils/essayer.sh` détecte directement la scène d’essais. La scène renvoie 1 en cas d’échec. La physique tourne à 60 pas par seconde.

```bash
godot --headless --import
outils/essayer.sh
godot --headless --path . --fixed-fps 60 res://tests/equipage/essais.tscn
```

**59 vérifications Ross et 137 vérifications de jeu réussies**, contrôles des modèles réussis. Endurance sur dix minutes simulées, variation de +1 Mio et +54 objets de la minute 2 à la minute 10 lors de la passe finale. Le premier import dans le bac à sable a signalé un refus de socket locale de l’éditeur. L’import relancé hors du bac à sable s’est achevé sans erreur.

| Partie | Résultat du rejeu physique |
|---|---|
| Fantôme · `fantome.json` | Zéro observation, zéro changement d’état, zéro cliché. Les Ross restent en ROUTINE. |
| Farceur · `est_ouest.json` | DOUTE à 3,12 s, OBSERVATION à 3,58 s, POURSUITE à 4,37 s, FOUILLE à 6,78 s. Calum se penche pendant 3,38 s au total. À partir de 8 s, 16,67 s de recherche mesurée à l’est, centre fixe à x = 16,53 m, z = 14,86 m. Rayon de 4,3 à 15,8 m. Nessie respire à l’ouest. ABANDON à 26,63 s puis ROUTINE à 29,05 s. Aucune photo. |
| Vedette · `vedette.json` | Un portrait à 2,92 s. Part visible pondérée de 47,7 %. Un déclencheur et une réaction VHF. Nouvelle lecture dans un autre processus Godot puis même rencontre sans second cliché. |

Les tests couvrent aussi la brume, la pluie, le contre-jour, le déplacement latéral rapide, un sujet visible hors cadre, l’immersion, une crête interposée, un obstacle total et le dos visible derrière une tête occultée. Ils tronquent un fichier d’essai, vérifient la récupération, la conservation de la copie endommagée et le refus d’écraser une version plus récente.

### Parties avec affichage

En plus de `Rejeu.installer`, `parties.tscn` charge la scène principale et génère des appuis et glissements à travers `CommandesTactiles.gerer` avec les réglages par défaut. Les trois parcours ont réussi en OpenGL Compatibility. Les gestes sont simulés sur ordinateur. Le rendu est forcé aux moments clés pour permettre un examen des images sur processeur. Il ne s’agit pas d’une mesure de fluidité.

```bash
sortie=$(mktemp -d)
godot --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 \
  --audio-driver Dummy --disable-render-loop res://tests/equipage/parties.tscn -- "$sortie"
godot --headless res://tests/equipage/essais.tscn -- tirage "$sortie"/tirage-*.album
godot --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 \
  --audio-driver Dummy --disable-render-loop res://tests/essais.tscn -- essai_decor_complet
```

- Titre au repos, passage silencieux, regards vers l’est, reflet, déclic, sous-titre « Calum · VHF » et tirage examinés. L’essai instancie la visionneuse directement en pause. Le contrôle complémentaire du décor a réussi les dix vérifications, avec 2 062 objets semés. Il a été lancé séparément car `xvfb-run` était absent.
- Après fermeture du processus graphique, un autre Godot a relu une seule photo et décodé le JPEG de 384 × 256 pixels. Sur cette passe, 9 751 octets pour le JPEG et 10 176 octets par fichier d’album, secours compris séparément. Le cliché provient d’une caméra temporaire à l’œil d’Isla, sans interface. Le grain et le vignettage sont appliqués à la consultation.
- Contrôle sonore complémentaire dans une copie de travail, sur Vedette. Une sonde `AudioEffectCapture` isolant le lecteur de `declencheur.ogg` avant son envoi au bus Air a relevé une crête de −22,3 dBFS après spatialisation. Signal mesuré, aucune écoute sur haut-parleurs. La réplique est sous-titrée et accompagnée du bruit d’ouverture VHF, sans voix enregistrée.

## Sauvegarde et limites

`AlbumRoss` conserve trois vues au maximum dans `user://dores-ross.album` (version 1) et `.bak`. Une photo par rencontre. Une pellicule rechargée reste désarmée jusqu’à l’abandon de la recherche pour ne pas recompter la rencontre reprise. Les identifiants sont propres à cette pellicule. La sauvegarde contient le cadrage d’Isla, le verdict et le tirage, sans coordonnées du joueur.

Chaque écriture passe par un temporaire relu, avec contrôle d’intégrité, types et identifiants vérifiés, puis renommage sur le même volume. Le secours inclut le premier cliché. Après récupération, le fichier corrompu est conservé en `.abime` avant remplacement. Un format inconnu ou deux copies illisibles bloquent l’écrasement. Une erreur d’écriture est signalée en jeu et une nouvelle tentative est prévue à la perte de focus.

- Les fractions sont estimées par zones et rayons. Les masques partiels à l’intérieur d’une zone restent approximatifs.
- Les métadonnées sont écrites dès la prise de vue. Une interruption avant la fin du rendu peut laisser un relevé sans tirage, également le comportement sans rendu. Le coût du rendu ponctuel et de l’écriture sur le stockage du Galaxy reste à mesurer.
- Godot signale parfois des objets et ressources encore référencés à la sortie sans rendu. Ce symptôme figure déjà au rapport du Travail A. La cause reste à isoler.
- En Vulkan Forward Mobile sur llvmpipe, le titre s’affiche mais le premier parcours n’a pas abouti dans le délai de 360 s à 960 × 540. Même limite lors du second essai à 640 × 360 avec un délai de 240 s. La validation graphique complète concerne OpenGL sur ordinateur.

## Intégration demandée à Claude

La scène de la barque est déjà chargée par `Dores`. La visionneuse est prête. L’accès depuis les menus et le point de reprise du monde restent à intégrer dans les fichiers de Claude. La sauvegarde du Travail B couvre l’album.

### Album au titre et en pause

Dans `scripts/interface/menus.gd`, ajouter `ALBUM` à `Ecran`, un champ `var album_courant: Callable` et une branche `Ecran.ALBUM: _album()` dans `_afficher`. Dans `_titre` et `_pause`, ajouter au conteneur de boutons `_bouton("Album", func() -> void: ouvrir(Ecran.ALBUM, true))`. Vérifier l’espace en paysage avec le texte agrandi. Le bouton de retour et le retour Android doivent dépiler le même écran, en gardant la pause.

```gdscript
func _album() -> void:
    var scene := preload("res://scenes/souvenirs/album.tscn")
    var volet := scene.instantiate() as PlancheRoss
    _corps.add_child(volet)
    volet.fermeture_demandee.connect(func() -> void: retour())
    volet.ouvrir(album_courant.call())
```

Dans `scripts/principal.gd`, après la création de `menus`, fournir la pellicule en mémoire pendant la pause et ouvrir le fichier depuis le titre.

```gdscript
menus.album_courant = func() -> AlbumRoss:
    if etat == Etat.PAUSE:
        return (dores.equipage as EquipageDores).album
    return AlbumRoss.new()
```

### Continuer au titre

1. Côté intégration, conserver le dernier point sûr, le cap, le temps de simulation et le chemin d’album du profil lors de la pause et à la suite de `BusMonde.photo_prise`. Ces données de navigation restent du côté de Claude. La pellicule seule ne permet pas de retrouver la position de nage.
2. Ajouter `signal continuer` à `Menus`. Dans `_titre`, proposer `bs.add_child(_bouton("Continuer", func() -> void: continuer.emit(), 400))` avant « Nouvelle partie » si un point de reprise du monde est valide. Afficher la date, le lieu et la dernière conséquence. Demander confirmation avant d’écraser une partie existante.
3. Dans `principal.gd`, connecter `menus.continuer` via `_au_noir` à la restauration. Replacer Nessie avec `dores.nessie.placer(point_sur, cap)`, rétablir `Horloge.remettre_a_zero(temps)`, les commandes, la caméra active et le HUD de nage. Émettre `BusMonde.controle_rendu` une seule fois après la restauration, comme lors du premier mouvement. L’équipage recharge alors le fichier par défaut sans rejouer le déclencheur.
4. Si plusieurs parties sont prises en charge, donner un chemin par profil à `(dores.equipage as EquipageDores).ouvrir_album(chemin)` juste après ce signal et à `AlbumRoss.new(chemin)` au titre. Préserver la pellicule de l’ancienne partie.
5. Sur le Galaxy A26 5G, refaire Fantôme, Farceur et Vedette avec deux pouces, écouter le déclic dans le mixage, ouvrir l’album, verrouiller l’écran, relancer et contrôler l’unicité du cliché. Vérifier le retour Android et la durée de l’image au déclenchement dans le rendu Mobile.
