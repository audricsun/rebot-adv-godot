extends SceneTree
## Render the skeleton bone-rig in its four states for visual QA.
##
## Run with a display (not --headless):
##   godot --path . --script res://tests/capture_skeleton_rig.gd
##
## Writes /tmp/rig/<state>.png (320x180) for each animation.

const RIG := "res://scenes/rig/skeleton_rig.tscn"
const STATES := {"rest": 0.0, "idle": 1.2, "run": 0.35, "attack": 0.45, "death": 1.0}

var _player: AnimationPlayer


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/rig")

	var rig := (load(RIG) as PackedScene).instantiate() as Node2D
	rig.position = Vector2(150, 112)
	root.add_child(rig)
	_player = rig.get_node("AnimationPlayer") as AnimationPlayer

	await process_frame
	await _capture("rest")

	for state in ["idle", "run", "attack", "death"]:
		_player.play(state)
		await process_frame
		_player.seek(STATES[state], true)
		await process_frame
		await process_frame
		await _capture(state)

	quit()


func _capture(state: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "/tmp/rig/%s.png" % state
	var err := image.save_png(path)
	print("capture ", path, " ", image.get_size(), " err=", err)
