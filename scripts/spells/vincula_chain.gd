class_name VinculaChain
extends Node2D
## VINCULA — Эфирные цепи (этап 07). Цепь из руки к ближайшей подходящей цели в направлении прицела:
##   • удалённые магические переключатели и особые платформы (группа vincula_target, on_spell(&"chain"));
##   • противники — bind(секунды): ненадолго не могут двигаться и атаковать; боссы только замедляются.
## Произвольные физические объекты цепь не двигает: работает лишь с тем, что для неё предназначено.
## Нет цели — цепь вытягивается в пустоту и рассыпается.

const COLOR := Color(0.72, 0.62, 1.0)

var direction := Vector2.RIGHT
var reach := 200.0
var bind_time := 1.5
var source: Node

var _target: Node2D
var _end := Vector2.ZERO
var _t := 0.0
var _hit := false
const EXTEND := 0.16
const HOLD := 0.38


func _ready() -> void:
	z_index = 6
	top_level = true
	direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	_target = find_target(global_position, direction, reach, get_tree(), source)
	_end = (_target.global_position + _aim_offset(_target) - global_position) if _target else direction * reach * 0.75
	AudioManager.play_sfx(&"chain_clink", 0.08, 0.0)


static func _aim_offset(t: Node) -> Vector2:
	if t.has_method(&"chain_point"):
		return t.call(&"chain_point")
	if t is EnemyBase or t.is_in_group(&"boss"):
		return Vector2(0, -24)
	return Vector2(0, -8)


## Лучшая цель: в пределах дальности, в конусе прицела, без стены между героем и целью.
static func find_target(from: Vector2, dir: Vector2, max_reach: float, tree: SceneTree, src: Node) -> Node2D:
	var best: Node2D = null
	var best_score := INF
	var candidates: Array = tree.get_nodes_in_group(&"vincula_target") + tree.get_nodes_in_group(&"enemies") + tree.get_nodes_in_group(&"boss")
	for c in candidates:
		if not (c is Node2D) or not is_instance_valid(c) or c == src:
			continue
		if c.has_method(&"accepts_chain") and not c.call(&"accepts_chain"):
			continue
		if c is EnemyBase and (c as EnemyBase).state == EnemyBase.State.DEFEATED:
			continue
		var p: Vector2 = (c as Node2D).global_position + _aim_offset(c)
		var rel := p - from
		var d := rel.length()
		if d > max_reach or d < 4.0:
			continue
		var cosang := rel.normalized().dot(dir)
		if cosang < 0.55:
			continue
		if not c.get(&"chain_ignore_walls") and _blocked(from, p, c, tree):
			continue
		var score := d * (2.0 - cosang) * (0.6 if c.is_in_group(&"vincula_target") else 1.0)
		if score < best_score:
			best_score = score
			best = c
	return best


static func _blocked(from: Vector2, to: Vector2, _c: Node, tree: SceneTree) -> bool:
	var space := tree.root.get_world_2d().direct_space_state
	var vp := tree.get_first_node_in_group(&"main")
	if vp and vp.get(&"world_viewport"):
		space = (vp.get(&"world_viewport") as Viewport).world_2d.direct_space_state
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	return not space.intersect_ray(q).is_empty()


func _process(delta: float) -> void:
	_t += delta
	if not _hit and _t >= EXTEND:
		_hit = true
		_apply()
	if _target and is_instance_valid(_target):
		_end = _target.global_position + _aim_offset(_target) - global_position
	if _t >= EXTEND + HOLD:
		set_process(false)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.2)
		tw.tween_callback(queue_free)
	queue_redraw()


func _apply() -> void:
	if _target == null or not is_instance_valid(_target):
		CombatFX.spark(global_position + _end, COLOR, 0.5)
		AudioManager.play_sfx(&"orb_fizzle", 0.1, -6.0)
		return
	CombatFX.burst(global_position + _end, COLOR, 14, 40.0, -10.0, 0.6)
	AudioManager.play_sfx(&"chain_bind", 0.06, -2.0)
	if _target.has_method(&"on_spell"):
		_target.call(&"on_spell", &"chain", self)
	elif _target.has_method(&"bind"):
		_target.call(&"bind", bind_time)


func _draw() -> void:
	var k := clampf(_t / EXTEND, 0.0, 1.0)
	var end := _end * k
	var len := end.length()
	if len < 1.0:
		return
	var dir := end / len
	var n := dir.orthogonal()
	var sag := 6.0 * (1.0 - k) + 2.0 * sin(_t * 18.0)
	var links := int(len / 6.0)
	for i in links + 1:
		var u := float(i) / maxf(links, 1)
		var p := end * u + n * sin(u * PI) * sag
		var a := 0.9 if i % 2 == 0 else 0.6
		var w := Vector2(3.0, 1.6) if i % 2 == 0 else Vector2(1.6, 3.0)
		draw_rect(Rect2(p - w * 0.5, w), Color(COLOR.r, COLOR.g, COLOR.b, a))
	draw_circle(end, 3.0, Color(0.9, 0.85, 1.0, 0.8))
