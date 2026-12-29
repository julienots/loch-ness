class_name Ambiance
extends WorldEnvironment
## Lumière et brume. Passe de l'air à l'eau sans flash : la bascule suit la
## caméra, qui ne reste jamais sur la ligne d'eau.

var conditions: ConditionsScene
var soleil: DirectionalLight3D
var sous_eau: float = 0.0

var _ciel: ShaderMaterial


func installer(c: ConditionsScene) -> void:
	conditions = c
	var e := Environment.new()
	_ciel = ShaderMaterial.new()
	_ciel.shader = load("res://shaders/ciel.gdshader")
	_ciel.set_shader_parameter("motifs", load("res://assets/textures/motifs.png"))
	_ciel.set_shader_parameter("soleil_vers", -c.direction_soleil.normalized())
	var s := Sky.new()
	s.sky_material = _ciel
	s.radiance_size = Sky.RADIANCE_SIZE_64
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.6
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment = e
	soleil = DirectionalLight3D.new()
	soleil.light_color = Color(1.0, 0.72, 0.50)
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 55.0
	soleil.shadow_blur = 1.6
	soleil.shadow_opacity = 0.8
	add_child(soleil)
	soleil.look_at_from_position(Vector3.ZERO, c.direction_soleil, Vector3.UP)
	Reglages.soleil = soleil
	Reglages.appliquer()
	suivre(false, 0.0, 1.0)


func suivre(dans_eau: bool, profondeur: float, delta: float) -> void:
	sous_eau = move_toward(sous_eau, 1.0 if dans_eau else 0.0, delta * 9.0)
	var e := environment
	var air_brume := Color(0.485, 0.555, 0.590)
	var u := clampf(profondeur / 26.0, 0.0, 1.0)
	var eau := Color(0.355, 0.385, 0.245).lerp(Color(0.075, 0.110, 0.108), sqrt(u))
	var v := 1.0 if dans_eau else 0.0
	e.fog_light_color = air_brume.lerp(eau, v)
	e.fog_density = lerpf(3.9 / conditions.portee_visuelle * 0.8, lerpf(0.030, 0.040, u), v)
	e.fog_sky_affect = v
	e.fog_sun_scatter = lerpf(0.12, 0.0, v)
	e.ambient_light_color = Color(0.46, 0.60, 0.74).lerp(Color(0.62, 0.64, 0.42), v)
	e.ambient_light_energy = lerpf(0.72, lerpf(1.35, 0.75, u), v)
	soleil.light_energy = lerpf(0.95, lerpf(0.75, 0.12, u), v)
	RenderingServer.global_shader_parameter_set(&"camera_sous_eau", v)
	RenderingServer.global_shader_parameter_set(&"brume_eau", eau.srgb_to_linear())
	RenderingServer.global_shader_parameter_set(&"densite_eau", lerpf(0.030, 0.040, u))
