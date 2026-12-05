class_name CaesarCipher
extends Cipher
## Шифр Цезаря: каждая буква сдвинута по алфавиту на одно и то же число шагов.


func _init() -> void:
	key_kind = &"shift"


func id() -> StringName:
	return &"caesar"


func title() -> String:
	return "Шифр Цезаря"


func tutorial() -> String:
	return "Каждая буква записи сделала одинаковое число шагов по алфавиту. Поверни кольцо: внешний круг — буквы страницы, внутренний — что они значили. Когда слово станет осмысленным, сдвиг найден."


func encode(text: String, key: Variant = 3) -> String:
	var out := ""
	for ch in text.to_upper():
		out += shift_letter(ch, int(key))
	return out


func decode(text: String, key: Variant = 3) -> String:
	return encode(text, -int(key))
