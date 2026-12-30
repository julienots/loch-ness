class_name PiloteRoss
extends RefCounted
## Les ordres et les gestes ne dépendent que du bateau et du dernier indice.

const Etat := ChangementEtat.Etat
const Posture := Marionnette.Posture
var _b: BarqueDores
var _sursaut_jusqua := -1.0


func _init(barque: BarqueDores) -> void:
	_b = barque


func heurtee(force: float) -> void:
	if force > 0.15:
		_sursaut_jusqua = Horloge.temps + 0.22 + 0.32 * force


func repos() -> void:
	_b.arreter()
	_sursaut_jusqua = -1.0
	_b.calum.regard = Vector3.INF
	_b.isla.regard = Vector3.INF
	_b.calum.posture = Posture.PECHE
	_b.isla.posture = Posture.REPOS


func conduire(m: MemoireRoss, photo_faite: bool) -> void:
	var calum := _b.calum
	var isla := _b.isla
	var t := Horloge.temps - m.depuis
	if m.indice == null:
		_b.arreter()
		calum.regard = Vector3.INF
		isla.regard = Vector3.INF
		calum.posture = Posture.PECHE if m.etat == Etat.ROUTINE else Posture.REPOS
		isla.posture = Posture.REPOS
		return

	var centre := m.indice.centre
	var vers := (centre - _b.global_position).slide(Vector3.UP)
	var distance := vers.length()
	var cote := vers.normalized().cross(Vector3.UP)
	calum.regard = centre
	isla.regard = centre
	match m.etat:
		Etat.DOUTE:
			_b.arreter()
			# Le père lève les yeux de sa ligne avant de prévenir Isla.
			calum.posture = Posture.SURSAUT if m.indice.intensite > 0.48 else Posture.GUETTE
			isla.posture = Posture.GUETTE if t > 0.2 else Posture.REPOS
			if t < 0.2:
				isla.regard = Vector3.INF
		Etat.OBSERVATION:
			_b.arreter()
			calum.posture = Posture.PENCHE
			isla.posture = Posture.APPAREIL if m.indice.corps_vu and t >= 0.34 and not photo_faite else Posture.PENCHE
		Etat.POURSUITE:
			calum.posture = Posture.JUMELLES
			isla.posture = Posture.GUETTE if photo_faite else Posture.APPAREIL
			if distance > 16.0:
				_b.aller_vers(centre, clampf((distance - 10.0) / 28.0, 0.32, 0.78))
			else:
				_b.arreter()
		Etat.FOUILLE:
			# Deux balayages déphasés. Ni le centre mémorisé ni le cap
			# ne suivent la tête lorsqu'elle disparaît sous la surface.
			var largeur := minf(m.rayon(), distance * 0.48)
			calum.regard += cote * largeur * sin(t * 0.86)
			isla.regard -= cote * largeur * sin(t * 1.19 + 0.45)
			# Quand le cou disparaît, ils cherchent les rides à la surface.
			calum.regard.y = Vagues.hauteur(calum.regard.x, calum.regard.z) + 0.12
			isla.regard.y = Vagues.hauteur(isla.regard.x, isla.regard.z) + 0.12
			calum.posture = Posture.PENCHE if t < 2.6 or distance < 8.0 else Posture.JUMELLES
			isla.posture = Posture.PENCHE if t < 3.5 else Posture.GUETTE
			if distance > 13.0 and t < 8.0:
				_b.aller_vers(centre, 0.36)
			else:
				_b.arreter()
	if Horloge.temps < _sursaut_jusqua:
		calum.posture = Posture.SURSAUT
		isla.posture = Posture.SURSAUT
