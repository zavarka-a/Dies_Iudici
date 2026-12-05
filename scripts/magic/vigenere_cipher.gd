class_name VigenereCipher
extends Cipher
## Шифр Виженера (этап 07): ключ — слово. Каждая буква ключа задаёт свой сдвиг (A — 0, B — 1 … Z — 25),
## ключ повторяется по кругу. Небуквенные знаки не сдвигаются и ключ не расходуют.
##   VigenereCipher.new().encode("IMAGO", "LUX")  # → "TGXRI"


func _init() -> void:
	key_kind = &"word"


func id() -> StringName:
	return &"vigenere"


func title() -> String:
	return "Шифр Виженера"


func difficulty() -> int:
	return 3


func tutorial() -> String:
	return "Ключ — слово. Подпиши его буквы под буквами записи, повторяя по кругу. Каждая буква ключа — свой сдвиг: A — 0, B — 1, C — 2 … Чтобы прочесть, сдвинь каждую букву записи НАЗАД на сдвиг её буквы ключа. Впиши ключ в поле — таблица покажет каждый шаг."


static func shifts(key: String) -> Array[int]:
	var out: Array[int] = []
	for ch in key.to_upper():
		var i := ALPHABET.find(ch)
		if i >= 0:
			out.append(i)
	return out


func encode(text: String, key: Variant = "") -> String:
	return _apply(text, str(key), 1)


func decode(text: String, key: Variant = "") -> String:
	return _apply(text, str(key), -1)


func _apply(text: String, key: String, sign_: int) -> String:
	var s := shifts(key)
	if s.is_empty():
		return text.to_upper()
	var out := ""
	var k := 0
	for ch in text.to_upper():
		if ALPHABET.find(ch) < 0:
			out += ch
			continue
		out += shift_letter(ch, sign_ * s[k % s.size()])
		k += 1
	return out


## Пошаговая таблица для окна расшифровки: [[буква записи, буква ключа, сдвиг, результат], ...].
func steps(text: String, key: String) -> Array:
	var s := shifts(key)
	var out := []
	var k := 0
	for ch in text.to_upper():
		if ALPHABET.find(ch) < 0:
			continue
		if s.is_empty():
			out.append([ch, "?", 0, "?"])
		else:
			var sh: int = s[k % s.size()]
			out.append([ch, ALPHABET[sh], sh, shift_letter(ch, -sh)])
		k += 1
	return out
