class_name VillageRoom
extends Room
## Комната деревни (этап 07): свет, музыка и эмбиент зависят от состояния деревни (VillageState).
## Слои A/B/C — узлы ConditionNode внутри комнаты; здесь — только общий тон.

@export var ambient_a := Color(1.0, 0.9, 0.76)
@export var ambient_b := Color(0.9, 0.84, 0.78)
@export var ambient_c := Color(0.5, 0.56, 0.68)
@export var music_a: StringName = &""
@export var music_b: StringName = &""
@export var music_c: StringName = &""
@export var ambience_a: StringName = &""
@export var ambience_c: StringName = &""

var state := ""


func _ready() -> void:
	_pick()
	super._ready()
	GameEvents.world_changed.connect(_on_world)


func _pick() -> void:
	state = VillageState.current()
	match state:
		"A":
			ambient_color = ambient_a
			if music_a != &"":
				music = music_a
			if ambience_a != &"":
				ambience = ambience_a
		"B":
			ambient_color = ambient_b
			if music_b != &"":
				music = music_b
			elif music_a != &"":
				music = music_a
			if ambience_a != &"":
				ambience = ambience_a
		_:
			ambient_color = ambient_c
			if music_c != &"":
				music = music_c
			if ambience_c != &"":
				ambience = ambience_c


## Иллюзия погасла прямо здесь (приют): свет медленно холодеет, музыка меняется.
func _on_world() -> void:
	var old := state
	_pick()
	if old == state:
		return
	var cm := get_node_or_null(^"Lighting/Ambient") as CanvasModulate
	if cm:
		create_tween().tween_property(cm, "color", ambient_color, 2.5)
	if music != &"":
		AudioManager.play_music(music, 2.0)
	AudioManager.play_ambience(ambience)
