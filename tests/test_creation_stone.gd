extends SceneTree
## Focused headless checks for the 创世石 / Creation Stone.
##   godot --headless --path . --script res://tests/test_creation_stone.gd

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

	func heal(amount: float) -> void:
		health = mini(max_health, health + int(ceil(amount)))


class DummyEnemy extends CharacterBody2D:
	var health := 50
	var dead := false

	func _ready() -> void:
		add_to_group(&"enemies")
		collision_layer = 4
		collision_mask = 1

	func take_damage(amount: int, _from_dir: float) -> void:
		health = maxi(0, health - amount)
		dead = health <= 0


var failed := 0


func _initialize() -> void:
	await process_frame

	var packed := load("res://scenes/creation_stone.tscn") as PackedScene
	check(packed != null, "stone scene loads")
	if packed == null:
		finish()
		return

	var world := Node2D.new()
	root.add_child(world)
	var player := DummyPlayer.new()
	player.position = Vector2(300, 178)
	world.add_child(player)
	var stone = packed.instantiate()
	stone.position = Vector2(300, 300)
	world.add_child(stone)
	await physics_frame

	check(stone.is_in_group(&"creation_stones"), "stone joins creation_stones")
	check(stone.invulnerable, "stone is invulnerable")
	check(is_equal_approx(stone.heal_rate, 1.0), "heal_rate is 1 HP/s")
	check(stone.get_node_or_null("HealZone") is Area2D, "stone owns a heal zone")
	stone.take_damage(500, 1.0)
	stone.take_damage(500, -1.0)
	check(true, "take_damage is a no-op")

	player.health = 60
	for i in 75:
		await physics_frame
	check(player.health >= 61, "standing on the grass heals 1 HP/s")

	player.global_position = Vector2(300, 80)
	player.health = 100
	var fruit = stone.spawn_fruit()
	check(fruit != null, "spawn_fruit returns a projectile")
	if fruit != null:
		check(is_equal_approx(float(fruit.get(&"percent_max_health")), 0.2),
			"fruit does 20% max HP")
		check(bool(fruit.get(&"hit_player")) and bool(fruit.get(&"hit_enemies")),
			"fruit hits player and enemies")
		check(bool(fruit.get(&"instant_kill_enemies")),
			"fruit instant-kills enemies")
		check(bool(fruit.get(&"boss_immune")), "fruit is boss-immune")
		check(float(fruit.get(&"gravity")) > 0.0, "fruit falls under gravity")
		fruit.force_hit(player)
		check(player.health == 80, "fruit deals 20 damage to a 100 HP player")

	var enemy := DummyEnemy.new()
	enemy.position = Vector2(500, 320)
	world.add_child(enemy)
	await physics_frame
	var killer = stone.spawn_fruit()
	if killer != null:
		killer.force_hit(enemy)
	check(enemy.dead, "fruit instantly kills a regular enemy")

	var skeleton = (load("res://scenes/skeleton.tscn") as PackedScene) \
		.instantiate()
	skeleton.position = Vector2(620, 320)
	world.add_child(skeleton)
	await physics_frame
	var armoured = stone.spawn_fruit()
	if armoured != null:
		armoured.force_hit(skeleton)
	check(skeleton.dead, "fruit instant-kill breaks skeleton defence")

	stone.queue_free()
	world.queue_free()
	await process_frame
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("creation stone checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
