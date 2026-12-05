extends SceneTree
## Собирает LICENSES.txt для раздачи сборки: титры ассетов (блок из docs/ASSET_CREDITS.md)
## + текст лицензии Godot Engine (MIT) и сторонних компонентов движка.
##   godot --headless --path . --script res://tools/make_licenses.gd -- <путь к LICENSES.txt>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if args.size() > 0 else "res://builds/LICENSES.txt"
	var md := FileAccess.get_file_as_string("res://docs/ASSET_CREDITS.md")
	var i := md.find("Dies Iudici — credits")
	var credits := md.substr(i, md.find("```", i) - i).strip_edges() if i >= 0 else ""
	var t := credits + "\n\n"
	t += "=".repeat(72) + "\nGodot Engine — https://godotengine.org/license\n" + "=".repeat(72) + "\n\n"
	t += Engine.get_license_text() + "\n\n"
	t += "=".repeat(72) + "\nThird-party components of Godot Engine\n" + "=".repeat(72) + "\n\n"
	for c in Engine.get_copyright_info():
		t += "- %s\n" % c.name
		for p in c.parts:
			t += "    %s — %s\n" % [", ".join(p.copyright), p.license]
	t += "\n"
	var lic: Dictionary = Engine.get_license_info()
	for k in lic:
		t += "-".repeat(72) + "\n" + str(k) + "\n\n" + str(lic[k]) + "\n\n"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("cannot write " + out_path)
		quit(1)
		return
	f.store_string(t)
	f.close()
	print("LICENSES written: ", out_path, " (", t.length(), " chars)")
	quit(0)
