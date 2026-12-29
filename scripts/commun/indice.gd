class_name Indice
extends RefCounted
## Trace physique qu'un humain POURRAIT percevoir. Ne prouve rien tant qu'un
## capteur n'a pas vérifié la portée et les obstacles.

enum Type { SILLAGE, SOUFFLE, GRONDEMENT, FRAPPE_QUEUE, REMOUS, CONTACT_COQUE }

var type: Type
## Position dans le monde au moment de l'émission. Ne bouge plus ensuite.
var origine: Vector3
## Direction apparente de la trace (sillage). Vector3.ZERO si sans objet.
var direction: Vector3
## 0 = imperceptible, 1 = impossible à manquer à 40 m par temps calme.
var intensite: float
## Horloge.temps à l'émission.
var temps: float
## Durée en secondes pendant laquelle la trace reste perceptible.
var duree: float


static func creer(p_type: Type, p_origine: Vector3, p_intensite: float, p_temps: float,
		p_duree: float, p_direction: Vector3 = Vector3.ZERO) -> Indice:
	var i := Indice.new()
	i.type = p_type
	i.origine = p_origine
	i.intensite = clampf(p_intensite, 0.0, 1.0)
	i.temps = p_temps
	i.duree = p_duree
	i.direction = p_direction
	return i


func est_actif(maintenant: float) -> bool:
	return maintenant >= temps and maintenant <= temps + duree


func nom_type() -> String:
	return Type.keys()[type]
