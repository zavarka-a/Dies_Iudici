extends Interactable
## Месторождение минерала (этап 04). Кристаллы откалываются и вылетают из жилы как ресурс:
##   • удар клинком (или заклинанием) — один кристалл за удар;
##   • взаимодействие (E) — герой бьёт по жиле, вылетают все оставшиеся кристаллы.
## Кристаллы — подбираемые предметы (pickup), сами летят к герою. Сколько уже отколото,
## хранится в Progress по ключу на каждый кристалл: после выхода из комнаты жила не восстанавливается.

@export var mineral_id: StringName = &"mephirite"
@export var amount := 3
@export var sprite: Sprite2D
@export var glow: PointLight2D

const PICKUP := "res://scenes/objects/pickup.tscn"

var depleted := false
var _mined := 0
var _hurtbox: Area2D
var _hit_cd := 0.0


func _init() -> void:
	super()
	display_name = "Жила мефирита"
	action_verb = "Добыть"


func _ready() -> void:
	while _mined < amount and Progress.is_done(_chip_key(_mined)):
		_mined += 1
	if Progress.is_done(persist_key()) and _mined == 0:
		_mined = amount  # сохранение этапа 03: жила уже выработана целиком
	_make_hurtbox()
	if _mined >= amount:
		_deplete(false)
	else:
		_tint()


func _process(delta: float) -> void:
	_hit_cd = maxf(_hit_cd - delta, 0.0)


func _chip_key(i: int) -> String:
	return "%s#%d" % [persist_key(), i]


## Жилу можно бить клинком: своя область на слое ударов по противникам.
func _make_hurtbox() -> void:
	_hurtbox = Area2D.new()
	_hurtbox.set_script(load("res://scripts/combat/hurtbox.gd"))
	_hurtbox.name = "OreHurtbox"
	_hurtbox.collision_layer = 1 << 3
	_hurtbox.collision_mask = 0
	_hurtbox.set(&"receiver", self)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(30, 26)
	cs.shape = sh
	cs.position = Vector2(0, -12)
	_hurtbox.add_child(cs)
	add_child(_hurtbox)


func can_interact(by: Node = null) -> bool:
	return super.can_interact(by) and not depleted


func interact(by: Node) -> void:
	super.interact(by)
	AudioManager.play_sfx(&"mine", 0.05)
	CombatFX.dust(global_position + Vector2(0, -6), 0.8, Color(0.55, 0.85, 0.82))
	CombatFX.shake(0.12)
	_chip(amount - _mined)


## Удар клинком: один кристалл, не чаще раза за взмах.
func receive_hit(hit: Dictionary) -> bool:
	if depleted or _hit_cd > 0.0:
		return false
	_hit_cd = 0.25
	AudioManager.play_sfx(&"mine", 0.1)
	CombatFX.spark(hit.get("position", global_position + Vector2(0, -12)), Color(0.7, 1, 0.95), 1.0)
	CombatFX.dust(global_position + Vector2(0, -8), 0.5, Color(0.55, 0.85, 0.82))
	_chip(1)
	return true


func _chip(n: int) -> void:
	n = mini(n, amount - _mined)
	if n <= 0:
		return
	if _mined == 0:
		GameEvents.mineral_deposit_probed.emit(mineral_id, self)
	for i in n:
		Progress.mark_done(_chip_key(_mined))
		_mined += 1
		_spawn_crystal(i, n)
	if sprite:
		var tw := create_tween()
		sprite.scale = Vector2(1.12, 0.9)
		tw.tween_property(sprite, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	if _mined >= amount:
		Progress.mark_done(persist_key())
		_deplete(true)
	else:
		_tint()


## Кристалл вылетает из жилы по дуге и затем сам летит к герою (pickup, persistent = false).
func _spawn_crystal(i: int, n: int) -> void:
	var p: Node2D = load(PICKUP).instantiate()
	p.set(&"item_id", mineral_id)
	p.set(&"amount", 1)
	p.set(&"persistent", false)
	var spread := (float(i) - (n - 1) * 0.5) * 9.0
	p.position = position + Vector2(spread + randf_range(-3, 3), -14)
	get_parent().add_child.call_deferred(p)


func _tint() -> void:
	if sprite:
		var k := float(_mined) / maxf(1.0, amount)
		sprite.modulate = Color.WHITE.lerp(Color(0.35, 0.42, 0.45), k * 0.7)


func _deplete(animate: bool) -> void:
	depleted = true
	if _hurtbox:
		_hurtbox.set_deferred(&"monitorable", false)
	if sprite:
		if animate:
			create_tween().tween_property(sprite, "modulate", Color(0.35, 0.42, 0.45), 0.6)
		else:
			sprite.modulate = Color(0.35, 0.42, 0.45)
	if glow:
		glow.energy = 0.15
		glow.set_script(null)
