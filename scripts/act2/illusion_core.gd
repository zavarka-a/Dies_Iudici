class_name IllusionCore
extends Node2D
## Механизм иллюзии в дальней комнате приюта (этап 07, §7.9). Его «открывает» группа
## SpellMechanism (два световых символа LUMEN и удалённый переключатель VINCULA): ядро гаснет,
## деревня переходит в состояние C, герой получает документы приюта.

const FLAG := "village_illusion_disabled"

@export var documents: StringName = &"hospice_documents"


func _ready() -> void:
	if WorldState.flag(FLAG):
		_dim(false)


func open(animate := true) -> void:
	if WorldState.flag(FLAG):
		return
	_dim(animate)
	WorldState.set_flag(FLAG)
	if documents != &"" and not Progress.has(documents):
		Progress.add_item(documents, 1)
		GameEvents.item_picked.emit(documents, 1)
	Progress.add_xp(120, "иллюзия деревни снята")
	if animate:
		AudioManager.play_sfx(&"illusion_break", 0.0)
		AudioManager.stop_music(2.0)
		CombatFX.shake(0.5)
		GameEvents.message("Механизм погас. В ящике под ним — папка с бумагами приюта.")
	SaveSystem.autosave("иллюзия снята")


func _dim(animate: bool) -> void:
	for c in get_children():
		if c is PointLight2D:
			if animate:
				create_tween().tween_property(c, "energy", 0.0, 2.0)
			else:
				(c as PointLight2D).energy = 0.0
		elif c is CPUParticles2D:
			(c as CPUParticles2D).emitting = false
		elif c is CanvasItem:
			if animate:
				create_tween().tween_property(c, "modulate", Color(0.45, 0.45, 0.55), 2.0)
			else:
				(c as CanvasItem).modulate = Color(0.45, 0.45, 0.55)
