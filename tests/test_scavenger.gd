extends SceneTree
## Headless checks for the scavenger NPC: sheet wiring, layer/group contract,
## greeting wave, talk pose, and short-range wandering.
##
##   godot --headless --path . --script res://tests/test_scavenger.gd

class DummyPlayer extends CharacterBody2D:
	var health := 3
	var max_health := 3

	func _ready() -> void:
		add_to_group(&"player")
		collision_layer = 2
		collision_mask = 1
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(16, 39)
		col.shape = shape
		col.position = Vector2(0, -19.5)
		add_child(col)

	func take_damage(_amount: int, _from_dir: float) -> void:
		pass


var failed := 0
var _waves := 0
var _talks := 0


func _initialize() -> void:
	await process_frame

	# --- sheet ------------------------------------------------------------
	var frames := load(
		"res://resources/scavenger_sprite_frames.tres") as SpriteFrames
	check(frames != null, "scavenger SpriteFrames loads")
	if frames:
		var expected := {"idle": 4, "walk": 6, "talk": 4, "wave": 2}
		for name: String in expected:
			check(frames.has_animation(name), "clip '%s' exists" % name)
			if frames.has_animation(name):
				check(frames.get_frame_count(name) == expected[name],
					"'%s' has %d frames" % [name, expected[name]])
				var tex := frames.get_frame_texture(name, 0)
				check(tex != null and tex.get_width() == 64 \
					and tex.get_height() == 64,
					"'%s' frame is 64x64" % name)
		check(frames.get_animation_loop(&"walk"), "walk loops")
		check(not frames.get_animation_loop(&"wave"), "wave does not loop")

	var packed := load("res://scenes/scavenger.tscn") as PackedScene
	check(packed != null, "scavenger scene loads")
	if packed == null:
		finish()
		return

	# --- world ------------------------------------------------------------
	var world := Node2D.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(900, 40)
	floor_shape.shape = rect
	floor_body.add_child(floor_shape)
	floor_body.position = Vector2(250, 340)
	world.add_child(floor_body)

	var player := DummyPlayer.new()
	player.position = Vector2(100, 320)
	world.add_child(player)

	var npc := packed.instantiate() as ScavengerNPC
	npc.position = Vector2(140, 320)
	world.add_child(npc)
	await physics_frame

	check(npc.is_in_group(&"npcs"), "scavenger joins the npcs group")
	check(npc.collision_layer == 8, "scavenger is on NPC layer 8")
	check(not npc.is_in_group(&"enemies"), "scavenger is not an enemy")
	check(not npc.has_method(&"take_damage"),
		"scavenger cannot be hit by enemy-only attacks")
	check(npc.get_node_or_null("Visual/Lantern") is Marker2D,
		"lantern marker is wired")
	var col := npc.get_node("CollisionShape2D") as CollisionShape2D
	var body_rect := col.shape as RectangleShape2D
	check(body_rect != null and body_rect.size == Vector2(16, 38),
		"scavenger hitbox is 16x38")

	npc.waved.connect(_on_waved)
	npc.talked_to.connect(_on_talked)

	# The player starts 40 px away (inside greet_range), so the NPC waves.
	for i in 4:
		await physics_frame
	check(npc.state == ScavengerNPC.State.WAVE,
		"scavenger waves when the player is close (state=%s)" \
		% npc.state_name())
	check(npc.current_clip() == &"wave", "wave clip plays")

	var wave_wait := 0
	while _waves == 0 and wave_wait < 180:
		await physics_frame
		wave_wait += 1
	check(_waves == 1, "waved signal fires")
	check(npc.state == ScavengerNPC.State.IDLE,
		"scavenger returns to idle after waving")

	# --- talk -------------------------------------------------------------
	npc.talk_time = 0.35
	npc.interact(player)
	check(npc.state == ScavengerNPC.State.TALK, "interact() enters TALK")
	check(npc.current_clip() == &"talk", "talk clip plays")
	check(_talks == 1, "talked_to signal fires")
	var talk_wait := 0
	while npc.state == ScavengerNPC.State.TALK and talk_wait < 120:
		await physics_frame
		talk_wait += 1
	check(npc.state == ScavengerNPC.State.IDLE,
		"talking returns to idle")

	# --- wander -----------------------------------------------------------
	player.global_position = Vector2(600, 320)
	npc.patrol_distance = 36.0
	npc.idle_time = 0.10
	npc.walk_time_min = 0.6
	npc.walk_time_max = 0.6
	npc.talk_time = 0.1
	var saw_walk := false
	var walk_wait := 0
	while not saw_walk and walk_wait < 240:
		await physics_frame
		walk_wait += 1
		if npc.current_clip() == &"walk":
			saw_walk = true
	check(saw_walk, "scavenger wanders on its own")
	check(absf(npc.global_position.x - npc._home_x) <= 40.0,
		"wander stays inside its home range")

	finish()


func _on_waved(_actor: Node2D) -> void:
	_waves += 1


func _on_talked(_actor: Node2D) -> void:
	_talks += 1


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("scavenger checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
