extends Node
## Persisted Music/SFX bus levels (dB), applied on startup.

const PATH := "user://audio.cfg"

var music_db := -12.0
var sfx_db := 0.0


func _ready() -> void:
	_load()
	apply()


func apply() -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.set_volume(music_db)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.set_volume(sfx_db)


func set_music_db(db: float) -> void:
	music_db = clampf(db, -40.0, 0.0)
	var music := get_node_or_null("/root/Music")
	if music:
		music.set_volume(music_db)
	_save()


func set_sfx_db(db: float) -> void:
	sfx_db = clampf(db, -40.0, 0.0)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.set_volume(sfx_db)
	_save()


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	music_db = float(cfg.get_value("audio", "music_db", music_db))
	sfx_db = float(cfg.get_value("audio", "sfx_db", sfx_db))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_db", music_db)
	cfg.set_value("audio", "sfx_db", sfx_db)
	cfg.save(PATH)
