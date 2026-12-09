extends SceneTree
## Focused headless checks for the 穿云鲤 / Cloud Carp mount.
##   godot --headless --path . --script res://tests/test_cloud_carp.gd

class DummyPlayer extends CharacterBody2D:
	var health := 100
	var max_health := 100

	func _ready() -> void:
		add_to_group(&"player")
		collision_layer = 2
		collision_mask = 1


var failed := 0


func _initialize() -> void:
	await process_frame

	var packed := load("res://scenes/cloud_carp.tscn") as PackedScene
	check(packed != null, "carp scene loads")
	if packed == null:
		finish()
		return

	var world := Node2D.new()
	root.add_child(world)
	var player := DummyPlayer.new()
	player.position = Vector2(240, 250)
	world.add_child(player)

	var bounds := Rect2(100, 200, 300, 100)
	var carp = packed.instantiate()
	carp.water_bounds = bounds
	carp.position = Vector2(240, 250)
	world.add_child(carp)
	await process_frame

	check(carp.is_in_group(&"mounts"), "carp joins mounts")
	check(not carp.is_in_group(&"enemies"), "carp is not an enemy")
	check(carp.max_health == 50, "carp HP is 50")
	check(carp.health == 50, "carp starts at full HP")
	check(carp.ride_speed > 0.0, "carp exposes ride_speed")
	check(not carp.has_rider(), "carp starts riderless")

	carp.mount(player)
	check(carp.has_rider(), "mount sets the rider")
	check(carp.is_riding(), "is_riding mirrors has_rider")
	var start: float = carp.global_position.x
	carp.move_rider(1.0, 0.25)
	check(carp.global_position.x > start, "move_rider moves right")

	for i in 60:
		carp.move_rider(1.0, 0.5)
	check(carp.global_position.x <= bounds.end.x + 0.01,
		"carp stops at the right water edge")
	for i in 100:
		carp.move_rider(-1.0, 0.5)
	check(carp.global_position.x >= bounds.position.x - 0.01,
		"carp stops at the left water edge")

	var y_before: float = carp.global_position.y
	carp.jump_rider()
	await process_frame
	await process_frame
	check(carp.global_position.y < y_before, "jump_rider hops upward")
	for i in 70:
		await process_frame
	check(carp.global_position.y >= bounds.position.y
		and carp.global_position.y <= bounds.end.y,
		"carp lands back inside the water")

	carp.dismount()
	check(not carp.has_rider(), "dismount clears the rider")
	carp.queue_free()
	world.queue_free()
	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("cloud carp checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
