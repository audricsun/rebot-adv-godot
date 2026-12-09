extends SceneTree
## Headless checks for the Fx autoload: full library preload, warming and play.
##   godot --headless --path . --script res://tests/test_fx_library.gd

var failed := 0


func _initialize() -> void:
	await process_frame
	var fx := root.get_node_or_null("FxLib")
	check(fx != null, "FxLib autoload exists")
	if fx == null:
		finish()
		return

	var loaded: int = fx.call(&"preload_all")
	check(loaded == fx.call(&"effect_count"),
		"all %d effect scripts are loaded" % fx.call(&"effect_count"))
	check(bool(fx.call(&"has_effect", "spawn/respawn-beam")),
		"respawn beam is available")
	check(bool(fx.call(&"has_effect", "lightning/charge-up")),
		"charge up is available")
	check(bool(fx.call(&"has_effect", "lightning/thunderclap")),
		"thunderclap is available")
	check(bool(fx.call(&"has_effect", "explosions/grenade")),
		"grenade is available")

	check(bool(fx.call(&"warm_effect", "melee/sword-slash", false)),
		"short combat effect can be warmed")
	check(int(fx.call(&"warmed_count")) > 0, "warm cache is populated")

	var one: Node = fx.call(&"play", "spawn/respawn-beam", Vector2(32, 32), root)
	check(one != null, "one-shot effect instantiates")
	if one:
		check(String(one.get(&"effect")) == "spawn/respawn-beam",
			"one-shot uses the requested effect")
		one.queue_free()

	var ambient: Node = fx.call(&"loop_effect", "weather/fog", Vector2(64, 64), root)
	check(ambient != null, "loop effect instantiates")
	if ambient:
		check(not bool(ambient.get(&"free_when_done")),
			"loop effect is persistent")
		ambient.queue_free()

	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("fx library checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
