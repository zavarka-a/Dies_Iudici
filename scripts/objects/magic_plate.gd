class_name MagicPlate
extends Area2D
## Магическая плита (этап 07). Горит, пока на ней стоит герой или образ IMAGO, и ещё hold_time
## секунд после того, как с неё сошли. Когда горят все плиты группы — открываются цели и это
## запоминается навсегда. Так задачу можно решить двумя способами: образом IMAGO на одной плите
## или быстрым обходом по длинному пути, пока первая плита ещё светится.

@export var group_id := "a"
@export var hold_time := 3.5
@export var targets: Array[NodePath] = []
@export var solved_message := "Плиты отозвались. Где-то сдвинулся камень."

var lit := 0.0
var _solved := false
var _glow: Node2D


func _init() -> void:
	collision_layer = 0
	collision_mask = 1 << 1
	monitorable = false


func _ready() -> void:
	add_to_group(StringName("plate_" + group_id))
	_glow = get_node_or_null(^"Glow") as Node2D
	if Progress.is_done(_key()):
		_solved = true
		lit = 999.0
		_open(false)


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "plates/%s/%s" % [rid, group_id]


func pressed() -> bool:
	for b in get_overlapping_bodies():
		if b.is_in_group(&"player"):
			return true
	for d in get_tree().get_nodes_in_group(&"decoy"):
		var p: Vector2 = (d as Node2D).global_position
		if absf(p.x - global_position.x) < 14.0 and absf(p.y - global_position.y) < 20.0:
			return true
	return false


func _physics_process(delta: float) -> void:
	if _solved:
		return
	var was := lit > 0.0
	if pressed():
		if not was:
			AudioManager.play_sfx(&"mechanism", 0.08, -8.0)
		lit = hold_time
	else:
		lit = maxf(lit - delta, 0.0)
	if _glow:
		_glow.modulate = Color(1, 1, 1, clampf(lit / hold_time, 0.15, 1.0) if lit > 0.0 else 0.15)
	if lit > 0.0:
		_check_group()


func _check_group() -> void:
	for p in get_tree().get_nodes_in_group(StringName("plate_" + group_id)):
		if p.owner == owner and float(p.get(&"lit")) <= 0.0:
			return
	for p in get_tree().get_nodes_in_group(StringName("plate_" + group_id)):
		if p.owner == owner:
			p.call(&"_mark_solved")
	Progress.mark_done(_key())
	Progress.add_xp(20, "плиты")
	GameEvents.message(solved_message)
	AudioManager.play_sfx(&"seal_open", 0.05)
	_open(true)


func _mark_solved() -> void:
	_solved = true
	lit = 999.0
	if _glow:
		_glow.modulate = Color(1.3, 1.2, 0.9, 1.0)


func _open(animate: bool) -> void:
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method(&"open"):
			t.call(&"open", animate)
