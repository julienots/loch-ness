class_name Nessie
extends CharacterBody3D
## Nage de Nessie : intention → vitesse, cap, profondeur, posture en surface.
## L'avant du corps est -Z. L'origine est au centre du tronc.

signal emergence_changee(etat: EtatCorps.Emergence)
signal queue_frappee(position: Vector3, en_surface: bool)
signal grondement_emis(position: Vector3)
signal souffle_expire(position: Vector3)
signal inspiration_prise
signal plongee_faite(vitesse: float)
signal pointe_lancee
signal contact_dur(force: float)
signal retour_sur

@export var reglages: ReglagesNage
@export var conditions: ConditionsScene

## Fournit les EntreesNage à chaque pas. Remplaçable par un rejeu.
var source: Callable
var entrees := EntreesNage.new()

var cap: float = 0.0
var vitesse_avant: float = 0.0
var vitesse_lacet: float = 0.0
var vitesse_verticale: float = 0.0
var assiette: float = 0.0
var ecart_cap: float = 0.0
var emergence: EtatCorps.Emergence = EtatCorps.Emergence.IMMERGE
## 1 = plein. Peut dépasser 1 après une inspiration profonde.
var air: float = 1.0
var reserve_pointe: float = 1.0
var en_pointe: bool = false
## Temps restant de l'animation, 0 si inactif.
var frappe: float = 0.0
var gronde: float = 0.0
var inspire: float = 0.0
var bloque: bool = false
var recule: bool = false
var hauteur_eau: float = 0.0

var _attente_queue: float = 0.0
var _attente_grondement: float = 0.0
var _butee: float = 0.0
var _rearme: bool = true
var _tenue_surface: float = 0.0
var _delai_plongee: float = 0.0
var _depuis_sillage: float = 0.0
var _coince: float = 0.0
var _vitesse_mur: Vector3
var _dernier_sur: Vector3
var _dernier_cap: float = 0.0
var _depuis_sur: float = 0.0
var _tete_dehors: bool = false
var _temps_dessous: float = 99.0
var _assiste: bool = false

@onready var corps: CorpsAnime = $Corps


func _ready() -> void:
	add_to_group(&"corps_nessie")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = Couches.NESSIE
	collision_mask = Couches.SOLIDE
	wall_min_slide_angle = 0.0
	cap = -rotation.y
	_dernier_sur = global_position
	_dernier_cap = cap
	corps.preparer(self)


func _physics_process(delta: float) -> void:
	if source.is_valid():
		source.call(entrees)
	hauteur_eau = Vagues.hauteur(global_position.x, global_position.z)
	_minuteries(delta)
	_actions()
	_cap_et_vitesse(delta)
	_profondeur(delta)
	_deplacer(delta)
	_souffle(delta)
	corps.animer(delta)
	_tete_et_surface(delta)
	_sillage(delta)
	entrees.queue = false
	entrees.inspirer = false
	entrees.gronder = false


func _minuteries(delta: float) -> void:
	_attente_queue = maxf(0.0, _attente_queue - delta)
	_attente_grondement = maxf(0.0, _attente_grondement - delta)
	frappe = maxf(0.0, frappe - delta)
	gronde = maxf(0.0, gronde - delta)
	inspire = maxf(0.0, inspire - delta)
	_delai_plongee = maxf(0.0, _delai_plongee - delta)


func queue_prete() -> bool:
	return _attente_queue <= 0.0


func grondement_pret() -> bool:
	return _attente_grondement <= 0.0


func tete_a_l_air() -> bool:
	return _tete_dehors


func avant() -> Vector3:
	return Vector3(sin(cap), 0.0, -cos(cap))


func _actions() -> void:
	if entrees.queue and queue_prete():
		_attente_queue = reglages.delai_queue
		frappe = 0.75
		# L'eau claque quand la queue retombe, pas au moment de l'appui.
		get_tree().create_timer(0.30, false, true).timeout.connect(_impact_queue)
	if entrees.gronder and grondement_pret() and not _tete_dehors:
		_attente_grondement = reglages.delai_grondement
		gronde = 1.8
		grondement_emis.emit(corps.position_tete())
		BusMonde.indice_emis.emit(Indice.creer(Indice.Type.GRONDEMENT, corps.position_tete(), 0.75, Horloge.temps, 2.2))
	if entrees.inspirer and _tete_dehors and inspire <= 0.0 and air < 1.0 + reglages.bonus_inspiration - 0.02:
		inspire = 1.4
		air = 1.0 + reglages.bonus_inspiration
		inspiration_prise.emit()


func _impact_queue() -> void:
	var p := corps.position_queue()
	var h := Vagues.hauteur(p.x, p.z)
	var en_surface := p.y > h - 2.6
	var force := clampf(1.0 - (h - p.y) / 6.0, 0.25, 1.0)
	if en_surface:
		Vagues.ajouter_anneau(p, 0.62)
	queue_frappee.emit(Vector3(p.x, h if en_surface else p.y, p.z), en_surface)
	BusMonde.indice_emis.emit(Indice.creer(Indice.Type.FRAPPE_QUEUE, Vector3(p.x, h, p.z), force, Horloge.temps, 4.0))


func _cap_et_vitesse(delta: float) -> void:
	var m := clampf(entrees.direction.length(), 0.0, 1.0)
	var r := reglages
	var voulu := 0.0
	recule = false
	if m > 0.12:
		var cap_vise := entrees.cap_camera + atan2(entrees.direction.x, entrees.direction.y)
		ecart_cap = angle_difference(cap, cap_vise)
		voulu = r.glisse if m < 0.55 else lerpf(r.glisse, r.croisiere, smoothstep(0.55, 0.92, m))
		voulu *= clampf(m / 0.35, 0.35, 1.0)
	else:
		ecart_cap = 0.0

	# Pointe : butée tenue après une courte anticipation, ou bouton dédié.
	if m > 0.96 or entrees.pointe:
		_butee += delta
	else:
		_butee = 0.0
		if m < 0.88:
			_rearme = true
	var demande: bool = entrees.pointe or (_butee > 0.40 and not Reglages.lire("bouton_pointe"))
	if demande and _rearme and not en_pointe and reserve_pointe > 0.55 and air > 0.03 and m > 0.12:
		en_pointe = true
		_rearme = false
		pointe_lancee.emit()
	if en_pointe:
		reserve_pointe -= delta / r.duree_pointe
		voulu = r.pointe
		if reserve_pointe <= 0.0 or m < 0.5 or air <= 0.0:
			en_pointe = false
			_rearme = m < 0.88
	else:
		reserve_pointe = minf(1.0, reserve_pointe + delta / r.repos_pointe)

	# Coincé entre deux rochers : le pouce vers l'arrière fait reculer.
	if bloque and absf(ecart_cap) > 2.0 and m > 0.12:
		recule = true
		vitesse_avant = move_toward(vitesse_avant, -r.recul, 2.5 * delta)
		vitesse_lacet = move_toward(vitesse_lacet, signf(ecart_cap) * 0.25, 2.0 * delta)
	else:
		voulu *= lerpf(1.0, 0.45, smoothstep(0.7, 2.4, absf(ecart_cap)))
		if emergence == EtatCorps.Emergence.COU:
			voulu = minf(voulu, r.croisiere * 0.62)
		var acc := r.acceleration_pointe if en_pointe else r.acceleration
		if voulu > vitesse_avant:
			vitesse_avant = move_toward(vitesse_avant, voulu, acc * delta)
		else:
			# La masse garde son erre : traînée progressive, jamais d'arrêt sec.
			vitesse_avant = lerpf(vitesse_avant, voulu, 1.0 - exp(-r.trainee * delta * (1.0 if m > 0.12 else 0.75)))
		var allure := absf(vitesse_avant)
		var lacet_max := lerpf(r.lacet_lent, r.lacet_croisiere, clampf(allure / r.croisiere, 0.0, 1.0))
		if allure > r.croisiere:
			lacet_max = lerpf(r.lacet_croisiere, r.lacet_pointe, clampf((allure - r.croisiere) / (r.pointe - r.croisiere), 0.0, 1.0))
		var lacet_voulu := clampf(ecart_cap * 2.4, -lacet_max, lacet_max)
		vitesse_lacet = lerpf(vitesse_lacet, lacet_voulu, 1.0 - exp(-r.reactivite_lacet * delta))
	cap = wrapf(cap + vitesse_lacet * delta, -PI, PI)


func _profondeur(delta: float) -> void:
	var r := reglages
	var v := entrees.vertical
	# Manque d'air : remontée douce assistée, sans jamais arracher la commande.
	# Une fois lancée, elle va jusqu'à la surface sauf si le joueur replonge.
	if v < -0.5 or emergence != EtatCorps.Emergence.IMMERGE or not Reglages.lire("assistance_souffle"):
		_assiste = false
	elif air < 0.10:
		_assiste = true
	if _assiste:
		v = maxf(v, 0.55)
	if air <= 0.0:
		v = maxf(v, 0.75)
	var sous := hauteur_eau - global_position.y

	match emergence:
		EtatCorps.Emergence.IMMERGE:
			if v > 0.2 and sous < r.plafond_immerge + 0.12 and _delai_plongee <= 0.0:
				_passer(EtatCorps.Emergence.DOS if vitesse_avant > 8.0 else EtatCorps.Emergence.NARINES)
				_tenue_surface = 0.0
		EtatCorps.Emergence.DOS:
			if v < -0.2:
				_passer(EtatCorps.Emergence.IMMERGE)
				_delai_plongee = 0.5
			elif vitesse_avant < 6.8:
				_passer(EtatCorps.Emergence.NARINES)
				_tenue_surface = 0.0
		EtatCorps.Emergence.NARINES:
			if vitesse_avant > 8.6:
				_passer(EtatCorps.Emergence.DOS)
			elif v > 0.2:
				_tenue_surface += delta
				if _tenue_surface > r.delai_cou and entrees.vertical > 0.2:
					_passer(EtatCorps.Emergence.COU)
			elif v < -0.2 and _delai_plongee <= 0.0:
				_passer(EtatCorps.Emergence.IMMERGE)
				_delai_plongee = 0.5
				plongee_faite.emit(vitesse_avant)
			else:
				_tenue_surface = 0.0
		EtatCorps.Emergence.COU:
			if v < -0.2:
				_passer(EtatCorps.Emergence.NARINES)
				_delai_plongee = 0.28

	var plafond: float = r.plafond_immerge
	match emergence:
		EtatCorps.Emergence.NARINES: plafond = r.plafond_narines
		EtatCorps.Emergence.COU: plafond = r.plafond_cou
		EtatCorps.Emergence.DOS: plafond = r.plafond_dos

	var max_v := r.montee + r.montee_vitesse * absf(vitesse_avant)
	var vise := v * max_v
	if emergence != EtatCorps.Emergence.IMMERGE:
		# Flotte : le corps suit la houle avec un temps de retard.
		vise = clampf((sous - plafond) * 2.6, -max_v, max_v)
	elif v >= -0.05 and sous < r.plafond_immerge:
		vise = minf(vise, (sous - r.plafond_immerge) * 2.0)
	elif vise > 0.0:
		# Freine avant la surface au lieu de la percuter.
		vise = minf(vise, 0.35 + (sous - r.plafond_immerge) * 1.9)
	vitesse_verticale = lerpf(vitesse_verticale, vise, 1.0 - exp(-r.reactivite_verticale * delta))
	var assiette_visee := atan2(vitesse_verticale, maxf(absf(vitesse_avant), 2.6)) * 0.9
	if emergence != EtatCorps.Emergence.IMMERGE:
		assiette_visee *= 0.25
	assiette = lerpf(assiette, clampf(assiette_visee, -0.95, 0.85), 1.0 - exp(-3.2 * delta))


func _passer(e: EtatCorps.Emergence) -> void:
	if e != emergence:
		emergence = e
		emergence_changee.emit(e)


func _deplacer(delta: float) -> void:
	rotation = Vector3(assiette, -cap, clampf(-vitesse_lacet * 0.30 * clampf(vitesse_avant / 5.0, 0.0, 1.0), -0.42, 0.42))
	var voulue := avant() * vitesse_avant + Vector3.UP * vitesse_verticale + _vitesse_mur + _courant_limite()
	velocity = voulue
	var avant_pos := global_position
	move_and_slide()
	_vitesse_mur = _vitesse_mur.lerp(Vector3.ZERO, 1.0 - exp(-2.5 * delta))
	var reel := (global_position - avant_pos) / delta
	bloque = false
	if get_slide_collision_count() > 0:
		var n := Vector3.ZERO
		for i in get_slide_collision_count():
			n += get_slide_collision(i).get_normal()
		n = n.normalized()
		var choc := -voulue.dot(n)
		if choc > 2.5:
			contact_dur.emit(clampf(choc / 10.0, 0.0, 1.0))
		# Glisse le long de l'obstacle en perdant de l'élan.
		vitesse_avant = move_toward(vitesse_avant, reel.dot(avant()), 14.0 * delta)
		bloque = reel.length() < 0.5 and (entrees.direction.length() > 0.12 or absf(entrees.vertical) > 0.2)
		if bloque:
			_coince += delta
			if _coince > 1.2:
				# Sortie douce : on s'écarte du contact, vers l'eau libre.
				_vitesse_mur += (n + Vector3.UP * 0.35).normalized() * 3.2 * delta
	if not bloque:
		_coince = maxf(0.0, _coince - delta * 2.0)
	if _coince > 9.0:
		revenir_au_dernier_sur()
	_depuis_sur += delta
	if _depuis_sur > 2.0 and get_slide_collision_count() == 0 and _coince <= 0.0:
		_depuis_sur = 0.0
		if global_position.y - Relief.hauteur(global_position.x, global_position.z) > 2.5:
			_dernier_sur = global_position
			_dernier_cap = cap


## Au bord de la baie du premier jalon, un courant ramène vers Dores.
func _courant_limite() -> Vector3:
	var p := Vector2(global_position.x, global_position.z)
	var ex := p.abs() - Vector2(205.0, 205.0)
	if ex.x <= 0.0 and ex.y <= 0.0:
		return Vector3.ZERO
	var f := clampf(maxf(ex.x, ex.y) / 28.0, 0.0, 1.0)
	var d := -p.normalized() * f * f * 14.0
	return Vector3(d.x, 0.0, d.y)


func au_large() -> bool:
	return _courant_limite().length() > 1.0


func revenir_au_dernier_sur() -> void:
	placer(_dernier_sur, _dernier_cap)
	retour_sur.emit()


func placer(p: Vector3, nouveau_cap: float) -> void:
	global_position = p
	cap = nouveau_cap
	vitesse_avant = 0.0
	vitesse_lacet = 0.0
	vitesse_verticale = 0.0
	assiette = 0.0
	_vitesse_mur = Vector3.ZERO
	_coince = 0.0
	_dernier_sur = p
	_dernier_cap = nouveau_cap
	_assiste = false
	_butee = 0.0
	_rearme = true
	en_pointe = false
	reserve_pointe = 1.0
	frappe = 0.0
	gronde = 0.0
	inspire = 0.0
	bloque = false
	recule = false
	ecart_cap = 0.0
	velocity = Vector3.ZERO
	_attente_queue = 0.0
	_attente_grondement = 0.0
	_tenue_surface = 0.0
	_delai_plongee = 0.0
	_depuis_sillage = 0.0
	_depuis_sur = 0.0
	_tete_dehors = false
	_temps_dessous = 99.0
	rotation = Vector3(0, -cap, 0)
	emergence = EtatCorps.Emergence.IMMERGE
	hauteur_eau = Vagues.hauteur(p.x, p.z)
	corps.reposer()
	reset_physics_interpolation()


func _souffle(delta: float) -> void:
	if _tete_dehors:
		if air < 1.0:
			air = minf(1.0, air + delta / 2.6)
		return
	var effort := 0.55 if vitesse_avant < 2.6 else (2.4 if en_pointe else 1.0)
	air = maxf(0.0, air - delta * effort / reglages.autonomie)
	if air <= 0.0:
		en_pointe = false


func _tete_et_surface(delta: float) -> void:
	var t := corps.position_narines()
	var h := Vagues.hauteur(t.x, t.z)
	var dehors := _tete_dehors
	# Hystérésis : une vaguelette ne déclenche pas dix souffles.
	if _tete_dehors:
		dehors = t.y > h - 0.16
	else:
		dehors = t.y > h + 0.03
	_temps_dessous = 0.0 if _tete_dehors else _temps_dessous + delta
	if dehors and not _tete_dehors and _temps_dessous > 0.8:
		souffle_expire.emit(t)
		BusMonde.indice_emis.emit(Indice.creer(Indice.Type.SOUFFLE, t, 0.35, Horloge.temps, 2.5))
	_tete_dehors = dehors


func _sillage(delta: float) -> void:
	_depuis_sillage += delta
	if _depuis_sillage < 0.5:
		return
	_depuis_sillage = 0.0
	var sous := hauteur_eau - global_position.y
	var proche := clampf(1.0 - (sous - 0.6) / 2.2, 0.0, 1.0)
	var i := proche * clampf((vitesse_avant - 1.6) / 9.0, 0.0, 1.0) * (1.0 - conditions.clapot * 0.45)
	if i > 0.03:
		var d := lerpf(reglages.sillage_max, reglages.sillage_min, conditions.clapot)
		BusMonde.indice_emis.emit(Indice.creer(Indice.Type.SILLAGE, Vector3(global_position.x, hauteur_eau, global_position.z), i, Horloge.temps, d, avant()))


## Photographie physique du corps pour les capteurs. Voir docs/CONTRAT.md.
func etat_corps() -> EtatCorps:
	var e := EtatCorps.new()
	e.temps = Horloge.temps
	e.position = global_position
	e.vitesse = velocity
	e.cap = cap
	e.profondeur = hauteur_eau - global_position.y
	e.emergence = emergence
	e.points = corps.points_visibles()
	return e
