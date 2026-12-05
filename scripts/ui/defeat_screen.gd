extends Control
## Экран поражения. Перезапуск с последней контрольной точки — условная механика
## демоверсии (сюжетное «возвращение» героя происходит гораздо позже).

const P := preload("res://scripts/core/gothic_palette.gd")
const UI_FONT := "res://assets/fonts/DiesIudiciPixel-Regular.ttf"

var _ready_to_continue := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	if ResourceLoader.exists(UI_FONT):
		var th := Theme.new()
		th.default_font = load(UI_FONT)
		theme = th
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.03, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.offset_left = -400
	v.offset_right = 400
	v.offset_top = -120
	v.offset_bottom = 120
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override(&"separation", 18)
	add_child(v)
	var t := Label.new()
	t.text = "Тьма смыкается"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override(&"font_size", 54)
	t.add_theme_color_override(&"font_color", P.CRIMSON_CLOTH.lightened(0.15))
	v.add_child(t)
	var s := Label.new()
	s.text = "Enter / ЛКМ — продолжить с последней контрольной точки"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override(&"font_size", 22)
	s.add_theme_color_override(&"font_color", P.PARCHMENT)
	v.add_child(s)
	var n := Label.new()
	n.text = "Противники вернулись на свои места. Открытые пути, находки, золото и изученная магия сохраняются."
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_font_size_override(&"font_size", 16)
	n.add_theme_color_override(&"font_color", Color(P.PARCHMENT, 0.55))
	v.add_child(n)
	GameEvents.player_defeated.connect(show_screen)


func show_screen() -> void:
	GameState.change_state(GameState.State.CUTSCENE)
	Progress.on_player_death()  # обычные противники вернутся; боссы, сокращения и находки — нет
	AudioManager.stop_music(1.5)
	GameEvents.boss_ended.emit()
	visible = true
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.8)
	await tw.finished
	_ready_to_continue = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _ready_to_continue:
		return
	var go: bool = (event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if go:
		get_viewport().set_input_as_handled()
		_ready_to_continue = false
		var main := get_tree().get_first_node_in_group(&"main")
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		main.room_manager.respawn()
		await tw.finished
		visible = false
