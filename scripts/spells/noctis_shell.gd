extends Node2D
## Noctis — тёмная эфирная оболочка вокруг героя: duration секунд поглощает любой удар
## и отталкивает того, кто ударил. Пока оболочка есть, PlayerCombat считает героя неуязвимым.

@export var duration := 2.0
var _t := 0.0

@onready var ring: AnimatedSprite2D = $Ring
@onready var light: PointLight2D = $Light


func _ready() -> void:
	scale = Vector2.ONE * 0.3
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	ring.play(&"default")


func _process(delta: float) -> void:
	_t += delta
	rotation += delta * 2.0
	if _t > duration - 0.4:
		modulate.a = 0.5 + 0.5 * sin(_t * 30.0)
	if _t >= duration:
		queue_free()


## Удар пришёлся в оболочку.
func absorb(hit: Dictionary) -> void:
	ring.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(ring, "modulate", Color.WHITE, 0.2)
	AudioManager.play_sfx(&"shell_hit", 0.1)
	var src: Node = hit.get("source")
	if src is CharacterBody2D and src.has_method(&"receive_hit") and not (src is Custos):
		var dir := signf((src as Node2D).global_position.x - global_position.x)
		(src as CharacterBody2D).velocity = Vector2(dir * 160.0, -60.0)
