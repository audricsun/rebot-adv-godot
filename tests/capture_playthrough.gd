extends SceneTree
## Capture harness: loads the real level and plays it with a dumb bot
## (hold right, jump when due or blocked, attack when an enemy is close) so the
## movie writer can record controller, camera, combat and respawn in motion.

func _initialize() -> void:
	var level := (load("res://scenes/level_01.tscn") as PackedScene).instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")

	Input.action_press(&"move_right")
	var f := 0
	var jump_hold := 0
	var atk_hold := 0
	var skill_hold := 0
	var skill_action := ""
	var last_x := player.position.x
	var still := 0

	while f < 340:
		await physics_frame
		f += 1

		if player.is_on_floor() and absf(player.position.x - last_x) < 0.3:
			still += 1
		else:
			still = 0
		last_x = player.position.x

		var want_jump := player.is_on_floor() and (f % 48 == 0 or still > 10)
		if want_jump and jump_hold == 0:
			Input.action_press(&"jump")
			jump_hold = 7
		elif jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release(&"jump")

		if skill_hold > 0:
			skill_hold -= 1
			if skill_hold == 0 and skill_action != "":
				Input.action_release(skill_action)
				skill_action = ""
		else:
			if f % 100 == 20:
				skill_action = &"skill_shotgun"
				Input.action_press(skill_action)
				skill_hold = 3
			elif f % 130 == 80:
				skill_action = &"skill_missile"
				Input.action_press(skill_action)
				skill_hold = 3

		var near := false
		for e in get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.global_position.distance_to(player.global_position) < 46.0:
				near = true
		if near and player.is_on_floor() and atk_hold == 0 and f % 8 == 0:
			Input.action_press(&"attack")
			atk_hold = 4
		elif atk_hold > 0:
			atk_hold -= 1
			if atk_hold == 0:
				Input.action_release(&"attack")

	Input.action_release(&"move_right")
	quit()
