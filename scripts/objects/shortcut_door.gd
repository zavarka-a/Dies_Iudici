class_name ShortcutDoor
extends Interactable
## Дверь-сокращение (этап 05): открывается только с одной стороны (open_side: -1 — слева, 1 — справа)
## или ключом (key_item). Открытая остаётся открытой навсегда, даже после поражения героя.

@export var open_side := 1.0
@export var key_item: StringName = &""
@export var locked_text := "Заперто с другой стороны."
## Этап 07: общий ключ для двери, которая стоит в двух комнатах (сокращение между ними).
@export var shared_key := ""

var is_open := false


func _init() -> void:
	super()
	display_name = "Тяжёлая дверь"
	action_verb = "Открыть"


func _ready() -> void:
	if Progress.is_done(persist_key()):
		_apply(true, false)


func persist_key() -> String:
	return "shortcut/" + shared_key if shared_key != "" else super.persist_key()


func can_interact(by: Node = null) -> bool:
	return super.can_interact(by) and not is_open


func interact(by: Node) -> void:
	if key_item != &"":
		if not Progress.has(key_item):
			Progress.mark_done("flag/seen_locked/" + persist_key())
			GameEvents.message("Заперто. Нужен ключ: %s." % Progress.item_name(key_item))
			AudioManager.play_sfx(&"locked", 0.05)
			return
	elif signf((by as Node2D).global_position.x - global_position.x) != signf(open_side):
		# этап 06: герой видел запертую дверь — Эдгар может о ней рассказать
		Progress.mark_done("flag/seen_locked/" + persist_key())
		GameEvents.message(locked_text)
		AudioManager.play_sfx(&"locked", 0.05)
		return
	super.interact(by)
	Progress.mark_done(persist_key())
	Progress.add_xp(10, "сокращение")
	_apply(true, true)
	GameEvents.message("Сокращение открыто" if key_item == &"" else "Ключ провернулся в замке.")


func _apply(o: bool, animate: bool) -> void:
	is_open = o
	var body := get_node_or_null(^"Body") as StaticBody2D
	if body:
		for c in body.get_children():
			if c is CollisionShape2D:
				c.set_deferred(&"disabled", o)
	var spr := get_node_or_null(^"Sprite") as Node2D
	if spr:
		if animate:
			AudioManager.play_sfx(&"door_open", 0.05)
			create_tween().tween_property(spr, "modulate:a", 0.15, 0.4)
		else:
			spr.modulate.a = 0.15
