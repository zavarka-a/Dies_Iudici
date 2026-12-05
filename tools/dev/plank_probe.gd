extends SceneTree
## Диагностика настилов: герой падает/прыгает на настил пропасти, печатаем, удержался ли он.
const PLANK_TOP := 304.0
func _initialize() -> void:
	_run.call_deferred()
func frames(n: int) -> void:
	for i in n:
		await physics_frame
func _run() -> void:
	var progress := root.get_node("Progress")
	progress.reset()
	progress.mark_done("intro")
	change_scene_to_file("res://scenes/main.tscn")
	await frames(20)
	var main := current_scene
	main.room_manager.change_room("res://scenes/levels/level_01/room_14_chasm.tscn", &"from_barracks")
	await frames(120)
	var p: CharacterBody2D = main.get_player()
	for case in [[200.0, 0.0], [305.0, 0.0], [306.0, 0.0], [307.5, 0.0], [309.0, 0.0], [312.0, -95.0], [318.0, -140.0], [330.0, -200.0]]:
		p.global_position = Vector2(216, case[0])
		p.velocity = Vector2(case[2] if case.size() > 2 else 0.0, case[1])
		var stood_frames := 0
		var min_y := 9999.0
		var max_y := -9999.0
		for i in 150:
			await physics_frame
			if i > 30:
				min_y = minf(min_y, p.global_position.y)
				max_y = maxf(max_y, p.global_position.y)
			if p.is_on_floor() and absf(p.global_position.y - PLANK_TOP) < 2.0:
				stood_frames += 1
		print("start y=%s vy=%s → y now %.1f (range %.1f..%.1f), on plank frames %d" % [case[0], case[1], p.global_position.y, min_y, max_y, stood_frames])
	quit(0)
