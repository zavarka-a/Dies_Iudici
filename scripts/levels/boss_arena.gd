class_name BossArena
extends Node2D
## Арена Хранителя: вступление (камера на арену, музыка затихает, босс пробуждается,
## имя, тема босса, управление возвращается), бой, награда и открытие выхода.

@export var boss_path: NodePath
@export var entrance_gate: NodePath
@export var exit_gate: NodePath
@export var floor_y := 0.0
@export var arena_rect := Rect2()
@export var reward: Dictionary = {"mephirite": 3, "custos_shard": 1, "gold": 120}
@export var xp_reward := 250
## Свет комнаты, который во второй фазе холодеет (узел Lighting комнаты).
@export var lighting_path: NodePath
@export var victory_lines: PackedStringArray = []

var _started := false
@onready var boss: Custos = get_node_or_null(boss_path)


func _ready() -> void:
	if Progress.is_done(_key()):
		if boss:
			boss.queue_free()
		get_node(entrance_gate).open(false)
		get_node(exit_gate).open(false)
		return
	boss.arena_left = arena_rect.position.x
	boss.arena_right = arena_rect.end.x
	boss.floor_y = floor_y
	boss.defeated.connect(_on_boss_defeated)
	var pc := boss.get_node_or_null(^"BossPhaseController")
	if pc:
		pc.phase_changed.connect(_on_phase_changed)
	var trig := $Trigger as Area2D
	trig.collision_layer = 0
	trig.collision_mask = 1 << 1
	trig.body_entered.connect(func(b: Node) -> void:
		if b.is_in_group(&"player"):
			_intro())


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "%s/boss_defeated" % rid


## Первая встреча — вступительная катсцена (этап 04); повторные входы — короткое пробуждение.
const INTRO_SEEN := "custos_intro_seen"


func _intro() -> void:
	if _started:
		return
	_started = true
	var main := get_tree().get_first_node_in_group(&"main")
	var player: PlayerController = main.get_player()
	var cam: GameCamera = owner.get_camera()
	player.set_control_enabled(false)
	get_node(entrance_gate).close()
	AudioManager.stop_music(1.5)
	if not Progress.is_done(INTRO_SEEN):
		await _cutscene(main, player, cam)
		Progress.mark_done(INTRO_SEEN)
	else:
		cam.take_control(Vector2(arena_rect.get_center().x, floor_y - 90.0), 140.0)
		await get_tree().create_timer(1.2).timeout
		await boss.awaken()
	GameEvents.boss_started.emit(boss, boss.title)
	AudioManager.play_music(&"boss", 0.4)
	await get_tree().create_timer(0.6).timeout
	cam.release_control()
	cam.enter_boss_room(owner.get_camera_rect())
	player.set_control_enabled(true)
	boss.begin_fight()


## Короткое предупреждение Хранителя перед первым боем (этап 06). Герой не отвечает.
## Ctrl пропускает и речь, и сцену. Пока идёт речь, ни герой, ни босс не атакуют: бой
## начинается только после begin_fight().
const SPEECH := [["Стой. Дальше нельзя.", 0.0], ["Разворачивайся. Здесь давно никто не проходит.", 0.0], ["Я предупредил.", 0.7]]


func _speech(cin: Node, player: Node2D) -> void:
	if cin.skipped:
		return
	boss.call(&"_face", signf(player.global_position.x - boss.global_position.x))
	var cam: GameCamera = owner.get_camera()
	cam.take_control(boss.global_position.lerp(player.global_position, 0.25) + Vector2(0, -60), 60.0)
	for line in SPEECH:
		if float(line[1]) > 0.0:
			await cin.wait(float(line[1]))   # короткая пауза перед последней фразой
		if cin.skipped:
			break
		var tw := create_tween()   # голова чуть подаётся вперёд на каждой фразе
		tw.tween_property(boss.sprite, "position:y", boss.sprite.position.y + 2.0, 0.18)
		tw.tween_property(boss.sprite, "position:y", boss.sprite.position.y, 0.3)
		Dialogue.say([["Хранитель", String(line[0])]])
		while Dialogue.is_showing() and not cin.skipped:
			await get_tree().process_frame
		if cin.skipped:
			Dialogue.clear()
	Progress.mark_done("custos_speech_heard")


## Катсцена: полосы → камера к спящему Хранителю, дрожит свод, эфир стягивается →
## пробуждение (рёв, вспышка) → титул → полосы уходят. Ctrl пропускает.
func _cutscene(main: Node, player: PlayerController, cam: GameCamera) -> void:
	var cin = main.cinematic
	GameState.change_state(GameState.State.CUTSCENE)
	await cin.bars(true)
	cam.take_control(player.global_position + Vector2(40, -40), 90.0)
	await cin.wait(0.6)
	var center := Vector2(arena_rect.get_center().x, floor_y - 90.0)
	cam.take_control(center, 55.0)
	var t := 0.0
	while t < 2.6 and not cin.skipped:
		await get_tree().create_timer(0.35).timeout
		t += 0.35
		CombatFX.shake(0.08 + t * 0.03)
		CombatFX.dust(Vector2(randf_range(arena_rect.position.x + 20, arena_rect.end.x - 20), arena_rect.position.y + 8), 0.5, Color(0.5, 0.55, 0.58))
		CombatFX.spark(boss.global_position + Vector2(randf_range(-50, 50), randf_range(-90, -20)), Color(0.6, 1.0, 0.95), 0.6)
		AudioManager.play_sfx(&"stone_hit", 0.2, -10.0)
	cin.flash(0.75, 0.6)
	CombatFX.shake(0.8)
	await boss.awaken()
	await _speech(cin, player)
	if not cin.skipped:
		await cin.title_card("CUSTOS", "Хранитель забытого прохода", 1.6)
	if cin.skipped:
		cin.clear()
	else:
		await cin.bars(false)
	if GameState.is_state(GameState.State.CUTSCENE):
		GameState.change_state(GameState.State.GAMEPLAY)


func _on_boss_defeated() -> void:
	Progress.mark_done(_key())
	GameEvents.boss_ended.emit()
	AudioManager.stop_music(2.5)
	AudioManager.play_sfx(&"victory", 0.0)
	await get_tree().create_timer(1.0).timeout
	for id in reward:
		Progress.add_item(StringName(id), int(reward[id]))
		GameEvents.item_picked.emit(StringName(id), int(reward[id]))
	Progress.add_xp(xp_reward, "Хранитель повержен")
	Progress.unlock_archive(&"boss_custos")
	get_node(exit_gate).open()
	_restore_light()
	SaveSystem.autosave("победа над Хранителем")
	AudioManager.play_music(&"forest", 3.0)


var _light_base: Dictionary = {}


## Фаза 2: тёплые факелы гаснут до синего, окружение темнеет.
func _on_phase_changed(phase: int) -> void:
	if phase != 2:
		return
	var lit := get_node_or_null(lighting_path)
	if lit == null:
		return
	var tw := create_tween().set_parallel(true)
	for l in lit.get_children():
		if l is PointLight2D:
			_light_base[l] = [l.color, l.energy]
			tw.tween_property(l, "color", Color(0.4, 0.6, 1.0), 1.2)
			tw.tween_property(l, "energy", l.energy * 1.15, 1.2)
	var mod := lit.get_node_or_null(^"Ambient") as CanvasModulate
	if mod:
		_light_base[mod] = [mod.color, 0.0]
		tw.tween_property(mod, "color", mod.color.darkened(0.25).lerp(Color(0.35, 0.45, 0.75), 0.3), 1.2)


func _restore_light() -> void:
	var tw: Tween = null
	for n in _light_base:
		if not is_instance_valid(n):
			continue
		if tw == null:
			tw = create_tween().set_parallel(true)
		tw.tween_property(n, "color", _light_base[n][0], 2.5)
		if n is PointLight2D:
			tw.tween_property(n, "energy", _light_base[n][1], 2.5)
	_light_base.clear()
