class_name ChangementEtat
extends RefCounted
## Transition d'un équipage, avec sa cause. Lue par le pilote, les réactions,
## le son et les outils de test.

enum Etat { ROUTINE, DOUTE, OBSERVATION, POURSUITE, FOUILLE, ABANDON }

var equipage: String
var ancien: Etat
var nouveau: Etat
## Phrase courte pour le journal de développement.
var motif: String
## Observation à l'origine du changement, null pour un simple délai écoulé.
var cause: Observation
var zone_centre: Vector3
var zone_rayon: float
var instant: float
