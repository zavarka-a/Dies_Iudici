class_name PlayerAnimation
extends AnimatedSprite2D
## Выбирает анимацию «<имя>_<направление>» и рассылает анимационные события
## для будущих систем (боя, заклинаний, взаимодействия).

## Событие на кадре анимации: "attack_hit", "cast_release", "interact_contact", "dodge_end".
signal animation_event(event_name: StringName)
## Короткая анимация (не цикл) закончилась.
signal action_finished(anim: StringName)

## Кадр, на котором шлётся событие. Подстраивается вместе с графикой.
const EVENTS := {
	&"attack": {2: &"attack_hit"},
	&"cast": {3: &"cast_release"},
	&"interact": {1: &"interact_contact"},
	&"dodge": {5: &"dodge_end"},
	&"defeat": {5: &"defeat_landed"},
}

var current_base: StringName = &"idle"
var current_dir: StringName = &"down"


func _ready() -> void:
	frame_changed.connect(_on_frame_changed)
	animation_finished.connect(_on_animation_finished)


## base: idle, walk, attack, dodge, hurt, cast, interact, defeat. dir: down, up, left, right.
func play_anim(base: StringName, dir: StringName, restart := false) -> void:
	var full := StringName("%s_%s" % [base, dir])
	if not sprite_frames or not sprite_frames.has_animation(full):
		push_warning("No animation " + full)
		return
	if full == animation and is_playing() and not restart:
		return
	# при смене только направления цикл продолжается с того же кадра — без рывка
	var keep_frame := base == current_base and sprite_frames.get_animation_loop(full) and not restart
	var f := frame
	var p := frame_progress
	current_base = base
	current_dir = dir
	play(full)
	if keep_frame:
		set_frame_and_progress(mini(f, sprite_frames.get_frame_count(full) - 1), p)


func _on_frame_changed() -> void:
	var table: Dictionary = EVENTS.get(current_base, {})
	if table.has(frame):
		animation_event.emit(table[frame])


func _on_animation_finished() -> void:
	action_finished.emit(current_base)
