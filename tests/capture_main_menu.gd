extends SceneTree
## Refresh docs/main-menu.png after the menu changes.
##   godot --path . --script res://tests/capture_main_menu.gd
## (requires a display, not --headless)

func _initialize() -> void:
	await process_frame
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path("res://docs/main-menu.png")
	var err := image.save_png(abs_path)
	print("capture docs/main-menu.png ", image.get_size(), " err=", err)
	quit()
