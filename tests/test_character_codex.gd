extends SceneTree
## Headless checks for the character codex scene and its skill previews.
##   godot --headless --path . --script res://tests/test_character_codex.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	var packed := load("res://scenes/character_codex.tscn") as PackedScene
	check(packed != null, "character codex scene loads")
	if packed == null:
		finish()
		return

	var codex = packed.instantiate()
	root.add_child(codex)
	await process_frame
	await process_frame

	var stats := root.get_node_or_null("CharacterStats")
	var ids: Array = stats.call(&"ids") if stats else []
	check(int(codex.call(&"character_count")) == ids.size(),
		"codex lists every character row (%d)" % ids.size())
	var fxlib := root.get_node_or_null("FxLib")
	check(fxlib != null and int(fxlib.call(&"loaded_count")) > 0,
		"effect library is available")

	codex.call(&"select_character", "tree_king")
	await process_frame
	check(codex.call(&"selected_character") == "tree_king",
		"tree king can be selected")
	check(int(codex.call(&"skill_count")) >= 5,
		"tree king lists its five skills")
	codex.call(&"preview_skill", 0)
	await process_frame
	check(String(codex.call(&"last_effect_id")) == "arcane/arcane-beam",
		"light wave preview uses the arcane beam effect")

	codex.call(&"select_character", "skeleton")
	await process_frame
	check(bool(codex.call(&"rig_preview_active")),
		"skeleton preview uses the bone rig")
	codex.call(&"select_character", "player")
	await process_frame
	check(int(codex.call(&"skill_count")) >= 7,
		"player lists melee, skills, dash, overload and grenade")
	codex.call(&"preview_skill", 4)
	await process_frame
	check(String(codex.call(&"last_effect_id")) == "lightning/charge-up",
		"overload preview starts with Charge Up")
	await create_timer(0.9).timeout
	check(String(codex.call(&"last_effect_id")) == "lightning/thunderclap",
		"overload preview follows with Thunderclap")

	codex.call(&"select_character", "creation_stone")
	await process_frame
	check(int(codex.call(&"skill_count")) >= 2,
		"creation stone has fruit and heal previews")
	codex.call(&"preview_skill", 1)
	await process_frame
	check(String(codex.call(&"last_effect_id")) == "holy/heal",
		"creation stone heal preview uses holy heal")

	for id: String in ids:
		codex.call(&"select_character", id)
		await process_frame
		check(int(codex.call(&"skill_count")) > 0,
			"%s has a clickable skill" % id)

	codex.queue_free()
	await process_frame

	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	var codex_button := menu.get_node_or_null("Buttons/CodexButton") as Button
	check(codex_button != null, "main menu has a character codex button")
	check(codex_button != null
		and not codex_button.pressed.get_connections().is_empty(),
		"character codex button is wired")
	menu.queue_free()
	await process_frame

	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("character codex checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
