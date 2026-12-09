extends SceneTree
## End-to-end headless proof that 雾隐森林 is completable on foot.
##   godot --headless --path . --script res://tests/test_wuyin_completion.gd
##
## A dumb bot holds move_right, jumps periodically and jumps whenever it stops
## making horizontal progress. The hero is kept invulnerable so enemies cannot
## end the run, and the bot never mounts the Cloud Carp: the level geometry must
## carry it from spawn to the Tree King door.

const LEVEL_PATH := "res://scenes/level_wuyin_forest.tscn"
const MAX_FRAMES := 2400
const GOAL_X := 2280.0
const START_X := 60.0
const WATER_RIGHT := 1520.0

var failed := 0


func _initialize() -> void:
	await process_frame

	var packed := load(LEVEL_PATH) as PackedScene
	check(packed != null, "level loads for the completion run")
	if packed == null:
		finish()
		return

	var level = packed.instantiate()
	root.add_child(level)
	await physics_frame
	await physics_frame

	var player := level.get_node_or_null("Player") as CharacterBody2D
	check(player != null, "completion run has a player")
	if player == null:
		level.queue_free()
		finish()
		return

	var door := level.get_node_or_null("BossDoor") as Node2D
	check(door != null, "completion run has a boss door")
	var door_x := door.global_position.x if door != null else 2330.0

	# The hero cannot be killed for the duration of the traversal proof. Enemy
	# AI, projectiles and FX still tick normally.
	player.set("_invuln", 999999.0)

	check(level.get_node_or_null("Platforms/WaterBridge") != null,
		"the water gap has a walkable bridge")
	check(level.get_node_or_null("CloudCarp") != null,
		"the cloud carp is still in the level")
	check(level.get_node_or_null("CreationStone") != null,
		"the creation stone is still in the level")
	check(player.global_position.x <= START_X + 40.0,
		"the hero starts at the left edge")

	Input.action_press(&"move_right")
	Input.action_release(&"jump")

	var max_x := player.global_position.x
	var last_progress_x := max_x
	var stalled := 0
	var jump_hold := 0

	for f in MAX_FRAMES:
		await physics_frame

		if not is_instance_valid(player):
			break
		player.set("_invuln", 999999.0)

		var x := player.global_position.x
		max_x = maxf(max_x, x)
		if x > last_progress_x + 0.4:
			last_progress_x = x
			stalled = 0
		else:
			stalled += 1

		# Jump on a steady cadence, and immediately when the hero gets stuck.
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release(&"jump")
		elif f % 42 == 0 or stalled >= 10:
			Input.action_press(&"jump")
			jump_hold = 7

		if x >= GOAL_X:
			break

	Input.action_release(&"move_right")
	Input.action_release(&"jump")
	await physics_frame

	check(is_instance_valid(player), "the hero survives the completion run")
	if player != null:
		check(player.is_inside_tree(), "the hero is still in the scene tree")
		check(not bool(player.get("_dead")), "the hero did not die")
		check(int(player.get("health")) > 0, "the hero still has health")
		check(max_x > WATER_RIGHT,
			"the hero crossed the water without the carp (x=%.1f)" % max_x)
		check(max_x >= GOAL_X or absf(max_x - door_x) <= 60.0,
			"the hero reached the boss door on foot (x=%.1f, goal %.1f)"
			% [max_x, GOAL_X])

	check(door != null and load(String(door.get(&"target_scene"))) != null,
		"the boss door target scene loads")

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
	print("wuyin completion checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
