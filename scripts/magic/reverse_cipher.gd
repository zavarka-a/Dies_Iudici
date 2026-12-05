class_name ReverseCipher
extends Cipher
## Обратный порядок символов: запись читается справа налево.


func id() -> StringName:
	return &"reverse"


func title() -> String:
	return "Обратное письмо"


func tutorial() -> String:
	return "Писец вёл строку от конца к началу. Прочти её справа налево."


func encode(text: String, _key: Variant = null) -> String:
	var out := ""
	for i in range(text.length() - 1, -1, -1):
		out += text[i]
	return out.to_upper()


func decode(text: String, _key: Variant = null) -> String:
	return encode(text)
