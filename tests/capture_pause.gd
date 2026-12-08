extends SceneTree
## Temporary capture: freeze the level and show the pause menu.
func _initialize() -> void:
	var level := (load("res://scenes/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	level.get_node("PauseMenu").open()
	await create_timer(0.35, true, false, true).timeout
	quit()
