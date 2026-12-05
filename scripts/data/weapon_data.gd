class_name WeaponData
extends EquipmentData
## Оружие с собственным набором движений (moveset). Контроллер героя ничего не знает о конкретном
## оружии: он берёт шаг связки из moveset и проигрывает его. Новое оружие — новый .tres.
##
## Шаг связки (Dictionary):
##   anim       — анимация героя: attack | attack2 | attack3 | air_attack
##   damage     — множитель базового урона
##   size, offset — хитбокс (px), offset.x — вперёд от героя
##   knockback  — Vector2
##   lunge      — рывок вперёд, px/s
##   arc        — Vector2(от, до) поворота клинка, радианы (0 — вперёд)
##   trail      — Color следа; radius — радиус следа
##   stamina    — множитель расхода выносливости
##   active     — время активного хитбокса, с

enum Kind { DAGGER, STRAIGHT_SWORD, GREATSWORD, SPEAR, RAPIER, HAMMER, STAFF, SCYTHE, MACE, HALBERD, WAND }

@export var kind: Kind = Kind.DAGGER
@export var base_damage := 10.0
@export var stamina_cost := 5.0
## Множитель скорости анимации атаки (кинжал быстрее, двуручник медленнее).
@export var attack_speed := 1.0
## Пауза после последнего удара связки, с.
@export var recovery := 0.1
## Окно, в которое нажатие продолжает связку, с.
@export var combo_window := 0.3
@export var moveset: Array[Dictionary] = []
@export var air_step: Dictionary = {}
## Контратака сразу после успешного парирования (атака в течение parry_counter_window).
@export var counter_step: Dictionary = {}
## Спрайт в руке: assets/adapted/weapons/<id>.png; рукоять — в начале текстуры (слева).
@export_file("*.png") var sprite_path := ""
@export var grip := Vector2(2, 0)
@export var swing_sfx: StringName = &"swing"
@export var hit_sfx: StringName = &"hit"
## Пробивание устойчивости (молот): множитель отбрасывания тяжёлых противников.
@export var poise_break := 1.0
## Этап 07: оглушение противника от удара (множитель времени «сбитости»; булава — больше).
@export var stagger := 1.0
## Бонус к физическому урону после успешного парирования (рапира: 0.2 → +20% на 2.5 с).
@export var parry_bonus := 0.0
## Особый эффект попадания: &"" | &"rose" | &"censer" | &"halberd" | &"wand".
@export var hit_fx: StringName = &""


func kind_name() -> String:
	return ["Кинжал", "Прямой меч", "Двуручный меч", "Копьё", "Рапира", "Молот", "Посох", "Коса", "Булава", "Алебарда", "Жезл"][kind]


func step(i: int) -> Dictionary:
	return moveset[clampi(i, 0, moveset.size() - 1)] if not moveset.is_empty() else {}
