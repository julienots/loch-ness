class_name AlbumRoss
extends RefCounted
## Pellicule d'Isla. Les clichés sont des données de prise de vue, jamais
## des positions de Nessie. La lecture ne désérialise aucun objet Godot.

const VERSION := 1
const VUES := 3
const CHEMIN := "user://dores-ross.album"
const MAX_OCTETS := 1048576
const QUALITES := ["Eau vide", "Trace ambiguë", "Silhouette", "Portrait net"]

var photos: Array[Dictionary] = []
var message := ""
var a_reessayer := false
var _chemin: String
var _lecture_seule := false


func _init(chemin := CHEMIN) -> void:
	_chemin = chemin
	if chemin.is_empty():
		return
	var lu := _lire(_chemin)
	if lu.is_empty():
		if _lecture_seule:
			message = "Album d’une version plus récente. Fichiers conservés."
			return
		lu = _lire(_chemin + ".bak")
		if not lu.is_empty():
			message = "Album récupéré depuis la copie de secours."
		elif FileAccess.file_exists(_chemin) or FileAccess.file_exists(_chemin + ".bak"):
			message = "Album illisible. Les fichiers d’origine sont conservés."
			_lecture_seule = true
	if not lu.is_empty():
		photos.assign(lu.photos)


func trouver(id: String) -> Dictionary:
	for p in photos:
		if p.id == id:
			return p
	return {}


func ajouter(r: ResultatPhoto, date: String) -> bool:
	if photos.size() >= VUES or not trouver(r.identifiant).is_empty():
		return false
	var p := {"id": r.identifiant, "temoin": r.temoin, "lieu": r.lieu,
		"instant": r.instant, "date": date, "position_appareil": r.position_appareil,
		"direction": r.direction, "qualite": int(r.qualite), "fraction": r.fraction_visible,
		"tete": r.tete_visible, "jpeg": PackedByteArray()}
	if not _valide(p):
		return false
	photos.append(p)
	# Le souvenir existe immédiatement, même si Android interrompt le jeu
	# avant la fin du rendu de sa vignette.
	enregistrer()
	return true


func illustrer(id: String, image: Image) -> void:
	var p := trouver(id)
	if p.is_empty() or image == null or image.is_empty():
		return
	image.convert(Image.FORMAT_RGB8)
	p.jpeg = image.save_jpg_to_buffer(0.84)
	enregistrer()


func _valide(p: Dictionary) -> bool:
	return p.get("id") is String and not p.id.is_empty() and p.get("temoin") is String \
		and p.get("lieu") is String and p.get("date") is String \
		and p.get("qualite") is int and p.qualite >= 0 and p.qualite < QUALITES.size() \
		and p.get("instant") is float and is_finite(p.instant) and p.instant >= 0.0 \
		and p.get("fraction") is float and p.fraction >= 0.0 and p.fraction <= 1.0 \
		and p.get("tete") is bool and p.get("jpeg") is PackedByteArray \
		and p.get("position_appareil") is Vector3 and p.position_appareil.is_finite() \
		and p.get("direction") is Vector3 and p.direction.is_normalized()


func _lire(chemin: String) -> Dictionary:
	var f := FileAccess.open(chemin, FileAccess.READ)
	if not f or f.get_length() < 12 or f.get_length() > MAX_OCTETS:
		return {}
	var controle := f.get_32()
	var octets := f.get_buffer(f.get_length() - 4)
	if controle != (hash(octets) & 0xffffffff):
		return {}
	var d: Variant = bytes_to_var(octets)
	if not d is Dictionary or not d.get("version") is int:
		return {}
	if d.version != VERSION:
		_lecture_seule = true
		return {}
	if not d.get("photos") is Array or d.photos.size() > VUES:
		return {}
	var ids := {}
	for p: Variant in d.photos:
		if not p is Dictionary or not _valide(p) or ids.has(p.id):
			return {}
		ids[p.id] = true
	return d


func _remplacer(chemin: String, contenu: PackedByteArray) -> bool:
	var tmp := chemin + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f:
		return false
	f.store_32(hash(contenu))
	f.store_buffer(contenu)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or _lire(tmp).is_empty():
		return false
	if FileAccess.file_exists(chemin) and _lire(chemin).is_empty():
		if _lecture_seule or DirAccess.copy_absolute(chemin, chemin + ".abime") != OK:
			return false
	# Renommage sur le même volume, sans effacer l'ancien fichier avant.
	return DirAccess.rename_absolute(tmp, chemin) == OK


func enregistrer() -> bool:
	if _chemin.is_empty():
		return true
	if _lecture_seule:
		a_reessayer = true
		return false
	var contenu := var_to_bytes({"version": VERSION, "photos": photos})
	# La sauvegarde de secours doit contenir même la toute première photo.
	var ok := _remplacer(_chemin, contenu) and _remplacer(_chemin + ".bak", contenu)
	a_reessayer = not ok
	message = "" if ok else "Album en mémoire. Échec de l’écriture sur le disque."
	return ok
