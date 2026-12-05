class_name SpellData
extends Resource
## Изучаемое заклинание. Значения баланса правятся в .tres (resources/spells/).
## Этап 05: заклинание открывается только расшифровкой страницы гримуара (GrimoirePage).

## Этап 07: LIGHT — луч LUMEN, TETHER — эфирная цепь VINCULA, DECOY — образ IMAGO.
enum Kind { PROJECTILE, RICOCHET, SHELL, LIGHT, TETHER, DECOY }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var kind: Kind = Kind.PROJECTILE
## Устаревшее поле этапа 03 (кольца дешифратора), не используется.
@export var formula: Vector3i = Vector3i.ZERO
@export var aether_cost := 10.0
@export var cooldown := 1.0
@export var damage := 20.0
## Длительность (оболочки) или время жизни (снаряды), с.
@export var duration := 0.0
## Скорость снаряда, px/s.
@export var speed := 260.0
## Число отскоков (сфера рикошета).
@export var bounces := 0
## Дальность луча / цепи, px (LIGHT, TETHER).
@export var reach := 140.0
## Сколько держит цепь (обычный противник), с.
@export var bind_time := 1.5
## Цвет символов каста и следа.
@export var color := Color(1, 0.6, 0.25)
@export var icon_id: StringName
## Сцена эффекта (снаряд, оболочка).
@export_file("*.tscn") var scene_path := ""
