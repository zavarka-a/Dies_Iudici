extends Area2D
## Сюжетный триггер: монолог, подсказка, смена музыки, контрольная точка. Срабатывает
## один раз за игру (если once) — повторный вход в комнату не повторяет реплики.

@export var lines: PackedStringArray = []
@export var hint_text := ""
@export var hint_time := 6.0
@export var music: StringName = &""
@export var once := true
## Требуемый предмет (пусто — без условия) и запрет, если предмет уже есть.
@export var require_item: StringName = &""
@export var forbid_item: StringName = &""
## Этап 07: условие WorldState (пусто — без условия), флаги и действия при срабатывании.
@export var condition: Dictionary = {}
@export var set_flags: PackedStringArray = []
@export var actions: Dictionary = {}
## Герой замирает на столько секунд (реакция без монолога: дом бабушки).
@export var pause_player := 0.0

var _fired := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 1
	monitorable = false
	body_entered.connect(_on_body)
	if once and Progress.is_done(_key()):
		_fired = true


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "%s/%s" % [rid, name]


func _on_body(b: Node) -> void:
	if _fired or not b.is_in_group(&"player"):
		return
	if require_item != &"" and not Progress.has(require_item):
		return
	if forbid_item != &"" and Progress.has(forbid_item):
		return
	if not condition.is_empty() and not WorldState.check(condition):
		return
	_fired = true
	if once:
		Progress.mark_done(_key())
	if music != &"":
		AudioManager.play_music(music)
	if hint_text != "":
		GameEvents.hint(hint_text, hint_time)
	# этап 07: сюжетные флаги и действия WorldState (дом бабушки, вход в деревню и т. п.)
	for f in set_flags:
		WorldState.set_flag(f)
	if not actions.is_empty():
		WorldState.apply(actions)
	if pause_player > 0.0 and b.has_method(&"set_control_enabled"):
		b.call(&"set_control_enabled", false)
		if b is CharacterBody2D:
			(b as CharacterBody2D).velocity.x = 0.0
		await get_tree().create_timer(pause_player).timeout
		if is_instance_valid(b):
			b.call(&"set_control_enabled", true)
