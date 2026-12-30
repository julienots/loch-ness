extends Node
## Rejoue les trois parties en passant par les commandes tactiles réelles
## (réglages par défaut). Le banc sans rendu utilise directement Rejeu.
## --disable-render-loop permet de rendre les images clés sur GPU logiciel.
## Le dossier facultatif après -- reçoit les captures.

var dossier := ""
var prises := 0
var echecs := 0
var partie: Node
var e: EquipageDores


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		dossier = args[0]
		DirAccess.make_dir_recursive_absolute(dossier)
	BusMonde.photo_prise.connect(func(_r: ResultatPhoto) -> void: prises += 1)
	partie = (load("res://scenes/principal.tscn") as PackedScene).instantiate()
	add_child(partie)
	e = partie.dores.equipage
	await attendre(3.0)
	verifier(prises == 0 and e.memoire.etat == ChangementEtat.Etat.ROUTINE, "titre au repos")
	await montrer("titre")
	await jouer("fantome", 6.0)
	await jouer("est_ouest", 10.0)
	await jouer("vedette", 4.25)
	verifier(prises == 1, "une photo sur les trois parties")
	get_tree().quit(1 if echecs else 0)


func verifier(ok: bool, texte: String) -> void:
	print("OK " if ok else "ECHEC ", texte)
	if not ok:
		echecs += 1


func attendre(secondes: float) -> void:
	for i in roundi(secondes * 60.0):
		await get_tree().physics_frame


func montrer(nom: String) -> void:
	await get_tree().process_frame
	RenderingServer.force_draw()
	if not dossier.is_empty():
		var image := get_viewport().get_texture().get_image()
		image.save_png(dossier.path_join(nom + ".png"))


func toucher(index: int, p: Vector2, appui: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = p
	ev.pressed = appui
	partie.commandes.gerer(ev)


func gestes(segment: Dictionary) -> void:
	var ui: CommandesTactiles = partie.commandes
	for i in 3:
		toucher(i, Vector2.ZERO, false)
	var gauche := ui.size * Vector2(0.18, 0.72)
	var direction: Array = segment.get("direction", [0.0, 0.0])
	toucher(0, gauche, true)
	var glisse := InputEventScreenDrag.new()
	glisse.index = 0
	glisse.position = gauche + Vector2(direction[0], -direction[1]) * 58.0 * ui.dp()
	ui.gerer(glisse)
	var vertical := float(segment.get("vertical", 0.0))
	if vertical != 0.0:
		toucher(1, ui.centre("vertical") + Vector2.UP * vertical * ui.demi_vertical() * 0.75, true)
	if segment.get("queue", false):
		toucher(2, ui.centre("queue"), true)


func jouer(nom: String, instant: float) -> void:
	print("Partie : ", nom)
	partie._lancer_ouverture()
	await attendre(2.7)
	var r := Rejeu.charger("res://tests/trajectoires/" + nom + ".json")
	partie.dores.nessie.placer(r.depart, r.cap)
	gestes(r.segments[0])
	verifier(partie.dores.camera.active, "prise en main au premier appui")
	var tirage := ""
	if nom == "vedette" and not dossier.is_empty():
		tirage = dossier.path_join("tirage-%d.album" % OS.get_process_id())
		print("Pellicule d’essai : ", tirage)
	e.ouvrir_album(tirage)
	var image_prise := false
	var reflet_vu := false
	var vu := false
	var debut := Horloge.temps
	var index := 0
	var fin := float(r.segments[0].duree)
	while Horloge.temps - debut < r.duree():
		await get_tree().physics_frame
		var t := Horloge.temps - debut
		if t >= fin - 0.0001 and index + 1 < r.segments.size():
			index += 1
			gestes(r.segments[index])
			fin += float(r.segments[index].duree)
		if nom == "vedette" and not reflet_vu and e.get_node("Reflet").visible and e._pose >= 0.7:
			reflet_vu = true
			await montrer("viseur")
		if prises > 0 and not image_prise:
			image_prise = true
			await montrer("declenchement")
		if t >= instant and not vu:
			vu = true
			await montrer(nom)
			if nom == "vedette":
				verifier(partie.hud._sous_titre.text.contains("Calum · VHF"), "sous-titre radio dans le HUD")
				verifier(not e.album.photos.is_empty() and not e.album.photos[0].jpeg.is_empty(),
						"tirage de la caméra d'Isla")
				if not e.album.photos.is_empty() and not dossier.is_empty():
					var f := FileAccess.open(dossier.path_join("isla.jpg"), FileAccess.WRITE)
					f.store_buffer(e.album.photos[0].jpeg)
	partie.commandes.liberer()
	if nom == "fantome":
		verifier(e.memoire.etat == ChangementEtat.Etat.ROUTINE and prises == 0, "passage silencieux")
	if nom == "est_ouest":
		await montrer("respiration_ouest")
		verifier(e.memoire.etat == ChangementEtat.Etat.FOUILLE and e.memoire.indice.centre.x > 8.0
				and partie.dores.nessie.tete_a_l_air() and partie.dores.nessie.global_position.x < 0,
				"recherche à l'est à la fin de la traversée")
	if nom == "vedette":
		verifier(reflet_vu, "reflet pendant la mise au point")
		partie.suspendre()
		var volet := (load("res://scenes/souvenirs/album.tscn") as PackedScene).instantiate()
		partie.menus.add_child(volet)
		var album := AlbumRoss.new(tirage) if tirage else e.album
		verifier(album.photos.size() == 1 and not album.photos[0].jpeg.is_empty(), "tirage conservé")
		volet.ouvrir(album)
		await get_tree().process_frame
		await get_tree().process_frame
		await montrer("album")
		volet.queue_free()
		partie._reprendre()
	partie._aller_titre()
	await attendre(0.5)
