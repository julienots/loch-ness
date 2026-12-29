class_name CameraPoursuite
extends Camera3D
## Troisième personne, un peu au-dessus du dos. Jamais de demi-tour
## automatique, jamais d'objectif à cheval sur la ligne d'eau.

@export var distance_min: float = 9.2
@export var distance_max: float = 13.0
@export var marge_eau: float = 0.38

var nessie: Nessie
var cap: float = 0.0
var tangage: float = -0.27
var sous_eau: bool = true
var active: bool = true

var _distance: float = 9.5
var _depuis_geste: float = 10.0
var _depuis_bascule: float = 1.0
var _pivot: Vector3
var _y_lisse: float = 0.0
var _secousse: float = 0.0
var _sonde := SphereShape3D.new()
var _requete := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	fov = 65.0
	near = 0.12
	far = 2200.0
	_sonde.radius = 0.35
	_requete.shape = _sonde
	_requete.collision_mask = Couches.TERRAIN | Couches.DECOR | Couches.BATEAUX | Couches.OBJECTIF
	_requete.collide_with_areas = true
	process_physics_priority = 10


func suivre(n: Nessie) -> void:
	nessie = n
	recaler()


func recaler() -> void:
	cap = nessie.cap
	tangage = -0.27
	_pivot = _pivot_vise()
	sous_eau = _pivot.y < nessie.hauteur_eau
	_y_lisse = _pivot.y
	_placer(1.0)
	reset_physics_interpolation()


## Glissement du pouce, en fraction de la hauteur d'écran.
func tourner(d: Vector2) -> void:
	var s: float = Reglages.lire("sensibilite_vue")
	cap = wrapf(cap + d.x * 2.9 * s, -PI, PI)
	tangage = clampf(tangage - d.y * 1.9 * s, -1.05, 0.75)
	_depuis_geste = 0.0


func secouer(force: float) -> void:
	if Reglages.lire("secousses"):
		_secousse = minf(1.0, _secousse + force)


func _pivot_vise() -> Vector3:
	var p := nessie.global_position + nessie.avant() * 2.4 + Vector3.UP * 1.45
	match nessie.emergence:
		EtatCorps.Emergence.COU: p += Vector3.UP * 0.75 + Vector3(cos(cap), 0, sin(cap)) * 1.5
		EtatCorps.Emergence.NARINES: p.y += 0.85
	return p


func _physics_process(delta: float) -> void:
	if nessie == null or not active:
		return
	_depuis_geste += delta
	_depuis_bascule += delta
	# Recentrage doux, seulement en nage franche et jamais face à la caméra.
	var force: float = Reglages.lire("recentrage")
	if _depuis_geste > 1.4 and force > 0.01 and nessie.vitesse_avant > 1.0:
		var e := angle_difference(cap, nessie.cap)
		var poids := clampf(1.0 - absf(e) / 2.6, 0.0, 1.0) * smoothstep(1.4, 2.6, _depuis_geste)
		cap = wrapf(cap + e * poids * force * 1.5 * delta, -PI, PI)
		var t := -0.20
		if nessie.emergence == EtatCorps.Emergence.IMMERGE:
			t = -0.27 + nessie.assiette * 0.55
		elif nessie.emergence == EtatCorps.Emergence.COU:
			t = -0.10
		tangage = lerpf(tangage, t, (1.0 - exp(-0.9 * force * delta)) * poids)
	_placer(delta)


func _placer(delta: float) -> void:
	_pivot = _pivot.lerp(_pivot_vise(), 1.0 - exp(-9.0 * delta))
	var allure := clampf(nessie.vitesse_avant / 12.0, 0.0, 1.0)
	var voulue := lerpf(distance_min, distance_max, allure)
	if nessie.emergence == EtatCorps.Emergence.COU:
		voulue *= 0.76
	fov = lerpf(fov, 65.0 + (6.0 * allure if Reglages.lire("balancement") else 0.0), 1.0 - exp(-3.0 * delta))
	var sens := Vector3(-sin(cap) * cos(tangage), -sin(tangage), cos(cap) * cos(tangage))

	# Sonde volumétrique : rapprochement vif, retour lent.
	var espace := get_world_3d().direct_space_state
	_requete.transform = Transform3D(Basis(), _pivot)
	_requete.motion = sens * voulue
	var libre: float = espace.cast_motion(_requete)[0]
	var cible := maxf(voulue * libre, 2.2)
	_distance = lerpf(_distance, cible, 1.0 - exp(-(16.0 if cible < _distance else 2.2) * delta))
	var p := _pivot + sens * _distance

	# Bascule air / eau : seuils écartés, durée minimale, bande interdite.
	var h := Vagues.hauteur(p.x, p.z)
	if _depuis_bascule > 0.45:
		# Immergée, elle garde l'objectif sous l'eau avec elle : vue de l'air,
		# la tourbe la rendrait invisible. Il faut lever franchement la vue pour sortir.
		var dessous := nessie.emergence == EtatCorps.Emergence.IMMERGE
		var veut_air := p.y > h + (3.2 if dessous else -0.1)
		var veut_eau := p.y < h + (1.8 if dessous else -1.7)
		if sous_eau and veut_air:
			sous_eau = false
			_depuis_bascule = 0.0
		elif not sous_eau and veut_eau:
			sous_eau = true
			_depuis_bascule = 0.0
	var fond := Relief.hauteur(p.x, p.z) + 0.6
	if sous_eau:
		p.y = clampf(p.y, minf(fond, h - marge_eau - 0.1), h - marge_eau)
	else:
		p.y = maxf(p.y, maxf(h + marge_eau, fond))
	# Au franchissement, la hauteur glisse vite mais sans saut visible.
	_y_lisse = p.y if delta >= 1.0 else lerpf(_y_lisse, p.y, 1.0 - exp(-14.0 * delta))
	if sous_eau:
		_y_lisse = minf(_y_lisse, h - marge_eau * 0.8)
	else:
		_y_lisse = maxf(_y_lisse, h + marge_eau * 0.8)
	p.y = _y_lisse
	p = _hors_barque(p)
	var regard := _pivot + nessie.avant() * allure * 1.6
	if p.distance_squared_to(regard) > 0.01:
		look_at_from_position(p, regard, Vector3.UP)
	if _secousse > 0.001:
		var t := Horloge.temps * 31.0
		h_offset = sin(t) * 0.16 * _secousse
		v_offset = sin(t * 1.31 + 1.0) * 0.16 * _secousse
		_secousse = maxf(0.0, _secousse - delta * 2.4)
	else:
		h_offset = 0.0
		v_offset = 0.0


## Dernier rempart : le recalage vertical peut ramener l'objectif dans une
## barque que la sonde avait évitée. On le ressort alors par-dessus.
func _hors_barque(p: Vector3) -> Vector3:
	for b: Barque in get_tree().get_nodes_in_group(&"barques"):
		var l := b.to_local(p)
		if absf(l.x) < 1.5 and absf(l.z) < 3.45 and l.y > -0.2 and l.y < 2.6 and not sous_eau:
			p.y += 2.6 - l.y
			_y_lisse = p.y
	return p
