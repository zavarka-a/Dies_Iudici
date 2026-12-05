extends SceneTree
## Проверка: все .gd проекта компилируются, все .tscn загружаются и создаются.
##   godot --headless --path . --script res://tools/check_scripts.gd

var bad := 0


func _initialize() -> void:
	_scan("res://")
	print("CHECK ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(0 if bad == 0 else 1)


func _scan(dir: String) -> void:
	for f in ResourceLoader.list_directory(dir):
		var p := dir.path_join(f)
		if f.ends_with("/"):
			if f in ["addons/", ".godot/", "backups/"]:
				continue
			_scan(p.trim_suffix("/"))
		elif f.ends_with(".gd") and not p.begins_with("res://tools/"):
			var s: GDScript = load(p)
			if s == null or not s.can_instantiate():
				print("BAD SCRIPT ", p)
				bad += 1
		elif f.ends_with(".tscn"):
			var ps: PackedScene = load(p)
			if ps == null or not ps.can_instantiate():
				print("BAD SCENE ", p)
				bad += 1
