class_name Custos
extends CharacterBody2D
## CUSTOS — Хранитель забытого прохода (босс первого уровня, этап 05).
## Атаки — у каждой заметное предупреждение:
##   1. Огненное дыхание (BREATH): отходит к краю арены, разворачивается к герою, пасть разгорается,
##      затем три массивных огненных шара с безопасными промежутками (низ / верх / низ). Уходить
##      прыжком, двойным прыжком, рывком в воздухе или позиционированием.
##   2. Удар головой (SLAM): перед ударом голова вспыхивает золотом — этот удар можно парировать
##      (ПКМ в момент удара). Успех — атака прервана, босс получает урон и оглушён (окно контратаки).
##   3. Столбы синего пламени (PILLARS): сигил → нарастающее предупреждение → столб; 1–3 за раз,
##      безопасная зона остаётся всегда.
## Фаза 2 (≤ 50%, BossPhaseController): босс замирает, арена дрожит, свет меняется, вокруг —
## синее пламя, меняется музыка; дальше быстрее, связки атак, больше столбов, синие шары.
## Арена задаётся BossArena: arena_left / arena_right / floor_y.

signal defeated
signal phase_changed(phase: int)

enum S { DORMANT, INTRO, IDLE, MOVE, SLAM_WINDUP, SLAM, BREATH_MOVE, BREATH_CHARGE, BREATH, PILLARS, STUNNED, PHASE_SHIFT, DEFEATED }

@export var title := "CUSTOS — Хранитель забытого прохода"
## Этап 05: +37% к прежним 300.
@export var max_health := 410.0
@export var slam_damage := 22.0
@export var fireball_damage := 16.0
@export var pillar_damage := 18.0
@export var move_speed := 75.0
@export var slam_reach := 78.0
@export var stun_time := 2.0
@export var fireball_scene: PackedScene
@export var fireball_blue_scene: PackedScene
@export var pillar_scene: PackedScene
## Голова и пасть относительно ступней (спрайт смотрит влево; x отражается по facing).
@export var head_offset := Vector2(19, -85)
@export var mouth_offset := Vector2(24, -80)

var arena_left := 0.0
var arena_right := 640.0
var floor_y := 0.0
var state: S = S.DORMANT
var phase := 1
var facing := -1.0
var player: Node2D
var _t := 0.0
var _cycle := 0
var _struck := false
var _shots_left := 0
var _breath_x := 0.0
var _hover := 0.0
var _flash_tw: Tween
var _combo_next: S = S.IDLE

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var slam_box: Hitbox = $SlamHitbox
@onready var glow: PointLight2D = $AetherGlow
@onready var ground_mark: Sprite2D = $GroundMark
@onready var motes: CPUParticles2D = $Motes
@onready var head_glow: Sprite2D = $HeadGlow
@onready var mouth_glow: Sprite2D = $MouthGlow
@onready var mouth_light: PointLight2D = $MouthLight
@onready var mouth_suck: CPUParticles2D = $MouthSuck
@onready var blue_aura: CPUParticles2D = $BlueAura
@onready var phases: BossPhaseController = $BossPhaseController


func _ready() -> void:
	add_to_group(&"boss")
	health.max_health = max_health
	health.reset()
	health.died.connect(_on_died)
	health.health_changed.connect(func(c: float, m: float) -> void: GameEvents.boss_health.emit(c, m))
	hurtbox.receiver = self
	slam_box.damage = slam_damage
	slam_box.source = self
	slam_box.parryable = true  # только удар головой (с золотым свечением) парируется
	ground_mark.visible = false
	head_glow.modulate.a = 0.0
	mouth_glow.modulate.a = 0.0
	mouth_light.energy = 0.0
	mouth_suck.emitting = false
	blue_aura.emitting = false
	motes.emitting = false
	sprite.play(&"idle")
	sprite.pause()
	sprite.modulate = Color(0.45, 0.5, 0.55)
	glow.energy = 0.0
	phases.phase_changed.connect(func(p: int) -> void: phase_changed.emit(p))


## Пробуждение (вызывает арена после затемнения музыки).
func awaken() -> void:
	state = S.INTRO
	sprite.play(&"idle")
	var tw := create_tween().set_parallel()
	tw.tween_property(sprite, "modulate", Color.WHITE, 1.2)
	tw.tween_property(glow, "energy", 0.9, 1.2)
	tw.tween_property(self, "position:y", position.y - 6.0, 1.2)
	AudioManager.play_sfx(&"boss_roar", 0.0)
	CombatFX.shake(0.5)
	await tw.finished
	motes.emitting = true


## Арена отдаёт управление: бой начинается.
func begin_fight() -> void:
	_enter(S.IDLE)


func _p() -> Dictionary:
	return phases.phase_params()


func _physics_process(delta: float) -> void:
	if state == S.DORMANT or state == S.INTRO or state == S.DEFEATED:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Node2D
	_t += delta
	_hover += delta
	sprite.position.y = sin(_hover * 2.0) * 2.0
	var tm: float = _p().time_mult
	var dx := (player.global_position.x - global_position.x) if player else 0.0
	match state:
		S.IDLE:
			_face(signf(dx))
			if _t >= float(_p().pause) and _player_alive():
				_choose_pattern(absf(dx))
		S.MOVE:
			_face(signf(dx))
			var speed := move_speed * (1.0 if phase == 1 else 1.4)
			global_position.x = clampf(global_position.x + signf(dx) * speed * delta, arena_left + 40, arena_right - 40)
			if absf(dx) <= slam_reach * 0.8 or _t > 2.2:
				_enter(S.SLAM_WINDUP)
		S.SLAM_WINDUP:
			if _t < 0.3 * tm:
				_face(signf(dx))
			if sprite.frame >= 3:
				sprite.pause()
			if _t >= 0.85 * tm:
				_enter(S.SLAM)
		S.SLAM:
			if not _struck and sprite.frame >= 5:
				_struck = true
				slam_box.activate(0.16)
				ground_mark.visible = false
				AudioManager.play_sfx(&"boss_slam", 0.05)
				CombatFX.shake(0.45)
				CombatFX.spark(global_position + Vector2(facing * 50, -6), Color(1.0, 0.85, 0.4), 1.4)
				CombatFX.dust(global_position + Vector2(facing * 50, 0), 1.2)
			if _t >= 0.5 + 0.8 * tm:
				_fade_head()
				_after_attack(S.PILLARS)
		S.BREATH_MOVE:
			var to := _breath_x - global_position.x
			global_position.x += signf(to) * minf(absf(to), 260.0 * delta)
			global_position.y = floor_y - 6.0 - sin(clampf(_t / 0.6, 0.0, 1.0) * PI) * 18.0
			if absf(to) < 2.0 or _t > 1.4:
				global_position.y = floor_y - 6.0
				_enter(S.BREATH_CHARGE)
		S.BREATH_CHARGE:
			_face(signf(dx))
			var k := clampf(_t / (1.0 * tm), 0.0, 1.0)
			mouth_glow.modulate.a = k
			mouth_glow.scale = Vector2.ONE * lerpf(0.3, 1.1, k)
			mouth_light.energy = lerpf(0.0, 2.0, k)
			if _t >= 1.0 * tm:
				_enter(S.BREATH)
		S.BREATH:
			var gap := 0.42 * tm
			if _shots_left > 0 and _t >= gap * (int(_p().fireballs) - _shots_left):
				_spit()
			if _shots_left == 0 and _t >= gap * int(_p().fireballs) + 0.4:
				_close_mouth()
				_after_attack(S.SLAM_WINDUP)
		S.PILLARS:
			if _t >= float(_p().pillar_warn) + 0.6:
				_after_attack(S.BREATH_MOVE)
		S.STUNNED:
			if _t >= stun_time:
				sprite.modulate = Color.WHITE
				sprite.speed_scale = 1.0
				_enter(S.IDLE)
		S.PHASE_SHIFT:
			if fmod(_t, 0.3) < delta:
				CombatFX.shake(0.35)
				CombatFX.dust(Vector2(randf_range(arena_left + 20, arena_right - 20), floor_y - 150), 0.6)
			if _t >= 2.6:
				_enter(S.IDLE)


func _player_alive() -> bool:
	return player != null and not player.stats.is_defeated


func _face(dir: float) -> void:
	if dir == 0.0:
		return
	facing = dir
	sprite.flip_h = dir > 0.0  # исходный спрайт смотрит влево
	slam_box.position.x = absf(slam_box.position.x) * dir
	ground_mark.position.x = absf(ground_mark.position.x) * dir
	head_glow.position = Vector2(head_offset.x * dir, head_offset.y)
	mouth_glow.position = Vector2(mouth_offset.x * dir, mouth_offset.y)
	mouth_light.position = mouth_glow.position
	mouth_suck.position = mouth_glow.position


func _choose_pattern(dist: float) -> void:
	_cycle += 1
	# ритм: удар, дыхание, столбы; в фазе 2 атаки связываются друг с другом
	var seq := [S.SLAM_WINDUP, S.BREATH_MOVE, S.PILLARS, S.SLAM_WINDUP, S.PILLARS, S.BREATH_MOVE]
	var next: S = seq[_cycle % seq.size()]
	if next == S.SLAM_WINDUP and dist > slam_reach:
		next = S.MOVE
	_enter(next)


## После атаки: в фазе 2 сразу следующая (связка), в фазе 1 — пауза.
func _after_attack(combo: S) -> void:
	if bool(_p().combo) and randf() < 0.55 and _player_alive():
		if combo == S.SLAM_WINDUP and player and absf(player.global_position.x - global_position.x) > slam_reach:
			combo = S.PILLARS
		_enter(combo)
	else:
		_enter(S.IDLE)


func _enter(s: S) -> void:
	state = s
	_t = 0.0
	match s:
		S.IDLE, S.MOVE:
			sprite.play(&"idle")
			ground_mark.visible = false
		S.SLAM_WINDUP:
			_struck = false
			sprite.play(&"attack")
			sprite.speed_scale = 1.0
			ground_mark.visible = true
			ground_mark.modulate = Color(1.0, 0.8, 0.35, 0.0)
			create_tween().tween_property(ground_mark, "modulate:a", 0.9, 0.5)
			# золотое свечение головы — знак парируемого удара
			head_glow.modulate = Color(1.0, 0.82, 0.3, 0.0)
			head_glow.scale = Vector2(0.6, 0.6)
			var ht := create_tween().set_parallel()
			ht.tween_property(head_glow, "modulate:a", 1.0, 0.45 * _p().time_mult)
			ht.tween_property(head_glow, "scale", Vector2(1.1, 1.1), 0.45 * _p().time_mult)
			_flash(Color(1.9, 1.6, 0.8), 0.7)
			AudioManager.play_sfx(&"boss_windup", 0.05)
			AudioManager.play_sfx(&"parry_ready", 0.0, -2.0)
		S.SLAM:
			sprite.play()
		S.BREATH_MOVE:
			sprite.play(&"idle")
			# к краю, дальнему от героя, — чтобы было пространство для уклонения
			var px := player.global_position.x if player else (arena_left + arena_right) * 0.5
			var left_edge := arena_left + 46.0
			var right_edge := arena_right - 46.0
			_breath_x = left_edge if absf(px - left_edge) > absf(px - right_edge) else right_edge
		S.BREATH_CHARGE:
			mouth_suck.emitting = true
			mouth_suck.color = Color(0.5, 0.7, 1.0) if _p().blue else Color(1.0, 0.6, 0.25)
			mouth_glow.modulate = Color(0.55, 0.75, 1.6, 0.0) if _p().blue else Color(1.6, 0.85, 0.35, 0.0)
			mouth_light.color = Color(0.45, 0.65, 1.0) if _p().blue else Color(1.0, 0.55, 0.2)
			AudioManager.play_sfx(&"fire_breath", 0.05)
			_flash(Color(1.6, 1.2, 1.0), 0.9)
		S.BREATH:
			mouth_suck.emitting = false
			_shots_left = int(_p().fireballs)
			sprite.play(&"attack")
			sprite.set_frame_and_progress(4, 0.0)
			sprite.pause()
		S.PILLARS:
			sprite.play(&"idle")
			sprite.speed_scale = 2.0
			_flash(Color(0.9, 1.3, 2.2), 0.6)
			glow.color = Color(0.45, 0.6, 1.0)
			AudioManager.play_sfx(&"boss_charge", 0.05)
			_cast_pillars()
		S.STUNNED:
			sprite.play(&"hurt")
			sprite.speed_scale = 0.4
			ground_mark.visible = false
			slam_box.deactivate()
		S.PHASE_SHIFT:
			sprite.play(&"attack")
			slam_box.deactivate()
			_fade_head()
			_close_mouth()
			ground_mark.visible = false
			AudioManager.play_sfx(&"boss_roar", 0.0)
			AudioManager.stop_music(0.8)
			_flash(Color(1.4, 1.8, 3.0), 1.5)
			blue_aura.emitting = true
			var tw := create_tween()
			tw.tween_property(glow, "energy", 1.6, 1.2)
			tw.parallel().tween_property(glow, "color", Color(0.4, 0.6, 1.0), 1.2)
			tw.tween_callback(func() -> void: AudioManager.play_music(&"boss_phase2", 0.6))
			var hud := get_tree().get_first_node_in_group(&"hud")
			if hud and hud.has_method(&"show_banner"):
				hud.show_banner("Синее пламя пробуждается", Color(0.55, 0.75, 1.0))
	if s != S.PILLARS and glow.color != Color(0.4, 0.6, 1.0) and phase == 1:
		glow.color = Color(0.41, 0.75, 0.71)
	if s != S.PILLARS and s != S.STUNNED:
		sprite.speed_scale = 1.0


# ---------------------------------------------------------------- огненное дыхание

func _spit() -> void:
	var i := int(_p().fireballs) - _shots_left
	_shots_left -= 1
	var blue: bool = _p().blue
	var scene := fireball_blue_scene if blue and fireball_blue_scene else fireball_scene
	var fb: Projectile = scene.instantiate()
	# высоты: низ (перепрыгнуть) / верх (пройти под ним стоя) — с промежутками между ними
	var low := floor_y - 12.0
	var high := floor_y - 58.0
	var pattern := [low, high, low, high, low]
	var y: float = pattern[i % pattern.size()]
	var origin := global_position + mouth_glow.position
	fb.global_position = origin
	# снаряд сначала уходит к своей высоте, потом летит горизонтально (BossFireball)
	fb.direction = (Vector2(origin.x + facing * 40.0, y) - origin).normalized()
	fb.set(&"level_y", y)
	fb.set(&"forward", facing)
	fb.speed = float(_p().fireball_speed)
	fb.damage = fireball_damage
	fb.source = self
	fb.lifetime = 4.0
	get_parent().add_child(fb)
	fb.add_to_group(&"boss_fx")
	AudioManager.play_sfx(&"fireball", 0.1, 2.0)
	CombatFX.shake(0.18)
	mouth_glow.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(mouth_glow, "scale", Vector2(1.0, 1.0), 0.15)


func _close_mouth() -> void:
	mouth_suck.emitting = false
	var tw := create_tween().set_parallel()
	tw.tween_property(mouth_glow, "modulate:a", 0.0, 0.3)
	tw.tween_property(mouth_light, "energy", 0.0, 0.3)
	sprite.play(&"idle")


func _fade_head() -> void:
	create_tween().tween_property(head_glow, "modulate:a", 0.0, 0.25)


# ---------------------------------------------------------------- столбы синего пламени

## 1–3 столба по полосам арены; соседняя с героем полоса без столба — безопасная зона всегда есть.
func _cast_pillars() -> void:
	var lanes := 7
	var w := (arena_right - arena_left) / lanes
	var count := randi_range(int(_p().pillars_min), int(_p().pillars_max))
	var px := player.global_position.x if player else global_position.x
	var pl_lane := clampi(int((px - arena_left) / w), 0, lanes - 1)
	var chosen: Array[int] = [pl_lane]  # первый столб — под героем
	var safe := pl_lane + (1 if pl_lane < lanes - 1 else -1)  # соседняя полоса остаётся свободной
	var free_lanes := []
	for l in lanes:
		if l != pl_lane and l != safe and absf(l - safe) > 0:
			free_lanes.append(l)
	free_lanes.shuffle()
	while chosen.size() < count and not free_lanes.is_empty():
		var l: int = free_lanes.pop_back()
		if absf(l - safe) >= 1 and chosen.size() < lanes - 2:
			chosen.append(l)
	for k in chosen.size():
		var p: Node2D = pillar_scene.instantiate()
		p.position = Vector2(arena_left + w * (chosen[k] + 0.5), floor_y)
		p.set(&"damage", pillar_damage)
		p.set(&"warn_time", float(_p().pillar_warn) + k * 0.12)
		p.set(&"active_time", float(_p().pillar_active))
		p.set(&"source", self)
		get_parent().add_child(p)


# ---------------------------------------------------------------- урон и парирование

func receive_hit(hit: Dictionary) -> bool:
	if state in [S.DORMANT, S.INTRO, S.DEFEATED]:
		return false
	var amount: float = hit.get("damage", 0.0)
	if state == S.PHASE_SHIFT:
		CombatFX.spark(hit.get("position", global_position), Color(0.5, 0.7, 1.0), 0.6)
		return false  # во время превращения урон не проходит
	if state == S.STUNNED:
		amount *= 1.5
	health.take(amount, hit)
	CombatFX.damage_number(global_position + Vector2(0, -110), amount, Color(1.0, 0.85, 0.5) if state == S.STUNNED else Color(1.0, 0.92, 0.8))
	_flash(Color(2.5, 2.5, 2.5), 0.12)
	if not health.dead and phases.check(health.ratio()):
		phase = 2
		_enter(S.PHASE_SHIFT)
	return true


## Удар головой отбит парированием: атака прервана, урон и оглушение.
func parried(back: Dictionary, _stagger: float) -> void:
	if state != S.SLAM:
		return
	slam_box.deactivate()
	_fade_head()
	receive_hit(back)
	if state == S.PHASE_SHIFT or health.dead:
		return
	_enter(S.STUNNED)
	CombatFX.burst(global_position + Vector2(head_glow.position.x, -80), Color(1.0, 0.85, 0.35), 30, 90.0, 40.0, 0.9)
	_flash(Color(2.4, 2.0, 0.9), 0.5)
	GameEvents.hint("Хранитель оглушён! Самое время для контратаки.", 2.5)


func _flash(col: Color, time: float) -> void:
	if _flash_tw:
		_flash_tw.kill()
	if Settings.get_value(&"reduce_flashes", false):
		col = Color.WHITE.lerp(col, 0.35)
	sprite.modulate = col
	_flash_tw = create_tween()
	_flash_tw.tween_property(sprite, "modulate", Color.WHITE, time)


func _on_died() -> void:
	state = S.DEFEATED
	slam_box.deactivate()
	ground_mark.visible = false
	_fade_head()
	_close_mouth()
	blue_aura.emitting = false
	hurtbox.set_deferred(&"monitorable", false)
	for fx in get_tree().get_nodes_in_group(&"boss_fx"):
		fx.queue_free()
	sprite.play(&"hurt")
	CombatFX.hit_stop(0.35, 0.1)
	CombatFX.shake(0.8)
	AudioManager.play_sfx(&"boss_death", 0.0)
	var tw := create_tween()
	for i in 4:
		tw.tween_property(sprite, "modulate", Color(2.5, 3, 3), 0.12)
		tw.tween_property(sprite, "modulate", Color(0.6, 0.8, 0.8), 0.18)
	tw.tween_callback(func() -> void:
		var poof := AnimatedSprite2D.new()
		poof.sprite_frames = load("res://resources/effects/aether_death_frames.tres")
		poof.scale = Vector2(2.2, 2.2)
		poof.position = Vector2(0, -70)
		add_child(poof)
		poof.play())
	tw.tween_property(sprite, "modulate", Color(0.4, 0.9, 0.85, 0.0), 0.9)
	tw.parallel().tween_property(glow, "energy", 0.0, 0.9)
	motes.emitting = false
	await tw.finished
	defeated.emit()


## Полный сброс (поражение героя): арена пересоздаётся вместе с комнатой, но на всякий случай.
func reset_boss() -> void:
	health.reset()
	phases.reset()
	phase = 1
	state = S.DORMANT
