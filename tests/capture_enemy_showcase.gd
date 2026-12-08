extends SceneTree
## Capture the mutant at native scale for visual QA:
##   - alert pop (the "!" over the hood)
##   - muzzle flash on the frame after `fired`
##   - acid splash ring on the target
##
## Run with a display (not --headless):
##   godot --path . --script res://tests/capture_enemy_showcase.gd

var _fired := false


class DummyPlayer extends CharacterBody2D:
	var health := 3
	var max_health := 3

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

	func take_damage(amount: int, _from_dir: float) -> void:
		health = maxi(0, health - amount)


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
	ledge.position = Vector2(300, 252)
	ledge.size = Vector2(120, 12)
	ledge.one_way = true
	world.add_child(ledge)

	var player := DummyPlayer.new()
	player.position = Vector2(90, 320)
	world.add_child(player)

	var robot := Sprite2D.new()
	robot.texture = load("res://assets/character/robot/robot-sheet.png")
	robot.region_enabled = true
	robot.region_rect = Rect2(0, 0, 64, 64)
	robot.centered = true
	robot.offset = Vector2(0, -27)
	robot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(robot)

	var mutant := (load("res://scenes/firearm_mutant.tscn") as PackedScene) \
		.instantiate() as FirearmMutant
	mutant.position = Vector2(220, 320)
	mutant.start_facing = -1
	world.add_child(mutant)

	var camera := Camera2D.new()
	camera.position = Vector2(170, 294)
	camera.enabled = true
	world.add_child(camera)

	mutant.fired.connect(_on_fired)

	for i in 10:
		await process_frame
	await _capture("docs/enemy-showcase-alert.png")

	while not _fired:
		await process_frame
	await process_frame
	await process_frame
	await _capture("docs/enemy-showcase-fire.png")

	while get_nodes_in_group(&"acid_splash").is_empty():
		await process_frame
	await process_frame
	await _capture("docs/enemy-showcase-splash.png")

	quit()


func _on_fired(_from: Vector2, _direction: Vector2) -> void:
	_fired = true


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path("res://" + path)
	var err := image.save_png(abs_path)
	print("capture ", path, " ", image.get_size(), " err=", err)
