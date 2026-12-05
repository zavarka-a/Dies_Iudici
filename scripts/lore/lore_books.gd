class_name LoreBooks
extends RefCounted
## Книги и записки мира (этап 06). Тексты — data/books/<id>.json:
##   {id, title, author, period, place, category: history|watch|treatise|note, pages: [...],
##    archive: [записи архива, открываемые чтением], ciphers: [методы, которые книга объясняет]}
## Прочитанные книги хранятся в Progress.done["book/<id>"] и попадают в сохранение.

const DIR := "res://data/books/"

static var _cache: Dictionary = {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


static func get_book(id: String) -> Dictionary:
	if not _cache.has(id):
		var path := DIR + id + ".json"
		var j: Variant = load(path) if ResourceLoader.exists(path) else null
		_cache[id] = j.data if j is JSON and j.data is Dictionary else {}
	return _cache[id]


static func is_read(id: String) -> bool:
	return Progress.is_done("book/" + id)


## Отметить книгу прочитанной: архив, методы шифра, немного опыта за первое прочтение.
static func mark_read(id: String) -> void:
	if is_read(id):
		return
	Progress.mark_done("book/" + id)
	var b := get_book(id)
	Progress.unlock_archive(StringName("book_" + id))
	for a in b.get("archive", []):
		Progress.unlock_archive(StringName(a))
	for c in b.get("ciphers", []):
		Progress.learn_cipher(StringName(c))
	Progress.add_xp(10 if String(b.get("category", "")) == "note" else 15, "чтение")


static func read_ids() -> Array[String]:
	return ids().filter(func(i: String) -> bool: return is_read(i))


## Прочитаны ли все книги места (library, barracks, sanctum, chapel).
static func all_read(place: String) -> bool:
	var any := false
	for i in ids():
		var b := get_book(i)
		if String(b.get("place", "")) == place and String(b.get("category", "")) != "note":
			any = true
			if not is_read(i):
				return false
	return any
