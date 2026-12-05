class_name Act2Foe
extends EnemyBase
## Противники второго акта (этап 07), надстройка над EnemyBase: те же замах → удар → восстановление,
## парирование, цепи VINCULA, отвлечение на IMAGO. Архетип задаёт особое поведение:
##   choir   — хоровая сестра: держит дистанцию, чередует сферу (каждая вторая отражаемая) и гимн —
##             зону под героем; не больше 2 зон хора в комнате одновременно.
##   undead  — нежить деревни (только в состоянии C): рваный шаг, рывки и замирания, мало здоровья.
##   acolyte — светоносный аколит: световой барьер спереди (держит 80% урона), LUMEN рушит барьер
##             и сбивает с ног; столб света под героем.
##   confessor — исповедник Люция: элита с полосой здоровья, связка ударов (жёлтые — парируемые)
##             и печать; после первой победы не возвращается (флаг, а не список убитых).

@export_enum("choir", "undead", "acolyte", "confessor", "plain") var archetype := "plain"
@export var keep_distance := 90.0
@export var bolt_speed := 130.0
@export var zone_damage := 14.0
## Исповедник: заголовок полосы здоровья.
@export var bar_title := "Исповедник Люция"

var _casts := 0
var _barrier := 0.0
var _barrier_fx: Node2D
var _jitter := 0.0
var _lurch := 0.0
var _bar_shown := false


func _ready() -> void:
	if archetype == "confessor" and Progress.is_done(_elite_key()):
		queue_free()
		return
	super._ready()
	if archetype == "acolyte":
		_barrier_fx = _Barrier.new()
		_barrier_fx.position = Vector2(14, -22)
		add_child(_barrier_fx)
		_barrier = 1.0
	if archetype == "confessor":
		health.health_changed.connect(func(c: float, m: float) -> void:
			if _bar_shown:
				GameEvents.boss_health.emit(c, m))


func _elite_key() -> String:
	var room := owner
	var rid := String(room.get(&"room_id")) if room and &"room_id" in room else "?"
	return "elite/%s/%s" % [rid, name]


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	match archetype:
		"undead":
			_jitter += delta
			if state != State.DEFEATED:
				sprite.position.x = sin(_jitter * 23.0) * (1.0 if fmod(_jitter, 1.7) < 0.3 else 0.0)
				sprite.rotation = sin(_jitter * 7.0) * 0.06
		"acolyte":
			if _barrier < 1.0 and state != State.DEFEATED:
				_barrier = minf(1.0, _barrier + delta / 6.0)   # барьер восстанавливается за 6 с
			if _barrier_fx:
				_barrier_fx.visible = _barrier >= 1.0 and state != State.DEFEATED
				_barrier_fx.position.x = 14.0 * facing
		"confessor":
			if not _bar_shown and state in [State.ALERT, State.CHASE, State.ATTACK]:
				_bar_shown = true
				GameEvents.boss_started.emit(self, bar_title)
				GameEvents.boss_health.emit(health.current, health.max_health)


func _chase(to_player: Vector2, delta: float) -> void:
	match archetype:
		"choir", "acolyte":
			var dist := absf(to_player.x)
			if dist < keep_distance - 20.0:
				_walk(-signf(to_player.x), move_speed)
				_set_facing(signf(to_player.x))
			elif dist > attack_range - 10.0:
				_walk(signf(to_player.x), move_speed)
			else:
				velocity.x = 0.0
				_set_facing(signf(to_player.x))
				_play(&"idle")
		"undead":
			# рывок — замирание — рывок: непредсказуемая пластика, но без телепортов
			_lurch -= delta
			if _lurch <= 0.0:
				_lurch = randf_range(0.35, 0.9)
			var k := 1.6 if _lurch > 0.5 else (0.0 if _lurch < 0.15 else 0.7)
			_walk(signf(to_player.x), move_speed * k)
		_:
			super._chase(to_player, delta)


func _attack_reach() -> float:
	if archetype in ["choir", "acolyte"]:
		return attack_range
	return super._attack_reach()


func _start_windup() -> void:
	if archetype in ["choir", "acolyte"]:
		_casts += 1
		_struck = false
		_atk = {"parryable": false, "windup": windup_time}
		telegraph.visible = true
		telegraph.modulate.a = 0.0
		create_tween().tween_property(telegraph, "modulate:a", 1.0, windup_time * 0.6)
		_flash(Color(1.6, 1.5, 2.0), windup_time)
		_play(&"cast" if sprite.sprite_frames.has_animation(&"cast") else &"idle")
		AudioManager.play_sfx(&"choir_hum" if archetype == "choir" else &"enemy_windup", 0.1, -6.0)
		return
	super._start_windup()


func _do_attack() -> void:
	match archetype:
		"choir":
			if _casts % 2 == 0 and _zones_in_room() < 2:
				_zone(&"hymn", Vector2(40, 64), 1.0, 0.45)
			else:
				_orb(_casts % 4 == 1)
		"acolyte":
			if _casts % 2 == 0:
				_zone(&"sunbeam", Vector2(36, 120), 1.0, 0.5)
			else:
				_orb(false)
		_:
			super._do_attack()


func _orb(deflectable_: bool) -> void:
	var col := Color(0.85, 0.8, 1.0) if archetype == "choir" else Color(1.0, 0.95, 0.7)
	var b := AetherBolt.make(&"orb", col, deflectable_)
	var origin := global_position + Vector2(facing * 14.0, -30.0)
	var target := (player.global_position + Vector2(0, -18)) if player else origin + Vector2(facing * 100, 0)
	b.direction = (target - origin).normalized()   # направление фиксируется в момент выпуска
	b.speed = bolt_speed
	b.damage = damage
	b.source = self
	b.global_position = origin
	get_parent().add_child(b)
	AudioManager.play_sfx(&"husk_cast", 0.08)


func _zone(style: StringName, size: Vector2, warn: float, act: float) -> void:
	if player == null:
		return
	var z := HazardZone.new()
	z.style = style
	z.size = size
	z.warn = warn
	z.active = act
	z.damage = zone_damage
	z.add_to_group(&"choir_zone")
	# позиция берётся один раз — под героем в момент выпуска
	z.global_position = Vector2(player.global_position.x, player.global_position.y)
	get_parent().add_child(z)


func _zones_in_room() -> int:
	var n := 0
	for z in get_tree().get_nodes_in_group(&"choir_zone"):
		if z.get_parent() == get_parent():
			n += 1
	return n


func receive_hit(hit: Dictionary) -> bool:
	if archetype == "acolyte" and state != State.DEFEATED:
		var light: bool = hit.get("element", &"") == &"light"
		var from_front := signf(float((hit.get("position", global_position) as Vector2).x) - global_position.x) == facing
		if light and _barrier >= 1.0:
			_barrier = 0.0   # LUMEN рушит барьер и сбивает аколита с ног
			CombatFX.burst(global_position + Vector2(facing * 14, -24), Color(1.0, 0.95, 0.7), 16, 40.0, -10.0, 0.6)
			AudioManager.play_sfx(&"illusion_break", 0.05, -4.0)
		elif _barrier >= 1.0 and from_front and hit.get("kind", &"melee") != &"spell_dot":
			hit = hit.duplicate()
			hit["damage"] = float(hit.get("damage", 0.0)) * 0.2
			hit["stagger"] = 0.5
			CombatFX.spark(global_position + Vector2(facing * 14, -24), Color(1.0, 0.95, 0.7), 0.7)
			AudioManager.play_sfx(&"block", 0.1, -8.0)
	return super.receive_hit(hit)


func _on_died() -> void:
	if archetype == "confessor":
		Progress.mark_done(_elite_key())
		GameEvents.boss_ended.emit()
	if _barrier_fx:
		_barrier_fx.visible = false
	sprite.position = Vector2.ZERO
	sprite.rotation = 0.0
	super._on_died()


class _Barrier extends Node2D:
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		var a := 0.45 + 0.15 * sin(_t * 6.0)
		draw_rect(Rect2(-2, -20, 4, 40), Color(1.0, 0.95, 0.7, a))
		for i in 5:
			var y := -18.0 + i * 9.0 + fmod(_t * 12.0, 9.0)
			draw_line(Vector2(-3, y), Vector2(3, y - 2), Color(1, 1, 0.9, a), 1.0)
