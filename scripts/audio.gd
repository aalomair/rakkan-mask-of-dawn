extends Node
## Audio director: pre-baked music (OGG), SFX (WAV) and bilingual TTS (OGG).
## No runtime bus effects are used (Godot 4 Web does not support them).

const SFX_NAMES := [
	"ui_move", "ui_select", "ui_back", "jump", "double_jump", "land", "spin", "slam_start", "slam_hit",
	"crate_break", "crate_clank", "spring_bounce", "fruit", "fruit_big", "tnt_tick", "explosion",
	"nitro_hiss", "hurt", "shield_hit", "shield_refill", "checkpoint", "tier_up", "golden_start",
	"golden_end", "switch", "nitro_clear", "portal", "enemy_hit", "projectile", "stomp", "collapse",
	"game_over", "ambience_wind", "step_1", "step_2", "step_3", "glass_break", "boss_roar", "boss_hit", "boss_down",
]

var _sfx_cache := {}
var _music_cache := {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _music_decks: Array[AudioStreamPlayer] = []
var _active_deck := 0
var _current_music := ""
var _music_tween: Tween
var _voice_player: AudioStreamPlayer
var _music_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("Voice")
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		m.volume_db = -60.0
		add_child(m)
		_music_decks.append(m)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Voice"
	add_child(_voice_player)
	apply_volumes()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func apply_volumes() -> void:
	_set_bus("Music", SaveData.music)
	_set_bus("SFX", SaveData.sfx)
	_set_bus("Voice", SaveData.sfx)


func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	linear = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, linear)))


func _load_sfx(sfx_name: String) -> AudioStream:
	if _sfx_cache.has(sfx_name):
		return _sfx_cache[sfx_name]
	var path := "res://assets/audio/sfx/%s.wav" % sfx_name
	if not ResourceLoader.exists(path):
		push_warning("Missing SFX: " + path)
		return null
	var s: AudioStream = load(path)
	_sfx_cache[sfx_name] = s
	return s


func play_sfx(sfx_name: String, pitch: float = 1.0, vol_db: float = 0.0, pitch_rand: float = 0.0) -> void:
	var s := _load_sfx(sfx_name)
	if s == null:
		return
	var p: AudioStreamPlayer = null
	for i in _sfx_players.size():
		var cand := _sfx_players[(_sfx_next + i) % _sfx_players.size()]
		if not cand.playing:
			p = cand
			_sfx_next = (_sfx_next + i + 1) % _sfx_players.size()
			break
	if p == null:
		p = _sfx_players[_sfx_next]
		_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	p.stream = s
	p.pitch_scale = maxf(0.1, pitch + randf_range(-pitch_rand, pitch_rand))
	p.volume_db = vol_db
	p.play()


func _load_music(music_name: String) -> AudioStream:
	if _music_cache.has(music_name):
		return _music_cache[music_name]
	var path := "res://assets/audio/music/%s.ogg" % music_name
	if not ResourceLoader.exists(path):
		push_warning("Missing music: " + path)
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = music_name != "victory"
	if not _music_cache.has(music_name):
		_music_cache[music_name] = s
	return s


func play_music(music_name: String, fade: float = 0.8) -> void:
	if music_name == _current_music:
		return
	_current_music = music_name
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	var old_idx := _active_deck
	var old_player := _music_decks[old_idx]
	_active_deck = 1 - _active_deck
	var new_player := _music_decks[_active_deck]
	if old_player.playing:
		_music_tween.tween_property(old_player, "volume_db", -45.0, maxf(0.05, fade))
		_music_tween.tween_callback(old_player.stop).set_delay(maxf(0.05, fade))
	if music_name == "":
		new_player.stop()
		return
	var stream := _load_music(music_name)
	if stream == null:
		return
	new_player.stream = stream
	new_player.stream_paused = false
	new_player.volume_db = -40.0
	new_player.play()
	_music_tween.tween_property(new_player, "volume_db", 0.0, maxf(0.05, fade))


func stop_music(fade: float = 0.5) -> void:
	play_music("", fade)


func set_paused(paused: bool) -> void:
	_music_paused = paused
	for d in _music_decks:
		d.stream_paused = paused
	_voice_player.stream_paused = paused


func play_voice(scene: String, index: int, voice_lang: String) -> float:
	var path := "res://assets/audio/vo/vo_%s_%d_%s.ogg" % [scene, index, voice_lang]
	_voice_player.stop()
	if not ResourceLoader.exists(path):
		push_warning("Missing VO: " + path)
		return 0.0
	var s: AudioStream = load(path)
	_voice_player.stream = s
	_voice_player.volume_db = 0.0
	_voice_player.play()
	if s is AudioStreamOggVorbis:
		return s.get_length()
	_return_dummy()
	return 0.0


func _return_dummy() -> void:
	pass


func stop_voice() -> void:
	_voice_player.stop()
