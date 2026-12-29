class_name ThemeJeu
## Couleurs, polices et styles communs aux écrans.

const TOURBE := Color("172c2c")
const ARDOISE := Color("395666")
const BRUME := Color("a7b9b7")
const FOUGERE := Color("70764c")
const ROUILLE := Color("ba603f")
const LAMPE := Color("ffc574")
const PAPIER := Color("e9e2cc")

static var _titre: FontVariation
static var _texte: FontVariation
static var _machine: Font


static func police_titre() -> Font:
	if _titre == null:
		_titre = FontVariation.new()
		_titre.base_font = load("res://assets/polices/Cabin.ttf")
		_titre.variation_opentype = {"wght": 700, "wdth": 100}
		_titre.spacing_glyph = 10
	return _titre


static func police_texte() -> Font:
	if _texte == null:
		_texte = FontVariation.new()
		_texte.base_font = load("res://assets/polices/Cabin.ttf")
		_texte.variation_opentype = {"wght": 550, "wdth": 100}
	return _texte


static func police_machine() -> Font:
	if _machine == null:
		_machine = load("res://assets/polices/SpecialElite.ttf")
	return _machine


static func taille(t: float) -> int:
	return int(round(t * float(Reglages.lire("taille_texte"))))


static func boite(c: Color, rayon: float = 10.0, bord: Color = Color.TRANSPARENT, marge: float = 18.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(rayon))
	s.corner_detail = 10
	s.content_margin_left = marge
	s.content_margin_right = marge
	s.content_margin_top = marge * 0.45
	s.content_margin_bottom = marge * 0.45
	if bord.a > 0.0:
		s.border_color = bord
		s.set_border_width_all(2)
	return s


static func creer() -> Theme:
	var t := Theme.new()
	t.default_font = police_texte()
	t.default_font_size = taille(24)
	t.set_color("font_color", "Label", PAPIER)
	t.set_color("font_color", "Button", PAPIER)
	t.set_color("font_hover_color", "Button", LAMPE)
	t.set_color("font_focus_color", "Button", LAMPE)
	t.set_color("font_pressed_color", "Button", TOURBE)
	t.set_color("font_hover_pressed_color", "Button", TOURBE)
	t.set_stylebox("normal", "Button", boite(Color(TOURBE, 0.62), 26, Color(BRUME, 0.28)))
	t.set_stylebox("hover", "Button", boite(Color(ARDOISE, 0.75), 26, Color(LAMPE, 0.6)))
	t.set_stylebox("pressed", "Button", boite(LAMPE, 26))
	t.set_stylebox("hover_pressed", "Button", boite(LAMPE, 26))
	t.set_stylebox("focus", "Button", boite(Color.TRANSPARENT, 26, LAMPE))
	var rail := boite(Color(BRUME, 0.25), 5, Color.TRANSPARENT, 0)
	rail.content_margin_top = 5
	rail.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", rail)
	var plein := boite(ROUILLE, 5, Color.TRANSPARENT, 0)
	plein.content_margin_top = 5
	plein.content_margin_bottom = 5
	t.set_stylebox("grabber_area", "HSlider", plein)
	t.set_stylebox("grabber_area_highlight", "HSlider", plein)
	var g := _pastille(38, LAMPE)
	t.set_icon("grabber", "HSlider", g)
	t.set_icon("grabber_highlight", "HSlider", g)
	t.set_icon("grabber_disabled", "HSlider", g)
	t.set_stylebox("panel", "PanelContainer", boite(Color(TOURBE, 0.94), 22, Color(PAPIER, 0.22), 34))
	return t


static func _pastille(d: int, c: Color) -> Texture2D:
	var im := Image.create(d, d, false, Image.FORMAT_RGBA8)
	for y in d:
		for x in d:
			var r := Vector2(x + 0.5 - d * 0.5, y + 0.5 - d * 0.5).length()
			im.set_pixel(x, y, Color(c, clampf(d * 0.5 - r, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)
