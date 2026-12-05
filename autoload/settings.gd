extends Node
## Настройки (autoload "Settings", этап 06): звук, графика, интерфейс, управление.
## Хранятся отдельно от сюжетного сохранения — user://settings.cfg. Применяются сразу.
##   Settings.get_value(&"minimap_visible", true)
##   Settings.set_value(&"text_speed", 60.0)        # сохранит и применит
##   Settings.rebind(&"interact", event)            # переназначить (с заменой конфликта)

signal changed(key: StringName)
signal bindings_changed

const PATH := "user://settings.cfg"
const BUSES := {&"vol_master": "Master", &"vol_music": "Music", &"vol_sfx": "SFX", &"vol_ambience": "Ambience", &"vol_ui": "UI"}
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const FPS_LIMITS := [30, 60, 120, 144, 0]

## Действия, которые можно переназначить (порядок — как в меню).
const REBINDABLE := [
	[&"move_left", "Движение влево"], [&"move_right", "Движение вправо"], [&"move_up", "Вверх / подтянуться"],
	[&"move_down", "Вниз / отпустить уступ"], [&"jump", "Прыжок"], [&"walk", "Шаг / спуск с настила"],
	[&"attack", "Атака"], [&"block", "Блок / парирование"], [&"dodge", "Уклонение / рывок"],
	[&"interact", "Взаимодействие"], [&"cast", "Магия"], [&"spell_1", "Заклинание 1"], [&"spell_2", "Заклинание 2"],
	[&"weapon_swap", "Сменить оружие"], [&"heal", "Перевязать рану"], [&"inventory", "Инвентарь"],
	[&"grimoire", "Гримуар"], [&"minimap", "Мини-карта"], [&"pause", "Пауза"],
]

const DEFAULTS := {
	&"vol_master": 1.0, &"vol_music": 0.45, &"vol_sfx": 0.7, &"vol_ambience": 0.32, &"vol_ui": 0.7,
	&"fullscreen": false, &"resolution": 0, &"vsync": true, &"max_fps": 1,
	&"ui_scale": 1.0, &"shake": 1.0, &"reduce_flashes": false, &"atmosphere": 2,
	&"minimap_visible": true, &"minimap_scale": 1.0, &"dialogue_text_scale": 1.0, &"text_speed": 45.0,
	&"tutorial_hints": true, &"ledge_auto_climb": true, &"post_dither": true,
}

var _values: Dictionary = {}
var _default_events: Dictionary = {}   # action -> Array[InputEvent] из project.godot


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_actions()
	for a in InputMap.get_actions():
		_default_events[a] = InputMap.action_get_events(a).duplicate()
	_values = DEFAULTS.duplicate()
	_load()
	_ensure_gamepad()   # старый settings.cfg без кнопок геймпада
	apply_all.call_deferred()


## Действия, которых не было в project.godot до этапа 06.
func _ensure_actions() -> void:
	if not InputMap.has_action(&"minimap"):
		InputMap.add_action(&"minimap")
		var k := InputEventKey.new()
		k.physical_keycode = KEY_M
		InputMap.action_add_event(&"minimap", k)
	_ensure_gamepad()


## Базовая раскладка геймпада (этап 06; кнопки по схеме Xbox). Добавляется, только если у действия
## ещё нет кнопок геймпада, — клавиатура и мышь не меняются. Стик и крестовина — движение.
const PAD_DEFAULTS := {
	&"jump": JOY_BUTTON_A, &"dodge": JOY_BUTTON_B, &"attack": JOY_BUTTON_X, &"interact": JOY_BUTTON_Y,
	&"block": JOY_BUTTON_RIGHT_SHOULDER, &"heal": JOY_BUTTON_LEFT_SHOULDER, &"pause": JOY_BUTTON_START,
	&"inventory": JOY_BUTTON_BACK, &"grimoire": JOY_BUTTON_LEFT_STICK, &"minimap": JOY_BUTTON_RIGHT_STICK,
	&"move_left": JOY_BUTTON_DPAD_LEFT, &"move_right": JOY_BUTTON_DPAD_RIGHT, &"move_up": JOY_BUTTON_DPAD_UP,
	&"move_down": JOY_BUTTON_DPAD_DOWN,
}
const PAD_AXES := {&"move_left": [JOY_AXIS_LEFT_X, -1.0], &"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_up": [JOY_AXIS_LEFT_Y, -1.0], &"move_down": [JOY_AXIS_LEFT_Y, 1.0], &"cast": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	&"weapon_swap": [JOY_AXIS_TRIGGER_LEFT, 1.0]}


func _ensure_gamepad() -> void:
	for a in PAD_DEFAULTS.keys() + PAD_AXES.keys():
		if not InputMap.has_action(a):
			continue
		var has_pad := InputMap.action_get_events(a).any(func(e: InputEvent) -> bool:
			return e is InputEventJoypadButton or e is InputEventJoypadMotion)
		if has_pad:
			continue
		if PAD_DEFAULTS.has(a):
			var j := InputEventJoypadButton.new()
			j.button_index = PAD_DEFAULTS[a]
			InputMap.action_add_event(a, j)
		if PAD_AXES.has(a):
			var m := InputEventJoypadMotion.new()
			m.axis = PAD_AXES[a][0]
			m.axis_value = PAD_AXES[a][1]
			InputMap.action_add_event(a, m)
		if InputMap.action_get_deadzone(a) < 0.25:
			InputMap.action_set_deadzone(a, 0.25)


func get_value(key: StringName, fallback: Variant = null) -> Variant:
	return _values.get(key, DEFAULTS.get(key, fallback))


func set_value(key: StringName, v: Variant) -> void:
	_values[key] = v
	_apply(key)
	save()
	changed.emit(key)


func apply_all() -> void:
	for k in _values:
		_apply(k)


func _apply(key: StringName) -> void:
	var v: Variant = _values.get(key)
	if BUSES.has(key):
		var idx := AudioServer.get_bus_index(BUSES[key])
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(float(v), 0.0001)))
		return
	match key:
		&"fullscreen":
			get_window().mode = Window.MODE_FULLSCREEN if v else Window.MODE_WINDOWED
			if not v:
				_apply(&"resolution")
		&"resolution":
			if get_window().mode == Window.MODE_WINDOWED and DisplayServer.get_name() != "headless":
				var r: Vector2i = RESOLUTIONS[clampi(int(v), 0, RESOLUTIONS.size() - 1)]
				var scr := DisplayServer.screen_get_usable_rect().size
				r = Vector2i(mini(r.x, scr.x), mini(r.y, scr.y))
				get_window().size = r
				get_window().move_to_center()
		&"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v else DisplayServer.VSYNC_DISABLED)
		&"max_fps":
			Engine.max_fps = FPS_LIMITS[clampi(int(v), 0, FPS_LIMITS.size() - 1)]
		&"ui_scale":
			get_tree().root.content_scale_factor = clampf(float(v), 0.75, 1.5)
		&"post_dither":
			var main := get_tree().get_first_node_in_group(&"main")
			if main and main.get(&"post_rect"):
				main.post_rect.visible = bool(v)


# ---------------------------------------------------------------- клавиши

## Переназначить первую клавишу (клавиатура/мышь) действия. Если клавиша уже занята другим
## действием из REBINDABLE, у него она снимается; возвращает имя того действия ("" — конфликта нет).
func rebind(action: StringName, ev: InputEvent, replace_conflict := true) -> StringName:
	var clash := conflict_for(action, ev)
	if clash != &"" and not replace_conflict:
		return clash
	if clash != &"":
		for e in InputMap.action_get_events(clash):
			if _same(e, ev):
				InputMap.action_erase_event(clash, e)
	var keep: Array = InputMap.action_get_events(action).filter(func(e: InputEvent) -> bool:
		return not (e is InputEventKey or e is InputEventMouseButton))
	var kb: Array = InputMap.action_get_events(action).filter(func(e: InputEvent) -> bool:
		return e is InputEventKey or e is InputEventMouseButton)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, ev)
	for i in range(1, kb.size()):   # вторые привязки (стрелки и т. п.) оставляем
		if not _same(kb[i], ev):
			InputMap.action_add_event(action, kb[i])
	for e in keep:
		InputMap.action_add_event(action, e)
	save()
	bindings_changed.emit()
	return clash


func conflict_for(action: StringName, ev: InputEvent) -> StringName:
	for pair in REBINDABLE:
		var a: StringName = pair[0]
		if a == action:
			continue
		for e in InputMap.action_get_events(a):
			if _same(e, ev):
				return a
	return &""


func reset_bindings() -> void:
	for a in _default_events:
		InputMap.action_erase_events(a)
		for e in _default_events[a]:
			InputMap.action_add_event(a, e)
	_ensure_actions()
	save()
	bindings_changed.emit()


static func _same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var ka := a as InputEventKey
		var kb := b as InputEventKey
		var ca := ka.physical_keycode if ka.physical_keycode != KEY_NONE else ka.keycode
		var cb := kb.physical_keycode if kb.physical_keycode != KEY_NONE else kb.keycode
		return ca == cb
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	return false


static func _ev_to_str(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		return "key:%d" % (k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	if e is InputEventMouseButton:
		return "mouse:%d" % (e as InputEventMouseButton).button_index
	if e is InputEventJoypadButton:
		return "joy:%d" % (e as InputEventJoypadButton).button_index
	if e is InputEventJoypadMotion:
		return "axis:%d:%d" % [(e as InputEventJoypadMotion).axis, signi(int((e as InputEventJoypadMotion).axis_value))]
	return ""


static func _str_to_ev(s: String) -> InputEvent:
	var p := s.split(":")
	match p[0]:
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = int(p[1]) as Key
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(p[1]) as MouseButton
			return m
		"joy":
			var j := InputEventJoypadButton.new()
			j.button_index = int(p[1]) as JoyButton
			return j
		"axis":
			var x := InputEventJoypadMotion.new()
			x.axis = int(p[1]) as JoyAxis
			x.axis_value = float(p[2])
			return x
	return null


# ---------------------------------------------------------------- файл

func save() -> void:
	var cf := ConfigFile.new()
	for k in _values:
		cf.set_value("settings", String(k), _values[k])
	for pair in REBINDABLE:
		var a: StringName = pair[0]
		cf.set_value("input", String(a), Array(InputMap.action_get_events(a)).map(func(e: InputEvent) -> String: return _ev_to_str(e)))
	cf.save(PATH)


func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	if cf.has_section("settings"):
		for k in cf.get_section_keys("settings"):
			_values[StringName(k)] = cf.get_value("settings", k)
	# старый формат этапа 05: громкость в дБ в секции audio
	if cf.has_section("audio") and not cf.has_section("settings"):
		for bus in ["Master", "Music", "SFX", "Ambience"]:
			if cf.has_section_key("audio", bus):
				var key: StringName = StringName("vol_" + bus.to_lower())
				_values[key] = db_to_linear(float(cf.get_value("audio", bus)))
	if cf.has_section("input"):
		for k in cf.get_section_keys("input"):
			var a := StringName(k)
			if not InputMap.has_action(a):
				continue
			var evs: Array = cf.get_value("input", k, [])
			var parsed: Array = evs.map(func(s: Variant) -> InputEvent: return _str_to_ev(String(s))).filter(func(e: Variant) -> bool: return e != null)
			if parsed.is_empty():
				continue
			InputMap.action_erase_events(a)
			for e in parsed:
				InputMap.action_add_event(a, e)
