class_name PlayerMagic
extends Node
## Магия героя (MagicSystem, этап 05). Заклинания не выдаются уровнем: их можно только расшифровать
## в гримуаре (GrimoireSystem). Здесь — применение: F — активное заклинание, 1/2 — выбор слота.
## Без экипированного гримуара магия не работает, но выученные заклинания не теряются.
## Эфир восстанавливается вне боя; стоимость и перезарядка — в SpellData.

signal spell_cast(slot: int, spell_id: StringName)
signal cooldowns_changed

## Сколько секунд без боя, прежде чем эфир начнёт восстанавливаться.
@export var aether_regen_delay := 2.0
## Восстановление во время боя (доля от обычного).
@export_range(0.0, 1.0) var combat_regen_ratio := 0.25

var _cd: Dictionary = {}  # spell_id -> секунд осталось
var _shell: Node2D

@onready var player: PlayerController = owner
@onready var stats: PlayerStats = owner.get_node(^"Components/PlayerStats")


func _physics_process(delta: float) -> void:
	var changed := false
	for id in _cd.keys():
		if _cd[id] > 0.0:
			_cd[id] = maxf(_cd[id] - delta, 0.0)
			changed = true
	if changed:
		cooldowns_changed.emit()
	if stats.has_grimoire and stats.current_aether < stats.max_aether:
		var k := 1.0 if player.combat.since_combat() > aether_regen_delay else combat_regen_ratio
		stats.restore_aether(stats.aether_regen * k * delta)


func cooldown_left(spell_id: StringName) -> float:
	return _cd.get(spell_id, 0.0)


func cooldown_ratio(spell_id: StringName) -> float:
	var s := Progress.get_spell(spell_id)
	return clampf(cooldown_left(spell_id) / s.cooldown, 0.0, 1.0) if s and s.cooldown > 0.0 else 0.0


func has_shell() -> bool:
	return is_instance_valid(_shell)


func absorb(hit: Dictionary) -> void:
	if is_instance_valid(_shell):
		_shell.call(&"absorb", hit)


## Проверка перед применением. Возвращает текст причины отказа или "".
func cast_problem(slot: int) -> String:
	if not stats.has_grimoire:
		return "Без гримуара формулы остаются просто словами."
	var id: StringName = Progress.slots[slot] if slot < Progress.slots.size() else &""
	if id == &"":
		return "Слот %d пуст. Расшифруй страницу в гримуаре (G) и назначь заклинание." % (slot + 1)
	var spell := Progress.get_spell(id)
	if spell == null:
		return "Неизвестное заклинание."
	if cooldown_left(id) > 0.0:
		return ""
	if stats.current_aether < Progress.spell_cost(spell):
		return "Недостаточно эфира."
	return ""


func can_cast(slot: int) -> bool:
	var id: StringName = Progress.slots[slot] if slot < Progress.slots.size() else &""
	return id != &"" and cast_problem(slot) == "" and cooldown_left(id) <= 0.0


## Начало произнесения: круг из символов шифра, гримуар в руке, свечение рун мага.
func begin_cast(slot: int) -> void:
	var spell := Progress.get_spell(Progress.slots[slot])
	if spell == null:
		return
	var circle := CastCircle.new()
	circle.tint = spell.color
	circle.position = Vector2(player.facing * 10.0, -26.0)
	player.add_child(circle)
	player.appearance.cast_glow(spell.color)
	AudioManager.play_sfx(&"cast_begin", 0.08, -4.0)


## Анимационное событие cast_release: потратить эфир и выпустить заклинание.
func release_spell(slot: int) -> void:
	var id: StringName = Progress.slots[slot]
	var spell := Progress.get_spell(id)
	if spell == null or not stats.consume_aether(Progress.spell_cost(spell)):
		return
	_cd[id] = spell.cooldown
	cooldowns_changed.emit()
	player.combat.mark_combat()
	var fx: Node = load(spell.scene_path).instantiate()
	match spell.kind:
		SpellData.Kind.PROJECTILE, SpellData.Kind.RICOCHET:
			var p := fx as Projectile
			p.direction = player.get_aim_direction()
			p.damage = spell.damage * stats.magic_damage_mult
			p.speed = spell.speed
			p.lifetime = spell.duration
			p.source = player
			if spell.kind == SpellData.Kind.RICOCHET:
				p.set(&"bounces", spell.bounces)
			p.global_position = player.spell_origin.global_position
			player.get_parent().get_parent().add_child(p)  # World: снаряд не двигается вместе с героем
			AudioManager.play_sfx(&"fireball" if spell.kind == SpellData.Kind.PROJECTILE else &"ricochet", 0.08)
		SpellData.Kind.LIGHT:
			# этап 07: LUMEN — поток света от руки в сторону прицела
			fx.set(&"direction", player.get_aim_direction())
			fx.set(&"damage", spell.damage * stats.magic_damage_mult)
			fx.set(&"reach", spell.reach)
			fx.set(&"duration", spell.duration)
			fx.set(&"source", player)
			player.get_parent().get_parent().add_child(fx)
			(fx as Node2D).global_position = player.spell_origin.global_position
		SpellData.Kind.TETHER:
			# этап 07: VINCULA — цепь к переключателю или противнику
			fx.set(&"direction", player.get_aim_direction())
			fx.set(&"reach", spell.reach)
			fx.set(&"bind_time", spell.bind_time)
			fx.set(&"source", player)
			player.get_parent().get_parent().add_child(fx)
			(fx as Node2D).global_position = player.spell_origin.global_position
		SpellData.Kind.DECOY:
			# этап 07: IMAGO — один образ за раз: старый рассыпается
			for d in get_tree().get_nodes_in_group(&"decoy"):
				d.queue_free()
			fx.set(&"lifetime", spell.duration)
			player.get_parent().get_parent().add_child(fx)
			(fx as Node2D).global_position = player.global_position
		SpellData.Kind.SHELL:
			fx.set(&"duration", spell.duration)
			player.add_child(fx)
			(fx as Node2D).position = Vector2(0, -20)
			_shell = fx
			AudioManager.play_sfx(&"cast_shell", 0.05)
	spell_cast.emit(slot, id)


func reset() -> void:
	_cd.clear()
	if is_instance_valid(_shell):
		_shell.queue_free()
	cooldowns_changed.emit()


## Магический круг при произнесении: вращающееся кольцо и буквы шифра, сходящиеся в круг.
class CastCircle extends Node2D:
	const GLYPHS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var tint := Color(1.0, 0.6, 0.25)
	var _t := 0.0
	var _letters: Array = []

	func _ready() -> void:
		z_index = 5
		var tex: Texture2D = load("res://assets/adapted/effects/cast_circle.png")
		var s := Sprite2D.new()
		s.texture = tex
		s.scale = Vector2(0.6, 0.6)
		s.modulate = Color(tint.r * 1.4, tint.g * 1.4, tint.b * 1.4, 0.0)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = m
		add_child(s)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(s, "modulate:a", 0.9, 0.12)
		tw.tween_property(s, "rotation", TAU * 0.5, 0.5)
		tw.tween_property(s, "scale", Vector2(0.8, 0.8), 0.5)
		tw.chain().tween_property(s, "modulate:a", 0.0, 0.2)
		tw.chain().tween_callback(queue_free)
		for i in 8:
			_letters.append([GLYPHS[randi() % GLYPHS.length()], TAU * i / 8.0 + randf() * 0.3])

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var r := lerpf(34.0, 14.0, clampf(_t / 0.35, 0.0, 1.0))
		var a := clampf(1.0 - absf(_t - 0.3) / 0.4, 0.0, 1.0)
		for l in _letters:
			var ang: float = l[1] + _t * 2.5
			var p := Vector2(cos(ang), sin(ang)) * r
			draw_string(font, p + Vector2(-3, 3), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(tint.r + 0.3, tint.g + 0.3, tint.b + 0.3, a))
