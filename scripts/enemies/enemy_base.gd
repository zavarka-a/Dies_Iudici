class_name EnemyBase
extends CharacterBody2D
## Базовый противник (scenes/enemies/enemy_base.tscn). Простой предсказуемый автомат:
## IDLE → PATROL → ALERT → CHASE → ATTACK (замах → удар) → RECOVERY, плюс HURT и DEFEATED.
## Не падает с уступов (луч вперёд-вниз), не проходит сквозь стены, после поражения
## отключает все области. Наследники переопределяют _do_attack() (дальний бой и т.п.).
## Этап 05: у каждого противника уникальный id (комната + путь узла) — побеждённый не возвращается,
## пока герой не погибнет (Progress.killed). Ближние удары можно парировать: противник
## получает часть урона и оглушение. С побеждённых падает золото, герой получает опыт.

signal defeated(enemy: EnemyBase)

enum State { IDLE, PATROL, ALERT, CHASE, ATTACK, RECOVERY, HURT, DEFEATED }

@export var display_name := "Противник"
@export_group("Stats")
@export var max_health := 45.0
@export var damage := 10.0
@export var move_speed := 55.0
@export var patrol_speed := 25.0
@export var gravity := 900.0
## Устойчивость к отбрасыванию (0 — летит, 1 — стоит как скала).
@export_range(0.0, 1.0) var poise := 0.3
@export_group("AI")
@export var detect_range := 150.0
@export var lose_range := 260.0
@export var attack_range := 30.0
## Допуск по высоте для атаки (дальнобойным — больше: стреляют с помоста вниз).
@export var attack_height := 40.0
@export var alert_time := 0.45
## Замах: видимое предупреждение перед ударом.
@export var windup_time := 0.55
@export var active_time := 0.14
@export var recovery_time := 0.7
@export var patrol_distance := 40.0
## Активен сразу (false — ждёт activate() от арены).
@export var start_active := true
@export_group("Loot")
## Что выпадает: {"mephirite": 1}
@export var drops: Dictionary = {}
## Золото: случайно от x до y монет.
@export var gold_drop := Vector2i(2, 5)
@export var xp_reward := 12
@export_group("Act II")
## Этап 07: отвлекается на образ IMAGO (если тот ближе героя).
@export var distractible := true
## Множитель урона от света LUMEN (аколиты > 1) и оглушение от него, с (0 — нет).
@export var light_weakness := 1.0
@export var light_stagger := 0.0
## Насколько действует цепь VINCULA (0 — не действует, 1 — полностью).
@export_range(0.0, 1.0) var bind_resist_ratio := 1.0
## Удар, который можно парировать, светится жёлтым (общее правило игры).
@export var parry_glow := Color(2.2, 1.9, 0.9)

var state: State = State.IDLE
var facing := -1.0
var health: HealthComponent
var player: Node2D
var active := true
var _t := 0.0
var _home := Vector2.ZERO
var _patrol_dir := 1.0
var _flash_tw: Tween
var _hurt_time := 0.28
## Уникальный id для EnemyPersistence: «room_id/путь узла».
var uid := ""
## Этап 07: цепь VINCULA держит противника (секунды).
var _bound := 0.0
var _chain_fx: Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_area: Hitbox = $AttackArea
@onready var ledge_ray: RayCast2D = $LedgeRay
@onready var telegraph: Node2D = $Telegraph
@onready var audio: AudioStreamPlayer2D = $AudioStreamPlayer2D


func _ready() -> void:
	add_to_group(&"enemies")
	uid = persist_uid()
	if Progress.is_killed(uid):
		queue_free()
		return
	health = $HealthComponent
	health.max_health = max_health
	health.reset()
	health.died.connect(_on_died)
	hurtbox.receiver = self
	attack_area.damage = damage
	attack_area.source = self
	attack_area.parryable = true
	var acs := attack_area.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if acs and acs.shape:
		acs.shape = acs.shape.duplicate()  # у каждого противника своя зона удара
		if acs.shape is RectangleShape2D:
			_base_shape_size = (acs.shape as RectangleShape2D).size
	_base_area_pos = attack_area.position
	_home = global_position
	active = start_active
	telegraph.visible = false
	_set_facing(facing)
	_enter(State.IDLE)


func activate() -> void:
	active = true


func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		velocity.x = move_toward(velocity.x, 0.0, 600 * delta)
		velocity.y += gravity * delta
		move_and_slide()
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Node2D
	if not is_on_floor():
		velocity.y += gravity * delta
	if _bound > 0.0:
		_bound_tick(delta)
		move_and_slide()
		return
	_t += delta
	var focus := _focus()
	var to_player := (focus.global_position - global_position) if focus else Vector2(9999, 0)
	var dist := absf(to_player.x)
	var can_see := player != null and active and dist < detect_range and absf(to_player.y) < maxf(64.0, attack_height) and _player_alive()
	match state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 400 * delta)
			if can_see:
				_enter(State.ALERT)
			elif active and _t > 1.2 and patrol_distance > 0.0:
				_enter(State.PATROL)
		State.PATROL:
			if can_see:
				_enter(State.ALERT)
			else:
				if absf(global_position.x - _home.x) > patrol_distance and signf(global_position.x - _home.x) == _patrol_dir:
					_patrol_dir = -_patrol_dir
				_walk(_patrol_dir, patrol_speed)
				if _t > 3.0:
					_enter(State.IDLE)
		State.ALERT:
			velocity.x = move_toward(velocity.x, 0.0, 400 * delta)
			_set_facing(signf(to_player.x))
			if _t >= alert_time:
				_enter(State.CHASE)
		State.CHASE:
			if not _player_alive() or dist > lose_range:
				_enter(State.IDLE)
			elif dist <= _attack_reach() and absf(to_player.y) < attack_height:
				_enter(State.ATTACK)
			else:
				_chase(to_player, delta)
		State.ATTACK:
			_attack_tick(delta)
		State.RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, 500 * delta)
			if _t >= recovery_time:
				_enter(State.CHASE if _player_alive() else State.IDLE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 400 * delta)
			if _t >= _hurt_time:
				_hurt_time = 0.28
				sprite.speed_scale = 1.0
				_enter(State.CHASE)
	move_and_slide()


## Этап 07: цель внимания — герой или его образ IMAGO, если тот ближе.
func _focus() -> Node2D:
	if not distractible or player == null:
		return player
	var best := player
	var bd := player.global_position.distance_to(global_position)
	for d in get_tree().get_nodes_in_group(&"decoy"):
		var dd: float = (d as Node2D).global_position.distance_to(global_position)
		if dd < bd and dd < detect_range:
			best = d
			bd = dd
	return best


## VINCULA: эфирные цепи — ни шага, ни удара, пока держат. Замах прерывается.
func bind(seconds: float) -> void:
	if state == State.DEFEATED or bind_resist_ratio <= 0.0:
		return
	_bound = seconds * bind_resist_ratio
	telegraph.visible = false
	attack_area.deactivate()
	velocity.x = 0.0
	_play(&"hurt" if sprite.sprite_frames.has_animation(&"hurt") else &"idle")
	sprite.speed_scale = 0.2
	if _chain_fx == null:
		_chain_fx = _ChainMark.new()
		_chain_fx.position = Vector2(0, -22)
		add_child(_chain_fx)
	_chain_fx.visible = true
	_flash(Color(1.3, 1.1, 1.9), 0.4)


func _bound_tick(delta: float) -> void:
	_bound -= delta
	velocity.x = 0.0
	if _bound <= 0.0:
		sprite.speed_scale = 1.0
		if _chain_fx:
			_chain_fx.visible = false
		_enter(State.CHASE if _player_alive() else State.IDLE)


class _ChainMark extends Node2D:
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		for i in 10:
			var a := TAU * i / 10.0 + _t * 2.0
			var p := Vector2(cos(a) * 12.0, sin(a) * 4.0)
			draw_rect(Rect2(p - Vector2(1.5, 1), Vector2(3, 2)), Color(0.75, 0.65, 1.0, 0.85))


func _player_alive() -> bool:
	return player != null and player.get(&"stats") != null and not player.stats.is_defeated


## Наследники меняют манеру преследования (дальний бой держит дистанцию).
func _chase(to_player: Vector2, _delta: float) -> void:
	_walk(signf(to_player.x), move_speed)


func _walk(dir: float, speed: float) -> void:
	_set_facing(dir)
	ledge_ray.force_raycast_update()
	if is_on_wall() or (is_on_floor() and not ledge_ray.is_colliding()):
		velocity.x = 0.0  # не прыгаем в пропасть и не бьёмся о стену
		return
	velocity.x = dir * speed


func _set_facing(dir: float) -> void:
	if dir == 0.0:
		return
	facing = dir
	sprite.flip_h = dir < 0.0
	attack_area.position.x = absf(attack_area.position.x) * dir
	ledge_ray.position.x = absf(ledge_ray.position.x) * dir
	telegraph.position.x = absf(telegraph.position.x) * dir


func _enter(s: State) -> void:
	state = s
	_t = 0.0
	match s:
		State.IDLE, State.ALERT, State.RECOVERY:
			_play(&"idle")
		State.PATROL, State.CHASE:
			_play(&"walk")
		State.ATTACK:
			velocity.x = 0.0
			_start_windup()
		State.HURT:
			_play(&"hurt")


func _play(anim_name: StringName) -> void:
	if sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)
	elif anim_name == &"idle" and sprite.sprite_frames.has_animation(&"walk"):
		sprite.play(&"walk")
		sprite.pause()
		sprite.frame = 0


# ---------------------------------------------------------------- атака

## Набор атак (этап 04). Каждая — словарь:
##   anim — анимация удара (замах — anim + "_windup", если есть); range — с какой дистанции;
##   windup, active — время замаха и удара; damage — множитель урона; lunge — рывок вперёд;
##   size, offset — зона поражения; knockback; shake — тряска камеры; sfx; fx — "dust" | "wave".
## Пусто — старое поведение (рывок с хитбоксом сцены).
@export var attacks: Array[Dictionary] = []

var _struck := false
var _atk := {}
var _atk_i := 0
var _base_shape_size := Vector2.ZERO
var _base_area_pos := Vector2.ZERO


func _attack_reach() -> float:
	var r := attack_range
	for a in attacks:
		r = maxf(r, float(a.get("range", attack_range)))
	return r


## Следующая атака по кругу, подходящая по дистанции.
func _pick_attack(dist: float) -> Dictionary:
	if attacks.is_empty():
		return {}
	for k in attacks.size():
		var a: Dictionary = attacks[(_atk_i + k) % attacks.size()]
		if dist <= float(a.get("range", attack_range)):
			_atk_i = (_atk_i + k + 1) % attacks.size()
			return a
	return attacks[0]


func _windup_time() -> float:
	return float(_atk.get("windup", windup_time))


func _active_time() -> float:
	return float(_atk.get("active", active_time))


func _start_windup() -> void:
	_struck = false
	var dist := absf(player.global_position.x - global_position.x) if player else 0.0
	_atk = _pick_attack(dist)
	var w_anim := StringName(String(_atk.get("anim", "")) + "_windup")
	if _atk and sprite.sprite_frames.has_animation(w_anim):
		_play(w_anim)
	else:
		_play(&"windup" if sprite.sprite_frames.has_animation(&"windup") else &"idle")
	telegraph.visible = true
	telegraph.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(telegraph, "modulate:a", 1.0, _windup_time() * 0.6)
	# этап 07: парируемый удар светится жёлтым, непарируемый — холодным красным
	var can_parry := bool(_atk.get("parryable", true))
	_flash(parry_glow if can_parry else Color(1.9, 0.9, 0.9), _windup_time())
	AudioManager.play_sfx(&"enemy_windup", 0.1, -4.0)


func _attack_tick(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600 * delta)
	if not _struck and _t >= _windup_time():
		_struck = true
		telegraph.visible = false
		_do_attack()
	if _t >= _windup_time() + _active_time():
		_enter(State.RECOVERY)


## Ближний удар: анимация, рывок вперёд и зона поражения из набора атак.
func _do_attack() -> void:
	if _atk.is_empty():
		_play(&"walk")
		velocity.x = facing * 140.0
		attack_area.damage = damage
		attack_area.activate(active_time)
		AudioManager.play_sfx(&"enemy_strike", 0.1)
		return
	var anim_name := StringName(_atk.get("anim", "walk"))
	_play(anim_name if sprite.sprite_frames.has_animation(anim_name) else &"walk")
	velocity.x = facing * float(_atk.get("lunge", 0.0))
	var cs := attack_area.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is RectangleShape2D:
		(cs.shape as RectangleShape2D).size = _atk.get("size", _base_shape_size)
	var off: Vector2 = _atk.get("offset", _base_area_pos)
	attack_area.position = Vector2(absf(off.x) * facing, off.y)
	attack_area.damage = damage * float(_atk.get("damage", 1.0))
	attack_area.knockback = _atk.get("knockback", Vector2(150, -70))
	attack_area.parryable = bool(_atk.get("parryable", true))
	attack_area.activate(_active_time())
	AudioManager.play_sfx(StringName(_atk.get("sfx", "enemy_strike")), 0.1)
	var sh := float(_atk.get("shake", 0.0))
	if sh > 0.0:
		CombatFX.shake(sh)
	match String(_atk.get("fx", "")):
		"dust":
			CombatFX.dust(global_position + Vector2(facing * 22.0, 0.0), 1.0)
			CombatFX.dust(global_position + Vector2(facing * 46.0, 0.0), 0.7)
		"wave":
			CombatFX.spark(global_position + Vector2(facing * absf(off.x), off.y), Color(0.6, 1.0, 0.95), 1.0)


# ---------------------------------------------------------------- урон

## Hurtbox пересылает удар сюда.
func receive_hit(hit: Dictionary) -> bool:
	if state == State.DEFEATED:
		return false
	if not active:
		active = true
	var light: bool = hit.get("element", &"") == &"light"
	if light:
		hit = hit.duplicate()
		hit["damage"] = float(hit.get("damage", 0.0)) * light_weakness
	var hp_before: float = health.current
	health.take(hit.get("damage", 0.0), hit)
	CombatFX.damage_number(global_position + Vector2(0, -44), hp_before - health.current,
		Color(0.7, 1.0, 0.95) if hit.get("kind", &"melee") == &"spell" else Color(1.0, 0.92, 0.8))
	_flash(Color(3, 3, 3), 0.12)
	var kb: Vector2 = hit.get("knockback", Vector2.ZERO) * (1.0 - poise)
	velocity = Vector2(kb.x, minf(kb.y, 0.0) * 0.5)
	if state != State.DEFEATED and _bound <= 0.0:
		var stg := clampf(float(hit.get("stagger", 1.0)), 0.5, 3.0)
		if light and light_stagger > 0.0:
			stg = maxf(stg, light_stagger / 0.28)
		if state == State.ATTACK and _t < _windup_time() and poise >= 0.5 and stg < 1.6:
			pass  # тяжёлые противники не сбиваются с замаха (кроме удара булавой и света по аколиту)
		else:
			telegraph.visible = false
			_hurt_time = 0.28 * stg
			_enter(State.HURT)
	return true


## Удар отбит парированием: возвращённый урон и оглушение (окно для контратаки).
func parried(back: Dictionary, stagger: float) -> void:
	if state == State.DEFEATED:
		return
	receive_hit(back)
	if state == State.DEFEATED:
		return
	telegraph.visible = false
	attack_area.deactivate()
	_hurt_time = stagger * (1.0 - poise * 0.4)
	_enter(State.HURT)
	sprite.speed_scale = 0.3
	_flash(Color(2.2, 1.9, 0.9), 0.3)
	CombatFX.burst(global_position + Vector2(0, -34), Color(1.0, 0.85, 0.35), 10, 30.0, -10.0, 0.8)


func persist_uid() -> String:
	var room := owner
	if room and &"room_id" in room:
		return "%s/%s" % [room.room_id, room.get_path_to(self)]
	return str(get_path())


func _flash(col: Color, time: float) -> void:
	if _flash_tw:
		_flash_tw.kill()
	sprite.modulate = col
	_flash_tw = create_tween()
	_flash_tw.tween_property(sprite, "modulate", Color.WHITE, time)


func _on_died() -> void:
	_enter(State.DEFEATED)
	telegraph.visible = false
	attack_area.deactivate()
	hurtbox.set_deferred(&"monitorable", false)
	set_collision_layer_value(4, false)
	AudioManager.play_sfx(&"enemy_death", 0.08)
	CombatFX.shake(0.2)
	Progress.mark_killed(uid)
	Progress.add_xp(xp_reward, "противник")
	var kind := StringName(scene_file_path.get_file().get_basename())
	Progress.unlock_archive(StringName("foe_" + String(kind)))
	GameEvents.enemy_killed.emit(kind)
	_spawn_drops()
	defeated.emit(self)
	if sprite.sprite_frames.has_animation(&"death"):
		# своя анимация смерти (распад в эфир), затем угасание
		sprite.modulate = Color.WHITE
		_play(&"death")
		await sprite.animation_finished
		var tw2 := create_tween()
		tw2.tween_property(sprite, "modulate:a", 0.0, 0.3)
		await tw2.finished
		queue_free()
		return
	var poof := AnimatedSprite2D.new()
	poof.sprite_frames = load("res://resources/effects/aether_death_frames.tres")
	poof.position = Vector2(0, -28)
	add_child(poof)
	poof.play()
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(0.4, 0.9, 0.85, 0.0), 0.6)
	await poof.animation_finished
	queue_free()


func _spawn_drops() -> void:
	var i := 0
	var all := drops.duplicate()
	if gold_drop.y > 0:
		all["gold"] = randi_range(gold_drop.x, gold_drop.y)
	for id in all:
		var pickup: Node2D = load("res://scenes/objects/pickup.tscn").instantiate()
		pickup.set(&"item_id", StringName(id))
		pickup.set(&"amount", int(all[id]))
		pickup.set(&"persistent", false)
		pickup.position = global_position + Vector2(i * 14 - 6, -6)
		get_parent().add_child.call_deferred(pickup)
		i += 1
