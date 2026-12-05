extends SceneTree
## Данные мини-карты (этап 06): godot --headless --path . --script res://tools/build_minimap.gd
## Читает собранные сцены комнат level_01 и пишет res://data/minimap/level_01.json.
##
## Для каждой комнаты (MinimapRoomData): id, название (из Room.display_name), размер (CameraBounds),
## выходы (куда ведут, в какую точку входа), точки входа, двери-сокращения, статуи, жители.
## Подземелье не «евклидово» (комнаты соединены не по единой сетке), поэтому общего плана нет:
## мини-карта раскладывает соседей вокруг текущей комнаты сама (MinimapLayout.neighbor_origin).
## Также: выходы (куда ведут), двери-сокращения, статуи-святилища, жители.

const LEVEL_DIR := "res://scenes/levels/level_01/"
const OUT := "res://data/minimap/level_01.json"
const START := "room_01_shore"
## Тайники: проходы к ним не отмечаются на мини-карте, пока комната не найдена.
const SECRET := ["room_04_secret", "room_18_sky_vault", "room_19_mage_sanctum", "room_20_hidden_altar"]


func _initialize() -> void:
	var rooms := {}
	for f in DirAccess.get_files_at(LEVEL_DIR):
		if f.ends_with(".tscn"):
			var info := _read_room(LEVEL_DIR + f)
			if not info.is_empty():
				rooms[info.id] = info
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/minimap"))
	var out := {"scale": 0.0625, "start": START, "rooms": {}}
	for id in rooms:
		var r: Dictionary = rooms[id]
		out.rooms[id] = r
	var fa := FileAccess.open(OUT, FileAccess.WRITE)
	fa.store_string(JSON.stringify(out, "\t"))
	fa.close()
	print("MINIMAP OK rooms=", rooms.size())
	quit(0)


func _v(p: Vector2) -> Array:
	return [snappedf(p.x, 1.0), snappedf(p.y, 1.0)]


func _read_room(path: String) -> Dictionary:
	var ps: PackedScene = load(path)
	var r: Node = ps.instantiate()
	var id := String(r.get(&"room_id"))
	var cb := r.get_node(^"CameraBounds") as Control
	var info := {"id": id, "name": String(r.get(&"display_name")), "size": _v(cb.size),
		"secret": id in SECRET, "exits": [], "entrances": {}, "doors": [], "statues": [], "npcs": []}
	for e in r.get_node(^"RoomExits").get_children():
		var shape := e.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
		var sz := (shape.shape as RectangleShape2D).size if shape else Vector2(24, 64)
		var to := String(e.get(&"target_room")).get_file().get_basename()
		info.exits.append({"name": String(e.name), "to": to, "entrance": String(e.get(&"target_entrance")),
			"pos": _v(e.position), "half": _v(sz * 0.5)})
	for m in r.get_node(^"RoomEntrances").get_children():
		info.entrances[String(m.name)] = _v(m.position)
	_scan(r, r, info, id)
	r.free()
	return info


func _scan(n: Node, room: Node, info: Dictionary, id: String) -> void:
	for c in n.get_children():
		var sc: Script = c.get_script()
		var sp := sc.resource_path if sc else ""
		if c is Node2D:
			var pos := _local(c, room)
			if sp.ends_with("shortcut_door.gd"):
				info.doors.append({"key": "%s/%s" % [id, c.name], "pos": _v(pos), "item": String(c.get(&"key_item"))})
			elif sp.ends_with("checkpoint.gd"):
				info.statues.append({"key": "%s/%s" % [id, c.name], "pos": _v(pos)})
			elif sp.ends_with("npc.gd"):
				info.npcs.append({"id": String(c.get(&"npc_id")), "pos": _v(pos)})
		_scan(c, room, info, id)


## Позиция узла в координатах комнаты (без дерева сцены — суммируем позиции родителей).
func _local(n: Node, room: Node) -> Vector2:
	var p := Vector2.ZERO
	var cur := n
	while cur != null and cur != room:
		if cur is Node2D:
			p += (cur as Node2D).position
		cur = cur.get_parent()
	return p

