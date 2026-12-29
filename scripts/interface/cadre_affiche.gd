class_name CadreAffiche
extends Control
## Cadre d'affiche touristique usée posé sur la scène vivante.

var _usure: PackedVector2Array = []
var _rayons: PackedFloat32Array = []
var _maille := ArrayMesh.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	var r := RandomNumberGenerator.new()
	r.seed = 87
	for i in 420:
		var cote := r.randi() % 4
		var t := r.randf()
		var e := absf(r.randfn(0.0, 0.5))
		_usure.append([Vector2(t, e * 0.03), Vector2(t, 1.0 - e * 0.03), Vector2(e * 0.018, t), Vector2(1.0 - e * 0.018, t)][cote])
		_rayons.append(r.randf_range(0.6, 3.2))


func _draw() -> void:
	# Dégradé à droite : le texte reste lisible sans boîte opaque.
	var a := Color(ThemeJeu.TOURBE.darkened(0.35), 0.0)
	var b := Color(ThemeJeu.TOURBE.darkened(0.35), 0.80)
	var x := size.x * 0.40
	draw_polygon(PackedVector2Array([Vector2(x, 0), size * Vector2(0.72, 0), size * Vector2(0.72, 1), Vector2(x, size.y)]), PackedColorArray([a, b, b, a]))
	draw_rect(Rect2(size.x * 0.72, 0, size.x * 0.28, size.y), b)
	var m := 16.0
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = ThemeJeu.PAPIER
	s.set_border_width_all(int(m))
	s.set_corner_radius_all(0)
	draw_style_box(s, Rect2(Vector2.ZERO, size))
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = Color(ThemeJeu.PAPIER, 0.75)
	f.set_border_width_all(2)
	f.set_corner_radius_all(20)
	f.corner_detail = 12
	draw_style_box(f, Rect2(Vector2.ONE * (m + 12), size - Vector2.ONE * (m + 12) * 2))
	# Éclats de peinture réunis en un seul maillage : un appel, pas des centaines.
	var v := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var teinte := Color(ThemeJeu.TOURBE.lerp(ThemeJeu.FOUGERE, 0.3), 0.55)
	for i in _usure.size():
		var o := v.size()
		for k in 8:
			v.append(_usure[i] * size + Vector2.from_angle(TAU * k / 8.0) * _rayons[i])
			c.append(teinte)
		for k in range(1, 7):
			idx.append_array([o, o + k, o + k + 1])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_INDEX] = idx
	_maille.clear_surfaces()
	_maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	draw_mesh(_maille, null)
