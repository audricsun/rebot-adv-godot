extends SceneTree
## Headless checks for the FX playground scene.
##   godot --headless --path . --script res://tests/test_playground.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	var registry = load("res://addons/pixelfx/fx/registry.gd")
	check(registry != null and registry.ids().size() >= 200,
		"effect registry exposes the library")

	var packed := load("res://scenes/fx_playground.tscn") as PackedScene
	check(packed != null, "playground scene loads")
	if packed == null:
		finish()
		return

	var pg := packed.instantiate()
	root.add_child(pg)
	await process_frame

	var fx = pg.get_node_or_null("Fx")
	check(fx is PixelFx2D, "preview node is a PixelFx2D")
	var cat := pg.get_node_or_null("Panel/Row1/Category") as OptionButton
	var eff := pg.get_node_or_null("Panel/Row1/Effect") as OptionButton
	var palette := pg.get_node_or_null("Panel/Row1/Palette") as OptionButton
	check(cat != null and cat.item_count >= 20, "categories populated")
	check(eff != null and eff.item_count > 0, "effects populated")
	check(palette != null and palette.item_count > 10, "palette presets populated")
	var speed := pg.get_node_or_null("Panel/Row2/Speed") as OptionButton
	check(speed != null and speed.item_count == 5, "speed presets populated")
	check(pg.get_node_or_null("Panel/Row2/Back") != null, "back button exists")
	check(pg.get_node_or_null("FPS") != null, "FPS indicator exists")

	pg.play_effect("ice/frost-nova")
	await process_frame
	check(fx.effect == "ice/frost-nova", "play_effect switches the effect")
	var first: String = fx.effect
	pg.next_effect()
	check(fx.effect != first, "next_effect advances")
	pg.play_effect("fire/fireball")
	check(fx.effect == "fire/fireball", "can jump back to fireball")

	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("playground checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
