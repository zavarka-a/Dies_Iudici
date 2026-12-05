class_name HouseDoor
extends Interactable
## Дверь в другую комнату (этап 07): дом, лавка, служебное помещение, лестница-сокращение.
## Открывается по E — в отличие от RoomExit, мимо которого можно пройти по улице.
## condition — когда дверь заперта (WorldState); knock — первая попытка «стучит», и дверь
## отпирают изнутри (дом звонаря). Состояние «отперто» сохраняется.

@export_file("*.tscn") var target_room := ""
@export var target_entrance: StringName = &""
@export var condition: Dictionary = {}
@export var locked_text := "Заперто."
@export var knock := false
@export var knock_text := "Изнутри отодвинули засов."


func _init() -> void:
	super()
	display_name = "Дверь"
	action_verb = "Войти"


func interact(by: Node) -> void:
	if knock and not Progress.is_done(persist_key()):
		Progress.mark_done(persist_key())
		AudioManager.play_sfx(&"door_open", 0.05, -4.0)
		GameEvents.message(knock_text)
		return
	if not condition.is_empty() and not WorldState.check(condition):
		GameEvents.message(locked_text)
		return
	super.interact(by)
	var main := get_tree().get_first_node_in_group(&"main")
	if main and main.get(&"room_manager") and target_room != "":
		AudioManager.play_sfx(&"door_open", 0.05, -6.0)
		main.room_manager.change_room(target_room, target_entrance)


func get_interaction_text() -> String:
	if knock and not Progress.is_done(persist_key()):
		return "Постучать"
	return action_verb
