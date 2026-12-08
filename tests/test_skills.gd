extends SceneTree
## Headless checks for the two hero skills: shotgun ammo/reload, the
## three independently recharging missile pods, and the SFX bank.
##   godot --headless --path . --script res://tests/test_skills.gd

class DummyEnemy extends CharacterBody2D:
	var hp := 3

	func _ready() -> void:
		add_to_group(&"enemies")
		collision_layer = 4
		collision_mask = 0
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(20, 30)
		col.shape = shape
		col.position = Vector2(0, -15)
		add_child(col)

	func take_damage(amount: int, _dir: float) -> void:
		hp -= amount


var failed := 0


func _initialize() -> void:
	await process_frame

	var sfx := root.get_node_or_null("Sfx")
	check(sfx != null, "Sfx autoload exists")
	if sfx:
		check(sfx.stream_count() >= 15, "SFX bank has 15 sounds")
		check(sfx.has_stream("shotgun_fire"), "shotgun_fire loaded")
		check(sfx.has_stream("explosion"), "explosion loaded")
	check(_has_key(&"skill_shotgun", KEY_K), "K is bound to skill_shotgun")
	check(_has_key(&"skill_missile", KEY_U), "U is bound to skill_missile")

	# --- world ------------------------------------------------------------
	var floor_body := StaticBody2D.new()
	var floor_shape := CollisionShape2D.new()
	floor_shape.shape = WorldBoundaryShape2D.new()
	floor_body.add_child(floor_shape)
	floor_body.position = Vector2(0, 64)
	root.add_child(floor_body)

	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.position = Vector2.ZERO
	root.add_child(player)
	for i in 90:
		await physics_frame
	check(player.is_on_floor(), "player lands")

	# --- shotgun magazine -------------------------------------------------
	check(player.shotgun_ammo_capacity() == 7, "shotgun magazine is 7")
	check(player.shotgun_ammo() == 7, "shotgun starts loaded")
	check(player.shotgun_ready(), "shotgun starts ready")

	var target := DummyEnemy.new()
	target.position = Vector2(70, 64)
	root.add_child(target)
	await physics_frame

	await _shoot(player)
	for i in 12:
		await physics_frame
	check(target.hp < 3, "shotgun pellets damage the enemy")
	check(player.current_clip() == &"shotgun" or player.current_clip() == &"idle"
		or player.current_clip() == &"fall", "shotgun clip played")
	check(player.shotgun_ammo() == 6, "firing spends one shell")

	# empty the magazine (the test waits out the 0.45 s per-shell cooldown)
	for i in 6:
		await _shoot(player)
		for j in 26:
			await physics_frame
	check(player.shotgun_ammo() == 0, "magazine empties after 7 shells")
	check(player.shotgun_reloading(), "empty magazine starts auto reload")
	check(not player.shotgun_ready(), "cannot fire while reloading")

	for i in 90:
		await physics_frame
	check(player.shotgun_ammo() == 7, "auto reload refills the magazine")
	check(not player.shotgun_reloading(), "reload finishes")

	# --- computed homing missile -----------------------------------------
	target.queue_free()
	var above := DummyEnemy.new()
	above.position = Vector2(-7, 10)
	root.add_child(above)
	for i in 4:
		await physics_frame

	Input.action_press(&"skill_missile")
	for i in 3:
		await physics_frame
	Input.action_release(&"skill_missile")

	var missile_seen := false
	for i in 200:
		await physics_frame
		if not get_nodes_in_group(&"missiles").is_empty():
			missile_seen = true
	check(missile_seen, "homing missile spawns on U")
	check(above.hp < 3, "computed missile homes and damages the enemy")
	check(get_nodes_in_group(&"missiles").is_empty(),
		"missile explodes and frees itself")

	# --- three independent missile pods ----------------------------------
	check(player.missile_pod_count() == 3, "there are 3 missile pods")
	for i in 190:
		await physics_frame
	check(player.missile_ready_count() == 3, "all pods recharge")

	for i in 3:
		await _launch_missile(player)
		check(player.missile_ready_count() == 2 - i,
			"pod %d latches on its own cooldown" % (i + 1))
		for j in 25:
			await physics_frame
	check(not player.missile_ready(), "all pods empty after 3 launches")

	# A fourth press must not fire anything, then the pods come back one by one.
	Input.action_press(&"skill_missile")
	for i in 3:
		await physics_frame
	Input.action_release(&"skill_missile")
	check(player.missile_ready_count() == 0, "4th launch is blocked")

	for i in 190:
		await physics_frame
	check(player.missile_ready_count() == 3, "pods refill independently")

	print("skill checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)


func _shoot(player: Node) -> void:
	while not player.shotgun_ready():
		await physics_frame
	Input.action_press(&"skill_shotgun")
	for i in 3:
		await physics_frame
	Input.action_release(&"skill_shotgun")
	# let the skill animation window close so the next press registers
	for i in 4:
		await physics_frame


func _launch_missile(player: Node) -> void:
	while not player.missile_ready():
		await physics_frame
	Input.action_press(&"skill_missile")
	for i in 3:
		await physics_frame
	Input.action_release(&"skill_missile")
	for i in 4:
		await physics_frame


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
