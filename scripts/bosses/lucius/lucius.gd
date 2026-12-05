class_name Lucius
extends Node2D
## LUCIUS — Верховный апостол Чумы (босс второго уровня, этап 07, §28–40).
## Фаза I (100–50%): человеческий облик, размеренная магия — LANCEA, SIGILLUM, BACULUS (жёлтый,
## парируемый), CORONA, PROCESSIO (перемещение), CHORUS.
## Переход (50%): все эффекты фазы I удаляются, короткая сцена «Не сейчас.» / «Я всё ещё могу это
## удержать.», смена силуэта, титул LUCIUS — VAS PESTIS.
## Фаза II: RUINA, FLAMMA CAERULEA, FRACTA CORONA, FUROR (жёлтый, парируемый), VESPER, IMAGO FALSA,
## ULTIMA GRATIA (ниже 15%, не больше двух раз за бой).
## Автомат (§37): IDLE → (REPOSITION) → TELEGRAPH → ATTACK → RECOVERY, плюс STAGGER, TRANSFORM, DEFEATED.
## Каждая атака — сопрограмма с «жетоном»: смена фазы, поражение босса или героя увеличивает жетон,
## и все незавершённые сопрограммы молча выходят, а их эффекты (группа lucius_fx) удаляются.
## Тайминги и урон — в LuciusData (resources/bosses/lucius.tres).

signal defeated
signal phase_changed(phase: int)

enum S { DORMANT, INTRO, IDLE, REPOSITION, TELEGRAPH, ATTACK, RECOVERY, STAGGER, TRANSFORM, DEFEATED }

const GOLD := Color(1.0, 0.86, 0.45)
const PALE := Color(1.0, 0.97, 0.88)
const BLUE := Color(0.45, 0.68, 1.0)

@export var data: LuciusData
@export var title := "LUCIUS — Верховный апостол Чумы"
@export var title2 := "LUCIUS — VAS PESTIS"
## Человеческая форма смотрит вправо, сосуд — влево (исходные кадры).
@export var human_faces_right := true

var arena_left := 0.0
var arena_right := 640.0
var floor_y := 0.0
var state: S = S.DORMANT
var phase := 1
var facing := -1.0
var player: Node2D
var current := &""

var _token := 0
var _t := 0.0
var _cd := {}
var _history: Array[StringName] = []
var _ultima_uses := 0
var _stagger_lock := 0.0
var _halo_t := 0.0
var _halo_break := 0.0
var _staff_glow := 0.0
var _parry_window := false
var _flash_tw: Tween
var _hidden := false

@onready var human: AnimatedSprite2D = $Human
@onready var vessel: AnimatedSprite2D = $Vessel
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var strike: Hitbox = $StrikeBox
@onready var glow: PointLight2D = $Glow


func _ready() -> void:
	add_to_group(&"boss")
	add_to_group(&"vincula_target")
	if data == null:
		data = LuciusData.new()
	health.max_health = data.max_health
	health.reset()
	health.died.connect(_on_died)
	health.health_changed.connect(func(c: float, m: float) -> void: GameEvents.boss_health.emit(c, m))
	hurtbox.receiver = self
	strike.source = self
	strike.parryable = true
	vessel.visible = false
	human.play(&"read" if human.sprite_frames.has_animation(&"read") else &"idle")
	_face(-1.0)
	human.flip_h = not human.flip_h   # стоит спиной к входу (§30)
	GameEvents.player_defeated.connect(_on_player_defeated)


func sprite() -> AnimatedSprite2D:
	return vessel if phase == 2 else human


## Арена: поворот к герою перед вступительным диалогом.
func turn_to(x: float) -> void:
	_face(signf(x - global_position.x))
	human.play(&"idle")


func begin_fight() -> void:
	_enter(S.IDLE)


# ---------------------------------------------------------------- цикл

func _physics_process(delta: float) -> void:
	_halo_t += delta
	_staff_glow = maxf(0.0, _staff_glow - delta * 0.6) if not _parry_window else _staff_glow
	_stagger_lock = maxf(0.0, _stagger_lock - delta)
	for k in _cd.keys():
		_cd[k] = maxf(0.0, float(_cd[k]) - delta)
	queue_redraw()
	if state in [S.DORMANT, S.INTRO, S.DEFEATED, S.TRANSFORM]:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Node2D
	_t += delta
	if state == S.IDLE:
		_face(signf(_px() - global_position.x))
		var pause := data.idle_pause_p1 if phase == 1 else data.idle_pause_p2
		if _t >= pause and _player_alive():
			_choose()
	elif state == S.STAGGER:
		pass


func _px() -> float:
	return player.global_position.x if player else global_position.x


func _player_alive() -> bool:
	return player != null and player.get(&"stats") != null and not player.stats.is_defeated


## Выбор атаки (§37): кулдауны, не больше двух одинаковых подряд, сложные — реже,
## ULTIMA — только ниже 15% и не больше двух раз.
func _choose() -> void:
	var dist := absf(_px() - global_position.x)
	var pool: Array[StringName] = []
	var weights: Array[float] = []
	for id: StringName in data.attacks:
		var d := data.a(id)
		var ph := int(d.get("phase", 1))
		if ph != 0 and ph != phase:
			continue
		if float(_cd.get(id, 0.0)) > 0.0:
			continue
		if _history.size() >= 2 and _history[-1] == id and _history[-2] == id:
			continue
		var w := float(d.get("weight", 1.0))
		match id:
			&"ultima":
				if health.ratio() > data.ultima_threshold or _ultima_uses >= data.ultima_max_uses:
					continue
			&"baculus", &"furor":
				if dist > 150.0:
					w *= 0.4
			&"processio":
				w = 3.0 if dist < 40.0 else 0.6
		pool.append(id)
		weights.append(w)
	if pool.is_empty():
		_t = 0.0
		return
	var total := 0.0
	for w in weights:
		total += w
	var r := randf() * total
	var pick: StringName = pool[0]
	for i in pool.size():
		r -= weights[i]
		if r <= 0.0:
			pick = pool[i]
			break
	_run(pick)


func _run(id: StringName) -> void:
	current = id
	_history.append(id)
	if _history.size() > 4:
		_history.pop_front()
	_cd[id] = float(data.a(id).cooldown)
	var tok := _token
	_enter(S.TELEGRAPH)
	match id:
		&"lancea": await _lancea(tok)
		&"sigillum": await _sigillum(tok)
		&"baculus": await _baculus(tok)
		&"corona": await _corona(tok)
		&"processio": await _processio(tok)
		&"chorus": await _chorus(tok)
		&"ruina": await _ruina(tok)
		&"flamma": await _flamma(tok)
		&"fracta": await _fracta(tok)
		&"furor": await _furor(tok)
		&"vesper": await _vesper(tok)
		&"imago": await _imago(tok)
		&"ultima": await _ultima(tok)
	if tok != _token or state in [S.DEFEATED, S.TRANSFORM, S.DORMANT]:
		return
	# обязательное окно восстановления — новая атака его не прерывает (§37)
	if state != S.STAGGER:
		_enter(S.RECOVERY)
		sprite().play(&"idle")
		await _wait(float(data.a(id).recovery), tok)
	if tok == _token and state == S.RECOVERY:
		_enter(S.IDLE)


## Ожидание, прерываемое жетоном: false — сопрограмма должна выйти.
func _wait(sec: float, tok: int) -> bool:
	var left := sec
	while left > 0.0:
		await get_tree().physics_frame
		if tok != _token or not is_inside_tree():
			return false
		left -= get_physics_process_delta_time()
	return tok == _token


func _enter(s: S) -> void:
	state = s
	_t = 0.0


func _face(dir: float) -> void:
	if dir == 0.0:
		return
	facing = dir
	human.flip_h = (dir < 0.0) if human_faces_right else (dir > 0.0)
	vessel.flip_h = dir > 0.0
	strike.position.x = absf(strike.position.x) * dir


func _spawn(n: Node) -> void:
	n.add_to_group(&"lucius_fx")
	get_parent().add_child(n)


func clear_fx() -> void:
	for n in get_tree().get_nodes_in_group(&"lucius_fx"):
		n.queue_free()
	strike.deactivate()
	_parry_window = false
	_staff_glow = 0.0


func _cast_pose(anim := &"cast") -> void:
	var sp := sprite()
	if sp.sprite_frames.has_animation(anim):
		sp.play(anim)


func _sfx(id: StringName, vol := 0.0) -> void:
	AudioManager.play_sfx(id, 0.06, vol)


func _clamp_x(x: float, margin := 36.0) -> float:
	return clampf(x, arena_left + margin, arena_right - margin)


# ---------------------------------------------------------------- фаза I

## LANCEA: три копья зависают над Люцием; каждое целится в момент выпуска (траектория
## фиксируется), выпуск — с интервалом 0,4 с. Среднее копьё — с золотой каймой (отражается).
func _lancea(tok: int) -> void:
	var d := data.a(&"lancea")
	_cast_pose()
	_sfx(&"lumen", -6.0)
	var spears: Array[AetherBolt] = []
	for i in 3:
		var b := AetherBolt.make(&"spear", PALE, i == 1)
		b.hold = 99.0
		b.damage = data.lance_damage
		b.speed = 210.0
		b.source = self
		b.lifetime = 3.0
		b.global_position = global_position + Vector2((i - 1) * 22.0, -96.0 - absf(i - 1) * -10.0)
		b.direction = Vector2(facing, 0.3).normalized()
		_spawn(b)
		spears.append(b)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	var gap := float(d.active) / 3.0
	for b in spears:
		if is_instance_valid(b):
			var target := player.global_position + Vector2(0, -16) if player else b.global_position + Vector2(facing * 100, 60)
			b.direction = (target - b.global_position).normalized()
			b.rotation = b.direction.angle()
			b.hold = 0.0
			_sfx(&"cast_orb", -4.0)
		if not await _wait(gap, tok):
			return


## SIGILLUM: две печати — под героем и на расстоянии; между ними всегда есть свободный пол.
func _sigillum(tok: int) -> void:
	var d := data.a(&"sigillum")
	_cast_pose()
	var px := _clamp_x(_px(), 30.0)
	var other := px + (110.0 if px < (arena_left + arena_right) * 0.5 else -110.0)
	for x in [px, _clamp_x(other, 30.0)]:
		var z := HazardZone.new()
		z.style = &"seal"
		z.size = Vector2(52, 72)
		z.warn = float(d.prep)
		z.active = float(d.active)
		z.damage = data.seal_damage
		z.global_position = Vector2(x, floor_y)
		_spawn(z)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	await _wait(float(d.active), tok)


## BACULUS: подойти, жезл разгорается ярко-жёлтым — удар можно парировать.
func _baculus(tok: int) -> void:
	var d := data.a(&"baculus")
	await _approach(tok, 52.0, 1.4)
	if tok != _token:
		return
	_enter(S.TELEGRAPH)
	_face(signf(_px() - global_position.x))
	_cast_pose(&"raise")
	_parry_window = true
	_staff_glow = 1.0
	_flash(Color(2.2, 1.9, 0.9), float(d.prep))
	_sfx(&"boss_windup")
	_sfx(&"parry_ready", -2.0)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	_cast_pose(&"strike")
	strike.damage = data.staff_damage
	strike.knockback = Vector2(200, -120)
	strike.parryable = true
	_set_strike(Vector2(56, 40), Vector2(34, -24))
	strike.activate(float(d.active))
	_sfx(&"swing_sword")
	CombatFX.slash(global_position + Vector2(facing * 26, -36), facing, 34.0, GOLD)
	await _wait(float(d.active), tok)
	_parry_window = false


## CORONA: нимб распадается на четыре элемента над точкой, где стоял герой, и они по очереди
## падают в неё. Узор — открытый полукруг сверху; уйти можно в любую сторону.
func _corona(tok: int) -> void:
	var d := data.a(&"corona")
	_cast_pose()
	_halo_break = 1.0
	_sfx(&"boss_charge", -4.0)
	var center := Vector2(_px(), floor_y - 14.0)
	var parts: Array[AetherBolt] = []
	var angles := [-160.0, -115.0, -65.0, -20.0]
	for i in 4:
		var b := AetherBolt.make(&"orb", GOLD, false, 5.0)
		b.hold = 99.0
		b.damage = data.corona_damage
		b.speed = 230.0
		b.source = self
		b.lifetime = 2.0
		var dir := Vector2.from_angle(deg_to_rad(angles[i]))
		b.global_position = global_position + Vector2(0, -92)
		_spawn(b)
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", center + dir * 92.0, float(d.prep) * 0.8).set_trans(Tween.TRANS_SINE)
		parts.append(b)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	var gap := float(d.active) / 4.0
	for b in parts:
		if is_instance_valid(b):
			b.direction = (center - b.global_position).normalized()
			b.hold = 0.0
			_sfx(&"cast_orb", -6.0)
		if not await _wait(gap, tok):
			return
	_halo_break = 0.0


## PROCESSIO: растворение → перенос → появление вдали от героя (не внутри него).
func _processio(tok: int) -> void:
	var d := data.a(&"processio")
	_sfx(&"cast_shell", -4.0)
	CombatFX.burst(global_position + Vector2(0, -40), GOLD, 14, 40.0, -20.0, 0.6)
	var tw := create_tween()
	tw.tween_property(sprite(), "modulate:a", 0.0, float(d.prep))
	if not await _wait(float(d.prep), tok):
		sprite().modulate.a = 1.0
		return
	_hidden = true
	hurtbox.set_deferred(&"monitorable", false)
	var px := _px()
	var left := arena_left + 60.0
	var right := arena_right - 60.0
	var to := right if absf(px - right) > absf(px - left) else left
	if absf(to - px) < 90.0:
		to = (left + right) * 0.5
	if not await _wait(float(d.active), tok):
		_hidden = false
		sprite().modulate.a = 1.0
		hurtbox.set_deferred(&"monitorable", true)
		return
	global_position.x = to
	_face(signf(px - to))
	_hidden = false
	hurtbox.set_deferred(&"monitorable", true)
	CombatFX.burst(global_position + Vector2(0, -40), GOLD, 14, 40.0, -20.0, 0.6)
	var tw2 := create_tween()
	tw2.tween_property(sprite(), "modulate:a", 1.0, float(d.recovery))
	_cd[&"processio"] = float(d.cooldown)


## CHORUS: две медленные эфирные проекции у краёв арены, живут до 3 с.
func _chorus(tok: int) -> void:
	var d := data.a(&"chorus")
	_cast_pose()
	_sfx(&"choir_hum", -2.0)
	_flash(Color(1.4, 1.4, 1.9), float(d.prep))
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	for x in [arena_left + 40.0, arena_right - 40.0]:
		var p := ChorusProjection.new()
		p.frames = human.sprite_frames
		p.damage = data.chorus_damage
		p.life = float(d.active)
		p.global_position = Vector2(x, floor_y)
		_spawn(p)
	await _wait(float(d.active), tok)


# ---------------------------------------------------------------- фаза II

## RUINA: место падения отмечено заранее и не меняется; сосуд взлетает и обрушивается.
func _ruina(tok: int) -> void:
	var d := data.a(&"ruina")
	var x := _clamp_x(_px(), 50.0)
	var z := HazardZone.new()
	z.style = &"slam"
	z.size = Vector2(96, 60)
	z.warn = float(d.prep)
	z.active = float(d.active)
	z.damage = data.ruina_damage
	z.knockback = Vector2(220, -200)
	z.global_position = Vector2(x, floor_y)
	_spawn(z)
	_cast_pose(&"raise")
	_sfx(&"boss_charge", -2.0)
	var start := global_position
	var tw := create_tween()
	tw.tween_property(self, "global_position", Vector2(lerpf(start.x, x, 0.5), floor_y - 120.0), float(d.prep) * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", Vector2(x, floor_y - 130.0), float(d.prep) * 0.3)
	if not await _wait(float(d.prep), tok):
		global_position.y = floor_y
		return
	_enter(S.ATTACK)
	_cast_pose(&"strike")
	var tw2 := create_tween()
	tw2.tween_property(self, "global_position", Vector2(x, floor_y), 0.12).set_ease(Tween.EASE_IN)
	await _wait(float(d.active), tok)
	global_position.y = floor_y


## FLAMMA CAERULEA: три столба синего пламени по полосам; полоса рядом с героем свободна.
func _flamma(tok: int) -> void:
	var d := data.a(&"flamma")
	_cast_pose()
	_flash(Color(0.9, 1.3, 2.2), 0.6)
	_sfx(&"boss_charge", -4.0)
	var lanes := 8
	var w := (arena_right - arena_left) / lanes
	var pl := clampi(int((_px() - arena_left) / w), 0, lanes - 1)
	var safe := pl + (1 if pl < lanes - 1 else -1)
	var chosen: Array[int] = [pl]
	var rest: Array[int] = []
	for l in lanes:
		if l != pl and l != safe and absi(l - safe) > 0:
			rest.append(l)
	rest.shuffle()
	while chosen.size() < 3 and not rest.is_empty():
		chosen.append(rest.pop_back())
	for l in chosen:
		var z := HazardZone.new()
		z.style = &"blue"
		z.size = Vector2(w - 6.0, 150)
		z.warn = float(d.prep)
		z.active = float(d.active)
		z.damage = data.flame_damage
		z.global_position = Vector2(arena_left + w * (l + 0.5), floor_y)
		_spawn(z)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	await _wait(float(d.active), tok)


## FRACTA CORONA: осколки нимба волной; каждый третий — с золотой каймой (отражается).
func _fracta(tok: int) -> void:
	var d := data.a(&"fracta")
	_cast_pose(&"raise")
	_halo_break = 1.0
	_sfx(&"boss_charge", -4.0)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	var n := 8
	for i in n:
		var ang := facing * 0.0 + sin(i * 0.9) * 0.45
		var dir := Vector2(facing, 0.0).rotated(ang * facing)
		var b := AetherBolt.make(&"shard", Color(0.6, 0.8, 1.0), i % 3 == 1)
		b.damage = data.shard_damage
		b.speed = 150.0
		b.source = self
		b.lifetime = 3.0
		b.direction = dir.normalized()
		b.global_position = global_position + Vector2(facing * 20, -110 + (i % 2) * 24)
		_spawn(b)
		_sfx(&"cast_orb", -8.0)
		if not await _wait(float(d.active) / n, tok):
			return
	_halo_break = 0.0


## FUROR: крыло-коготь разгорается жёлтым; рывок и удар — парируется.
func _furor(tok: int) -> void:
	var d := data.a(&"furor")
	await _approach(tok, 70.0, 1.2)
	if tok != _token:
		return
	_enter(S.TELEGRAPH)
	_face(signf(_px() - global_position.x))
	_cast_pose(&"raise")
	_parry_window = true
	_staff_glow = 1.0
	_flash(Color(2.2, 1.9, 0.9), float(d.prep))
	_sfx(&"boss_windup")
	_sfx(&"parry_ready", -2.0)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	_cast_pose(&"strike")
	strike.damage = data.furor_damage
	strike.knockback = Vector2(260, -150)
	strike.parryable = true
	_set_strike(Vector2(84, 60), Vector2(46, -34))
	strike.activate(float(d.active))
	var tw := create_tween()
	tw.tween_property(self, "global_position:x", _clamp_x(global_position.x + facing * 36.0), float(d.active))
	_sfx(&"boss_slam")
	CombatFX.shake(0.35)
	await _wait(float(d.active), tok)
	_parry_window = false


## VESPER: волна по нижней части арены — перепрыгивается обычным прыжком.
func _vesper(tok: int) -> void:
	var d := data.a(&"vesper")
	_cast_pose(&"raise")
	_sfx(&"boss_charge", -6.0)
	var dir := signf(_px() - global_position.x)
	if dir == 0.0:
		dir = facing
	var w := VesperWave.new()
	w.dir = dir
	w.warn = float(d.prep)
	w.travel = float(d.active)
	w.damage = data.vesper_damage
	w.from_x = global_position.x
	w.to_x = arena_right - 4.0 if dir > 0.0 else arena_left + 4.0
	w.global_position = Vector2(global_position.x, floor_y)
	_spawn(w)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	_cast_pose(&"strike")
	await _wait(float(d.active), tok)


## IMAGO FALSA: Люций и его проекция в двух частях арены. У настоящего — живое золотое
## пламя в нимбе; LUMEN мгновенно рассеивает ложный образ. Оба выпускают по осколку —
## увернуться можно и без LUMEN.
func _imago(tok: int) -> void:
	var d := data.a(&"imago")
	_sfx(&"imago", -2.0)
	var tw := create_tween()
	tw.tween_property(vessel, "modulate:a", 0.0, float(d.prep) * 0.5)
	if not await _wait(float(d.prep) * 0.5, tok):
		vessel.modulate.a = 1.0
		return
	var a := arena_left + (arena_right - arena_left) * 0.25
	var b := arena_left + (arena_right - arena_left) * 0.75
	var real_x := a if randf() < 0.5 else b
	var fake_x := b if real_x == a else a
	global_position.x = real_x
	var fake := FalseImage.new()
	fake.frames = vessel.sprite_frames
	fake.flip = signf(_px() - fake_x) > 0.0
	fake.life = float(d.active)
	fake.reveal_at = 1.5
	fake.damage = data.shard_damage
	fake.global_position = Vector2(fake_x, floor_y)
	fake.scale_k = vessel.scale.x
	_spawn(fake)
	_face(signf(_px() - real_x))
	var tw2 := create_tween()
	tw2.tween_property(vessel, "modulate:a", 1.0, float(d.prep) * 0.5)
	if not await _wait(float(d.prep) * 0.5, tok):
		return
	_enter(S.ATTACK)
	if not await _wait(1.5, tok):
		return
	var s := AetherBolt.make(&"shard", Color(0.6, 0.8, 1.0), true)
	s.damage = data.shard_damage
	s.speed = 170.0
	s.source = self
	s.global_position = global_position + Vector2(facing * 16, -90)
	var target := player.global_position + Vector2(0, -16) if player else s.global_position
	s.direction = (target - s.global_position).normalized()
	_spawn(s)
	await _wait(float(d.active) - 1.5, tok)


## ULTIMA GRATIA: световой узор над ареной; пол делится на 6 полос, три волны по очереди
## (чётные / нечётные / чётные). Каждая волна заранее видна; безопасные полосы есть всегда.
func _ultima(tok: int) -> void:
	var d := data.a(&"ultima")
	_ultima_uses += 1
	_cast_pose(&"raise")
	_halo_break = 1.0
	_flash(Color(2.0, 1.9, 1.4), float(d.prep))
	_sfx(&"boss_roar", -2.0)
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud and hud.has_method(&"show_banner"):
		hud.show_banner("ULTIMA GRATIA", PALE)
	if not await _wait(float(d.prep), tok):
		return
	_enter(S.ATTACK)
	var lanes := 6
	var w := (arena_right - arena_left) / lanes
	var step := float(d.active) / 3.0
	for wave in 3:
		for l in lanes:
			if (l + wave) % 2 != 0:
				continue
			var z := HazardZone.new()
			z.style = &"sunbeam"
			z.size = Vector2(w - 4.0, 170)
			z.warn = step * 0.62
			z.active = step * 0.34
			z.damage = data.ultima_damage
			z.global_position = Vector2(arena_left + w * (l + 0.5), floor_y)
			_spawn(z)
		if not await _wait(step, tok):
			return
	_halo_break = 0.0


# ---------------------------------------------------------------- движение и удары

## Сближение перед ударом (REPOSITION), не дольше limit секунд; не выходит за арену.
func _approach(tok: int, reach: float, limit: float) -> void:
	_enter(S.REPOSITION)
	sprite().play(&"walk" if sprite().sprite_frames.has_animation(&"walk") else &"idle")
	var t := 0.0
	while t < limit:
		var dx := _px() - global_position.x
		if absf(dx) <= reach:
			break
		_face(signf(dx))
		var sp := data.move_speed * (1.0 if phase == 1 else 1.5)
		global_position.x = _clamp_x(global_position.x + signf(dx) * sp * get_physics_process_delta_time())
		await get_tree().physics_frame
		if tok != _token:
			return
		t += get_physics_process_delta_time()


func _set_strike(size: Vector2, offset: Vector2) -> void:
	var cs := strike.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is RectangleShape2D:
		(cs.shape as RectangleShape2D).size = size
	strike.position = Vector2(offset.x * facing, offset.y)


# ---------------------------------------------------------------- урон, парирование, фазы

func receive_hit(hit: Dictionary) -> bool:
	if state in [S.DORMANT, S.INTRO, S.DEFEATED] or _hidden:
		return false
	if state == S.TRANSFORM:
		CombatFX.spark(hit.get("position", global_position), BLUE, 0.6)
		return false
	var amount: float = hit.get("damage", 0.0)
	if state == S.STAGGER:
		amount *= 1.4
	health.take(amount, hit)
	CombatFX.damage_number(global_position + Vector2(0, -120 if phase == 2 else -84), amount,
		GOLD if state == S.STAGGER else Color(1.0, 0.92, 0.8))
	_flash(Color(2.5, 2.5, 2.5), 0.12)
	if not health.dead and phase == 1 and health.ratio() <= data.phase2_threshold:
		_transform()
	return true


## VINCULA (§38): босса не обездвиживает — только сбивает темп текущей подготовки.
func accepts_chain() -> bool:
	return true


func on_spell(kind: StringName, _by: Node = null) -> void:
	if kind == &"chain" and state in [S.IDLE, S.REPOSITION]:
		_t = minf(_t, 0.0) - 0.35
		_flash(Color(1.3, 1.1, 1.9), 0.4)


func bind(_seconds: float) -> void:
	on_spell(&"chain")


func parried(back: Dictionary, _stagger: float) -> void:
	if not _parry_window or state != S.ATTACK:
		return
	strike.deactivate()
	_parry_window = false
	_staff_glow = 0.0
	receive_hit(back)
	if state in [S.TRANSFORM, S.DEFEATED] or health.dead:
		return
	if _stagger_lock > 0.0:
		return   # защита от бесконечного оглушения
	var time := data.stagger_baculus if phase == 1 else data.stagger_furor
	_stagger_lock = time + data.stagger_immunity
	_token += 1
	clear_fx()
	_enter(S.STAGGER)
	sprite().play(&"hurt" if sprite().sprite_frames.has_animation(&"hurt") else &"idle")
	sprite().speed_scale = 0.4
	CombatFX.hit_stop(0.12, 0.05)
	CombatFX.burst(global_position + Vector2(facing * 20, -60), GOLD, 30, 90.0, 40.0, 0.9)
	_flash(Color(2.4, 2.0, 0.9), 0.5)
	var tok := _token
	await _wait(time, tok)
	if tok == _token and state == S.STAGGER:
		sprite().speed_scale = 1.0
		_enter(S.RECOVERY)
		await _wait(0.4, tok)
		if tok == _token:
			_enter(S.IDLE)


## Переход во вторую фазу (§33): сопрограммы и эффекты фазы I прерываются, урон не проходит.
func _transform() -> void:
	_token += 1
	clear_fx()
	_enter(S.TRANSFORM)
	phase = 2
	human.modulate.a = 1.0
	global_position.y = floor_y
	phase_changed.emit(2)


## Арена вызывает это внутри сцены превращения: смена силуэта с тенью и вспышками.
func swap_to_vessel(time: float) -> void:
	var tw := create_tween()
	tw.tween_property(human, "modulate", Color(0.2, 0.25, 0.4, 1.0), time * 0.5)
	tw.tween_callback(func() -> void:
		vessel.visible = true
		vessel.modulate = Color(0.2, 0.25, 0.4, 0.0)
		vessel.play(&"idle"))
	tw.parallel().tween_property(human, "scale", Vector2(1.25, 1.35), time * 0.5)
	tw.tween_property(human, "modulate:a", 0.0, time * 0.3)
	tw.parallel().tween_property(vessel, "modulate", Color.WHITE, time * 0.5)
	tw.tween_callback(func() -> void: human.visible = false)
	await tw.finished


func end_transform() -> void:
	human.visible = false
	vessel.visible = true
	vessel.modulate = Color.WHITE
	hurtbox_resize()
	_enter(S.IDLE)


func hurtbox_resize() -> void:
	var cs := hurtbox.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is RectangleShape2D:
		(cs.shape as RectangleShape2D).size = Vector2(56, 100)
		cs.position = Vector2(0, -52)


func _on_player_defeated() -> void:
	_token += 1
	clear_fx()
	if state != S.DEFEATED:
		state = S.DORMANT


func _on_died() -> void:
	_token += 1
	clear_fx()
	state = S.DEFEATED
	hurtbox.set_deferred(&"monitorable", false)
	CombatFX.hit_stop(0.35, 0.1)
	CombatFX.shake(0.6)
	AudioManager.play_sfx(&"boss_death", 0.0)
	# без сцены поражения (§40): сосуд гаснет, остаётся ослабленный человеческий силуэт
	var tw := create_tween()
	tw.tween_property(vessel, "modulate", Color(0.6, 0.7, 1.0, 0.0), 1.6)
	tw.parallel().tween_property(glow, "energy", 0.2, 1.6)
	tw.tween_callback(func() -> void:
		human.visible = true
		human.scale = Vector2.ONE
		human.modulate = Color(0.55, 0.58, 0.7, 0.0)
		human.play(&"kneel" if human.sprite_frames.has_animation(&"kneel") else &"idle"))
	tw.tween_property(human, "modulate:a", 1.0, 1.0)
	await tw.finished
	defeated.emit()


func _flash(col: Color, time: float) -> void:
	if _flash_tw:
		_flash_tw.kill()
	if Settings.get_value(&"reduce_flashes", false):
		col = Color.WHITE.lerp(col, 0.35)
	var sp := sprite()
	sp.modulate = Color(col.r, col.g, col.b, sp.modulate.a)
	_flash_tw = create_tween()
	_flash_tw.tween_property(sp, "modulate", Color(1, 1, 1, sp.modulate.a), time)


# ---------------------------------------------------------------- нимб и жезл (рисуются кодом)

func _draw() -> void:
	if state == S.DEFEATED or _hidden:
		return
	var a := sprite().modulate.a
	if phase == 1 and human.visible:
		var c := Vector2(0.0, -92.0)
		var r := 9.0
		var k := 0.75 + 0.25 * sin(_halo_t * 2.0)
		if _halo_break <= 0.0:
			draw_arc(c, r, 0, TAU, 28, Color(GOLD.r, GOLD.g, GOLD.b, 0.85 * k * a), 1.5)
			draw_arc(c, r + 2.0, 0, TAU, 28, Color(1, 1, 0.9, 0.25 * k * a), 1.0)
		else:
			for i in 4:
				var a0 := TAU * i / 4.0 + _halo_t * 3.0
				draw_arc(c, r + 3.0, a0, a0 + 0.9, 6, Color(GOLD.r, GOLD.g, GOLD.b, 0.9 * a), 2.0)
		if _staff_glow > 0.0:
			var tip := Vector2(facing * 16.0, -70.0)
			var g := _staff_glow * (0.8 + 0.2 * sin(_halo_t * 30.0))
			draw_circle(tip, 7.0, Color(1.0, 0.85, 0.3, 0.35 * g))
			draw_circle(tip, 3.5, Color(1.0, 0.95, 0.5, 0.9 * g))
	elif phase == 2 and vessel.visible:
		var c2 := Vector2(facing * 15.0, -120.0)
		var r2 := 26.0
		var k2 := 0.7 + 0.3 * sin(_halo_t * 3.3)
		# разомкнутый, «сломанный» нимб: три дуги с разрывами
		for i in 3:
			var a1 := -PI * 0.5 + i * 2.2 + sin(_halo_t * 1.3 + i) * 0.15 + _halo_break * _halo_t * 2.0
			draw_arc(c2, r2 + i * 2.0, a1, a1 + 1.4, 12, Color(0.7, 0.85, 1.0, 0.75 * k2 * a), 2.0)
		draw_arc(c2, r2 - 6.0, 0.4, 2.6, 10, Color(GOLD.r, GOLD.g, GOLD.b, 0.5 * k2 * a), 1.0)
		# настоящий Люций (IMAGO FALSA): живое золотое пламя в центре нимба
		draw_circle(c2, 3.0 + sin(_halo_t * 9.0), Color(1.0, 0.85, 0.4, 0.9 * a))
		if _staff_glow > 0.0:
			var claw := Vector2(facing * 34.0, -70.0)
			var g2 := _staff_glow * (0.8 + 0.2 * sin(_halo_t * 30.0))
			draw_circle(claw, 12.0, Color(1.0, 0.85, 0.3, 0.3 * g2))
			draw_circle(claw, 5.0, Color(1.0, 0.95, 0.5, 0.9 * g2))
