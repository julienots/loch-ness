class_name ReglagesNage
extends Resource
## Tous les réglages de nage au même endroit (donnees/reglages_nage.tres).
## Unités : mètres, secondes, radians.

@export_group("Vitesses")
@export var glisse: float = 2.0
@export var croisiere: float = 6.0
@export var pointe: float = 12.0
@export var duree_pointe: float = 3.0
@export var repos_pointe: float = 2.5
@export var acceleration: float = 4.2
@export var acceleration_pointe: float = 13.0
@export var trainee: float = 1.35
@export var recul: float = 0.9

@export_group("Virage")
@export var lacet_lent: float = 1.75
@export var lacet_croisiere: float = 1.15
@export var lacet_pointe: float = 0.85
@export var reactivite_lacet: float = 5.5

@export_group("Profondeur")
@export var montee: float = 2.6
@export var montee_vitesse: float = 0.42
@export var reactivite_verticale: float = 3.6
## Hauteur du centre du corps sous la surface selon la posture.
@export var plafond_immerge: float = 2.05
@export var plafond_narines: float = 1.75
@export var plafond_cou: float = 1.30
@export var plafond_dos: float = 0.55
@export var delai_cou: float = 0.55

@export_group("Souffle")
@export var autonomie: float = 95.0
@export var bonus_inspiration: float = 0.35
@export var seuil_alerte: float = 0.28

@export_group("Indices")
@export var sillage_min: float = 4.0
@export var sillage_max: float = 8.0
@export var delai_queue: float = 1.5
@export var delai_grondement: float = 3.5
