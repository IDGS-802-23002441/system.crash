extends Node
## Reproductor global de música y efectos. Los assets son loops sintetizados
## en Python y viven en res://audio.

const MUSIC_DIR := "res://audio/music/"
const SFX_DIR := "res://audio/sfx/"
const AMBIENCE_DIR := "res://audio/ambience/"
const SFX_VOICES := 8

var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _current_ambience: String = ""
var _sfx: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _current_music: String = ""
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_sfx_bus()
	_music = AudioStreamPlayer.new()
	_music.volume_db = -10.0
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	_ambience.volume_db = -24.0
	add_child(_ambience)
	for i in SFX_VOICES:
		var player := AudioStreamPlayer.new()
		player.volume_db = -8.0
		player.bus = "SFX"
		add_child(player)
		_sfx.append(player)


func _setup_sfx_bus() -> void:
	var idx := AudioServer.get_bus_index("SFX")
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
		var eq := AudioEffectEQ.new()
		eq.set_band_gain_db(0, 3.5)
		eq.set_band_gain_db(1, 4.5)
		eq.set_band_gain_db(2, 2.5)
		eq.set_band_gain_db(3, 0.0)
		eq.set_band_gain_db(4, -0.5)
		eq.set_band_gain_db(5, -1.5)
		AudioServer.add_bus_effect(idx, eq)


func _exit_tree() -> void:
	if _music != null:
		_music.stop()
		_music.stream = null
	if _ambience != null:
		_ambience.stop()
		_ambience.stream = null
	for player in _sfx:
		player.stop()
		player.stream = null
	_cache.clear()


func play_music(name: String, volume_db: float = -10.0) -> void:
	if name == _current_music:
		return
	_current_music = name
	var path := MUSIC_DIR + name + ".ogg"
	if not ResourceLoader.exists(path):
		_music.stop()
		return
	var stream: AudioStream = _cache.get(path)
	if stream == null:
		stream = load(path)
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		_cache[path] = stream
	_music.stream = stream
	_music.volume_db = volume_db
	_music.play()


func stop_music() -> void:
	_current_music = ""
	_music.stop()


func play_ambience(name: String, volume_db: float = -24.0) -> void:
	if name == _current_ambience:
		return
	_current_ambience = name
	var path := AMBIENCE_DIR + name + ".ogg"
	if not ResourceLoader.exists(path):
		_ambience.stop()
		return
	var stream: AudioStream = _cache.get(path)
	if stream == null:
		stream = load(path)
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		_cache[path] = stream
	_ambience.stream = stream
	_ambience.volume_db = volume_db
	_ambience.play()


func stop_ambience() -> void:
	_current_ambience = ""
	_ambience.stop()


func sfx(name: String, pitch: float = 1.0, volume_db: float = -8.0) -> void:
	var path := SFX_DIR + name + ".ogg"
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = _cache.get(path)
	if stream == null:
		stream = load(path)
		_cache[path] = stream
	var player: AudioStreamPlayer = _sfx[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch, 0.55, 1.8)
	player.volume_db = volume_db
	player.play()
