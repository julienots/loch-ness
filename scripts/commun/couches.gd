class_name Couches
## Couches de collision, en masques de bits.

const TERRAIN := 1
const DECOR := 2
const BATEAUX := 4
const NESSIE := 8
## Végétation dense : bloque un regard, pas une nage.
const FEUILLAGE := 16

## Ce qui arrête un regard ou un cadrage.
const OPAQUE := TERRAIN | DECOR | BATEAUX | FEUILLAGE
## Ce qui arrête le corps de Nessie.
const SOLIDE := TERRAIN | DECOR | BATEAUX
