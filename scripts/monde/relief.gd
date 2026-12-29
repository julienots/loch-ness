class_name Relief
## Lecture de la grille de Dores (outils/terrain/generer_baie.py).

const COTE := 257
const PAS := 2.0
const DEMI := (COTE - 1) * PAS * 0.5
const FICHIER := "res://assets/terrain/dores.bin"
const FICHIER_ROCHE := "res://assets/terrain/dores_roche.bin"

static var _h: PackedFloat32Array
static var _r: PackedFloat32Array


static func hauteurs() -> PackedFloat32Array:
	if _h.is_empty():
		_h = FileAccess.get_file_as_bytes(FICHIER).to_float32_array()
	return _h


static func roches() -> PackedFloat32Array:
	if _r.is_empty():
		_r = FileAccess.get_file_as_bytes(FICHIER_ROCHE).to_float32_array()
	return _r


static func _lire(g: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + DEMI) / PAS, 0.0, COTE - 1.001)
	var fz := clampf((z + DEMI) / PAS, 0.0, COTE - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var u := fx - ix
	var v := fz - iz
	var a := lerpf(g[iz * COTE + ix], g[iz * COTE + ix + 1], u)
	var b := lerpf(g[(iz + 1) * COTE + ix], g[(iz + 1) * COTE + ix + 1], u)
	return lerpf(a, b, v)


## Altitude du sol en mètres, négative sous le loch.
static func hauteur(x: float, z: float) -> float:
	return _lire(hauteurs(), x, z)


static func roche(x: float, z: float) -> float:
	return _lire(roches(), x, z)


static func normale(x: float, z: float) -> Vector3:
	return Vector3(hauteur(x - PAS, z) - hauteur(x + PAS, z), 2.0 * PAS,
			hauteur(x, z - PAS) - hauteur(x, z + PAS)).normalized()


## Carte du fond pour le shader de l'eau.
static func texture() -> ImageTexture:
	var im := Image.create_from_data(COTE, COTE, false, Image.FORMAT_RF, hauteurs().to_byte_array())
	im.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(im)
