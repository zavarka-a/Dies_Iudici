extends SceneTree
## Записывает настройки проекта и Input Map в project.godot.
## Запуск: godot --headless --path . --script res://tools/setup_project.gd
## Повторный запуск безопасен: действия пересоздаются заново.

const OLD_ACTIONS := []  # этап 02 (вид сбоку): прыжок вернулся в Input Map

func key(code: Key, ctrl := false, alt := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.ctrl_pressed = ctrl
	e.alt_pressed = alt
	e.device = -1
	return e

func mouse(btn: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = btn
	e.device = -1
	return e

func action(name: String, events: Array, deadzone := 0.5) -> void:
	ProjectSettings.set_setting("input/" + name, {"deadzone": deadzone, "events": events})

func _init() -> void:
	var s := {
		"application/config/name": "Dies Iudici",
		"application/config/features": PackedStringArray(["4.7", "GL Compatibility"]),
		"application/run/max_fps": 60,
		"display/window/size/viewport_width": 1280,
		"display/window/size/viewport_height": 720,
		"display/window/size/window_width_override": null,
		"display/window/size/window_height_override": null,
		"display/window/size/resizable": true,
		"display/window/vsync/vsync_mode": 1,
		"display/window/stretch/mode": "canvas_items",
		"display/window/stretch/aspect": "keep",
		"display/window/stretch/scale_mode": "fractional",
		"physics/common/physics_ticks_per_second": 60,
		"rendering/textures/canvas_textures/default_texture_filter": 0,
		"rendering/2d/snap/snap_2d_transforms_to_pixel": true,
		"rendering/renderer/rendering_method": "gl_compatibility",
		"rendering/environment/defaults/default_clear_color": Color(0.027, 0.031, 0.043),
		"rendering/renderer/rendering_method.mobile": "gl_compatibility",
		"autoload/GameState": "*res://autoload/game_state.gd",
		"autoload/GameEvents": "*res://autoload/game_events.gd",
		# Слои коллизий (этап 02)
		"layer_names/2d_physics/layer_1": "World",
		"layer_names/2d_physics/layer_2": "Player",
		"layer_names/2d_physics/layer_3": "Interactable",
		"layer_names/2d_physics/layer_4": "Enemy",
		"layer_names/2d_physics/layer_5": "PlayerHitbox",
		"layer_names/2d_physics/layer_6": "EnemyHitbox",
		"layer_names/2d_physics/layer_7": "OneWayPlatform",
		"layer_names/2d_render/layer_1": "World",
	}
	for k in s:
		ProjectSettings.set_setting(k, s[k])

	for a in OLD_ACTIONS:
		ProjectSettings.set_setting("input/" + a, null)

	# --- GAMEPLAY ---
	action("move_up", [key(KEY_W), key(KEY_UP)])
	action("move_down", [key(KEY_S), key(KEY_DOWN)])
	action("move_left", [key(KEY_A), key(KEY_LEFT)])
	action("move_right", [key(KEY_D), key(KEY_RIGHT)])
	action("attack", [mouse(MOUSE_BUTTON_LEFT)])
	action("block", [mouse(MOUSE_BUTTON_RIGHT)])
	action("jump", [key(KEY_SPACE)])
	action("dodge", [key(KEY_SHIFT)])
	action("walk", [key(KEY_CTRL)])  # удерживать — шаг вместо бега
	action("interact", [key(KEY_E)])
	action("spell_1", [key(KEY_1)])
	action("spell_2", [key(KEY_2)])
	action("spell_3", [key(KEY_3)])
	action("spell_4", [key(KEY_4)])
	# --- MENUS ---
	action("inventory", [key(KEY_I)])
	action("codex", [key(KEY_TAB)])
	action("pause", [key(KEY_ESCAPE)])
	# --- DIALOGUE ---
	action("dialogue_next", [key(KEY_ENTER), key(KEY_KP_ENTER), key(KEY_SPACE), mouse(MOUSE_BUTTON_LEFT)])
	action("dialogue_skip", [key(KEY_CTRL)])
	action("dialogue_history", [key(KEY_H)])
	action("dialogue_auto", [key(KEY_F6)])
	# --- SYSTEM (работает в любом состоянии) ---
	action("toggle_fullscreen", [key(KEY_F11)])

	var err := ProjectSettings.save()
	print("save result: ", err)
	quit(err)
