extends SceneTree
## Checks the three custom attack effects authored on top of pixelfx.
##   godot --headless --path . --script res://tests/test_custom_fx.gd

const Px := preload("res://addons/pixelfx/core/px.gd")

const IDS := [
	"custom/thorn-lash",
	"custom/prismatic-cleave",
	"custom/root-eruption",
]
const SIZES := {
	"custom/thorn-lash": Vector2i(220, 120),
	"custom/prismatic-cleave": Vector2i(300, 160),
	"custom/root-eruption": Vector2i(260, 200),
}

var failed := 0


func _initialize() -> void:
	await process_frame
	for id: String in IDS:
		var script := load("res://addons/pixelfx/fx/%s.gd" % id) as Script
		check(script != null, "%s script loads" % id)
		if script == null:
			continue
		var meta: Dictionary = Px.Fx.metaOf(script)
		check(not meta.is_empty(), "%s has meta" % id)
		if not meta.is_empty():
			var want: Vector2i = SIZES[id]
			var size: Array = meta.get("size", [])
			check(size.size() == 2 and int(size[0]) == want.x \
				and int(size[1]) == want.y, "%s has the expected canvas" % id)
			check(float(meta.get("duration", 0.0)) > 0.0,
				"%s has a duration" % id)
		check(FileAccess.file_exists("res://assets/fx/baked/%s.png"
			% id.replace("/", "_").replace("-", "_")),
			"%s has a baked sheet" % id)

	var fx := root.get_node_or_null("FxLib")
	check(fx != null, "FxLib autoload exists")
	if fx:
		var loaded: int = fx.call(&"preload_all")
		check(loaded == int(fx.call(&"effect_count")),
			"custom effects join the preload count")
		for id: String in IDS:
			check(bool(fx.call(&"has_effect", id)),
				"%s is available" % id)
		var node: Node = fx.call(&"play", "custom/thorn-lash",
			Vector2(64, 64), root)
		check(node != null and String(node.get_meta(&"fx_id")) \
			== "custom/thorn-lash", "custom effect plays through FxLib")
		if node:
			node.queue_free()
	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("custom fx checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
