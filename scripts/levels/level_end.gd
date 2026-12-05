extends Area2D
## Конец первого уровня: герой останавливается у дороги к деревне, затем титр «DIES MORTIS — Первый уровень завершён».

@export var lines: PackedStringArray = []
var _done := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 1
	body_entered.connect(_on_body)


func _on_body(b: Node) -> void:
	if _done or not b.is_in_group(&"player"):
		return
	_done = true
	var player: PlayerController = b
	player.set_control_enabled(false)
	await get_tree().create_timer(0.8).timeout
	AudioManager.stop_music(4.0)
	GameState.change_state(GameState.State.LEVEL_COMPLETE)
	GameEvents.level_completed.emit()
