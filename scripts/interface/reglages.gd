extends Node
## Options du joueur et qualité d'image. Ne touche jamais aux règles du jeu.

signal change

const CHEMIN := "user://options.cfg"
enum Qualite { AUTO, ECONOMIE, EQUILIBRE, QUALITE }

const DEFAUTS := {
	"qualite": Qualite.AUTO,
	"images_60": false,
	"volume_musique": 0.7,
	"volume_voix": 0.9,
	"volume_effets": 0.9,
	"mains_inversees": false,
	"vertical_inverse": false,
	"vertical_par_appuis": false,
	"bouton_pointe": false,
	"taille_boutons": 1.0,
	"opacite_boutons": 0.55,
	"taille_texte": 1.0,
	"sensibilite_vue": 1.0,
	"recentrage": 0.6,
	"vibrations": true,
	"secousses": true,
	"balancement": true,
	"assistance_souffle": true,
	"mesures": false,
	"decalages": {},
}

var valeurs: Dictionary = DEFAUTS.duplicate(true)
## Niveau réellement appliqué : 0 économie, 1 équilibre, 2 qualité.
var niveau: int = 1
var soleil: DirectionalLight3D

var _depasse: float = 0.0
var _calme: float = 0.0
var _moyenne: float = 1.0 / 30.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	charger()
	get_viewport().size_changed.connect(_appliquer_niveau)
	appliquer()


func lire(cle: String) -> Variant:
	return valeurs.get(cle, DEFAUTS[cle])


func ecrire(cle: String, valeur: Variant) -> void:
	valeurs[cle] = valeur
	appliquer()
	enregistrer()


func charger() -> void:
	var f := ConfigFile.new()
	if f.load(CHEMIN) != OK:
		return
	for cle: String in DEFAUTS:
		var v: Variant = f.get_value("options", cle, DEFAUTS[cle])
		if typeof(v) == typeof(DEFAUTS[cle]):
			valeurs[cle] = v


func enregistrer() -> void:
	var f := ConfigFile.new()
	for cle: String in valeurs:
		f.set_value("options", cle, valeurs[cle])
	f.save(CHEMIN)


func appliquer() -> void:
	for paire: Array in [["Musique", "volume_musique"], ["Voix", "volume_voix"], ["Effets", "volume_effets"]]:
		var i := AudioServer.get_bus_index(paire[0])
		if i >= 0:
			var v: float = lire(paire[1])
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
			AudioServer.set_bus_mute(i, v < 0.01)
	Engine.max_fps = 60 if lire("images_60") else 30
	match int(lire("qualite")):
		Qualite.ECONOMIE: niveau = 0
		Qualite.EQUILIBRE: niveau = 1
		Qualite.QUALITE: niveau = 2
		_: niveau = clampi(niveau, 0, 2)
	_appliquer_niveau()
	change.emit()


func _appliquer_niveau() -> void:
	var vp := get_viewport()
	var court := float(mini(DisplayServer.window_get_size().x, DisplayServer.window_get_size().y))
	var vise: float = [560.0, 720.0, 900.0][niveau]
	vp.scaling_3d_scale = clampf(vise / maxf(court, 1.0), 0.4, 1.0)
	vp.msaa_3d = Viewport.MSAA_2X if niveau >= 1 else Viewport.MSAA_DISABLED
	vp.mesh_lod_threshold = [3.0, 1.5, 1.0][niveau]
	if is_instance_valid(soleil):
		soleil.shadow_enabled = niveau >= 1
		soleil.directional_shadow_max_distance = [30.0, 55.0, 90.0][niveau]


func _process(delta: float) -> void:
	if int(lire("qualite")) != Qualite.AUTO or get_tree().paused or delta > 0.25:
		return
	# Baisse après 4 s de dépassement confirmé, remonte après 25 s de calme :
	# deux seuils éloignés pour ne jamais osciller.
	var budget := 1.0 / float(maxi(Engine.max_fps, 1))
	_moyenne = lerpf(_moyenne, delta, 0.05)
	_depasse = _depasse + delta if _moyenne > budget * 1.12 else 0.0
	_calme = _calme + delta if _moyenne < budget * 1.03 else 0.0
	if _depasse > 4.0 and niveau > 0:
		niveau -= 1
		_depasse = 0.0
		_calme = -35.0
		_appliquer_niveau()
		change.emit()
	elif _calme > 25.0 and niveau < 2:
		niveau += 1
		_calme = 0.0
		_appliquer_niveau()
		change.emit()


func vibrer(ms: int, force: float = 0.5) -> void:
	if lire("vibrations"):
		Input.vibrate_handheld(ms, clampf(force, 0.05, 1.0))
