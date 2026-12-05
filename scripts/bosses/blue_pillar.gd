class_name BluePillar
extends Node2D
## Столб синего пламени (атака босса, этап 05). Три стадии, все читаемые заранее:
##   1. знак — на полу загорается сигил и слабое свечение;
##   2. предупреждение (0.8–1.2 с) — сигил пульсирует всё быстрее, поднимаются искры, свет растёт;
##   3. столб — насыщенно-синее пламя с бело-голубым центром бьёт вверх (1–1.5 с), урон один раз.

@export var damage := 18.0
@export var sigil_time := 0.45
@export var warn_time := 1.0
@export var active_time := 1.2
var source: Node

@onready var sigil: Sprite2D = $Sigil
@onready var flame: AnimatedSprite2D = $Flame
@onready var core: Sprite2D = $Core
@onready var light: PointLight2D = $Light
@onready var sparks: CPUParticles2D = $Sparks
@onready var hitbox: Hitbox = $Hitbox


func _ready() -> void:
	add_to_group(&"boss_fx")
	hitbox.damage = damage
	hitbox.kind = &"pillar"
	hitbox.source = source
	flame.visible = false
	core.visible = false
	sparks.emitting = false
	sigil.modulate = Color(0.5, 0.75, 1.6, 0.0)
	light.energy = 0.0
	_run()


func _run() -> void:
	# 1. знак
	var tw := create_tween()
	tw.tween_property(sigil, "modulate:a", 0.75, sigil_time)
	tw.parallel().tween_property(light, "energy", 0.4, sigil_time)
	await tw.finished
	# 2. предупреждение: пульс ускоряется
	sparks.emitting = true
	AudioManager.play_sfx(&"pillar_warn", 0.1, -4.0)
	var t := 0.0
	while t < warn_time:
		var k := t / warn_time
		sigil.modulate.a = 0.55 + 0.45 * absf(sin(t * lerpf(8.0, 26.0, k)))
		sigil.scale = Vector2.ONE * (1.0 + 0.15 * k)
		light.energy = lerpf(0.4, 1.3, k)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	# 3. столб
	sparks.emitting = false
	flame.visible = true
	core.visible = true
	flame.play(&"default")
	flame.scale = Vector2(1.0, 0.2)
	create_tween().tween_property(flame, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	light.energy = 2.2
	AudioManager.play_sfx(&"pillar_burst", 0.1)
	CombatFX.shake(0.25)
	hitbox.activate(active_time)
	var ct := create_tween().set_loops(int(active_time / 0.16))
	ct.tween_property(core, "modulate:a", 0.6, 0.08)
	ct.tween_property(core, "modulate:a", 1.0, 0.08)
	await get_tree().create_timer(active_time, false).timeout
	var out := create_tween()
	out.set_parallel(true)
	out.tween_property(flame, "modulate:a", 0.0, 0.25)
	out.tween_property(core, "modulate:a", 0.0, 0.2)
	out.tween_property(sigil, "modulate:a", 0.0, 0.3)
	out.tween_property(light, "energy", 0.0, 0.3)
	await out.finished
	queue_free()
