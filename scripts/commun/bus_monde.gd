extends Node
## Événements communs. Seul le responsable de l'intégration modifie ce fichier.
## Voir docs/CONTRAT.md pour qui émet, qui écoute et ce qui est interdit.

@warning_ignore_start("unused_signal")

## Produit par le corps, le sillage ou le décor. Un capteur le filtre (portée,
## obstacle) avant d'en tirer une Observation.
signal indice_emis(indice: Indice)

## Produit par un capteur humain.
signal observation_creee(observation: Observation)

## Produit par la mémoire d'un équipage à chaque changement d'état.
signal etat_equipage_change(changement: ChangementEtat)

## Produit une seule fois par déclenchement d'obturateur.
signal photo_prise(resultat: ResultatPhoto)

## Réplique à sous-titrer. origine sert à indiquer la direction du son.
signal replique_dite(locuteur: String, texte: String, origine: Vector3)

## Le joueur vient de prendre le contrôle de Nessie après l'ouverture.
signal controle_rendu

@warning_ignore_restore("unused_signal")
