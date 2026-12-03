extends Interactable
## Внешний алхимический инструмент. Подбор открывает тестовое применение эфира (клавиши 1–4).


func _init() -> void:
	super()
	display_name = "Алхимический инструмент"
	action_verb = "Взять"


func interact(by: Node) -> void:
	super.interact(by)
	var stats: PlayerStats = by.get(&"stats") if by else null
	if stats:
		stats.has_alchemy_tool = true
	GameEvents.message("Латунное кольцо холодит ладонь. Эфир откликается (1–4).")
	GameEvents.alchemy_tool_acquired.emit()
	enabled = false
	var holder := get_parent()
	if holder is CanvasItem:
		holder.hide()
