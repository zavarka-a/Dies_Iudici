class_name LuciusArena
extends Node2D
## Алтарный зал Апостола (этап 07, §29/§30/§33/§40). Вступление с диалогом, сцена превращения,
## победа, награда, открытие лаборатории. Повторная попытка: вступление и превращение короче
## (Ctrl пропускает и полную версию).

@export var boss_path: NodePath
@export var entrance_gate: NodePath
@export var exit_gate: NodePath
@export var floor_y := 0.0
@export var arena_rect := Rect2()
@export var lighting_path: NodePath
## Узлы, которые во второй фазе гаснут (свечи) / теряют свечение (витраж) / проявляются (трещины).
@export var candles: Array[NodePath] = []
@export var window_path: NodePath
@export var cracks_path: NodePath
@export var reward_items: Dictionary = {"apostle_seal": 1}
@export var reward_equipment: Array[StringName] = [&"false_halo_shard"]
@export var reward_gold := 260
@export var xp_reward := 600
## false — скрытый босс первого уровня: без сюжетных диалогов вступления и победы
## (они относятся ко второму акту), только титул, бой и превращение.
@export var story_dialogue := true
@export var after_music: StringName = &"lab"

const INTRO_SEEN := "lucius_intro_seen"
const TRANSFORM_SEEN := "lucius_transform_seen"
const L := "Люций"
const H := "Герой"
const INTRO := [
	[L, "Тебе сюда нельзя."],
	[H, "Где моя сестра?"],
	[L, "Так это ты."],
	[H, "Ты знаешь, кто я?"],
	[L, "Мне сказали, что ты не пережил падение."],
	[H, "Где она?"],
	[L, "Жива. Насколько мне известно."],
	[H, "Отведи меня к ней."],
	[L, "Боюсь, сейчас это невозможно."],
	[H, "Тогда я найду её сам."],
	[L, "Ты не первый, кто пытается сюда пройти."],
]
const INTRO_LAST := [L, "Но раз ты действительно выжил... пожалуй, мне стоит взглянуть на тебя внимательнее."]
const VICTORY := [
	[H, "Где она?"],
	[L, "За алтарём."],
	[H, "Что ты с ней сделал?"],
	[L, "Посмотри сам."],
]

var _started := false
@onready var boss: Lucius = get_node_or_null(boss_path)


func _ready() -> void:
	if WorldState.flag("lucius_defeated"):
		if boss:
			boss.queue_free()
		get_node(entrance_gate).open(false)
		get_node(exit_gate).open(false)
		_apply_phase2_look(0.0, true)
		return
	boss.arena_left = arena_rect.position.x
	boss.arena_right = arena_rect.end.x
	boss.floor_y = floor_y
	boss.defeated.connect(_on_defeated)
	boss.phase_changed.connect(_on_phase)
	var trig := $Trigger as Area2D
	trig.collision_layer = 0
	trig.collision_mask = 1 << 1
	trig.body_entered.connect(func(b: Node) -> void:
		if b.is_in_group(&"player"):
			_intro())
	var cr := get_node_or_null(cracks_path) as CanvasItem
	if cr:
		cr.modulate.a = 0.0


func _ctx() -> Array:
	var main := get_tree().get_first_node_in_group(&"main")
	return [main, main.get_player(), owner.get_camera(), main.cinematic]


func _say(lines: Array, cin: Node) -> void:
	for l in lines:
		if cin.skipped:
			Dialogue.clear()
			return
		Dialogue.say([l])
		while Dialogue.is_showing() and not cin.skipped:
			await get_tree().process_frame


func _intro() -> void:
	if _started:
		return
	_started = true
	var c := _ctx()
	var player: PlayerController = c[1]
	var cam: GameCamera = c[2]
	var cin = c[3]
	player.set_control_enabled(false)
	get_node(entrance_gate).close()
	AudioManager.stop_music(1.5)
	GameState.change_state(GameState.State.CUTSCENE)
	await cin.bars(true)
	var altar := Vector2(boss.global_position.x, floor_y - 70.0)
	cam.take_control(altar, 70.0)
	if story_dialogue and not Progress.is_done(INTRO_SEEN):
		await cin.wait(1.2)
		boss.turn_to(player.global_position.x)
		await cin.wait(0.6)
		await _say(INTRO, cin)
		if not cin.skipped:
			boss.human.play(&"raise")   # откладывает книгу, берёт жезл
			await cin.wait(0.5)
			await _say([INTRO_LAST], cin)
		Progress.mark_done(INTRO_SEEN)
	else:
		boss.turn_to(player.global_position.x)
		await cin.wait(0.6)
	if not cin.skipped:
		await cin.title_card("L U C I U S", "Верховный апостол Чумы", 1.6)
	boss.turn_to(player.global_position.x)
	if cin.skipped:
		cin.clear()
	else:
		await cin.bars(false)
	if GameState.is_state(GameState.State.CUTSCENE):
		GameState.change_state(GameState.State.GAMEPLAY)
	GameEvents.boss_started.emit(boss, boss.title)
	AudioManager.play_music(&"lucius_p1", 0.4)
	cam.release_control()
	cam.enter_boss_room(owner.get_camera_rect())
	player.set_control_enabled(true)
	boss.begin_fight()


## Переход (§33): ~8 с в первый раз, ~3 с при повторе. Урон в это время не проходит,
## управление героем не отнимается — сцена идёт в бою (герой лишь видит её).
func _on_phase(p: int) -> void:
	if p != 2:
		return
	var c := _ctx()
	var cam: GameCamera = c[2]
	var short := Progress.is_done(TRANSFORM_SEEN)
	var hud := get_tree().get_first_node_in_group(&"hud")
	AudioManager.stop_music(1.0)
	# отступает к алтарю
	var altar_x := clampf(arena_rect.end.x - 90.0, arena_rect.position.x + 60, arena_rect.end.x - 60)
	var tw := create_tween()
	tw.tween_property(boss, "global_position:x", altar_x, 0.9 if not short else 0.4).set_trans(Tween.TRANS_SINE)
	cam.take_control(Vector2(altar_x - 30.0, floor_y - 80.0), 70.0)
	_flicker(3.0 if not short else 1.2)
	if not short:
		await get_tree().create_timer(1.0).timeout
		boss.human.play(&"look")
		Dialogue.say([[L, "Не сейчас."]])
		await get_tree().create_timer(2.0).timeout
		boss.human.play(&"raise")
		CombatFX.burst(boss.global_position + Vector2(0, -70), Color(1.0, 0.85, 0.45), 20, 50.0, -10.0, 0.6)
		Dialogue.say([[L, "Я всё ещё могу это удержать."]])
		await get_tree().create_timer(2.0).timeout
	cam.take_control(Vector2(altar_x - 30.0, floor_y - 100.0), 110.0)
	_apply_phase2_look(2.5, false)
	CombatFX.shake(0.5)
	await boss.swap_to_vessel(2.0 if not short else 1.0)
	CombatFX.shake(0.7)
	AudioManager.play_sfx(&"boss_roar", 0.0)
	Progress.mark_done(TRANSFORM_SEEN)
	if hud and hud.has_method(&"show_banner"):
		hud.show_banner("LUCIUS — VAS PESTIS · Люций, сосуд Чумы", Color(0.65, 0.8, 1.0))
	GameEvents.boss_started.emit(boss, boss.title2)
	GameEvents.boss_health.emit(boss.health.current, boss.health.max_health)
	AudioManager.play_music(&"lucius_p2", 1.5)
	await get_tree().create_timer(0.8).timeout
	cam.release_control()
	cam.enter_boss_room(owner.get_camera_rect())
	boss.end_transform()


func _flicker(time: float) -> void:
	var lit := get_node_or_null(lighting_path)
	if lit == null:
		return
	var steps := int(time / 0.15)
	for i in steps:
		for l in lit.get_children():
			if l is PointLight2D:
				(l as PointLight2D).visible = randf() > 0.35
		await get_tree().create_timer(0.15).timeout
	for l in lit.get_children():
		if l is PointLight2D:
			(l as PointLight2D).visible = true


## Вторая фаза: тёплый свет остывает, часть свечей гаснет, витраж тускнеет, проступают трещины.
func _apply_phase2_look(t: float, instant: bool) -> void:
	var lit := get_node_or_null(lighting_path)
	var tw := create_tween().set_parallel(true) if not instant else null
	if lit:
		for l in lit.get_children():
			if l is PointLight2D:
				if instant:
					l.color = Color(0.5, 0.62, 0.95)
				else:
					tw.tween_property(l, "color", Color(0.45, 0.6, 1.0), t)
		var mod := lit.get_node_or_null(^"Ambient") as CanvasModulate
		if mod:
			var to := mod.color.darkened(0.2).lerp(Color(0.35, 0.45, 0.75), 0.35)
			if instant:
				mod.color = to
			else:
				tw.tween_property(mod, "color", to, t)
	for i in candles.size():
		var n := get_node_or_null(candles[i]) as CanvasItem
		if n and i % 2 == 0:
			if instant:
				n.visible = false
			else:
				tw.tween_property(n, "modulate:a", 0.0, t * 0.6)
	var win := get_node_or_null(window_path) as CanvasItem
	if win:
		if instant:
			win.modulate = Color(0.45, 0.5, 0.65)
		else:
			tw.tween_property(win, "modulate", Color(0.45, 0.5, 0.65), t)
	var cr := get_node_or_null(cracks_path) as CanvasItem
	if cr and not WorldState.flag("lucius_defeated"):
		if instant:
			cr.modulate.a = 1.0
		else:
			tw.tween_property(cr, "modulate:a", 1.0, t)


func _on_defeated() -> void:
	GameEvents.boss_ended.emit()
	AudioManager.stop_music(3.0)
	var c := _ctx()
	var player: PlayerController = c[1]
	var cam: GameCamera = c[2]
	var cin = c[3]
	await get_tree().create_timer(1.2).timeout
	player.set_control_enabled(false)
	GameState.change_state(GameState.State.CUTSCENE)
	await cin.bars(true)
	cam.take_control(boss.global_position.lerp(player.global_position, 0.5) + Vector2(0, -50), 60.0)
	if story_dialogue:
		await _say(VICTORY, cin)
	if not cin.skipped:
		await cin.wait(1.2)   # Люций больше не отвечает
	if cin.skipped:
		cin.clear()
	else:
		await cin.bars(false)
	if GameState.is_state(GameState.State.CUTSCENE):
		GameState.change_state(GameState.State.GAMEPLAY)
	WorldState.set_flag("lucius_defeated")
	Progress.mark_done("%s/boss_defeated" % String(owner.get(&"room_id")))
	for id in reward_items:
		Progress.add_item(StringName(id), int(reward_items[id]))
		GameEvents.item_picked.emit(StringName(id), int(reward_items[id]))
	for e in reward_equipment:
		Progress.give_equipment(e, false)
		GameEvents.item_picked.emit(e, 1)
	Progress.add_gold(reward_gold)
	Progress.add_xp(xp_reward, "Апостол Люций повержен")
	Progress.unlock_archive(&"boss_lucius")
	get_node(exit_gate).open()
	cam.release_control()
	player.set_control_enabled(true)
	SaveSystem.autosave("победа над Люцием")
	if after_music != &"":
		AudioManager.play_music(after_music, 3.0)
