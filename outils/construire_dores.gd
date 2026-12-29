extends SceneTree
## Prépare le décor fixe de Dores : relief découpé, végétation, rochers, rive.
## Usage : xvfb-run godot --path . -s res://outils/construire_dores.gd
## Pas de --headless : sans rendu, les MultiMesh perdent leurs transformations.
## (le script est chargé par chemin ; .gdignore ne masque que l'import)

const SORTIE := "res://scenes/dores_decor.scn"
var racine := Node3D.new()
var rng := RandomNumberGenerator.new()
var mats: Dictionary = {}
var tris := 0


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Construire avec un rendu actif (xvfb-run), sinon arbres et rochers disparaissent.")
		quit(1)
		return
	rng.seed = 1987
	racine.name = "Decor"
	_materiaux()
	_terrain()
	_lointain()
	_rive()
	_rochers()
	_vegetation()
	var p := PackedScene.new()
	p.pack(racine)
	var e := ResourceSaver.save(p, SORTIE, ResourceSaver.FLAG_COMPRESS)
	print("Decor enregistre : ", error_string(e))
	racine.free()
	quit(0 if e == OK else 1)


func ajouter(n: Node, parent: Node = racine) -> Node:
	parent.add_child(n)
	n.owner = racine
	return n


func _tex(nom: String) -> Texture2D:
	return load("res://assets/textures/%s.png" % nom)


func _mat(nom: String, shader: String, params: Dictionary) -> void:
	var chemin := "res://donnees/materiaux/%s.tres" % nom
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://donnees/materiaux"))
	ResourceSaver.save(m, chemin)
	mats[nom] = load(chemin)


func _materiaux() -> void:
	_mat("terrain", "terrain", {"galets": _tex("galets_c"), "galets_n": _tex("galets_n"), "roche": _tex("roche_c"),
		"roche_n": _tex("roche_n"), "lande": _tex("lande_c"), "limon": _tex("limon_c"), "motifs": _tex("motifs")})
	_mat("peint", "peint", {"grain": _tex("limon_c"), "motifs": _tex("motifs"), "force_grain": 0.30})
	_mat("rocher", "peint", {"grain": _tex("roche_c"), "motifs": _tex("motifs"), "force_grain": 0.85, "gain": 6.4, "echelle": 0.42, "rugosite": 0.85})
	_mat("carrosserie", "peint", {"grain": _tex("limon_c"), "motifs": _tex("motifs"), "force_grain": 0.10, "rugosite": 0.28})
	_mat("tissu", "peint", {"grain": _tex("limon_c"), "motifs": _tex("motifs"), "force_grain": 0.16, "echelle": 1.4, "rugosite": 0.55})
	_mat("feuillage", "feuillage", {"atlas": _tex("feuillage")})
	_mat("feuillage_loin", "feuillage", {"atlas": _tex("arbres_loin"), "souplesse": 0.04})
	_mat("lointain", "lointain", {"motifs": _tex("motifs")})
	var l := StandardMaterial3D.new()
	l.albedo_color = Color(0.25, 0.14, 0.05)
	l.emission_enabled = true
	l.emission = Color("ffc574")
	l.emission_energy_multiplier = 2.1
	ResourceSaver.save(l, "res://donnees/materiaux/lampe.tres")
	mats["lampe"] = load("res://donnees/materiaux/lampe.tres")


func _terrain() -> void:
	var g := Node3D.new()
	g.name = "Terrain"
	ajouter(g)
	var h := Relief.hauteurs()
	var n := Relief.COTE
	const BLOC := 32
	for bz in 8:
		for bx in 8:
			var centre := Vector3((bx * BLOC + 16) * Relief.PAS - Relief.DEMI, 0, (bz * BLOC + 16) * Relief.PAS - Relief.DEMI)
			for lod in 3:
				var pas: int = [1, 2, 4][lod]
				var m := _bloc(h, n, bx * BLOC, bz * BLOC, BLOC, pas, centre)
				var mi := MeshInstance3D.new()
				mi.name = "Bloc_%d_%d_%d" % [bx, bz, lod]
				mi.mesh = m
				mi.position = centre
				mi.material_override = mats["terrain"]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_begin = [0.0, 85.0, 190.0][lod]
				mi.visibility_range_end = [85.0, 190.0, 0.0][lod]
				ajouter(mi, g)
	var corps := StaticBody3D.new()
	corps.name = "Sol"
	corps.collision_layer = Couches.TERRAIN
	corps.collision_mask = 0
	ajouter(corps, g)
	var forme := HeightMapShape3D.new()
	forme.map_width = n
	forme.map_depth = n
	# Une grille de pas 2 m : on met la forme à l'échelle et les hauteurs avec.
	var demi := PackedFloat32Array()
	demi.resize(h.size())
	for i in h.size():
		demi[i] = h[i] / Relief.PAS
	forme.map_data = demi
	var c := CollisionShape3D.new()
	c.shape = forme
	c.scale = Vector3.ONE * Relief.PAS
	ajouter(c, corps)


func _bloc(h: PackedFloat32Array, n: int, x0: int, z0: int, taille: int, pas: int, centre: Vector3) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var cc := PackedColorArray()
	var tt := PackedFloat32Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var k := taille / pas
	var larg := k + 3
	for j in range(-1, k + 2):
		for i in range(-1, k + 2):
			# La rangée extérieure forme une jupe qui cache les raccords.
			var ci := clampi(i, 0, k)
			var cj := clampi(j, 0, k)
			var gx := x0 + ci * pas
			var gz := z0 + cj * pas
			var y := h[gz * n + gx]
			var jupe := i != ci or j != cj
			var x := gx * Relief.PAS - Relief.DEMI
			var z := gz * Relief.PAS - Relief.DEMI
			v.append(Vector3(x, y - (2.5 if jupe else 0.0), z) - centre)
			nn.append(Relief.normale(x, z))
			var t := _route(x, z)
			cc.append(Color(Relief.roche(x, z), t, 0))
			tt.append_array([1.0, 0.0, 0.0, 1.0])
			uv.append(Vector2(x, z))
	for j in larg - 1:
		for i in larg - 1:
			var a := j * larg + i
			idx.append_array([a, a + 1, a + larg, a + 1, a + larg + 1, a + larg])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = nn
	ar[Mesh.ARRAY_TANGENT] = tt
	ar[Mesh.ARRAY_COLOR] = cc
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m


## Suit la plage à altitude constante : la banquette est à environ 4,8 m.
func _route(x: float, z: float) -> float:
	var y := Relief.hauteur(x, z)
	if Relief.roche(x, z) > 0.25 or x - z < 40.0:
		return 0.0
	var plat := smoothstep(0.988, 0.997, Relief.normale(x, z).y)
	return clampf(1.0 - absf(y - 4.85) / 0.42, 0.0, 1.0) * plat


func _lointain() -> void:
	# Trois plans de crêtes. L'ouverture du loch est au sud-ouest.
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var bruit := FastNoiseLite.new()
	bruit.seed = 5
	bruit.fractal_octaves = 4
	bruit.fractal_gain = 0.42
	bruit.frequency = 1.0
	for plan in 3:
		var r: float = [330.0, 760.0, 1300.0][plan]
		var haut: float = [58.0, 120.0, 230.0][plan]
		var base := v.size()
		var n := 420
		for i in n + 1:
			var a := TAU * i / n
			var d := Vector2(cos(a), sin(a))
			# Azimut du large : ouest-sud-ouest (x négatif, z positif).
			var ouvert := maxf(d.dot(Vector2(-0.78, 0.62)), 0.0)
			var creux: float = 1.0 - smoothstep([0.62, 0.90, 0.985][plan], [0.86, 0.985, 1.0][plan], ouvert)
			var b := bruit.get_noise_2d(d.x * (1.7 + plan) + plan * 9.0, d.y * (1.7 + plan))
			var y := haut * (0.62 + b * 0.85) * creux - 3.0 * (1.0 - creux)
			for t: float in [-14.0, 0.0, 1.0]:
				var hh := t if t < 0.0 else y * t
				v.append(Vector3(d.x * r, hh, d.y * r))
				c.append(Color(plan / 2.0, 0, 0))
			if i < n:
				var q := base + i * 3
				idx.append_array([q, q + 3, q + 1, q + 1, q + 3, q + 4, q + 1, q + 4, q + 2, q + 2, q + 4, q + 5])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var mi := MeshInstance3D.new()
	mi.name = "Cretes"
	mi.mesh = m
	mi.material_override = mats["lointain"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ajouter(mi)


func _mailles(fichier: String) -> Dictionary:
	var s: Node = (load("res://assets/modeles/%s.glb" % fichier) as PackedScene).instantiate()
	var r := {}
	for n in s.find_children("*", "MeshInstance3D", true, false):
		r[String(n.name)] = (n as MeshInstance3D).mesh
	s.free()
	return r


func _habiller(mi: MeshInstance3D, base: String) -> void:
	for i in mi.mesh.get_surface_count():
		var nom := mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) else "Peint"
		mi.set_surface_override_material(i, mats["lampe"] if nom.begins_with("Lampe") else mats["feuillage"] if nom.begins_with("Feuillage") else mats[base])


func _poser(mesh: Mesh, base: String, pos: Vector3, cap: float, nom: String, portee: float = 0.0, incl: Vector3 = Vector3.ZERO, ech: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = Vector3(incl.x, cap, incl.z)
	mi.scale = Vector3.ONE * ech
	_habiller(mi, base)
	mi.visibility_range_end = portee
	ajouter(mi)
	return mi


func _tr(pos: Vector3, cap: float, incl: Vector3 = Vector3.ZERO, ech: float = 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(incl.x, cap, incl.z)).scaled(Vector3.ONE * ech), pos)


## Reunit des objets immobiles en un seul maillage par matiere : un appel de
## dessin au lieu d'un par objet. lot = [[Mesh, Transform3D], ...]
func _fondre(lot: Array, base: String, nom: String, ombre: bool = true) -> void:
	var centre := Vector3.ZERO
	for e: Array in lot:
		centre += (e[1] as Transform3D).origin / lot.size()
	var outils := {}
	for e: Array in lot:
		var m := e[0] as Mesh
		for i in m.get_surface_count():
			var mt := m.surface_get_material(i)
			var cle := base
			if mt and mt.resource_name.begins_with("Lampe"): cle = "lampe"
			elif mt and mt.resource_name.begins_with("Feuillage"): cle = "feuillage"
			if not outils.has(cle):
				outils[cle] = SurfaceTool.new()
			var t := e[1] as Transform3D
			t.origin -= centre
			(outils[cle] as SurfaceTool).append_from(m, i, t)
	var r := ArrayMesh.new()
	for cle: String in outils:
		(outils[cle] as SurfaceTool).index()
		(outils[cle] as SurfaceTool).commit(r)
		r.surface_set_material(r.get_surface_count() - 1, mats[cle])
	# La fusion perd les niveaux de detail de l'import : on les recalcule.
	var im := ImporterMesh.from_mesh(r)
	im.generate_lods(25.0, 60.0, [])
	r = im.get_mesh()
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = r
	mi.position = centre
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ajouter(mi)


func _solide(pos: Vector3, rot: Vector3, forme: Shape3D, couche: int, nom: String) -> void:
	var b := StaticBody3D.new()
	b.name = nom
	b.collision_layer = couche
	b.collision_mask = 0
	b.position = pos
	b.rotation = rot
	ajouter(b)
	var c := CollisionShape3D.new()
	c.shape = forme
	ajouter(c, b)


## Avance depuis la plage le long de v jusqu'à l'altitude voulue.
func _sur_rive(v: float, alt: float) -> Vector3:
	var u := 40.0
	while u < 230.0:
		var x := (u + v) / sqrt(2.0)
		var z := (v - u) / sqrt(2.0)
		if Relief.hauteur(x, z) >= alt:
			return Vector3(x, Relief.hauteur(x, z), z)
		u += 0.5
	return Vector3.ZERO


func _rive() -> void:
	var cap_plage := deg_to_rad(-45.0)   # face au loch
	var aub := _mailles("auberge")["Auberge"] as Mesh
	var p := _sur_rive(6.0, 6.6)
	p += Vector3(5, 0, -5)
	p.y = Relief.hauteur(p.x, p.z) - 0.1
	_poser(aub, "peint", p, cap_plage, "Auberge")
	var bx := BoxShape3D.new()
	bx.size = Vector3(19, 8, 6)
	_solide(p + Vector3(0, 4, 0), Vector3(0, cap_plage, 0), bx, Couches.DECOR, "MurAuberge")
	var voit := _mailles("voitures")
	var acc := _mailles("accessoires")
	var lot_voitures: Array = []
	var lot_canots: Array = []
	var lot_murets: Array = []
	var lot_lampes: Array = []
	var i := 0
	for v: float in [-34.0, -27.5, -20.5, 22.0, 28.5, 35.0]:
		var q := _sur_rive(v, 4.75)
		var suiv := _sur_rive(v + 2.0, 4.75)
		var cap := atan2(-(suiv - q).x, -(suiv - q).z)
		lot_voitures.append([voit["Voiture%d" % (i % 3 + 1)], _tr(q + Vector3(0, 0.02, 0), cap + (PI if i > 2 else 0.0))])
		i += 1
	for v: float in [-46.0, -8.0, 30.0]:
		var q := _sur_rive(v, 4.35)
		lot_lampes.append([acc["Reverbere"], _tr(q, cap_plage + PI)])
		# Repere garde apres la fusion : l'eau y accroche son reflet.
		var rep := Node3D.new()
		rep.name = "Reverbere_%d" % int(v + 50)
		rep.transform = _tr(q, cap_plage + PI)
		ajouter(rep)
	var v0 := -60.0
	while v0 < 60.0:
		var q := _sur_rive(v0, 3.9)
		var s := _sur_rive(v0 + 4.0, 3.9)
		var d := s - q
		if absf(v0 - 2.0) > 5.0 and q != Vector3.ZERO and s != Vector3.ZERO:
			lot_murets.append([acc["Muret"], _tr((q + s) * 0.5 + Vector3(0, -0.15, 0), atan2(-d.z, d.x), Vector3(0, 0, asin(clampf(d.y / d.length(), -0.5, 0.5))), d.length() / 3.95)])
		v0 += 4.0
	var canot := _mailles("canot")["Canot"] as Mesh
	for a: Array in [[-22.0, 0.35, 0.5, 0.26], [-17.5, 0.30, 0.25, -0.24], [14.0, 0.38, 0.9, 0.22], [19.0, 0.62, 0.4, 0.28]]:
		var q := _sur_rive(a[0], a[1])
		lot_canots.append([canot, _tr(q + Vector3(0, 0.20, 0), cap_plage + a[2] - 0.4, Vector3(0.07, 0, a[3]))])
	_fondre(lot_voitures, "carrosserie", "Voitures", false)
	_fondre(lot_canots, "peint", "Canots", false)
	_fondre(lot_murets, "rocher", "Murets", false)
	_fondre(lot_lampes, "peint", "Reverberes", false)
	# Ponton : part de la plage et avance vers le loch.
	var pied := _sur_rive(-52.0, 0.25)
	var dir := Vector3(-1, 0, 1).normalized()
	_poser(_mailles("ponton")["Ponton"], "peint", Vector3(pied.x, -0.05, pied.z) - dir * 1.5, atan2(-dir.x, -dir.z), "Ponton")
	var tablier := BoxShape3D.new()
	tablier.size = Vector3(1.8, 0.35, 17)
	var c := pied + dir * 7.0
	_solide(Vector3(c.x, 0.90, c.z), Vector3(0, atan2(-dir.x, -dir.z), 0), tablier, Couches.DECOR, "TablierPonton")
	for k in 6:
		for s: float in [-0.78, 0.78]:
			var cy := CylinderShape3D.new()
			cy.radius = 0.14
			cy.height = 6.4
			var lat := Vector3(-dir.z, 0, dir.x) * s
			var o := pied + dir * (0.5 + k * 3.1 - 1.5) + lat
			_solide(Vector3(o.x, -2.1, o.z), Vector3.ZERO, cy, Couches.DECOR, "Pieu_%d_%d" % [k, int(s > 0)])
	for a: Array in [[-38.0, 22.0], [30.0, 40.0], [-88.0, -36.0]]:
		_poser(acc["Bouee"], "peint", Vector3(a[0], 0.02, a[1]), 0.3, "Bouee_%d" % int(a[0] + 100), 220.0, Vector3(0.08, 0, 0.12))
	for a: Array in [[-6.0, 34.0, 0.6], [-52.0, -48.0, 2.1], [48.0, 44.0, 1.3], [-70.0, 60.0, 0.2]]:
		var q := Vector3(a[0], Relief.hauteur(a[0], a[1]) + 0.25, a[1])
		_poser(acc["Tronc"], "rocher", q, a[2], "Tronc_%d" % int(a[0] + 100), 90.0, Vector3(0.03, 0, 0.05))
		var cap_ := CapsuleShape3D.new()
		cap_.radius = 0.45
		cap_.height = 9.0
		_solide(q + Vector3(0, 0.15, 0), Vector3(PI / 2, 0, 0).rotated(Vector3.UP, 0) + Vector3(0, a[2], 0), cap_, Couches.DECOR, "TroncDur_%d" % int(a[0] + 100))


func _rochers() -> void:
	var m := _mailles("rochers")
	var formes: Array[ConvexPolygonShape3D] = []
	for k in 4:
		formes.append((m["Rocher%d" % (k + 1)] as Mesh).create_convex_shape(true, true))
	var tr: Array = [[], [], [], []]
	var petits: Array = [[], [], [], []]
	# Gros blocs composés : chicane de la pointe, arche noyée, dents du fond.
	var grands := [
		[62, 90, 3.4, -1.5], [52, 72, 3.0, -1.2], [45, 84, 2.6, -2.2], [40, 104, 3.2, -3.5], [28, 82, 2.4, -2.5],
		[70, 108, 3.0, -2.0], [84, 116, 3.6, -1.0], [-20, 62, 4.2, 1.5], [-34, 52, 3.6, 1.0], [-27, 58, 3.0, 5.4],
		[-48, 86, 4.6, 1.2], [-62, 78, 3.8, 1.0], [6, 62, 2.8, 0.6], [-112, -62, 4.0, -1.5], [-134, -62, 3.4, -1.0],
		[-104, -84, 3.0, -1.4], [-58, 24, 3.2, 0.8], [18, 24, 2.2, 0.4], [-80, 130, 5.0, 1.8], [-96, 118, 4.0, 1.5]]
	for g: Array in grands:
		var k := rng.randi() % 4
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))).scaled(Vector3(1, rng.randf_range(0.9, 1.4), 1) * g[2])
		tr[k].append(Transform3D(b, Vector3(g[0], Relief.hauteur(g[0], g[1]) + g[3] + g[2] * 0.35, g[1])))
	# Chaos rocheux des pointes et de l'îlot : la ligne d'eau devient brisée.
	var poses := 0
	var tirages := 0
	while poses < 150 and tirages < 20000:
		tirages += 1
		var x := rng.randf_range(-170, 180)
		var z := rng.randf_range(-190, 140)
		var h := Relief.hauteur(x, z)
		if Relief.roche(x, z) < 0.45 or h > 5.5 or h < -4.5 or Relief.normale(x, z).y > 0.93:
			continue
		var s := rng.randf_range(0.9, 2.7) * (1.0 if h < 2.5 else 0.7)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.7, 0.7), rng.randf() * TAU, rng.randf_range(-0.7, 0.7))).scaled(Vector3(1, rng.randf_range(0.7, 1.35), 1) * s)
		tr[rng.randi() % 4].append(Transform3D(b, Vector3(x, h + s * 0.10, z)))
		poses += 1
	# Semis : dense au pied des pointes, clairsemé ailleurs, posé et enfoncé.
	var essais := 0
	var total := 0
	while total < 330 and essais < 9000:
		essais += 1
		var x := rng.randf_range(-235, 235)
		var z := rng.randf_range(-235, 235)
		var h := Relief.hauteur(x, z)
		var r := Relief.roche(x, z)
		if h > 7.0 or h < -34.0 or rng.randf() > 0.06 + r * 0.95 + (0.10 if h < -7.0 else 0.0):
			continue
		if Vector2(x - 6, z + 8).length() < 20.0:
			continue
		var s := pow(rng.randf(), 2.4) * 2.3 + 0.35
		var k := rng.randi() % 4
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))).scaled(Vector3(1, rng.randf_range(0.6, 1.1), 1) * s)
		(tr if s > 1.1 else petits)[k].append(Transform3D(b, Vector3(x, h + s * 0.12, z)))
		total += 1
	var secteurs := {}
	for k in 4:
		for t: Transform3D in tr[k]:
			var s := Vector2i(floori(t.origin.x / 80.0), floori(t.origin.z / 80.0))
			if not secteurs.has(s):
				secteurs[s] = []
			secteurs[s].append([m["Rocher%d" % (k + 1)], t])
		_semer(m["Rocher%d_loin" % (k + 1)], "rocher", petits[k], "Cailloux_%d" % k, 110.0)
		for i in tr[k].size():
			var t: Transform3D = tr[k][i]
			var sc := t.basis.get_scale()
			var pts := PackedVector3Array()
			for q in formes[k].points:
				pts.append(q * sc)
			var f := ConvexPolygonShape3D.new()
			f.points = pts
			_solide(t.origin, t.basis.orthonormalized().get_euler(), f, Couches.DECOR, "Roc_%d_%d" % [k, i])
	for s: Vector2i in secteurs:
		_fondre(secteurs[s], "rocher", "Rochers_%d_%d" % [s.x + 4, s.y + 4], false)


## Regroupe par secteur pour que le cadrage élimine ce qui est hors champ.
func _semer(mesh: Mesh, base: String, tr: Array, nom: String, portee: float, ombre: bool = false) -> void:
	var cases := {}
	for t: Transform3D in tr:
		var c := Vector2i(floori(t.origin.x / 128.0), floori(t.origin.z / 128.0))
		if not cases.has(c):
			cases[c] = []
		cases[c].append(t)
	for c: Vector2i in cases:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cases[c].size()
		var o := Vector3((c.x + 0.5) * 128.0, 0, (c.y + 0.5) * 128.0)
		for i in cases[c].size():
			var t: Transform3D = cases[c][i]
			t.origin -= o
			mm.set_instance_transform(i, t)
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [nom, c.x + 4, c.y + 4]
		mi.multimesh = mm
		mi.position = o
		mi.visibility_range_end = portee + 90.0 if portee > 0.0 else 0.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh.get_surface_count() == 1 and base != "":
			mi.material_override = mats[base]
		ajouter(mi)


func _vignette(i: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for q in 2:
		var d := Vector3(cos(q * PI / 2), 0, sin(q * PI / 2)) * 7.5
		var b := v.size()
		for e: Array in [[-1, -0.1], [1, -0.1], [1, 14.9], [-1, 14.9]]:
			v.append(d * e[0] + Vector3(0, e[1], 0))
			n.append((d.normalized() * e[0] * 0.5 + Vector3(0, 0.8, 0)).normalized())
			uv.append(Vector2((i + 0.004 + 0.992 * (e[0] + 1) * 0.5) / 4.0, 1.0 - (e[1] + 0.1) / 15.0))
			c.append(Color(0.62, 0.66, 0.66) * (0.7 + 0.03 * maxf(e[1], 0)))
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m


func _vegetation() -> void:
	var m := _mailles("vegetation")
	var noms := ["Pin1", "Pin2", "Bouleau1", "Bouleau2"]
	for nom: String in m:
		var me := (m[nom] as Mesh).duplicate() as Mesh
		m[nom] = me
		for i in me.get_surface_count():
			me.surface_set_material(i, mats["feuillage"] if me.surface_get_material(i).resource_name.begins_with("Feuillage") else mats["peint"])
	var pres: Array = [[], [], [], []]
	var loin: Array = [[], [], [], []]
	var foug: Array = []
	var ros: Array = []
	var bruit := FastNoiseLite.new()
	bruit.seed = 9
	bruit.frequency = 0.016
	var essais := 0
	while essais < 14000:
		essais += 1
		var x := rng.randf_range(-252, 252)
		var z := rng.randf_range(-252, 252)
		var h := Relief.hauteur(x, z)
		if h < 0.05:
			continue
		var nn := Relief.normale(x, z)
		var b := bruit.get_noise_2d(x, z)
		var rot := Basis(Vector3.UP, rng.randf() * TAU)
		if h > 5.9 and nn.y > 0.72 and essais % 4 == 0 and b > -0.24:
			# Un peu d'air devant l'auberge et sur la route.
			var a := _sur_rive(6.0, 6.6)
			if Vector2(x - a.x - 5, z - a.z + 5).length() < 15.0 or _route(x, z) > 0.0:
				continue
			var k := (0 if b > 0.02 else 2) + rng.randi() % 2
			if h < 9.5 and rng.randf() < 0.5:
				k = 2 + rng.randi() % 2
			var s := rng.randf_range(0.75, 1.2)
			var t := Transform3D(rot.scaled(Vector3(1, rng.randf_range(0.9, 1.15), 1) * s), Vector3(x, h - 0.25, z))
			if h < 13.0 and pres[k].size() < 24:
				pres[k].append(t)
			else:
				loin[k].append(t)
		elif h > 2.6 and h < 16.0 and nn.y > 0.6 and _route(x, z) < 0.1 and foug.size() < 620:
			foug.append(Transform3D(rot.scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), Vector3(x, h - 0.08, z)))
		elif h < 1.0 and nn.y > 0.9 and b > 0.12 and ros.size() < 160:
			ros.append(Transform3D(rot.scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), Vector3(x, h - 0.35, z)))
	for k in 4:
		_semer(m[noms[k]], "", pres[k], noms[k], 0.0, true)
		_semer(_vignette(k), "feuillage_loin", loin[k], "Loin" + noms[k], 0.0)
	_semer(m["Fougere"], "feuillage", foug, "Fougeres", 40.0)
	_semer(m["Roseau"], "feuillage", ros, "Roseaux", 60.0)
	print("Arbres %d + %d, fougeres %d, roseaux %d" % [pres.reduce(func(a: int, l: Array) -> int: return a + l.size(), 0), loin.reduce(func(a: int, l: Array) -> int: return a + l.size(), 0), foug.size(), ros.size()])
