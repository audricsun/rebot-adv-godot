extends SceneTree
## Headless checks for the hero's new abilities: double-tap dash, I overload and
## H grenade. Dummy enemies stand in for the real enemy scenes.
##   godot --headless --path . --script res://tests/test_player_abilities.gd

class DummyEnemy extends CharacterBody2D:
	var hp := 300
	var damage_taken := 0

	func _ready() -> void:
		add_to_group(&"enemies")
		collision_layer = 4
		collision_mask = 0

	func take_damage(amount: int, _dir: float) -> void:
		hp -= amount
		damage_taken += amount

	func hit_point() -> Vector2:
		return global_position + Vector2(0, -15)


var failed := 0


func _initialize() -> void:
	await process_frame

	# --- input map --------------------------------------------------------
	check(InputMap.has_action(&"grenade"), "grenade action exists")
	check(_has_key(&"grenade", KEY_H), "H is bound to the grenade")

	# --- world ------------------------------------------------------------
	var floor_body := StaticBody2D.new()
	var floor_shape := CollisionShape2D.new()
	floor_shape.shape = WorldBoundaryShape2D.new()
	floor_body.add_child(floor_shape)
	floor_body.position = Vector2(0, 64)
	root.add_child(floor_body)

	var player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.position = Vector2.ZERO
	root.add_child(player)
	for i in 90:
		await physics_frame
	check(player.is_on_floor(), "player lands")
	check(player.has_method(&"is_dashing"), "player exposes dash state")
	check(player.has_method(&"overload_ready"), "player exposes overload state")
	check(player.has_method(&"grenade_cooldown_left"), "player exposes grenade cooldown")

	# --- double-tap dash --------------------------------------------------
	await _tap(&"move_right")
	await _wait(3)
	await _tap(&"move_right")
	check(player.is_dashing(), "double-tapping right starts a dash")
	check(player.dash_count() == 1, "dash counter increments once")
	check(absf(player.dash_cooldown_left() - player.dash_cooldown) < 0.1,
		"dash starts its cooldown")

	var dash_from: float = player.global_position.x
	for i in 7:
		await physics_frame
	var dash_dist: float = player.global_position.x - dash_from
	check(dash_dist > 35.0, "dash covers more ground than a normal run (%.1f px)"
		% dash_dist)

	for i in 10:
		await physics_frame
	check(not player.is_dashing(), "dash ends after dash_time")

	# Cooldown: two quick taps must not start a second dash yet.
	check(player.dash_cooldown_left() > 0.0, "dash cooldown is still running")
	await _tap(&"move_right")
	await _wait(2)
	await _tap(&"move_right")
	check(not player.is_dashing(), "dash cooldown blocks an immediate second dash")
	check(player.dash_count() == 1, "blocked dash does not increment the counter")

	# --- I overload -------------------------------------------------------
	var victim := DummyEnemy.new()
	victim.position = player.global_position + Vector2(40, 0)
	root.add_child(victim)
	await physics_frame
	var victim_hp := victim.hp

	await _tap(&"mount")
	check(player.overload_pending(), "I starts the charge-up when no mount is near")
	check(player.overload_count() == 1, "overload counter increments at activation")

	await _wait(55)
	check(victim.hp == victim_hp - 80,
		"overload thunderclap damages an enemy in range")
	check(not player.overload_pending(), "charge-up resolves into the thunderclap")
	check(player.overload_cooldown_left() > 0.0, "overload starts its cooldown")
	check(not player.overload_ready(), "overload is not ready during cooldown")

	# --- H grenade --------------------------------------------------------
	var target := DummyEnemy.new()
	target.position = player.global_position + Vector2(30, 0)
	root.add_child(target)
	await physics_frame
	var target_hp := target.hp

	await _tap(&"grenade")
	check(player.grenade_count() == 1, "H increments the grenade counter")
	check(player.grenade_cooldown_left() > 0.0, "grenade starts its cooldown")

	var grenades := get_nodes_in_group(&"grenades")
	check(not grenades.is_empty(), "H spawns a Grenade")
	if not grenades.is_empty():
		var grenade = grenades[0]
		check(grenade.name == &"Grenade", "Grenade scene is instanced")
		grenade.global_position = target.global_position
		if grenade.has_method(&"force_explode"):
			grenade.force_explode()
		await _wait(2)
		check(target.hp == target_hp - 60,
			"grenade explosion damages an enemy in range")
		check(get_nodes_in_group(&"grenades").is_empty(),
			"grenade frees itself after exploding")

	# --- booster jetpack loop --------------------------------------------
	Input.action_press(&"jump")
	for i in 5:
		await physics_frame
	Input.action_release(&"jump")
	for i in 2:
		await physics_frame
	Input.action_press(&"jump")
	for i in 4:
		await physics_frame
	check(player.booster_active(), "booster is burning")
	check(player.jetpack_fx_active(), "booster spawns the jetpack loop")
	Input.action_release(&"jump")
	for i in 4:
		await physics_frame
	check(not player.jetpack_fx_active(), "jetpack loop stops with the booster")

	player.queue_free()
	await process_frame
	finish()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


func _wait(frames: int) -> void:
	for i in frames:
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


func finish() -> void:
	print("player ability checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
