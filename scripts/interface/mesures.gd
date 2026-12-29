class_name Mesures
extends Label
## Relevé affiché à la demande (Options, « Afficher les mesures »), pour les
## essais sur téléphone sans câble. Les chiffres sont ceux de la machine, pas
## des estimations. Fenêtre glissante de dix secondes.

const FENETRE := 10.0

var _images: PackedFloat32Array = []
var _somme: float = 0.0
var _avant: int = 0
var _prochain: float = 0.0
var _pire_session: float = 0.0
var _longues: int = 0
## Millisecondes entre le lancement du moteur et la première image du titre.
static var demarrage_ms: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 40
	offset_top = -110
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_font_override("font", ThemeJeu.police_texte())
	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_color", ThemeJeu.LAMPE)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override("outline_size", 6)


func _process(_delta: float) -> void:
	# Temps réel : le delta du moteur est plafonné et cacherait les à-coups.
	var t := Time.get_ticks_usec()
	var d := (t - _avant) / 1e6
	var premiere := _avant == 0
	_avant = t
	visible = Reglages.lire("mesures")
	if not visible or premiere:
		_images.clear()
		_somme = 0.0
		_pire_session = 0.0
		_longues = 0
		return
	_images.append(d)
	_somme += d
	while _somme > FENETRE and _images.size() > 1:
		_somme -= _images[0]
		_images.remove_at(0)
	_pire_session = maxf(_pire_session, d)
	if d > 0.05:
		_longues += 1
	_prochain -= d
	if _prochain > 0.0:
		return
	_prochain = 0.5
	var tri := _images.duplicate()
	tri.sort()
	var p99 := tri[mini(int(tri.size() * 0.99), tri.size() - 1)]
	var vp := get_viewport()
	text = "%.1f images/s   99 %% sous %.0f ms\npire %.0f ms   au-delà de 50 ms : %d\nmémoire %d Mio   vidéo %d Mio\nappels %d   triangles %d k\nniveau %s   échelle %.2f\ndémarrage %.1f s" % [
		_images.size() / maxf(_somme, 0.001), p99 * 1000.0, _pire_session * 1000.0, _longues,
		memoire_mio(), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
		["économie", "équilibre", "qualité"][Reglages.niveau], vp.scaling_3d_scale, demarrage_ms / 1000.0]


## Mémoire résidente du processus, lue dans le noyau (Linux et Android).
static func memoire_mio() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return 0
	for i in 60:
		var l := f.get_line()
		if l.begins_with("VmRSS:"):
			return int(l.trim_prefix("VmRSS:").strip_edges().get_slice(" ", 0)) / 1024
	return 0
