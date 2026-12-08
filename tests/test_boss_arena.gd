extends SceneTree
## Headless checks for the sealed boss arena, locked camera and boss HUD.
##   godot --headless --path . --script res://tests/test_boss_arena.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	check(load("res://scenes/boss_arena.tscn") != null, "base arena loads")
	await _check_arena("res://scenes/boss_arena_dragon.tscn",
		"CorrosiveDragon", "corrosive_dragon")
	await _check_arena("res://scenes/boss_arena_lord.tscn",
		"BindingLord", "binding_lord")

	finish()


func _check_arena(path: String, boss_name: String, boss_id: String) -> void:
	var packed := load(path) as PackedScene
	check(packed != null, "%s loads" % path.get_file())
	if packed == null:
		return

	var arena = packed.instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame

	check(arena.get_node_or_null("Player") != null, "arena has the hero")
	check(arena.get_node_or_null("PauseMenu") != null, "arena has the pause menu")
	var slot := arena.get_node_or_null("BossSlot") as Node2D
	check(slot != null, "arena has a boss slot")
	var boss = slot.get_child(0) if slot and slot.get_child_count() > 0 else null
	check(boss != null, "arena instantiates the boss")
	if boss == null:
		arena.queue_free()
		return
	check(boss.name == boss_name, "arena uses %s" % boss_name)
	check(boss.is_in_group(&"bosses"), "boss is in the bosses group")
	check(String(boss.get("character_id")) == boss_id,
		"boss uses sheet row %s" % boss_id)
	check(boss.global_position.distance_to(slot.global_position) < 1.0,
		"boss spawns on the boss slot")

	var camera := arena.get_node_or_null("Camera2D") as Camera2D
	check(camera != null, "arena camera exists")
	if camera:
		check(camera.enabled, "arena camera is active")
		check(camera.limit_right == 448 and camera.limit_bottom == 252,
			"arena camera is locked to the one-screen room")

	var boss_hp := arena.get_node_or_null("HUD/BossHP")
	check(boss_hp != null, "boss HUD exists")
	check(boss_hp != null and boss_hp.get("_boss") == boss,
		"boss HUD is bound to the boss")
	var health := arena.get_node_or_null("HUD/Health")
	check(health != null, "player health/defence HUD exists")
	var victory := arena.get_node_or_null("HUD/Victory") as Label
	check(victory != null and not victory.visible, "victory banner starts hidden")

	check(arena.get_node_or_null("Platforms/LeftWall") != null,
		"arena has a left wall")
	check(arena.get_node_or_null("Platforms/RightWall") != null,
		"arena has a right wall")

	boss.take_damage(999999, 1.0)
	await physics_frame
	await physics_frame
	check(bool(arena.get("_defeated")), "killing the boss ends the fight")
	check(victory != null and victory.visible, "victory banner appears")

	arena.queue_free()
	for i in 3:
		await process_frame


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("boss arena checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
