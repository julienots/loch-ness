class_name CarteRemous
extends SubViewport
## Petite carte vue de dessus, autour de Nessie : hauteur et écume du
## sillage, des impacts et des ronds. Lue par le shader de l'eau.

const TAILLE_M := 96.0
const PIXELS := 512

class Trace:
	var p: Vector2
	var d: Vector2
	var naissance: float
	var force: float

class Rond:
	var p: Vector2
	var naissance: float
	var force: float
	var duree: float

var centre: Vector2
var nessie: Nessie

var _traces: Array[Trace] = []
var _ronds: Array[Rond] = []
var _dessin: Node2D
var _doux: GradientTexture2D
var _cercle: GradientTexture2D
var _depuis: float = 0.0


func _ready() -> void:
	size = Vector2i(PIXELS, PIXELS)
	transparent_bg = true
	use_hdr_2d = true
	disable_3d = true
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 1)
	fond.size = Vector2(PIXELS, PIXELS)
	add_child(fond)
	_dessin = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dessin.material = m
	_dessin.draw.connect(_dessiner)
	add_child(_dessin)
	_doux = _degrade([0.0, 0.35, 1.0], [1.0, 0.62, 0.0])
	_cercle = _degrade([0.0, 0.62, 0.80, 0.90, 1.0], [0.0, 0.03, 1.0, 0.25, 0.0])


func _degrade(pos: Array, val: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(pos)
	var c := PackedColorArray()
	for v: float in val:
		c.append(Color(1, 1, 1, v))
	g.colors = c
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func rond(p: Vector3, force: float, duree: float = 4.0) -> void:
	var r := Rond.new()
	r.p = Vector2(p.x, p.z)
	r.naissance = Horloge.temps
	r.force = force
	r.duree = duree
	_ronds.append(r)


func _physics_process(delta: float) -> void:
	if nessie == null:
		return
	_depuis += delta
	var sous := nessie.hauteur_eau - nessie.global_position.y
	var proche := clampf(1.0 - (sous - 0.4) / 2.4, 0.0, 1.0)
	if _depuis > 0.16 and nessie.vitesse_avant > 1.0 and proche > 0.02:
		_depuis = 0.0
		var t := Trace.new()
		var a := nessie.avant()
		var p := nessie.global_position + a * (1.0 if nessie.emergence != EtatCorps.Emergence.COU else 2.4)
		t.p = Vector2(p.x, p.z)
		t.d = Vector2(a.x, a.z)
		t.naissance = Horloge.temps
		t.force = proche * clampf(nessie.vitesse_avant / 9.0, 0.08, 1.2)
		_traces.append(t)


func _process(_delta: float) -> void:
	if nessie == null:
		return
	var duree := lerpf(8.0, 4.0, Vagues.clapot)
	while not _traces.is_empty() and Horloge.temps - _traces[0].naissance > duree:
		_traces.pop_front()
	_ronds = _ronds.filter(func(r: Rond) -> bool: return Horloge.temps - r.naissance < r.duree)
	# Recalé sur la grille des pixels : le sillage ne scintille pas.
	var pas := TAILLE_M / PIXELS * 4.0
	centre = Vector2(snappedf(nessie.global_position.x, pas), snappedf(nessie.global_position.z, pas))
	_dessin.queue_redraw()


func _px(p: Vector2) -> Vector2:
	return ((p - centre) / TAILLE_M + Vector2(0.5, 0.5)) * PIXELS


func _tache(p: Vector2, r_m: Vector2, angle: float, c: Color, tex: Texture2D) -> void:
	var k := PIXELS / TAILLE_M
	_dessin.draw_set_transform(_px(p), angle)
	_dessin.draw_texture_rect(tex, Rect2(-r_m * k, r_m * k * 2.0), false, c)


func _dessiner() -> void:
	var t := Horloge.temps_rendu()
	var duree := lerpf(8.0, 4.0, Vagues.clapot)
	for tr in _traces:
		var u := clampf((t - tr.naissance) / duree, 0.0, 1.0)
		var vie := (1.0 - u) * (1.0 - u)
		var lat := Vector2(-tr.d.y, tr.d.x)
		var ecart := 0.7 + (t - tr.naissance) * (0.7 + 0.5 * tr.force)
		var an := tr.d.angle()
		# Deux moustaches qui s'écartent, une traîne d'écume au centre.
		for s: float in [-1.0, 1.0]:
			_tache(tr.p + lat * s * ecart, Vector2(1.5, 0.55 + u * 0.5), an - s * 0.34, Color(0.20 * tr.force * vie, 0.10 * tr.force * vie, 0, 1), _doux)
		var bord := smoothstep(0.0, 0.05, u)
		_tache(tr.p, Vector2(1.25, 0.9 + u * 1.3), an, Color(0.03 * tr.force * vie, 0.42 * tr.force * vie * bord, 0, 1), _doux)
	# Collerette d'eau là où le cou perce la surface.
	if nessie.emergence == EtatCorps.Emergence.COU or nessie.emergence == EtatCorps.Emergence.NARINES:
		var c := nessie.corps.percee()
		var ray := 0.95 if nessie.emergence == EtatCorps.Emergence.COU else 0.55
		for k in 3:
			var u := fposmod(t * 0.45 + k / 3.0, 1.0)
			_tache(Vector2(c.x, c.z), Vector2.ONE * (ray + u * 2.4), 0.0, Color(0.07 * (1.0 - u), 0.13 * (1.0 - u) * (1.0 - u), 0, 1), _cercle)
		_tache(Vector2(c.x, c.z), Vector2.ONE * ray * 1.25, 0.0, Color(0.05, 0.42, 0, 1), _doux)
	for r in _ronds:
		var age := t - r.naissance
		var u := clampf(age / r.duree, 0.0, 1.0)
		var vie := (1.0 - u) * (1.0 - u)
		var ray := 0.5 + age * lerpf(1.3, 4.2, clampf(r.force, 0.0, 1.0))
		_tache(r.p, Vector2.ONE * ray * 1.25, 0.0, Color(0.34 * r.force * vie, 0.30 * r.force * vie, 0, 1), _cercle)
		if r.force > 0.3:
			_tache(r.p, Vector2.ONE * (1.6 + age * 0.8), 0.0, Color(0, 0.9 * r.force * vie * vie, 0, 1), _doux)
	_dessin.draw_set_transform(Vector2.ZERO)
