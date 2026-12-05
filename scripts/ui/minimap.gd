class_name Minimap
extends Control
## Мини-карта HUD (этап 06). Только мини-карта — полноэкранной карты нет.
## Верхний правый угол: бронзовая рамка в стиле книги-инвентаря, под ней — пергаментная
## табличка с полным названием текущей комнаты (длинные переносятся, смена — плавная).
##
## Что показывается: контур текущей комнаты и исследованные соседи (Progress.visited_rooms).
## Неисследованные комнаты не рисуются никогда; проходы в тайные комнаты не отмечаются,
## пока тайник не найден. Отметки: герой (ромб), открытые проходы, замок — дверь, которую
## герой уже видел запертой, сокращение — открытая дверь-сокращение, статуя — зажжённое
## святилище, жители — с кем герой уже говорил.
##
## Данные: res://data/minimap/level_01.json (MinimapRoomData, tools/build_minimap.gd).
## Перевод координат явный: точка_на_карте = center + (origin_комнаты + локальная_точка − фокус) × k,
## где origin текущей комнаты = 0, а соседей — neighbor_origin(): сосед ставится вплотную к стороне
## выхода и выравнивается по полу. Подземелье не «евклидово», поэтому общего плана нет.
##
## Клавиша — действие «minimap» (по умолчанию M, переназначается). Видимость и масштаб —
## в настройках (Settings: minimap_visible, minimap_scale). Прячется во время заставок (вступление
## Хранителя) и полноэкранных окон; после них возвращается в прежнее состояние сама.

const DATA := "res://data/minimap/level_01.json"
const BASE := Vector2(188, 117)          # 280×175 при 1080p (окно 1280×720 логических)
const BORDER := 7.0
const MET_FLAGS := {"edgar": "flag/edgar_met", "mira": "flag/mira_met", "theophil": "flag/theo_met", "severin": "flag/sev_met"}
const FULLSCREEN_UIS := [&"inventory_ui", &"grimoire_ui", &"pause_menu", &"shop_ui", &"archive_ui", &"settings_ui", &"book_reader_ui"]
const C_ROOM := Color(0.36, 0.28, 0.19)
const C_ROOM_EDGE := Color(0.86, 0.69, 0.42)
const C_NEAR := Color(0.24, 0.19, 0.14)
const C_NEAR_EDGE := Color(0.55, 0.44, 0.29)
const C_BG := Color(0.06, 0.05, 0.05, 0.86)
const C_PASS := Color(0.93, 0.88, 0.78)

static var _data: Dictionary = {}

var _frame: NinePatchRect
var _map: Control
var _plate: NinePatchRect
var _name: Label
var _room_id := ""
var _shown_name := ""
var _icons := {}
var _name_tw: Tween


static func data() -> Dictionary:
	if _data.is_empty() and ResourceLoader.exists(DATA):
		var res: Resource = load(DATA)
		_data = (res.get(&"data") as Dictionary) if res else {}
	return _data


static func room_info(id: String) -> Dictionary:
	return data().get("rooms", {}).get(id, {})


## Смещение соседней комнаты b относительно комнаты a (в пикселях мира) по выходу ex из a.
static func neighbor_origin(a: Dictionary, ex: Dictionary, b: Dictionary) -> Vector2:
	var wa := Vector2(a.size[0], a.size[1])
	var wb := Vector2(b.size[0], b.size[1])
	var ep := Vector2(ex.pos[0], ex.pos[1])
	var half := Vector2(ex.half[0], ex.half[1])
	var en: Array = b.get("entrances", {}).get(ex.entrance, [wb.x * 0.5, wb.y * 0.5])
	var ib := Vector2(en[0], en[1])
	if ep.x >= wa.x - 8.0:
		return Vector2(wa.x, ep.y + half.y - ib.y)
	if ep.x <= 8.0:
		return Vector2(-wb.x, ep.y + half.y - ib.y)
	if ep.y <= 8.0:
		return Vector2(ep.x - ib.x, -wb.y)
	return Vector2(ep.x - ib.x, wa.y)


func _ready() -> void:
	name = "Minimap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_frame = NinePatchRect.new()
	_frame.texture = UISkin.tex("book/mini_frame", 1)
	_frame.patch_margin_left = 7
	_frame.patch_margin_top = 7
	_frame.patch_margin_right = 7
	_frame.patch_margin_bottom = 7
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_map = Control.new()
	_map.clip_contents = true
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	_frame.add_child(_map)
	_plate = NinePatchRect.new()
	_plate.texture = UISkin.tex("book/plate", 1)
	_plate.patch_margin_left = 5
	_plate.patch_margin_right = 5
	_plate.patch_margin_top = 4
	_plate.patch_margin_bottom = 4
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_name = Label.new()
	_name.add_theme_font_size_override(&"font_size", 16)
	_name.add_theme_color_override(&"font_color", Color(0.21, 0.15, 0.1))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(_name)
	for n in ["mm_player", "mm_lock", "mm_shortcut", "mm_statue", "mm_npc"]:
		_icons[n] = UISkin.tex("book/" + n, 1)
	Settings.changed.connect(func(k: StringName) -> void:
		if k == &"minimap_scale":
			_relayout())
	_relayout()


func _relayout() -> void:
	var k := clampf(float(Settings.get_value(&"minimap_scale", 1.0)), 0.75, 1.5)
	var sz := (BASE * k).round()
	_frame.size = sz
	_frame.position = Vector2(-sz.x - 14, 14)
	_map.position = Vector2(BORDER, BORDER)
	_map.size = sz - Vector2(BORDER, BORDER) * 2.0
	_plate.position = Vector2(_frame.position.x + 6, _frame.position.y + sz.y - 2)
	_plate.size = Vector2(sz.x - 12, 26)
	_name.position = Vector2(6, 2)
	_name.size = Vector2(_plate.size.x - 12, _plate.size.y - 4)
	_fit_plate()


## Высота таблички под длину названия (длинные названия переносятся на вторую строку).
func _fit_plate() -> void:
	var f := _name.get_theme_font(&"font")
	var w := _plate.size.x - 12
	var lines := 1
	if f:
		var s := f.get_multiline_string_size(_name.text, HORIZONTAL_ALIGNMENT_CENTER, w, 16)
		lines = maxi(1, int(round(s.y / f.get_height(16))))
	_plate.size.y = 10 + lines * 18
	_name.size.y = _plate.size.y - 4


## Карта на экране: включена в настройках и сейчас идёт игра (не заставка, не полноэкранное окно).
func should_show() -> bool:
	if not bool(Settings.get_value(&"minimap_visible", true)):
		return false
	if _room_id == "" or room_info(_room_id).is_empty():
		return false
	if not GameState.current in [GameState.State.GAMEPLAY, GameState.State.DIALOGUE]:
		return false
	for g in FULLSCREEN_UIS:
		var ui := get_tree().get_first_node_in_group(g)
		if ui and ui.has_method(&"is_open") and ui.call(&"is_open"):
			return false
	return true


func _process(delta: float) -> void:
	var main := get_tree().get_first_node_in_group(&"main")
	var room: Node = null
	if main and main.get(&"room_manager"):
		room = main.room_manager.current_room
	var id := String(room.get(&"room_id")) if room else ""
	if id != _room_id:
		_room_id = id
		_set_name(String(room_info(id).get("name", "")))
	var want := 1.0 if should_show() else 0.0
	modulate.a = move_toward(modulate.a, want, delta * 6.0)
	visible = modulate.a > 0.01
	if visible:
		_map.queue_redraw()


## Смена названия: старое гаснет, новое проявляется.
func _set_name(n: String) -> void:
	if n == _shown_name:
		return
	_shown_name = n
	if _name_tw:
		_name_tw.kill()
	_name_tw = create_tween()
	_name_tw.tween_property(_name, "modulate:a", 0.0, 0.18)
	_name_tw.tween_callback(func() -> void:
		_name.text = n
		_fit_plate())
	_name_tw.tween_property(_name, "modulate:a", 1.0, 0.3)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"minimap") and not event.is_echo() and GameState.current == GameState.State.GAMEPLAY:
		Settings.set_value(&"minimap_visible", not bool(Settings.get_value(&"minimap_visible", true)))
		get_viewport().set_input_as_handled()


func _player_local() -> Vector2:
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	var main := get_tree().get_first_node_in_group(&"main")
	if p == null or main == null or main.room_manager.current_room == null:
		return Vector2.ZERO
	return (main.room_manager.current_room as Node2D).to_local(p.global_position)


func _draw_map() -> void:
	var cur := room_info(_room_id)
	if cur.is_empty():
		return
	var area := _map.size
	_map.draw_rect(Rect2(Vector2.ZERO, area), C_BG)
	var csz := Vector2(cur.size[0], cur.size[1])
	# масштаб: текущая комната занимает около 60% окна, соседи видны по краям
	var k := minf(area.x * 0.62 / csz.x, area.y * 0.62 / csz.y)
	var focus := csz * 0.5
	var center := area * 0.5
	var xf := func(p: Vector2) -> Vector2: return (center + (p - focus) * k).round()
	var visited: Array = Progress.visited_rooms
	# исследованные соседи
	for ex in cur.exits:
		var b := room_info(String(ex.to))
		if b.is_empty() or not StringName(b.id) in visited:
			continue
		var o := neighbor_origin(cur, ex, b)
		var op: Vector2 = xf.call(o)
		var r := Rect2(op, Vector2(b.size[0], b.size[1]) * k)
		_map.draw_rect(r, C_NEAR)
		_map.draw_rect(r, C_NEAR_EDGE, false, 1.0)
		# подпись соседа — если видимой части хватает места (то же название, что при входе)
		var vis := r.intersection(Rect2(Vector2.ZERO, area))
		var font := get_theme_default_font()
		if font and vis.size.x >= 28.0 and vis.size.y >= 11.0:
			var t := String(b.name)
			var w := vis.size.x - 4.0
			while t.length() > 3 and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > w:
				t = t.substr(0, t.length() - 2) + "."
			_map.draw_string(font, (vis.position + Vector2(2, 9)).round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(C_PASS, 0.7))
	# текущая комната
	var c0: Vector2 = xf.call(Vector2.ZERO)
	var cr := Rect2(c0, csz * k)
	_map.draw_rect(cr, C_ROOM)
	_map.draw_rect(cr.grow(1.0), C_ROOM_EDGE, false, 2.0)
	# открытые проходы (в тайник — только если он уже найден)
	for ex in cur.exits:
		var b2 := room_info(String(ex.to))
		if b2.get("secret", false) and not StringName(String(ex.to)) in visited:
			continue
		var ep: Vector2 = xf.call(Vector2(ex.pos[0], ex.pos[1]))
		var hh := Vector2(ex.half[0], ex.half[1]) * k
		ep.x = clampf(ep.x, cr.position.x, cr.end.x)
		ep.y = clampf(ep.y, cr.position.y, cr.end.y)
		var vertical_gap := hh.y >= hh.x
		var gap := Rect2(ep - (Vector2(2, maxf(hh.y, 3.0)) if vertical_gap else Vector2(maxf(hh.x, 3.0), 2)),
			Vector2(4, maxf(hh.y, 3.0) * 2.0) if vertical_gap else Vector2(maxf(hh.x, 3.0) * 2.0, 4))
		_map.draw_rect(gap, C_PASS)
	# двери-сокращения, статуи, жители
	for d in cur.get("doors", []):
		var dp: Vector2 = xf.call(Vector2(d.pos[0], d.pos[1]) - Vector2(0, 16))
		if Progress.is_done(String(d.key)):
			_icon("mm_shortcut", dp)
		elif Progress.is_done("flag/seen_locked/" + String(d.key)):
			_icon("mm_lock", dp)
	for s in cur.get("statues", []):
		if Progress.is_done("cp_lit/" + String(s.key)):
			var sp: Vector2 = xf.call(Vector2(s.pos[0], s.pos[1]) - Vector2(0, 16))
			_icon("mm_statue", sp)
	for n in cur.get("npcs", []):
		if Progress.is_done(String(MET_FLAGS.get(String(n.id), "?"))):
			var np: Vector2 = xf.call(Vector2(n.pos[0], n.pos[1]) - Vector2(0, 16))
			_icon("mm_npc", np)
	# герой
	var pp: Vector2 = xf.call(_player_local() - Vector2(0, 12))
	_icon("mm_player", pp)


func _icon(n: String, at: Vector2) -> void:
	var t: Texture2D = _icons.get(n)
	if t:
		_map.draw_texture(t, (at - t.get_size() * 0.5).round())
