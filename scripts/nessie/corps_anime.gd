class_name CorpsAnime
extends Node3D
## Animation procédurale : le regard part, le cou accompagne, les épaules
## pivotent, le bassin puis la queue terminent la courbe.
## Calculée dans le pas physique : mêmes entrées, même posture.

const COU := 8
const QUEUE := 7
const COU_Z: Array[float] = [1.95, 2.55, 3.15, 3.72, 4.28, 4.83, 5.37, 5.9, 6.45]
const COU_Y: Array[float] = [0.066, 0.118, 0.163, 0.193, 0.224, 0.254, 0.284, 0.317, 0.36]
const QUEUE_Z: Array[float] = [2.2, 2.95, 3.7, 4.45, 5.2, 5.95, 6.7]
const MEMOIRE := 240

var regard: Vector3 = Vector3.INF
var paupiere_forcee: float = -1.0

var _n: Nessie
var _sq: Skeleton3D
var _os: Dictionary[StringName, int] = {}
var _repos: Dictionary[StringName, Quaternion] = {}
var _base: Quaternion
var _cap_passe: PackedFloat32Array = []
var _assiette_passee: PackedFloat32Array = []
var _curseur: int = 0
var _phase: float = 0.0
var _nage: float = 0.0
var _effort: float = 0.0
var _repli: float = 0.4
var _frein: float = 0.0
var _arc: float = 0.0
var _v_arc: float = 0.0
var _lacet_cou: float = 0.0
var _v_lacet: float = 0.0
var _lacet_lisse: float = 0.0
var _tangage_cou: float = 0.0
var _regard_lacet: float = 0.0
var _regard_tangage: float = 0.0
var _vitesse_prec: float = 0.0
var _clin: float = 3.0
var _hasard := RandomNumberGenerator.new()
var _table: PackedFloat32Array = []


func preparer(n: Nessie) -> void:
	_n = n
	_sq = find_children("*", "Skeleton3D", true, false)[0]
	for i in _sq.get_bone_count():
		var nom := StringName(_sq.get_bone_name(i))
		_os[nom] = i
		_repos[nom] = _sq.get_bone_rest(i).basis.get_rotation_quaternion()
	# Tous les os partagent la même orientation au repos (voir nessie_rig.py).
	_base = _sq.get_bone_global_rest(_os[&"racine"]).basis.get_rotation_quaternion()
	_hasard.seed = 7
	_cap_passe.resize(MEMOIRE)
	_assiette_passee.resize(MEMOIRE)
	_habiller()
	for i in 81:
		_table.append(_silhouette(1.6 * i / 80.0).y)
	reposer()


func _habiller() -> void:
	for mi: MeshInstance3D in _sq.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 4.0
		for i in mi.mesh.get_surface_count():
			var d := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if d and d.resource_name == "Peau":
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/peau.gdshader")
				m.set_shader_parameter("couleur", d.albedo_texture)
				m.set_shader_parameter("relief", d.normal_texture)
				m.set_shader_parameter("motifs", load("res://assets/textures/motifs.png"))
				mi.set_surface_override_material(i, m)
			elif d and d.resource_name == "Iris":
				# Lueur discrète : l'œil accroche la lumière dans le noir.
				var o := d.duplicate() as BaseMaterial3D
				o.emission_enabled = true
				o.emission = Color(0.62, 0.36, 0.07)
				o.emission_energy_multiplier = 0.55
				mi.set_surface_override_material(i, o)


func reposer() -> void:
	_cap_passe.fill(_n.cap)
	_assiette_passee.fill(_n.assiette)
	_arc = 0.0
	_v_arc = 0.0
	_lacet_cou = 0.0
	_v_lacet = 0.0
	_lacet_lisse = 0.0
	_tangage_cou = 0.0
	_regard_lacet = 0.0
	_regard_tangage = 0.0
	_phase = 0.0
	_nage = 0.0
	_effort = 0.0
	_repli = 0.4
	_frein = 0.0
	_vitesse_prec = 0.0
	_clin = 3.0
	_hasard.seed = 7
	animer(1.0 / 60.0)


## Répartition de la courbure verticale : la base monte, le haut se redresse.
func _part_arc(i: int) -> float:
	return [0.26, 0.28, 0.24, 0.14, 0.0, -0.16, -0.24, -0.27, -0.25][i]


## Position de la tête dans le plan du cou pour un arc donné.
func _silhouette(arc: float) -> Vector2:
	var p := Vector2(COU_Z[0], COU_Y[0])
	var a := 0.0
	for i in COU:
		a += _part_arc(i) * arc
		var l := Vector2(COU_Z[i + 1] - COU_Z[i], COU_Y[i + 1] - COU_Y[i])
		p += l.rotated(a)
	return p


func _arc_pour_hauteur(h: float) -> float:
	if h <= _table[0]:
		return 0.0
	for i in 80:
		if _table[i + 1] >= h:
			return 1.6 * (i + (h - _table[i]) / maxf(_table[i + 1] - _table[i], 1e-4)) / 80.0
	return 1.6


## Tourne un os selon les axes du corps : x tangage (+ = lever), y lacet
## (+ = droite), z roulis (+ = côté droit vers le bas).
func _tourner(nom: StringName, tangage: float, lacet: float = 0.0, roulis: float = 0.0) -> void:
	var q := Quaternion(Vector3.UP, -lacet) * Quaternion(Vector3.RIGHT, tangage) * Quaternion(Vector3.BACK, -roulis)
	_sq.set_bone_pose_rotation(_os[nom], _repos[nom] * (_base.inverse() * q * _base))


func animer(delta: float) -> void:
	var v := _n.vitesse_avant
	_curseur = (_curseur + 1) % MEMOIRE
	_cap_passe[_curseur] = _n.cap
	_assiette_passee[_curseur] = _n.assiette
	var acc := (v - _vitesse_prec) / maxf(delta, 1e-4)
	_vitesse_prec = v
	_cou(delta)
	_tronc_et_queue(delta, v)
	_nageoires(delta, v, acc)
	_visage(delta)


func _cou(delta: float) -> void:
	# Hauteur de tête voulue au-dessus du centre du corps.
	var sous := _n.hauteur_eau - global_position.y
	var arc_vise := 0.0
	match _n.emergence:
		EtatCorps.Emergence.IMMERGE:
			# Port de tête naturel, allongé avec la vitesse, sans jamais percer.
			arc_vise = minf(lerpf(0.42, 0.12, clampf((_n.vitesse_avant - 2.0) / 8.0, 0.0, 1.0)), _arc_pour_hauteur(sous - 0.85))
		EtatCorps.Emergence.NARINES:
			var t := position_tete()
			arc_vise = _arc_pour_hauteur(sous + Vagues.hauteur(t.x, t.z) - _n.hauteur_eau + 0.02)
		EtatCorps.Emergence.COU:
			arc_vise = 1.36
		EtatCorps.Emergence.DOS:
			arc_vise = _arc_pour_hauteur(sous + 0.05)
	# Ressort amorti : le cou a une masse, il dépasse à peine.
	var raideur := 26.0 if _n.emergence == EtatCorps.Emergence.COU else 44.0
	_v_arc += ((arc_vise - _arc) * raideur - _v_arc * 9.5) * delta
	_arc = clampf(_arc + _v_arc * delta, -0.1, 1.55)

	var vise := clampf(_n.ecart_cap * 0.85, -1.25, 1.25) + _n.vitesse_lacet * 0.18
	_v_lacet += ((vise - _lacet_cou) * 26.0 - _v_lacet * 9.0) * delta
	_lacet_cou += _v_lacet * delta
	var tang := 0.0
	if _n.emergence == EtatCorps.Emergence.IMMERGE:
		tang = clampf(_n.entrees.vertical * 0.42 - _n.assiette * 0.35, -0.6, 0.6)
	_tangage_cou = lerpf(_tangage_cou, tang, 1.0 - exp(-9.0 * delta))

	# Le regard : une cible proche, sinon une curiosité tranquille.
	var rl := sin(Horloge.temps * 0.37) * 0.16 + sin(Horloge.temps * 0.83 + 1.0) * 0.07
	var rt := sin(Horloge.temps * 0.51) * 0.04
	if regard != Vector3.INF:
		var d := (regard - position_tete())
		var l := d.rotated(Vector3.UP, _n.cap)
		rl = clampf(atan2(l.x, -l.z), -1.1, 1.1)
		rt = clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.6, 0.6)
	var immobile := 1.0 - clampf(absf(_n.ecart_cap) + absf(_n.vitesse_avant) * 0.06, 0.0, 0.85)
	_regard_lacet = lerpf(_regard_lacet, rl * immobile, 1.0 - exp(-3.0 * delta))
	_regard_tangage = lerpf(_regard_tangage, rt * immobile, 1.0 - exp(-3.0 * delta))

	var compense := -_n.assiette * clampf(_arc, 0.0, 1.0)
	for i in COU:
		var u := float(i) / (COU - 1)
		var houle := sin(Horloge.temps * 1.1 - i * 0.55) * 0.012 * (1.0 + _nage)
		_tourner(StringName("cou%d" % (i + 1)), _part_arc(i) * _arc + _tangage_cou * 0.125 + compense * 0.125 + houle,
				_lacet_cou * lerpf(0.07, 0.15, u) + _regard_lacet * 0.055 * u)
	_tourner(&"tete", _part_arc(COU) * _arc + _regard_tangage * 0.8 - _tangage_cou * 0.15 - maxf(_n.gronde - 0.4, 0.0) * 0.18,
			_lacet_cou * 0.16 + _regard_lacet * 0.70, _lacet_cou * 0.12)


func _passe(t: PackedFloat32Array, secondes: float) -> float:
	var f := clampf(secondes * 60.0, 0.0, MEMOIRE - 2.0)
	var i := int(f)
	var a := t[(_curseur - i + MEMOIRE) % MEMOIRE]
	var b := t[(_curseur - i - 1 + MEMOIRE) % MEMOIRE]
	return a + angle_difference(a, b) * (f - i)


func _tronc_et_queue(delta: float, v: float) -> void:
	var allure := maxf(absf(v), 2.4)
	_nage = lerpf(_nage, clampf(absf(v) / 7.0, 0.05, 1.5), 1.0 - exp(-2.0 * delta))
	_phase = fposmod(_phase + delta * TAU * (0.20 + 0.105 * absf(v)), TAU * 64.0)
	var ondule := sin(_phase * 0.5) * 0.035 * _nage
	_tourner(&"racine", 0.0)
	var souffle := sin(Horloge.temps * 1.25) * 0.008 + _n.inspire * 0.03
	# Le tronc a une inertie : cinq metres de cou amplifient le moindre a-coup.
	_lacet_lisse = lerpf(_lacet_lisse, _n.vitesse_lacet, 1.0 - exp(-5.0 * delta))
	_tourner(&"poitrine", souffle, _lacet_lisse * 0.08 + ondule)
	var prec_c := _n.cap
	var prec_a := _n.assiette
	var debut := _passe(_cap_passe, 1.0 / allure)
	_tourner(&"bassin", clampf(angle_difference(prec_a, _passe(_assiette_passee, 1.0 / allure)) * 0.5, -0.3, 0.3),
			clampf(angle_difference(prec_c, debut) * 0.55, -0.35, 0.35) - ondule)
	prec_c = debut
	prec_a = _passe(_assiette_passee, 1.0 / allure)
	# Frappe : la queue s'arme vers le haut puis claque.
	var coup := 0.0
	if _n.frappe > 0.0:
		var t := 1.0 - _n.frappe / 0.75
		coup = sin(clampf(t / 0.30, 0.0, 1.0) * PI * 0.5) if t < 0.30 else lerpf(1.0, -0.75, smoothstep(0.30, 0.44, t)) if t < 0.44 else lerpf(-0.75, 0.0, smoothstep(0.44, 1.0, t))
	for i in QUEUE:
		var retard := QUEUE_Z[i] / allure
		var c := _passe(_cap_passe, retard)
		var a := _passe(_assiette_passee, retard)
		var onde := sin(_phase * 0.5 - (i + 1) * 0.62) * (0.030 + 0.012 * i) * _nage
		var mou := sin(Horloge.temps * 0.9 - i * 0.5) * 0.012
		_tourner(StringName("queue%d" % (i + 1)),
				clampf(angle_difference(prec_a, a) * 0.9, -0.30, 0.30) - coup * 0.30 + mou,
				clampf(angle_difference(prec_c, c), -0.40, 0.40) + onde)
		prec_c = c
		prec_a = a


func _nageoires(delta: float, v: float, acc: float) -> void:
	var pousse := clampf(maxf(acc, 0.0) / 5.0 + maxf(v - 2.4, 0.0) / 9.0 + (0.5 if _n.en_pointe else 0.0)
			+ absf(_n.entrees.vertical) * 0.35, 0.0, 1.3)
	_effort = lerpf(_effort, pousse, 1.0 - exp(-(7.0 if pousse > _effort else 2.0) * delta))
	var freine := clampf(-acc / 5.0, 0.0, 1.0) * clampf(v / 3.0, 0.0, 1.0)
	if _n.recule:
		freine = 0.7
	_frein = lerpf(_frein, freine, 1.0 - exp(-5.0 * delta))
	var replie := clampf(1.0 - _effort * 1.4, 0.0, 1.0) * clampf(v / 2.5, 0.0, 1.0) * (1.0 - _frein)
	_repli = lerpf(_repli, replie, 1.0 - exp(-2.4 * delta))
	for c in 2:
		var s := -1.0 if c == 0 else 1.0
		var lettre := "G" if c == 0 else "D"
		var virage := clampf(_n.vitesse_lacet * s, -1.0, 1.0)
		for paire in 2:
			var dephase := _phase + (0.0 if paire == 0 else 2.2)
			var amp := (0.07 + 0.52 * _effort) * (1.0 if paire == 0 else 0.72) * (1.0 - _frein) * (1.0 - 0.35 * virage)
			var bat := sin(dephase) * amp
			var plume := cos(dephase) * amp * 0.75
			# z : battement. y : repli vers l'arrière. x : incidence.
			var repli := _repli * 0.62 - _frein * 0.30 + maxf(virage, 0.0) * 0.12
			var incidence := -plume + _frein * 0.95 - _n.entrees.vertical * 0.20 * (1.0 - _frein)
			var pre := "nag_av" if paire == 0 else "nag_ar"
			_tourner(StringName(pre + "_" + lettre), incidence, s * repli, s * (0.10 + _repli * 0.12 - bat))
			_tourner(StringName(pre + "2_" + lettre), -plume * 0.5, s * repli * 0.35, s * (sin(dephase - 0.95) * -amp * 0.85))


func _visage(delta: float) -> void:
	_clin -= delta
	if _clin < -0.16:
		_clin = _hasard.randf_range(2.2, 6.5)
	var ferme := 1.0 if _clin < 0.0 else 0.0
	if _n.frappe > 0.35:
		ferme = 0.6
	var f := lerpf(-0.42, 1.35, ferme)
	if paupiere_forcee >= 0.0:
		f = lerpf(1.35, -0.42, paupiere_forcee)
	_tourner(&"paupiere_G", 0.0, 0.0, -f)
	_tourner(&"paupiere_D", 0.0, 0.0, f)
	_tourner(&"machoire", -clampf(_n.gronde * 0.14 + _n.inspire * 0.09, 0.0, 0.20))


# --- Points utiles, calculés sur le squelette réel --------------------------

func _point(os_: StringName, decalage: Vector3) -> Vector3:
	var g := _sq.get_bone_global_pose(_os[os_])
	var b := g.basis.orthonormalized() * Basis(_base).inverse()
	return _sq.global_transform * (g.origin + b * decalage)


func position_tete() -> Vector3:
	return _point(&"tete", Vector3(0, 0.05, -0.55))


func position_narines() -> Vector3:
	return _point(&"tete", Vector3(0, 0.15, -1.05))


func position_yeux() -> Vector3:
	return _point(&"tete", Vector3(0, 0.13, -0.50))


## Endroit où le cou traverse la surface.
func percee() -> Vector3:
	var prec := _point(&"poitrine", Vector3(0, 0.2, -1.0))
	for i in range(1, COU + 1):
		var p := _point(StringName("cou%d" % i), Vector3.ZERO)
		if p.y > _n.hauteur_eau:
			return prec.lerp(p, clampf((_n.hauteur_eau - prec.y) / maxf(p.y - prec.y, 0.01), 0.0, 1.0))
		prec = p
	return position_tete()


func position_queue() -> Vector3:
	return _point(&"queue6", Vector3(0, 0, 0.6))


func position_dos() -> Vector3:
	return _point(&"poitrine", Vector3(0, 1.0, 0.3))


func points_visibles() -> Array[EtatCorps.PointCorps]:
	var r: Array[EtatCorps.PointCorps] = []
	for d: Array in [
		[&"tete", &"tete", Vector3(0, 0.08, -0.45), 0.24, 0.22],
		[&"narines", &"tete", Vector3(0, 0.12, -1.02), 0.06, 0.03],
		[&"cou_haut", &"cou6", Vector3(0, 0, -0.2), 0.28, 0.11],
		[&"cou_milieu", &"cou4", Vector3(0, 0, -0.2), 0.36, 0.11],
		[&"cou_bas", &"cou2", Vector3(0, 0, -0.2), 0.52, 0.10],
		[&"dos_avant", &"poitrine", Vector3(0, 0.12, -0.1), 1.0, 0.16],
		[&"dos_arriere", &"bassin", Vector3(0, 0.05, 0.9), 0.95, 0.14],
		[&"queue_base", &"queue2", Vector3(0, 0, 0.3), 0.40, 0.05],
		[&"queue_bout", &"queue6", Vector3(0, 0, 0.4), 0.12, 0.02],
		[&"nageoire_G", &"nag_av2_G", Vector3(-0.5, 0, 0.4), 0.20, 0.03],
		[&"nageoire_D", &"nag_av2_D", Vector3(0.5, 0, 0.4), 0.20, 0.03]]:
		var p := EtatCorps.PointCorps.new()
		p.nom = d[0]
		p.position = _point(d[1], d[2])
		p.rayon = d[3]
		p.poids = d[4]
		p.hors_eau = p.position.y + p.rayon - Vagues.hauteur(p.position.x, p.position.z)
		r.append(p)
	return r
