extends SceneTree
## Headless checks for the sprite sheet wiring and the animation state machine.
##   godot --headless --path . --script res://tests/test_player.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	# --- input map --------------------------------------------------------
	check(_has_key(&"move_left", KEY_A), "A is bound to move_left")
	check(_has_key(&"move_right", KEY_D), "D is bound to move_right")
	check(_has_key(&"jump", KEY_SPACE), "Space is bound to jump")
	check(_has_key(&"jump", KEY_W), "W is bound to jump")
	check(_has_key(&"attack", KEY_J), "J is bound to attack")
	check(_has_key(&"interact", KEY_E), "E is bound to interact")
	check(_has_key(&"skill_shotgun", KEY_K), "K is bound to the shotgun")
	check(_has_key(&"skill_missile", KEY_U), "U is bound to the missile")

	# --- SpriteFrames resource -------------------------------------------
	var frames := load("res://resources/player_sprite_frames.tres") as SpriteFrames
	check(frames != null, "SpriteFrames resource loads")
	if frames:
		var expected := {"idle": 4, "run": 6, "jump": 3, "fall": 1, "land": 1,
		"attack": 3, "hurt": 1, "shotgun": 3, "missile": 3}
		for name: String in expected:
			check(frames.has_animation(name), "clip '%s' exists" % name)
			if frames.has_animation(name):
				check(frames.get_frame_count(name) == expected[name],
					"'%s' has %d frames" % [name, expected[name]])
				var tex := frames.get_frame_texture(name, 0)
				check(tex != null and tex.get_width() == 64 and tex.get_height() == 64,
					"'%s' frame is 64x64" % name)
		check(frames.get_animation_loop(&"run"), "run loops")
		check(not frames.get_animation_loop(&"jump"), "jump does not loop")

	# --- platform wiring --------------------------------------------------
	var plat := (load("res://scenes/platform.tscn") as PackedScene).instantiate()
	plat.size = Vector2(50, 12)
	plat.one_way = true
	root.add_child(plat)
	await process_frame
	var pcol := plat.get_node("CollisionShape2D") as CollisionShape2D
	var prect := pcol.shape as RectangleShape2D
	check(prect != null and prect.size == Vector2(50, 12), "platform size drives its shape")
	check(pcol.one_way_collision, "one-way flag reaches the collision shape")
	plat.queue_free()

	# --- player scene -----------------------------------------------------
	var packed := load("res://scenes/player.tscn") as PackedScene
	check(packed != null, "player scene loads")
	if packed == null:
		finish()
		return

	var floor_body := StaticBody2D.new()
	var floor_shape := CollisionShape2D.new()
	floor_shape.shape = WorldBoundaryShape2D.new()
	floor_body.add_child(floor_shape)
	floor_body.position = Vector2(0, 64)
	root.add_child(floor_body)

	var player := packed.instantiate() as CharacterBody2D
	player.position = Vector2.ZERO
	root.add_child(player)
	var spawn_point := player.global_position

	var sprite := player.get_node("Sprite") as AnimatedSprite2D
	var col := player.get_node("CollisionShape2D") as CollisionShape2D
	check(sprite.centered, "sprite is centred")
	check(sprite.offset == Vector2(0, -27), "pivot offset is (0, -27)")
	var rect := col.shape as RectangleShape2D
	check(rect != null and rect.size == Vector2(16, 39), "hitbox is 16x39")
	check(col.position == Vector2(0, -19.5), "hitbox bottom sits on the pivot")
	check(player.get_node_or_null("AttackArea") != null, "attack area exists")

	for i in 90:
		await physics_frame
	check(player.is_on_floor(), "lands on the floor")

	for i in 12:
		await physics_frame
	check(sprite.animation == &"idle", "idle clip when grounded")

	Input.action_press(&"move_right")
	for i in 20:
		await physics_frame
	check(sprite.animation == &"run", "run clip when moving right")
	check(not sprite.flip_h, "faces right by default")
	Input.action_release(&"move_right")
	for i in 20:
		await physics_frame

	Input.action_press(&"move_left")
	for i in 20:
		await physics_frame
	check(sprite.animation == &"run", "run clip when moving left")
	check(sprite.flip_h, "sprite flips when moving left")
	Input.action_release(&"move_left")
	for i in 20:
		await physics_frame

	# --- jump / fall / land ----------------------------------------------
	var ground_y := player.position.y
	Input.action_press(&"jump")
	for i in 4:
		await physics_frame
	check(player.velocity.y < 0.0, "jump gives upward velocity")
	check(sprite.animation == &"jump", "jump clip while rising")

	for i in 10:
		await physics_frame
	check(player.position.y < ground_y - 20.0, "jump clears the ground")
	Input.action_release(&"jump")

	for i in 60:
		await physics_frame
	check(player.is_on_floor(), "lands again")
	check(sprite.animation in [&"idle", &"land", &"run"], "settles after landing")

	# --- pit respawn ------------------------------------------------------
	floor_body.collision_layer = 0  # so the body can actually fall past the pit line
	player.global_position = Vector2(500.0, 420.0)
	await physics_frame
	check(player.global_position.distance_to(spawn_point) < 1.0,
		"respawns at the spawn point after a fall")

	finish()


func _has_key(action: StringName, code: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == code:
			return true
	return false


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("player checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
