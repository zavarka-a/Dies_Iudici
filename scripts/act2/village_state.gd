class_name VillageState
extends RefCounted
## Три состояния деревни (этап 07, «Ложная благодать»):
##   A — Благодать: первое посещение, тёплый свет, жители-образы, мирная площадь.
##   B — Трещины: герой осмотрел дом бабушки и поднялся на колокольню (к этому моменту на пути
##       уже раскрыта ложная фреска часовни). Часть образов исчезает, повторы движений заметнее,
##       музыка теряет инструменты, свет неровный.
##   C — Настоящая деревня: в приюте отключён механизм иллюзии. Пустые дома, холодный свет,
##       нежить между дворами, оставшиеся жители прячутся.
## Состояние вычисляется из сохранённых флагов, поэтому само в сохранение не пишется.

const BELL_ROOM := &"l2_08_bell_tower"


static func current() -> String:
	if WorldState.flag("village_illusion_disabled"):
		return "C"
	if WorldState.flag("grandmother_house_visited") and BELL_ROOM in Progress.visited_rooms:
		return "B"
	return "A"


static func is_real() -> bool:
	return current() == "C"
