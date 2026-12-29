class_name Habillage
## Remplace les matériaux importés par ceux du jeu, d'après leur nom.


static func appliquer(racine: Node, base: String = "peint") -> void:
	for mi: MeshInstance3D in racine.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var nom := m.resource_name if m else "Peint"
			var cle := "lampe" if nom.begins_with("Lampe") else "feuillage" if nom.begins_with("Feuillage") else base
			mi.set_surface_override_material(i, load("res://donnees/materiaux/%s.tres" % cle))
