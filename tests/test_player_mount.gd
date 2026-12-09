extends SceneTree
## Headless checks for the hero's mount hook and the shared heal method.
##   godot --headless --path . --script res://tests/test_player_mount.gd

class DummyMount extends Node2D:
	var rider: Node = null
	var moves := 0

	func _ready() -> void:
		add_to_group(&"mounts")

	func mount(actor: Node) -> void:
		rider = actor

	func dismount() -> void:
		rider = null

	func move_rider(_dir: float, _delta: float) -> void:
		moves += 1

	func jump_rider() -> void:
		pass


var failed := 0


func _initialize() -> void:
	await process_frame

	var player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	player.global_position = Vector2(100, 300)
	await physics_frame

	var mount := DummyMount.new()
	mount.position = Vector2(116, 300)
	root.add_child(mount)
	await physics_frame

	check(not player.is_riding(), "hero starts unmounted")
	player.mount_on(mount)
	check(player.is_riding(), "mount_on puts the hero on the mount")
	check(player.current_mount() == mount, "current_mount returns the mount")
	check(mount.rider == player, "mount receives the rider")

	player.global_position = mount.global_position + Vector2(0, -16)
	check(player.global_position.distance_to(mount.global_position) < 24.0,
		"rider sits on the mount")

	player.dismount()
	check(not player.is_riding(), "dismount leaves the mount")
	check(mount.rider == null, "mount clears its rider")
	check(player.current_mount() == null, "current_mount is cleared")

	player.health = 40
	player.heal(10)
	check(player.health == 50, "heal restores health")
	player.heal(999)
	check(player.health == player.max_health, "heal clamps at max health")

	player.queue_free()
	mount.queue_free()
	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("player mount checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
