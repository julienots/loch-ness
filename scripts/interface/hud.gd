class_name Hud
extends Control
## Le strict nécessaire pendant la nage : conseils de début, sous-titres
## directionnels, alerte de souffle avec sa voie de remontée.

var nessie: Nessie
var camera: CameraPoursuite
var commandes: CommandesTactiles

var _conseil: Label
var _sous_titre: Label
var _etape: int = 0
var _tenue: float = 0.0
var _reste: float = 0.0
var _origine: Vector3 = Vector3.INF
var _alpha: float = 0.0

const CONSEILS := [
	"Pose le pouce à gauche et penche-le. Un peu pour glisser, beaucoup pour filer.",
	"Monte avec la bascule de droite. Relâche dès que tes narines percent.",
	"Garde la bascule vers le haut pour déployer ton cou.",
	"Replonge, puis frappe de la queue près de la surface.",
	"Pousse le pouce en butée et tiens : tu pars en pointe.",
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conseil = _etiquette(23, ThemeJeu.police_texte())
	_sous_titre = _etiquette(24, ThemeJeu.police_texte())
	BusMonde.replique_dite.connect(_sur_replique)


func brancher(n: Nessie, c: CameraPoursuite, t: CommandesTactiles) -> void:
	nessie = n
	camera = c
	commandes = t
	n.queue_frappee.connect(func(_p: Vector3, _s: bool) -> void: _valider(3))
	n.pointe_lancee.connect(func() -> void: _valider(4))
	n.retour_sur.connect(func() -> void: annoncer("Tu te dégages et retrouves l'eau libre."))


func _etiquette(t: int, f: Font) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", t)
	l.add_theme_color_override("font_color", ThemeJeu.PAPIER)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.06, 0.85))
	l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func recommencer_conseils() -> void:
	_etape = 0
	_tenue = 0.0
	_alpha = 0.0


func _valider(i: int) -> void:
	if _etape == i:
		_etape += 1
		_tenue = 0.0
		_alpha = 0.0


func annoncer(texte: String, duree: float = 3.5) -> void:
	_sous_titre.text = texte
	_origine = Vector3.INF
	_reste = duree


func _sur_replique(qui: String, texte: String, origine: Vector3) -> void:
	_sous_titre.text = "%s : %s" % [qui, texte] if qui != "" else texte
	_origine = origine
	_reste = clampf(texte.length() * 0.075, 2.2, 6.0)


func _process(delta: float) -> void:
	if nessie == null or not visible:
		return
	_tenue += delta
	match _etape:
		0:
			if nessie.vitesse_avant > 2.5 and _tenue > 2.5: _valider(0)
		1:
			if nessie.emergence == EtatCorps.Emergence.NARINES or nessie.emergence == EtatCorps.Emergence.COU: _valider(1)
		2:
			if nessie.emergence == EtatCorps.Emergence.COU and _tenue > 1.0: _valider(2)
	var montre := _etape < CONSEILS.size() and _tenue > 1.2
	_alpha = move_toward(_alpha, 1.0 if montre else 0.0, delta * 2.5)
	if _etape < CONSEILS.size():
		_conseil.text = CONSEILS[_etape]
	_conseil.modulate.a = _alpha
	_reste = maxf(0.0, _reste - delta)
	_sous_titre.modulate.a = clampf(_reste * 2.0, 0.0, 1.0)
	var l := size.x * 0.48
	var z := commandes.zone_sure()
	for paire: Array in [[_conseil, z.position.y + 4.0], [_sous_titre, z.end.y - 74.0]]:
		var e: Label = paire[0]
		e.add_theme_font_size_override("font_size", ThemeJeu.taille(23))
		e.size = Vector2(l, 0)
		e.position = Vector2((size.x - l) * 0.5, paire[1])
	if nessie.au_large() and _reste <= 0.0:
		annoncer("Le courant du large te ramène vers Dores.", 3.0)
	queue_redraw()


func _draw() -> void:
	if nessie == null:
		return
	# Alerte de souffle : bords qui se resserrent et flèche vers l'air libre.
	var s := nessie.reglages.seuil_alerte
	if nessie.air < s and not nessie.tete_a_l_air():
		var f := 1.0 - nessie.air / s
		var puls := 0.6 + 0.4 * sin(Time.get_ticks_msec() * lerpf(0.004, 0.011, f))
		var c := Color(0.02, 0.03, 0.03, 0.62 * f * (0.8 + 0.2 * puls))
		var v := Color(c, 0.0)
		var e := size.y * (0.20 + 0.16 * f)
		var w := size.x
		var h := size.y
		for q: Array in [[Vector2(0, 0), Vector2(w, 0), Vector2(w, e), Vector2(0, e)], [Vector2(0, h), Vector2(w, h), Vector2(w, h - e), Vector2(0, h - e)],
				[Vector2(0, 0), Vector2(0, h), Vector2(e, h), Vector2(e, 0)], [Vector2(w, 0), Vector2(w, h), Vector2(w - e, h), Vector2(w - e, 0)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([c, c, v, v]))
		var o := Vector2(w * 0.5, h * 0.30 - 14.0 * puls)
		for k in 2:
			var y := k * 24.0
			draw_polyline(PackedVector2Array([o + Vector2(-26, 16 + y), o + Vector2(0, y - 6), o + Vector2(26, 16 + y)]), Color(ThemeJeu.PAPIER, (0.95 - 0.35 * k) * puls), 6.0, true)
	# Chevron latéral quand une réplique vient de hors champ.
	if _reste > 0.0 and _origine != Vector3.INF and camera:
		var a := angle_difference(camera.cap, atan2(_origine.x - camera.global_position.x, -(_origine.z - camera.global_position.z)))
		if absf(a) > 0.5:
			var g := signf(a)
			var p := Vector2(size.x * 0.5 + g * size.x * 0.27, _sous_titre.position.y + 18.0)
			draw_polyline(PackedVector2Array([p + Vector2(-g * 9, -13), p + Vector2(g * 5, 0), p + Vector2(-g * 9, 13)]), Color(ThemeJeu.LAMPE, _sous_titre.modulate.a), 5.0, true)
