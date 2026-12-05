class_name Fireball
extends Projectile
## Огненный шар (Ignis): летит в сторону прицела, гаснет о стену или первую цель.
## Задевает механизмы группы &"spell_target" (огненные чаши, печати) — у них вызывается
## on_spell(element, projectile).

@export var element: StringName = &"fire"


func _ready() -> void:
	super._ready()
	area_entered.connect(_on_mechanism)


func _on_mechanism(a: Area2D) -> void:
	if _dead or not a.is_in_group(&"spell_target"):
		return
	if a.has_method(&"on_spell") and a.call(&"on_spell", element, self):
		_pop(true)


func _pop(hit: bool) -> void:
	if not _dead:
		CombatFX.burst(global_position, Color(1.0, 0.55, 0.2), 14, 60.0, 40.0, 0.45)
		AudioManager.play_sfx(&"fireball_hit", 0.1, -3.0)
	super._pop(hit)
