extends SceneTree
## Smoke test: run the 雾隐森林 level for a few hundred physics frames with a
## dumb bot so enemy AI, projectiles, fog and HUD tick together.
##   godot --headless --path . --script res://tests/test_wuyin_playthrough.gd

var failed := 0


func _initialize() -> void:
	await process_frame
	var packed := load("res://scenes/level_wuyin_forest.tscn") as PackedScene
	check(packed != null, "level loads for playthrough")
	if packed == null:
		finish()
		return

	var level = packed.instantiate()
	root.add_child(level)
	await process_frame
	var player := level.get_node_or_null("Player") as CharacterBody2D
	check(player != null, "playthrough has a player")
	if player == null:
		level.queue_free()
		finish()
		return

	Input.action_press(&"move_right")
	var jump_hold := 0
	for f in 420:
		await physics_frame
		if f % 70 == 20 and jump_hold == 0:
			Input.action_press(&"jump")
			jump_hold = 6
		elif jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release(&"jump")
		if f % 18 == 0:
			Input.action_press(&"attack")
		elif f % 18 == 4:
			Input.action_release(&"attack")
	Input.action_release(&"move_right")
	Input.action_release(&"jump")
	Input.action_release(&"attack")

	check(is_instance_valid(player), "player survives the smoke run")
	check(player.is_inside_tree(), "player is still in the scene tree")
	check(level.get_node_or_null("BossDoor") != null,
		"boss door still exists after the run")

	level.queue_free()
	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("wuyin playthrough checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
