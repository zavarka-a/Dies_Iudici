class_name PlayerAnimation
extends AnimatedSprite2D
## Анимации героя (вид сбоку): одна анимация на действие, направление — отражением
## VisualRoot (scale.x = ±1) в контроллере. Рассылает события на кадрах для будущих систем.

signal animation_event(event_name: StringName)
## Короткая (нецикличная) анимация закончилась.
signal action_finished(anim: StringName)

## Кадр, на котором шлётся событие. Подстраивается вместе с графикой.
const EVENTS := {
	&"attack": {3: &"attack_hit"},
	&"attack2": {3: &"attack_hit"},
	&"attack3": {3: &"attack_hit"},
	&"air_attack": {2: &"attack_hit"},
	&"cast": {2: &"cast_release"},
	&"interact": {1: &"interact_contact"},
	&"dodge": {3: &"dodge_end"},
	&"defeat": {3: &"defeat_landed"},
	&"land": {1: &"landed"},
}

var current_base: StringName = &"idle"


func _ready() -> void:
	frame_changed.connect(_on_frame_changed)
	animation_finished.connect(_on_animation_finished)


## base: idle, walk, run, jump, fall, land, attack, dodge, hurt, cast, defeat, interact, climb.
func play_anim(base: StringName, restart := false) -> void:
	if not sprite_frames or not sprite_frames.has_animation(base):
		push_warning("No animation " + base)
		return
	if base == animation and is_playing() and not restart:
		return
	# walk ↔ run используют одни кадры — продолжаем с того же, чтобы шаг не сбивался
	var keep := (base == &"walk" and current_base == &"run") or (base == &"run" and current_base == &"walk")
	var f := frame
	current_base = base
	play(base)
	if keep:
		set_frame_and_progress(mini(f, sprite_frames.get_frame_count(base) - 1), 0.0)


func _on_frame_changed() -> void:
	var table: Dictionary = EVENTS.get(current_base, {})
	if table.has(frame):
		animation_event.emit(table[frame])


func _on_animation_finished() -> void:
	action_finished.emit(current_base)
