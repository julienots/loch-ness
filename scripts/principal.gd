extends Node
## Enchaîne titre, ouverture, nage et pause. Suspend tout quand Android
## reprend la main.

enum Etat { TITRE, OUVERTURE, NAGE, PAUSE }

var etat: Etat = Etat.TITRE
var dores: Dores
var commandes: CommandesTactiles
var hud: Hud
var menus: Menus

var _cam: Camera3D
var _t: float = 0.0
var _fondu: ColorRect
var _voile: float = 1.0
var _voile_vise: float = 0.0
var _apres_voile: Callable
var _date: Label
var _transition: float = 1.0
var _depart_cam: Transform3D
var _bosse: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	dores = (load("res://scenes/dores.tscn") as PackedScene).instantiate()
	dores.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(dores)
	_cam = Camera3D.new()
	_cam.near = 0.04
	_cam.far = 2200.0
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	commandes = CommandesTactiles.new()
	ui.add_child(commandes)
	commandes.nessie = dores.nessie
	commandes.camera = dores.camera
	commandes.actives = false
	hud.brancher(dores.nessie, dores.camera, commandes)
	dores.nessie.source = commandes.lire
	_date = Label.new()
	_date.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_date.offset_left = 74
	_date.offset_top = -96
	_date.add_theme_font_override("font", ThemeJeu.police_machine())
	_date.add_theme_font_size_override("font_size", 27)
	_date.add_theme_color_override("font_color", ThemeJeu.PAPIER)
	_date.text = "%s\n%s" % [dores.conditions.lieu, dores.conditions.date_affichee]
	_date.modulate.a = 0.0
	ui.add_child(_date)
	ui.add_child(Mesures.new())
	menus = Menus.new()
	ui.add_child(menus)
	_fondu = ColorRect.new()
	_fondu.color = Color("0a1414")
	_fondu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_fondu)
	menus.nouvelle_partie.connect(func() -> void: _au_noir(_lancer_ouverture))
	menus.reprendre.connect(_reprendre)
	menus.retour_titre.connect(func() -> void: _au_noir(_aller_titre))
	menus.retour_lieu_sur.connect(func() -> void:
		_reprendre()
		dores.nessie.revenir_au_dernier_sur()
		dores.camera.recaler())
	menus.edition_commandes.connect(func(v: bool) -> void: commandes.edition = v)
	commandes.pause_demandee.connect(suspendre)
	commandes.premier_mouvement.connect(_premier_mouvement)
	_aller_titre()
	await RenderingServer.frame_post_draw
	Mesures.demarrage_ms = Time.get_ticks_msec()


func _au_noir(suite: Callable) -> void:
	if _apres_voile.is_valid():
		return
	_voile_vise = 1.0
	_apres_voile = suite


func _aller_titre() -> void:
	get_tree().paused = false
	etat = Etat.TITRE
	_t = 0.0
	commandes.actives = false
	hud.visible = false
	_date.modulate.a = 0.0
	_cam.current = true
	dores.camera.active = false
	# La première image : Nessie au tiers gauche, les feux à droite.
	dores.recommencer()
	dores.nessie.placer(Vector3(-14.6, -1.4, 3.0), deg_to_rad(70.0))
	dores.nessie.corps.paupiere_forcee = -1.0
	dores.nessie.source = func(e: EntreesNage) -> void:
		e.vider()
		e.vertical = 0.0 if dores.nessie.emergence == EtatCorps.Emergence.COU else 1.0
	menus.ouvrir(Menus.Ecran.TITRE)


func _lancer_ouverture() -> void:
	menus.ouvrir(Menus.Ecran.AUCUN)
	etat = Etat.OUVERTURE
	_t = 0.0
	_bosse = false
	dores.recommencer()
	dores.nessie.source = commandes.lire
	dores.nessie.corps.paupiere_forcee = 0.0
	commandes.rearmer_premier_mouvement()
	commandes.actives = true
	hud.recommencer_conseils()


func _premier_mouvement() -> void:
	if etat != Etat.OUVERTURE:
		return
	etat = Etat.NAGE
	_transition = 0.0
	_depart_cam = _cam.global_transform
	dores.nessie.corps.paupiere_forcee = -1.0
	dores.camera.active = true
	dores.camera.recaler()
	hud.visible = true
	BusMonde.controle_rendu.emit()


func suspendre() -> void:
	if etat != Etat.NAGE and etat != Etat.OUVERTURE:
		return
	if etat == Etat.OUVERTURE:
		_premier_mouvement()
	etat = Etat.PAUSE
	commandes.liberer()
	commandes.visible = false
	hud.visible = false
	get_tree().paused = true
	menus.ouvrir(Menus.Ecran.PAUSE)


func _reprendre() -> void:
	if etat != Etat.PAUSE:
		return
	etat = Etat.NAGE
	menus.ouvrir(Menus.Ecran.AUCUN)
	commandes.liberer()
	commandes.visible = true
	hud.visible = true
	get_tree().paused = false


func _notification(q: int) -> void:
	match q:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			AudioServer.set_bus_mute(0, true)
			if commandes:
				commandes.liberer()
				if OS.has_feature("mobile"):
					suspendre()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			AudioServer.set_bus_mute(0, false)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_retour()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_retour()


func _retour() -> void:
	if etat == Etat.TITRE:
		if not menus.retour():
			get_tree().quit()
	elif etat == Etat.PAUSE:
		menus.retour()
	else:
		suspendre()


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_voile = move_toward(_voile, _voile_vise, delta * (2.6 if _voile_vise > 0.5 else 1.1))
	_fondu.color.a = _voile
	if _voile >= 1.0 and _apres_voile.is_valid():
		var s := _apres_voile
		_apres_voile = Callable()
		s.call()
		_voile_vise = 0.0
	if get_tree().paused:
		return
	_t += delta
	if etat == Etat.NAGE:
		_date.modulate.a = move_toward(_date.modulate.a, 0.0, delta * 1.5)
	match etat:
		Etat.TITRE: _plan_titre()
		Etat.OUVERTURE: _plan_ouverture()
		Etat.NAGE: _rejoindre(delta)


func _plan_titre() -> void:
	var o := Vector3(-13.4, 0, 8.6)
	var h := Vagues.hauteur(o.x, o.z, Horloge.temps_rendu())
	_cam.fov = 50.0
	o.y = h * 0.6 + 0.62 + sin(_t * 0.23) * 0.06
	o.x += sin(_t * 0.11) * 0.35
	_cam.look_at_from_position(o, Vector3(-2.8, 1.75, -3.6))


func _plan_ouverture() -> void:
	var b := dores.barque.get_global_transform_interpolated()
	var n := dores.nessie
	if _t < 4.2:
		# Dans la barque : le thermos roule, la fille guette.
		_cam.fov = 46.0
		var o := b * Vector3(-1.75, 1.00 + _t * 0.02, 1.35 - _t * 0.10)
		_cam.look_at_from_position(o, b * Vector3(0.12, 0.52, -0.55), Vector3.UP)
		_date.modulate.a = clampf(minf(_t * 1.2, 4.2 - _t), 0.0, 1.0)
		n.corps.paupiere_forcee = 0.0
		if _t > 2.4 and not _bosse:
			_bosse = true
			dores.barque.pousser(Vector3.UP * 1.5, b * Vector3(0.7, 0, 0.4))
			dores.son.jouer("coque_frotte", b.origin, &"Air", -4.0)
	else:
		# Sous la coque : l'immense paupière s'ouvre.
		_date.modulate.a = 0.0
		_cam.fov = 40.0
		var oeil := n.corps.position_yeux()
		var a := n.avant()
		var d := Vector3(-a.z, 0, a.x)
		var u := smoothstep(0.0, 6.0, _t - 4.2)
		var o := oeil + d * lerpf(1.35, 1.75, u) + a * lerpf(0.75, 0.95, u) + Vector3.UP * 0.10
		_cam.look_at_from_position(o, oeil + Vector3.UP * 0.05 - a * 0.10, Vector3.UP)
		n.corps.paupiere_forcee = smoothstep(4.9, 6.1, _t)
		hud.visible = _t > 6.0


func _rejoindre(delta: float) -> void:
	if _transition >= 1.0:
		if not dores.camera.current:
			dores.camera.current = true
		return
	# La caméra glisse derrière la nuque ; le pouce commande déjà.
	_transition = minf(1.0, _transition + delta / 1.3)
	var cible := dores.camera.get_global_transform_interpolated()
	var u := smoothstep(0.0, 1.0, _transition)
	_cam.global_transform = _depart_cam.interpolate_with(cible, u)
	_cam.fov = lerpf(_cam.fov, dores.camera.fov, u)
	var h := Vagues.hauteur(_cam.global_position.x, _cam.global_position.z)
	if absf(_cam.global_position.y - h) < 0.3:
		_cam.global_position.y = h + (-0.3 if dores.camera.sous_eau else 0.3)
