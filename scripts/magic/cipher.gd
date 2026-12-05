class_name Cipher
extends RefCounted
## Метод шифрования (этап 05). Новый шифр — новый наследник + строка в CipherRegistry;
## система магии, гримуар и окно расшифровки при этом не меняются.
##   var c := CipherRegistry.get_cipher(&"caesar")
##   c.decode("ILUHEDOO", 3)  # → "FIREBALL"

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

## Тип ключа инструмента: &"shift" — кольцо сдвига, &"none" — ключа нет (зеркало, обратный порядок).
var key_kind: StringName = &"none"


func id() -> StringName:
	return &"cipher"


func title() -> String:
	return "Шифр"


## Сложность: 0 — начальная, 1 — средняя, 2 — высокая, 3 — продвинутая.
func difficulty() -> int:
	return 0


## Объяснение принципа (обучение внутри игры).
func tutorial() -> String:
	return ""


func encode(text: String, _key: Variant = null) -> String:
	return text


func decode(text: String, _key: Variant = null) -> String:
	return text


## Ответ сравнивается без пробелов и регистра.
static func normalize(s: String) -> String:
	return s.to_upper().replace(" ", "").replace("-", "").strip_edges()


static func shift_letter(ch: String, n: int) -> String:
	var i := ALPHABET.find(ch)
	if i < 0:
		return ch
	return ALPHABET[posmod(i + n, 26)]
