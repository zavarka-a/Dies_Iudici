class_name AtbashCipher
extends Cipher
## Атбаш: алфавит отражён как в зеркале — A↔Z, B↔Y, C↔X…


func id() -> StringName:
	return &"atbash"


func title() -> String:
	return "Атбаш — зеркальный алфавит"


func tutorial() -> String:
	return "Алфавит сложен пополам, как лист: первая буква становится последней, вторая — предпоследней. Ключа нет — нужно лишь увидеть отражение."


func encode(text: String, _key: Variant = null) -> String:
	var out := ""
	for ch in text.to_upper():
		var i := ALPHABET.find(ch)
		out += ch if i < 0 else ALPHABET[25 - i]
	return out


func decode(text: String, _key: Variant = null) -> String:
	return encode(text)
