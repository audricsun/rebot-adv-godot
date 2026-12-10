extends SceneTree
## Headless check for the shared 雾隐森林 ambient-effect spawner.
##   godot --headless --path . --script res://tests/test_fx_environment.gd

var failed := 0


func _initialize() -> void:
	await process_frame
	var fxlib := root.get_node_or_null("FxLib")
	check(fxlib != null, "FxLib autoload exists")

	var env: Node = (load("res://scripts/wuyin_fx_environment.gd")
		as Script).new()
	root.add_child(env)
	await process_frame
	await process_frame

	check(env.get_child_count() >= 8,
		"forest environment spawns ambient effect nodes")
	if fxlib:
		check(int(fxlib.call(&"loaded_count")) == int(fxlib.call(&"effect_count")),
			"environment load preloads the whole effect library")

	env.queue_free()
	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("fx environment checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
