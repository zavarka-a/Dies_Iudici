extends SceneTree
## Тест этапа 02 (нужно окно): godot --path . --script res://tests/player_test.gd
## Печатает PASS/FAIL, делает скриншоты в user://player_test/.

var fails := 0
var events := {}
var main: Node
var player  # без типа: класс зависит от автозагрузок, а тест компилируется до них
var S = PlayerStateMachine.State


func check(name: String, cond: bool, info := "") -> void:
	print(("PASS  " if cond else "FAIL  ") + name + ("  (" + info + ")" if info else ""))
	if not cond:
		fails += 1


func phys(n: int) -> void:
	for i in n:
		await physics_frame


func hold(actions: Array, frames_n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await phys(frames_n)
	for a in actions:
		Input.action_release(a)


func tap(action: StringName) -> void:
	Input.action_press(action)
	await phys(2)
	Input.action_release(action)
	await phys(1)


func shot(name: String) -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("user://player_test")
	root.get_texture().get_image().save_png("user://player_test/%s.png" % name)
	print("screenshot ", ProjectSettings.globalize_path("user://player_test/%s.png" % name))


func place(pos: Vector2, face := Vector2.DOWN) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.set_facing(face)
	await phys(3)


func wait_state(s: int, max_frames := 120) -> void:
	for i in max_frames:
		if player.states.current == s:
			return
		await physics_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ev = root.get_node("GameEvents")
	for sig in ["manuscript_read", "mineral_deposit_probed", "alchemy_tool_acquired", "door_toggled", "chest_opened"]:
		ev.connect(sig, func(_a = null, _b = null) -> void: events[sig] = events.get(sig, 0) + 1)
	change_scene_to_file("res://scenes/main.tscn")
	await phys(20)
	main = current_scene
	player = main.get_player()
	check("player spawned in PlayerContainer", player != null and player.has_method(&"set_control_enabled") and player.get_parent() == main.player_container)
	player.action_event.connect(func(e: StringName) -> void: events[e] = events.get(e, 0) + 1)
	var cam: GameCamera = main.world_viewport.get_camera_2d()
	check("camera follows player", cam.target == player and cam.mode == GameCamera.Mode.FOLLOW_PLAYER)
	check("y-sort chain", main.world.y_sort_enabled and main.level_container.y_sort_enabled and main.player_container.y_sort_enabled and main.current_level.y_sort_enabled)
	await shot("01_spawn")

	# --- движение
	await place(Vector2(480, 330))
	var x0: float = player.global_position.x
	await hold([&"move_right"], 40)
	check("moves right", player.global_position.x > x0 + 40, "%.1f px" % (player.global_position.x - x0))
	check("walk_right anim", player.anim.animation == &"walk_right", player.anim.animation)
	check("max speed 100", absf(player.velocity.length() - 100.0) < 1.0, "%.2f" % player.velocity.length())
	await phys(8)
	check("stops without sliding (<=8 frames)", player.velocity.length() < 0.01, "%.2f" % player.velocity.length())
	await phys(2)
	check("idle after stop, faces right", player.anim.animation == &"idle_right", player.anim.animation)

	await place(Vector2(480, 330), Vector2.DOWN)
	var flips := [0]
	var cb := func(_d: StringName) -> void: flips[0] += 1
	player.facing_changed.connect(cb)
	await hold([&"move_right", &"move_down"], 40)
	check("diagonal speed not faster", player.velocity.length() <= 100.5, "%.2f" % player.velocity.length())
	check("diagonal keeps stable facing", flips[0] == 0 and player.dir_name() == &"down", "%d changes, %s" % [flips[0], player.dir_name()])
	player.facing_changed.disconnect(cb)
	await phys(10)

	# --- коллизии: стена, арка, дверь
	await place(Vector2(480, 300))
	await hold([&"move_up"], 60)
	check("blocked by wall", player.global_position.y > 250, "y=%.1f" % player.global_position.y)
	await place(Vector2(304, 300))
	await hold([&"move_up"], 70)
	check("passes through arch", player.global_position.y < 240, "y=%.1f" % player.global_position.y)
	await place(Vector2(656, 300), Vector2.UP)
	await hold([&"move_up"], 50)
	check("closed door blocks", player.global_position.y > 250, "y=%.1f" % player.global_position.y)
	await phys(5)
	check("door is interaction target", player.interaction.target != null and player.interaction.target.display_name == "Дверь")
	await tap(&"interact")
	await wait_state(S.IDLE)
	await phys(3)
	check("door opened by E", events.get("door_toggled", 0) == 1)
	await hold([&"move_up"], 60)
	check("passes open door", player.global_position.y < 240, "y=%.1f state=%s events=%s" % [player.global_position.y, player.states.state_name(), events])
	await shot("02_north_room")

	# --- взаимодействие
	await place(Vector2(112, 352), Vector2.UP)
	await phys(3)
	await tap(&"interact")
	check("INTERACT state", player.states.current == S.INTERACT)
	await wait_state(S.IDLE)
	check("manuscript read", events.get("manuscript_read", 0) == 1 and events.get(&"interact_contact", 0) >= 1, "target=%s events=%s" % [player.interaction.target.display_name if player.interaction.target else "null", events])
	await shot("03_manuscript")
	await place(Vector2(600, 494), Vector2.UP)
	await tap(&"interact")
	await wait_state(S.IDLE)
	check("mineral deposit signal", events.get("mineral_deposit_probed", 0) == 1)
	await place(Vector2(880, 164), Vector2.UP)
	await tap(&"interact")
	await wait_state(S.IDLE)
	check("chest opened", events.get("chest_opened", 0) == 1)

	# --- заклинание: без инструмента нельзя, с ним — CAST и расход эфира
	await place(Vector2(400, 230), Vector2.UP)
	await tap(&"spell_1")
	check("no cast without tool", player.states.current != S.CAST and player.stats.current_aether == 100.0)
	await tap(&"interact")
	await wait_state(S.IDLE)
	check("tool picked up", player.stats.has_alchemy_tool and events.get("alchemy_tool_acquired", 0) == 1, "state=%s target=%s events=%s" % [player.states.state_name(), player.interaction.target, events])
	await tap(&"spell_1")
	check("CAST state", player.states.current == S.CAST)
	await wait_state(S.IDLE)
	check("cast_release consumed aether", events.get(&"cast_release", 0) == 1 and player.stats.current_aether == 90.0, "%.0f" % player.stats.current_aether)

	# --- атака и уклонение (визуально)
	await place(Vector2(480, 330), Vector2.RIGHT)
	await tap(&"attack")
	check("ATTACK state", player.states.current == S.ATTACK)
	await shot("04_attack")
	await wait_state(S.IDLE)
	check("attack_hit event", events.get(&"attack_hit", 0) == 1, str(events.get(&"attack_hit", 0)))
	x0 = player.global_position.x
	await tap(&"dodge")
	check("DODGE state", player.states.current == S.DODGE)
	await wait_state(S.IDLE)
	check("dodge moved", player.global_position.x > x0 + 20, "%.1f px" % (player.global_position.x - x0))

	# --- характеристики
	player.stats.take_damage(15)
	await phys(1)
	check("HURT on damage, vita 85", player.states.current == S.HURT and player.stats.current_health == 85.0)
	await wait_state(S.IDLE)
	player.stats.heal(10)
	check("heal -> 95", player.stats.current_health == 95.0)
	player.stats.take_damage(500)
	await phys(2)
	check("DEFEATED", player.states.current == S.DEFEATED and player.anim.animation == &"defeat_right")
	var p0: Vector2 = player.global_position
	await hold([&"move_left"], 20)
	check("no control when defeated", player.global_position == p0)
	await phys(50)
	await shot("05_defeat")
	player.revive_at(Vector2(480, 330))
	await phys(2)
	check("revive -> IDLE, vita 100", player.states.current == S.IDLE and player.stats.current_health == 100.0, "state=%s vita=%.0f" % [player.states.state_name(), player.stats.current_health])

	# --- диалог и блокировка
	var gs = root.get_node("GameState")
	gs.change_state(gs.State.DIALOGUE)
	await phys(2)
	check("DIALOGUE state on player", player.states.current == S.DIALOGUE)
	p0 = player.global_position
	await hold([&"move_left"], 20)
	await tap(&"dodge")
	check("no move/dodge in dialogue", player.global_position == p0 and player.states.current == S.DIALOGUE)
	gs.change_state(gs.State.GAMEPLAY)
	await phys(2)
	check("dialogue end -> IDLE", player.states.current == S.IDLE)
	player.set_control_enabled(false)
	await hold([&"move_left"], 20)
	check("DISABLED blocks movement", player.states.current == S.DISABLED and player.global_position == p0)
	player.set_control_enabled(true)
	await hold([&"move_left"], 20)
	check("control restored", player.states.current != S.DISABLED and player.global_position.x < p0.x)

	# --- камера
	cam.enter_room(Rect2(0, 48, 960, 208))
	await phys(30)
	check("FIXED_ROOM mode", cam.mode == GameCamera.Mode.FIXED_ROOM and cam.limit_bottom == 256)
	cam.leave_room()
	await phys(30)
	check("camera whole pixels", cam.global_position == cam.global_position.round(), str(cam.global_position))

	# --- производительность: 3 с ходьбы по кругу
	var t0 := Time.get_ticks_usec()
	var frames_n := 0
	var worst := 0.0
	var last := t0
	for d in [&"move_right", &"move_down", &"move_left", &"move_up"]:
		Input.action_press(d)
		for i in 45:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			frames_n += 1
		Input.action_release(d)
	var avg := frames_n / ((Time.get_ticks_usec() - t0) / 1e6)
	print("PERF avg %.1f FPS, worst frame %.1f ms, draw calls %d" % [avg, worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	check("~60 FPS while walking", avg > 55.0, "%.1f" % avg)
	await shot("06_walk_end")

	print("PLAYER TEST ", "OK" if fails == 0 else "FAILED (%d)" % fails)
	quit(fails)
