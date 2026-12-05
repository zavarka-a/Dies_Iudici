extends Interactable
## Контрольная точка (святилище): восстанавливает здоровье и эфир, запоминает место
## перезапуска после поражения и сохраняет игру (автосохранение). Это условная игровая механика,
## а не сюжетное возрождение героя. Побеждённые противники от отдыха не возвращаются.

@export var entrance: StringName = &"checkpoint"
@export var light: PointLight2D

var _lit := false


func _init() -> void:
	super()
	display_name = "Святилище"
	action_verb = "Отдохнуть"


func _ready() -> void:
	var room := owner
	_lit = room != null and Progress.checkpoint_room == room.scene_file_path and Progress.checkpoint_entrance == entrance
	if light:
		light.energy = 1.2 if _lit else 0.35


func interact(by: Node) -> void:
	super.interact(by)
	var room := owner
	Progress.set_checkpoint(room.scene_file_path, entrance)
	Progress.mark_done("cp_lit/" + persist_key())   # этап 06: статуя отмечается на мини-карте
	var stats: PlayerStats = by.get(&"stats")
	if stats:
		stats.reset_stats()
	AudioManager.play_sfx(&"checkpoint", 0.0)
	if light:
		create_tween().tween_property(light, "energy", 1.2, 0.6)
	GameEvents.message("Пламя разгорается. Силы возвращаются. Здесь можно начать снова.")
	if not _lit:
		_lit = true
		Progress.add_xp(15, "святилище")
	SaveSystem.autosave("святилище")
	if not Progress.pending_pages().is_empty() and Progress.grimoire() != null:
		GameEvents.hint("В гримуаре есть нерасшифрованные страницы ({grimoire}).", 5.0)
