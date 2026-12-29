extends Node
## Mémoire et objets sur la durée, sans rendu : dix minutes simulées avec des
## retours au départ. Une fuite se voit à la pente, pas à la valeur.
## godot --headless --path . --fixed-fps 60 res://tests/endurance.tscn

func _ready() -> void:
	var d: Dores = (load("res://scenes/dores.tscn") as PackedScene).instantiate()
	add_child(d)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var e := {"d": Vector2.ZERO, "v": 0.0, "q": false}
	d.nessie.source = func(x: EntreesNage) -> void:
		x.direction = e["d"]
		x.vertical = e["v"]
		x.queue = e["q"]
		e["q"] = false
	var debut := 0
	var objets := 0
	for minute in 10:
		for k in 30:
			e["d"] = Vector2.from_angle(r.randf() * TAU) * r.randf()
			e["v"] = [-1.0, 0.0, 1.0][r.randi() % 3]
			e["q"] = r.randf() < 0.3
			for i in 120:
				await get_tree().physics_frame
		d.recommencer()
		var m := Mesures.memoire_mio()
		var o := int(Performance.get_monitor(Performance.OBJECT_COUNT))
		if minute == 1:
			debut = m
			objets = o
		print("minute %d : %d Mio, %d objets, %d noeuds" % [minute + 1, m, o, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	var pente := Mesures.memoire_mio() - debut
	var po := int(Performance.get_monitor(Performance.OBJECT_COUNT)) - objets
	print("derive de la minute 2 a la minute 10 : %d Mio, %d objets" % [pente, po])
	get_tree().quit(0 if pente < 20 and po < 200 else 1)
