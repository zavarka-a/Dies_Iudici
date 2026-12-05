class_name IllusionReveal
extends Area2D
## Ложное изображение / скрытая надпись (этап 07). Отвечает только на свет LUMEN:
##   • hide_nodes плавно растворяются (красивая фреска, «целая» стена, нарисованная дверь);
##   • show_nodes проявляются (проход, символ, настоящая стена);
##   • blocker (StaticBody2D) отключается — открывается проход;
##   • open_targets получают open() (дверь архива, решётка).
## Раскрытие запоминается навсегда: Progress.done["illusion/<комната>/<имя>"]; число раскрытых
## иллюзий влияет на состояние деревни (VillageState).

signal revealed

@export var hide_nodes: Array[NodePath] = []
@export var show_nodes: Array[NodePath] = []
@export var blocker: NodePath
@export var open_targets: Array[NodePath] = []
@export var message := ""
@export var xp_reward := 15
## Флаг мира, поднимаемый при раскрытии (например, "chapel_fresco_revealed").
@export var set_flag := ""

var is_revealed := false


func _init() -> void:
	collision_layer = 1 << 7   # механизмы и магические цели
	collision_mask = 0
	monitoring = false
	monitorable = true


func _ready() -> void:
	add_to_group(&"spell_target")
	add_to_group(&"illusion")
	for p in show_nodes:
		var n := get_node_or_null(p) as CanvasItem
		if n:
			n.visible = false
	if Progress.is_done(key()):
		_apply(false)


func key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "illusion/%s/%s" % [rid, name]


## true — снаряд/луч поглощён. Иллюзию видно насквозь только в свете LUMEN.
func on_spell(el: StringName, _p: Node) -> bool:
	if is_revealed or el != &"light":
		return false
	Progress.mark_done(key())
	if set_flag != "":
		WorldState.set_flag(set_flag)
	Progress.add_xp(xp_reward, "иллюзия")
	_apply(true)
	if message != "":
		GameEvents.message(message)
	return true


func _apply(animate: bool) -> void:
	is_revealed = true
	for p in hide_nodes:
		var n := get_node_or_null(p) as CanvasItem
		if n == null:
			continue
		if animate:
			var tw := create_tween()
			tw.tween_property(n, "modulate", Color(2.0, 1.9, 1.5, 0.6), 0.15)
			tw.tween_property(n, "modulate", Color(1.4, 1.3, 1.0, 0.0), 0.7)
			tw.tween_callback(n.hide)
		else:
			n.visible = false
	for p in show_nodes:
		var n2 := get_node_or_null(p) as CanvasItem
		if n2 == null:
			continue
		n2.visible = true
		if animate:
			n2.modulate.a = 0.0
			create_tween().tween_property(n2, "modulate:a", 1.0, 0.8).set_delay(0.3)
	var b := get_node_or_null(blocker)
	if b:
		for c in b.get_children():
			if c is CollisionShape2D:
				c.set_deferred(&"disabled", true)
	for p in open_targets:
		var t := get_node_or_null(p)
		if t and t.has_method(&"open"):
			t.call(&"open", animate)
	if animate:
		AudioManager.play_sfx(&"illusion_break", 0.05)
		CombatFX.burst(global_position, Color(1.0, 0.92, 0.6), 26, 50.0, -10.0, 0.9)
		var sh := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
		if sh and sh.shape is RectangleShape2D:
			var sz: Vector2 = (sh.shape as RectangleShape2D).size
			for i in 4:
				CombatFX.burst(global_position + Vector2(randf_range(-sz.x, sz.x) * 0.5, randf_range(-sz.y, sz.y) * 0.5), Color(1.0, 0.95, 0.75), 6, 25.0, -20.0, 0.8)
	revealed.emit()


## Сколько иллюзий уже раскрыто (по всему миру).
static func revealed_count() -> int:
	var n := 0
	for k in Progress.done:
		if String(k).begins_with("illusion/"):
			n += 1
	return n
