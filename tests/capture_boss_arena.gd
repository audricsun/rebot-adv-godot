extends SceneTree
## Capture both sealed boss arenas for visual QA.
##   godot --path . --script res://tests/capture_boss_arena.gd
## (requires a display, not --headless)

func _initialize() -> void:
	await process_frame
	await _capture("res://scenes/boss_arena_dragon.tscn",
		"docs/boss-arena-dragon.png")
	await _capture("res://scenes/boss_arena_lord.tscn",
		"docs/boss-arena-lord.png")
	quit()


func _capture(scene_path: String, out_path: String) -> void:
	var arena := (load(scene_path) as PackedScene).instantiate()
	root.add_child(arena)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path("res://" + out_path)
	var err := image.save_png(abs_path)
	print("capture ", out_path, " ", image.get_size(), " err=", err)
	arena.queue_free()
	for i in 3:
		await process_frame
