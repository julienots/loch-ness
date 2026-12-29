class_name EffetsNessie
extends Node3D
## Gerbes, souffle, gouttes, limon et bulles. Émetteurs réutilisés, jamais
## recréés. Aucun effet ne modifie la perception des humains.

var nessie: Nessie
var remous: CarteRemous
var camera: CameraPoursuite

var _gerbe: GPUParticles3D
var _embrun: GPUParticles3D
var _brume: GPUParticles3D
var _gouttes: GPUParticles3D
var _limon: GPUParticles3D
var _bulles: GPUParticles3D
var _neige: GPUParticles3D
var _rayons: MeshInstance3D
var _reste_gouttes: float = 0.0
var _depuis_goutte: float = 0.0
var _doux: Texture2D


func installer(n: Nessie, r: CarteRemous, c: CameraPoursuite) -> void:
	nessie = n
	remous = r
	camera = c
	_doux = _tache()
	var blanc := Color(0.80, 0.86, 0.86)
	_gerbe = _systeme(70, 1.5, Vector3(0, 1, 0), 38.0, Vector2(4.0, 8.5), -9.0, Vector2(0.10, 0.34), blanc, 0.75, true)
	_embrun = _systeme(26, 1.9, Vector3(0, 1, 0), 60.0, Vector2(1.0, 3.2), -2.2, Vector2(0.9, 2.2), blanc, 0.26, true)
	_brume = _systeme(30, 1.7, Vector3(0, 1, 0), 15.0, Vector2(2.2, 4.4), -1.6, Vector2(0.45, 1.3), Color(0.86, 0.90, 0.90), 0.30, true)
	_gouttes = _systeme(46, 0.9, Vector3(0, -1, 0), 25.0, Vector2(0.0, 0.6), -9.0, Vector2(0.05, 0.11), blanc, 0.8, false)
	_limon = _systeme(34, 3.6, Vector3(0, 1, 0), 70.0, Vector2(0.4, 1.7), -0.12, Vector2(1.0, 2.6), Color(0.17, 0.155, 0.09), 0.34, true)
	_bulles = _systeme(40, 1.8, Vector3(0, 1, 0), 45.0, Vector2(0.5, 1.8), 1.2, Vector2(0.03, 0.12), Color(0.62, 0.68, 0.52), 0.55, true)
	_neige = _systeme(110, 7.0, Vector3(0.6, 0.1, 0.4), 60.0, Vector2(0.03, 0.18), 0.0, Vector2(0.03, 0.09), Color(0.62, 0.62, 0.38), 0.55, false)
	var pm := _neige.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13, 7, 13)
	_neige.preprocess = 6.0
	_neige.visibility_aabb = AABB(Vector3(-20, -12, -20), Vector3(40, 24, 40))
	_gouttes.emitting = false
	_rayons = _faisceaux()
	add_child(_rayons)
	n.souffle_expire.connect(_sur_souffle)
	n.queue_frappee.connect(_sur_queue)
	n.plongee_faite.connect(_sur_plongee)
	n.emergence_changee.connect(_sur_emergence)
	n.pointe_lancee.connect(_sur_pointe)
	n.grondement_emis.connect(_sur_grondement)
	n.contact_dur.connect(_sur_contact)


func _tache() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _systeme(n: int, vie: float, dir: Vector3, ouverture: float, v: Vector2, gravite: float, taille: Vector2, c: Color, alpha: float, salve: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = vie
	p.one_shot = salve
	p.explosiveness = 0.86 if salve else 0.0
	p.emitting = not salve
	p.local_coords = false
	p.fixed_fps = 30
	p.visibility_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18))
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := ParticleProcessMaterial.new()
	m.direction = dir
	m.spread = ouverture
	m.initial_velocity_min = v.x
	m.initial_velocity_max = v.y
	m.gravity = Vector3(0, gravite, 0)
	m.damping_min = 0.4
	m.damping_max = 1.2
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.45
	m.scale_min = taille.x
	m.scale_max = taille.y
	m.angle_min = 0.0
	m.angle_max = 360.0
	var ec := CurveTexture.new()
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.45))
	cv.add_point(Vector2(0.35, 1.0))
	cv.add_point(Vector2(1, 1.0 if alpha < 0.5 else 0.35))
	ec.curve = cv
	m.scale_curve = ec
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, alpha), Color(c, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.billboard_keep_scale = true
	mt.vertex_color_use_as_albedo = true
	mt.albedo_texture = _doux
	mt.render_priority = 5
	q.material = mt
	p.draw_pass_1 = q
	add_child(p)
	return p


## Quelques rayons cassés près de la surface, ancrés au monde.
func _faisceaux() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 14:
		var a := r.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(4, 17)
		var l := r.randf_range(0.9, 2.6)
		var d := Vector3(-0.45, -1.0, 0.17) * r.randf_range(8, 13)
		var c := Vector3(0.35, 0, 0.94) * l
		var pts := [o - c, o + c, o + c * 2.1 + d, o - c * 2.1 + d]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[k])
			st.set_color(Color(r.randf(), 0, 0))
			st.add_vertex(pts[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float temps_eau;
uniform float force = 0.0;
void fragment() {
	float b = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float v = smoothstep(0.0, 0.10, UV.y) * pow(1.0 - UV.y, 1.6);
	float s = 0.55 + 0.45 * sin(temps_eau * (0.35 + COLOR.r * 0.5) + COLOR.r * 40.0);
	float pres = smoothstep(1.0, 5.0, length(VERTEX));
	// Un rayon vu par la tranche s'efface au lieu de devenir un trait.
	float face = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW));
	ALBEDO = vec3(0.30, 0.31, 0.155);
	ALPHA = b * b * v * s * pres * force * smoothstep(0.08, 0.65, face);
}"""
	var m := ShaderMaterial.new()
	m.shader = s
	m.render_priority = 3
	mi.material_override = m
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 25, 60))
	return mi


func _tirer(p: GPUParticles3D, o: Vector3) -> void:
	p.global_position = o
	p.restart()


func _sur_souffle(p: Vector3) -> void:
	_tirer(_brume, p)
	remous.rond(p, 0.16, 3.0)


func _sur_queue(p: Vector3, en_surface: bool) -> void:
	if en_surface:
		_tirer(_gerbe, p)
		_tirer(_embrun, p + Vector3.UP * 0.4)
		remous.rond(p, 1.0, 5.0)
		camera.secouer(0.55)
		Reglages.vibrer(90, 0.9)
	else:
		_tirer(_bulles, p)
		_souffler_limon(p)
		Reglages.vibrer(35, 0.4)


func _sur_plongee(v: float) -> void:
	var p := nessie.global_position + nessie.avant() * 2.0
	p.y = nessie.hauteur_eau
	remous.rond(p, clampf(0.25 + v * 0.05, 0.25, 0.8), 4.0)
	_tirer(_bulles, nessie.global_position + nessie.avant() * 1.5)
	if v > 5.0:
		_tirer(_embrun, p)


func _sur_emergence(e: EtatCorps.Emergence) -> void:
	if e == EtatCorps.Emergence.COU:
		_reste_gouttes = 4.5
	elif e == EtatCorps.Emergence.DOS:
		var p := nessie.global_position
		p.y = nessie.hauteur_eau
		_tirer(_embrun, p)
		remous.rond(p, 0.5, 4.0)


func _sur_pointe() -> void:
	camera.secouer(0.22)
	Reglages.vibrer(45, 0.5)
	_tirer(_bulles, nessie.global_position - nessie.avant() * 1.5)
	_souffler_limon(nessie.global_position)


func _sur_grondement(p: Vector3) -> void:
	_tirer(_bulles, p)
	camera.secouer(0.12)
	Reglages.vibrer(320, 0.35)


func _sur_contact(f: float) -> void:
	camera.secouer(0.25 * f)
	Reglages.vibrer(int(30 + 50 * f), 0.4 + 0.5 * f)


func _souffler_limon(p: Vector3) -> void:
	var sol := Relief.hauteur(p.x, p.z)
	if p.y - sol < 3.8 and sol < -2.0:
		_tirer(_limon, Vector3(p.x, sol + 0.4, p.z))


func _process(delta: float) -> void:
	if nessie == null:
		return
	var cam := camera.get_global_transform_interpolated().origin if camera.current else get_viewport().get_camera_3d().global_position
	_neige.global_position = cam
	var dessous := cam.y < Vagues.hauteur(cam.x, cam.z)
	_neige.visible = dessous
	var prof := maxf(0.0, -cam.y)
	_rayons.visible = dessous and prof < 14.0
	_rayons.global_position = Vector3(snappedf(cam.x, 24.0), nessie.hauteur_eau - 0.1, snappedf(cam.z, 24.0))
	(_rayons.material_override as ShaderMaterial).set_shader_parameter("force", 0.42 * exp(-prof * 0.12))
	# Gouttes le long du cou pendant les premières secondes à l'air.
	_reste_gouttes = maxf(0.0, _reste_gouttes - delta)
	_gouttes.emitting = _reste_gouttes > 0.0 and nessie.emergence == EtatCorps.Emergence.COU
	if _gouttes.emitting:
		var pts := nessie.corps.points_visibles()
		_gouttes.global_position = pts[randi() % 4].position
		_depuis_goutte += delta
		if _depuis_goutte > 0.22:
			_depuis_goutte = 0.0
			remous.rond(nessie.corps.position_tete() + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 1.4)), 0.05, 1.2)
