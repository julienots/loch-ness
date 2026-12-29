# Nessie — Hors champ

**Commande de développement pour Claude Opus 5.6 et Codex**

**Dépôt** [julienots/loch-ness](https://github.com/julienots/loch-ness) · **Support** Android en paysage · **Appareil cible** Samsung Galaxy A26 5G · **Langue** français

> **Le joueur est Nessie. Sur les rives et à bord des bateaux, les humains le cherchent.**
>
> Claude, tu décides qui fait quoi. Lis ce document jusqu’au bout, inspecte le dépôt et prends une première décision de production. Le joueur doit pouvoir installer le jeu sur son téléphone, démarrer une partie, se perdre dans le loch, mener l’histoire à son terme et revenir nager après le générique.

[La traque](#4-construire-une-traque-qui-donne-envie-de-recommencer) · [Le lac](#5-un-loch-ouvert-compact-et-habité) · [Le scénario](#6-trois-jours-doctobre-1987) · [Le Galaxy A26](#8-deux-pouces-sur-un-galaxy-a26-5g) · [Le premier jalon](#10-première-livraison-commune-à-dores) · [La réponse attendue](#12-ta-première-réponse-claude)

## 1. À toi de constituer le duo

Tu travailles avec Codex sur un même jeu. Je vous confie l’organisation. Tu peux prendre la direction créative, la responsabilité technique, l’intégration ou un ensemble de systèmes. Tu peux aussi confier la direction à Codex. Choisis selon vos accès réels, la qualité de ce que chacun peut vérifier et la facilité de raccorder vos travaux. Les rôles restent ouverts jusqu’à ta décision.

1. Lis les instructions du dépôt, l’état de Git, les fichiers existants, les scènes, les dépendances et les éventuels travaux en cours. Préserve les modifications du propriétaire. Si tu n’as que ce texte, dis-le et formule les hypothèses minimales qui te permettent d’avancer.
2. Choisis **un responsable de l’intégration** et **un responsable pour chaque domaine**. Couvre au minimum la conception, le scénario, la nage, la caméra, le monde, le rendu, l’audio, les bateaux, les missions, l’interface, la sauvegarde, l’export Android et les essais. L’autre membre du duo vérifie les changements importants. N’attribue jamais à quelqu’un un test qui exige un matériel auquel il n’a pas accès.
3. Donne à chacun un premier travail jouable ou testable en parallèle. Définis qui possède les scènes partagées, les réglages du projet, les commandes tactiles et le format des données. Si deux tâches touchent au même fichier, désigne une seule personne pour le modifier.
4. Si tu peux écrire dans le dépôt, inscris la répartition dans `docs/COOPERATION.md`. Note le commit de départ, les chemins réservés, les interfaces communes et la prochaine vérification. Pour des sessions séparées, utilise deux branches courtes issues d’une base commune. Le responsable de l’intégration rassemble les contributions, relance les tests puis met à jour le document.
5. Livre-moi un **message autonome à copier dans Codex**. Nous pouvons travailler dans deux conversations distinctes. Ne suppose ni mémoire partagée ni échange en direct. Une mission proposée reste en attente tant que l’autre n’a pas rendu de travail vérifiable.
6. Commence ta propre contribution dès ta première réponse opérationnelle. Si tu ne peux pas exécuter le moteur, fournis des fichiers complets ou un correctif applicable avec les essais attendus. Ne te limite pas à me renvoyer un plan.

Garde le choix des outils et de l’architecture aussi simple que possible. Documente les arbitrages qui changent l’expérience du joueur. Conserve dans tous les cas **le joueur dans la peau de Nessie, les humains à sa recherche, l’Écosse des années 1980, la liberté de nager, une histoire qui se termine et un rendu agréable sur le téléphone cible**.

## 2. Le principe à ne jamais inverser

**Je joue Nessie. Les humains me cherchent.** Dès la première seconde et jusqu’au générique, je suis le monstre du Loch Ness. Je ne pilote jamais de bateau, je ne prends jamais le rôle d’un enquêteur et je n’ai aucune autre créature à retrouver. Mon territoire est un immense terrain de cache-cache en trois dimensions. Le jeu me donne envie d’être repéré juste assez longtemps pour tenter une belle fuite.

### La première scène jouable

**9 octobre 1987, baie de Dores, 6 h 12.** Dans la lumière bleue de l’aube, un pêcheur et sa fille fixent la brume. La fille tient un appareil argentique beaucoup trop grand pour elle. Un thermos rouge roule sur le banc. La barque se soulève. Sous la coque, une immense paupière s’ouvre. C’est la tienne.

Au premier mouvement de pouce, la caméra glisse derrière ta nuque. Tu peux plonger, passer dans l’ombre de la barque ou lever la tête. Si tu émerges à droite, la fille se retourne et crie « Papa, derrière toi ! ». Le père se retourne du mauvais côté. Le temps qu’il saisisse ses jumelles, tu peux avoir disparu. L’objectif de l’appareil fait un petit éclat blanc. **Vas-tu lui laisser une photo ?**

Si tu restes immergé, la barque dérive au-dessus de toi. Un fil de pêche tendu par le courant frémit contre ton dos. Le père remonte sa ligne, perplexe. Chaque ouverture doit être récompensée par une réaction différente. Aucun passage en surface imposé pour déclencher la suite. Plus loin, les premières vedettes se mettent en ligne et leurs impulsions traversent l’eau.

### Les trois plaisirs à préserver

- **Habiter un corps immense.** Frôler une quille, virer sous un ponton, faire rouler une vague jusqu’à la plage ou se laisser porter par la houle doit être amusant sans objectif affiché.
- **Être plus malin que ceux qui te traquent.** Les humains doivent observer, se tromper, se parler et fouiller l’endroit où ils pensent que tu es. Tu dois pouvoir les regarder depuis les roseaux pendant qu’ils photographient ton ancien sillage.
- **Fabriquer ta légende.** Tu peux rester une ombre, faire rire les enfants sur un quai, terrifier un équipage ou poser devant vingt objectifs. La radio locale, les journaux et la fréquentation des rives racontent la version de Nessie que tu as choisi d’incarner.

Le titre de travail est *Nessie — Hors champ*. Vise une aventure solo hors ligne. Une séance de trois à huit minutes doit permettre une vraie péripétie. Pour une première version complète, vise environ deux à trois heures jusqu’au générique, puis de l’exploration libre. Chronomètre les parties. Si une traversée semble longue, rapproche les lieux ou enrichis le trajet.

## 3. Faire de Nessie le personnage principal

Crée une interprétation originale de la légende. Dessine une silhouette immédiatement identifiable, avec un long cou souple, une tête curieuse, quatre nageoires puissantes, une queue effilée et une entaille claire sur la nageoire avant gauche.

- Le regard se tourne vers un bruit, le cou accompagne, les épaules pivotent, le bassin puis la queue terminent la courbe. Lors d’un freinage, les nageoires s’ouvrent. En glisse, elles se replient. Un départ puissant soulève du limon près du fond. Calcule les mouvements secondaires à partir de la vitesse, du virage et des contacts.
- La tête peut percer la surface alors que le corps reste caché. Place l’origine de la respiration aux narines, celle du sillage le long du dos et celle du souffle au-dessus de la gueule. Fais glisser des gouttes le long du cou pendant les premières secondes à l’air.
- Donne de la masse à l’animation et une réponse immédiate à la commande. Au premier mouvement du pouce, la tête et la première nageoire réagissent. Le corps suit avec inertie. Prévois un recul lent et une sortie automatique douce en cas de coincement entre deux rochers.
- Le joueur reste aux commandes de Nessie. Les humains se découvrent en écoutant, en observant les gestes sur le pont et en voyant les conséquences de ses actes. Le carnet peut restituer de très courtes scènes humaines débloquées par le jeu.
- La respiration ponctue l’exploration. Une inspiration profonde allonge la prochaine plongée rapide. En manque d’air, indique tôt une voie de remontée et propose une assistance. La nage lente reste indulgente. Aucune grotte obligatoire ne doit devenir un piège.

## 4. Construire une traque qui donne envie de recommencer

La boucle de base dure de trente secondes à deux minutes. Tu repères qui observe la zone, tu choisis ce que tu laisses voir, un humain interprète un indice, tu manœuvres, puis tu vois si ta ruse a pris. Entre deux recherches, laisse le loch respirer. Il doit être possible de nager tranquillement, d’observer les poissons ou de profiter d’un coucher de soleil.

### Tes moyens d’action

| Geste de Nessie | Avantage | Prix ou indice laissé |
| --- | --- | --- |
| Glisser lentement sous le clapot | Passer près d’un pêcheur sans faire de remous | Le trajet prend plus de temps et un sonar peut toujours accrocher le corps |
| Lever seulement les yeux et les narines | Respirer et examiner les rives | Deux petites rides et un souffle visible par temps froid |
| Sortir le cou en entier | Voir loin et décider qui aura la chance de te voir | Silhouette facile à cadrer, surtout à contre-jour |
| Accélérer puis plonger en virant | Sortir du champ d’un objectif et changer de cap | Le sillage continue quelques secondes dans l’ancienne direction |
| Frapper l’eau de la queue | Détourner des regards, faire tanguer un canot ou libérer un tronc flottant | L’impact attire ceux qui ont pu le percevoir |
| Se couler contre une paroi rocheuse | Briser une ligne de vue et brouiller la lecture de certains échos | Peu de place pour tourner et profondeur à surveiller |
| Pousser un grondement sourd | Faire vibrer les coques et provoquer une réaction différente selon l’équipage | Les hydrophones proches peuvent en estimer la provenance |

Commence avec des réglages modifiables dans une seule ressource de données. Essaie une glisse à 2 m/s, une croisière à 6 m/s et une pointe à 12 m/s pendant trois secondes. Fais persister le sillage de quatre à huit secondes selon l’état du lac. Ajuste après essai. La pointe, le coup de queue et le virage doivent s’enchaîner sans ouvrir un menu.

### Ce que savent les humains

Sépare strictement la **simulation physique** qui connaît ta position et la **mémoire d’un observateur** qui ne reçoit que des perceptions plausibles. Les bateaux ne lisent jamais la position exacte de Nessie pour choisir un cap de poursuite sans contact.

Chaque indice porte un type, une position estimée, une heure, une marge d’erreur, une intensité et un témoin. Une paire de jumelles donne une bonne direction et une mauvaise distance. Un photographe doit stabiliser son cadrage. Un hydrophone isolé entend un bruit sans fournir une localisation parfaite. Un sonar explore un volume orienté, à intervalles visibles et audibles. Le fond, la pente et les bancs de poissons compliquent sa lecture. Modélise ces effets par des règles légères et compréhensibles.

| Qui te cherche | Ce qui trahit sa présence | Ce qu’il fait après un indice | Comment le déjouer |
| --- | --- | --- | --- |
| Pêcheurs | Ligne, flotteur, moteur au ralenti | Scrutent les rides, préviennent un voisin | Passer dans l’ombre de leur coque pendant qu’ils regardent ailleurs |
| Touristes et photographes | Jumelles, éclat d’objectif, bruit d’armement | Se massent du côté signalé, attendent ta remontée | Montrer le dos, virer sous l’eau, ressortir derrière un promontoire |
| Équipe scientifique | Impulsions espacées, papier défilant sur le sondeur | Refait une passe, croise deux relevés, signale une zone par radio | Passer entre deux balayages ou frôler le relief |
| Vedette de presse | Antenne fouet, phare orientable, moteur nerveux | Coupe une route probable et attend d’avoir une image nette | Lui vendre une direction avec un faux sillage puis couper par le fond |

Fais évoluer chaque équipage de sa routine vers le doute, puis l’observation, la poursuite, la fouille locale et enfin l’abandon. Un signe distinct donne à lire chaque transition, par exemple un marin qui se lève, un moteur qui accélère, une phrase à la VHF ou un projecteur qui balaie. Les informations se propagent avec un délai et se dégradent. Quand le contact est perdu, la zone de recherche s’élargit autour de la dernière observation. Les bateaux respectent leur rayon de virage, les hauts-fonds et leurs voisins.

**Test décisif.** Fais filer Nessie vers l’est à la surface, puis plonge et repars silencieusement vers l’ouest derrière une pointe rocheuse. Tant qu’aucun nouvel indice ne leur parvient, les poursuivants doivent continuer de fouiller à l’est. Rejoue avec un second équipage placé à l’ouest qui peut te voir remonter. Le premier ne corrige son cap qu’après transmission. Affiche en mode développement les indices datés et le motif de chaque changement de cap.

### Une photo change quelque chose

Conserve trois informations indépendantes.

- **Attention locale** par équipage. Elle retombe quand tu disparais. Un pêcheur surpris ne réveille pas instantanément tout le lac.
- **Rumeur par secteur**. Une observation rapportée attire davantage de curieux à la prochaine plage horaire. Une série de fausses pistes peut rendre une vedette moins crédule. Garde toujours une route calme.
- **Preuves durables**. Au déclenchement de l’obturateur, évalue la fraction visible, le cadrage, la distance, le mouvement relatif, l’exposition et les obstacles. Classe le résultat entre eau vide, trace ambiguë, silhouette et portrait net. Un rocher qui masque toute la tête exclut un portrait. Un cliché pris existe encore après ta fuite.

Le jeu doit savoir restituer le meilleur cliché dans le journal. Garde quelques vignettes basse définition prises uniquement au déclenchement ou reconstruis le cadre à partir des données de la scène. Mesure le coût. Si tu ne peux pas afficher la vraie vue, produis un dessin de presse explicitement présenté comme tel. La photo ne doit jamais montrer ce qui était caché.

Être vu fait avancer l’histoire. Si plusieurs bateaux te bloquent, laisse une ouverture signalée par le bruit des hélices ou une rupture dans la ligne. En cas d’échouage ou de blocage réel, propose un retour au dernier endroit sûr en moins de dix secondes. N’efface aucune preuve pour punir ou avantager artificiellement le joueur.

## 5. Un loch ouvert, compact et habité

Dessine une géographie reconnaissable et condensée du nord-est au sud-ouest. Respecte les grandes positions relatives des rives. Les passages sous-marins inventés relèvent de la fiction. Vise au départ une traversée de six à huit minutes en croisière dans l’axe du lac. Place des repères perceptibles toutes les vingt à quarante secondes sur les trajets intéressants. Teste les distances avec la vraie vitesse de nage.

| Secteur | Ce qu’on reconnaît au premier regard | Ce qui s’y joue |
| --- | --- | --- |
| Dores | Plage de galets, canots, thermos rouge, file de voitures | Lire les regards, respirer entre deux vagues, disparaître sous une coque |
| Baie d’Urquhart | Ruines en silhouette, talus de fougères, ravin noyé | Jouer avec les angles morts de dizaines de spectateurs postés en hauteur |
| Foyers | Écume au débouché de la rivière, conifères et conduites industrielles | Masquer un mouvement dans le bruit de l’eau et ressortir derrière une vedette |
| Invermoriston | Bouleaux cuivrés, cabanes, bois flotté, anses abritées | Faire dériver un tronc à ta place pendant qu’un photographe attend |
| Fort Augustus | Écluses, cordages, lampes orangées, péniches amarrées | Slalomer lentement entre les coques et faire tinter les amarres sans montrer le cou |
| Grande fosse centrale | La lumière s’éteint, les sons s’étirent, la pente tombe sous toi | Traverser la ligne de sonars par le fond, remonter par une faille ou choisir la pleine lumière |

Accessible dès la fin des premières secondes, le lac reste continu. Pouvoir nager de Dores à Fort Augustus sans accepter une seule mission fait partie des tests. Le récit modifie les patrouilles, la lumière et les occasions de jeu. Aucun mur invisible entre deux chapitres. Aux limites, utilise des hauts-fonds lisibles, des rivières trop étroites et des écluses fermées.

Simule les déplacements lointains à faible fréquence. À proximité, donne une routine aux équipages et une vie aux rives. Un autocar s’arrête au château, un homme essaie de tendre son antenne, les mouettes suivent une barque, des truites remontent le courant. Les visiteurs arrivent de façon crédible. Ils ne surgissent jamais à côté du joueur dès qu’il tourne la caméra.

## 6. Trois jours d’octobre 1987

L’expédition sonar **Operation Deepscan** d’octobre 1987 donne le point de départ historique. Les personnages, les incidents, les dialogues, les itinéraires et le dénouement ci-dessous sont fictifs. Distingue clairement la fiction dans le générique. Vérifie les détails historiques précis avant de les présenter comme des faits.

### Quatre humains qui ne veulent pas la même chose

- **Isla Ross**, la fille du pêcheur, connaît la patience. Elle a encore trois vues sur sa pellicule. Si elle t’aperçoit, elle revient seule sur le ponton au crépuscule. Si elle ne voit que tes remous, elle vient y faire des ricochets. Elle est la seule à parfois baisser son appareil de son plein gré.
- **Calum Ross**, son père, reconnaît les courants de la baie. Il raconte volontiers ses rencontres à la radio, mais s’inquiète du nombre de bateaux autour de sa fille. À force de le tromper, tu peux lui faire douter de ses propres yeux.
- **Moira Kerr**, acousticienne, veut une mesure reproductible. Elle fait repasser sa vedette sur la même ligne et rejette les relevés incohérents. Savoir observer son travail permet d’anticiper les passages suivants.
- **Douglas Reid**, photographe de presse, a promis une une pour lundi. Il achète les rumeurs, gaspille parfois une pellicule entière sur des vagues et finit par délaisser la ligne des sonars pour parier sur ta prochaine remontée.

Leurs noms se découvrent naturellement. Une vedette porte son nom sur la coque. Une voix connaît le prénom d’une autre. La une du matin crédite une photo. Fais-les exister par ce qu’ils font quand ils croient que tu n’es plus là.

### Neuf séquences principales en monde ouvert

Les jours avancent au rythme des événements. Préviens avant une ellipse et laisse le joueur continuer à explorer. S’il quitte une scène, conserve ce qu’il a déjà provoqué et propose une reprise compréhensible. Les recherches évoluent aussi si personne n’obtient de photo. Une partie parfaitement furtive doit pouvoir aller jusqu’au bout.

| Jour et scène | Situation jouable | Conséquence vérifiable |
| --- | --- | --- |
| 1 · Le thermos rouge | Passe sous la barque de Dores. Reste dans son ombre, frôle la ligne ou sors la tête face à Isla. | La première réaction et le premier message radio correspondent à ce qu’ils ont vu. |
| 1 · Tous du même côté | Un car s’arrête près du château. Traverse la baie par la faille ou fais tourner toutes les jumelles avec une vague. | Le groupe photographie le mauvais endroit ou obtient une image correspondant à ta trajectoire. |
| 1 · La dernière vue | Au couchant, Isla attend au ponton. Passe sous elle sans bruit, fais rebondir son dernier caillou avec un remous ou pose un instant. | Sa pellicule, son récit à Calum et son attitude du lendemain changent. |
| 2 · Le papier qui tremble | Les scientifiques entament deux passages de mesure. Franchis leur route entre deux impulsions, contre le relief ou en plein faisceau. | Moira écarte un écho isolé ou organise une nouvelle passe autour d’un contact cohérent. |
| 2 · Un cou de bois | À Invermoriston, laisse Douglas suivre une branche dressée par le courant ou offre-lui un vrai profil à côté du faux. | Le journal peut publier un tronc très convaincant. Un photographe dupé modifie sa distance d’approche. |
| 2 · Les lampes de Foyers | Un grain coupe la visibilité. Deux vedettes se croisent près de la rivière. Sors de l’encerclement par l’écume, sous les quilles ou par une diversion sonore. | Les équipes comparent leurs versions au port. Leurs témoignages convergent ou se contredisent. |
| 3 · À l’arrêt | À Fort Augustus les moteurs se taisent. Les équipages écoutent. Traverse à faible vitesse entre les amarres ou fais vibrer les coques au loin avant de revenir. | Les relevés acoustiques déterminent le premier secteur fouillé par la flotte. |
| 3 · Le grand ratissage | Une ligne de bateaux remonte le lac. Lis son rythme, double-la par les bords, glisse dessous ou ouvre une brèche en attirant la presse hors du rang. | Les bateaux avec un vrai contact resserrent localement leurs passages. Les autres poursuivent leur route prévue. |
| 3 · Hors champ | Le brouillard se lève devant Dores. Au bord de l’eau, Isla tient son appareil. Plus loin, la presse et les chercheurs attendent. Choisis où respirer et combien de temps rester visible. | Le dernier cadre, les preuves antérieures et les témoins produisent le dénouement. Le contrôle reste au joueur. |

Conçois chaque séquence avec un début perceptible, une action réussie de plusieurs façons, un changement durable et un point de reprise. Hors scène, la simulation doit accepter les mêmes astuces. Un joueur qui veut simplement plonger au lieu d’utiliser le tronc a aussi une sortie valable.

### Le dernier cliché et les trois fins

Le dénouement résulte des actions. N’affiche pas trois boutons de fin. Avant l’ultime passage, autorise une sauvegarde séparée afin de rejouer le moment sans écraser sa partie.

1. **Eau calme.** Aucun portrait net, aucun contact visuel fiable à la fin. Les chercheurs repartent avec des bandes de papier et des hypothèses. Le journal titre « Trois jours à regarder la pluie ». Si des silhouettes ont été photographiées plus tôt, le journal les imprime en petit avec un point d’interrogation.
2. **Entre nous.** Aucun portrait public net, et Isla seule voit distinctement Nessie pendant le dernier passage, ou elle possède déjà la seule photo nette. Elle range l’appareil ou garde la photo. Une dernière scène la montre laissant son thermos rouge sur le ponton. La presse n’a que des rumeurs et des images incertaines.
3. **La une.** Un équipage de presse ou un autre témoin ayant partagé son cliché possède un portrait net, même pris la veille. Ou bien plusieurs témoins indépendants distinguent ton corps lors du dernier passage. Selon les preuves, la une publie l’image ou deux dessins concordants. Les premières voitures arrivent à l’aube.

Applique les conditions dans l’ordre **La une → Entre nous → Eau calme**. Pour tout autre cas, notamment un observateur isolé autre qu’Isla sans portrait, utilise une variante « témoin contesté » d’Eau calme. Toute fin ouvre le jeu libre. Le trafic et les commentaires persistent selon l’épilogue. Laisse recharger la dernière séquence ainsi que la partie après le générique.

### Entre deux battues

Prépare au moins six activités facultatives avec un effet visible. Par exemple, faire sonner trois cloches de mouillage d’une seule vague, traverser une baie sous les barques sans rompre la surface, faire photographier le même tronc par deux groupes, accompagner les saumons dans un courant, provoquer une vague qui soulève les canards d’un ponton, ou laisser uniquement la pointe du museau dans le cadre d’un photographe. Pour chacune, prévois un signe dans le monde, un critère clair et une trace dans l’album.

Débloque progressivement la glisse silencieuse, le demi-tour en plongée et la maîtrise du sillage par des moments où le joueur les expérimente. Les gestes de base restent accessibles dès le départ. Ces perfectionnements ajoutent une glisse plus longue, un virage plus court et un sillage qu’on peut prolonger volontairement. Récompense les détours par des passages naturels, des panoramas, des variations discrètes de peau et des coupures de presse. Aucun paiement, aucune attente en temps réel, aucune collecte obligatoire pour faire avancer les trois jours.

## 7. Faire sentir les années 1980 sans les expliquer

### Une image à réussir avant de multiplier les décors

Au ras de l’eau, la tête sombre et mouillée de Nessie occupe le tiers gauche. Sur la droite, le reflet tremblant d’un feu de bateau trace une ligne orange. Derrière, les ruines d’Urquhart disparaissent dans deux épaisseurs de brume. Un flash éclaire un imperméable jaune sur la rive. Après la plongée, le jaune se brise dans les vagues au-dessus du joueur et la pulsation du moteur prend le dessus.

Travaille une 3D stylisée naturaliste aux grandes formes lisibles. Garde six couleurs de référence, **tourbe** `#172C2C`, **ardoise** `#395666`, **brume** `#A7B9B7`, **fougère** `#70764C`, **rouille** `#BA603F` et **lampe** `#FFC574`. Sépare le premier plan humide, les rives délavées et les crêtes lointaines. Une petite source chaude dans une étendue froide attire mieux l’œil qu’une dizaine d’icônes.

- **Surface.** Combine deux échelles de rides, un reflet du ciel dépendant de l’angle, une houle lente et de l’écume localisée. Les silhouettes, le sillage et les flotteurs suivent la même hauteur de vague. La transition de la caméra sous l’eau ne doit provoquer ni flash ni oscillation incessante entre les deux rendus.
- **Profondeurs.** Le loch est sombre et chargé de tourbe. Utilise des teintes de thé, d’olive et d’ardoise. Privilégie des roches irrégulières, des troncs noyés, du limon en suspension et quelques rayons cassés près de la surface. Garde toujours un bord lumineux sur Nessie et des indices de profondeur lisibles, même sur écran peu lumineux.
- **Météo utile.** Le vent brouille les petits sillages, la pluie gêne les appareils photo, la brume diminue la portée visuelle, le ciel clair expose le cou à contre-jour. Les mêmes paramètres servent au rendu et à la perception. Une réduction des effets graphiques ne change aucune règle de détection.
- **Époque.** Anoraks en nylon, vestes cirées, bottes, voitures anguleuses à conduite à droite, argentique 35 mm, jumelles à lanière, cartes pliées, cassettes, fils en spirale, lampes halogènes, sondeurs à papier. Les téléphones modernes, drones et écrans tactiles n’ont aucune place sur les bateaux. Réserve le grain vidéo aux archives et aux transitions. La nage doit rester nette.
- **Menus.** Titre peint comme une affiche touristique écossaise usée, carte bathymétrique annotée à la main, album en planches-contact avec date et légendes. Pendant la nage, seuls les gestes, le souffle et les alertes pertinentes restent à l’image. Les zones de commande s’estompent au repos et demeurent utilisables.

### Le loch s’écoute

Crée une bande sonore originale. Près de la surface, fais entendre le clapot contre le bois, les goélands, un volet qui claque, un diesel irrégulier et la VHF qui s’ouvre. Sous l’eau, assourdis le vent, spatialise les hélices, rends les impulsions identifiables et donne au souffle de Nessie une présence physique. Pendant la fuite, ajoute une basse analogique et des percussions sourdes calées sur le rythme des recherches. Laisse le silence revenir quand le dernier bateau abandonne.

Écris des répliques brèves et conditionnelles. Un marin ne doit jamais annoncer une position qu’il ignore. Adapte ces trois exemples de ton aux perceptions réelles de la scène.

> « J’ai vu son dos. Enfin… quelque chose a fait fuir les mouettes. »
>
> « Moira, le contact bouge. — Tu lis le papier à l’envers, Calum. »
>
> « Papa, si je garde la photo pour moi, ils rentreront chez eux ? »

Présente ces voix depuis une radio audible à proximité ou dans une courte archive de fin de journée. La fonction de guidage repose aussi sur les mouvements des bateaux et sur des sous-titres directionnels. Prévois des volumes séparés pour musique, voix et effets. Utilise uniquement des créations originales ou des ressources dont la licence autorise la redistribution. Conserve les crédits et les licences dans le dépôt.

## 8. Deux pouces sur un Galaxy A26 5G

Le téléphone en paysage est la référence de conception. Tout ce qui est indispensable doit être réalisable avec deux pouces, sans manette, avec ou sans son. Mets les actions les plus fréquentes dans les arcs naturels des pouces et garde les bords réservés aux gestes Android. Vérifie les deux orientations du paysage et la zone de la caméra avant.

| Entrée | Comportement attendu |
| --- | --- |
| Pouce gauche | Joystick flottant pour avancer et tourner par rapport au plan horizontal de la caméra. Petite inclinaison pour la glisse, grande pour la croisière. Maintenir en butée après une courte anticipation permet une pointe. Prévoir une commande de pointe séparée dans les options. |
| Glissement à droite hors boutons | Faire pivoter la vue indépendamment du corps, avec recentrage doux réglable après relâchement. Pouvoir regarder derrière soi pendant la fuite. |
| Bascule verticale droite | Haut pour remonter, bas pour descendre, relâcher pour stabiliser la profondeur. En surface, un premier cran sort les narines, un appui prolongé déploie le cou. Une variante par pressions successives évite les maintiens. |
| Bouton de queue | Déclencher une frappe orientée par la nage en cours. Un indicateur discret confirme que le mouvement est de nouveau disponible. |
| Bouton de souffle | À l’air, inspirer profondément. Sous l’eau, émettre un grondement volontaire. Identifier l’action avant l’appui et conserver son sens jusqu’au relâchement, même si la surface est franchie entre-temps. |
| Pause et retour Android | Suspendre immédiatement, ouvrir la carte, l’album, les options ou la reprise. Un second retour ferme le sous-menu courant. |

Quand le pouce droit règle la profondeur ou frappe, la caméra aide à suivre le virage. Aucune épreuve ne demande de régler la vue, de nager et de plonger simultanément avec trois doigts. Gère chaque contact par son identifiant et conserve la propriété du geste jusqu’au relâchement ou à l’annulation. Interrompre la partie doit libérer les entrées, même au milieu d’une pointe.

Utilise des zones tactiles d’au moins 48 dp, de préférence 56 à 72 dp pour les actions principales. Convertis ces dimensions dans le système de mise à l’échelle du moteur. Permets d’inverser les mains et l’axe vertical, de déplacer les boutons, de régler leur taille et leur opacité, d’augmenter les textes et de couper vibrations, secousses et balancement.

Caméra à la troisième personne légèrement au-dessus du dos. Teste un champ de vision de 65° et une distance qui s’élargit avec la vitesse. Corrige les obstacles par une sonde volumétrique et un rapprochement amorti. Sous un ponton, préserve la lecture de la tête et du chemin de sortie. Aucun retournement automatique de 180° pendant une manœuvre. Au franchissement de la surface, évite qu’une vaguelette fasse basculer le son et l’image dix fois de suite.

Prévois un mode **Promenade** avec recherches plus espacées et assistance respiratoire, plus un mode **Traque** avec intervalles de sonar plus courts et coordination accrue. Les deux permettent de terminer la même histoire. Donne à chaque avertissement une forme, une direction et un rythme distincts. Vérifie en niveaux de gris et son coupé.

## 9. Faire tenir cette ambition sur le téléphone

Si le dépôt n’impose encore aucun moteur, je propose **Godot 4 avec GDScript typé, rendu Mobile et export Android ARM64**. Vérifie ta version du moteur, les modèles d’export correspondants et les outils Android. Fige la version réellement utilisée dans le README. Si un projet viable existe déjà, évalue-le avant toute migration. Garde un seul moteur de production. Compare le rendu Compatibility sur l’appareil si le pilote ou les mesures le justifient.

Organise séparément les commandes, la simulation de nage, les capteurs, la mémoire des équipages, la circulation, les scènes de rive, les séquences du récit, le rendu, l’audio et la sauvegarde. Les effets et les menus lisent l’état de jeu. Un réglage graphique ne change jamais la progression ou les perceptions. Utilise des unités cohérentes, des identifiants persistants et des graines fixes pour reproduire une poursuite.

### Budgets d’essai, à confirmer sur le Samsung Galaxy A26 5G

| Mesure | Cible initiale | Comment décider |
| --- | --- | --- |
| Fluidité | 30 images/s régulières par défaut, mode 60 si durable | Sur une partie de 20 minutes, viser au moins 95 % des intervalles entre images sous 36 ms à 30, ou 18 ms à 60. Compter aussi les pauses au-delà de 100 ms. |
| Réponse tactile | Moins de 100 ms entre le contact et le premier mouvement perceptible | Mesurer séparément la réaction de la tête et l’inertie du corps. Une mesure logicielle seule ne prouve pas la latence complète de l’écran. |
| Rendu 3D | Départ autour de 720 pixels sur le petit côté, interface à la résolution de l’écran | Tester une résolution dynamique, plafonnée à la taille native. Ne jamais rendre le texte flou pour sauver une image. |
| Scène normale | Premier budget autour de 150 appels de dessin et 180 000 triangles visibles | Profiler depuis la surface, sous la ligne de bateaux et face au château. Réviser selon les temps processeur et graphique. |
| Mémoire | Première enveloppe de 200 Mio de textures résidentes et un pic de mémoire PSS inférieur à 900 Mio | Mesurer les allers-retours entre deux secteurs, les reprises et l’ouverture de l’album. Traquer toute dérive après stabilisation des caches. |
| Démarrage | Contrôle en moins de dix secondes à froid sur l’appareil cible | Mesurer du lancement à la première commande acceptée, y compris en mode avion. Charger les rives lointaines progressivement. |

Ces chiffres servent à orienter les essais. Aucun résultat n’est acquis sans mesure. Fais d’abord fonctionner proprement **Auto, Économie et Qualité**. Pour Auto, baisse les effets après plusieurs secondes de dépassement confirmé et attends une période stable plus longue avant de remonter. Évite les sauts incessants entre deux niveaux. Un mode 30 stable et beau est le choix de départ, même sur un écran à fréquence élevée.

### Priorités d’optimisation

1. Mesure quelle partie coûte réellement du temps. Si le processeur sature, espace la logique des équipages lointains et répartis les requêtes de perception. Si le processeur graphique sature, réduis les transparences superposées, les reflets, les ombres et la résolution 3D.
2. Partage les maillages entre les arbres et les accessoires. Prépare plusieurs niveaux de détail, des rives lointaines simplifiées et un chargement anticipé de la zone voisine. Garde une représentation cohérente des bateaux lointains.
3. Une lumière directionnelle principale, des ombres proches, un ciel précalculé, de la brume par profondeur et des reflets simplifiés suffisent pour le premier essai. Limite les particules aux abords de la caméra et réutilise les objets d’effets.
4. Préserve jusqu’au niveau Économie la silhouette, les quatre nageoires, les indices de poursuite, les rides à la surface, la transition sous-marine, les objectifs lisibles et les sons directionnels.
5. Pour le grand ratissage, montre une flottille convaincante à l’horizon, simule précisément les équipages proches et conserve à distance les trajectoires et les transmissions importantes. La disparition d’un bateau à l’écran ne doit jamais supprimer sa mémoire de recherche.

### Android, hors ligne et sauvegardes

Livre à terme un **APK de test installable**, avec une méthode de construction reproductible depuis un clone propre. Inclus les ressources essentielles dans l’application. Aucun compte, serveur, téléchargement au premier lancement, achat ou publicité. N’exige ni accès au micro ni géolocalisation pour simuler l’écoute. Garde les clés de signature et fichiers locaux privés hors de Git. La publication sur un magasin reste une opération distincte.

Prévois Nouvelle partie, Continuer, Choix de sauvegarde, Options, Commandes, Album et Crédits. Empêche les doubles déclenchements. Affiche le jour, la zone et le dernier événement avant reprise. Propose une confirmation avant d’écraser une partie.

Sauvegarde automatiquement lors d’une conséquence importante, d’une transition de journée et de la mise en pause. Conserve une version du format, un dernier état valide et une copie de secours. Écris d’abord dans un fichier temporaire, vérifie-le puis remplace proprement l’ancien. Conserve les preuves, la rumeur, le temps, les missions et les états utiles de la poursuite. À la restauration, recrée les objets par identifiant. Une photo ne peut pas être comptée deux fois en relançant la partie.

Après un appel téléphonique, un verrouillage ou un passage en arrière-plan, coupe le son, arrête la simulation et libère les doigts actifs. Au retour, affiche la pause et attends « Reprendre ». Aucun saut de temps. Si Android a fermé le processus, propose le dernier état valide. Si une sauvegarde est corrompue, explique en français quelle copie a été récupérée et conserve les données endommagées pour diagnostic.

## 10. Première livraison commune à Dores

Construisez d’abord une petite portion du jeu final. Dès le premier jalon, je veux pouvoir **provoquer une recherche, tromper un humain et voir qu’il s’est trompé**. Le lac entier viendra après cette preuve.

### Découpage disponible, attribution libre

**Travail A, le corps et la baie.** Préparer une anse de Dores avec une pointe rocheuse, une zone de respiration et une profondeur suffisante pour passer sous une barque. Implémenter la nage tactile, la caméra, l’émergence partielle, la plongée, la poussée et le sillage. Livrer un parcours permettant de juger la taille du corps et la continuité surface-fond.

**Travail B, la barque et le regard.** Préparer un équipage avec champ de vision, mémoire d’un seul indice, réaction animée, fouille de la dernière zone connue puis retour au calme. Ajouter un déclenchement photo, une réaction à la radio et un premier souvenir sauvegardé. Pouvoir tester ce système avec une trajectoire enregistrée, même si la nage est encore en construction.

**Claude, choisis qui prend A et qui prend B, ou propose une meilleure répartition.** Nomme qui assemble la scène et réalise l’export. Aucune attribution n’est présumée. Si vous avez des contraintes opposées, place la personne capable d’exécuter Godot et de vérifier la scène finale sur l’intégration.

### Raccord minimal entre les deux travaux

Avant d’écrire deux solutions incompatibles, fixe dans le dépôt chaque unité, chaque événement et la personne qui peut modifier sa définition. Voici un point de départ modifiable.

| Donnée | Producteur | Destinataire | Règle de contrôle |
| --- | --- | --- | --- |
| État physique du corps et des parties émergées | Nage | Collisions, rendu et calcul de visibilité | Reste inaccessible au pilotage des bateaux |
| Indice potentiel avec type, origine, intensité, temps et durée | Corps, sillage ou décor | Capteurs des observateurs | N’est reçu qu’après vérification de portée et d’obstacle |
| Observation avec identifiant, témoin, centre estimé, incertitude et instant | Capteur | Mémoire locale et éventuelle radio | L’ancien indice ne suit pas le joueur après sa création |
| Changement d’état avec cause et zone recherchée | Mémoire locale | Pilote, réactions, son et outils de test | Le pilote peut chercher une zone sans connaître la position réelle |
| Résultat de photo avec témoin, lieu, qualité et identifiant unique | Appareil photo simulé | Album, récit et sauvegarde | Un seul événement durable par déclenchement |

Définis le repère du monde, le sens de la profondeur et le temps de simulation. Écris un petit scénario reproductible sans rendu pour les capteurs. Vérifie aussi la scène en jeu avec la caméra finale. Après raccordement, les comportements observés doivent raconter la même histoire que les journaux de test.

### Trois parties à réussir dès le premier jalon

- **Fantôme.** Je passe sous la barque, je respire derrière le rocher. Je n’apparais sur aucune photo et la scène peut se terminer sans témoin direct.
- **Farceur.** Je produis une grosse vague à droite, plonge et reviens à gauche. Les deux personnes se penchent du mauvais côté. Je peux les regarder chercher pendant plusieurs secondes.
- **Vedette.** Je sors la tête en pleine lumière face à l’appareil et reste dans le cadre. Le déclencheur s’entend, une réaction correspondante suit et l’album conserve le résultat après fermeture et relance.

À ce stade, fournis les commandes exactes pour lancer la scène, le matériel réellement utilisé, les essais réussis et les défauts restants. Si un outil d’export manque, nomme-le et poursuis les tâches indépendantes. Signale distinctement « installé sur Android », « exécuté sur ordinateur » et « relu uniquement » selon les preuves obtenues.

## 11. Du premier essai au jeu complet

| Étape | Ce qui doit fonctionner à sa sortie |
| --- | --- |
| 1 · Dores | Les trois parties ci-dessus, commandes à deux pouces, première image soignée au ras de l’eau et sauvegarde d’une photo |
| 2 · Le loch | Les six secteurs reliés, traversée libre, cycle de lumière et météo, navigation des bateaux, premier profil de performance sur mobile |
| 3 · La recherche | Quatre comportements humains, radio retardée, sonars, fausses pistes, album et rumeurs persistantes |
| 4 · L’histoire | Les neuf séquences, les activités facultatives, les trois fins vérifiées, le générique et une partie libre rechargeable |
| 5 · La finition | Animations et sons originaux, menus complets, aides, qualité adaptative, correction des blocages et APK reproductible |
| 6 · La validation | Une partie complète depuis une installation propre, essais prolongés sur le Galaxy A26 5G, rapport des mesures et liste honnête des limites restantes |

À chaque étape, garde la branche intégrée jouable. Un commit décrit un changement vérifiable. Réduis d’abord le nombre d’accessoires, les effets coûteux ou la variété des figurants si le temps ou les performances l’imposent. Conserve les conséquences des choix, le plaisir de nager et le comportement crédible des poursuivants.

### Essais qui empêchent de déclarer victoire trop tôt

- Lance une partie en mode avion. Visite les six secteurs sans mission active, puis reprends le récit. Teste aussi les trois jours sans photo de Nessie.
- Vérifie la poursuite vers l’est et la fuite vers l’ouest, avec et sans second témoin. Rejoue avec brouillard, puis avec la qualité graphique minimale. Le réglage de qualité ne doit pas changer la décision de l’équipage à météo et trajectoire identiques.
- Déclenche l’appareil avec un rocher qui masque Nessie, puis avec seulement un sillage dans le cadre, puis avec Nessie de profil en pleine lumière. Vérifie le classement, le contenu de l’album et l’absence de doublons après reprise.
- Essaie les trois fins, puis une partie où une photo nette existe dès le premier jour et où le joueur reste caché à la fin. Vérifie le retour au jeu libre et la conservation des deux sauvegardes.
- Interromps une plongée avec deux doigts sur l’écran. Reviens après verrouillage, appel, rotation et fermeture forcée. Teste le bouton retour, une sauvegarde endommagée, un espace disque insuffisant et un double appui sur Continuer.
- Chronomètre vingt minutes sur l’A26 5G dans une version de test proche de la livraison. Consacre cinq minutes à Dores, cinq à des plongées successives, cinq à la pluie près du château et cinq au grand ratissage. Compare également un même trajet au début et à chaud. Note version du jeu, système, appareil, mode de rendu, réglages, temps d’image médian et au 95e centile, pauses longues, mémoire et évolution thermique observable.
- Inscris les résultats et les cas encore non exécutés dans `RAPPORT-QUALITE.md`. Une capture sur ordinateur ne valide pas les performances sur Samsung. Si l’appareil manque, prépare l’APK et un parcours guidé pour la future mesure.

Le dépôt final doit contenir les sources, les ressources redistribuables, leurs licences, les paramètres d’export sans secrets, les commandes de construction, les tests, les crédits et le rapport. Fournis l’APK en pièce jointe ou comme artefact de construction accessible. Aucun bouton décoratif sans action, aucun écran final factice, aucune promesse de performance sans relevé.

## 12. Ta première réponse, Claude

Réponds en français. Ouvre par une phrase qui confirme qui joue Nessie et qui la cherche. Enchaîne avec ta décision de répartition et une raison concrète liée aux outils ou aux dépendances. Donne le nom du responsable de l’intégration. Puis isole **un seul bloc que je pourrai copier tel quel dans Codex**, rédigé comme une mission directe.

Ce bloc doit indiquer le dépôt et la révision de départ si tu l’as vérifiée, le rôle de Codex, ton rôle à toi, le résultat jouable attendu, les fichiers attribués, les fichiers que tu modifies de ton côté, les interfaces communes, les trois essais à réussir et ce qu’il doit te rendre pour l’intégration. Si le partage de branches est indisponible, explique comment échanger un correctif sans écraser les travaux de l’autre.

Enfin, commence le travail qui t’appartient et rends compte de ce que tu as réellement changé. À chaque reprise, relis le dernier état partagé avant de choisir la suite. Poursuis le développement par étapes jusqu’à une version complète.

**Le moment qui dira si le jeu fonctionne** arrive lorsque je pourrais m’échapper sans être vu, mais que je fais volontairement demi-tour pour sortir le museau juste derrière les photographes.
