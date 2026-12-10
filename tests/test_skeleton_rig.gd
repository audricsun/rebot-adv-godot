extends SceneTree
## Headless checks for the skeleton cut-out rig:
##   - every cut part exists as a texture and is bound to a bone pivot
##   - the four animations are present with the expected lengths
##   - seeking an animation actually moves bones (rig is wired, not static)
##
##   godot --headless --path . --script res://tests/test_skeleton_rig.gd

const RIG_SCENE := "res://scenes/rig/skeleton_rig.tscn"
const PARTS := [
	"torso", "head", "arm_near_upper", "arm_near_lower",
	"leg_far_upper", "leg_far_lower", "leg_near_upper", "leg_near_lower",
]
const ANIMS := {"idle": 2.4, "run": 0.7, "attack": 0.8, "death": 1.6}

var failed := 0


func _initialize() -> void:
	await process_frame

	var packed := load(RIG_SCENE) as PackedScene
	check(packed != null, "rig scene loads")
	if packed == null:
		finish()
		return

	var rig := packed.instantiate() as Node2D
	root.add_child(rig)
	await process_frame

	var pivot_root := rig.get_node_or_null("Rig") as Node2D
	check(pivot_root != null, "Rig pivot root exists")

	for part in PARTS:
		var bone := rig.get_node_or_null("Rig/" + _path_for(part)) as Node2D
		check(bone != null, "bone '%s' exists" % part)
		if bone == null:
			continue
		var sprite := bone.get_node_or_null(part + "_sprite") as Sprite2D
		check(sprite != null and sprite.texture != null, "'%s' has a textured sprite" % part)
		if sprite != null and sprite.texture != null:
			var size := sprite.texture.get_size()
			check(size.x > 8 and size.y > 8, "'%s' part texture is %dx%d" % [part, size.x, size.y])

	var player := rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	check(player != null, "AnimationPlayer exists")
	if player == null:
		finish()
		return

	for anim_name in ANIMS:
		check(player.has_animation(anim_name), "animation '%s' exists" % anim_name)
		if player.has_animation(anim_name):
			var length := player.get_animation(anim_name).length
			check(is_equal_approx(length, ANIMS[anim_name]),
				"'%s' length is %.2fs" % [anim_name, length])

	# the attack swings the sword arm: the bone must actually rotate
	var arm := rig.get_node_or_null("Rig/torso/arm_near_upper") as Node2D
	var rest_rot := arm.rotation if arm != null else 0.0
	player.play("attack")
	await process_frame
	player.seek(0.25, true)
	await process_frame
	var wound_rot := arm.rotation if arm != null else 0.0
	check(absf(wound_rot - rest_rot) > 0.2,
		"attack winds the sword arm up (%.2f -> %.2f rad)" % [rest_rot, wound_rot])

	# the death pose tips the torso over
	var torso := rig.get_node_or_null("Rig/torso") as Node2D
	player.play("death")
	await process_frame
	player.seek(1.2, true)
	await process_frame
	check(absf(torso.rotation) > 1.0, "death tips the torso (%.2f rad)" % torso.rotation)

	# the run cycle moves the legs away from rest
	var leg := rig.get_node_or_null("Rig/torso/leg_near_upper") as Node2D
	player.play("run")
	await process_frame
	player.seek(0.35, true)
	await process_frame
	check(absf(leg.rotation) > 0.25, "run swings the near leg (%.2f rad)" % leg.rotation)

	finish()


func _path_for(part: String) -> String:
	match part:
		"torso":
			return "torso"
		"head", "arm_near_upper", "leg_far_upper", "leg_near_upper":
			return "torso/" + part
		"arm_near_lower":
			return "torso/arm_near_upper/arm_near_lower"
		"leg_far_lower":
			return "torso/leg_far_upper/leg_far_lower"
		"leg_near_lower":
			return "torso/leg_near_upper/leg_near_lower"
	return part


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("skeleton rig checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
