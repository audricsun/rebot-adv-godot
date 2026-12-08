extends SceneTree
## Headless checks for the Firearm Mutant: sheet wiring, scene wiring, patrol
## turning, the `!` reaction, the acid glob, and player damage.
##
##   godot --headless --path . --script res://tests/test_firearm_mutant.gd

## Minimal target so this test does not depend on the player's combat script.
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

	func take_damage(amount: int, _from_dir: float) -> void:
		health = maxi(0, health - amount)


var failed := 0
var _glob_splashes := 0
var _fired_count := 0


func _initialize() -> void:
	await process_frame

	# --- sheet resources --------------------------------------------------
	var frames := load(
		"res://resources/firearm_mutant_sprite_frames.tres") as SpriteFrames
	check(frames != null, "mutant SpriteFrames loads")
	if frames:
		var expected := {
			"idle": 4, "walk": 6, "spot": 2, "aim": 2, "fire": 3, "hurt": 2,
		}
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
		check(not frames.get_animation_loop(&"spot"), "spot does not loop")
		check(not frames.get_animation_loop(&"fire"), "fire does not loop")

	var alert := load(
		"res://resources/alert_marker_sprite_frames.tres") as SpriteFrames
	check(alert != null, "alert marker SpriteFrames loads")
	if alert:
		check(alert.has_animation(&"pop"), "alert has 'pop'")
		check(alert.get_frame_count(&"pop") == 3, "alert pop has 3 frames")
		var atex := alert.get_frame_texture(&"pop", 0)
		check(atex != null and atex.get_width() == 16 \
			and atex.get_height() == 24, "alert frame is 16x24")

	var glob_frames := load(
		"res://resources/acid_glob_sprite_frames.tres") as SpriteFrames
	check(glob_frames != null, "acid glob SpriteFrames loads")
	if glob_frames:
		check(glob_frames.get_frame_count(&"fly") == 3, "glob has 3 frames")
		var gtex := glob_frames.get_frame_texture(&"fly", 0)
		check(gtex != null and gtex.get_width() == 12 \
			and gtex.get_height() == 12, "glob frame is 12x12")

	# --- scene wiring -----------------------------------------------------
	var packed := load("res://scenes/firearm_mutant.tscn") as PackedScene
	check(packed != null, "mutant scene loads")
	if packed == null:
		finish()
		return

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
	player.position = Vector2(60, 320)
	world.add_child(player)

	var mutant := packed.instantiate() as FirearmMutant
	mutant.position = Vector2(190, 320)
	mutant.start_facing = -1
	world.add_child(mutant)
	await physics_frame

	check(mutant.is_in_group(&"enemies"), "mutant joins the enemies group")
	check(mutant.collision_layer == 4, "mutant is on enemy layer 4")
	check(mutant.get_node("AlertMarker") is AlertMarker,
		"AlertMarker instance is wired")
	var muzzle := mutant.get_node("Visual/Muzzle") as Marker2D
	check(muzzle.position == Vector2(26, -37.2),
		"muzzle marker is at the rifle tip")
	var col := mutant.get_node("CollisionShape2D") as CollisionShape2D
	var body_rect := col.shape as RectangleShape2D
	check(body_rect != null and body_rect.size == Vector2(16, 44),
		"mutant hitbox is 16x44")

	mutant.fired.connect(_on_mutant_fired)

	# --- reaction: the player starts 130 px away, inside sight ------------
	for i in 12:
		await physics_frame
	check(mutant.alert_visible(), "the '!' appears when the player is seen")
	check(mutant.current_clip() in [&"spot", &"aim", &"fire"],
		"mutant leaves patrol after spotting (clip=%s)" \
		% mutant.current_clip())

	var waited := 0
	while _fired_count == 0 and waited < 180:
		await physics_frame
		waited += 1
	check(_fired_count > 0, "mutant fires an acid glob")

	# let the glob travel and splash on the player
	var hurt_wait := 0
	while player.health == player.max_health and hurt_wait < 180:
		await physics_frame
		hurt_wait += 1
	check(player.health < player.max_health,
		"the acid splash damages the player (%d/%d)" \
		% [player.health, player.max_health])

	# --- hurt reaction ----------------------------------------------------
	var hp_before: int = mutant.health
	var def_before: int = mutant.defense_left()
	mutant.take_damage(1, 1.0)
	check(mutant.health == hp_before, "100 defence soaks a 1-point hit")
	check(mutant.defense_left() == def_before - 1,
		"take_damage strips defence before health")
	check(mutant.current_clip() == &"hurt", "take_damage plays hurt")
	check(mutant.state == FirearmMutant.State.HURT,
		"take_damage enters HURT")
	Engine.time_scale = 1.0

	# --- direct glob splash ----------------------------------------------
	var glob := (load("res://scenes/acid_glob.tscn") as PackedScene) \
		.instantiate() as AcidGlob
	check(glob != null, "acid glob scene loads")
	if glob:
		world.add_child(glob)
		glob.global_position = Vector2(500, 200)
		glob.splashed.connect(_on_glob_splashed)
		glob.launch(Vector2(80, 40))
		var splash_wait := 0
		while _glob_splashes == 0 and splash_wait < 180:
			await physics_frame
			splash_wait += 1
		await physics_frame
		check(_glob_splashes == 1, "glob splashes on the floor")
		check(not is_instance_valid(glob), "glob frees itself after impact")

	# --- death ------------------------------------------------------------
	mutant.take_damage(9999, -1.0)
	Engine.time_scale = 1.0
	check(mutant.state == FirearmMutant.State.DEAD,
		"lethal damage enters DEAD")
	check(mutant.collision_layer == 0, "dead mutant stops colliding")
	# the marker fades out over 0.12 s rather than snapping
	for i in 12:
		await physics_frame
	check(not mutant.alert_visible(), "the '!' clears on death")

	finish()


func _on_mutant_fired(_from: Vector2, _direction: Vector2) -> void:
	_fired_count += 1


func _on_glob_splashed(_at: Vector2, _radius: float) -> void:
	_glob_splashes += 1


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("firearm mutant checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
