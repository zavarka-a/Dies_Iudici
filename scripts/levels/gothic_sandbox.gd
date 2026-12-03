extends Node2D
## Технический полигон: проверка дизеринга, палитры, пиксельной сетки,
## масштабирования, камеры, слоёв UI/диалога и контекстов ввода.
## Это НЕ первая локация.
##
## Если сцену запустить отдельно (F6), она сама встанет внутрь main.tscn,
## чтобы мир рендерился через пиксельный WorldViewport.

const MAIN_SCENE := "res://scenes/main.tscn"
const KAZ_SAMPLE := "Қазақша: әріп ғ, қ, ң, ө, ұ, ү, һ, і — оқылады ма?"

@export var bounds := Rect2(0, 0, 1280, 704)

@onready var camera: GameCamera = $GameCamera

var _main: Node
var _info: Label
var _info_panel: PanelContainer
var _dialogue_box: PanelContainer
var _dialogue_text: Label
var _line := 0
var _strengths := [1.0, 0.5, 0.0]
var _strength_i := 0


func _ready() -> void:
	camera.set_bounds(bounds)
	_main = get_tree().get_first_node_in_group(&"main")
	if _main == null:
		_boot_inside_main.call_deferred()
		return
	_build_debug_ui()
	GameState.change_state(GameState.State.GAMEPLAY)


func _boot_inside_main() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	main.skip_start_level = true
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	request_ready()
	main.add_level(self)


func _exit_tree() -> void:
	# отладочный UI принадлежит Sandbox и уходит вместе с ней
	for n in [_info_panel, _dialogue_box]:
		if is_instance_valid(n) and n.get_parent():
			n.get_parent().remove_child(n)
			n.queue_free()
	_info = null


# ---------------------------------------------------------------- debug UI

func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GothicPalette.DEEP_DARK, 0.88)
	sb.border_color = GothicPalette.AGED_GOLD
	sb.set_border_width_all(2)
	sb.set_content_margin_all(10)
	return sb


func _build_debug_ui() -> void:
	var hud: Control = _main.hud
	_info_panel = PanelContainer.new()
	_info_panel.add_theme_stylebox_override(&"panel", _panel_style())
	_info_panel.position = Vector2(12, 12)
	_info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info = Label.new()
	_info.add_theme_color_override(&"font_color", GothicPalette.PARCHMENT)
	_info.add_theme_font_size_override(&"font_size", 15)
	_info_panel.add_child(_info)
	hud.add_child(_info_panel)

	# Заглушка диалогового окна — только чтобы проверить слой и контекст ввода.
	var box_parent: Control = _main.dialogue_layer.get_node(^"DialogueBoxContainer")
	_dialogue_box = PanelContainer.new()
	_dialogue_box.add_theme_stylebox_override(&"panel", _panel_style())
	_dialogue_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box_parent.add_child(_dialogue_box)
	_dialogue_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue_box.offset_left = 120
	_dialogue_box.offset_right = -120
	_dialogue_box.offset_top = -190
	_dialogue_box.offset_bottom = -30
	var vb := VBoxContainer.new()
	var speaker := Label.new()
	speaker.text = "ПУТНИК (заглушка)"
	speaker.add_theme_color_override(&"font_color", GothicPalette.AGED_GOLD)
	speaker.add_theme_font_size_override(&"font_size", 22)
	_dialogue_text = Label.new()
	_dialogue_text.add_theme_color_override(&"font_color", GothicPalette.PARCHMENT)
	_dialogue_text.add_theme_font_size_override(&"font_size", 20)
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(speaker)
	vb.add_child(_dialogue_text)
	_dialogue_box.add_child(vb)
	_update_dialogue_text()


func _update_dialogue_text() -> void:
	_dialogue_text.text = "Реплика %d. Space / Enter / ЛКМ — дальше, F9 — выйти.\n%s" % [_line, KAZ_SAMPLE]


func _process(_delta: float) -> void:
	if _info == null:
		return
	var mat: ShaderMaterial = _main.get_post_material()
	var m: int = mat.get_shader_parameter(&"matrix_size")
	_info.text = "\n".join([
		"GOTHIC SANDBOX — технический полигон",
		"FPS: %d   состояние: %s" % [Engine.get_frames_per_second(), GameState.state_name()],
		"окно: %s   мир ×%d   зум камеры ×%d" % [get_window().size, _main.world_scale, camera.zoom_level],
		"дизеринг: %s   Bayer %d×%d   уровней %d   сила %.1f   ячейка %d" % [
			"вкл" if mat.get_shader_parameter(&"dither_enabled") else "выкл", m, m,
			mat.get_shader_parameter(&"color_levels"), mat.get_shader_parameter(&"dither_strength"),
			mat.get_shader_parameter(&"pixel_size")],
		"камера: %s%s" % [camera.global_position, "  (сюжетное управление)" if camera.is_scripted() else ""],
		"",
		"WASD — двигать точку камеры   колесо / +/- — зум",
		"F1 дизеринг   F2 матрица   F3/F4 уровни −/+   F5 сила   F8 ячейка",
		"F7 тряска   F9 диалог   F10 камера → минерал   F11 полный экран   Esc пауза",
		KAZ_SAMPLE,
	])


# ---------------------------------------------------------------- debug keys

func _unhandled_input(event: InputEvent) -> void:
	if _main == null:
		return
	if GameState.event_is_action_pressed(event, &"dialogue_next"):
		_line += 1
		_update_dialogue_text()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and GameState.can_control_player():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom_in()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom_out()
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var mat: ShaderMaterial = _main.get_post_material()
	match event.physical_keycode:
		KEY_F1:
			mat.set_shader_parameter(&"dither_enabled", not mat.get_shader_parameter(&"dither_enabled"))
		KEY_F2:
			mat.set_shader_parameter(&"matrix_size", 2 if mat.get_shader_parameter(&"matrix_size") == 4 else 4)
		KEY_F3:
			mat.set_shader_parameter(&"color_levels", maxf(2.0, mat.get_shader_parameter(&"color_levels") - 1.0))
		KEY_F4:
			mat.set_shader_parameter(&"color_levels", minf(32.0, mat.get_shader_parameter(&"color_levels") + 1.0))
		KEY_F5:
			_strength_i = (_strength_i + 1) % _strengths.size()
			mat.set_shader_parameter(&"dither_strength", _strengths[_strength_i])
		KEY_F8:
			mat.set_shader_parameter(&"pixel_size", 2.0 if mat.get_shader_parameter(&"pixel_size") == 1.0 else 1.0)
		KEY_F7:
			camera.add_trauma(0.6)
		KEY_F9:
			if GameState.is_state(GameState.State.DIALOGUE):
				GameState.change_state(GameState.State.GAMEPLAY)
			elif GameState.is_state(GameState.State.GAMEPLAY):
				GameState.change_state(GameState.State.DIALOGUE)
		KEY_F10:
			if camera.is_scripted():
				camera.release_control()
			else:
				camera.take_control($Mineral.global_position, 160.0)
		KEY_EQUAL, KEY_KP_ADD:
			if GameState.can_control_player():
				camera.zoom_in()
		KEY_MINUS, KEY_KP_SUBTRACT:
			if GameState.can_control_player():
				camera.zoom_out()
