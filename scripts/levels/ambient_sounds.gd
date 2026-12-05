extends Node2D
## Редкие далёкие звуки комнаты (этап 06): капли, скрип дерева, звяканье цепи, далёкий гул.
## Чисто декоративно; при «Атмосферные эффекты: минимум» молчит, при «средне» — реже.

@export var sounds: PackedStringArray = ["drip"]
@export var min_interval := 6.0
@export var max_interval := 14.0
@export var volume_db := -14.0

var _t := 0.0


func _ready() -> void:
	_t = randf_range(min_interval * 0.5, max_interval)


func _process(delta: float) -> void:
	var lvl := int(Settings.get_value(&"atmosphere", 2))
	if lvl <= 0 or sounds.is_empty():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = randf_range(min_interval, max_interval) * (1.0 if lvl >= 2 else 1.8)
	AudioManager.play_sfx(StringName(sounds[randi() % sounds.size()]), 0.12, volume_db + randf_range(-4.0, 0.0))
