class_name Hurtbox
extends Area2D
## Область, по которой бьют. Сама урон не считает: пересылает удар владельцу (receiver),
## у которого есть метод receive_hit(hit: Dictionary) -> bool (true — удар принят).
##
## Удар (hit) — словарь: damage, kind (&"melee" | &"spell" | &"wave" | &"contact"),
## knockback (Vector2), source (Node), position (Vector2).

signal hit_received(hit: Dictionary)

@export var receiver: Node
## Неуязвимость (уклонение, кадры после урона, оболочка).
var invulnerable := false


func _init() -> void:
	monitoring = false
	monitorable = true


func receive(hit: Dictionary) -> bool:
	if invulnerable:
		return false
	var r := receiver if receiver else owner
	var accepted: bool = r.receive_hit(hit) if r and r.has_method(&"receive_hit") else true
	if accepted:
		hit_received.emit(hit)
	return accepted
