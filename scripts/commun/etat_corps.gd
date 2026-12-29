class_name EtatCorps
extends RefCounted
## Instantané physique de Nessie. RÉSERVÉ aux collisions, au rendu et aux
## capteurs (calcul de visibilité). Interdit au pilotage et à la mémoire.

enum Emergence { IMMERGE, NARINES, COU, DOS }

class PointCorps:
	extends RefCounted
	var nom: StringName
	var position: Vector3
	var rayon: float
	## Hauteur du sommet du point au-dessus de l'eau, négative si immergé.
	var hors_eau: float
	## Part du corps que ce point représente dans une photo. Somme = 1.
	var poids: float

	func est_emerge() -> bool:
		return hors_eau > 0.05

var temps: float
var position: Vector3
var vitesse: Vector3
## Cap en radians, 0 = nord (-Z), positif vers l'est.
var cap: float
var profondeur: float
var emergence: Emergence
var points: Array[PointCorps] = []


## Part du corps au-dessus de l'eau, sans tenir compte des obstacles.
func fraction_emergee() -> float:
	var total := 0.0
	for p in points:
		if p.est_emerge():
			total += p.poids
	return total


func tete_emergee() -> bool:
	for p in points:
		if p.nom == &"tete":
			return p.est_emerge()
	return false
