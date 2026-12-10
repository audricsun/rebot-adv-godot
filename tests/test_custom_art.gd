extends SceneTree
## Checks the hand-drawn Wuyin units that LPC cannot represent:
## Mist Treant, Cloud Carp and Tree King.
##   godot --headless --path . --script res://tests/test_custom_art.gd

const CAST := {
	"mist_treant": {
		"frames": "res://resources/mist_treant_sprite_frames.tres",
		"clips": ["idle", "walk", "spit", "hurt", "death"],
		"size": Vector2i(64, 64),
	},
	"cloud_carp": {
		"frames": "res://resources/cloud_carp_sprite_frames.tres",
		"clips": ["fly"],
		"size": Vector2i(64, 64),
	},
	"tree_king": {
		"frames": "res://resources/tree_king_video_sprite_frames.tres",
		"clips": ["idle", "walk", "bolt", "hammer", "summon", "hurt", "death"],
		"size": Vector2i(240, 200),
	},
}

var failed := 0


func _initialize() -> void:
	await process_frame
	for slug in CAST:
		var info: Dictionary = CAST[slug]
		var frames := load(String(info.frames)) as SpriteFrames
		check(frames != null, "%s custom frames load" % slug)
		if frames == null:
			continue
		for clip in info.clips:
			check(frames.has_animation(clip), "%s has '%s'" % [slug, clip])
			if frames.has_animation(clip):
				var tex := frames.get_frame_texture(clip, 0)
				var want: Vector2i = info.size
				check(tex != null and tex.get_width() == want.x \
					and tex.get_height() == want.y,
					"%s '%s' uses %dx%d frames" % [slug, clip, want.x, want.y])
		var packed := load("res://scenes/%s.tscn" % slug) as PackedScene
		check(packed != null, "%s scene loads" % slug)
		if packed:
			var node = packed.instantiate()
			var sprite := node.get_node_or_null("Sprite") as AnimatedSprite2D
			check(sprite != null and sprite.sprite_frames == frames,
				"%s scene uses the custom frames" % slug)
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
	print("custom art checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
