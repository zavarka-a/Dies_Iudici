class_name PlayerCombat
extends Node
## Боевые правила героя (CombatSystem + WeaponSystem, этап 05). Атаки берутся из WeaponData
## экипированного оружия: шаг связки (moveset), удар в прыжке (air_step), контратака после
## парирования (counter_step). Контроллер ничего не знает о конкретном оружии — новое оружие
## добавляется новым .tres. Здесь же блок, уклонение, повязки и приём урона (с парированием).

signal weapon_changed(weapon: WeaponData)
signal cooldowns_changed

@export_group("Block")
## Доля урона, проходящая сквозь блок.
@export_range(0.0, 1.0) var block_damage_taken := 0.3
@export var block_stamina_per_hit := 15.0
@export var block_drain_per_sec := 6.0
@export_group("Dodge")
@export var dodge_stamina := 20.0
@export var air_dash_stamina := 14.0
@export var dodge_cooldown := 0.55
@export_group("Recovery")
@export var hurt_invulnerability := 0.8
@export var stamina_regen_delay := 0.45
@export var bandage_heal := 35.0

var combo_step := 0
var combo_queued := false
var air_attack := false
var counter_attack := false
## Текущий шаг движения оружия (для хитбокса и анимации клинка).
var current_step: Dictionary = {}
var _dodge_cd := 0.0
var _invuln := 0.0
var _since_combat := 99.0
var _since_stamina := 99.0
var _recovery := 0.0

@onready var player: PlayerController = owner
@onready var stats: PlayerStats = owner.get_node(^"Components/PlayerStats")
@onready var parry: ParrySystem = owner.get_node(^"Components/ParrySystem")


func _ready() -> void:
	Progress.equipment_changed.connect(func(s: StringName) -> void:
		if s == &"weapon":
			weapon_changed.emit(weapon()))


func _physics_process(delta: float) -> void:
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	_recovery = maxf(_recovery - delta, 0.0)
	_since_combat += delta
	_since_stamina += delta
	if _invuln > 0.0:
		_invuln -= delta
		var vis := player.visual_root
		vis.modulate.a = 0.45 if fmod(_invuln, 0.12) < 0.06 else 1.0
		if _invuln <= 0.0:
			vis.modulate.a = 1.0
	var blocking := player.states.is_state(PlayerStateMachine.State.BLOCK)
	stats.stamina_regen_paused = _since_stamina < stamina_regen_delay or blocking
	if blocking and not parry.is_window_open():
		if not stats.consume_stamina(block_drain_per_sec * delta):
			player.end_block()


func mark_combat() -> void:
	_since_combat = 0.0


func since_combat() -> float:
	return _since_combat


func spend_stamina(amount: float) -> bool:
	if not stats.consume_stamina(amount):
		return false
	_since_stamina = 0.0
	return true


func is_invulnerable() -> bool:
	return _invuln > 0.0 or player.states.is_state(PlayerStateMachine.State.DODGE) or player.magic.has_shell()


# ---------------------------------------------------------------- оружие

func weapon() -> WeaponData:
	return Progress.equipped_item(&"weapon") as WeaponData


func has_weapon() -> bool:
	return weapon() != null


## Шаг связки для удара: counter → counter_step, в воздухе → air_step, иначе moveset[step-1].
func step_for(step: int, air: bool, counter: bool) -> Dictionary:
	var w := weapon()
	if w == null:
		return {}
	if counter and not w.counter_step.is_empty():
		return w.counter_step
	if air and not w.air_step.is_empty():
		return w.air_step
	return w.step(step - 1)


func combo_length() -> int:
	var w := weapon()
	return w.moveset.size() if w else 0


func can_attack() -> bool:
	var w := weapon()
	if w == null or _recovery > 0.0:
		return false
	return stats.has_stamina(w.stamina_cost * 0.5)


## Скорость анимации удара: оружие × характеристики.
func attack_speed() -> float:
	var w := weapon()
	return (w.attack_speed if w else 1.0) * stats.attack_speed_mult


func begin_attack(step: int, air := false) -> Dictionary:
	var w := weapon()
	counter_attack = parry.consume_counter() and not air
	combo_step = step
	combo_queued = false
	air_attack = air
	current_step = step_for(step, air, counter_attack)
	spend_stamina(w.stamina_cost * float(current_step.get("stamina", 1.0)))
	AudioManager.play_sfx(w.swing_sfx, 0.12, 2.0 if step >= combo_length() or counter_attack else 0.0)
	if counter_attack:
		CombatFX.spark(player.global_position + Vector2(player.facing * 10, -24), Color(1.0, 0.85, 0.35), 0.8)
	mark_combat()
	return current_step


## Связка закончилась — пауза восстановления оружия.
func end_combo() -> void:
	var w := weapon()
	_recovery = w.recovery if w else 0.0
	combo_step = 0
	counter_attack = false


## Анимационное событие attack_hit: включить хитбокс по шагу движения и нарисовать след клинка.
func on_attack_hit() -> void:
	var w := weapon()
	if w == null or current_step.is_empty():
		return
	var st := current_step
	var hb: Hitbox = player.attack_hitbox
	var cs := hb.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	var f: float = player.facing
	var size: Vector2 = st.get("size", Vector2(30, 24))
	var off: Vector2 = st.get("offset", Vector2(18, -20))
	hb.damage = w.base_damage * float(st.get("damage", 1.0)) * stats.phys_damage_mult
	var kb: Vector2 = st.get("knockback", Vector2(100, -40))
	hb.knockback = kb * w.poise_break
	hb.kind = &"melee"
	hb.stagger = w.stagger * (1.5 if combo_step >= combo_length() else 1.0)
	if cs and cs.shape is RectangleShape2D:
		(cs.shape as RectangleShape2D).size = size
	hb.position = Vector2(off.x * f, off.y)
	hb.activate(float(st.get("active", 0.1)))
	# след клинка: дуга из moveset (или прямой выпад)
	var origin: Vector2 = player.global_position + Vector2(f * 8.0, off.y - 2.0)
	var trail: Color = st.get("trail", Color(0.85, 1.0, 0.97))
	var radius := float(st.get("radius", 24.0))
	var arc: Vector2 = st.get("arc", Vector2(-1.6, 0.8))
	if float(st.get("thrust", 0.0)) > 0.0:
		CombatFX.thrust(origin + Vector2(f * 6.0, 0.0), f, radius * 1.6, trail)
	else:
		CombatFX.slash(origin, f, radius, trail, arc.x, arc.y, 7.0 + radius * 0.08)
	var lunge := float(st.get("lunge", 0.0))
	if lunge > 0.0 and player.is_on_floor():
		player.velocity.x = f * lunge
	if combo_step >= combo_length() and not air_attack:
		CombatFX.dust(player.global_position + Vector2(f * 18, 0), 0.5)


func on_hit_landed(_target: Hurtbox, hit: Dictionary) -> void:
	mark_combat()
	var w := weapon()
	var strong := counter_attack or combo_step >= combo_length() or air_attack
	AudioManager.play_sfx(w.hit_sfx if w else &"hit", 0.1)
	CombatFX.impact(hit.position, 1.4 if strong else 0.8, Color(1.0, 0.86, 0.4) if counter_attack else Color.WHITE)
	CombatFX.hit_stop(0.07 if strong else 0.04)
	if counter_attack:
		CombatFX.shake(0.3)
		CombatFX.slash(hit.position, player.facing, 12.0, Color(1, 0.9, 0.5), -2.6, 2.6, 5.0)
	if w:
		weapon_hit_fx(w.hit_fx, hit.position, strong)


## Этап 07: собственный эффект попадания у нового оружия.
func weapon_hit_fx(fx: StringName, pos: Vector2, strong: bool) -> void:
	match fx:
		&"rose":   # белая роза: короткий укол света и лепестки
			CombatFX.burst(pos, Color(1.0, 0.92, 0.94), 8 if strong else 5, 55.0, 40.0, 0.5)
			CombatFX.thrust(pos - Vector2(player.facing * 8.0, 0), player.facing, 18.0, Color(1, 0.95, 0.9))
		&"censer":   # кадильная булава: тяжёлый удар, кольцо дыма и вспышка мефирита
			CombatFX.dust(pos + Vector2(0, 6), 1.1, Color(0.62, 0.6, 0.55))
			CombatFX.burst(pos, Color(0.45, 0.95, 0.85), 12, 50.0, -30.0, 0.6)
			CombatFX.shake(0.35 if strong else 0.2)
			CombatFX.hit_stop(0.06)
		&"halberd":   # алебарда: широкая искра по дуге
			CombatFX.slash(pos, player.facing, 16.0, Color(0.95, 0.85, 0.65), -1.2, 1.2, 4.0)
		&"wand":   # жезл: эфирные звёздочки
			CombatFX.burst(pos, Color(0.55, 0.9, 1.0), 10, 45.0, -20.0, 0.55)


# ---------------------------------------------------------------- уклонение

func can_dodge(in_air := false) -> bool:
	if parry.is_vulnerable():
		return false
	if in_air:
		return player.movement.can_air_dash() and stats.has_stamina(air_dash_stamina * stats.dodge_cost_mult)
	return _dodge_cd <= 0.0 and stats.has_stamina(dodge_stamina * stats.dodge_cost_mult)


func begin_dodge(in_air := false) -> void:
	_dodge_cd = dodge_cooldown
	spend_stamina((air_dash_stamina if in_air else dodge_stamina) * stats.dodge_cost_mult)
	AudioManager.play_sfx(&"air_dash" if in_air else &"dodge", 0.08)


# ---------------------------------------------------------------- повязки

func use_bandage() -> bool:
	if stats.current_health >= stats.max_health:
		GameEvents.message("Раны не требуют перевязки.")
		return false
	if not Progress.remove_item(&"bandage"):
		GameEvents.message("Повязок не осталось.")
		return false
	stats.heal(bandage_heal)
	AudioManager.play_sfx(&"bandage", 0.05)
	return true


# ---------------------------------------------------------------- получение урона

## Hurtbox героя пересылает сюда удар. true — урон принят.
func receive_hit(hit: Dictionary) -> bool:
	if stats.is_defeated:
		return false
	var src: Node = hit.get("source")
	var from_front := true
	if src is Node2D:
		var dx := (src as Node2D).global_position.x - player.global_position.x
		var proj: Variant = hit.get("projectile")
		if proj is Node2D:
			dx = (proj as Node2D).global_position.x - player.global_position.x
		from_front = dx == 0.0 or signf(dx) == player.facing
	# парирование и отражение снарядов — раньше неуязвимости: окно парирования сильнее блока
	if parry.try_parry(hit, from_front):
		mark_combat()
		return false
	if is_invulnerable():
		if player.magic.has_shell():
			player.magic.absorb(hit)
		return false
	var amount: float = hit.get("damage", 0.0)
	if hit.get("kind", &"melee") in [&"melee", &"contact", &"parry"]:
		amount *= 1.0 - stats.phys_defense
	if parry.is_vulnerable():
		amount *= parry.fail_damage_mult
	mark_combat()
	if player.states.is_state(PlayerStateMachine.State.BLOCK) and from_front and hit.get("kind") != &"wave" and hit.get("kind") != &"pillar":
		AudioManager.play_sfx(&"block", 0.08)
		CombatFX.spark(player.global_position + Vector2(player.facing * 12, -24), Color(1.0, 0.85, 0.6), 0.7)
		CombatFX.shake(0.15)
		player.block_flash()
		if not spend_stamina(block_stamina_per_hit):
			player.end_block()  # блок пробит — удар проходит полностью
		else:
			amount *= block_damage_taken
			player.velocity.x = -player.facing * 60.0
			if amount > 0.0:
				stats.take_damage(amount)
			return true
	stats.take_damage(amount)
	AudioManager.play_sfx(&"hurt", 0.08)
	CombatFX.hit_stop(0.07)
	CombatFX.shake(0.3)
	if not stats.is_defeated:
		_invuln = hurt_invulnerability
		var kb: Vector2 = hit.get("knockback", Vector2(90, -120))
		player.take_knockback(kb)
	return true


func reset() -> void:
	_invuln = 0.0
	_dodge_cd = 0.0
	_recovery = 0.0
	combo_step = 0
	air_attack = false
	combo_queued = false
	counter_attack = false
	current_step = {}
	parry.reset()
	player.visual_root.modulate.a = 1.0
	cooldowns_changed.emit()
