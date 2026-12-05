extends Interactable
## Рукопись или записка. Открывает окно чтения; записка попадает в архив («Найденные записки»).
## Этап 05: зашифрованная страница гримуара (page_id) вклеивается в гримуар — расшифровка по G.

@export var note_id: StringName = &""
@export var page_id: StringName = &""
## Строки монолога после первого прочтения.
@export var after_lines: PackedStringArray = []

var _read_once := false


func _init() -> void:
	super()
	display_name = "Старинная рукопись"
	action_verb = "Прочитать"


func _ready() -> void:
	_read_once = Progress.is_done(persist_key())


func interact(by: Node) -> void:
	super.interact(by)
	var title := display_name
	var text := ""
	if note_id != &"":
		Progress.read_note(note_id)
		title = Progress.NOTES[note_id].title
		text = Progress.NOTES[note_id].text
	if page_id != &"":
		var pg := Progress.get_page(page_id)
		Progress.find_page(page_id)
		title = pg.label
		text = "[center][font_size=22]%s[/font_size]\n%s[/center]\n\n[i]%s[/i]\n\n[color=#d8b26a]Страница вклеена в гримуар. Открой его (G), чтобы расшифровать.[/color]" % [pg.cipher_title, pg.cipher_formula, pg.hint]
	AudioManager.play_sfx(&"ui_page", 0.05)
	GameEvents.manuscript_read.emit(note_id if note_id != &"" else page_id)
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud:
		await hud.show_reading(title, text)
	if not _read_once:
		_read_once = true
		Progress.mark_done(persist_key())
