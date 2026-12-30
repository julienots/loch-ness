extends Node
## Même entrée que les pouces, même baie. Les essais n'écrivent jamais
## dans la pellicule du joueur, même en cas d'interruption.

const Etat := ChangementEtat.Etat
const TEST := "user://essai-ross-%s"
var d: Dores
var e: EquipageDores
var verifications := 0
var echecs := 0
var transitions: Array[ChangementEtat] = []
var photos: Array[ResultatPhoto] = []
var repliques: Array[String] = []
var observations: Array[Observation] = []
var piste := TEST % OS.get_process_id()
var declencheur := false
var vhf := false


func verifier(ok: bool, texte: String) -> void:
	verifications += 1
	if not ok:
		echecs += 1
		print("!! ECHEC Ross : ", texte)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] in ["relire", "tirage"]:
		var lu := AlbumRoss.new(args[1])
		var ok: bool = lu.photos.size() == 1 and lu.photos[0].id == "dores-isla-01" \
				and lu.photos[0].tete and lu.photos[0].qualite == ResultatPhoto.Qualite.PORTRAIT_NET
		if ok and args[0] == "tirage":
			var photo := Image.new()
			ok = photo.load_jpg_from_buffer(lu.photos[0].jpeg) == OK and photo.get_size() == Vector2i(384, 256)
			print("Relecture du tirage dans un nouveau processus : ", ok)
		get_tree().quit(0 if ok else 1)
		return
	d = (load("res://scenes/dores.tscn") as PackedScene).instantiate()
	add_child(d)
	e = d.equipage as EquipageDores
	if e == null:
		print("!! ECHEC Ross : scène absente")
		get_tree().quit(1)
		return
	BusMonde.etat_equipage_change.connect(_transition)
	BusMonde.photo_prise.connect(func(r: ResultatPhoto) -> void: photos.append(r))
	BusMonde.replique_dite.connect(func(qui: String, texte: String, _p: Vector3) -> void:
		repliques.append(qui + " " + texte))
	BusMonde.observation_creee.connect(func(o: Observation) -> void: observations.append(o))
	await get_tree().physics_frame
	await _defiler("fantome")
	verifier(transitions.is_empty() and observations.is_empty(), "Fantôme reste en routine")
	verifier(photos.is_empty() and not declencheur and repliques.is_empty(), "Fantôme reste invisible")
	await _defiler("est_ouest")
	verifier(photos.is_empty(), "pas de portrait en suivant une vague")
	verifier(e.memoire.etat == Etat.FOUILLE, "la fouille continue quand Nessie respire à l'ouest")
	verifier(d.nessie.tete_a_l_air() and d.nessie.global_position.x < 0, "réapparition à l'ouest")
	verifier(d.barque.calum.regard.x > 8.0 and d.barque.isla.regard.x > 8.0, "regards vers l'est")
	var fin := Horloge.temps + 6.0
	while Horloge.temps < fin:
		await get_tree().physics_frame
	verifier(_passe(Etat.ABANDON) and e.memoire.etat == Etat.ROUTINE and e.memoire.indice == null,
			"abandon de la recherche puis retour au calme")
	await _defiler("vedette")
	verifier(_passe(Etat.POURSUITE), "poursuite sur contact confirmé")
	verifier(declencheur and vhf, "sons du déclencheur et de la VHF lancés")
	verifier(repliques.size() == 1 and repliques[0].begins_with("Calum · VHF"), "une réaction radio")
	verifier(photos.size() == 1 and e.album.photos.size() == 1, "une seule exposition")
	if photos.size() == 1:
		var photo := photos[0]
		print("Vedette · %.2f s, %.1f %% du corps, %s" % [photo.instant,
				photo.fraction_visible * 100.0, AlbumRoss.QUALITES[photo.qualite]])
		verifier(photo.qualite == ResultatPhoto.Qualite.PORTRAIT_NET and photo.tete_visible,
				"un vrai portrait de la tête émergée")
		verifier(photo.fraction_visible > 0.3 and photo.fraction_visible < 1.0, "visibilité partielle")
		verifier(not e.album.ajouter(photo, "doublon"), "une seconde émission ne duplique pas l'album")
		_persistance(photo)
		await _defiler("vedette", true)
		verifier(photos.is_empty() and not declencheur and e.album.photos.size() == 1,
				"pas de seconde exposition après reprise")
		_format_inconnu()
	await _optique()
	_nettoyer()
	print("Ross : %d verifications, %d ratees" % [verifications, echecs])
	get_tree().quit(1 if echecs else 0)


func _passe(etat: ChangementEtat.Etat) -> bool:
	return transitions.any(func(c: ChangementEtat) -> bool: return c.nouveau == etat)


func _transition(c: ChangementEtat) -> void:
	transitions.append(c)
	verifier(not c.motif.is_empty() and c.ancien != c.nouveau, "motif de chaque transition")
	print("  %.2f %s · %s · centre %s" % [c.instant, Etat.keys()[c.nouveau], c.motif, c.zone_centre])


func _defiler(nom: String, reprise := false) -> void:
	Horloge.remettre_a_zero()
	d.recommencer()
	e.ouvrir_album(piste if nom == "vedette" else "")
	e.reinitialiser()
	observations.clear()
	transitions.clear()
	repliques.clear()
	photos.clear()
	declencheur = false
	vhf = false
	print("Rejeu ", nom, " · reprise " if reprise else "")
	var r := Rejeu.charger("res://tests/trajectoires/" + nom + ".json")
	r.installer(d.nessie)
	var centre := Vector3.INF
	var rayon := 0.0
	var stable := true
	var penche := 0
	var est := 0
	var vu_est := 0
	var pilote_est := false
	var vus := 0
	var garde := 0
	while not r.fini and garde < 1800:
		await get_tree().physics_frame
		garde += 1
		for lecteur: Node in d.son.get_children():
			if lecteur is AudioStreamPlayer3D and lecteur.stream:
				var fichier: String = lecteur.stream.resource_path.get_file()
				declencheur = declencheur or fichier == "declencheur.ogg"
				vhf = vhf or fichier == "vhf_ouverture.ogg"
		if d.barque.calum.posture == Marionnette.Posture.PENCHE:
			penche += 1
		if d.barque.isla.posture == Marionnette.Posture.APPAREIL and d.barque.isla.regarde_le_point():
			vus += 1
		if nom == "est_ouest" and e.memoire.etat == Etat.FOUILLE and Horloge.temps >= 8.0:
			if centre == Vector3.INF:
				centre = e.memoire.indice.centre
				rayon = e.memoire.rayon()
			stable = stable and centre.is_equal_approx(e.memoire.indice.centre)
			pilote_est = pilote_est or d.barque.moteur
			if centre.x > 8.0 and d.barque.calum.regard.x > 8.0:
				est += 1
				if d.barque.calum.direction_regard().x > 0.0:
					vu_est += 1
	verifier(r.fini, "trajectoire terminée " + nom)
	if nom == "est_ouest":
		var frappe := observations.any(func(o: Observation) -> bool:
			return o.type_indice == Indice.Type.FRAPPE_QUEUE and o.centre.x > 8)
		verifier(frappe, "frappe entendue à l'est")
		verifier(stable and e.memoire.rayon() > rayon, "centre figé et incertitude croissante")
		verifier(penche >= 60 and est > 600 and vu_est > 420, "Calum se penche puis inspecte l'est")
		verifier(pilote_est, "le pilote inspecte la zone")
		print("Farceur · %.2f s penché, %.2f s de fouille à l'est, rayon %.1f → %.1f m" % [
				penche / 60.0, est / 60.0, rayon, e.memoire.rayon()])
	if nom == "vedette" and not reprise:
		verifier(vus >= 60, "Isla stabilise le viseur avant la photo")


func _persistance(photo: ResultatPhoto) -> void:
	var chemin := "res://tests/equipage/essais.tscn"
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), chemin, "--", "relire", piste])
	verifier(code == 0, "le fichier est relu dans un autre processus Godot")
	var f := FileAccess.open(piste, FileAccess.WRITE)
	f.store_string("écriture interrompue")
	f.close()
	var autre := AlbumRoss.new(piste)
	verifier(autre.photos.size() == 1 and autre.message.contains("secours"), "récupération du secours")
	verifier(not autre.ajouter(photo, "doublon"), "idempotence après récupération")
	verifier(autre.enregistrer() and FileAccess.file_exists(piste + ".abime"), "réparation non destructive")


func _nettoyer() -> void:
	for suffixe in ["", ".bak", ".abime", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(piste + suffixe):
			DirAccess.remove_absolute(piste + suffixe)


func _format_inconnu() -> void:
	var futur := var_to_bytes({"version": AlbumRoss.VERSION + 1, "photos": []})
	var f := FileAccess.open(piste, FileAccess.WRITE)
	f.store_32(hash(futur))
	f.store_buffer(futur)
	f.close()
	var original := FileAccess.get_file_as_bytes(piste)
	var album := AlbumRoss.new(piste)
	verifier(not album.enregistrer() and album.message.contains("récente")
			and original == FileAccess.get_file_as_bytes(piste), "format plus récent préservé")
	verifier(AlbumRoss.new(piste + ".bak").photos.size() == 1, "secours intact")


func _optique() -> void:
	var capteurs := CapteursRoss.new(d)
	var isla := d.barque.isla
	e.set_physics_process(false)
	isla.posture = Marionnette.Posture.APPAREIL
	isla.regard = isla.position_oeil() + isla.direction_regard().slide(Vector3.UP).normalized() * 18.0
	for i in 60:
		await get_tree().physics_frame
	var origine := isla.position_oeil()
	# Cibles de test à hauteur d'œil après avoir relevé le viseur.
	var axe := isla.direction_regard().slide(Vector3.UP).normalized()
	var droite := axe.cross(Vector3.UP)
	var corps := EtatCorps.new()
	var tete := EtatCorps.PointCorps.new()
	tete.position = origine + axe * 14.0
	tete.nom = &"tete"
	tete.poids = 0.5
	tete.rayon = 0.25
	tete.hors_eau = 0.5
	corps.points.append(tete)
	var plein := capteurs.examiner(corps, isla, true)
	verifier(plein.tete and is_equal_approx(plein.fraction, 0.5), "champ dégagé, propre coque exclue")
	var soleil := d.conditions.direction_soleil
	d.conditions.direction_soleil = -plein.axe
	verifier(capteurs.qualite(plein) == ResultatPhoto.Qualite.SILHOUETTE, "contre-jour")
	d.conditions.direction_soleil = soleil
	var pluie := d.conditions.pluie
	d.conditions.pluie = 1.0
	verifier(capteurs.qualite(plein) == ResultatPhoto.Qualite.SILHOUETTE, "sous-exposition sous la pluie")
	d.conditions.pluie = pluie
	corps.vitesse = droite * 12.0
	var flou := capteurs.examiner(corps, isla, true)
	verifier(flou.vitesse_angulaire > 0.48 and capteurs.qualite(flou) == ResultatPhoto.Qualite.SILHOUETTE,
			"mouvement transversal rapide")
	corps.vitesse = Vector3.ZERO
	tete.position += droite * 8.0
	verifier(capteurs.examiner(corps, isla, false).observation != null and
			capteurs.examiner(corps, isla, true).fraction == 0.0, "aperçu à l'œil, hors du viseur")
	tete.position = origine + axe * 14.0
	tete.hors_eau = 0.125
	var partiel := capteurs.examiner(corps, isla, true)
	verifier(not partiel.tete and is_equal_approx(partiel.fraction, 0.125), "seul le quart émergé compte")
	tete.hors_eau = -0.5
	verifier(capteurs.examiner(corps, isla, false).observation == null, "immersion")
	tete.hors_eau = 0.5
	tete.position = origine - axe * 10
	verifier(capteurs.examiner(corps, isla, false).observation == null, "derrière le témoin")
	tete.position = origine + axe * 30
	var avant := d.conditions.portee_visuelle
	d.conditions.portee_visuelle = 20
	verifier(capteurs.examiner(corps, isla, false).observation == null, "brume")
	d.conditions.portee_visuelle = avant
	verifier(capteurs.examiner(corps, isla, false).observation != null, "éclaircie")
	var obstacle := StaticBody3D.new()
	obstacle.collision_layer = Couches.FEUILLAGE
	var volume := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.65, 3.0, 0.65)
	volume.shape = boite
	obstacle.add_child(volume)
	d.add_child(obstacle)
	obstacle.global_position = origine + axe * 6
	await get_tree().physics_frame
	await get_tree().physics_frame
	var cache := capteurs.examiner(corps, isla, true)
	verifier(not cache.tete and capteurs.qualite(cache) == ResultatPhoto.Qualite.EAU_VIDE, "obstacle opaque")
	var dos := EtatCorps.PointCorps.new()
	dos.position = tete.position + droite * 5.0
	dos.nom = &"dos"
	dos.poids = 0.5
	dos.rayon = 0.4
	dos.hors_eau = 0.8
	corps.points.append(dos)
	var sans_tete := capteurs.examiner(corps, isla, true)
	verifier(not sans_tete.tete and is_equal_approx(sans_tete.fraction, 0.5)
			and capteurs.qualite(sans_tete) == ResultatPhoto.Qualite.SILHOUETTE, "tête cachée, dos visible")
	obstacle.queue_free()
	var ras := origine + axe * 25.0
	ras.y = 0.32
	var distance := origine.distance_to(ras)
	verifier(capteurs._entre_les_vagues(origine, ras, distance), "au-dessus du clapot")
	Vagues.ajouter_anneau(ras, 1.0)
	for i in 21:
		await get_tree().physics_frame
	verifier(not capteurs._entre_les_vagues(origine, ras, distance), "crête interposée")
