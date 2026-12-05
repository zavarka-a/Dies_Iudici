class_name SpellMechanism
extends Area2D
## Механизм, на который действует магия (этап 05): огненная чаша (Ignis) или кристалл (Resilio).
## Снаряд заклинания вызывает on_spell(element, projectile). Когда активны все механизмы
## одной группы (group_id) в комнате — открываются цели (Gate.open()). Состояние сохраняется.

signal activated

## fire — только огненный шар, orb — только сфера рикошета, any — любое заклинание.
@export var element: StringName = &"fire"
@export var group_id := "a"
@export var targets: Array[NodePath] = []
@export var xp_reward := 10
@export var hint_text := ""
## Этап 07: сюжетный флаг при срабатывании (механизм колокольни).
@export var set_flag := ""

var is_active := false


func _init() -> void:
	collision_layer = 1 << 7   # 8: механизмы
	collision_mask = 0
	monitoring = false
	monitorable = true


func _ready() -> void:
	add_to_group(&"spell_target")
	add_to_group(StringName("mech_" + group_id))
	if element == &"chain":
		add_to_group(&"vincula_target")   # этап 07: удалённый переключатель для VINCULA
	if Progress.is_done(_key()):
		_set_active(false)
		_check_group.call_deferred(false)


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "%s/%s" % [rid, name]


## true — снаряд поглощён механизмом.
func on_spell(el: StringName, _projectile: Node) -> bool:
	if is_active:
		return false
	if element != &"any" and el != element:
		if hint_text != "":
			GameEvents.hint(hint_text, 3.0)
		return false
	Progress.mark_done(_key())
	if set_flag != "":
		WorldState.set_flag(set_flag)
	Progress.add_xp(xp_reward, "механизм")
	_set_active(true)
	_check_group(true)
	return true


func _set_active(animate: bool) -> void:
	is_active = true
	var spr := get_node_or_null(^"Sprite") as CanvasItem
	var light := get_node_or_null(^"Light") as PointLight2D
	var flame := get_node_or_null(^"Flame") as CPUParticles2D
	if flame:
		flame.emitting = true
	var col := _color()
	if spr:
		spr.modulate = Color(1.4, 1.2, 1.1) if element == &"fire" else (col * 1.5 if element in [&"light", &"chain"] else Color(1.3, 1.2, 1.8))
	if light:
		light.color = col
		if animate:
			create_tween().tween_property(light, "energy", 1.3, 0.4)
		else:
			light.energy = 1.3
	if animate:
		AudioManager.play_sfx(&"mechanism", 0.05)
		CombatFX.burst(global_position + Vector2(0, -8), col, 20, 60.0, -20.0, 0.7)
	activated.emit()


func _check_group(animate: bool) -> void:
	for m in get_tree().get_nodes_in_group(StringName("mech_" + group_id)):
		if m.owner == owner and not m.is_active:
			return
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method(&"open"):
			t.call(&"open", animate)
	if animate and not targets.is_empty():
		GameEvents.message("Где-то со скрежетом поднялась решётка.")


func _color() -> Color:
	match element:
		&"fire": return Color(1.0, 0.6, 0.25)
		&"light": return Color(1.0, 0.92, 0.62)
		&"chain": return Color(0.72, 0.62, 1.0)
	return Color(0.65, 0.55, 1.0)
