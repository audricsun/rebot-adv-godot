extends SceneTree
## Visual QA capture for the Wuyin art pass. Requires a display.
##   godot --path . --script res://tests/capture_wuyin_art.gd

func _initialize() -> void:
	await process_frame
	await _capture("res://scenes/character_codex.tscn", "/tmp/wuyin-codex.png", 24)
	await _capture("res://scenes/level_wuyin_forest.tscn", "/tmp/wuyin-level.png", 36)
	quit()


func _capture(scene_path: String, out_path: String, frames: int) -> void:
	var node := (load(scene_path) as PackedScene).instantiate()
	root.add_child(node)
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	print("capture ", out_path, " ", image.get_size(), " err=", err)
	node.queue_free()
	for i in 3:
		await process_frame
