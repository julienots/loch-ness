class_name Dores
extends Node3D
## Assemble la baie : décor, eau, Nessie, barque, caméra, son.
## Scène d'intégration. L'équipage arrive par `brancher_equipage`.

const DEPART := Vector3(6.0, -3.2, -8.0)
const POSITION_BARQUE := Vector3(6.0, 0.0, -8.0)
const EQUIPAGE := "res://scenes/equipage/equipage_dores.tscn"

@export var conditions: ConditionsScene

var nessie: Nessie
var barque: BarqueDores
var camera: CameraPoursuite
var eau: SurfaceEau
var remous: CarteRemous
var ambiance: Ambiance
var effets: EffetsNessie
var son: SonDores
var equipage: Node

var _contact_coque: float = 0.0


func _ready() -> void:
	if conditions == null:
		conditions = load("res://donnees/conditions_dores.tres")
	Vagues.appliquer(conditions)
	add_child((load("res://scenes/dores_decor.scn") as PackedScene).instantiate())
	(load("res://donnees/materiaux/lointain.tres") as ShaderMaterial).set_shader_parameter("soleil_vers", -conditions.direction_soleil.normalized())
	ambiance = Ambiance.new()
	add_child(ambiance)
	ambiance.installer(conditions)

	barque = BarqueDores.new()
	barque.name = "Barque"
	barque.position = POSITION_BARQUE
	barque.rotation.y = deg_to_rad(-62.0)
	add_child(barque)

	nessie = (load("res://scenes/nessie.tscn") as PackedScene).instantiate()
	nessie.conditions = conditions
	nessie.position = DEPART
	nessie.rotation.y = deg_to_rad(-62.0)
	add_child(nessie)

	camera = CameraPoursuite.new()
	add_child(camera)
	camera.suivre(nessie)

	remous = CarteRemous.new()
	remous.nessie = nessie
	add_child(remous)
	eau = SurfaceEau.new()
	add_child(eau)
	eau.regler(conditions)
	eau.brancher_remous(remous)
	eau.barque = barque
	barque.lanterne.set_meta(&"force", 1.4)
	eau.lampes = [barque.lanterne]
	for v in ["Reverbere_4", "Reverbere_42", "Reverbere_80"]:
		var r := get_node_or_null("Decor/" + v) as Node3D
		if r:
			var l := Node3D.new()
			l.position = Vector3(0, 5.0, 1.1)
			l.set_meta(&"force", 1.0)
			r.add_child(l)
			eau.lampes.append(l)
		else:
			push_error("Reverbere introuvable, reflet perdu : " + v)

	effets = EffetsNessie.new()
	add_child(effets)
	effets.installer(nessie, remous, camera)
	son = SonDores.new()
	add_child(son)
	son.installer(nessie, camera, barque)
	nessie.queue_frappee.connect(_sur_queue)
	nessie.grondement_emis.connect(_sur_grondement)
	if ResourceLoader.exists(EQUIPAGE):
		brancher_equipage((load(EQUIPAGE) as PackedScene).instantiate())


## Point d'accroche du travail B. Le nœud reçoit la scène complète.
func brancher_equipage(n: Node) -> void:
	equipage = n
	barque.add_child(n)
	if n.has_method("installer"):
		n.call("installer", self)


func recommencer() -> void:
	Vagues.effacer_anneaux()
	barque.placer(POSITION_BARQUE, deg_to_rad(62.0))
	nessie.air = 1.0
	nessie.reserve_pointe = 1.0
	nessie.placer(DEPART, deg_to_rad(62.0))
	camera.recaler()


func _sur_queue(p: Vector3, en_surface: bool) -> void:
	if not en_surface:
		return
	var d := barque.global_position - p
	d.y = 0.0
	var f := clampf(1.0 - d.length() / 9.0, 0.0, 1.0)
	if f > 0.0:
		barque.pousser(d.normalized() * f * 2.2 + Vector3.UP * f * 1.6, p)


func _sur_grondement(p: Vector3) -> void:
	var f := clampf(1.0 - p.distance_to(barque.global_position) / 26.0, 0.0, 1.0)
	barque.vibrer(f)
	barque.frolement_ligne(f)


func _physics_process(delta: float) -> void:
	# Le corps porte la coque : on calcule le chevauchement dos / quille.
	_contact_coque = maxf(0.0, _contact_coque - delta)
	var dos := nessie.corps.position_dos()
	var l := barque.global_transform.affine_inverse() * dos
	if absf(l.x) < 1.7 and absf(l.z) < 3.4:
		var jeu := -0.26 - l.y
		if jeu < 0.55:
			var f := clampf((0.55 - jeu) / 0.9, 0.0, 1.0)
			barque.soulever(f * 0.34)
			barque.pousser(nessie.velocity * 0.05 * f * delta * 10.0 + Vector3.UP * f * delta * 1.5, dos)
			if _contact_coque <= 0.0 and f > 0.25:
				_contact_coque = 3.0
				son.jouer("coque_frotte", dos, &"Fond", -8.0)
				BusMonde.indice_emis.emit(Indice.creer(Indice.Type.CONTACT_COQUE, dos, f, Horloge.temps, 1.5))
	var ligne := barque.position_ligne()
	var ecart := Vector2(dos.x - ligne.x, dos.z - ligne.z).length()
	if ecart < 2.2 and dos.y > -4.5 and dos.y < 0.5:
		barque.frolement_ligne((1.0 - ecart / 2.2) * 0.9)
	# Curiosité : Nessie regarde la barque quand elle est proche.
	nessie.corps.regard = barque.calum.global_position + Vector3(0, 0.9, 0) if nessie.global_position.distance_to(barque.global_position) < 22.0 else Vector3.INF


func _process(delta: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var dessous := camera.sous_eau if camera.current else c.global_position.y < Vagues.hauteur(c.global_position.x, c.global_position.z)
	ambiance.suivre(dessous, maxf(0.0, -c.global_position.y), delta)
