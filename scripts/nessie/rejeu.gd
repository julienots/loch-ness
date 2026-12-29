class_name Rejeu
extends RefCounted
## Rejoue une trajectoire enregistrée à la place du pouce.
##
##   var r := Rejeu.charger("res://tests/trajectoires/est_ouest.json")
##   r.installer(dores.nessie)
##   while not r.fini: await get_tree().physics_frame
##
## Format : depart [x, y, z], cap en degrés (0 = nord, 90 = est), puis des
## segments. Le cap de caméra reste celui du départ : l'essai ne dépend donc
## d'aucun réglage de vue. Les champs absents valent zéro.

var nom: String
var depart: Vector3
var cap: float
var segments: Array = []
var fini: bool = false
var temps: float = 0.0

var _i: int = 0
var _dans: float = 0.0
var _neuf: bool = true


static func charger(chemin: String) -> Rejeu:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not d is Dictionary:
		push_error("Trajectoire illisible : " + chemin)
		return null
	var r := Rejeu.new()
	r.nom = d["nom"]
	r.depart = Vector3(d["depart"][0], d["depart"][1], d["depart"][2])
	r.cap = deg_to_rad(d["cap"])
	r.segments = d["segments"]
	return r


func duree() -> float:
	var t := 0.0
	for s: Dictionary in segments:
		t += float(s["duree"])
	return t


func installer(n: Nessie) -> void:
	_i = 0
	_dans = 0.0
	_neuf = true
	fini = false
	temps = 0.0
	n.placer(depart, cap)
	n.source = lire


func lire(e: EntreesNage) -> void:
	e.vider()
	e.cap_camera = cap
	if _i >= segments.size():
		fini = true
		return
	var s: Dictionary = segments[_i]
	var d: Array = s.get("direction", [0.0, 0.0])
	e.direction = Vector2(d[0], d[1])
	e.vertical = float(s.get("vertical", 0.0))
	e.pointe = bool(s.get("pointe", false))
	if _neuf:
		e.queue = bool(s.get("queue", false))
		e.gronder = bool(s.get("gronder", false))
		e.inspirer = bool(s.get("inspirer", false))
		_neuf = false
	var pas := 1.0 / Engine.physics_ticks_per_second
	temps += pas
	_dans += pas
	if _dans >= float(s["duree"]) - pas * 0.5:
		_i += 1
		_dans = 0.0
		_neuf = true
