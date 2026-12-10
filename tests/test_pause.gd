extends SceneTree
## Headless checks for the pause menu, audio buses and settings.
##   godot --headless --path . --script res://tests/test_pause.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	var music := root.get_node_or_null("Music")
	var settings := root.get_node_or_null("AudioSettings")
	check(music != null, "Music autoload exists")
	check(settings != null, "AudioSettings autoload exists")
	if music:
		check(music.is_playing(), "ambient music is playing")
		check(music.track_length() > 20.0, "music loop is loaded")

	var level := (load("res://scenes/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await process_frame

	var pause = level.get_node_or_null("PauseMenu")
	check(pause != null, "pause menu is instanced in the level")
	if pause == null:
		finish()
		return
	check(not pause.visible, "pause menu starts hidden")

	pause.open()
	await process_frame
	check(pause.visible, "open() shows the menu")
	check(paused, "open() freezes the tree")
	var resume := pause.get_node_or_null("Root/Buttons/ResumeButton") as Button
	check(resume != null and resume.has_focus(), "resume button starts focused")

	var slider := pause.get_node_or_null("Root/MusicSlider") as HSlider
	check(slider != null, "music slider exists")
	if slider:
		slider.value = -20.0
		await process_frame
		var bus := AudioServer.get_bus_index("Music")
		check(bus >= 0 and absf(AudioServer.get_bus_volume_db(bus) + 20.0) < 0.6,
			"music slider sets the Music bus")
		check(absf(settings.music_db + 20.0) < 0.6, "music level is persisted")

	pause.resume()
	await process_frame
	check(not pause.visible, "resume() hides the menu")
	check(not paused, "resume() unfreezes the tree")

	if settings:
		settings.set_music_db(-12.0)

	var hud := level.get_node_or_null("HUD")
	check(hud != null and hud.get_node_or_null("PlayerHUD") != null,
		"player booster/ammo HUD exists")
	check(hud != null and hud.get_node_or_null("FPS") != null,
		"FPS indicator exists")
	var player = level.get_node_or_null("Player")
	check(player != null and player.has_method(&"shotgun_cooldown_left"),
		"player exposes shotgun cooldown")
	check(player != null and player.has_method(&"booster_fuel_ratio"),
		"player exposes booster fuel")

	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("pause checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
