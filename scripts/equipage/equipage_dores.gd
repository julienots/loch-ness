class_name EquipageDores
extends Node
## Coordination des Ross. Le pilote et la mémoire ne reçoivent ni la baie
## ni le corps. La visée est échantillonnée après l'animation des deux têtes.

const Etat := ChangementEtat.Etat
const PAS_VUE := 0.1
const ATTENTE_CADRE := 1.55

var memoire := MemoireRoss.new()
var album := AlbumRoss.new("")
var _capteurs: CapteursRoss
var _pilote: PiloteRoss
var _barque: BarqueDores
var _camera: CameraPoursuite
var _son: SonDores
var _conditions: ConditionsScene
var _actif := false
var _dernier_pas := -1.0
var _prochain_regard := 0.0
var _pose := 0.0
var _declenche := false
var _radio := INF
var _texte := ""
var _alerte := ""
@onready var _reflet: MeshInstance3D = $Reflet


func installer(dores: Dores) -> void:
	if _barque != null:
		return
	_barque = dores.barque
	_camera = dores.camera
	_son = dores.son
	_conditions = dores.conditions
	_capteurs = CapteursRoss.new(dores)
	_pilote = PiloteRoss.new(_barque)
	process_physics_priority = 5
	_barque.heurtee.connect(_pilote.heurtee)
	BusMonde.indice_emis.connect(_percevoir)
	BusMonde.observation_creee.connect(_recevoir)
	BusMonde.controle_rendu.connect(_commencer)
	# Une baie montée dans un banc d'essai ne touche pas au profil joueur.
	# La scène principale active son profil dès qu'elle rend la main.
	if dores.get_parent() == get_tree().root:
		ouvrir_album()
	reinitialiser()


func ouvrir_album(chemin := AlbumRoss.CHEMIN) -> void:
	album = AlbumRoss.new(chemin)
	_alerte = album.message
	_declenche = not album.photos.is_empty()


func _commencer() -> void:
	reinitialiser()
	ouvrir_album()


func reinitialiser() -> void:
	memoire.reinitialiser()
	_pilote.repos()
	_actif = _camera.active
	_dernier_pas = Horloge.temps
	_prochain_regard = Horloge.temps
	_pose = 0.0
	_reflet.hide()
	_radio = INF
	_declenche = not album.photos.is_empty()


func _percevoir(i: Indice) -> void:
	if not _actif or not _camera.active:
		return
	var o := _capteurs.trace(i)
	if o:
		BusMonde.observation_creee.emit(o)


func _recevoir(o: Observation) -> void:
	if _actif and _camera.active:
		memoire.recevoir(o)
		if o.type_indice == Indice.Type.FRAPPE_QUEUE or o.sens == Observation.Sens.CONTACT:
			_pose = 0.0 # Isla perd sa mise au point au moment du choc.


func _physics_process(_delta: float) -> void:
	if _camera == null:
		return
	# Le titre anime la baie et l'ouverture donne un coup à la coque.
	# Ce ne sont pas des rencontres en jeu.
	if _actif != _camera.active or Horloge.temps < _dernier_pas:
		reinitialiser()
	if not _actif:
		return
	var t := Horloge.temps
	_dernier_pas = t
	if not _alerte.is_empty():
		BusMonde.replique_dite.emit("", _alerte, Vector3.INF)
		_alerte = ""
	if t + 0.0001 >= _prochain_regard:
		_prochain_regard = t + PAS_VUE
		var cadre := _capteurs.observer()
		_armer(cadre)
	memoire.avancer()
	if memoire.etat == Etat.ABANDON:
		_declenche = false
	_pilote.conduire(memoire, _declenche or album.photos.size() >= AlbumRoss.VUES)
	_eclat()
	if t >= _radio:
		_radio = INF
		_son.jouer("vhf_ouverture", _barque.calum.position_oeil(), &"Air")
		BusMonde.replique_dite.emit("Calum · VHF", _texte, _barque.calum.position_oeil())


## Reflet du ciel sur le verre, bref et atténué par la pluie. Placé dans
## le monde, il est occulté par le relief et disparaît de profil.
func _eclat() -> void:
	var phase := (_pose - 0.5) / 0.5
	if phase <= 0.0 or phase >= 1.0:
		_reflet.hide()
		return
	var isla := _barque.isla
	var axe := isla.direction_regard()
	var position := isla.position_oeil() + axe * 0.24
	_reflet.global_transform = Transform3D(Basis.looking_at(-axe), position)
	if not _reflet.visible:
		_reflet.reset_physics_interpolation()
		_reflet.show()
	var intensite := sin(phase * PI) * minf(1.0, _conditions.lumiere * 2.2)
	var verre := _reflet.material_override as ShaderMaterial
	verre.set_shader_parameter("lumiere", intensite * (1.0 - _conditions.pluie * 0.85))


func _armer(c: CapteursRoss.Cadre) -> void:
	var isla := _barque.isla
	if _declenche or album.photos.size() >= AlbumRoss.VUES \
			or isla.posture != Marionnette.Posture.APPAREIL or not isla.regarde_le_point() \
			or c.fraction < 0.09 or c.vitesse_angulaire > 0.48:
		_pose = 0.0
		return
	_pose += PAS_VUE
	if _pose < ATTENTE_CADRE:
		return
	_declenche = true
	_pose = 0.0
	var r := ResultatPhoto.new()
	r.identifiant = "dores-isla-%02d" % (album.photos.size() + 1)
	r.temoin = CapteursRoss.ISLA
	r.lieu = _conditions.lieu
	r.instant = Horloge.temps
	r.position_appareil = c.oeil
	r.direction = c.axe
	r.qualite = _capteurs.qualite(c)
	r.fraction_visible = clampf(c.fraction, 0.0, 1.0)
	r.tete_visible = c.tete
	if not album.ajouter(r, _conditions.date_affichee):
		return
	_son.jouer("declencheur", r.position_appareil)
	BusMonde.photo_prise.emit(r)
	_texte = "Ici les Ross. Ma fille a vu une tête sortir de l’eau." if r.tete_visible \
			else "Ici les Ross. Une masse sombre a traversé notre sillage."
	_radio = Horloge.temps + 0.82
	_alerte = album.message
	if DisplayServer.get_name() != "headless":
		_exposer(r, album)


## Une seule image à la verticale de l'œil d'Isla, sans réutiliser la
## caméra du joueur. Aucun viewport supplémentaire pendant la nage.
func _exposer(r: ResultatPhoto, pellicule: AlbumRoss) -> void:
	var vue := SubViewport.new()
	vue.size = Vector2i(384, 256)
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	vue.world_3d = _barque.get_world_3d()
	add_child(vue)
	var objectif := Camera3D.new()
	objectif.fov = CapteursRoss.FOV_PHOTO
	objectif.near = 0.38 # Au-delà des mains et du boîtier.
	objectif.far = 2200.0
	objectif.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vue.add_child(objectif)
	objectif.look_at_from_position(r.position_appareil, r.position_appareil + r.direction)
	objectif.current = true
	await RenderingServer.frame_post_draw
	var image := vue.get_texture().get_image()
	vue.queue_free()
	pellicule.illustrer(r.identifiant, image)
	if pellicule.a_reessayer:
		_alerte = pellicule.message


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_PAUSED or quoi == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if album != null and album.a_reessayer:
			album.enregistrer()
