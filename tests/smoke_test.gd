extends SceneTree
## Смоук-тест этапа 01 (нужно окно, не --headless):
##   godot --path . --script res://tests/smoke_test.gd
## Делает скриншоты в user://smoke/ и печатает PASS/FAIL по каждой проверке.

var fails := 0


func check(name: String, cond: bool, info := "") -> void:
	print(("PASS  " if cond else "FAIL  ") + name + ("  (" + info + ")" if info else ""))
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func key(code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func tap(code: Key) -> void:
	key(code, true)
	await frames(2)
	key(code, false)
	await frames(2)


func shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute("user://smoke")
	var img := root.get_texture().get_image()
	img.save_png("user://smoke/%s.png" % name)
	print("screenshot ", ProjectSettings.globalize_path("user://smoke/%s.png" % name))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await frames(10)
	var main := current_scene
	# с этапа 02 main стартует с комнаты 01; этот тест проверяет сцену этапа 01
	main.load_level(load("res://scenes/sandbox/gothic_sandbox.tscn"))
	await frames(20)
	var gs = root.get_node("GameState")
	check("main scene loaded", main != null and main.name == "Main")
	var sandbox = main.current_level
	check("sandbox loaded into LevelContainer", sandbox != null and sandbox.get_parent() == main.level_container)
	check("world viewport 426x240", main.world_viewport.size == Vector2i(426, 240), str(main.world_viewport.size))
	check("window 1280x720 -> world x3", main.world_scale == 3, "x%d" % main.world_scale)
	var cam: Camera2D = main.world_viewport.get_camera_2d()
	check("GameCamera is current in world viewport", cam is GameCamera)
	check("state GAMEPLAY", gs.state_name() == "GAMEPLAY")
	check("renderer", RenderingServer.get_current_rendering_method() == "gl_compatibility", RenderingServer.get_current_rendering_method())
	await shot("01_sandbox_dither_on")

	# движение пробы в GAMEPLAY
	var probe: Node2D = sandbox.get_node("CameraProbe")
	var p0 := probe.position
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	check("probe moves in GAMEPLAY", probe.position.x > p0.x + 5, str(probe.position - p0))
	await frames(40)
	check("camera position is whole pixels", cam.global_position == cam.global_position.round(), str(cam.global_position))
	var off: Vector2 = main.get_post_material().get_shader_parameter("pattern_offset")
	check("dither pattern_offset follows camera", off == (cam.global_position * cam.zoom - Vector2(213, 120)).round(), str(off))

	# контекст диалога: F9 -> DIALOGUE, движение заблокировано, Space листает реплику
	await tap(KEY_F9)
	check("F9 -> DIALOGUE", gs.state_name() == "DIALOGUE")
	check("DialogueLayer visible", main.dialogue_layer.visible)
	p0 = probe.position
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	check("probe frozen in DIALOGUE", probe.position == p0)
	check("dodge blocked in DIALOGUE", not gs.is_action_allowed("dodge"))
	var line0: int = sandbox._line
	await tap(KEY_SPACE)
	check("Space -> dialogue_next in DIALOGUE", sandbox._line == line0 + 1, "line %d" % sandbox._line)
	await shot("02_dialogue_layer")
	await tap(KEY_F9)
	check("F9 -> back to GAMEPLAY", gs.state_name() == "GAMEPLAY")
	line0 = sandbox._line
	await tap(KEY_SPACE)
	check("Space ignored by dialogue in GAMEPLAY", sandbox._line == line0)

	# пауза
	await tap(KEY_ESCAPE)
	check("Esc -> PAUSED, tree paused", gs.state_name() == "PAUSED" and paused)
	await tap(KEY_ESCAPE)
	check("Esc -> GAMEPLAY", gs.state_name() == "GAMEPLAY" and not paused)

	# дизеринг выключен
	await tap(KEY_F1)
	await frames(3)
	await shot("03_dither_off")
	await tap(KEY_F1)
	await tap(KEY_F2)
	await frames(3)
	await shot("04_bayer2")
	await tap(KEY_F2)

	# зум и тряска
	cam.zoom_level = 2
	await frames(30)
	await shot("05_zoom2")
	cam.zoom_level = 1
	cam.add_trauma(1.0)
	await frames(3)
	check("shake keeps whole pixels", cam.global_position == cam.global_position.round())
	await frames(60)

	# сюжетное управление камерой
	cam.take_control(sandbox.get_node("Mineral").global_position)
	await frames(5)
	check("camera scripted control", cam.is_scripted())
	cam.release_control()

	# масштаб окна (мир 426x240): 1920x1080 -> x4, 1366x768 -> x3 с полями
	root.size = Vector2i(1920, 1080)
	await frames(10)
	check("1920x1080 -> world x4", main.world_scale == 4, "x%d" % main.world_scale)
	await shot("06_1080p")
	root.size = Vector2i(1366, 768)
	await frames(10)
	check("1366x768 -> world x3 (letterboxed)", main.world_scale == 3, "x%d" % main.world_scale)

	print("FPS ", Engine.get_frames_per_second())
	print("SMOKE ", "OK" if fails == 0 else "FAILED (%d)" % fails)
	quit(fails)
