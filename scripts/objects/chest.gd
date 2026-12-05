extends Interactable
## Сундук или сумка с добычей. Открывается один раз за всю игру (ключ в Progress):
## после перезапуска с контрольной точки уже открыт и пуст.

@export var sprite: Sprite2D
@export var open_texture: Texture2D
## Содержимое: {"old_blade": 1, "bandage": 2}
@export var loot: Dictionary = {}
## Строки монолога после открытия (необязательно).
@export var after_lines: PackedStringArray = []
@export var empty_text := "Сундук пуст. Кто-то побывал здесь раньше."
## Этап 07: условие WorldState, без которого сундук заперт (разрешение хозяйки, испытание).
@export var condition: Dictionary = {}
@export var locked_text := "Заперто."

var opened := false


func _init() -> void:
	super()
	display_name = "Сундук"
	action_verb = "Открыть"


func _ready() -> void:
	if Progress.is_done(persist_key()):
		_set_open()


func can_interact(by: Node = null) -> bool:
	return super.can_interact(by) and not opened


func interact(by: Node) -> void:
	if not condition.is_empty() and not WorldState.check(condition):
		AudioManager.play_sfx(&"locked", 0.05, -4.0)
		GameEvents.message(locked_text)
		return
	_set_open()
	Progress.mark_done(persist_key())
	super.interact(by)
	AudioManager.play_sfx(&"chest_open", 0.05)
	if loot.is_empty():
		GameEvents.message(empty_text)
	for id in loot:
		Progress.add_item(StringName(id), int(loot[id]))
		GameEvents.item_picked.emit(StringName(id), int(loot[id]))
		if StringName(id) == &"gold":
			CombatFX.burst(global_position + Vector2(0, -12), Color(1.0, 0.82, 0.3), 16, 70.0, 120.0, 0.7)
			AudioManager.play_sfx(&"coin", 0.08)
		elif Progress.get_equipment(StringName(id)) != null:
			SaveSystem.autosave("находка")
	Progress.add_xp(8, "тайник")
	GameEvents.chest_opened.emit(self)


func _set_open() -> void:
	opened = true
	if sprite and open_texture:
		sprite.texture = open_texture
