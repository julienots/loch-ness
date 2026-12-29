class_name SonDores
extends Node3D
## Bande-son de la baie. Sous l'eau, l'air s'assourdit et le fond prend le
## dessus. Réagit aux signaux de Nessie et aux états d'équipage.

var nessie: Nessie
var camera: CameraPoursuite

var _air: AudioStreamPlayer
var _fond: AudioStreamPlayer
var _musique: AudioStreamPlayer
var _fuite: AudioStreamPlayer
var _coque: AudioStreamPlayer3D
var _moteur: AudioStreamPlayer3D
var _barque: Barque
var _voix_libres: Array[AudioStreamPlayer3D] = []
var _dessous: float = 0.0
var _traque: float = 0.0
var _traque_voulue: float = 0.0
var _prochain_rivage: float = 5.0
var _coupure: float = 0.0


func _flux(nom: String, boucle: bool = false) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % nom)
	if boucle:
		s = s.duplicate()
		s.loop = true
	return s


func _boucle(nom: String, bus_: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _flux(nom, true)
	p.bus = bus_
	p.volume_db = db
	add_child(p)
	p.play()
	return p


func _spatial(nom: String, parent: Node3D, pos: Vector3, portee: float, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _flux(nom, true)
	p.bus = &"Air"
	p.unit_size = portee * 0.22
	p.max_distance = portee
	p.volume_db = db
	parent.add_child(p)
	p.position = pos
	p.play()
	return p


func installer(n: Nessie, c: CameraPoursuite, b: Barque) -> void:
	nessie = n
	camera = c
	_barque = b
	_air = _boucle("amb_surface", "Air", -7.0)
	_fond = _boucle("amb_fond", "Fond", -60.0)
	_musique = _boucle("musique_aube", "Musique", -11.0)
	_fuite = _boucle("musique_fuite", "Musique", -80.0)
	_coque = _spatial("coque_clapot", b, Vector3.ZERO, 45.0, 0.0)
	_moteur = _spatial("moteur_hors_bord", b, Vector3(0.4, 0, 2.5), 120.0, -80.0)
	_spatial("diesel_loin", self, Vector3(-90, 1, 120), 260.0, -8.0)
	for i in 8:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 9.0
		p.max_distance = 220.0
		add_child(p)
		_voix_libres.append(p)
	n.souffle_expire.connect(func(p: Vector3) -> void: jouer("souffle_%d" % randi_range(1, 2), p, &"Air", 3.0))
	n.inspiration_prise.connect(func() -> void: jouer("inspiration", n.corps.position_tete(), &"Air", 3.0))
	n.grondement_emis.connect(func(p: Vector3) -> void: jouer("grondement", p, &"Fond", 6.0))
	n.queue_frappee.connect(func(p: Vector3, s: bool) -> void: jouer("queue_impact", p, &"Air" if s else &"Fond", 5.0 if s else -5.0))
	n.plongee_faite.connect(func(v: float) -> void: jouer("plongee", n.global_position, &"Fond", -6.0 + minf(v, 8.0)))
	n.pointe_lancee.connect(func() -> void: jouer("pointe", n.global_position, &"Fond", 0.0))
	n.contact_dur.connect(func(f: float) -> void: jouer("coque_frotte", n.global_position, &"Fond", -12.0 + 10.0 * f))
	n.emergence_changee.connect(_sur_emergence)
	BusMonde.etat_equipage_change.connect(_sur_equipage)


## Joue un son ponctuel dans le monde. Utilisable par l'équipage.
func jouer(nom: String, pos: Vector3, bus_: StringName = &"Air", db: float = 0.0, hauteur_: float = -1.0) -> void:
	var p := _voix_libres[0]
	for q in _voix_libres:
		if not q.playing:
			p = q
			break
	p.stream = _flux(nom)
	p.global_position = pos
	p.bus = bus_
	p.volume_db = db
	p.pitch_scale = hauteur_ if hauteur_ > 0.0 else randf_range(0.94, 1.06)
	p.play()


func _sur_emergence(e: EtatCorps.Emergence) -> void:
	if e == EtatCorps.Emergence.COU or e == EtatCorps.Emergence.DOS:
		jouer("emergence", nessie.corps.position_tete(), &"Air", 0.0)


func _sur_equipage(c: ChangementEtat) -> void:
	match c.nouveau:
		ChangementEtat.Etat.POURSUITE: _traque_voulue = 1.0
		ChangementEtat.Etat.FOUILLE: _traque_voulue = 0.65
		ChangementEtat.Etat.OBSERVATION: _traque_voulue = 0.25
		_: _traque_voulue = 0.0


func _process(delta: float) -> void:
	if nessie == null:
		return
	# Écoute du côté où se trouve la caméra, avec un fondu bref.
	_dessous = move_toward(_dessous, 1.0 if camera.sous_eau else 0.0, delta * 5.0)
	var filtre := AudioServer.get_bus_effect(AudioServer.get_bus_index("Air"), 0) as AudioEffectLowPassFilter
	filtre.cutoff_hz = lerpf(20000.0, 420.0, pow(_dessous, 0.25))
	_air.volume_db = lerpf(-7.0, -17.0, _dessous)
	_fond.volume_db = linear_to_db(maxf(_dessous, 0.001)) - 4.0
	# Après une forte vague, la musique se retire un instant.
	_coupure = maxf(0.0, _coupure - delta)
	_traque = move_toward(_traque, _traque_voulue, delta * (0.8 if _traque_voulue > _traque else 0.22))
	_musique.volume_db = linear_to_db(maxf(1.0 - _traque, 0.001)) - lerpf(12.0, 15.0, _dessous)
	_fuite.volume_db = linear_to_db(maxf(_traque, 0.0001)) - 8.0
	_moteur.volume_db = lerpf(_moteur.volume_db, linear_to_db(maxf(_barque.allure / _barque.vitesse_max, 0.0001)), 1.0 - exp(-4.0 * delta))
	_moteur.pitch_scale = 0.75 + 0.45 * _barque.allure / _barque.vitesse_max
	_prochain_rivage -= delta
	if _prochain_rivage <= 0.0:
		_prochain_rivage = randf_range(7.0, 19.0)
		if randf() < 0.8:
			jouer("goeland_%d" % randi_range(1, 3), nessie.global_position + Vector3(randf_range(-60, 60), 18, randf_range(-60, 60)), &"Air", 2.0)
		else:
			jouer("volet", Vector3(118, 8, -112), &"Air", 8.0)
