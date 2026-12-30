class_name MemoireRoss
extends RefCounted
## Une observation à la fois. Seule une nouvelle perception peut déplacer
## le centre. La zone grandit à mesure que le souvenir devient incertain.

const Etat := ChangementEtat.Etat
const OUBLI := 21.0
const PERTE := 1.15

var etat := Etat.ROUTINE
var indice: Observation
var depuis := 0.0
var motif := "Les Ross pêchent à Dores."


func age() -> float:
	return indice.age(Horloge.temps) if indice else 0.0


func rayon() -> float:
	return minf(18.0, indice.incertitude + age() * 0.68) if indice else 0.0


func recevoir(o: Observation) -> void:
	if o.temoin != CapteursRoss.CALUM and o.temoin != CapteursRoss.ISLA:
		return
	if o.instant > Horloge.temps or o.age(Horloge.temps) >= OUBLI:
		return
	if indice:
		if o.instant < indice.instant:
			return
		# Une petite ride ne supplante pas un contact récent. Une frappe
		# franche attire au contraire les deux regards vers son origine.
		if not o.corps_vu and o.type_indice != Indice.Type.FRAPPE_QUEUE:
			if (indice.corps_vu and age() < PERTE) or (age() < 3.0 and o.intensite < indice.intensite):
				return
	indice = o
	if etat == Etat.ROUTINE or etat == Etat.ABANDON:
		var raison := "Une forme dépasse des vagues." if o.corps_vu else "Un remous interrompt la pêche."
		if o.sens == Observation.Sens.CONTACT:
			raison = "Quelque chose a heurté la coque."
		elif o.sens == Observation.Sens.OUIE:
			raison = "Calum entend un bruit sur le loch."
		_changer(Etat.DOUTE, raison)
	elif etat == Etat.FOUILLE:
		_changer(Etat.OBSERVATION, "Un nouvel indice interrompt le balayage.")


func avancer() -> void:
	var duree := Horloge.temps - depuis
	match etat:
		Etat.DOUTE:
			if duree >= 0.46:
				_changer(Etat.OBSERVATION, "Ils se penchent du côté du signal.")
		Etat.OBSERVATION:
			if indice.corps_vu and age() <= 0.25 and duree >= 0.78:
				_changer(Etat.POURSUITE, "La silhouette reste en vue.")
			elif age() >= PERTE and duree >= 1.1:
				_changer(Etat.FOUILLE, "Rien de nouveau. Inspecter le dernier secteur.")
		Etat.POURSUITE:
			if age() >= PERTE or (not indice.corps_vu and age() >= 0.55):
				_changer(Etat.FOUILLE, "Contact perdu. Rester sur le dernier relèvement.")
		Etat.FOUILLE:
			if age() >= OUBLI:
				_changer(Etat.ABANDON, "Le dernier indice est trop ancien.")
				indice = null
		Etat.ABANDON:
			if duree >= 2.4:
				_changer(Etat.ROUTINE, "Calum reprend sa ligne, Isla range son appareil.")


func _changer(suivant: ChangementEtat.Etat, raison: String) -> void:
	var c := ChangementEtat.new()
	c.equipage = "Ross"
	c.ancien = etat
	c.nouveau = suivant
	c.motif = raison
	c.instant = Horloge.temps
	c.cause = indice
	if indice:
		c.zone_centre = indice.centre
		c.zone_rayon = rayon()
	etat = suivant
	depuis = c.instant
	motif = raison
	BusMonde.etat_equipage_change.emit(c)


func reinitialiser() -> void:
	indice = null
	if etat != Etat.ROUTINE:
		_changer(Etat.ROUTINE, "Nouvelle sortie de pêche.")
	depuis = Horloge.temps
