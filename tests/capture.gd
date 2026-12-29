extends Node
## Captures de contrôle. godot --path . res://tests/capture.tscn -- dossier scenario
var dossier: String
var p: Node
var sc: String

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	dossier = a[0]
	sc = a[1]
	p = (load("res://scenes/principal.tscn") as PackedScene).instantiate()
	add_child(p)
	await attendre(1.6)
	call(sc)

func attendre(s: float) -> void:
	var t := Horloge.temps + s
	while Horloge.temps < t:
		await get_tree().process_frame

func cliche(nom: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dossier, nom])
	print(nom, " appels=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" triangles=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func fin() -> void:
	get_tree().quit()

func toucher(i: int, pos: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = pos
	e.pressed = on
	p.commandes.gerer(e)

func glisser(i: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = pos
	p.commandes.gerer(e)

func titre() -> void:
	await attendre(3.0)
	await cliche("titre")
	fin()

func ouverture() -> void:
	p.menus.nouvelle_partie.emit()
	await attendre(2.6)
	await cliche("ouverture_1")
	await attendre(5.4)
	await cliche("ouverture_2")
	fin()

func jouer() -> void:
	p.menus.nouvelle_partie.emit()
	await attendre(1.5)
	toucher(0, Vector2(200, 560), true)
	glisser(0, Vector2(200, 500))

func nage() -> void:
	await jouer()
	await attendre(4.0)
	await cliche("nage_1")
	toucher(1, p.commandes.centre("vertical") + Vector2(0, -80), true)
	await attendre(2.2)
	await cliche("nage_2")
	toucher(0, Vector2.ZERO, false)
	await attendre(2.5)
	await cliche("nage_3")
	fin()

func explorer() -> void:
	# Vues de contrôle posées à la main, sans interface.
	p.menus.nouvelle_partie.emit()
	await attendre(1.4)
	toucher(0, Vector2(200, 560), true)
	toucher(0, Vector2(200, 560), false)
	await attendre(1.6)
	p.hud.visible = false
	p.commandes.visible = false
	p.get("_date").visible = false
	var n: Nessie = p.dores.nessie
	var i := 0
	for v: Array in [[Vector3(-20, -7, 40), 20.0, -40.0, -0.10], [Vector3(30, -4, 70), 70.0, 60.0, -0.05], [Vector3(-60, -14, 60), 200.0, 170.0, 0.12]]:
		n.placer(v[0], deg_to_rad(v[1]))
		p.dores.camera.recaler()
		p.dores.camera.cap = deg_to_rad(v[2] + v[1])
		p.dores.camera.tangage = v[3]
		toucher(0, Vector2(200, 560), true)
		glisser(0, Vector2(200, 520))
		await attendre(1.3)
		i += 1
		await cliche("vue_%d" % i)
	fin()

func rive() -> void:
	await attendre(1.0)
	p.menus.visible = false
	var c: Camera3D = p.get("_cam")
	p.set("etat", 99)
	var i := 0
	for v: Array in [[Vector3(38, 2.2, -28), Vector3(110, 7, -105), 55.0], [Vector3(20, 1.0, -78), Vector3(52, 1.2, -128), 55.0], [Vector3(6, 0.7, -2.2), Vector3(6.2, 0.8, -8), 45.0], [Vector3(20, 1.2, 60), Vector3(66, 2, 92), 55.0]]:
		c.fov = v[2]
		c.look_at_from_position(v[0], v[1])
		await attendre(0.5)
		i += 1
		await cliche("rive_%d" % i)
	fin()
