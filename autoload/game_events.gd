extends Node
## Шина игровых событий (autoload "GameEvents"). Объекты сообщают о событиях,
## будущие системы (кодекс, инвентарь, квесты, диалоги) подписываются на них.

signal interaction(target: Node, by: Node)
## Короткое сообщение игроку (показывает слой Notifications).
signal notify(text: String)
## Тестовые точки подключения будущих систем.
signal manuscript_read(manuscript_id: StringName)
signal mineral_deposit_probed(mineral_id: StringName, deposit: Node)
signal alchemy_tool_acquired
signal door_toggled(door: Node, is_open: bool)
signal chest_opened(chest: Node)


func emit_interaction(target: Node, by: Node) -> void:
	interaction.emit(target, by)


func message(text: String) -> void:
	notify.emit(text)

# ---------------------------------------------------------------- этап 03
## Герой повержен (после анимации) — показывается экран поражения.
signal player_defeated
## Обучающая подсказка внизу экрана (HUD). duration 0 — до hide_hint().
signal hint_requested(text: String, duration: float)
signal hint_hidden
## Полоса здоровья босса.
signal boss_started(boss: Node, title: String)
signal boss_health(current: float, maximum: float)
signal boss_ended
## Получен предмет (HUD показывает плашку).
signal item_picked(item_id: StringName, amount: int)
signal level_completed


func hint(text: String, duration := 5.0) -> void:
	hint_requested.emit(text, duration)


func hide_hint() -> void:
	hint_hidden.emit()

# ---------------------------------------------------------------- этап 05
## Получен опыт (HUD показывает «+N опыта»).
signal xp_gained(amount: int, reason: String)
## Успешное парирование (target — тот, чья атака отбита).
signal parried(target: Node)
## Противник повержен (kind — id вида для бестиария).
signal enemy_killed(kind: StringName)
## Сохранение записано (auto — автосохранение).
signal game_saved(auto: bool)
## Этап 07: изменился сюжетный флаг или состояние деревни — объекты с условиями пересчитываются.
signal world_changed
