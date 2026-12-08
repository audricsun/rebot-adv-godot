extends Node
## Central SFX player: pooled AudioStreamPlayers on a dedicated "SFX" bus.
##
## Call `Sfx.play("laser_fire")` from anywhere. Missing streams are ignored so
## the game still runs if an audio file is not imported yet.

const DIR := "res://assets/audio/sfx/"
const NAMES := [
	"ui_move", "ui_confirm", "jump", "swing", "hit", "hurt",
	"enemy_hurt", "enemy_death", "laser_charge", "laser_fire",
	"missile_launch", "explosion", "splash", "glob_fire", "shotgun_fire",
]
const VOICES := 14

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var bus := AudioServer.get_bus_index("SFX")
	if bus == -1:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "SFX")
		AudioServer.set_bus_send(bus, "Master")

	for name: String in NAMES:
		var path := DIR + name + ".wav"
		if ResourceLoader.exists(path):
			_streams[name] = load(path)

	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)


func play(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	var stream: AudioStream = _streams.get(name)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.play()


func has_stream(name: String) -> bool:
	return _streams.has(name)


func stream_count() -> int:
	return _streams.size()


func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()


func set_volume(db: float) -> void:
	var bus := AudioServer.get_bus_index("SFX")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, db)
