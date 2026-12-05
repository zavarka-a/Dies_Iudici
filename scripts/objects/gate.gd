class_name Gate
extends Node2D
## Решётка / дверь арены: закрыта — держит проход (StaticBody2D), открывается подъёмом.
## Управляется ареной или печатью; persist_open — запоминать открытие навсегда.

@export var start_open := false
@export var persist_open := false
@export var lift := 64.0

var is_open := false

var sprite: Node2D
var body: StaticBody2D


func _ready() -> void:
	_nodes()
	if not _set_early:
		_apply(start_open or (persist_open and Progress.is_done(_key())), false)


## Арена может открыть решётку раньше, чем та получит _ready (соседний узел выше по дереву).
var _set_early := false


func _nodes() -> void:
	if sprite == null:
		sprite = get_node(^"Sprite")
		body = get_node(^"Body")


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "%s/%s" % [rid, name]


func open(animate := true) -> void:
	if persist_open:
		Progress.mark_done(_key())
	_apply(true, animate)


func close(animate := true) -> void:
	_apply(false, animate)


func _apply(o: bool, animate: bool) -> void:
	_nodes()
	if not is_node_ready():
		_set_early = true
	if o == is_open and animate:
		return
	is_open = o
	for c in body.get_children():
		if c is CollisionShape2D:
			c.set_deferred(&"disabled", o)
	var y := -lift if o else 0.0
	if animate:
		AudioManager.play_sfx(&"gate", 0.05)
		CombatFX.shake(0.15)
		create_tween().tween_property(sprite, "position:y", y, 0.45 if o else 0.2)
	else:
		sprite.position.y = y
