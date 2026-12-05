class_name AetherHusk
extends EnemyBase
## Aether Husk — существо, изменённое эфиром. Держит дистанцию, после заметного
## свечения в руке выпускает эфирный сгусток и делает паузу.

@export var bolt_speed := 120.0
@export var keep_distance := 95.0


func _ready() -> void:
	super._ready()
	sprite.animation_finished.connect(func() -> void:
		if sprite.animation == &"cast" and state != State.DEFEATED:
			_play(&"idle"))


func _chase(to_player: Vector2, _delta: float) -> void:
	var dist := absf(to_player.x)
	_set_facing(signf(to_player.x))
	if dist < keep_distance - 15.0:
		_walk(-signf(to_player.x), move_speed)
		_set_facing(signf(to_player.x))
		sprite.flip_h = facing < 0.0
	elif dist > attack_range - 10.0:
		_walk(signf(to_player.x), move_speed)  # слишком далеко для выстрела — подойти
	else:
		velocity.x = 0.0
		_play(&"idle")


func _start_windup() -> void:
	super._start_windup()
	_play(&"cast")


func _do_attack() -> void:
	var bolt: Node2D = load("res://scenes/enemies/husk_bolt.tscn").instantiate()
	var target := player.global_position + Vector2(0, -20) if player else global_position + Vector2(facing * 100, 0)
	var origin := global_position + Vector2(facing * 18, -30)
	bolt.set(&"direction", (target - origin).normalized())
	bolt.set(&"speed", bolt_speed)
	bolt.set(&"damage", damage)
	bolt.set(&"source", self)
	bolt.global_position = origin
	get_parent().add_child(bolt)
	AudioManager.play_sfx(&"husk_cast", 0.08)
