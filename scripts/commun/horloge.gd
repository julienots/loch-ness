extends Node
## Temps de simulation, partagé par les vagues, les indices et les observations.
## N'avance que dans le pas physique et jamais pendant la pause.

var temps: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -100


func _physics_process(delta: float) -> void:
	temps += delta


## Temps lissé entre deux pas physiques. Réservé au rendu.
func temps_rendu() -> float:
	if get_tree().paused:
		return temps
	return temps + (Engine.get_physics_interpolation_fraction() - 1.0) / float(Engine.physics_ticks_per_second)


func remettre_a_zero(depart: float = 0.0) -> void:
	temps = depart
