extends Node
## Looping ambient track on its own Music bus. Survives scene changes and pause.

const TRACK_PATH := "res://assets/audio/music/ambient_loop.wav"

var _player: AudioStreamPlayer
var _stream: AudioStreamWAV


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var bus := AudioServer.get_bus_index("Music")
	if bus == -1:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "Music")
		AudioServer.set_bus_send(bus, "Master")

	_stream = load(TRACK_PATH) as AudioStreamWAV
	if _stream == null:
		push_warning("Music track is missing or not imported: " + TRACK_PATH)
		return

	_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_stream.loop_begin = 0
	_stream.loop_end = int(_stream.get_length() * _stream.mix_rate)

	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.stream = _stream
	add_child(_player)
	_player.play()


func set_volume(db: float) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, db)


func is_playing() -> bool:
	return _player != null and _player.playing


func track_length() -> float:
	return _stream.get_length() if _stream else 0.0


func _exit_tree() -> void:
	if _player:
		_player.stop()
		_player.stream = null
	_stream = null
