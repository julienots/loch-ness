class_name CapteursRoss
extends RefCounted
## Seule frontière avec la simulation du corps. Les deux marins n'ont ni
## la même hauteur d'œil ni le même axe de visée.

const FOV_PHOTO := 29.0 # Angle vertical d'un 24 × 36, focale ~46 mm.
const FORMAT := 1.5
const CALUM := "Calum Ross"
const ISLA := "Isla Ross"

class Cadre:
	var fraction := 0.0
	var tete := false
	var centrage := 0.0
	var distance_m := 0.0
	var vitesse_angulaire := 0.0
	var oeil: Vector3
	var axe: Vector3
	var observation: Observation

var _barque: BarqueDores
var _meteo: ConditionsScene
var _nessie: Nessie
var _rayon := PhysicsRayQueryParameters3D.new()
var _numero := 0
var _viseur := Vector2.ZERO
var _derniere_visee := -INF


func _init(dores: Dores) -> void:
	_barque = dores.barque
	_meteo = dores.conditions
	_nessie = dores.nessie
	_rayon.collision_mask = Couches.OPAQUE
	_rayon.exclude = [_barque.get_rid()]
	_rayon.hit_from_inside = true


func _portee(jumelles: bool) -> float:
	var contraste := lerpf(0.28, 1.0, sqrt(_meteo.lumiere)) * (1.0 - 0.45 * _meteo.pluie)
	return minf(_meteo.portee_visuelle, (124.0 if jumelles else 67.0) * contraste)


func degage(oeil: Vector3, point: Vector3) -> bool:
	_rayon.from = oeil
	_rayon.to = point
	return _barque.get_world_3d().direct_space_state.intersect_ray(_rayon).is_empty()


## L'eau n'a pas de collision opaque. À ras de l'eau, une crête peut
## couper le rayon avant le museau. Même profil que celui de la coque.
func _entre_les_vagues(oeil: Vector3, point: Vector3, distance: float) -> bool:
	if point.y > 0.9 or distance < 1.0:
		return true
	var recul := (oeil - point) / distance
	for pas in [0.65, 1.5, 3.0, 5.5, 9.0, 14.0]:
		if pas >= distance:
			break
		var p := point + recul * float(pas)
		if p.y > 0.9:
			break
		if p.y <= Vagues.hauteur(p.x, p.z):
			return false
	return true


func _estimer(qui: String, sens: Observation.Sens, type: Indice.Type,
		oeil: Vector3, point: Vector3, force: float, erreur: float) -> Observation:
	_numero += 1
	var o := Observation.new()
	o.instant = Horloge.temps
	o.identifiant = "ross-%d-%d" % [roundi(o.instant * 1000), _numero]
	o.temoin = qui
	o.sens = sens
	o.type_indice = type
	o.intensite = clampf(force, 0.0, 1.0)
	o.incertitude = erreur
	# Biais stable sur des regards successifs. Le relèvement visuel est
	# meilleur que l'estimation des distances, surtout au ras de l'eau.
	var axe := (point - oeil).slide(Vector3.UP).normalized()
	var signe := -1.0 if qui == CALUM else 1.0
	var lateral := 0.31 if sens == Observation.Sens.OUIE else 0.04
	o.centre = point + (axe * 0.33 + axe.cross(Vector3.UP) * lateral) * erreur * signe
	return o


func examiner(corps: EtatCorps, marin: Marionnette, appareil: bool) -> Cadre:
	var c := Cadre.new()
	c.oeil = marin.position_oeil()
	c.axe = marin.direction_regard()
	var jumelles := marin.posture == Marionnette.Posture.JUMELLES
	var limite := _portee(jumelles)
	var seuil := cos(deg_to_rad(15.0 if jumelles else 54.0))
	var droite := c.axe.cross(Vector3.UP).normalized()
	var haut := droite.cross(c.axe)
	var tangente := tan(deg_to_rad(FOV_PHOTO * 0.5))
	var barycentre := Vector3.ZERO
	var tete_vue := Vector3.ZERO
	for p in corps.points:
		if not p.est_emerge():
			continue
		var hauteur := minf(2.0 * p.rayon, p.hors_eau)
		# Le centre de la partie émergée peut être au-dessus de l'eau
		# alors que le centre de la sphère, lui, est encore immergé.
		var vise := p.position + Vector3.UP * (p.rayon - hauteur * 0.5)
		var d := vise - c.oeil
		var distance := d.length()
		var z := c.axe.dot(d)
		if z < 0.20 or distance > limite:
			continue
		var excentration := maxf(absf(d.dot(droite)) / FORMAT, absf(d.dot(haut))) / (z * tangente)
		if (excentration > 1.0 if appareil else z < seuil * distance):
			continue
		if not degage(c.oeil, vise) or not _entre_les_vagues(c.oeil, vise, distance):
			continue
		var part := p.poids * hauteur / maxf(0.001, 2.0 * p.rayon)
		c.fraction += part
		barycentre += vise * part
		if p.nom == &"tete" and hauteur > p.rayon * 0.65:
			c.tete = true
			tete_vue = vise
			c.centrage = 1.0 - excentration
	if c.fraction <= 0.0:
		return c
	barycentre /= c.fraction
	var cible := barycentre.lerp(tete_vue, 0.64) if c.tete else barycentre
	c.distance_m = c.oeil.distance_to(cible)
	var relative := corps.vitesse - _barque.avant() * _barque.allure
	c.vitesse_angulaire = relative.slide(c.axe).length() / maxf(c.distance_m, 0.5)
	if appareil:
		# Déplacement apparent dans le viseur entre deux lectures, roulis
		# et gestes d'Isla compris. Ne conserve aucune position du corps.
		var v := cible - c.oeil
		var cadre := Vector2(v.dot(droite), v.dot(haut)) / v.dot(c.axe)
		var dt := Horloge.temps - _derniere_visee
		if dt > 0.0 and dt < 0.15:
			c.vitesse_angulaire = cadre.distance_to(_viseur) / dt
		_viseur = cadre
		_derniere_visee = Horloge.temps
	if not appareil and c.fraction > 0.018 + 0.12 * c.distance_m / limite:
		var qui := ISLA if marin == _barque.isla else CALUM
		var erreur := maxf(0.3, c.distance_m * (0.055 if jumelles else 0.11))
		c.observation = _estimer(qui, Observation.Sens.VUE, Indice.Type.REMOUS,
				c.oeil, cible, 0.44 + c.fraction, erreur)
		c.observation.corps_vu = true
	return c


## Un instantané par échantillon, y compris au déclenchement. Aucun
## EtatCorps ni point du squelette n'est conservé entre deux échantillons.
func observer() -> Cadre:
	var corps := _nessie.etat_corps()
	var a := examiner(corps, _barque.calum, false)
	var b := examiner(corps, _barque.isla, false)
	var vue := b.observation if b.observation != null else a.observation
	if vue != null:
		BusMonde.observation_creee.emit(vue)
	return examiner(corps, _barque.isla, true)


func trace(i: Indice) -> Observation:
	if not i.est_actif(Horloge.temps) or i.intensite <= 0.0:
		return null
	var oeil := _barque.calum.position_oeil()
	var d := oeil.distance_to(i.origine)
	if i.type == Indice.Type.CONTACT_COQUE:
		if d > 5.0:
			return null
		return _estimer(CALUM, Observation.Sens.CONTACT, i.type, oeil,
				_barque.global_position, i.intensite, 2.5)
	if i.type in [Indice.Type.SILLAGE, Indice.Type.REMOUS]:
		var contraste := i.intensite * (1.0 - 0.5 * _meteo.clapot - 0.25 * _meteo.pluie)
		if contraste < 0.10:
			return null
		for marin: Marionnette in [_barque.calum, _barque.isla]:
			oeil = marin.position_oeil()
			var jumelles := marin.posture == Marionnette.Posture.JUMELLES
			var v := i.origine + Vector3.UP * 0.09 - oeil
			if v.length() > minf(_portee(jumelles), 15.0 + contraste * 130.0):
				continue
			if marin.direction_regard().dot(v.normalized()) < (0.966 if jumelles else 0.59):
				continue
			if degage(oeil, oeil + v) and _entre_les_vagues(oeil, oeil + v, v.length()):
				return _estimer(ISLA if marin.enfant else CALUM, Observation.Sens.VUE,
						i.type, oeil, oeil + v, contraste, 1.2 + v.length() * 0.15)
		return null
	# Une frappe peut être entendue à dos tourné. Un moteur, une pointe
	# rocheuse et la pluie masquent les bruits plus ténus.
	var portee := 112.0 if i.type == Indice.Type.FRAPPE_QUEUE else 54.0
	if i.type == Indice.Type.GRONDEMENT:
		portee = 38.0
	portee *= i.intensite * (1.0 - _meteo.pluie * 0.32) * (0.68 if _barque.moteur else 1.0)
	var surface := i.origine
	surface.y = maxf(0.1, surface.y)
	if d > portee or (not degage(oeil, surface) and d > portee * 0.25):
		return null
	return _estimer(CALUM, Observation.Sens.OUIE, i.type, oeil, surface,
			i.intensite, 1.65 + d * 0.19)


func qualite(c: Cadre) -> ResultatPhoto.Qualite:
	if c.fraction <= 0.0:
		return ResultatPhoto.Qualite.EAU_VIDE
	if c.fraction < 0.09:
		return ResultatPhoto.Qualite.TRACE_AMBIGUE
	var exposition := _meteo.lumiere * (1.0 - _meteo.pluie * 0.62)
	var contre_jour := c.axe.dot(-_meteo.direction_soleil.normalized()) > 0.94
	if c.tete and c.centrage > 0.21 and c.fraction >= 0.34 and not contre_jour \
			and exposition > 0.23 and c.distance_m < minf(33.0, _meteo.portee_visuelle * 0.8) \
			and c.vitesse_angulaire < 0.11 + 0.3 * exposition:
		return ResultatPhoto.Qualite.PORTRAIT_NET
	return ResultatPhoto.Qualite.SILHOUETTE
