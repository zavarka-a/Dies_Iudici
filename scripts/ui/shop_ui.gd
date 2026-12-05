extends Control
## Лавка Северина (этап 06): книжный разворот — слева «Купить», справа «Продать».
## Ассортимент — data/shops/<id>.json, только уже существующие предметы. Валюта — те же
## золотые монеты в мешочках. Ключи, сюжетные предметы, экипировку и страницы продать нельзя.

var _open := false
var _shop: Dictionary = {}
var _book: Control
var _left: VBoxContainer
var _right: VBoxContainer
var _info: Label
var _gold: Label
var _say: Label


func _ready() -> void:
	add_to_group(&"shop_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_book = BookUI.make_spread(self)
	var lp := BookUI.page(_book, false)
	var rp := BookUI.page(_book, true)
	BookUI.title(BookUI.LEFT_PAGE, "Купить", _book)
	BookUI.title(BookUI.RIGHT_PAGE, "Продать", _book)
	_left = VBoxContainer.new()
	_left.size = Vector2(lp.size.x, 300)
	_left.add_theme_constant_override(&"separation", 6)
	lp.add_child(_left)
	_right = VBoxContainer.new()
	_right.size = Vector2(rp.size.x, 300)
	_right.add_theme_constant_override(&"separation", 6)
	rp.add_child(_right)
	_say = BookUI.ink("", 16, BookUI.INK_SOFT, true)
	_say.position = Vector2(0, 320)
	_say.size = Vector2(lp.size.x, 60)
	lp.add_child(_say)
	_info = BookUI.ink("", 16, BookUI.INK_SOFT, true)
	_info.position = Vector2(0, 320)
	_info.size = Vector2(rp.size.x, 120)
	rp.add_child(_info)
	_gold = BookUI.ink("", 16, BookUI.INK)
	_gold.position = Vector2(0, 460)
	_gold.size = Vector2(lp.size.x, 24)
	lp.add_child(_gold)
	var close := BookUI.ink("Esc — закрыть", 16, BookUI.INK_SOFT)
	close.position = Vector2(rp.size.x - 170, 460)
	rp.add_child(close)


func open(shop_id: String) -> void:
	var path := "res://data/shops/%s.json" % shop_id
	if not ResourceLoader.exists(path):
		return
	_shop = (load(path) as JSON).data
	_open = true
	visible = true
	_say.text = ""
	GameState.change_state(GameState.State.INVENTORY)
	BookUI.open_anim(_book)
	AudioManager.play_sfx(&"book_open", 0.05, -4.0)
	_refresh()


func close() -> void:
	_open = false
	visible = false
	if GameState.is_state(GameState.State.INVENTORY):
		GameState.change_state(GameState.State.GAMEPLAY)


func is_open() -> bool:
	return _open


func _refresh() -> void:
	for c in _left.get_children():
		c.queue_free()
	for c in _right.get_children():
		c.queue_free()
	for e in _shop.get("buy", []):
		var id := StringName(e.id)
		var price := int(e.price)
		var b := _row(id, "%s — %d зол." % [Progress.item_name(id), price], func() -> void: _buy(id, price))
		b.mouse_entered.connect(func() -> void: _info.text = "%s\n%s" % [Progress.item_name(id), String(e.get("desc", ""))])
		_left.add_child(b)
	var sell: Dictionary = _shop.get("sell", {})
	var any := false
	for id in sell:
		var sid := StringName(id)
		var n := Progress.count(sid)
		if n <= 0 or Progress.ITEMS.get(sid, {}).get("unique", false) or Progress.ITEMS.get(sid, {}).get("kind", "") == "key":
			continue
		any = true
		var price := int(sell[id])
		_right.add_child(_row(sid, "%s ×%d — %d зол." % [Progress.item_name(sid), n, price], func() -> void: _sell(sid, price)))
	if not any:
		_right.add_child(BookUI.ink("Продать нечего.", 16, BookUI.INK_SOFT))
	_gold.text = "Золото: %d" % Progress.gold


func _row(id: StringName, text: String, cb: Callable) -> Button:
	var b := BookUI.button(text, cb, 16)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = UISkin.icon(Progress.item_icon_id(id), 1)
	b.expand_icon = false
	b.custom_minimum_size = Vector2(_left.size.x, 15 * BookUI.K)
	return b


func _buy(id: StringName, price: int) -> void:
	var lines: Dictionary = _shop.get("lines", {})
	if not Progress.spend_gold(price):
		_say.text = "%s: — %s" % [_shop.get("name", ""), lines.get("poor", "")]
		AudioManager.play_sfx(&"locked", 0.05, -6.0)
		return
	Progress.add_item(id, 1)
	Progress.done["shop/%s/bought" % _shop.get("id", "")] = int(Progress.done.get("shop/%s/bought" % _shop.get("id", ""), 0)) + 1
	_say.text = "%s: — %s" % [_shop.get("name", ""), lines.get("bought", "")]
	AudioManager.play_sfx(&"coin", 0.05)
	_refresh()


func _sell(id: StringName, price: int) -> void:
	if not Progress.remove_item(id, 1):
		return
	Progress.add_gold(price)
	AudioManager.play_sfx(&"coin", 0.05)
	_refresh()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"inventory"):
		close()
		get_viewport().set_input_as_handled()
