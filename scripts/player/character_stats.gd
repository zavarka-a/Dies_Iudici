class_name CharacterStats
extends Node
## Характеристики героя (этап 05): Vita (здоровье), Aether (эфир), Stamina (выносливость)
## и централизованный пересчёт итоговых значений.
##
## Итог = база + очки характеристик (Progress.attributes) → × модификаторы экипировки
## (оружие, броня, гримуар, амулет, кольцо) и временных эффектов. recalculate() каждый раз
## считает с нуля, поэтому многократное снятие/надевание ничего не накапливает.

signal health_changed(current: float, maximum: float, delta: float)
signal aether_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal stats_recalculated
signal defeated

## Ключи модификаторов экипировки (EquipmentData.modifiers).
const MODIFIER_KEYS := ["max_health_pct", "max_stamina_pct", "max_aether_pct", "phys_damage_pct",
	"magic_damage_pct", "phys_defense", "aether_regen_pct", "stamina_regen_pct", "attack_speed_pct",
	"aether_cost_pct", "cast_speed_pct", "dodge_cost_pct"]
## Подписи характеристик для окна героя.
const ATTRIBUTE_INFO := {
	&"vitality": ["Живучесть", "+10 к здоровью"], &"strength": ["Сила", "+6% физического урона"],
	&"dexterity": ["Ловкость", "+3% урона и скорости атаки"], &"intelligence": ["Интеллект", "+8% магического урона"],
	&"endurance": ["Выносливость", "+8 к выносливости"], &"mind": ["Запас маны", "+10 к эфиру"],
}

@export_group("Base")
@export var base_health := 100.0
@export var base_stamina := 100.0
@export var base_aether := 80.0
@export var health_per_vitality := 10.0
@export var stamina_per_endurance := 8.0
@export var aether_per_mind := 10.0
@export var base_stamina_regen := 26.0
@export var base_aether_regen := 6.0

# итоговые значения (только чтение снаружи)
var max_health := 100.0
var current_health := 100.0
var max_aether := 80.0
var current_aether := 80.0
var max_stamina := 100.0
var current_stamina := 100.0
var stamina_regen := 26.0
var aether_regen := 6.0
var phys_damage_mult := 1.0
var magic_damage_mult := 1.0
var attack_speed_mult := 1.0
## Доля гасимого физического урона (может быть отрицательной — штраф брони мага).
var phys_defense := 0.0
var extra_air_jumps := 0
## Этап 07: скорость произнесения (жезл приюта), множитель расхода выносливости на уклонение
## (амулет тихого дыхания), эфир за отражённый снаряд (кольцо отражённого света).
var cast_speed_mult := 1.0
var dodge_cost_mult := 1.0
var deflect_aether := 0.0
var deflect_cooldown := 4.0
var _deflect_cd := 0.0
## Есть ли экипированный гримуар (без него магия не применяется).
var has_grimoire := false
## Совместимость с этапом 03: «инструмент» эфира = экипированный гримуар.
var has_alchemy_tool: bool:
	get: return has_grimoire
	set(v): has_grimoire = v

var is_defeated := false
## Пауза восстановления выносливости (блок, сразу после траты) — выставляет PlayerCombat.
var stamina_regen_paused := false
## Временные эффекты: id -> {"mods": {...}, "left": сек}
var _effects: Dictionary = {}


func _ready() -> void:
	Progress.equipment_changed.connect(func(_s: StringName) -> void: recalculate())
	Progress.attributes_changed.connect(recalculate)
	Progress.level_up.connect(func(_l: int) -> void:
		recalculate()
		heal(max_health))  # новый уровень — полное здоровье
	recalculate(true)


func _physics_process(delta: float) -> void:
	if is_defeated:
		return
	if current_stamina < max_stamina and not stamina_regen_paused:
		current_stamina = minf(max_stamina, current_stamina + stamina_regen * delta)
		stamina_changed.emit(current_stamina, max_stamina)
	_deflect_cd = maxf(_deflect_cd - delta, 0.0)
	if not _effects.is_empty():
		var expired := false
		for id in _effects.keys():
			_effects[id].left -= delta
			if _effects[id].left <= 0.0:
				_effects.erase(id)
				expired = true
		if expired:
			recalculate()


## Пересчёт итоговых характеристик. full — заполнить шкалы до максимума (новая игра, отдых).
func recalculate(full := false) -> void:
	var a := Progress.attributes
	var m := {}
	for k in MODIFIER_KEYS:
		m[k] = 0.0
	extra_air_jumps = 0
	deflect_aether = 0.0
	for s in Progress.EQUIP_SLOTS:
		if s == &"weapon_off":
			continue  # запасное оружие в ножнах ничего не даёт
		var e := Progress.equipped_item(s)
		if e == null:
			continue
		for k in e.modifiers:
			m[k] = m.get(k, 0.0) + float(e.modifiers[k])
		if e is AccessoryData:
			extra_air_jumps += (e as AccessoryData).extra_air_jumps
			deflect_aether += (e as AccessoryData).deflect_aether
			if (e as AccessoryData).deflect_aether > 0.0:
				deflect_cooldown = (e as AccessoryData).deflect_cooldown
	for id in _effects:
		for k in _effects[id].mods:
			m[k] = m.get(k, 0.0) + float(_effects[id].mods[k])
	has_grimoire = Progress.grimoire() != null
	var hr := current_health / max_health if max_health > 0.0 else 1.0
	var ar := current_aether / max_aether if max_aether > 0.0 else 1.0
	var sr := current_stamina / max_stamina if max_stamina > 0.0 else 1.0
	max_health = roundf((base_health + health_per_vitality * a[&"vitality"]) * (1.0 + m.max_health_pct))
	max_stamina = roundf((base_stamina + stamina_per_endurance * a[&"endurance"]) * (1.0 + m.max_stamina_pct))
	max_aether = roundf((base_aether + aether_per_mind * a[&"mind"]) * (1.0 + m.max_aether_pct))
	phys_damage_mult = (1.0 + 0.06 * a[&"strength"] + 0.03 * a[&"dexterity"]) * (1.0 + m.phys_damage_pct)
	magic_damage_mult = (1.0 + 0.08 * a[&"intelligence"]) * (1.0 + m.magic_damage_pct)
	attack_speed_mult = (1.0 + 0.03 * a[&"dexterity"]) * (1.0 + m.attack_speed_pct)
	cast_speed_mult = maxf(0.3, 1.0 + m.cast_speed_pct)
	dodge_cost_mult = maxf(0.1, 1.0 + m.dodge_cost_pct)
	phys_defense = clampf(m.phys_defense, -0.5, 0.8)
	stamina_regen = base_stamina_regen * (1.0 + m.stamina_regen_pct)
	aether_regen = base_aether_regen * (1.0 + m.aether_regen_pct)
	if full:
		current_health = max_health
		current_aether = max_aether
		current_stamina = max_stamina
	elif not is_defeated:
		current_health = clampf(roundf(max_health * hr), 1.0, max_health)
		current_aether = clampf(max_aether * ar, 0.0, max_aether)
		current_stamina = clampf(max_stamina * sr, 0.0, max_stamina)
	health_changed.emit(current_health, max_health, 0.0)
	aether_changed.emit(current_aether, max_aether)
	stamina_changed.emit(current_stamina, max_stamina)
	stats_recalculated.emit()


## Отражённый снаряд (ParrySystem): кольцо отражённого света возвращает немного эфира,
## не чаще раза в deflect_cooldown секунд. true — эфир восстановлен.
func on_deflect() -> bool:
	if deflect_aether <= 0.0 or _deflect_cd > 0.0:
		return false
	_deflect_cd = deflect_cooldown
	restore_aether(deflect_aether)
	return true


## Временный эффект (например, благословение святилища): {"phys_damage_pct": 0.2}, 10 с.
func add_effect(id: StringName, mods: Dictionary, seconds: float) -> void:
	_effects[id] = {"mods": mods, "left": seconds}
	recalculate()


# ---------------------------------------------------------------- Vita

func take_damage(amount: float) -> void:
	if is_defeated or amount <= 0.0:
		return
	var before := current_health
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health, current_health - before)
	if current_health <= 0.0:
		is_defeated = true
		defeated.emit()


func heal(amount: float) -> void:
	if is_defeated or amount <= 0.0:
		return
	var before := current_health
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health, current_health - before)


func revive() -> void:
	reset_stats()


# ---------------------------------------------------------------- Aether

func has_enough_aether(amount: float) -> bool:
	return has_grimoire and current_aether >= amount


func consume_aether(amount: float) -> bool:
	if not has_enough_aether(amount):
		return false
	current_aether -= amount
	aether_changed.emit(current_aether, max_aether)
	return true


func restore_aether(amount: float) -> void:
	current_aether = minf(max_aether, current_aether + amount)
	aether_changed.emit(current_aether, max_aether)


# ---------------------------------------------------------------- Stamina

func has_stamina(amount: float) -> bool:
	return current_stamina >= amount


func consume_stamina(amount: float) -> bool:
	if current_stamina < amount:
		return false
	current_stamina -= amount
	stamina_changed.emit(current_stamina, max_stamina)
	return true


func restore_stamina(amount: float) -> void:
	current_stamina = minf(max_stamina, current_stamina + amount)
	stamina_changed.emit(current_stamina, max_stamina)


## Полный сброс к максимумам (новая попытка, отдых в святилище).
func reset_stats() -> void:
	is_defeated = false
	recalculate(true)
