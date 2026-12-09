extends SceneTree
## Smoke test: let the Tree King AI run in its real arena for several seconds.
##   godot --headless --path . --script res://tests/test_tree_king_playthrough.gd

var failed := 0


func _initialize() -> void:
	await process_frame
	var packed := load("res://scenes/boss_arena_tree_king.tscn") as PackedScene
	check(packed != null, "tree king arena loads for playthrough")
	if packed == null:
		finish()
		return

	var arena = packed.instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var boss = arena.get("boss")
	check(boss != null, "arena spawned the boss")

	Input.action_press(&"move_right")
	var jump_hold := 0
	for f in 420:
		await physics_frame
		if f % 64 == 12 and jump_hold == 0:
			Input.action_press(&"jump")
			jump_hold = 6
		elif jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release(&"jump")
	Input.action_release(&"move_right")
	Input.action_release(&"jump")

	if boss != null:
		var casts := int(boss.get(&"lightwave_count")) \
			+ int(boss.get(&"claw_count")) \
			+ int(boss.get(&"bomb_count")) \
			+ int(boss.get(&"root_count")) \
			+ int(boss.get(&"black_claw_count"))
		check(casts > 0, "boss AI casts at least one skill")
		check(not bool(boss.get(&"dead")) or bool(arena.get(&"_defeated")),
			"boss death is handled by the arena")

	arena.queue_free()
	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("tree king playthrough checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
