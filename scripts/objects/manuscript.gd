extends Interactable
## Старинная рукопись. Этап 02: показывает название; чтение и кодекс — позже.

@export var manuscript_id: StringName = &"test_manuscript"


func _init() -> void:
	super()
	display_name = "Старинная рукопись"
	action_verb = "Прочитать"


func interact(by: Node) -> void:
	super.interact(by)
	GameEvents.message("«%s» — строки выцвели, но знаки эфира различимы." % display_name)
	GameEvents.manuscript_read.emit(manuscript_id)
