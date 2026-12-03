extends Node
## Шина игровых событий (autoload "GameEvents"). Объекты сообщают о событиях,
## будущие системы (кодекс, инвентарь, квесты, диалоги) подписываются на них.

signal interaction(target: Node, by: Node)
## Короткое сообщение игроку (показывает слой Notifications).
signal notify(text: String)
## Тестовые точки подключения будущих систем.
signal manuscript_read(manuscript_id: StringName)
signal mineral_deposit_probed(mineral_id: StringName, deposit: Node)
signal alchemy_tool_acquired
signal door_toggled(door: Node, is_open: bool)
signal chest_opened(chest: Node)


func emit_interaction(target: Node, by: Node) -> void:
	interaction.emit(target, by)


func message(text: String) -> void:
	notify.emit(text)
