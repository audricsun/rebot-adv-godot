extends SceneTree
## Headless checks for the title screen: wiring, focus and scene transition.
##   godot --headless --path . --script res://tests/test_menu.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	check(ProjectSettings.get_setting("display/window/size/viewport_width") == 448,
		"game canvas is 448 px wide")
	check(ProjectSettings.get_setting("display/window/size/viewport_height") == 252,
		"game canvas is 252 px tall")
	check(root.get_node_or_null("DisplayFit") != null,
		"DisplayFit autoload exists")

	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	check(packed != null, "menu scene loads")
	if packed == null:
		finish()
		return

	var menu := packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame

	var start := menu.get_node_or_null("Buttons/StartButton") as Button
	var playground := menu.get_node_or_null("Buttons/PlaygroundButton") as Button
	var dragon := menu.get_node_or_null("Buttons/DragonButton") as Button
	var lord := menu.get_node_or_null("Buttons/LordButton") as Button
	var quit := menu.get_node_or_null("Buttons/QuitButton") as Button
	var title := menu.get_node_or_null("Title") as Label

	check(start != null, "start button exists")
	check(quit != null, "quit button exists")
	check(playground != null, "playground button exists")
	check(dragon != null, "dragon boss button exists")
	check(lord != null, "lord boss button exists")
	check(start != null and start.text.to_upper().contains("START"),
		"start button says START")
	check(quit != null and quit.text.to_upper().contains("QUIT"),
		"quit button says QUIT")
	check(start != null and start.has_focus(), "start button starts focused")
	check(start != null and not start.pressed.get_connections().is_empty(),
		"start button is wired")
	check(quit != null and not quit.pressed.get_connections().is_empty(),
		"quit button is wired")
	check(playground != null and not playground.pressed.get_connections().is_empty(),
		"playground button is wired")
	check(dragon != null and not dragon.pressed.get_connections().is_empty(),
		"dragon boss button is wired")
	check(lord != null and not lord.pressed.get_connections().is_empty(),
		"lord boss button is wired")
	check(title != null and title.text.to_upper().contains("ROBOT"),
		"title says Robot Adventure")
	check(ProjectSettings.get_setting("application/run/main_scene")
		== "res://scenes/main_menu.tscn", "menu is the main scene")

	# WASD moves focus and J confirms
	send_key(menu, KEY_S)
	check(playground != null and playground.has_focus(), "S moves focus down")
	send_key(menu, KEY_S)
	check(dragon != null and dragon.has_focus(), "S again moves focus down")
	send_key(menu, KEY_W)
	check(playground != null and playground.has_focus(), "W moves focus up")
	send_key(menu, KEY_A)
	check(start != null and start.has_focus(), "A moves focus up")
	send_key(menu, KEY_D)
	check(playground != null and playground.has_focus(), "D moves focus down")
	send_key(menu, KEY_W)
	check(start != null and start.has_focus(), "W wraps back to start")

	# J confirms the focused button and loads the level
	if start:
		send_key(menu, KEY_J)
	for i in 4:
		await process_frame
	check(current_scene != null and current_scene.name == "Level01",
		"START loads level_01")

	finish()


func send_key(menu: Node, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	menu._unhandled_input(event)


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("menu checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
