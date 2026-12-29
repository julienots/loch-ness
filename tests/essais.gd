extends Node
## Essais automatiques sans rendu.
## godot --headless --path . --fixed-fps 60 res://tests/essais.tscn
## Chaque essai repart d'un état propre et conduit Nessie par les mêmes
## EntreesNage que le tactile.

var dores: Dores
var n: Nessie
var ordre := EntreesNage.new()
var reussis := 0
var rates: PackedStringArray = []
var indices: Array[Indice] = []
var journal: PackedStringArray = []


func _ready() -> void:
	dores = (load("res://scenes/dores.tscn") as PackedScene).instantiate()
	add_child(dores)
	n = dores.nessie
	BusMonde.indice_emis.connect(func(i: Indice) -> void: indices.append(i))
	await get_tree().physics_frame
	var seuls := OS.get_cmdline_user_args()
	for m in get_method_list():
		var nom: String = m["name"]
		if nom.begins_with("essai_") and (seuls.is_empty() or nom in seuls):
			_propre()
			var avant := rates.size()
			await call(nom)
			print("%s  %s" % ["OK   " if rates.size() == avant else "ECHEC", nom.trim_prefix("essai_")])
			for l in journal:
				print("       ", l)
			journal.clear()
	print("\n%d verifications reussies, %d ratees" % [reussis, rates.size()])
	for r in rates:
		print("  - ", r)
	get_tree().quit(1 if rates.size() else 0)


func _propre() -> void:
	ordre = EntreesNage.new()
	n.source = func(e: EntreesNage) -> void:
		e.direction = ordre.direction
		e.vertical = ordre.vertical
		e.pointe = ordre.pointe
		e.cap_camera = ordre.cap_camera
		e.queue = ordre.queue
		e.gronder = ordre.gronder
		e.inspirer = ordre.inspirer
		ordre.queue = false
		ordre.gronder = false
		ordre.inspirer = false
	Reglages.valeurs = Reglages.DEFAUTS.duplicate(true)
	Horloge.remettre_a_zero()
	Vagues.effacer_anneaux()
	dores.recommencer()
	indices.clear()


func vrai(c: bool, quoi: String) -> void:
	if c:
		reussis += 1
	else:
		rates.append(quoi)
		journal.append("rate : " + quoi)


func note(t: String) -> void:
	journal.append(t)


func passer(s: float) -> void:
	for i in int(round(s * 60.0)):
		await get_tree().physics_frame


func au_large(p := Vector3(-70, -8, 10), cap := 0.0) -> void:
	n.placer(p, cap)
	ordre.cap_camera = cap
	await passer(0.1)


func nom_point(nom: StringName) -> EtatCorps.PointCorps:
	for p in n.etat_corps().points:
		if p.nom == nom:
			return p
	return null


# --- Nage --------------------------------------------------------------------

func essai_vitesses() -> void:
	await au_large(Vector3(-40, -10, 130), deg_to_rad(-60))
	ordre.direction = Vector2(0, 0.45)
	await passer(5)
	note("glisse %.2f m/s" % n.vitesse_avant)
	vrai(absf(n.vitesse_avant - 2.0) < 0.15, "glisse a 2 m/s")
	await au_large(Vector3(-40, -10, 130), deg_to_rad(-60))
	ordre.direction = Vector2(0, 0.94)
	await passer(5)
	note("croisiere %.2f m/s" % n.vitesse_avant)
	vrai(absf(n.vitesse_avant - 6.0) < 0.3, "croisiere a 6 m/s")
	await au_large(Vector3(60, -8, 0), deg_to_rad(-120))
	ordre.direction = Vector2(0, 1.0)
	var debut := -1.0
	var fin := -1.0
	var maxi := 0.0
	for i in 480:
		await get_tree().physics_frame
		maxi = maxf(maxi, n.vitesse_avant)
		if n.en_pointe and debut < 0.0: debut = Horloge.temps
		if debut >= 0.0 and not n.en_pointe and fin < 0.0: fin = Horloge.temps
	note("pointe %.1f m/s pendant %.2f s" % [maxi, fin - debut])
	vrai(maxi > 11.5 and maxi < 12.5, "pointe a 12 m/s")
	vrai(absf(fin - debut - 3.0) < 0.2, "pointe de 3 s")
	vrai(not n.en_pointe, "la butee tenue ne relance pas une pointe")


func essai_reponse_immediate() -> void:
	await au_large()
	await passer(1)
	var av := n.corps.position_tete()
	var cap0 := n.cap
	ordre.direction = Vector2(1, 0.2)
	await passer(0.1)
	var d := n.corps.position_tete() - av
	note("tete deplacee de %.1f cm en 100 ms, corps tourne de %.1f deg" % [d.length() * 100.0, rad_to_deg(n.cap - cap0)])
	vrai(d.length() > 0.10, "la tete reagit en moins de 100 ms")
	vrai(d.length() < 0.95, "sans coup de fouet")
	await passer(1.2)
	vrai(n.cap - cap0 > 0.7, "le corps suit ensuite")


func essai_profondeur_stable() -> void:
	await au_large(Vector3(-70, -6, 10))
	ordre.vertical = -1
	await passer(1.5)
	ordre.vertical = 0
	await passer(1.2)
	var y := n.global_position.y
	await passer(4)
	note("derive verticale %.3f m en 4 s" % absf(n.global_position.y - y))
	vrai(y < -7.5, "descend")
	vrai(absf(n.global_position.y - y) < 0.05, "profondeur stable au relachement")


func essai_narines_puis_cou() -> void:
	await au_large(Vector3(-70, -4, 10))
	ordre.vertical = 1
	while n.emergence == EtatCorps.Emergence.IMMERGE and Horloge.temps < 8.0:
		await get_tree().physics_frame
	ordre.vertical = 0
	await passer(3)
	vrai(n.emergence == EtatCorps.Emergence.NARINES, "premier cran : narines")
	var bas := INF
	var haut := -INF
	var dos := -INF
	var respire := 0
	for i in 240:
		await get_tree().physics_frame
		var h := nom_point(&"tete").hors_eau
		bas = minf(bas, h)
		haut = maxf(haut, h)
		dos = maxf(dos, maxf(nom_point(&"dos_avant").hors_eau, nom_point(&"cou_bas").hors_eau))
		respire += int(n.tete_a_l_air())
	note("sommet de tete entre %.2f et %.2f m, dos au plus haut a %.2f m" % [bas, haut, dos])
	vrai(bas > 0.03 and haut < 0.75, "seule la tete depasse")
	vrai(dos < 0.0, "le corps reste cache")
	vrai(respire > 230, "respire sans interruption")
	vrai(n.etat_corps().fraction_emergee() < 0.30, "petite fraction emergee")
	ordre.vertical = 1
	await passer(3)
	vrai(n.emergence == EtatCorps.Emergence.COU, "maintien : cou deploye")
	var t := nom_point(&"tete").hors_eau
	note("cou deploye : tete a %.2f m" % t)
	vrai(t > 2.2 and t < 4.5, "tete haute")
	ordre.vertical = -1
	await passer(3.5)
	vrai(n.emergence == EtatCorps.Emergence.IMMERGE and n.global_position.y < -4.0, "replonge")


func essai_vaguelettes() -> void:
	## Au ras de l'eau, ni souffle ni bascule de camera en rafale.
	await au_large(Vector3(-70, -4, 10))
	var souffles := [0]
	var f := func(_p: Vector3) -> void: souffles[0] += 1
	n.souffle_expire.connect(f)
	ordre.vertical = 1
	while n.emergence == EtatCorps.Emergence.IMMERGE and Horloge.temps < 8.0:
		await get_tree().physics_frame
	ordre.vertical = 0
	var bascules := 0
	var etat := dores.camera.sous_eau
	var mini := INF
	for i in 900:
		await get_tree().physics_frame
		if dores.camera.sous_eau != etat:
			bascules += 1
			etat = dores.camera.sous_eau
		var c := dores.camera.global_position
		mini = minf(mini, absf(c.y - Vagues.hauteur(c.x, c.z)))
	n.souffle_expire.disconnect(f)
	note("%d souffle, %d bascule de camera en 15 s, objectif a %.2f m de l'eau au plus pres" % [souffles[0], bascules, mini])
	vrai(souffles[0] == 1, "un seul souffle")
	vrai(bascules <= 1, "une bascule au plus")
	vrai(mini > 0.12, "la camera ne chevauche jamais la surface")


func essai_souffle() -> void:
	await au_large(Vector3(-70, -8, 10))
	n.air = 0.05
	ordre.direction = Vector2(0, 0.3)
	var t := Horloge.temps
	while not n.tete_a_l_air() and Horloge.temps < t + 25.0:
		await get_tree().physics_frame
	note("remontee assistee en %.1f s" % (Horloge.temps - t))
	vrai(n.tete_a_l_air(), "remonte seule faute d'air")
	await passer(3)
	vrai(n.air >= 0.99, "se remplit a l'air")
	ordre.inspirer = true
	await passer(0.2)
	vrai(n.air > 1.3, "inspiration profonde")


func essai_queue_souleve_la_barque() -> void:
	n.placer(Vector3(-1.5, -1.9, -4), deg_to_rad(-90))
	ordre.cap_camera = n.cap
	await passer(1)
	var b := dores.barque
	var y0 := b.global_position.y
	var maxi := 0.0
	ordre.queue = true
	for i in 240:
		await get_tree().physics_frame
		maxi = maxf(maxi, absf(b.rotation.z) + absf(b.rotation.x) + absf(b.global_position.y - y0))
	var vus := indices.filter(func(i: Indice) -> bool: return i.type == Indice.Type.FRAPPE_QUEUE)
	note("mouvement de coque %.2f, %d indice de frappe" % [maxi, vus.size()])
	vrai(maxi > 0.18, "la barque tangue")
	vrai(vus.size() == 1, "un seul indice par frappe")
	vrai(n.queue_prete(), "queue de nouveau prete")


func essai_passer_sous_la_barque() -> void:
	## Partie fantôme, côté corps : traverser sous la coque sans la heurter.
	var b := dores.barque.global_position
	n.placer(b + Vector3(-16, -4.2, 0), deg_to_rad(90))
	ordre.cap_camera = n.cap
	ordre.direction = Vector2(0, 0.5)
	var emerge := 0.0
	var ombre := false
	for i in 900:
		await get_tree().physics_frame
		emerge = maxf(emerge, n.etat_corps().fraction_emergee())
		var d := n.global_position - dores.barque.global_position
		if Vector2(d.x, d.z).length() < 1.2:
			ombre = true
	var brusques := indices.filter(func(i: Indice) -> bool: return i.intensite > 0.12)
	note("x final %.1f, emerge au plus %.2f, indices marques %d" % [n.global_position.x, emerge, brusques.size()])
	vrai(ombre and n.global_position.x > b.x + 8.0, "traverse sous la coque")
	vrai(emerge == 0.0, "jamais visible")
	vrai(brusques.is_empty(), "aucun indice marque en glisse")


func essai_respirer_derriere_le_rocher() -> void:
	## Depuis la barque, la pointe masque la tete d'un Nessie qui respire.
	n.placer(Vector3(92, -3.2, 122), deg_to_rad(180))
	ordre.cap_camera = n.cap
	ordre.vertical = 1
	for i in 600:
		await get_tree().physics_frame
		if n.emergence == EtatCorps.Emergence.NARINES:
			break
	ordre.vertical = 0
	await passer(2)
	var q := PhysicsRayQueryParameters3D.create(dores.barque.calum.position_oeil(), n.corps.position_tete(), Couches.TERRAIN | Couches.DECOR)
	var r := n.get_world_3d().direct_space_state.intersect_ray(q)
	vrai(n.tete_a_l_air(), "respire")
	vrai(not r.is_empty(), "ligne de vue coupee par la pointe")


func essai_sillage() -> void:
	await au_large(Vector3(60, -2.1, 30), deg_to_rad(-90))
	ordre.direction = Vector2(0, 0.94)
	await passer(4)
	var s := indices.filter(func(i: Indice) -> bool: return i.type == Indice.Type.SILLAGE)
	vrai(s.size() >= 4, "sillage emis pres de la surface")
	if s.size():
		var i: Indice = s[-1]
		var o := i.origine
		note("sillage : intensite %.2f, duree %.1f s" % [i.intensite, i.duree])
		vrai(i.duree >= 4.0 and i.duree <= 8.0, "duree de 4 a 8 s")
		await passer(1)
		vrai(o == i.origine, "l'indice ne suit pas le joueur")
	indices.clear()
	n.placer(Vector3(60, -9, 30), deg_to_rad(-90))
	await passer(3)
	vrai(indices.filter(func(i: Indice) -> bool: return i.type == Indice.Type.SILLAGE).is_empty(), "aucun sillage au fond")


# --- Obstacles ---------------------------------------------------------------

func essai_choc_et_degagement() -> void:
	## Fonce dans la pointe, puis se degage avec le pouce en arriere.
	n.placer(Vector3(40, -4, 66), deg_to_rad(115))
	ordre.cap_camera = n.cap
	ordre.direction = Vector2(0, 0.94)
	await passer(8)
	var p := n.global_position
	vrai(p.y > Relief.hauteur(p.x, p.z), "ne traverse pas le relief")
	ordre.direction = Vector2(0, -0.94)
	await passer(8)
	note("degage de %.1f m" % n.global_position.distance_to(p))
	vrai(n.global_position.distance_to(p) > 5.0, "se degage en moins de 8 s")


func essai_errance() -> void:
	## Pilote aleatoire : jamais sous le sol, jamais fige, jamais hors baie.
	var r := RandomNumberGenerator.new()
	r.seed = 42
	var sous_sol := 0
	var fige := 0.0
	var pire := 0.0
	n.placer(Vector3(-20, -6, 30), 0.0)
	for k in 90:
		ordre.cap_camera = r.randf_range(-PI, PI)
		ordre.direction = Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.4, 1.0)
		ordre.vertical = [-1.0, 0.0, 0.0, 1.0][r.randi() % 4]
		ordre.queue = r.randf() < 0.2
		var a := n.global_position
		for i in 120:
			await get_tree().physics_frame
			var p := n.global_position
			if p.y < Relief.hauteur(p.x, p.z) - 0.2:
				sous_sol += 1
			if not is_finite(p.x + p.y + p.z):
				vrai(false, "position finie")
				return
		fige = fige + 2.0 if n.global_position.distance_to(a) < 0.4 else 0.0
		pire = maxf(pire, fige)
	note("180 s d'errance, blocage le plus long %.0f s, x %.0f z %.0f" % [pire, n.global_position.x, n.global_position.z])
	vrai(sous_sol == 0, "jamais sous le sol")
	vrai(pire < 10.0, "jamais bloque 10 s")
	vrai(absf(n.global_position.x) < 236 and absf(n.global_position.z) < 236, "reste dans la baie")


func essai_decor_complet() -> void:
	vrai(dores.eau.lampes.size() == 4, "quatre lampes se refletent sur l'eau")
	for nom: String in ["Terrain", "Auberge", "Ponton", "Voitures", "Canots", "Murets", "Reverberes"]:
		vrai(dores.has_node("Decor/" + nom), "decor present : " + nom)
	var arbres := 0
	var a_l_origine := 0
	for m: MultiMeshInstance3D in dores.find_children("*", "MultiMeshInstance3D", true, false):
		arbres += m.multimesh.instance_count
		if m.multimesh.instance_count > 1:
			a_l_origine += int(m.multimesh.get_instance_transform(0) == m.multimesh.get_instance_transform(1))
	note("%d objets semes" % arbres)
	vrai(arbres > 1500, "vegetation presente")
	if DisplayServer.get_name() == "headless":
		note("positions non lisibles sans rendu : relancer cet essai sous xvfb-run")
	else:
		vrai(a_l_origine == 0, "vegetation semee, pas empilee")


# --- Barque ------------------------------------------------------------------

func essai_barque_vire_sans_pivoter() -> void:
	var b := dores.barque
	b.aller_vers(b.global_position - b.avant() * 30.0 + Vector3(3, 0, 0), 1.0)
	var pire := 0.0
	var cap := b.cap
	for i in 1500:
		await get_tree().physics_frame
		pire = maxf(pire, absf(angle_difference(cap, b.cap)) * 60.0)
		cap = b.cap
		if i % 60 == 0:
			var p := b.global_position
			if Relief.hauteur(p.x, p.z) > -b.tirant_eau:
				vrai(false, "la barque reste a flot")
	note("lacet maximal %.2f rad/s" % pire)
	vrai(pire <= b.lacet_max + 0.02, "respecte son rayon de virage")
	b.arreter()


# --- Tactile -----------------------------------------------------------------

func _tactile() -> CommandesTactiles:
	var c := CommandesTactiles.new()
	add_child(c)
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.size = Vector2(1560, 720)
	c.nessie = n
	c.camera = dores.camera
	c.actives = true
	return c


func _doigt(c: CommandesTactiles, i: int, p: Vector2, on: bool, annule: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = on
	e.canceled = annule
	c.gerer(e)


func _glisse(c: CommandesTactiles, i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	c.gerer(e)


func essai_tactile_deux_pouces() -> void:
	var c := _tactile()
	var e := EntreesNage.new()
	_doigt(c, 3, Vector2(260, 520), true)
	_glisse(c, 3, Vector2(260, 420))
	var v := c.centre("vertical")
	_doigt(c, 7, v + Vector2(0, c.demi_vertical() * 0.8), true)
	c.lire(e)
	vrai(e.direction.y > 0.9 and e.vertical < -0.8, "nager et plonger ensemble")
	# Le doigt garde son geste meme en sortant du bouton.
	_glisse(c, 7, v + Vector2(-400, c.demi_vertical()))
	c.lire(e)
	vrai(e.vertical < -0.8, "le geste appartient au doigt")
	_doigt(c, 9, Vector2(300, 300), true)
	_glisse(c, 9, Vector2(300, 600))
	c.lire(e)
	vrai(e.direction.y > 0.9, "un troisieme doigt ne vole pas la nage")
	_doigt(c, 3, Vector2.ZERO, false)
	c.lire(e)
	vrai(e.direction == Vector2.ZERO and e.vertical < -0.8, "relacher l'un ne relache pas l'autre")
	_doigt(c, 7, Vector2.ZERO, false, true)
	c.lire(e)
	vrai(e.vertical == 0.0, "annulation systeme")
	c.queue_free()


func essai_tactile_interruption() -> void:
	var c := _tactile()
	var e := EntreesNage.new()
	_doigt(c, 0, Vector2(260, 520), true)
	_glisse(c, 0, Vector2(260, 400))
	_doigt(c, 1, c.centre("vertical") + Vector2(0, c.demi_vertical() * 0.8), true)
	c.liberer()
	c.lire(e)
	vrai(e.direction == Vector2.ZERO and e.vertical == 0.0, "interruption : tout est relache")
	_glisse(c, 0, Vector2(260, 300))
	c.lire(e)
	vrai(e.direction == Vector2.ZERO, "un doigt orphelin n'agit plus")
	c.queue_free()


func essai_souffle_garde_son_sens() -> void:
	## Appui a l'air, relachement sous l'eau : c'est toujours une inspiration.
	var c := _tactile()
	var e := EntreesNage.new()
	n.set("_tete_dehors", true)
	_doigt(c, 0, c.centre("souffle"), true)
	n.set("_tete_dehors", false)
	_doigt(c, 0, c.centre("souffle"), false)
	c.lire(e)
	vrai(e.inspirer and not e.gronder, "le sens du bouton est fige a l'appui")
	c.queue_free()


func essai_zones_tactiles() -> void:
	var c := _tactile()
	for inverse: bool in [false, true]:
		Reglages.valeurs["mains_inversees"] = inverse
		Reglages.valeurs["bouton_pointe"] = true
		for t: float in [1.0, 1.4]:
			Reglages.valeurs["taille_boutons"] = t
			var noms := ["vertical", "queue", "souffle", "pointe", "pause"]
			for a: String in noms:
				var p := c.centre(a)
				var ry := c.demi_vertical() if a == "vertical" else c.rayon(a)
				vrai(p.x - c.rayon(a) >= -1 and p.x + c.rayon(a) <= c.size.x + 1 and p.y - ry >= -1 and p.y + ry <= c.size.y + 1, "%s dans l'ecran (x%.1f)" % [a, t])
				vrai(c.rayon(a) * 2.0 / c.dp() >= 47.9, "%s d'au moins 48 dp" % a)
				vrai(c.call("_vise", p) == {"vertical": 2, "queue": 3, "souffle": 4, "pointe": 5, "pause": 6}[a], "%s repond en son centre (x%.1f, mains %s)" % [a, t, inverse])
	c.queue_free()


func essai_vue_par_glissement() -> void:
	var c := _tactile()
	var cap := dores.camera.cap
	_doigt(c, 0, Vector2(900, 200), true)
	_glisse(c, 0, Vector2(1100, 200))
	vrai(angle_difference(cap, dores.camera.cap) > 0.4, "glisser a droite tourne la vue")
	c.queue_free()


# --- Camera et reproductibilite ----------------------------------------------

func essai_camera_sans_demi_tour() -> void:
	## Nager vers la camera ne la retourne pas d'un coup.
	await au_large(Vector3(-40, -8, 60), 0.0)
	dores.camera.recaler()
	ordre.direction = Vector2(0, -0.94)
	var pire := 0.0
	var c := dores.camera.cap
	for i in 480:
		ordre.cap_camera = dores.camera.cap
		await get_tree().physics_frame
		pire = maxf(pire, absf(angle_difference(c, dores.camera.cap)) * 60.0)
		c = dores.camera.cap
	note("rotation automatique la plus vive %.2f rad/s" % pire)
	vrai(pire < 1.0, "aucun retournement brusque")


func essai_camera_hors_de_la_barque() -> void:
	## Tourner autour de la barque et en sortir : jamais d'objectif a bord.
	var dedans := 0
	for k in 12:
		var a := TAU * k / 12.0
		var b := dores.barque.global_position
		n.placer(b + Vector3(sin(a) * 6.5, -1.9, cos(a) * 6.5), a + PI)
		ordre.cap_camera = n.cap
		ordre.vertical = 1.0 if k % 2 else 0.0
		dores.camera.recaler()
		for i in 90:
			await get_tree().physics_frame
			var l := dores.barque.to_local(dores.camera.global_position)
			dedans += int(absf(l.x) < 1.1 and absf(l.z) < 3.0 and l.y > 0.0 and l.y < 2.0)
	note("images avec l'objectif a bord : %d sur 1080" % dedans)
	vrai(dedans == 0, "l'objectif n'entre jamais dans la barque")


func essai_rejeu_identique() -> void:
	var fins: Array[Vector3] = []
	var comptes: Array[int] = []
	for k in 2:
		_propre()
		n.placer(Vector3(30, -2.1, 40), deg_to_rad(90))
		ordre.cap_camera = n.cap
		for i in 720:
			ordre.direction = Vector2(sin(i * 0.013) * 0.6, 0.9)
			ordre.vertical = -1.0 if i % 240 > 180 else (1.0 if i % 240 < 60 else 0.0)
			if i == 300: ordre.queue = true
			await get_tree().physics_frame
		fins.append(n.global_position)
		comptes.append(indices.size())
	note("ecart %.4f m, indices %s" % [fins[0].distance_to(fins[1]), comptes])
	vrai(fins[0].distance_to(fins[1]) < 0.05, "meme trajectoire aux memes entrees")
	vrai(comptes[0] == comptes[1], "memes indices")


func essai_qualite_sans_effet_sur_la_perception() -> void:
	var r: Array = []
	for q: int in [Reglages.Qualite.ECONOMIE, Reglages.Qualite.QUALITE]:
		_propre()
		Reglages.valeurs["qualite"] = q
		Reglages.appliquer()
		n.placer(Vector3(30, -2.1, 40), deg_to_rad(-90))
		ordre.cap_camera = n.cap
		ordre.direction = Vector2(0, 0.94)
		await passer(5)
		r.append([n.global_position, indices.size(), n.etat_corps().fraction_emergee()])
	vrai((r[0][0] as Vector3).distance_to(r[1][0]) < 0.05 and r[0][1] == r[1][1] and is_equal_approx(r[0][2], r[1][2]), "economie et qualite donnent la meme partie")


# --- Trajectoires enregistrees (partagees avec le Travail B) -------------------

func _rejouer(nom: String) -> Dictionary:
	var r := Rejeu.charger("res://tests/trajectoires/%s.json" % nom)
	r.installer(n)
	var m := {"x": [], "emerge": 0.0, "cou": 0.0, "sol": 0}
	while not r.fini:
		await get_tree().physics_frame
		m["x"].append(n.global_position.x)
		m["emerge"] = maxf(m["emerge"], n.etat_corps().fraction_emergee())
		if n.emergence == EtatCorps.Emergence.COU:
			m["cou"] += 1.0 / 60.0
	return m


func essai_trajectoire_est_ouest() -> void:
	var m := await _rejouer("est_ouest")
	var s := indices.filter(func(i: Indice) -> bool: return i.type == Indice.Type.SILLAGE and i.intensite > 0.12)
	vrai(s.size() > 0, "des sillages marques")
	var f := indices.filter(func(i: Indice) -> bool: return i.type == Indice.Type.FRAPPE_QUEUE)
	vrai(f.size() == 1 and f[0].intensite > 0.5, "une grosse vague")
	if f.size():
		note("frappe a l'est, x %.1f, intensite %.2f" % [f[0].origine.x, f[0].intensite])
		vrai(f[0].origine.x > dores.barque.global_position.x + 8.0, "vague a l'est")
	var est := s.all(func(i: Indice) -> bool: return i.origine.x > dores.barque.global_position.x + 8.0)
	note("%d sillages marques, x final %.1f, narines a l'air : %s" % [s.size(), m["x"][-1], n.tete_a_l_air()])
	vrai(est, "tous les sillages restent a l'est de la barque")
	vrai(m["x"][-1] < dores.barque.global_position.x - 8.0, "fin a l'ouest")
	vrai(n.tete_a_l_air(), "respire a l'ouest")


func essai_trajectoire_fantome() -> void:
	var m := await _rejouer("fantome")
	note("emersion maximale %.2f, indices marques %d, x final %.1f" % [m["emerge"], indices.filter(func(i: Indice) -> bool: return i.intensite > 0.12).size(), m["x"][-1]])
	vrai(m["emerge"] == 0.0 and indices.all(func(i: Indice) -> bool: return i.intensite <= 0.12), "invisible")
	vrai(m["x"][-1] > dores.barque.global_position.x + 5.0, "la coque est franchie")


func essai_trajectoire_farceur() -> void:
	await _rejouer("farceur")
	var f := indices.filter(func(i: Indice) -> bool: return i.type == Indice.Type.FRAPPE_QUEUE)
	vrai(f.size() == 1, "une frappe")
	if f.size():
		var o: Vector3 = f[0].origine
		var ecart := Vector2(o.x - dores.barque.global_position.x, o.z - dores.barque.global_position.z).length()
		note("frappe a %.1f m de la barque" % ecart)
		vrai(ecart < 7.0, "frappe assez pres pour secouer la coque")


func essai_trajectoire_vedette() -> void:
	var m := await _rejouer("vedette")
	note("cou deploye %.1f s" % m["cou"])
	vrai(m["cou"] > 6.0, "assez longtemps pour une photo")
	vrai(n.emergence == EtatCorps.Emergence.IMMERGE, "replonge a la fin")
