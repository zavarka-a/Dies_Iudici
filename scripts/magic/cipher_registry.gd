class_name CipherRegistry
extends RefCounted
## Реестр шифров. Чтобы добавить метод (замена, Морзе, Полибий, Виженер…):
## наследник Cipher + строка в CIPHERS. Остальной код спрашивает шифр по id.

const CIPHERS := {
	&"caesar": "res://scripts/magic/caesar_cipher.gd",
	&"atbash": "res://scripts/magic/atbash_cipher.gd",
	&"reverse": "res://scripts/magic/reverse_cipher.gd",
	&"vigenere": "res://scripts/magic/vigenere_cipher.gd",
}
## Запланированные методы (архив показывает их как «неизвестные знаки»).
const PLANNED := ["Шифр замены", "Азбука Морзе", "Квадрат Полибия", "Комбинированные шифры"]

static var _cache := {}


static func get_cipher(id: StringName) -> Cipher:
	if not _cache.has(id):
		if not CIPHERS.has(id):
			return null
		_cache[id] = load(CIPHERS[id]).new()
	return _cache[id]


static func all_ids() -> Array:
	return CIPHERS.keys()
