extends SceneTree
## Capture the scavenger's greeting and talk poses at native scale:
##   godot --path . --script res://tests/capture_npc_showcase.gd
## (requires a display, not --headless)

class DummyPlayer extends CharacterBody2D:
	func _ready() -> void:
		add_to_group(&"player")
		collision_layer = 2
		collision_mask = 1
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(16, 39)
		col.shape = shape
		col.position = Vector2(0, -19.5)
		add_child(col)


func _initialize() -> void:
	var world := Node2D.new()
	root.add_child(world)

	var backdrop := Sprite2D.new()
	backdrop.texture = load("res://assets/environment/backdrop_level01.png")
	backdrop.centered = true
	backdrop.position = Vector2(480, 180)
	backdrop.z_index = -10
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(backdrop)

	var ground := (load("res://scenes/platform.tscn") as PackedScene) \
		.instantiate() as LevelPlatform
	ground.position = Vector2(0, 320)
	ground.size = Vector2(960, 40)
	world.add_child(ground)

	var ledge := (load("res://scenes/platform.tscn") as PackedScene) \
		.instantiate() as LevelPlatform
	ledge.position = Vector2(250, 258)
	ledge.size = Vector2(110, 12)
	ledge.one_way = true
	world.add_child(ledge)

	var player := DummyPlayer.new()
	player.position = Vector2(110, 320)
	world.add_child(player)

	var robot := Sprite2D.new()
	robot.texture = load("res://assets/character/robot/robot-sheet.png")
	robot.region_enabled = true
	robot.region_rect = Rect2(0, 0, 64, 64)
	robot.centered = true
	robot.offset = Vector2(0, -27)
	robot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(robot)

	var npc := (load("res://scenes/scavenger.tscn") as PackedScene) \
		.instantiate() as ScavengerNPC
	npc.position = Vector2(145, 320)
	world.add_child(npc)

	var camera := Camera2D.new()
	camera.position = Vector2(175, 294)
	camera.enabled = true
	world.add_child(camera)

	# inside greet_range: the wave starts on the first physics frame
	for i in 12:
		await process_frame
	await _capture("docs/npc-showcase-wave.png")

	npc.interact(player)
	for i in 8:
		await process_frame
	await _capture("docs/npc-showcase-talk.png")

	quit()


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path("res://" + path)
	var err := image.save_png(abs_path)
	print("capture ", path, " ", image.get_size(), " err=", err)
