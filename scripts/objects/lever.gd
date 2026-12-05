class_name Lever
extends Interactable
## Рычаг (этап 07): опускает лестницу колокольни, открывает сокращение сада и т. п.
## Поднимает флаг мира (WorldState) — по нему узлы ConditionNode в этой и других комнатах
## появляются; open_targets получают open(). Положение рычага запоминается навсегда.

@export var flag := ""
@export var open_targets: Array[NodePath] = []
@export var message := ""
@export var xp_reward := 10

var pulled := false


func _init() -> void:
	super()
	display_name = "Рычаг"
	action_verb = "Потянуть"


func _ready() -> void:
	if flag != "" and WorldState.flag(flag):
		_set_pulled(false)


func can_interact(by: Node = null) -> bool:
	return super.can_interact(by) and not pulled


func interact(by: Node) -> void:
	super.interact(by)
	_set_pulled(true)
	if flag != "":
		WorldState.set_flag(flag)
	Progress.add_xp(xp_reward, "механизм")
	for p in open_targets:
		var t := get_node_or_null(p)
		if t and t.has_method(&"open"):
			t.call(&"open", true)
	if message != "":
		GameEvents.message(message)


func _set_pulled(animate: bool) -> void:
	pulled = true
	var s := get_node_or_null(^"Sprite") as Sprite2D
	if s:
		if animate:
			AudioManager.play_sfx(&"mechanism", 0.05)
			CombatFX.shake(0.15)
			create_tween().tween_property(s, "rotation", 0.9, 0.25)
		else:
			s.rotation = 0.9
