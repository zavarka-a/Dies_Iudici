extends Interactable
## Дверь: открывается и закрывается, коллизия отключается в открытом состоянии.

@export var body: StaticBody2D
@export var sprite: Sprite2D
@export var closed_texture: Texture2D
@export var open_texture: Texture2D
@export var is_open := false
## Выход в другую комнату, который работает только при открытой двери (может быть пустым).
@export var linked_exit: Area2D


func _init() -> void:
	super()
	display_name = "Дверь"


func _ready() -> void:
	_apply()


func get_interaction_text() -> String:
	return "%s: %s" % ["Закрыть" if is_open else "Открыть", display_name]


func interact(by: Node) -> void:
	is_open = not is_open
	_apply()
	super.interact(by)
	GameEvents.door_toggled.emit(self, is_open)


func _apply() -> void:
	if sprite:
		if open_texture or not is_open:
			sprite.texture = open_texture if is_open else closed_texture
		# нет кадра «открыто» — створка уходит, остаётся тёмный проём позади
		sprite.visible = not is_open or open_texture != null
	if linked_exit:
		linked_exit.set(&"enabled", is_open)
	if body:
		for c in body.get_children():
			if c is CollisionShape2D:
				c.set_deferred(&"disabled", is_open)
