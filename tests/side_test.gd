extends SceneTree
## Проверка этапа 02 (вид сбоку). Нужно окно (скриншоты), не --headless:
##   godot --path . --script res://tests/side_test.gd
## Печатает PASS/FAIL, итог SIDE OK / SIDE FAILED, скриншоты — в user://side/.

# числа совпадают с PlayerStateMachine.State (классы героя нельзя трогать до загрузки автозагрузок)
const S := {IDLE = 0, WALK = 1, RUN = 2, JUMP = 3, FALL = 4, LAND = 5, INTERACT = 6, ATTACK = 7, DODGE = 8, CAST = 9, HURT = 10, DIALOGUE = 11, DISABLED = 12, DEFEATED = 13}
const CAM_FOLLOW := 0
const CAM_FIXED := 1

var fails := 0
var main: Node
var player
var gs: Node


func check(name: String, cond: bool, info := "") -> void:
	print(("PASS  " if cond else "FAIL  ") + name + ("  (" + info + ")" if info else ""))
	if not cond:
		fails += 1


func phys(n: int) -> void:
	for i in n:
		await physics_frame


func hold(actions: Array, n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await phys(n)
	for a in actions:
		Input.action_release(a)


func tap(action: StringName) -> void:
	Input.action_press(action)
	await phys(2)
	Input.action_release(action)
	await phys(1)


func shot(name: String) -> void:
	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute("user://side")
	root.get_texture().get_image().save_png("user://side/%s.png" % name)
	print("screenshot ", ProjectSettings.globalize_path("user://side/%s.png" % name))


func room_id() -> String:
	return String(main.room_manager.current_room.room_id) if main.room_manager.current_room else ""


func wait_room(id: String, max_frames := 180) -> void:
	for i in max_frames:
		if room_id() == id and not main.room_manager._busy:
			return
		await physics_frame


func place(pos: Vector2, face := 1.0) -> void:
	player.place_at(pos, face)
	await phys(20)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	gs = root.get_node("GameState")
	change_scene_to_file("res://scenes/main.tscn")
	await phys(10)
	main = current_scene
	player = main.get_player()
	check("player spawned", player != null and player.get_parent() == main.player_container)
	check("start room = room_01", room_id() == "room_01_moonlit_shore", room_id())
	check("world viewport 426x240", main.world_viewport.size == Vector2i(426, 240), str(main.world_viewport.size))
	check("1280x720 window -> world x3", main.world_scale == 3, "x%d" % main.world_scale)
	check("player structure", player.has_node(^"VisualRoot/AnimatedSprite2D") and player.has_node(^"GroundCheck") \
		and player.has_node(^"Components/PlayerStats") and player.has_node(^"Markers/SpellOrigin") and player.has_node(^"AnimationPlayer"))
	var mv = player.movement
	check("movement defaults match spec", mv.run_speed == 150 and mv.acceleration == 1200 and mv.deceleration == 1500 \
		and mv.gravity == 900 and mv.jump_velocity == 300 and mv.max_fall_speed == 600 \
		and is_equal_approx(mv.coyote_time, 0.10) and is_equal_approx(mv.jump_buffer, 0.12))

	await phys(60)
	check("lands on shore", player.is_on_floor(), str(player.global_position))
	check("IDLE on ground", player.states.is_state(S.IDLE), player.states.state_name())
	var cam = main.world_viewport.get_camera_2d()
	check("room camera current, FOLLOW_PLAYER", cam.mode == CAM_FOLLOW)
	await shot("r01_start")

	# бег, шаг, разворот
	var x0: float = player.global_position.x
	await hold([&"move_right"], 40)
	check("runs right", player.global_position.x > x0 + 60, "dx %.0f" % (player.global_position.x - x0))
	check("RUN state while running", player.states.is_state(S.RUN) or absf(player.velocity.x) > 100, player.states.state_name())
	await phys(30)
	Input.action_press(&"walk")
	await hold([&"move_left"], 30)
	Input.action_release(&"walk")
	check("walk (Ctrl) is slower, faces left", player.get_facing_sign() < 0 and absf(player.velocity.x) <= mv.walk_speed + 1)
	await phys(30)

	# прыжок
	var y0: float = player.global_position.y
	Input.action_press(&"jump")
	await phys(3)
	check("jump -> JUMP, rising", player.states.is_state(S.JUMP) and player.velocity.y < 0, player.states.state_name())
	var top := y0
	for i in 60:
		await physics_frame
		top = minf(top, player.global_position.y)
		if i == 0:
			Input.action_release(&"jump")  # короткое нажатие: ~4 кадра
	var h_short := y0 - top
	await phys(40)
	y0 = player.global_position.y
	Input.action_press(&"jump")
	top = y0
	for i in 70:
		await physics_frame
		top = minf(top, player.global_position.y)
	Input.action_release(&"jump")
	var h_full := y0 - top
	check("variable jump height (tap < hold)", h_short < h_full - 6, "%.0f vs %.0f px" % [h_short, h_full])
	check("full jump ~50 px", h_full > 40 and h_full < 60, "%.0f" % h_full)
	await phys(30)
	check("lands again", player.is_on_floor())

	# койот-время: шаг с края холма, прыжок через 3 кадра
	await place(Vector2(752, 176), 1.0)
	Input.action_press(&"move_right")
	var left_at := -1
	for i in 40:
		await physics_frame
		if not player.is_on_floor():
			left_at = i
			break
	await phys(3)
	Input.action_press(&"jump")
	await phys(2)
	var coyote_vy: float = player.velocity.y
	await phys(10)
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	check("coyote jump after leaving ledge", left_at >= 0 and coyote_vy < -150, "left at f%d, vy %.0f" % [left_at, coyote_vy])
	await phys(60)

	# взаимодействие с фонарём + подсказка
	await place(Vector2(925, 208), 1.0)
	var lantern: Node = main.room_manager.current_room.get_node("Objects/Interactables/Lantern")
	check("interaction target = lantern", player.interaction.target == lantern)
	var prompt: Label = main.hud._prompt
	check("prompt shown [E]", prompt.text.begins_with("[E]"), prompt.text)
	await shot("r01_lantern_prompt")
	await tap(&"interact")
	await phys(30)
	check("lantern toggled off", lantern.lit == false)
	check("back to IDLE after INTERACT", player.states.is_state(S.IDLE), player.states.state_name())
	await tap(&"interact")
	await phys(30)

	# диалог: Space листает реплику, прыжка нет
	gs.change_state(gs.State.DIALOGUE)
	await phys(2)
	var yd: float = player.global_position.y
	await tap(&"jump")
	Input.action_press(&"move_right")
	await phys(10)
	Input.action_release(&"move_right")
	check("no jump/move in DIALOGUE", absf(player.global_position.y - yd) < 0.5 and player.states.is_state(S.DIALOGUE))
	gs.change_state(gs.State.GAMEPLAY)
	await phys(2)
	check("Space from dialogue does not leak into jump", player.velocity.y >= 0)
	await phys(10)

	# блокировка управления
	player.set_control_enabled(false)
	x0 = player.global_position.x
	await hold([&"move_right"], 15)
	check("DISABLED blocks movement", player.states.is_state(S.DISABLED) and absf(player.global_position.x - x0) < 1)
	player.set_control_enabled(true)
	await phys(5)

	# статы
	var st = player.stats
	st.has_alchemy_tool = true  # эфир расходуется только с инструментом
	st.take_damage(10)
	await phys(1)
	check("take_damage -> 90 + HURT", is_equal_approx(st.current_health, 90) and player.states.is_state(S.HURT))
	await phys(60)
	st.heal(5)
	check("heal", is_equal_approx(st.current_health, 95))
	check("consume_aether", st.consume_aether(30) and is_equal_approx(st.current_aether, 70) and not st.has_enough_aether(80))
	st.restore_aether(10)
	check("restore_aether", is_equal_approx(st.current_aether, 80))
	st.reset_stats()
	st.has_alchemy_tool = false
	check("reset_stats", st.current_health == st.max_health and st.current_aether == st.max_aether and st.current_stamina == st.max_stamina)
	await phys(20)

	# переход в проход
	await place(Vector2(990, 208), 1.0)
	await hold([&"move_right"], 30)
	await wait_room("room_02_forgotten_passage")
	check("exit -> room_02", room_id() == "room_02_forgotten_passage", room_id())
	await phys(40)
	check("arrived at from_shore", player.global_position.distance_to(Vector2(48, 304)) < 40, str(player.global_position))
	await shot("r02_entry")

	# односторонняя платформа: запрыгнуть снизу и спрыгнуть вниз+прыжок
	await place(Vector2(376, 304), 1.0)
	await hold([&"jump"], 20)
	await phys(40)
	check("jumped up through plank", player.is_on_floor() and player.global_position.y < 290, str(player.global_position))
	Input.action_press(&"move_down")
	await tap(&"jump")
	Input.action_release(&"move_down")
	await phys(50)
	check("down+jump drops through plank", player.is_on_floor() and player.global_position.y > 300, str(player.global_position))
	await place(Vector2(600, 304), 1.0)
	await shot("r02_hall")
	await place(Vector2(900, 144), 1.0)
	await shot("r02_gallery")

	# дверь -> лаборатория
	await place(Vector2(1060, 144), 1.0)
	var door: Node = main.room_manager.current_room.get_node("Objects/Interactables/WoodenDoor")
	check("door is target", player.interaction.target == door)
	await hold([&"move_right"], 20)
	check("closed door blocks", player.global_position.x < 1100, str(player.global_position.x))
	await tap(&"interact")
	await phys(30)
	check("door opened", door.is_open)
	await hold([&"move_right"], 40)
	await wait_room("room_04_alchemical_chamber")
	check("door -> room_04", room_id() == "room_04_alchemical_chamber", room_id())
	await phys(40)
	cam = main.world_viewport.get_camera_2d()
	check("room_04 FIXED_ROOM camera", cam.mode == CAM_FIXED)
	await shot("r04_chamber")
	await place(Vector2(262, 192), 1.0)
	await tap(&"interact")
	await phys(30)
	check("alchemy artifact picked", player.stats.has_alchemy_tool)
	await shot("r04_after_pickup")

	# обратно в проход и в пещеру
	await place(Vector2(40, 192), -1.0)
	await hold([&"move_left"], 30)
	await wait_room("room_02_forgotten_passage")
	check("room_04 -> room_02 (from_chamber)", room_id() == "room_02_forgotten_passage")
	await phys(30)
	await place(Vector2(1110, 304), 1.0)
	await hold([&"move_right"], 30)
	await wait_room("room_03_mephirite_cavern")
	check("room_02 -> room_03", room_id() == "room_03_mephirite_cavern", room_id())
	await phys(40)
	await shot("r03_entry")
	await place(Vector2(294 - 16, 272), 1.0)
	var dep: Node = main.room_manager.current_room.get_node("Objects/ResourceLocations/MephiriteDepositA")
	check("mineral deposit is target", player.interaction.target == dep)
	await tap(&"interact")
	await phys(30)
	await place(Vector2(700, 208), 1.0)
	await shot("r03_ledge")
	await place(Vector2(390, 300), 1.0)
	await phys(20)
	await shot("r03_pool")

	# FPS: 3 секунды в пещере (самая «светлая» комната)
	await place(Vector2(560, 272), 1.0)
	var t0 := Time.get_ticks_msec()
	var f0 := Engine.get_process_frames()
	while Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	var fps := (Engine.get_process_frames() - f0) * 1000.0 / (Time.get_ticks_msec() - t0)
	print("FPS measured: %.1f (vsync %s)" % [fps, DisplayServer.window_get_vsync_mode()])
	# без vsync и ограничения кадров — запас производительности
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await process_frame
	t0 = Time.get_ticks_msec()
	f0 = Engine.get_process_frames()
	while Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	var raw := (Engine.get_process_frames() - f0) * 1000.0 / (Time.get_ticks_msec() - t0)
	print("FPS uncapped: %.1f, window focused: %s" % [raw, DisplayServer.window_is_focused()])

	print("SIDE ", "OK" if fails == 0 else "FAILED (%d)" % fails)
	quit(0 if fails == 0 else 1)
