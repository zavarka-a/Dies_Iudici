extends Node
## Корневая сцена. Мир рендерится в отдельный SubViewport 426×240 и растягивается
## целым числом; интерфейс и диалоги живут в CanvasLayer поверх, в разрешении окна.

## Этап 02 (вид сбоку): 426×240 — плотность пикселей выбранных ассетов (фоны 224–304 px,
## герой ~46 px). В окне 1280×720 мир ×3, в 1920×1080 — ×4 с полями.
const WORLD_SIZE := Vector2i(426, 240)

signal player_spawned(player: Node2D)

## Уровень, который загружается при старте.
@export var start_level: PackedScene
## Сцена героя (scenes/player/player.tscn).
@export var player_scene: PackedScene
## true — не грузить start_level (уровень вставят снаружи, см. gothic_sandbox.gd).
var skip_start_level := false

@onready var world_container: SubViewportContainer = $WorldViewportContainer
@onready var world_viewport: SubViewport = $WorldViewportContainer/WorldViewport
@onready var world: Node2D = $WorldViewportContainer/WorldViewport/World
@onready var level_container: Node2D = $WorldViewportContainer/WorldViewport/World/LevelContainer
@onready var player_container: Node2D = $WorldViewportContainer/WorldViewport/World/PlayerContainer
@onready var post_rect: ColorRect = $WorldViewportContainer/WorldViewport/PostProcessing/DitherRect
@onready var hud: Control = $GameUILayer/HUD
@onready var notifications: Control = $GameUILayer/Notifications
@onready var menu_container: Control = $GameUILayer/MenuContainer
@onready var dialogue_layer: CanvasLayer = $DialogueLayer
@onready var fade_rect: ColorRect = $TransitionLayer/Fade
@onready var room_manager: RoomManager = $RoomManager

var current_level: Node
var world_scale := 1
## Совместимость: окно диалога этапа 03 убрано (монолог — субтитры Dialogue).
var dialogue_box: Control = null
## Идёт бой с боссом (автосохранение и ручное сохранение откладываются).
var boss_active := false
## Кинорежим (полосы, титулы) — этап 04.
var cinematic: CanvasLayer


func _enter_tree() -> void:
	add_to_group(&"main")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # F11 и пауза работают и на паузе
	get_viewport().size_changed.connect(_fit_world)
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed(GameState.current, GameState.current)
	post_rect.visible = bool(Settings.get_value(&"post_dither", true))
	_fit_world()
	_setup_ui()
	GameEvents.boss_started.connect(func(_b: Node, _t: String) -> void: boss_active = true)
	GameEvents.boss_ended.connect(func() -> void: boss_active = false)
	if Progress.started_msec == 0:
		Progress.reset()
	if not SaveSystem.pending_load.is_empty():
		var d := SaveSystem.pending_load
		SaveSystem.pending_load = {}
		Progress.from_dict(d)
		var path: String = Progress.save_room if Progress.save_room != "" else RoomManager.FIRST_ROOM
		room_manager.enter_room_node((load(path) as PackedScene).instantiate(), &"")
		var pl: PlayerController = get_player()
		if pl and Progress.save_pos != Vector2.ZERO:
			pl.revive_at(Progress.save_pos, 1.0)
		return
	if start_level and not skip_start_level:
		var lvl := start_level.instantiate()
		if lvl is Room:
			room_manager.enter_room_node(lvl, &"")
		else:
			add_level(lvl)
		if not Progress.is_done("intro"):
			_play_intro.call_deferred()


## Вступление уровня (CutsceneManager): иллюстрированные слайды, затем — в игру.
func _play_intro() -> void:
	var intro := CanvasLayer.new()
	intro.set_script(load("res://scripts/ui/intro_cutscene.gd"))
	add_child(intro)
	await intro.finished
	Progress.mark_done("intro")


## Окна: кинорежим, инвентарь, гримуар, пауза, поражение, финальный титр (GameUILayer).
func _setup_ui() -> void:
	cinematic = CanvasLayer.new()
	cinematic.set_script(load("res://scripts/ui/cinematic.gd"))
	cinematic.name = "Cinematic"
	add_child(cinematic)
	# этап 05: инвентарь (B), гримуар (G), пауза с архивом и настройками (Esc)
	for n in ["inventory_ui", "grimoire_ui", "pause_menu", "shop_ui", "archive_ui", "settings_ui", "book_reader_ui"]:
		var c := Control.new()
		c.set_script(load("res://scripts/ui/%s.gd" % n))
		c.name = n.to_pascal_case()
		menu_container.add_child(c)
	for n in ["defeat_screen", "end_screen"]:
		menu_container.add_child(load("res://scenes/ui/%s.tscn" % n).instantiate())


func load_level(scene: PackedScene) -> Node:
	return add_level(scene.instantiate())


func add_level(level: Node) -> Node:
	for child in level_container.get_children():
		child.queue_free()
	if level.get_parent():
		level.reparent(level_container, false)
	else:
		level_container.add_child(level)
	current_level = level
	for cam in level.find_children("*", "Camera2D", true, false):
		cam.make_current()
		if cam is GameCamera and not cam.view_moved.is_connected(_on_view_moved):
			cam.view_moved.connect(_on_view_moved)
		break
	return level


## Создаёт героя в PlayerContainer и отдаёт его камере уровня.
func spawn_player(pos: Vector2) -> Node2D:
	for c in player_container.get_children():
		c.queue_free()
	var player: Node2D = player_scene.instantiate()
	player.position = pos
	player_container.add_child(player)
	var cam := world_viewport.get_camera_2d()
	if cam is GameCamera:
		cam.follow(player)
	if hud.has_method(&"bind_player"):
		hud.bind_player(player)
	player_spawned.emit(player)
	return player


func get_player() -> Node2D:
	return player_container.get_child(0) if player_container.get_child_count() > 0 else null


func get_post_material() -> ShaderMaterial:
	return post_rect.material as ShaderMaterial


## Затемнение экрана для переходов. await main.fade(1.0) — в чёрное, fade(0.0) — обратно.
func fade(to_alpha: float, duration := 0.4) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", to_alpha, duration)
	await tw.finished


func _on_view_moved(top_left_px: Vector2) -> void:
	get_post_material().set_shader_parameter(&"pattern_offset", top_left_px)


func _on_state_changed(_previous: GameState.State, current: GameState.State) -> void:
	dialogue_layer.visible = current == GameState.State.DIALOGUE or current == GameState.State.CUTSCENE


func _unhandled_input(event: InputEvent) -> void:
	if GameState.event_is_action_pressed(event, &"toggle_fullscreen"):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()
	elif GameState.event_is_action_pressed(event, &"pause"):
		if GameState.is_state(GameState.State.PAUSED):
			GameState.restore_previous()
		elif GameState.is_state(GameState.State.GAMEPLAY):
			GameState.change_state(GameState.State.PAUSED)
		get_viewport().set_input_as_handled()


## Целочисленное масштабирование мира: WORLD_SIZE × k физических пикселей,
## по центру окна. UI при этом масштабируется плавно (stretch canvas_items).
func _fit_world() -> void:
	var win := Vector2(get_window().size)
	var canvas := get_viewport().get_visible_rect().size
	var s := minf(win.x / canvas.x, win.y / canvas.y)  # пикселей на единицу UI
	var content_px := canvas * s
	world_scale = maxi(1, floori(minf(content_px.x / WORLD_SIZE.x, content_px.y / WORLD_SIZE.y)))
	var size_px := Vector2(WORLD_SIZE) * world_scale
	var offset_px := ((content_px - size_px) * 0.5).floor()
	world_container.scale = Vector2.ONE * (world_scale / s)
	world_container.position = offset_px / s
