class_name Marionnette
extends Node3D
## Gestes d'un personnage assis. Aucune décision ici : l'équipage choisit la
## posture et le point regardé, la marionnette joue le mouvement.

enum Posture { REPOS, PECHE, GUETTE, JUMELLES, APPAREIL, SURSAUT, PENCHE }

@export var enfant: bool = false
@export var posture: Posture = Posture.REPOS
@export var phase: float = 0.0

## Point du monde à regarder, Vector3.INF pour un regard libre.
var regard: Vector3 = Vector3.INF

var _sq: Skeleton3D
var _os: Dictionary[StringName, int] = {}
var _base: Quaternion
var _repos: Dictionary[StringName, Quaternion] = {}
var _angles: Dictionary[StringName, Vector3] = {}
var _objet_main: Node3D


func _ready() -> void:
	_sq = find_children("*", "Skeleton3D", true, false)[0]
	for i in _sq.get_bone_count():
		var n := StringName(_sq.get_bone_name(i))
		_os[n] = i
		_repos[n] = _sq.get_bone_rest(i).basis.get_rotation_quaternion()
		_angles[n] = Vector3.ZERO
	_base = _sq.get_bone_global_rest(_os[&"bassin"]).basis.get_rotation_quaternion()
	var fichier := "appareil_photo" if enfant else "jumelles"
	_objet_main = (load("res://assets/modeles/%s.glb" % fichier) as PackedScene).instantiate()
	add_child(_objet_main)
	var m: Material = load("res://donnees/materiaux/carrosserie.tres")
	for mi: MeshInstance3D in _objet_main.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m


## Position de l'œil, pour un capteur ou un cadrage.
func position_oeil() -> Vector3:
	var e := 0.80 if enfant else 1.06
	return _sq.global_transform * (_sq.get_bone_global_pose(_os[&"tete"]).origin + Vector3(0, 0.20, -0.13) * e)


## Direction réellement regardée par la tête.
func direction_regard() -> Vector3:
	var b := _sq.get_bone_global_pose(_os[&"tete"]).basis.orthonormalized() * Basis(_base).inverse()
	return (_sq.global_basis.orthonormalized() * b * Vector3.FORWARD).normalized()


## Vrai quand la tête a fini de se tourner vers le point demandé.
func regarde_le_point() -> bool:
	return regard != Vector3.INF and direction_regard().dot((regard - position_oeil()).normalized()) > 0.94


func _physics_process(delta: float) -> void:
	var t := Horloge.temps + phase
	var lacet := sin(t * 0.31) * 0.45 + sin(t * 0.73) * 0.18
	var tang := -0.10 + sin(t * 0.43) * 0.06
	if regard != Vector3.INF:
		var l := global_transform.affine_inverse() * regard - Vector3(0, 1.2, 0)
		lacet = clampf(atan2(l.x, -l.z), -2.3, 2.3)
		tang = clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.9, 0.5)
	var torse := Vector3(sin(t * 1.3) * 0.012 - 0.05, lacet * 0.42, 0.0)
	var tete := Vector3(tang, lacet * 0.58, 0.0)
	# Bras : x lever vers l'avant, y ouvrir vers la droite, z rouler.
	var bg := Vector3(0.05, 0, 0)
	var ag := Vector3.ZERO
	var bd := Vector3(0.05, 0, 0)
	var ad := Vector3.ZERO
	match posture:
		Posture.PECHE:
			bd = Vector3(0.35 + sin(t * 0.9) * 0.03, 0.10, 0)
			ad = Vector3(0.30, 0, 0)
		Posture.GUETTE:
			torse.x -= 0.16
			bd = Vector3(0.95, 0.0, 0)
			ad = Vector3(1.05, -0.35, 0)
		Posture.JUMELLES, Posture.APPAREIL:
			torse.x -= 0.06
			bg = Vector3(0.78, 0.18, 0)
			ag = Vector3(1.32, 0.30, 0)
			bd = Vector3(0.78, -0.18, 0)
			ad = Vector3(1.32, -0.30, 0)
		Posture.SURSAUT:
			torse.x += 0.30
			bg = Vector3(0.5, -0.45, 0)
			bd = Vector3(0.5, 0.45, 0)
		Posture.PENCHE:
			torse.x -= 0.42
			torse.z = clampf(lacet, -1.0, 1.0) * 0.30
	var k := 1.0 - exp(-(11.0 if posture == Posture.SURSAUT else 4.5) * delta)
	for paire: Array in [[&"torse", torse], [&"tete", tete], [&"bras_G", bg], [&"avantbras_G", ag], [&"bras_D", bd], [&"avantbras_D", ad]]:
		var n: StringName = paire[0]
		_angles[n] = _angles[n].lerp(paire[1], k)
		var a := _angles[n]
		var q := Quaternion(Vector3.UP, -a.y) * Quaternion(Vector3.RIGHT, a.x) * Quaternion(Vector3.BACK, -a.z)
		_sq.set_bone_pose_rotation(_os[n], _repos[n] * (_base.inverse() * q * _base))
	_tenir()


func _tenir() -> void:
	var e := 0.80 if enfant else 1.06
	var leve := posture == Posture.JUMELLES or posture == Posture.APPAREIL
	var os_ := _os[&"tete"] if leve else _os[&"torse"]
	var g := _sq.get_bone_global_pose(os_)
	var b := g.basis.orthonormalized() * Basis(_base).inverse()
	var d := Vector3(0, 0.205, -0.21) * e if leve else Vector3(0, 0.22, -0.20) * e
	_objet_main.global_transform = _sq.global_transform * Transform3D(b, g.origin + b * d)
