extends Interactable
## Фонарь: зажечь / погасить. Свет — дочерний PointLight2D (тёплый), может мерцать.

@export var light: PointLight2D
@export var lit := true


func _init() -> void:
	super()
	display_name = "Фонарь"


func _ready() -> void:
	_apply()


func get_interaction_text() -> String:
	return "%s: %s" % ["Погасить" if lit else "Зажечь", display_name]


func interact(by: Node) -> void:
	lit = not lit
	_apply()
	super.interact(by)
	GameEvents.message("Фитиль вспыхивает, тени отступают." if lit else "Огонёк гаснет.")


func _apply() -> void:
	if light:
		light.enabled = lit
