extends SceneTree
## Focused headless checks for the 变异弓手 / Mutant Archer.
##   godot --headless --path . --script res://tests/test_mutant_archer.gd

class DummyPlayer extends CharacterBody2D:
	var health := 100
	var max_health := 100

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


func _initialize() -> void:
	await process_frame

	var world := Node2D.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var floor_col := CollisionShape2D.new()
	var floor_shape := RectangleShape2D.new()
	floor_shape.size = Vector2(2400, 40)
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	floor_body.position = Vector2(0, 340)
	world.add_child(floor_body)

	var player := DummyPlayer.new()
	player.position = Vector2(300, 320)
	world.add_child(player)
	await physics_frame

	# --- on-line shot: 3 s telegraph then a 30-damage arrow ---------------
	var archer = (load("res://scenes/mutant_archer.tscn") as PackedScene) \
		.instantiate()
	check(archer != null, "archer scene loads")
	if archer == null:
		finish()
		return
	archer.position = Vector2(500, 320)
	world.add_child(archer)
	await physics_frame

	check(archer.character_id == &"mutant_archer", "archer character_id")
	check(archer.max_hp == 100, "archer HP is 100")
	check(archer.damage == 10, "archer melee is 10")
	check(archer.defense_capacity() == 0, "archer has no defence")
	check(is_equal_approx(archer.aim_duration, 3.0), "aim_duration is 3.0")
	check(archer.get_node("AimLine") is Line2D, "AimLine exists")

	player.health = player.max_health
	archer.begin_aim()
	check(archer.aiming(), "aiming starts")
	check(absf(archer.aim_left() - 3.0) < 0.05, "aim_left starts at 3.0")
	check(archer.aim_line_visible(), "aim line is visible")
	var line := archer.get_node("AimLine") as Line2D
	check(line.width <= 1.0, "aim line is 1 px wide")
	check(line.default_color.r > 0.9 and line.default_color.g < 0.3,
		"aim line is red")

	var waited := 0
	while archer.aiming() and waited < 260:
		await physics_frame
		waited += 1
	check(not archer.aiming(), "3 s telegraph ends")
	check(archer.shots_fired == 1, "one arrow is fired")
	check(not archer.aim_line_visible(), "line hides after firing")

	for i in 70:
		await physics_frame
	check(player.health == 70, "standing on the line takes 30 damage")
	archer.set_physics_process(false)
	archer.queue_free()
	_clear_projectiles(world)

	# --- off-line dodge ---------------------------------------------------
	player.health = player.max_health
	player.position = Vector2(700, 320)
	var archer2 = (load("res://scenes/mutant_archer.tscn") as PackedScene) \
		.instantiate()
	archer2.position = Vector2(900, 320)
	world.add_child(archer2)
	await physics_frame
	archer2.begin_aim()
	player.position = Vector2(700, 250)
	waited = 0
	while archer2.aiming() and waited < 260:
		await physics_frame
		waited += 1
	for i in 50:
		await physics_frame
	check(archer2.shots_fired == 1, "off-line archer still fires once")
	check(player.health == player.max_health,
		"stepping off the line dodges the arrow")

	archer2.set_physics_process(false)
	archer2.queue_free()
	world.queue_free()
	await process_frame
	finish()


func _clear_projectiles(world: Node2D) -> void:
	for child in world.get_children():
		if child.has_method(&"launch") and child.has_method(&"force_hit"):
			child.queue_free()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("mutant archer checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
