class_name Observation
extends RefCounted
## Ce qu'un humain croit avoir perçu. Le centre est une ESTIMATION figée :
## il ne suit jamais Nessie après sa création.

enum Sens { VUE, OUIE, RADIO, CONTACT }

var identifiant: String
var temoin: String
var sens: Sens
var type_indice: Indice.Type
## Vrai si le témoin a vu le corps lui-même, faux pour une simple trace.
var corps_vu: bool = false
var centre: Vector3
## Rayon d'erreur en mètres autour du centre.
var incertitude: float
var instant: float
var intensite: float


func age(maintenant: float) -> float:
	return maxf(0.0, maintenant - instant)
