class_name Projectile
extends Area2D
## Снаряд: летит по прямой, бьёт первую цель (Hurtbox по маске) или гаснет о стену.
## Используется для Aether Orb героя и эфирных сгустков Aether Husk.

@export var speed := 260.0
@export var damage := 20.0
@export var kind: StringName = &"spell"
@export var lifetime := 2.0
@export var knockback := Vector2(80, -40)
## Снаряд можно отбить ПКМ (золотая кайма) — он полетит обратно и ранит врагов.
@export var deflectable := false
var direction := Vector2.RIGHT
var deflected := false
var source: Node
var _dead := false

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	area_entered.connect(_on_area)
	body_entered.connect(_on_body)
	rotation = direction.angle()
	if sprite:
		sprite.play(&"fly")


func _physics_process(delta: float) -> void:
	if _dead:
		return
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		_pop(false)


func _on_area(a: Area2D) -> void:
	if _dead or not (a is Hurtbox):
		return
	var hit := {"damage": damage, "kind": kind, "source": source, "position": global_position, "projectile": self,
		"knockback": Vector2(knockback.x * signf(direction.x if direction.x != 0.0 else 1.0), knockback.y)}
	if (a as Hurtbox).receive(hit):
		_pop(true)


## Отбит парированием: разворот, удвоенная скорость, бьёт противников (слой 4).
func deflect(by: Node) -> void:
	if _dead or deflected:
		return
	deflected = true
	source = by
	direction = -direction
	rotation = direction.angle()
	speed *= 1.6
	damage *= 1.5
	lifetime = 2.0
	collision_mask = (collision_mask & 1) | (1 << 3)
	modulate = Color(1.6, 1.3, 0.6)
	CombatFX.spark(global_position, Color(1.0, 0.85, 0.4), 0.9)


func _on_body(_b: Node) -> void:
	_pop(false)


func _pop(hit: bool) -> void:
	if _dead:
		return
	_dead = true
	set_deferred(&"monitoring", false)
	if hit:
		CombatFX.impact(global_position, 0.6, modulate)
	else:
		AudioManager.play_sfx(&"orb_fizzle", 0.1, -6.0)
	if sprite and sprite.sprite_frames.has_animation(&"pop"):
		rotation = 0.0
		sprite.play(&"pop")
		await sprite.animation_finished
	queue_free()
