class_name GrimoireData
extends EquipmentData
## Гримуар: без него магия не применяется (выученные заклинания при этом не забываются).

## Активные слоты магии.
@export var spell_slots := 2
## Шифры, которые этот гримуар умеет «читать» (id из CipherRegistry).
@export var ciphers: PackedStringArray = ["caesar"]
## Множитель расхода эфира.
@export var aether_cost_mult := 1.0
