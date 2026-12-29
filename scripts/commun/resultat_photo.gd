class_name ResultatPhoto
extends RefCounted
## Verdict d'un déclenchement. L'identifiant garantit qu'une photo n'est
## comptée qu'une fois, même après une reprise.

enum Qualite { EAU_VIDE, TRACE_AMBIGUE, SILHOUETTE, PORTRAIT_NET }

var identifiant: String
var temoin: String
var lieu: String
var position_appareil: Vector3
var direction: Vector3
var qualite: Qualite
## Part du corps réellement visible dans le cadre, obstacles compris (0 à 1).
var fraction_visible: float
var tete_visible: bool
var instant: float
