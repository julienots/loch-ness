extends Node
## Hauteur du loch, identique pour le rendu, les bateaux et la nage.
## Les phases sont calculées ici puis envoyées au shader : pas de dérive
## entre processeur et processeur graphique, même après des heures.

const NOMBRE := 5
const LONGUEURS: Array[float] = [23.0, 13.7, 7.9, 4.6, 2.9]
const AMPLITUDES: Array[float] = [0.115, 0.075, 0.042, 0.022, 0.012]
const ANGLES: Array[float] = [0.0, 0.55, -0.42, 1.05, -0.95]
const CLAPOT_REFERENCE := 0.35
const VITESSE_ANNEAU := 4.2
const DUREE_ANNEAU := 7.0

class Anneau:
	var centre: Vector2
	var depart: float
	var amplitude: float

var clapot: float = CLAPOT_REFERENCE
var vent: Vector2 = Vector2(0.8, -0.35)

var _nombre_onde: PackedVector2Array = []
var _pulsation: PackedFloat32Array = []
var _anneaux: Array[Anneau] = []


func _ready() -> void:
	_calculer()


func appliquer(conditions: ConditionsScene) -> void:
	clapot = conditions.clapot
	vent = conditions.vent
	_calculer()
	RenderingServer.global_shader_parameter_set(&"vent_scene", vent)


func _calculer() -> void:
	_nombre_onde.clear()
	_pulsation.clear()
	var base := vent.angle()
	for i in NOMBRE:
		var k := TAU / LONGUEURS[i]
		_nombre_onde.append(Vector2.from_angle(base + ANGLES[i]) * k)
		_pulsation.append(sqrt(9.81 * k))


func amplitude(i: int) -> float:
	return AMPLITUDES[i] * clapot / CLAPOT_REFERENCE


## Hauteur de l'eau en (x, z) au temps donné, remous circulaires compris.
func hauteur(x: float, z: float, t: float = Horloge.temps) -> float:
	var h := 0.0
	for i in NOMBRE:
		var k := _nombre_onde[i]
		h += sin(k.x * x + k.y * z - _pulsation[i] * t) * amplitude(i)
	for a in _anneaux:
		var age := t - a.depart
		if age <= 0.0 or age > DUREE_ANNEAU:
			continue
		var ecart := Vector2(x, z).distance_to(a.centre) - age * VITESSE_ANNEAU
		h += a.amplitude * exp(-ecart * ecart / 2.6) * exp(-age * 0.55) * cos(ecart * 1.5)
	return h


func normale(x: float, z: float, t: float = Horloge.temps) -> Vector3:
	const E := 0.6
	var dx := hauteur(x + E, z, t) - hauteur(x - E, z, t)
	var dz := hauteur(x, z + E, t) - hauteur(x, z - E, t)
	return Vector3(-dx, 2.0 * E, -dz).normalized()


## Onde circulaire qui soulève vraiment les coques sur son passage.
func ajouter_anneau(centre: Vector3, force: float) -> void:
	var a := Anneau.new()
	a.centre = Vector2(centre.x, centre.z)
	a.depart = Horloge.temps
	a.amplitude = force
	_anneaux = _anneaux.filter(func(b: Anneau) -> bool: return Horloge.temps - b.depart < DUREE_ANNEAU)
	if _anneaux.size() >= 6:
		_anneaux.pop_front()
	_anneaux.append(a)


func effacer_anneaux() -> void:
	_anneaux.clear()


## Ondes au format du shader : (kx, kz, phase, amplitude).
func ondes_pour_shader(t: float) -> PackedVector4Array:
	var r := PackedVector4Array()
	for i in NOMBRE:
		r.append(Vector4(_nombre_onde[i].x, _nombre_onde[i].y, fposmod(_pulsation[i] * t, TAU), amplitude(i)))
	return r
