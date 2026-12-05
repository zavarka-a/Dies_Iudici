class_name EquipmentData
extends Resource
## Предмет экипировки (этап 05). Базовый ресурс для оружия, брони, гримуаров и аксессуаров.
## Характеристики — модификаторы, которые CharacterStats складывает при пересчёте:
##   «max_health_pct»: 0.2  → +20% к максимальному здоровью
##   «phys_defense»: 0.15   → 15% физического урона гасится
## Список ключей — CharacterStats.MODIFIER_KEYS. Ничего не накапливается: пересчёт идёт с нуля.

enum Slot { WEAPON, ARMOR, GRIMOIRE, AMULET, RING }
enum Rarity { COMMON, UNCOMMON, RARE }

@export var id: StringName
@export var display_name := ""
@export var slot: Slot = Slot.WEAPON
@export var rarity: Rarity = Rarity.COMMON
## Иконка: assets/adapted/ui/icons/<icon_id>.png
@export var icon_id: StringName
@export_multiline var description := ""
@export var modifiers: Dictionary = {}
## Строки для карточки предмета: плюсы и минусы человеческим языком.
@export var bonus_lines: PackedStringArray = []
@export var malus_lines: PackedStringArray = []
## Требование уровня героя (0 — нет).
@export var required_level := 0
## Цена у будущего торговца (экономика заложена, торговцев на уровне 1 нет).
@export var price := 0


func slot_name() -> String:
	return ["Оружие", "Броня", "Гримуар", "Амулет", "Кольцо"][slot]


func rarity_name() -> String:
	return ["Обычный", "Необычный", "Редкий"][rarity]


func icon() -> Texture2D:
	return UISkin.icon(icon_id, 2)
