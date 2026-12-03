extends Node2D
## Player Sandbox (этап 02): технический и художественный полигон для героя.
## Не первая локация. Запуск: F5 (грузится через main.tscn) или F6 на этой сцене.

const MAIN_SCENE := "res://scenes/main.tscn"
const P := preload("res://scripts/core/gothic_palette.gd")

@export var bounds := Rect2(0, 0, 960, 640)
## Северная комната — для проверки режима камеры FIXED_ROOM.
@export var north_room := Rect2(0, 48, 960, 208)

@onready var camera: GameCamera = $GameCamera
@onready var spawn: Marker2D = $PlayerSpawn

var player: PlayerController
var _main: Node
var _info: Label
var _panel: PanelContainer


func _ready() -> void:
	camera.set_bounds(bounds)
	_main = get_tree().get_first_node_in_group(&"main")
	if _main == null:
		_boot_inside_main.call_deferred()
		return
	GameState.change_state(GameState.State.GAMEPLAY)
	player = _main.spawn_player(spawn.global_position)
	_build_debug_ui()


func _boot_inside_main() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	main.skip_start_level = true
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	request_ready()
	main.add_level(self)


func _exit_tree() -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
	_info = null


func _build_debug_ui() -> void:
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(P.DEEP_DARK, 0.8)
	sb.border_color = P.AGED_GOLD
	sb.set_border_width_all(1)
	sb.set_content_margin_all(8)
	_panel.add_theme_stylebox_override(&"panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = Vector2(12, 12)
	_info = Label.new()
	_info.add_theme_font_size_override(&"font_size", 13)
	_info.add_theme_color_override(&"font_color", P.PARCHMENT)
	_panel.add_child(_info)
	_main.hud.add_child(_panel)


func _process(_delta: float) -> void:
	if _info == null or not is_instance_valid(player):
		return
	_info.text = "\n".join([
		"PLAYER SANDBOX   FPS %d" % Engine.get_frames_per_second(),
		"игра: %s   герой: %s   взгляд: %s" % [GameState.state_name(), player.states.state_name(), player.dir_name()],
		"скорость: %.0f px/s   поз: %s" % [player.velocity.length(), player.global_position.round()],
		"камера: %s ×%d" % [GameCamera.Mode.keys()[camera.mode], camera.zoom_level],
		"",
		"WASD ход  E взаимодействие  ЛКМ атака  Space уклонение  1–4 заклинание",
		"F1 дизеринг  F2 камера-комната  F3 урон  F4 лечение  F5 эфир+",
		"F7 тряска  F8 воскресить  F9 диалог  F10 блок управления  колесо зум",
	])


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(player):
		return
	if event is InputEventMouseButton and event.pressed and GameState.can_control_player():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom_in()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom_out()
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_F1:
			var mat: ShaderMaterial = _main.get_post_material()
			mat.set_shader_parameter(&"dither_enabled", not mat.get_shader_parameter(&"dither_enabled"))
		KEY_F2:
			if camera.mode == GameCamera.Mode.FIXED_ROOM:
				camera.leave_room()
			else:
				camera.enter_room(north_room)
		KEY_F3:
			player.stats.take_damage(15.0)
		KEY_F4:
			player.stats.heal(15.0)
		KEY_F5:
			player.stats.restore_aether(20.0)
		KEY_F7:
			camera.add_trauma(0.5)
		KEY_F8:
			player.revive_at(spawn.global_position)
		KEY_F9:
			GameState.change_state(GameState.State.GAMEPLAY if GameState.is_state(GameState.State.DIALOGUE) else GameState.State.DIALOGUE)
		KEY_F10:
			player.set_control_enabled(not player.is_control_enabled())
			GameEvents.message("Управление: %s" % ("включено" if player.is_control_enabled() else "заблокировано"))
