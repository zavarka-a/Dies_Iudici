class_name GrimoirePage
extends Resource
## Зашифрованная страница гримуара. Хранит название и формулу в зашифрованном виде,
## подсказку и метод. Ответ — расшифрованное название заклинания.

@export var id: StringName
## Как страница подписана до расшифровки.
@export var label := "Страница"
@export var cipher_id: StringName = &"caesar"
## Ключ шифра (для Цезаря — сдвиг вперёд, которым страницу зашифровали).
@export var key := 3
## Ключ-слово (шифр Виженера, этап 07). Для остальных шифров не используется.
@export var key_word := ""
## Зашифрованное название заклинания (оно же — ответ после расшифровки).
@export var cipher_title := ""
## Зашифрованная формула (строка-заклинание; расшифровывается тем же ключом).
@export var cipher_formula := ""
@export var answer := ""
@export_multiline var hint := ""
@export var spell_id: StringName
## Иллюстрация страницы — иконка заклинания (assets/adapted/ui/icons).
@export var glyph_icon: StringName
@export var xp_reward := 60


func cipher() -> Cipher:
	return CipherRegistry.get_cipher(cipher_id)


func decoded_formula() -> String:
	var c := cipher()
	return c.decode(cipher_formula, key_word if c.key_kind == &"word" else key) if c else cipher_formula


func check(text: String) -> bool:
	return Cipher.normalize(text) == Cipher.normalize(answer)
