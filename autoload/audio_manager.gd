extends Node
## Звук (autoload "AudioManager"): шины Music / SFX / Ambience, плавная смена музыки,
## звуки с разбросом высоты. Файлы — assets/audio/ (см. docs/ASSET_CREDITS.md).
##   AudioManager.play_music(&"boss")      AudioManager.play_sfx(&"hit", 0.1)

const MUSIC := {
	&"shore": "res://assets/audio/music/shore_ambient.wav",
	&"dungeon": "res://assets/audio/music/dungeon_theme.wav",
	&"fight": "res://assets/audio/music/fight_theme.wav",
	&"cavern": "res://assets/audio/music/cavern_aether.wav",
	&"alchemy": "res://assets/audio/music/alchemy_room.wav",
	&"boss": "res://assets/audio/music/boss_custos.wav",
	&"boss_phase2": "res://assets/audio/music/boss_phase2.wav",
	&"forest": "res://assets/audio/music/forest_after.wav",
	&"sanctuary": "res://assets/audio/music/alchemy_room.wav",
	&"lucius_p1": "res://assets/audio/music/lucius_p1.wav",
	&"lucius_p2": "res://assets/audio/music/lucius_p2.wav",
}
const AMBIENCE := {
	&"water": "res://assets/audio/ambience/water.wav",
	&"cave": "res://assets/audio/ambience/cave_drips.wav",
	&"wind": "res://assets/audio/ambience/night_wind.wav",
}
const SFX_DIR := "res://assets/audio/sfx/"

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _current_music: StringName = &""
var _current_amb: StringName = &""
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _music_tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX", "Ambience", "UI"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, &"Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -7.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), -10.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), -3.0)
	_music_a = _player("Music")
	_music_b = _player("Music")
	_ambience = _player("Ambience")
	for i in 12:
		_sfx_pool.append(_player("SFX"))
	for i in 4:
		_ui_pool.append(_player("UI"))


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _stream(path: String, loop := false) -> AudioStream:
	if not _cache.has(path):
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if loop and s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		_cache[path] = s
	return _cache[path]


## Сменить музыку с перекрёстным затуханием. id = &"" — тишина.
func play_music(id: StringName, fade := 1.5) -> void:
	if id == _current_music:
		return
	_current_music = id
	var stream: AudioStream = _stream(MUSIC[id], true) if MUSIC.has(id) else null
	var old := _music_a if _music_a.playing else _music_b
	var new := _music_b if old == _music_a else _music_a
	if _music_tw:
		_music_tw.kill()
		_music_tw = null
	if not old.playing and stream == null:
		return  # тишина и так: пустой Tween Godot считает ошибкой
	_music_tw = create_tween().set_parallel()
	if old.playing:
		_music_tw.tween_property(old, "volume_db", -50.0, fade)
		_music_tw.chain().tween_callback(old.stop)
	if stream:
		new.stream = stream
		new.volume_db = -50.0
		new.play()
		_music_tw.tween_property(new, "volume_db", 0.0, fade)


func stop_music(fade := 2.0) -> void:
	play_music(&"", fade)


func current_music() -> StringName:
	return _current_music


func play_ambience(id: StringName) -> void:
	if id == _current_amb:
		return
	_current_amb = id
	var s: AudioStream = _stream(AMBIENCE[id], true) if AMBIENCE.has(id) else null
	if s == null:
		_ambience.stop()
		return
	_ambience.stream = s
	_ambience.play()


## Короткий звук. pitch_var — случайный разброс высоты (0.1 = ±10%).
func play_sfx(id: StringName, pitch_var := 0.05, volume_db := 0.0) -> void:
	var s := _stream(SFX_DIR + String(id) + ".wav")
	if s == null:
		return
	# звуки интерфейса (ui_*, страницы, монеты в лавке) идут на отдельную шину UI
	var pool := _ui_pool if String(id).begins_with("ui_") or String(id).begins_with("book_") else _sfx_pool
	for p in pool:
		if not p.playing:
			p.stream = s
			p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			p.volume_db = volume_db
			p.play()
			return
