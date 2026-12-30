class_name PlancheRoss
extends Control
## Visionneuse autonome pour le titre et la pause. Le menu hôte reste
## responsable de l'ouverture, du retour Android et du gel du monde.

signal fermeture_demandee

var _album: AlbumRoss
var _papier: PanelContainer
var _image: TextureRect
var _legende: Label
var _vide: Label
var _date: Label
var _vues: HBoxContainer
var _retour: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeJeu.creer()
	var fond := ColorRect.new()
	fond.color = Color("102223")
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var marge := MarginContainer.new()
	marge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right"]:
		marge.add_theme_constant_override("margin_" + cote, 70)
	for cote in ["top", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 24)
	add_child(marge)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	marge.add_child(page)
	var entete := HBoxContainer.new()
	page.add_child(entete)
	var titre := _texte("Les photographies d’Isla", 32, ThemeJeu.PAPIER)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(titre)
	_retour = Button.new()
	_retour.text = "Retour"
	_retour.custom_minimum_size = Vector2(188, 78)
	_retour.pressed.connect(func() -> void: fermeture_demandee.emit())
	entete.add_child(_retour)

	_date = _texte("", 20, ThemeJeu.LAMPE)
	page.add_child(_date)
	var espace := AspectRatioContainer.new()
	espace.ratio = 1.36
	espace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(espace)
	_papier = PanelContainer.new()
	_papier.add_theme_stylebox_override("panel", ThemeJeu.boite(ThemeJeu.PAPIER, 2, Color.TRANSPARENT, 15))
	espace.add_child(_papier)
	var tirage := VBoxContainer.new()
	_papier.add_child(tirage)
	_image = TextureRect.new()
	var tirage_papier := ShaderMaterial.new()
	tirage_papier.shader = preload("res://scripts/souvenirs/tirage.gdshader")
	_image.material = tirage_papier
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tirage.add_child(_image)
	_vide = _texte("", 22, ThemeJeu.ARDOISE)
	_vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tirage.add_child(_vide)
	_legende = _texte("", 20, ThemeJeu.TOURBE)
	tirage.add_child(_legende)
	_vues = HBoxContainer.new()
	_vues.alignment = BoxContainer.ALIGNMENT_CENTER
	_vues.add_theme_constant_override("separation", 18)
	page.add_child(_vues)
	_retour.grab_focus()
	if _album != null:
		_afficher()


func _texte(texte: String, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ThemeJeu.police_machine() if taille == 20 else ThemeJeu.police_texte())
	l.add_theme_font_size_override("font_size", ThemeJeu.taille(taille))
	l.add_theme_color_override("font_color", couleur)
	return l


func ouvrir(pellicule: AlbumRoss) -> void:
	_album = pellicule
	if is_node_ready():
		_afficher()


func _afficher() -> void:
	for ancien in _vues.get_children():
		_vues.remove_child(ancien)
		ancien.queue_free()
	if _album.photos.is_empty():
		_date.text = "Baie de Dores · 9 octobre 1987"
		_image.hide()
		_vide.show()
		_vide.text = _album.message if _album.message else "Pellicule vierge.\nIsla attend un signe à la surface."
		_legende.text = "3 vues restantes"
		return
	var meilleure := 0
	for i in _album.photos.size():
		if _album.photos[i].qualite > _album.photos[meilleure].qualite:
			meilleure = i
		var b := Button.new()
		b.text = "Vue %02d" % (i + 1)
		b.custom_minimum_size = Vector2(172, 78)
		b.add_theme_stylebox_override("disabled", ThemeJeu.boite(ThemeJeu.LAMPE, 26))
		b.add_theme_color_override("font_disabled_color", ThemeJeu.TOURBE)
		b.pressed.connect(_choisir.bind(i))
		_vues.add_child(b)
	_choisir(meilleure)


func _choisir(index: int) -> void:
	var p := _album.photos[index]
	_date.text = "%s · %s" % [p.lieu, p.date]
	_legende.text = "%02d / 03   %s" % [index + 1, AlbumRoss.QUALITES[p.qualite]]
	var im := Image.new()
	_image.visible = not p.jpeg.is_empty() and im.load_jpg_from_buffer(p.jpeg) == OK
	_vide.visible = not _image.visible
	if _image.visible:
		_image.texture = ImageTexture.create_from_image(im)
	else:
		_vide.text = "Le relevé d’Isla est conservé.\nTirage indisponible."
	for i in _vues.get_child_count():
		_vues.get_child(i).disabled = (i == index)
