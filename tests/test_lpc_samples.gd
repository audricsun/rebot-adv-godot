extends SceneTree
## Headless checks for the adopted LPC concept sprites (Wuyin Forest cast).
##   godot --headless --path . --script res://tests/test_lpc_samples.gd

const CAST := {
	"skeleton": "res://resources/lpc_skeleton_sprite_frames.tres",
	"minotaur": "res://resources/lpc_minotaur_sprite_frames.tres",
	"zeus_guard_spear": "res://resources/lpc_zeus_guard_spear_sprite_frames.tres",
	"zeus_guard_blade": "res://resources/lpc_zeus_guard_blade_sprite_frames.tres",
	"mist_treant": "res://resources/lpc_mist_treant_sprite_frames.tres",
	"mutant_archer": "res://resources/lpc_mutant_archer_sprite_frames.tres",
	"tree_king": "res://resources/lpc_tree_king_sprite_frames.tres",
}

var failed := 0


func _initialize() -> void:
	await process_frame

	check(FileAccess.file_exists("res://samples/lpc/wuyin-forest/license-summary.txt"),
		"LPC license summary is present")
	check(FileAccess.file_exists("res://samples/lpc/wuyin-forest/README.md"),
		"LPC sample README is present")

	for slug in CAST:
		var path: String = CAST[slug]
		var frames := load(path) as SpriteFrames
		check(frames != null, "%s frames load" % slug)
		if frames == null:
			continue
		for clip in ["idle", "walk", "attack", "hurt", "death"]:
			check(frames.has_animation(clip), "%s has '%s'" % [slug, clip])
		for clip in ["idle", "walk", "attack"]:
			if not frames.has_animation(clip):
				continue
			var tex := frames.get_frame_texture(clip, 0)
			check(tex != null and tex.get_width() == 64 and tex.get_height() == 64,
				"%s '%s' uses a 64x64 LPC frame" % [slug, clip])

		var scene_path := "res://scenes/%s.tscn" % slug
		var packed := load(scene_path) as PackedScene
		check(packed != null, "%s scene loads" % slug)
		if packed:
			var node = packed.instantiate()
			var sprite := node.get_node_or_null("Sprite") as AnimatedSprite2D
			check(sprite != null and sprite.sprite_frames == frames,
				"%s scene uses the LPC frames" % slug)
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
	print("lpc sample checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
