extends SceneTree
## Headless combat checks against the real level.
##   godot --headless --path . --script res://tests/test_combat.gd

var failed := 0


func _initialize() -> void:
	await process_frame
	var level := (load("res://scenes/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await process_frame

	var player = level.get_node("Player")
	var spawn_point: Vector2 = player.global_position
	var enemies := level.get_node("Enemies")
	# Keep the deterministic combat checks free of random late spawns.
	level.get_node("EnemySpawner").enabled = false
	check(enemies.get_child_count() == 9, "level spawns 9 enemies")
	check(player.health == player.max_health, "starts at full health")

	# Freeze the AI so the test controls positions.
	for e in enemies.get_children():
		e.set_physics_process(false)

	var crawler = enemies.get_node("Crawler1")
	crawler.global_position = player.global_position + Vector2(18.0, 0.0)
	for i in 4:
		await physics_frame

	check(player.current_clip() == &"idle", "idle before the swing")
	Input.action_press(&"attack")
	for i in 3:
		await physics_frame
	check(player.current_clip() == &"attack", "attack clip plays")
	Input.action_release(&"attack")
	for i in 20:
		await physics_frame
	check(crawler.hp == crawler.max_hp,
		"first swing is soaked by the crawler's 60 defence")
	check(crawler.defense_left() == crawler.defense_capacity()
		- player.attack_damage, "swing strips defence")

	# second swing finishes it
	crawler.global_position = player.global_position + Vector2(18.0, 0.0)
	Input.action_press(&"attack")
	for i in 4:
		await physics_frame
	Input.action_release(&"attack")
	for i in 90:
		await physics_frame
	check(not is_instance_valid(crawler) or crawler.dead, "second swing kills it")

	# ---- contact damage + i-frames ---------------------------------------
	var biter = enemies.get_node("Crawler2")
	biter.global_position = player.global_position + Vector2(16.0, 0.0)
	biter.set_physics_process(true)
	var defense_before: int = player.defense_left()
	for i in 12:
		await physics_frame
	var after_first: int = player.defense_left()
	check(player.health == player.max_health,
		"200 defence absorbs the first contact hit")
	check(after_first == defense_before - biter.damage,
		"contact strips defence")
	for i in 20:
		await physics_frame
	check(player.defense_left() == after_first,
		"i-frames block a second contact hit")

	# ---- death + respawn --------------------------------------------------
	biter.set_physics_process(false)
	# let the i-frames from the contact test expire first
	await create_timer(1.0, true, false, true).timeout
	player.take_damage(9999, 1.0)
	await create_timer(1.2, true, false, true).timeout
	check(player.health == player.max_health, "respawns with full health")
	check(player.defense_left() == player.defense_capacity(),
		"respawns with full defence")
	check(player.global_position.distance_to(spawn_point) < 1.0,
		"respawns at the spawn point")
	check(player.get_node("Sprite").visible, "sprite comes back")

	# ---- firearm mutant integration --------------------------------------
	var mutant = enemies.get_node("Mutant1")
	mutant.set_physics_process(true)
	player.global_position = mutant.global_position + Vector2(-90.0, 0.0)
	player.velocity = Vector2.ZERO
	await create_timer(1.3, true, false, true).timeout  # clear i-frames
	var glob_seen := false
	for i in 180:
		await physics_frame
		if not glob_seen:
			for n in enemies.get_children():
				if n is AcidGlob:
					glob_seen = true
	check(glob_seen, "mutant fires an acid glob in the level")
	check(player.health < player.max_health
		or player.defense_left() < player.defense_capacity(),
		"acid glob damages the player or their armour")

	# ---- scavenger NPC ----------------------------------------------------
	var npc = level.get_node("Scavenger")
	check(npc != null, "level spawns the scavenger NPC")
	player.global_position = npc.global_position + Vector2(-24.0, 0.0)
	player.velocity = Vector2.ZERO
	for i in 4:
		await physics_frame
	check(player.near_npc(), "player detects the nearby NPC")
	Input.action_press(&"interact")
	for i in 3:
		await physics_frame
	Input.action_release(&"interact")
	check(npc.state_name() == "TALK", "interact puts the NPC into the talk pose")

	print("combat checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)