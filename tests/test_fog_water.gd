extends SceneTree
## Headless checks for the forest fog layer and water volume.
##   godot --headless --path . --script res://tests/test_fog_water.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	var fog: Node = (load("res://scripts/fog_layer.gd") as Script).new()
	root.add_child(fog)
	await process_frame
	check(fog.get_child_count() > 0, "fog creates an overlay")
	check(fog.get(&"max_alpha") != null, "fog has a configured peak")
	fog.force_alpha(0.12)
	check(is_equal_approx(float(fog.get(&"fog_alpha")), 0.12),
		"fog alpha can be set for testing")
	fog.queue_free()

	var water: Node = (load("res://scripts/water_zone.gd") as Script).new()
	water.set(&"size", Vector2(320, 74))
	root.add_child(water)
	await process_frame
	check(water.is_in_group(&"water"), "water volume joins the water group")
	check(water.get_child_count() > 0, "water volume builds its collision shape")
	check(bool(water.call(&"contains_point", Vector2(10, 10))),
		"point inside water is wet")
	check(not bool(water.call(&"contains_point", Vector2(400, 10))),
		"point outside water is dry")
	water.queue_free()

	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("fog/water checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
