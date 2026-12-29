class_name CommandesTactiles
extends Control
## Deux pouces : nage à gauche ; vue, profondeur et gestes à droite.
## Chaque doigt garde son geste jusqu'au relâchement ou à l'annulation.

enum Geste { NAGE, VUE, VERTICAL, QUEUE, SOUFFLE, POINTE, PAUSE }

signal pause_demandee
signal premier_mouvement

const ECHAPPEE := 0.10

class Doigt:
	var geste: Geste
	var origine: Vector2
	var position: Vector2
	## Sens du bouton de souffle figé à l'appui : vrai = inspirer.
	var a_l_air: bool

var nessie: Nessie
var camera: CameraPoursuite
var actives: bool = false: set = _activer
## Mode d'édition ouvert depuis les options : les boutons se déplacent.
var edition: bool = false: set = _editer

var _doigts: Dictionary[int, Doigt] = {}
var _direction: Vector2
var _vertical: float = 0.0
var _vertical_verrou: int = 0
var _queue: bool = false
var _inspirer: bool = false
var _gronder: bool = false
var _dernier_usage: float = 0.0
var _visible_lisse: float = 1.0
var _bouge: bool = false
var _glisse_edition: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _activer(v: bool) -> void:
	actives = v
	visible = v or edition
	liberer()


func _editer(v: bool) -> void:
	edition = v
	visible = v or actives
	liberer()
	queue_redraw()


## Relâche tout : pause, appel entrant, arrière-plan.
func liberer() -> void:
	_doigts.clear()
	_direction = Vector2.ZERO
	_vertical = 0.0
	_vertical_verrou = 0
	_queue = false
	_inspirer = false
	_gronder = false
	queue_redraw()


## Unités d'interface par dp Android.
func dp() -> float:
	var d := 160.0
	if OS.has_feature("mobile"):
		d = float(DisplayServer.screen_get_dpi())
	else:
		d = 384.0 * DisplayServer.window_get_size().y / 1080.0
	var ech := get_viewport().get_screen_transform().get_scale().x
	return maxf(d / 160.0 / maxf(ech, 0.01), 0.8)


## Marges : caméra frontale et gestes Android, dans les deux paysages.
func zone_sure() -> Rect2:
	var r := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var s := DisplayServer.get_display_safe_area()
		var inv := get_viewport().get_screen_transform().affine_inverse()
		r = r.intersection(Rect2(inv * Vector2(s.position), inv.basis_xform(Vector2(s.size))))
	return r.grow_individual(-20 * dp(), -10 * dp(), -20 * dp(), -16 * dp())


func _miroir(p: Vector2) -> Vector2:
	return Vector2(size.x - p.x, p.y) if Reglages.lire("mains_inversees") else p


func rayon(nom: String) -> float:
	var t: float = Reglages.lire("taille_boutons")
	return {"queue": 36.0, "souffle": 33.0, "pointe": 32.0, "pause": 24.0, "vertical": 33.0}[nom] * dp() * (t if nom != "pause" else maxf(t, 1.0))


func demi_vertical() -> float:
	return 74.0 * dp() * float(Reglages.lire("taille_boutons"))


func centre(nom: String) -> Vector2:
	var z := zone_sure()
	var d := dp()
	var p: Vector2
	match nom:
		"vertical": p = Vector2(z.end.x - rayon("vertical"), z.end.y - demi_vertical() - 14 * d)
		"queue": p = Vector2(z.end.x - rayon("vertical") * 2 - rayon("queue") - 20 * d, z.end.y - rayon("queue") - 8 * d)
		"souffle": p = Vector2(z.end.x - rayon("vertical") * 2 - rayon("souffle") - 40 * d, z.end.y - rayon("queue") * 2 - rayon("souffle") - 30 * d)
		"pointe": p = Vector2(z.end.x - rayon("vertical") * 2 - rayon("queue") * 2 - rayon("pointe") - 38 * d, z.end.y - rayon("pointe") - 6 * d)
		"pause": p = Vector2(z.end.x - rayon("pause"), z.position.y + rayon("pause"))
	p = _miroir(p)
	var dec: Dictionary = Reglages.lire("decalages")
	if dec.has(nom):
		p += Vector2(dec[nom][0], dec[nom][1]) * size
	var m := Vector2.ONE * rayon(nom)
	return p.clamp(m, size - m)


func _vise(p: Vector2) -> int:
	if p.distance_to(centre("pause")) < rayon("pause") * 1.25:
		return Geste.PAUSE
	var v := (p - centre("vertical")).abs()
	if v.x < rayon("vertical") * 1.15 and v.y < demi_vertical() * 1.08:
		return Geste.VERTICAL
	if p.distance_to(centre("queue")) < rayon("queue") * 1.12:
		return Geste.QUEUE
	if p.distance_to(centre("souffle")) < rayon("souffle") * 1.12:
		return Geste.SOUFFLE
	if Reglages.lire("bouton_pointe") and p.distance_to(centre("pointe")) < rayon("pointe") * 1.12:
		return Geste.POINTE
	return Geste.NAGE if _miroir(p).x < size.x * 0.44 else Geste.VUE


func _input(e: InputEvent) -> void:
	if edition:
		_editer_evenement(e)
	elif actives and not get_tree().paused:
		if e is InputEventScreenTouch or e is InputEventScreenDrag:
			gerer(make_input_local(e))


## Traite un événement tactile. Public pour les essais automatiques.
func gerer(e: InputEvent) -> void:
	_dernier_usage = 0.0
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and not t.canceled:
			_poser(t.index, t.position)
		else:
			_lever(t.index)
	elif e is InputEventScreenDrag:
		var g := e as InputEventScreenDrag
		if not _doigts.has(g.index):
			return
		var d := _doigts[g.index]
		if d.geste == Geste.VUE and camera:
			camera.tourner((g.position - d.position) / size.y)
		d.position = g.position
		_suivre(d)
	queue_redraw()


func _poser(i: int, p: Vector2) -> void:
	var g := _vise(p)
	# Un seul doigt par geste : le second ne vole pas la commande.
	for autre: Doigt in _doigts.values():
		if autre.geste == g and g != Geste.VUE:
			return
	var d := Doigt.new()
	d.geste = g as Geste
	d.origine = p
	d.position = p
	d.a_l_air = nessie != null and nessie.tete_a_l_air()
	_doigts[i] = d
	match g:
		Geste.PAUSE:
			_doigts.erase(i)
			pause_demandee.emit()
		Geste.QUEUE:
			_queue = true
		Geste.VERTICAL:
			if Reglages.lire("vertical_par_appuis"):
				var s := 1 if p.y < centre("vertical").y else -1
				if Reglages.lire("vertical_inverse"):
					s = -s
				_vertical_verrou = 0 if _vertical_verrou == s else s
				_vertical = _vertical_verrou
			else:
				_suivre(d)
	_noter_mouvement()


func _suivre(d: Doigt) -> void:
	match d.geste:
		Geste.NAGE:
			var r := 58.0 * dp()
			var v := d.position - d.origine
			if v.length() > r:
				# La base suit le pouce : jamais de retour à vide.
				d.origine = d.position - v.normalized() * r
				v = d.position - d.origine
			_direction = Vector2(v.x, -v.y) / r
			if _direction.length() < 0.10:
				_direction = Vector2.ZERO
			else:
				_noter_mouvement()
		Geste.VERTICAL:
			if not Reglages.lire("vertical_par_appuis"):
				var y := (centre("vertical").y - d.position.y) / (demi_vertical() * 0.62)
				_vertical = 0.0 if absf(y) < 0.16 else clampf(y, -1.0, 1.0)
				if Reglages.lire("vertical_inverse"):
					_vertical = -_vertical


func _lever(i: int) -> void:
	if not _doigts.has(i):
		return
	var d := _doigts[i]
	_doigts.erase(i)
	match d.geste:
		Geste.NAGE: _direction = Vector2.ZERO
		Geste.VERTICAL:
			if not Reglages.lire("vertical_par_appuis"):
				_vertical = 0.0
		Geste.SOUFFLE:
			if d.a_l_air:
				_inspirer = true
			else:
				_gronder = true


func _noter_mouvement() -> void:
	if not _bouge:
		_bouge = true
		premier_mouvement.emit()


func rearmer_premier_mouvement() -> void:
	_bouge = false


## Branché sur Nessie.source.
func lire(e: EntreesNage) -> void:
	e.vider()
	if not actives:
		return
	e.direction = _direction
	e.vertical = _vertical
	e.cap_camera = camera.cap
	for d: Doigt in _doigts.values():
		if d.geste == Geste.POINTE:
			e.pointe = true
	e.queue = _queue
	e.inspirer = _inspirer
	e.gronder = _gronder
	_queue = false
	_inspirer = false
	_gronder = false
	_clavier(e)


## Confort d'essai sur ordinateur : flèches ou ZQSD, Espace/C, Maj, E, R.
func _clavier(e: EntreesNage) -> void:
	var k := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)))
	if k != Vector2.ZERO:
		e.direction = k.normalized() * 0.93
		_noter_mouvement()
	if Input.is_physical_key_pressed(KEY_SPACE):
		e.vertical = 1.0
	elif Input.is_physical_key_pressed(KEY_C):
		e.vertical = -1.0
	e.pointe = e.pointe or Input.is_key_pressed(KEY_SHIFT)
	e.queue = e.queue or Input.is_physical_key_pressed(KEY_E)
	if Input.is_physical_key_pressed(KEY_R) and nessie:
		if nessie.tete_a_l_air():
			e.inspirer = true
		else:
			e.gronder = true


func _process(delta: float) -> void:
	_dernier_usage += delta
	# Au repos les commandes s'estompent, elles restent utilisables.
	_visible_lisse = lerpf(_visible_lisse, 1.0 if _dernier_usage < 2.5 or edition else 0.42, 1.0 - exp(-3.0 * delta))
	if visible:
		queue_redraw()


func _editer_evenement(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		return
	var l := make_input_local(e)
	if l is InputEventScreenTouch:
		var t := l as InputEventScreenTouch
		if t.pressed:
			_glisse_edition = ""
			for n: String in ["vertical", "queue", "souffle", "pointe"]:
				var r := demi_vertical() if n == "vertical" else rayon(n) * 1.2
				if t.position.distance_to(centre(n)) < r:
					_glisse_edition = n
		elif _glisse_edition != "":
			_glisse_edition = ""
			Reglages.enregistrer()
	elif _glisse_edition != "":
		var g := l as InputEventScreenDrag
		var dec: Dictionary = (Reglages.lire("decalages") as Dictionary).duplicate()
		var a: Array = dec.get(_glisse_edition, [0.0, 0.0])
		dec[_glisse_edition] = [a[0] + g.relative.x / size.x, a[1] + g.relative.y / size.y]
		Reglages.valeurs["decalages"] = dec
	queue_redraw()


# --- Dessin -----------------------------------------------------------------

func _tenu(g: Geste) -> bool:
	for d: Doigt in _doigts.values():
		if d.geste == g:
			return true
	return false


func _pastille(c: Vector2, r: float, tenu: bool, op: float) -> void:
	draw_circle(c, r, Color(ThemeJeu.TOURBE, 0.50 * op), true, -1, true)
	draw_circle(c, r, Color(ThemeJeu.LAMPE if tenu else ThemeJeu.PAPIER, (0.95 if tenu else 0.55) * op), false, 2.0 if not tenu else 3.5, true)


func _anneau(c: Vector2, r: float, part: float, col: Color, l: float) -> void:
	if part > 0.005:
		draw_arc(c, r, -PI / 2, -PI / 2 + TAU * clampf(part, 0.0, 1.0), 40, col, l, true)


func _trait(pts: Array, c: Vector2, r: float, col: Color, l: float) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in pts:
		p.append(c + q * r)
	draw_polyline(p, col, l, true)


func _draw() -> void:
	var op: float = clampf(float(Reglages.lire("opacite_boutons")) * 1.6, 0.15, 1.0) * _visible_lisse
	var d := dp()
	var encre := Color(ThemeJeu.PAPIER, 0.95 * op)
	# Nage : base flottante, visible seulement sous le pouce.
	for g: Doigt in _doigts.values():
		if g.geste == Geste.NAGE:
			var r := 58.0 * d
			draw_circle(g.origine, r, Color(ThemeJeu.TOURBE, 0.30 * op), true, -1, true)
			draw_circle(g.origine, r, Color(ThemeJeu.PAPIER, 0.40 * op), false, 2.0, true)
			draw_circle(g.origine, r * 0.55, Color(ThemeJeu.PAPIER, 0.18 * op), false, 1.5, true)
			if nessie:
				_anneau(g.origine, r + 5 * d, nessie.reserve_pointe, Color(ThemeJeu.LAMPE, (0.9 if nessie.en_pointe else 0.45) * op), 3.0 * d)
			draw_circle(g.origine + (g.position - g.origine).limit_length(r), 23 * d, Color(ThemeJeu.PAPIER, 0.62 * op), true, -1, true)
	if not _tenu(Geste.NAGE) and (not _bouge or edition):
		var c := _miroir(Vector2(zone_sure().position.x + 92 * d, size.y - 104 * d))
		draw_circle(c, 58 * d, Color(ThemeJeu.PAPIER, 0.28 * op), false, 2.0, true)
		draw_circle(c, 23 * d, Color(ThemeJeu.PAPIER, 0.22 * op), true, -1, true)

	# Bascule de profondeur.
	var cv := centre("vertical")
	var rv := rayon("vertical")
	var dv := demi_vertical()
	var tenu_v := _tenu(Geste.VERTICAL) or _vertical_verrou != 0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ThemeJeu.TOURBE, 0.50 * op)
	sb.border_color = Color(ThemeJeu.LAMPE if tenu_v else ThemeJeu.PAPIER, (0.95 if tenu_v else 0.55) * op)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(rv))
	sb.corner_detail = 14
	draw_style_box(sb, Rect2(cv - Vector2(rv, dv), Vector2(rv, dv) * 2.0))
	var sens := -1.0 if Reglages.lire("vertical_inverse") else 1.0
	for s: float in [-1.0, 1.0]:
		var actif := _vertical * -s * sens > 0.1
		var ce := cv + Vector2(0, s * dv * 0.60)
		var co := Color(ThemeJeu.LAMPE, op) if actif else encre
		_trait([Vector2(-0.42, -s * 0.22), Vector2(0, s * 0.22), Vector2(0.42, -s * 0.22)], ce, rv, co, 3.5 * d * 0.8)
	draw_line(cv - Vector2(rv * 0.35, 0), cv + Vector2(rv * 0.35, 0), Color(ThemeJeu.PAPIER, 0.35 * op), 2.0, true)

	# Queue : la nageoire se remplit quand le geste est de nouveau prêt.
	var cq := centre("queue")
	var rq := rayon("queue")
	var prete := nessie == null or nessie.queue_prete()
	_pastille(cq, rq, _tenu(Geste.QUEUE), op if prete else op * 0.55)
	_trait([Vector2(-0.52, 0.42), Vector2(-0.18, 0.22), Vector2(0.10, -0.10), Vector2(0.20, -0.52)], cq, rq, encre, 3.2 * d)
	_trait([Vector2(0.20, -0.52), Vector2(-0.10, -0.50), Vector2(-0.24, -0.36)], cq, rq, encre, 2.6 * d)
	_trait([Vector2(0.20, -0.52), Vector2(0.46, -0.38), Vector2(0.54, -0.14)], cq, rq, encre, 2.6 * d)
	_trait([Vector2(0.12, 0.44), Vector2(0.32, 0.36), Vector2(0.52, 0.44)], cq, rq, Color(encre, encre.a * 0.6), 2.0 * d)

	# Souffle : anneau d'air, et l'icône dit ce que fera l'appui.
	var cs := centre("souffle")
	var rs := rayon("souffle")
	var a_l_air := nessie != null and nessie.tete_a_l_air()
	for g: Doigt in _doigts.values():
		if g.geste == Geste.SOUFFLE:
			a_l_air = g.a_l_air
	_pastille(cs, rs, _tenu(Geste.SOUFFLE), op)
	if nessie:
		var bas := nessie.air < nessie.reglages.seuil_alerte
		var puls := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.009) if bas else 1.0
		_anneau(cs, rs + 5 * d, minf(nessie.air, 1.0), Color(ThemeJeu.ROUILLE if bas else ThemeJeu.BRUME, puls * maxf(op, 0.75 if bas else 0.0)), 4.5 * d)
		_anneau(cs, rs + 10 * d, (nessie.air - 1.0) / nessie.reglages.bonus_inspiration, Color(ThemeJeu.LAMPE, op), 2.5 * d)
	if a_l_air:
		for y: float in [-0.28, 0.02, 0.32]:
			_trait([Vector2(0.55, y), Vector2(0.10, y), Vector2(-0.12, y - 0.10), Vector2(-0.46, y - 0.02)], cs, rs, encre, 2.6 * d)
		_trait([Vector2(-0.22, -0.26), Vector2(-0.50, 0.0), Vector2(-0.22, 0.26)], cs, rs, encre, 2.6 * d)
	else:
		draw_circle(cs + Vector2(-0.42, 0) * rs, 3.6 * d, encre, true, -1, true)
		for q: float in [0.34, 0.62, 0.90]:
			draw_arc(cs + Vector2(-0.42, 0) * rs, q * rs, -0.75, 0.75, 14, encre, 2.6 * d, true)

	if Reglages.lire("bouton_pointe") or edition:
		var cp := centre("pointe")
		var rp := rayon("pointe")
		_pastille(cp, rp, _tenu(Geste.POINTE), op)
		if nessie:
			_anneau(cp, rp + 5 * d, nessie.reserve_pointe, Color(ThemeJeu.LAMPE, 0.8 * op), 3.0 * d)
		for x: float in [-0.32, 0.12]:
			_trait([Vector2(x, -0.36), Vector2(x + 0.30, 0), Vector2(x, 0.36)], cp, rp, encre, 3.2 * d)

	var cz := centre("pause")
	var rz := rayon("pause")
	_pastille(cz, rz, false, op)
	for x: float in [-0.22, 0.22]:
		draw_line(cz + Vector2(x, -0.36) * rz, cz + Vector2(x, 0.36) * rz, encre, 3.4 * d, true)
