class_name StoryItem
extends Interactable
## Сюжетный предмет на месте (этап 07): лента сестры, документы приюта. Берётся один раз —
## состояние в Progress.done, предмет в инвентаре, флаги WorldState поднимаются.

@export var item_id: StringName = &""
@export var set_flags: PackedStringArray = []
@export var message := ""
@export var music: StringName = &""
## Пока условие ложно — предмет не виден и не берётся.
@export var condition: Dictionary = {}


func _init() -> void:
	super()
	action_verb = "Взять"


func _ready() -> void:
	if Progress.is_done(persist_key()) or Progress.has(item_id):
		queue_free()
		return
	if not condition.is_empty():
		GameEvents.world_changed.connect(_refresh)
		_refresh()


func _refresh() -> void:
	var ok := WorldState.check(condition)
	visible = ok
	enabled = ok


func interact(by: Node) -> void:
	if not enabled:
		return
	super.interact(by)
	Progress.mark_done(persist_key())
	Progress.add_item(item_id, 1)
	GameEvents.item_picked.emit(item_id, 1)
	for f in set_flags:
		WorldState.set_flag(f)
	if message != "":
		GameEvents.message(message)
	if music != &"":
		AudioManager.play_music(music, 2.0)
	AudioManager.play_sfx(&"pickup", 0.05)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)
