class_name CharacterData
extends Resource
## Данные персонажа для будущей системы визуальной новеллы.
## Портреты рисуются в собственном разрешении и НЕ проходят через пиксельный мир.

@export var character_id: StringName = &""
## Имя для окна диалога. Пустое = ещё не утверждено (показывается «???»).
@export var display_name := ""
@export var name_color := Color("#BE8544")
@export_group("Portraits")
@export var portrait_neutral: Texture2D
@export var portrait_sad: Texture2D
@export var portrait_angry: Texture2D
@export var portrait_surprised: Texture2D
@export var portrait_determined: Texture2D
@export var portrait_tired: Texture2D


func get_display_name() -> String:
	return display_name if display_name != "" else "???"


## emotion: neutral, sad, angry, surprised, determined, tired. Нет портрета — вернёт neutral (или null).
func get_portrait(emotion: StringName) -> Texture2D:
	var t: Texture2D = get("portrait_" + String(emotion)) if ("portrait_" + String(emotion)) in self else null
	return t if t else portrait_neutral
