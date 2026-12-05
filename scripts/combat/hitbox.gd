class_name Hitbox
extends Area2D
## Активная область удара. За одну активацию бьёт каждую цель не больше одного раза —
## держи её включённой хоть 10 кадров, урон пройдёт единожды.
##   hitbox.activate(0.12)   # включить на 0.12 с

signal hit_landed(target: Hurtbox, hit: Dictionary)

@export var damage := 15.0
@export var kind: StringName = &"melee"
@export var knockback := Vector2(120, -60)
## Отражать отбрасывание по направлению взгляда владельца (scale.x визуала).
@export var source: Node
## Удар можно парировать (ПКМ в окне парирования). У босса — только помеченные атаки.
@export var parryable := false
## Этап 07: сила оглушения (булава — больше), передаётся в удар как "stagger".
var stagger := 1.0

var active := false
var _hit: Array[Area2D] = []
var _left := 0.0


func _init() -> void:
	monitoring = false
	monitorable = false


func activate(duration: float) -> void:
	_hit.clear()
	_left = duration
	active = true
	set_deferred(&"monitoring", true)


func deactivate() -> void:
	active = false
	_left = 0.0
	set_deferred(&"monitoring", false)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if monitoring:
		for a in get_overlapping_areas():
			if a is Hurtbox and a not in _hit:
				_try_hit(a)
	_left -= delta
	if _left <= 0.0:
		deactivate()


func _try_hit(h: Hurtbox) -> void:
	_hit.append(h)
	var dir := signf(h.global_position.x - global_position.x)
	if dir == 0.0:
		dir = 1.0
	var hit := {
		"damage": damage, "kind": kind, "source": source if source else owner,
		"knockback": Vector2(knockback.x * dir, knockback.y), "position": (global_position + h.global_position) * 0.5,
		"parryable": parryable, "stagger": stagger,
	}
	if h.receive(hit):
		hit_landed.emit(h, hit)
