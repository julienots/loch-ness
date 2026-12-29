class_name ConditionsScene
extends Resource
## Météo et lumière. Les MÊMES valeurs servent au rendu et à la perception.
## Un réglage de qualité graphique ne doit jamais modifier cette ressource.

## Distance en mètres au-delà de laquelle une silhouette se perd dans la brume.
@export_range(20.0, 2000.0) var portee_visuelle: float = 220.0
## 0 = miroir, 1 = lac formé. Brouille les petits sillages.
@export_range(0.0, 1.0) var clapot: float = 0.35
## 0 = nuit, 1 = plein jour.
@export_range(0.0, 1.0) var lumiere: float = 0.45
@export_range(0.0, 1.0) var pluie: float = 0.0
@export var vent: Vector2 = Vector2(0.8, -0.35)
## Direction dans laquelle VOYAGE la lumière du soleil.
@export var direction_soleil: Vector3 = Vector3(-0.62, -0.17, 0.76)
@export var date_affichee: String = "9 octobre 1987 · 6 h 12"
@export var lieu: String = "Baie de Dores"
