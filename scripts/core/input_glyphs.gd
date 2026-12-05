class_name InputGlyphs
extends RefCounted
## Названия клавиш для подсказок (этап 06). Подсказки пишутся с метками действий:
##   "{interact} — поговорить"  →  "E — поговорить" (или "F", если игрок переназначил)
## Метка — имя действия из InputMap в фигурных скобках. Берётся первая привязка действия:
## клавиатура, затем мышь, затем геймпад.

const MOUSE := {MOUSE_BUTTON_LEFT: "ЛКМ", MOUSE_BUTTON_RIGHT: "ПКМ", MOUSE_BUTTON_MIDDLE: "СКМ",
	MOUSE_BUTTON_WHEEL_UP: "Колесо вверх", MOUSE_BUTTON_WHEEL_DOWN: "Колесо вниз"}
const KEY_NAMES := {"Space": "Пробел", "Escape": "Esc", "Ctrl": "Ctrl", "Shift": "Shift", "Enter": "Enter",
	"Tab": "Tab", "Up": "↑", "Down": "↓", "Left": "←", "Right": "→", "BackSpace": "Backspace"}
const PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_DPAD_UP: "Крестовина ↑", JOY_BUTTON_DPAD_DOWN: "Крестовина ↓"}


## Подпись одного события ввода.
static func event_label(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		# раскладка учитывается там, где это умеет сервер окна (в --headless — нет)
		if k.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(k.physical_keycode)
		var s := OS.get_keycode_string(code)
		return KEY_NAMES.get(s, s)
	if ev is InputEventMouseButton:
		return MOUSE.get((ev as InputEventMouseButton).button_index, "Мышь")
	if ev is InputEventJoypadButton:
		return PAD.get((ev as InputEventJoypadButton).button_index, "Кнопка %d" % (ev as InputEventJoypadButton).button_index)
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		return "Ось %d%s" % [m.axis, "+" if m.axis_value > 0 else "−"]
	return "?"


## Подпись действия: первая клавиша (клавиатура/мышь важнее геймпада).
static func action_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return String(action)
	var evs := InputMap.action_get_events(action)
	for ev in evs:
		if ev is InputEventKey or ev is InputEventMouseButton:
			return event_label(ev)
	return event_label(evs[0]) if not evs.is_empty() else "—"


## Подставить метки {action} в текст.
static func format(text: String) -> String:
	if text.find("{") < 0:
		return text
	var re := RegEx.create_from_string("\\{([a-z_0-9]+)\\}")
	var out := text
	for m in re.search_all(text):
		var a := StringName(m.get_string(1))
		if InputMap.has_action(a):
			out = out.replace(m.get_string(0), action_label(a))
	return out
