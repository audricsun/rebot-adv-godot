extends SceneTree
## Headless checks for the 雾隐森林 level, menu entry and placeholder flow.
##   godot --headless --path . --script res://tests/test_wuyin_forest.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	check(InputMap.has_action(&"mount"), "I-key mount action exists")

	# --- level ------------------------------------------------------------
	var packed := load("res://scenes/level_wuyin_forest.tscn") as PackedScene
	check(packed != null, "level_wuyin_forest loads")
	if packed != null:
		var level = packed.instantiate()
		root.add_child(level)
		await physics_frame
		await physics_frame

		var player := level.get_node_or_null("Player")
		check(player != null, "level has the hero")
		check(player != null and player.is_in_group(&"player"),
			"hero is in the player group")

		var enemies := level.get_node_or_null("Enemies")
		check(enemies != null, "level has an Enemies node")
		var ids := {}
		if enemies:
			for child in enemies.get_children():
				var id := String(child.get(&"character_id"))
				if not id.is_empty():
					ids[id] = true
		for id in ["skeleton", "minotaur", "zeus_guard_spear",
				"zeus_guard_blade", "mist_treant", "mutant_archer"]:
			check(ids.has(id), "level includes %s" % id)
		check(level.get_node_or_null("CloudCarp") != null,
			"level includes the cloud carp")
		check(level.get_node_or_null("CreationStone") != null,
			"level includes the creation stone")

		# --- ambient environment art -------------------------------------
		var envfx := level.get_node_or_null("EnvironmentFX")
		check(envfx != null, "level has the ambient EnvironmentFX node")
		check(envfx != null and envfx.get_script() != null
			and String(envfx.get_script().resource_path)
			.ends_with("scripts/wuyin_fx_environment.gd"),
			"EnvironmentFX uses the shared ambient script")
		var fxlib := root.get_node_or_null("FxLib")
		check(fxlib != null, "FxLib autoload is reachable from the level")
		if fxlib != null:
			check(int(fxlib.call(&"loaded_count"))
				== int(fxlib.call(&"effect_count")),
				"loading the level preloads the whole effect library")

		# --- traversable route --------------------------------------------
		var bridge := level.get_node_or_null("Platforms/WaterBridge") as Node2D
		check(bridge != null, "level has a walkable bridge across the water")
		if bridge != null:
			var span: Vector2 = bridge.get("size")
			check(bridge.position.x <= 1200.0
				and bridge.position.x + span.x >= 1520.0,
				"the bridge spans the whole water gap")

		var stone := level.get_node_or_null("CreationStone") as Node2D
		var perch := level.get_node_or_null("Platforms/StonePerchLedge") as Node2D
		check(perch != null, "level has a ledge beside the creation stone")
		check(stone != null and perch != null
			and absf((stone.position.y - 110.0) - perch.position.y) <= 4.0,
			"the stone grass perch lines up with the side ledge")
		check(stone != null and stone.position.y < 281.0,
			"the creation stone clears head height on the walking route")

		var water := get_first_in_group(level, &"water")
		check(water != null, "level has a water volume")

		var fog := level.get_node_or_null("Fog")
		check(fog != null, "level has a fog layer")
		check(level.get_node_or_null("HUD/PlayerHUD") != null,
			"forest HUD includes the booster/ammo panel")
		check(fog != null and fog.get(&"max_alpha") != null,
			"fog layer is configured")

		var door := level.get_node_or_null("BossDoor")
		check(door != null, "level has a boss door")
		check(door != null and String(door.get(&"target_scene"))
			.ends_with("boss_arena_tree_king.tscn"),
			"boss door points at the Tree King arena")
		check(door != null and load(String(door.get(&"target_scene"))) != null,
			"boss door target scene loads")

		var camera := level.get_node_or_null("Camera2D") as Camera2D
		check(camera != null, "level camera exists")
		if camera:
			check(camera.limit_right == 2400, "camera spans the forest")
			check(camera.limit_bottom == 360, "camera is height-limited")

		level.queue_free()
		await process_frame

	# --- menu entry -------------------------------------------------------
	var menu_packed := load("res://scenes/main_menu.tscn") as PackedScene
	check(menu_packed != null, "main menu loads")
	if menu_packed:
		var menu = menu_packed.instantiate()
		root.add_child(menu)
		await process_frame
		check(menu.get_node_or_null("Buttons/WuyinButton") != null,
			"menu has a 雾隐森林 button")
		menu.queue_free()
		await process_frame

	# --- next-map placeholder ---------------------------------------------
	check(load("res://scenes/level_next_placeholder.tscn") != null,
		"next-map placeholder loads")

	finish()


func get_first_in_group(node: Node, group: StringName) -> Node:
	if node.is_in_group(group):
		return node
	for child in node.get_children():
		var found := get_first_in_group(child, group)
		if found != null:
			return found
	return null


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("wuyin forest checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
