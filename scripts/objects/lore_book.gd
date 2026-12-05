extends Interactable
## Книга или записка на полке, столе, пюпитре (этап 06). Открывает окно чтения BookReaderUI;
## прочитанная книга попадает в архив («Найденные книги»), её можно перечитать из паузы.

@export var book_id := ""


func _init() -> void:
	super()
	display_name = "Книга"
	action_verb = "Прочитать"


func _ready() -> void:
	var b := LoreBooks.get_book(book_id)
	if not b.is_empty():
		display_name = String(b.get("title", display_name))
	# непрочитанное слегка мерцает, прочитанное — нет
	var glint := get_node_or_null(^"Glint") as PointLight2D
	if glint and LoreBooks.is_read(book_id):
		glint.energy *= 0.3


func interact(by: Node) -> void:
	super.interact(by)
	var reader := get_tree().get_first_node_in_group(&"book_reader")
	if reader:
		await reader.open_book(book_id)
	var glint := get_node_or_null(^"Glint") as PointLight2D
	if glint:
		glint.energy = 0.12
