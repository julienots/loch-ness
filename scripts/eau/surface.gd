class_name SurfaceEau
extends MeshInstance3D
## Nappe d'eau centrée sur la caméra, fine près d'elle et large au loin.

const ANNEAUX := 58
const SECTEURS := 96

var materiau: ShaderMaterial
var remous: CarteRemous
var barque: Node3D
var lampes: Array[Node3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = _construire()
	custom_aabb = AABB(Vector3(-1500, -3, -1500), Vector3(3000, 6, 3000))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	materiau = ShaderMaterial.new()
	materiau.shader = load("res://shaders/eau.gdshader")
	materiau.set_shader_parameter("rides", load("res://assets/textures/rides.png"))
	materiau.set_shader_parameter("motifs", load("res://assets/textures/motifs.png"))
	materiau.set_shader_parameter("relief", Relief.texture())
	materiau.render_priority = -10
	material_override = materiau


func regler(c: ConditionsScene) -> void:
	materiau.set_shader_parameter("clapot", c.clapot)
	materiau.set_shader_parameter("brume", 3.9 / c.portee_visuelle)
	materiau.set_shader_parameter("soleil_vers", -c.direction_soleil.normalized())


func brancher_remous(r: CarteRemous) -> void:
	remous = r
	materiau.set_shader_parameter("remous", r.get_texture())
	materiau.set_shader_parameter("remous_taille", CarteRemous.TAILLE_M)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var t := Horloge.temps_rendu()
	var p := cam.get_global_transform_interpolated().origin
	global_position = Vector3(snappedf(p.x, 0.5), 0.0, snappedf(p.z, 0.5))
	materiau.set_shader_parameter("ondes", Vagues.ondes_pour_shader(t))
	# Boucle longue : les flottants du GPU restent précis pendant des heures.
	RenderingServer.global_shader_parameter_set(&"temps_eau", fposmod(t, 3600.0))
	if remous:
		materiau.set_shader_parameter("remous_centre", Vector3(remous.centre.x, 0, remous.centre.y))
	if is_instance_valid(barque):
		materiau.set_shader_parameter("coque_inverse", barque.get_global_transform_interpolated().affine_inverse())
	var pos := PackedVector4Array()
	var coul := PackedVector3Array()
	for i in 4:
		if i < lampes.size() and is_instance_valid(lampes[i]):
			var g := lampes[i].global_position
			pos.append(Vector4(g.x, g.y, g.z, lampes[i].get_meta(&"force", 1.0)))
			coul.append(Vector3(1.0, 0.56, 0.22))
		else:
			pos.append(Vector4(0, 5, 0, 0))
			coul.append(Vector3.ZERO)
	materiau.set_shader_parameter("lampes", pos)
	materiau.set_shader_parameter("lampes_couleur", coul)


func _construire() -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var idx := PackedInt32Array()
	for i in range(1, ANNEAUX + 1):
		var u := float(i) / ANNEAUX
		var r := 26.0 * u + 1430.0 * pow(u, 5.5)
		for j in SECTEURS:
			var a := TAU * (j + 0.5 * (i % 2)) / SECTEURS
			v.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for j in SECTEURS:
		idx.append_array([0, 1 + j, 1 + (j + 1) % SECTEURS])
	for i in ANNEAUX - 1:
		for j in SECTEURS:
			var a := 1 + i * SECTEURS + j
			var b := 1 + i * SECTEURS + (j + 1) % SECTEURS
			idx.append_array([a, a + SECTEURS, b, b, a + SECTEURS, b + SECTEURS])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m
