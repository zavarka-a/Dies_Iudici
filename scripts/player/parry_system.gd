class_name ParrySystem
extends Node
## Парирование (ПКМ, этап 05). Короткое нажатие открывает окно парирования; удержание после него —
## обычный блок. Удар с флагом parryable, пришедший спереди в окне, отбивается:
##   • противник получает часть своего урона, оглушение и открывается для контратаки;
##   • снаряд с deflectable разворачивается и летит обратно;
##   • следующая атака героя в окне контратаки — усиленный counter_step оружия.
## Окно прошло впустую — короткая уязвимость (герой «раскрылся»). Все числа — в инспекторе.

signal parry_started
signal parry_succeeded(target: Node)
signal parry_failed

## Длительность окна парирования, с (ТЗ: 0.15–0.25).
@export_range(0.1, 0.3) var window := 0.2
@export var cooldown := 0.45
## Уязвимость после промаха: блок и уклонение недоступны, урон увеличен.
@export var fail_vulnerability := 0.35
@export var fail_damage_mult := 1.25
## Доля потенциального урона удара, возвращаемая противнику (ТЗ: 15–25%).
@export_range(0.15, 0.25) var reflect_ratio := 0.2
@export var stagger_time := 1.1
## Сколько секунд после успеха атака считается контратакой.
@export var counter_window := 0.9
@export var stamina_cost := 6.0

var _window_left := 0.0
var _cd := 0.0
var _fail_left := 0.0
var _counter_left := 0.0
var _succeeded := false

@onready var player: PlayerController = owner


func _physics_process(delta: float) -> void:
	_cd = maxf(_cd - delta, 0.0)
	_counter_left = maxf(_counter_left - delta, 0.0)
	_fail_left = maxf(_fail_left - delta, 0.0)
	if _window_left > 0.0:
		_window_left -= delta
		if _window_left <= 0.0 and not _succeeded:
			_fail()


func can_start() -> bool:
	return _cd <= 0.0 and _fail_left <= 0.0


## Открыть окно парирования. false — перезарядка.
func start() -> bool:
	if not can_start():
		return false
	_window_left = window
	_cd = cooldown + window
	_succeeded = false
	parry_started.emit()
	AudioManager.play_sfx(&"parry_ready", 0.08, -6.0)
	return true


func is_window_open() -> bool:
	return _window_left > 0.0


func is_vulnerable() -> bool:
	return _fail_left > 0.0


func is_countering() -> bool:
	return _counter_left > 0.0


func consume_counter() -> bool:
	if _counter_left <= 0.0:
		return false
	_counter_left = 0.0
	return true


## Попытка отбить удар. true — удар отбит, урона нет.
func try_parry(hit: Dictionary, from_front: bool) -> bool:
	if not is_window_open() or not from_front:
		return false
	var proj: Variant = hit.get("projectile")
	if proj is Projectile:
		if not (proj as Projectile).deflectable:
			return false
		(proj as Projectile).deflect(player)
		_success(hit, null)
		if player.stats.on_deflect():   # этап 07: кольцо отражённого света
			CombatFX.burst(player.global_position + Vector2(0, -26), Color(0.55, 0.85, 1.0), 10, 30.0, -20.0, 0.5)
		AudioManager.play_sfx(&"deflect", 0.06)
		return true
	if not hit.get("parryable", false):
		return false
	var src: Variant = hit.get("source")
	if src is Node and is_instance_valid(src):
		var back := {"damage": float(hit.get("damage", 0.0)) * reflect_ratio, "kind": &"parry", "source": player,
			"knockback": Vector2(signf((src as Node2D).global_position.x - player.global_position.x) * 60.0, -30.0),
			"position": hit.get("position", player.global_position)}
		if (src as Node).has_method(&"parried"):
			(src as Node).call(&"parried", back, stagger_time)
		elif (src as Node).has_method(&"receive_hit"):
			(src as Node).call(&"receive_hit", back)
	_success(hit, src)
	AudioManager.play_sfx(&"parry", 0.05)
	# этап 07: рапира — бонус к урону после успешного парирования
	var w := Progress.equipped_item(&"weapon") as WeaponData
	if w and w.parry_bonus > 0.0:
		player.stats.add_effect(&"riposte", {"phys_damage_pct": w.parry_bonus}, 2.5)
	return true


func _success(hit: Dictionary, target: Variant) -> void:
	_succeeded = true
	_window_left = 0.0
	_cd = 0.15  # после успеха можно сразу парировать следующий удар
	_counter_left = counter_window
	var pos: Vector2 = player.global_position + Vector2(player.facing * 14.0, -24.0)
	CombatFX.spark(pos, Color(1.0, 0.85, 0.35), 1.2)
	CombatFX.impact(pos, 1.2, Color(1.0, 0.82, 0.3))
	CombatFX.hit_stop(0.09, 0.05)
	CombatFX.shake(0.25)
	player.parry_flash(true)
	player.stats.restore_stamina(stamina_cost)
	GameEvents.parried.emit(target)
	parry_succeeded.emit(target)


func _fail() -> void:
	_fail_left = fail_vulnerability
	AudioManager.play_sfx(&"parry_fail", 0.08, -4.0)
	CombatFX.dust(player.global_position + Vector2(player.facing * 10.0, -18.0), 0.3, Color(0.5, 0.5, 0.55))
	player.parry_flash(false)
	parry_failed.emit()


func reset() -> void:
	_window_left = 0.0
	_cd = 0.0
	_fail_left = 0.0
	_counter_left = 0.0
