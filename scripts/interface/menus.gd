class_name Menus
extends Control
## Titre, pause, options, commandes et crédits. Chaque bouton fait quelque
## chose ; ce qui n'existe pas encore n'apparaît pas.

signal nouvelle_partie
signal reprendre
signal retour_lieu_sur
signal retour_titre
signal edition_commandes(active: bool)

enum Ecran { AUCUN, TITRE, PAUSE, OPTIONS, COMMANDES, CREDITS, EDITION }

var ecran: Ecran = Ecran.AUCUN
var _pile: Array[Ecran] = []
var _corps: Control
var _verrou: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = ThemeJeu.creer()


func _process(delta: float) -> void:
	_verrou = maxf(0.0, _verrou - delta)


func ouvrir(e: Ecran, empiler: bool = false) -> void:
	if empiler:
		_pile.append(ecran)
	else:
		_pile.clear()
	_afficher(e)


## Retour Android : ferme le sous-menu courant. Faux s'il n'y a rien à fermer.
func retour() -> bool:
	if ecran == Ecran.AUCUN or ecran == Ecran.TITRE:
		return false
	if _pile.is_empty():
		reprendre.emit()
	else:
		if ecran == Ecran.EDITION:
			edition_commandes.emit(false)
		_afficher(_pile.pop_back())
	return true


func _afficher(e: Ecran) -> void:
	ecran = e
	_verrou = 0.22
	if _corps:
		_corps.queue_free()
	_corps = Control.new()
	_corps.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corps)
	match e:
		Ecran.TITRE: _titre()
		Ecran.PAUSE: _pause()
		Ecran.OPTIONS: _options()
		Ecran.COMMANDES: _commandes()
		Ecran.CREDITS: _credits()
		Ecran.EDITION: _edition()


func _bouton(texte: String, action: Callable, l: float = 330.0) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(l, 78)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void:
		# Un double appui ne déclenche jamais deux fois.
		if _verrou > 0.0:
			return
		_verrou = 0.35
		action.call())
	return b


func _label(texte: String, t: float, f: Font, c: Color, gauche: bool = false) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", ThemeJeu.taille(t))
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if gauche else HORIZONTAL_ALIGNMENT_CENTER
	return l


func _titre() -> void:
	var cadre := CadreAffiche.new()
	cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_corps.add_child(cadre)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	v.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_right = -92
	v.offset_left = -92
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_corps.add_child(v)
	v.add_child(_label("NESSIE", 104, ThemeJeu.police_titre(), ThemeJeu.PAPIER))
	v.add_child(_label("HORS CHAMP", 33, ThemeJeu.police_titre(), ThemeJeu.LAMPE))
	v.add_child(_label("Loch Ness, octobre 1987", 21, ThemeJeu.police_machine(), ThemeJeu.BRUME))
	var e := Control.new()
	e.custom_minimum_size.y = 18
	v.add_child(e)
	var bs := VBoxContainer.new()
	bs.add_theme_constant_override("separation", 12)
	bs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bs)
	bs.add_child(_bouton("Nouvelle partie", func() -> void: nouvelle_partie.emit(), 400))
	bs.add_child(_bouton("Options", func() -> void: ouvrir(Ecran.OPTIONS, true), 400))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(_bouton("Commandes", func() -> void: ouvrir(Ecran.COMMANDES, true), 194))
	h.add_child(_bouton("Crédits", func() -> void: ouvrir(Ecran.CREDITS, true), 194))
	bs.add_child(h)


func _voile(a: float = 0.55) -> void:
	var f := ColorRect.new()
	f.color = Color(ThemeJeu.TOURBE.darkened(0.45), a)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	_corps.add_child(f)


func _panneau(titre: String, larg: float) -> VBoxContainer:
	_voile()
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_corps.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(larg, 0)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := _label(titre, 36, ThemeJeu.police_titre(), ThemeJeu.PAPIER)
	v.add_child(t)
	return v


func _pause() -> void:
	var v := _panneau("PAUSE", 520)
	v.add_child(_label("9 octobre 1987 · Baie de Dores", 20, ThemeJeu.police_machine(), ThemeJeu.BRUME))
	v.add_child(_bouton("Reprendre", func() -> void: reprendre.emit()))
	v.add_child(_bouton("Options", func() -> void: ouvrir(Ecran.OPTIONS, true)))
	v.add_child(_bouton("Commandes", func() -> void: ouvrir(Ecran.COMMANDES, true)))
	v.add_child(_bouton("Dernier endroit sûr", func() -> void: retour_lieu_sur.emit()))
	v.add_child(_bouton("Revenir au titre", func() -> void: retour_titre.emit()))


func _interrupteur(grille: GridContainer, nom: String, cle: String) -> void:
	grille.add_child(_label(nom, 23, ThemeJeu.police_texte(), ThemeJeu.PAPIER, true))
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = Reglages.lire(cle)
	b.text = "Oui" if b.button_pressed else "Non"
	b.custom_minimum_size = Vector2(150, 64)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.toggled.connect(func(x: bool) -> void:
		Reglages.ecrire(cle, x)
		b.text = "Oui" if x else "Non")
	grille.add_child(b)


func _curseur(grille: GridContainer, nom: String, cle: String, a: float, b: float) -> void:
	grille.add_child(_label(nom, 23, ThemeJeu.police_texte(), ThemeJeu.PAPIER, true))
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = (b - a) / 20.0
	s.value = Reglages.lire(cle)
	s.custom_minimum_size = Vector2(300, 64)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(x: float) -> void: Reglages.ecrire(cle, x))
	grille.add_child(s)


func _options() -> void:
	var v := _panneau("OPTIONS", 860)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(800, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 8)
	sc.add_child(g)
	var ql := _label("Qualité d'image", 23, ThemeJeu.police_texte(), ThemeJeu.PAPIER, true)
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(ql)
	var noms := ["Auto", "Économie", "Équilibre", "Qualité"]
	var q := Button.new()
	q.custom_minimum_size = Vector2(300, 64)
	q.text = noms[int(Reglages.lire("qualite"))]
	q.pressed.connect(func() -> void:
		Reglages.ecrire("qualite", (int(Reglages.lire("qualite")) + 1) % 4)
		q.text = noms[int(Reglages.lire("qualite"))])
	g.add_child(q)
	_interrupteur(g, "Viser 60 images par seconde", "images_60")
	_curseur(g, "Musique", "volume_musique", 0, 1)
	_curseur(g, "Voix", "volume_voix", 0, 1)
	_curseur(g, "Effets et ambiance", "volume_effets", 0, 1)
	_curseur(g, "Sensibilité de la vue", "sensibilite_vue", 0.4, 2)
	_curseur(g, "Recentrage de la vue", "recentrage", 0, 1.5)
	_curseur(g, "Taille des boutons", "taille_boutons", 0.8, 1.4)
	_curseur(g, "Opacité des boutons", "opacite_boutons", 0.2, 1)
	_curseur(g, "Taille du texte", "taille_texte", 0.9, 1.35)
	_interrupteur(g, "Inverser les mains", "mains_inversees")
	_interrupteur(g, "Inverser monter et descendre", "vertical_inverse")
	_interrupteur(g, "Profondeur par appuis, sans maintien", "vertical_par_appuis")
	_interrupteur(g, "Bouton séparé pour la pointe", "bouton_pointe")
	_interrupteur(g, "Aide à la remontée", "assistance_souffle")
	_interrupteur(g, "Vibrations", "vibrations")
	_interrupteur(g, "Secousses de caméra", "secousses")
	_interrupteur(g, "Élargir la vue avec la vitesse", "balancement")
	_interrupteur(g, "Afficher les mesures", "mesures")
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.add_child(_bouton("Déplacer les boutons", func() -> void: ouvrir(Ecran.EDITION, true); edition_commandes.emit(true)))
	h.add_child(_bouton("Retour", func() -> void: retour()))
	v.add_child(h)


func _edition() -> void:
	var b := HBoxContainer.new()
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	b.grow_horizontal = Control.GROW_DIRECTION_BOTH
	b.offset_top = 34
	b.add_theme_constant_override("separation", 14)
	_corps.add_child(b)
	b.add_child(_bouton("Remettre en place", func() -> void: Reglages.ecrire("decalages", {}), 280))
	b.add_child(_bouton("Terminé", func() -> void: retour(), 200))
	var l := _label("Fais glisser un bouton pour le placer sous ton pouce.", 23, ThemeJeu.police_texte(), ThemeJeu.PAPIER)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = 122
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 7)
	_corps.add_child(l)


func _commandes() -> void:
	var v := _panneau("COMMANDES", 900)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	g.add_theme_constant_override("v_separation", 13)
	v.add_child(g)
	for l: Array in [
		["Pouce gauche", "Nager. Un peu penché, tu glisses sans remous. En butée tenue, tu pars en pointe."],
		["Glisser à droite", "Tourner la vue, même derrière toi."],
		["Bascule", "Haut pour monter, bas pour plonger. En surface, d'abord les narines, puis le cou si tu maintiens."],
		["Queue", "Frapper. Près de la surface, la vague secoue les coques."],
		["Souffle", "À l'air, inspirer à fond. Sous l'eau, gronder."]]:
		var a := _label(l[0], 24, ThemeJeu.police_texte(), ThemeJeu.LAMPE, true)
		a.custom_minimum_size.x = 190
		a.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		g.add_child(a)
		var b := _label(l[1], 22, ThemeJeu.police_texte(), ThemeJeu.PAPIER, true)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 610
		g.add_child(b)
	var r := _bouton("Retour", func() -> void: retour())
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(r)


func _credits() -> void:
	var v := _panneau("CRÉDITS", 900)
	for t: String in [
		"Une histoire de fiction. L'expédition Operation Deepscan a bien eu lieu en octobre 1987 ; les personnages, les dialogues et les événements du jeu sont inventés.",
		"Conception et propriété du projet : julienots. Nage, monde, image, son et intégration : Claude.",
		"Modèles, textures, sons et musique créés pour ce jeu. Polices Cabin (licence SIL OFL) et Special Elite (licence Apache 2.0). Moteur Godot (licence MIT)."]:
		var l := _label(t, 23, ThemeJeu.police_texte(), ThemeJeu.PAPIER, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 820
		v.add_child(l)
	var r := _bouton("Retour", func() -> void: retour())
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(r)
