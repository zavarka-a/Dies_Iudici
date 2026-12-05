class_name ConditionNode
extends Node2D
## Узел, который существует только при условии (этап 07): слои деревни A/B/C, лестница после
## рычага, NPC после события. Условие — словарь WorldState: {"village": ["C"]}, {"flag": "x"}.
## Если условие ложно — узел скрыт, его коллизии и области выключены. Пересчёт при
## GameEvents.world_changed (флаг поднят прямо в этой комнате).

@export var condition: Dictionary = {}
## Плавное появление/исчезновение при смене прямо на глазах у игрока.
@export var fade_time := 0.8

var active := true


func _ready() -> void:
	GameEvents.world_changed.connect(refresh.bind(true))
	refresh(false)


func refresh(animate := false) -> void:
	var want := WorldState.check(condition)
	if want == active and is_node_ready() and animate:
		return
	active = want
	_set_physics(self, want)
	if animate and fade_time > 0.0:
		if want:
			visible = true
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, fade_time)
		else:
			var tw := create_tween()
			tw.tween_property(self, "modulate:a", 0.0, fade_time)
			tw.tween_callback(hide)
	else:
		visible = want
		modulate.a = 1.0


static func _set_physics(n: Node, on: bool) -> void:
	for c in n.get_children():
		if c is CollisionShape2D or c is CollisionPolygon2D:
			c.set_deferred(&"disabled", not on)
		elif c is Area2D:
			(c as Area2D).set_deferred(&"monitorable", on and c.get_meta(&"monitorable", true))
			_set_physics(c, on)
		elif c is EnemyBase:
			c.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
			_set_physics(c, on)
		else:
			_set_physics(c, on)
