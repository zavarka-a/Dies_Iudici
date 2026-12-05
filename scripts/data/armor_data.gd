class_name ArmorData
extends EquipmentData
## Комплект брони: меняет вид героя (листы слоёв body_<appearance>, cloak_<appearance>).

## traveler | warrior | mage — см. tools/art/adapt_stage05.js
@export var appearance: StringName = &"traveler"
## Руны на одежде вспыхивают при касте (комплект мага).
@export var rune_layer := false
