class_name Encounter
extends Node2D
## Арена обычного боя: герой входит в Trigger → решётки закрываются, противники из Enemies
## просыпаются; все повержены → решётки открываются. Пройденная арена помнится, пока герой
## жив (Progress.killed), — как и обычные противники; после поражения бой повторяется.
## Арена с reward_key (испытание) помнится навсегда: награда выдаётся один раз.

signal started
signal cleared

@export var gates: Array[NodePath] = []
## Обучающие подсказки первого боя (ЛКМ → ПКМ → Shift).
@export var tutorial := false
## Начинать по триггеру (false — только вызовом start(), например от мишени).
@export var start_on_trigger := true
@export var music: StringName = &"fight"
@export var after_music: StringName = &"dungeon"
@export var clear_lines: PackedStringArray = []
## Испытание: волны противников (дети Enemies с метой wave = 0, 1, 2…) и награда за прохождение.
@export var reward: Dictionary = {}
@export var permanent := false
var _wave := 0
var _waves := 1

var running := false
var _left := 0

@onready var enemies: Node2D = $Enemies


func _ready() -> void:
	if _is_cleared():
		for e in enemies.get_children():
			e.queue_free()
		for g in _gates():
			g.open(false)
		return
	for e in enemies.get_children():
		if e is EnemyBase:
			_waves = maxi(_waves, int(e.get_meta(&"wave", 0)) + 1)
			e.defeated.connect(_on_enemy_defeated)
			if int(e.get_meta(&"wave", 0)) > 0:
				e.visible = false
				e.process_mode = Node.PROCESS_MODE_DISABLED
	_left = _wave_count(0)
	var trig := get_node_or_null(^"Trigger") as Area2D
	if trig and start_on_trigger:
		trig.collision_layer = 0
		trig.collision_mask = 1 << 1
		trig.body_entered.connect(func(b: Node) -> void:
			if b.is_in_group(&"player"):
				start())


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "%s/%s/cleared" % [rid, name]


func _is_cleared() -> bool:
	return Progress.is_done(_key()) if permanent else Progress.is_killed(_key())


func _wave_count(w: int) -> int:
	var n := 0
	for e in enemies.get_children():
		if e is EnemyBase and int(e.get_meta(&"wave", 0)) == w:
			n += 1
	return n


func _gates() -> Array:
	var out := []
	for p in gates:
		var g := get_node_or_null(p)
		if g:
			out.append(g)
	return out


func start() -> void:
	if running or _is_cleared() or _left == 0:
		return
	running = true
	for g in _gates():
		g.close()
	for e in enemies.get_children():
		if e is EnemyBase and int(e.get_meta(&"wave", 0)) == 0:
			e.activate()
	if music != &"":
		AudioManager.play_music(music, 0.8)
	started.emit()
	if tutorial:
		_run_tutorial()


func _run_tutorial() -> void:
	GameEvents.hint("{attack} — атака, нажимай в ритм для связки.", 0.0)
	await get_tree().create_timer(5.0).timeout
	if not running:
		return
	GameEvents.hint("{block} в момент удара — парирование. Удерживать — блок.", 0.0)
	await get_tree().create_timer(7.0).timeout
	if not running:
		return
	GameEvents.hint("{dodge} — уклонение.", 7.0)


func _on_enemy_defeated(_e: EnemyBase) -> void:
	_left -= 1
	if _left > 0:
		return
	if _wave + 1 < _waves:
		_next_wave()
		return
	running = false
	if permanent:
		Progress.mark_done(_key())
	else:
		Progress.mark_killed(_key())
	for id in reward:
		Progress.add_item(StringName(id), int(reward[id]))
		GameEvents.item_picked.emit(StringName(id), int(reward[id]))
	if not reward.is_empty():
		Progress.add_xp(60, "испытание")
		SaveSystem.autosave("испытание")
	await get_tree().create_timer(0.8).timeout
	for g in _gates():
		g.open()
	if tutorial:
		GameEvents.hide_hint()
	if after_music != &"":
		AudioManager.play_music(after_music, 2.0)
	cleared.emit()


func _next_wave() -> void:
	_wave += 1
	GameEvents.message("Волна %d из %d" % [_wave + 1, _waves])
	await get_tree().create_timer(1.2).timeout
	for e in enemies.get_children():
		if e is EnemyBase and int(e.get_meta(&"wave", 0)) == _wave:
			e.visible = true
			e.process_mode = Node.PROCESS_MODE_INHERIT
			CombatFX.burst(e.global_position + Vector2(0, -20), Color(0.5, 0.9, 0.85), 18, 50.0, -20.0, 0.7)
			e.activate()
	_left = _wave_count(_wave)
