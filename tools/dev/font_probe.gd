extends SceneTree
func _initialize() -> void:
	var f := FontFile.new()
	f.load_dynamic_font("res://assets/fonts/DiesIudiciPixel-Regular.ttf")
	var sets := {"cyr": "абвгдеёжзийклмнопрстуфхцчшщъыьэюяАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ", "lat": "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ", "dig": "0123456789", "punct": ".,:;!?-—–«»\"'()[]/%+*=<>…№·×↑↓←→", "misc": "◆◇●○■□★✦✧⚿🔒"}
	for k in sets:
		var miss := ""
		for ch in sets[k]:
			if not f.has_char(ch.unicode_at(0)):
				miss += ch
		print(k, " missing: '", miss, "'")
	print("ascent16=", f.get_ascent(16), " height16=", f.get_height(16), " names=", f.get_font_name(), " upem? ")
	for s in [8, 10, 12, 16, 24]:
		print(s, " w(Ж)=", f.get_string_size("Жизнь", HORIZONTAL_ALIGNMENT_LEFT, -1, s))
	quit(0)
