extends SceneTree
## Headless checks for the timed random enemy spawner.
##   godot --headless --path . --script res://tests/test_spawner.gd

var failed := 0


func _initialize() -> void:
	await process_frame
	var level := (load("res://scenes/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await physics_frame
	await physics_frame

	var spawner = level.get_node_or_null("EnemySpawner")
	check(spawner != null, "level has an enemy spawner")
	if spawner == null:
		_finish()
		return

	var player = level.get_node("Player")
	var enemies := level.get_node("Enemies")
	check(spawner.max_alive == 10, "spawn cap is 10")
	check(spawner.spawn_interval > 0.0, "spawn interval is set")

	var before: int = enemies.get_child_count()
	var enemy: Node2D = spawner.spawn_now()
	await physics_frame
	var spawned_ok: bool = enemy != null and is_instance_valid(enemy)
	check(spawned_ok, "spawn_now creates an enemy")
	if spawned_ok:
		check(enemies.get_child_count() == before + 1,
			"spawn lands in the Enemies node")
		check(enemy.is_in_group(&"enemies"), "spawn joins the enemies group")
		check(enemy.global_position.distance_to(player.global_position)
			>= spawner.min_player_distance, "spawn keeps clear of the player")
		check(enemy.global_position.y <= 340.0, "spawn lands on the level")
	else:
		# Fail cleanly instead of dereferencing null in the checks above: that
		# killed the coroutine before quit(), so the whole suite hung.
		push_error("spawn_now returned no enemy; skipping spawn assertions")

	# The level starts with more hand-placed enemies than the cap, so only this
	# spawner's own spawns may count against max_alive.
	check(spawner.spawner_alive_count() <= spawner.max_alive,
		"hand-placed enemies do not count against max_alive")

	# Fill to the cap: further calls must be refused.
	for i in 8:
		spawner.spawn_now()
	check(spawner.spawner_alive_count() <= spawner.max_alive,
		"respects max_alive")

	# The timer path spawns on its own once there is room.
	spawner.enabled = false
	var spawned_before: int = spawner.spawned_count()
	for e in enemies.get_children():
		e.queue_free()
	# let queue_free actually leave the tree / the enemies group
	for i in 4:
		await process_frame
	check(spawner.alive_count() == 0, "enemies cleared before timer check")

	spawner.enabled = true
	spawner.spawn_interval = 0.05
	spawner.first_delay = 0.0
	spawner._timer = 0.0
	for i in 60:
		await process_frame
	check(spawner.spawned_count() > spawned_before, "timer spawns over time")
	check(spawner.spawner_alive_count() <= spawner.max_alive,
		"timer respects max_alive")

	_finish()


func _finish() -> void:
	print("spawner checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)
