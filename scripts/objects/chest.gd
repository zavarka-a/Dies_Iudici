extends Interactable
## Сундук. Этап 02: открывается один раз и шлёт событие; лут — вместе с инвентарём.

@export var sprite: Sprite2D
@export var open_texture: Texture2D

var opened := false


func _init() -> void:
	super()
	display_name = "Сундук"
	action_verb = "Открыть"


func can_interact(by: Node = null) -> bool:
	return super.can_interact(by) and not opened


func interact(by: Node) -> void:
	opened = true
	if sprite and open_texture:
		sprite.texture = open_texture
	super.interact(by)
	GameEvents.message("Сундук пуст. Кто-то побывал здесь раньше.")
	GameEvents.chest_opened.emit(self)
