class_name Barque
extends AnimatableBody3D
## Coque flottante : suit la houle, prend les coups, dérive. Ne connaît ni
## Nessie ni les perceptions. Le pilote (équipage) lui donne un point et une
## allure ; elle respecte son rayon de virage et les hauts-fonds.

signal heurtee(force: float)

@export var vitesse_max: float = 2.8
@export var lacet_max: float = 0.42
@export var tirant_eau: float = 0.9

var cap: float = 0.0
var allure: float = 0.0
## Vrai quand le moteur tourne : le son et les capteurs peuvent s'en servir.
var moteur: bool = false

var _cible: Vector3 = Vector3.INF
var _allure_voulue: float = 0.0
var _y: float = 0.0
var _vy: float = 0.0
var _incl: Vector2
var _v_incl: Vector2
var _derive: Vector3
var _poussee: float = 0.0


func _ready() -> void:
	sync_to_physics = false
	add_to_group(&"barques")
	collision_layer = Couches.BATEAUX
	collision_mask = 0
	cap = -rotation.y
	_y = Vagues.hauteur(global_position.x, global_position.z)


func avant() -> Vector3:
	return Vector3(sin(cap), 0, -cos(cap))


## Repose la barque à plat, sans élan ni ordre en cours.
func placer(p: Vector3, nouveau_cap: float) -> void:
	arreter()
	cap = nouveau_cap
	allure = 0.0
	_y = Vagues.hauteur(p.x, p.z)
	_vy = 0.0
	_incl = Vector2.ZERO
	_v_incl = Vector2.ZERO
	_derive = Vector3.ZERO
	_poussee = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, -cap), Vector3(p.x, _y, p.z))
	reset_physics_interpolation()


func aller_vers(point: Vector3, p_allure: float = 0.6) -> void:
	_cible = point
	_allure_voulue = clampf(p_allure, 0.0, 1.0) * vitesse_max


func arreter() -> void:
	_cible = Vector3.INF
	_allure_voulue = 0.0


## Impulsion appliquée en un point du monde (coup de queue, dos qui soulève).
func pousser(impulsion: Vector3, point: Vector3) -> void:
	var l := global_transform.affine_inverse() * point
	_vy += impulsion.y
	_v_incl.x += impulsion.y * clampf(l.z / 2.4, -1.0, 1.0) * 0.55
	_v_incl.y += impulsion.y * clampf(l.x / 0.8, -1.0, 1.0) * -0.8
	var plat := Vector3(impulsion.x, 0, impulsion.z)
	_derive += plat
	_v_incl.y += plat.dot(global_basis.x) * 0.25
	if impulsion.length() > 0.5:
		heurtee.emit(clampf(impulsion.length() / 3.0, 0.0, 1.0))


func vibrer(force: float) -> void:
	_v_incl += Vector2(0.25, 0.4) * force


## Poids porté par un corps placé dessous, recalculé à chaque pas.
func soulever(force: float) -> void:
	_poussee = maxf(_poussee, force)


func _physics_process(delta: float) -> void:
	_piloter(delta)
	var p := global_position
	var a := avant()
	var d := Vector3(-a.z, 0, a.x)
	var h_av := Vagues.hauteur(p.x + a.x * 1.9, p.z + a.z * 1.9)
	var h_ar := Vagues.hauteur(p.x - a.x * 1.9, p.z - a.z * 1.9)
	var h_d := Vagues.hauteur(p.x + d.x * 0.7, p.z + d.z * 0.7)
	var h_g := Vagues.hauteur(p.x - d.x * 0.7, p.z - d.z * 0.7)
	var niveau := (h_av + h_ar + h_d + h_g) * 0.25 + _poussee
	_vy += ((niveau - _y) * 20.0 - _vy * 4.2) * delta
	_y += _vy * delta
	var vise := Vector2(atan2(h_av - h_ar, 3.8) + allure * 0.016, atan2(h_g - h_d, 1.4) * 0.75)
	_v_incl += ((vise - _incl) * 15.0 - _v_incl * 2.3) * delta
	_incl += _v_incl * delta
	_incl = _incl.clamp(Vector2(-0.30, -0.42), Vector2(0.30, 0.42))
	_poussee = move_toward(_poussee, 0.0, delta * 1.2)
	_derive = _derive.lerp(Vector3(Vagues.vent.x, 0, Vagues.vent.y) * 0.035, 1.0 - exp(-0.7 * delta))
	var suiv := p + (a * allure + _derive) * delta
	if Relief.hauteur(suiv.x, suiv.z) > -tirant_eau:
		suiv = p
		allure = 0.0
		_derive = Vector3.ZERO
	global_transform = Transform3D(Basis.from_euler(Vector3(_incl.x, -cap, _incl.y)), Vector3(suiv.x, _y, suiv.z))


func _piloter(delta: float) -> void:
	var voulu := 0.0
	if _cible != Vector3.INF:
		var v := _cible - global_position
		v.y = 0.0
		if v.length() < 3.0:
			arreter()
		else:
			var e := angle_difference(cap, atan2(v.x, -v.z))
			voulu = _allure_voulue * lerpf(1.0, 0.35, clampf(absf(e) / 1.6, 0.0, 1.0))
			# Pas de pivot sur place : il faut de l'erre pour virer.
			var erre := clampf(allure / 1.2, 0.0, 1.0)
			cap = wrapf(cap + clampf(e * 0.9, -lacet_max, lacet_max) * erre * delta, -PI, PI)
			_v_incl.y += clampf(e, -1.0, 1.0) * erre * 0.10 * delta
	moteur = voulu > 0.05
	allure = move_toward(allure, voulu, (0.8 if voulu > allure else 0.45) * delta)
