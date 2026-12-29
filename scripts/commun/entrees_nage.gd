class_name EntreesNage
extends RefCounted
## Intention du joueur pour un pas physique. Le tactile, le clavier et le
## rejeu d'essai produisent tous ce même objet.

## x = droite, y = avant, dans le plan horizontal de la caméra. Longueur 0 à 1.
var direction: Vector2 = Vector2.ZERO
## +1 remonter, -1 descendre.
var vertical: float = 0.0
var pointe: bool = false
## Vrais pendant un seul pas.
var queue: bool = false
var inspirer: bool = false
var gronder: bool = false
## Lacet de la caméra au moment de l'intention.
var cap_camera: float = 0.0


func vider() -> void:
	direction = Vector2.ZERO
	vertical = 0.0
	pointe = false
	queue = false
	inspirer = false
	gronder = false
