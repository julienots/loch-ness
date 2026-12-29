class_name BarqueDores
extends Barque
## La barque des Ross : coque, thermos, lanterne, ligne de pêche, occupants.
## Les occupants ne perçoivent rien ici. L'équipage (scripts/equipage) se
## branche sur `calum`, `isla` et l'API de Barque.

var calum: Marionnette
var isla: Marionnette
var lanterne: Node3D
var thermos: Node3D
var flotteur: MeshInstance3D

var _bout: Node3D
var _fil: MeshInstance3D
var _maille := ImmediateMesh.new()
var _tension: float = 0.0
var _roule: float = 0.0
var _v_roule: float = 0.0
var _canne: Node3D
var _thermos_repos: Vector3
var _flotteur_y: float = 0.0


func _ready() -> void:
	super()
	var m: Node3D = (load("res://assets/modeles/barque.glb") as PackedScene).instantiate()
	add_child(m)
	Habillage.appliquer(m)
	lanterne = m.find_child("Lanterne", true, false)
	thermos = m.find_child("Thermos", true, false)
	_canne = m.find_child("Canne", true, false)
	_bout = m.find_child("BoutCanne", true, false)
	_thermos_repos = thermos.position
	calum = _asseoir("calum", m.find_child("PlaceCalum", true, false), false, 0.0)
	isla = _asseoir("isla", m.find_child("PlaceIsla", true, false), true, 4.0)
	calum.posture = Marionnette.Posture.PECHE
	isla.posture = Marionnette.Posture.REPOS
	# Coque de collision : un fuseau, pas une caisse.
	var pts := PackedVector3Array()
	for a: Array in [[2.40, 0.50, 0.40], [2.40, 0.45, -0.15], [1.0, 0.80, 0.38], [1.0, 0.62, -0.22], [-0.8, 0.78, 0.38], [-0.8, 0.58, -0.22], [-2.0, 0.30, 0.50], [-2.0, 0.18, 0.0], [-2.5, 0.03, 0.75]]:
		pts.append(Vector3(a[1], a[2], a[0]))
		pts.append(Vector3(-a[1], a[2], a[0]))
	var f := ConvexPolygonShape3D.new()
	f.points = pts
	var c := CollisionShape3D.new()
	c.shape = f
	add_child(c)
	# L'objectif ne doit jamais entrer parmi les passagers.
	var garde := Area3D.new()
	garde.name = "GardeObjectif"
	garde.collision_layer = Couches.OBJECTIF
	garde.collision_mask = 0
	garde.monitoring = false
	var bg := BoxShape3D.new()
	bg.size = Vector3(2.3, 2.2, 6.2)
	var cg := CollisionShape3D.new()
	cg.shape = bg
	cg.position = Vector3(0, 1.1, 0)
	garde.add_child(cg)
	add_child(garde)
	var l := OmniLight3D.new()
	l.light_color = Color("ffc574")
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.position = lanterne.position + Vector3(0, 0.05, 0.1)
	add_child(l)
	_fil = MeshInstance3D.new()
	_fil.mesh = _maille
	_fil.top_level = true
	_fil.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.albedo_color = Color(0.75, 0.80, 0.80, 0.5)
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.render_priority = 2
	_fil.material_override = mf
	add_child(_fil)
	flotteur = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.055
	s.height = 0.15
	s.radial_segments = 12
	s.rings = 6
	flotteur.mesh = s
	flotteur.top_level = true
	var mo := StandardMaterial3D.new()
	mo.albedo_color = Color(0.85, 0.16, 0.05)
	mo.roughness = 0.35
	flotteur.material_override = mo
	add_child(flotteur)


func _asseoir(nom: String, place: Node3D, enfant_: bool, ph: float) -> Marionnette:
	var p := Marionnette.new()
	p.name = nom.capitalize()
	p.enfant = enfant_
	p.phase = ph
	p.add_child((load("res://assets/modeles/%s.glb" % nom) as PackedScene).instantiate())
	p.position = place.position
	add_child(p)
	for mi: MeshInstance3D in p.get_child(0).find_children("*", "MeshInstance3D", true, false):
		mi.material_override = load("res://donnees/materiaux/tissu.tres")
	return p


func position_ligne() -> Vector3:
	return flotteur.global_position


## Le corps de Nessie frôle la ligne : elle frémit et le flotteur plonge.
func frolement_ligne(force: float) -> void:
	_tension = maxf(_tension, force)


func _physics_process(delta: float) -> void:
	super(delta)
	_tension = move_toward(_tension, 0.0, delta * 0.45)
	# Le thermos roule sur le banc avec l'inclinaison.
	_v_roule += (-_incl.y * 7.0 - _v_roule * 1.4 - _roule * 1.2) * delta
	_roule = clampf(_roule + _v_roule * delta, -0.34, 0.20)
	if _roule <= -0.34 or _roule >= 0.20:
		_v_roule *= -0.25
	thermos.position = _thermos_repos + Vector3(_roule, 0, 0)
	thermos.rotation.x = -_roule / 0.048
	var p := global_transform * Vector3(3.5, 0, -1.9)
	var h := Vagues.hauteur(p.x, p.z)
	var tremble := sin(Horloge.temps * 21.0) * 0.05 * _tension
	_flotteur_y = lerpf(_flotteur_y, h + 0.03 - _tension * 0.30 + tremble, 1.0 - exp(-12.0 * delta))
	flotteur.global_position = Vector3(p.x + tremble, _flotteur_y, p.z)


func _process(_delta: float) -> void:
	var a := _bout.get_global_transform_interpolated().origin
	var b := flotteur.get_global_transform_interpolated().origin
	_maille.clear_surfaces()
	_maille.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 13:
		var u := i / 12.0
		var q := a.lerp(b, u)
		q.y -= sin(u * PI) * 0.35 * (1.0 - _tension)
		_maille.surface_add_vertex(q)
	# Le bas de ligne descend sous le flotteur, jusqu'au dos de Nessie.
	_maille.surface_add_vertex(b + Vector3(0.05, -2.6, 0.05))
	_maille.surface_end()
