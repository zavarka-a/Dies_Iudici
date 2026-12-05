extends Area2D
## Предмет на полу: подбирается касанием. Добыча с противников сама подлетает к герою.
## persistent — уникальная находка комнаты, после подбора не появляется снова.

@export var item_id: StringName = &"mephirite"
@export var amount := 1
@export var persistent := true

const ICONS := {
	&"mephirite": "res://assets/environment/sandbox/mephirite.png",
	&"noctarium": "res://assets/environment/sandbox/mephirite.png",
	&"default": "res://assets/environment/sandbox/manuscript.png",
}
const TINTS := {&"noctarium": Color(0.55, 0.45, 0.75)}

var _taken := false
var _magnet := 0.0
var _player: Node2D
var _base_y := 0.0
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 1
	body_entered.connect(_on_body)
	var spr := get_node_or_null(^"Sprite") as Sprite2D
	if spr:
		# этап 04: иконка предмета из «496 pixel art icons» (assets/adapted/ui/icons), в мире — ×0,5
		var icon_path := "res://assets/adapted/ui/icons/%s.png" % (&"gold_coin" if item_id == &"gold" else Progress.item_icon_id(item_id))
		if ResourceLoader.exists(icon_path):
			spr.texture = load(icon_path)
			spr.modulate = Color.WHITE
			spr.scale = Vector2.ONE * 0.5
		else:
			spr.texture = load(ICONS.get(item_id, ICONS[&"default"]))
			spr.modulate = TINTS.get(item_id, Color.WHITE)
			spr.scale = Vector2.ONE * (0.45 if item_id in [&"mephirite", &"noctarium"] else 1.0)
	if persistent and Progress.is_done(_key()):
		queue_free()
		return
	_base_y = position.y
	if not persistent:
		_magnet = 0.7
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - 14.0, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "position:y", position.y, 0.3).set_ease(Tween.EASE_IN)


func _key() -> String:
	var rid: String = String(owner.get(&"room_id")) if owner and &"room_id" in owner else "?"
	return "%s/%s" % [rid, name]


func _physics_process(delta: float) -> void:
	_t += delta
	if persistent:
		position.y = _base_y + sin(_t * 3.0) * 1.5
		return
	_magnet -= delta
	if _magnet > 0.0:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player")
	if _player:
		var target := _player.global_position + Vector2(0, -18)
		global_position = global_position.move_toward(target, (180.0 + 300.0 * -_magnet) * delta)
		if global_position.distance_to(target) < 6.0:
			_take()


func _on_body(b: Node) -> void:
	if b.is_in_group(&"player"):
		_take()


func _take() -> void:
	if _taken:
		return
	_taken = true
	Progress.add_item(item_id, amount)
	if persistent:
		Progress.mark_done(_key())
	GameEvents.item_picked.emit(item_id, amount)
	if item_id == &"gold":
		AudioManager.play_sfx(&"coin", 0.12)
		CombatFX.burst(global_position, Color(1.0, 0.82, 0.3), 6, 30.0, 60.0, 0.4)
	else:
		AudioManager.play_sfx(&"pickup", 0.06)
	queue_free()
