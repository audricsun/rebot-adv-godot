extends SceneTree
## Headless checks for the Lord of Binding's five designer skills:
## Hammer Strike (200), Corpse Summon (6), Afterimage Charge (180 body / 20
## ghosts), Laser Eye (50) and Blood Orb (100), plus the 1000 defence pool.
##   godot --headless --path . --script res://tests/test_lord_skills.gd

class DummyPlayer extends CharacterBody2D:
	var health := 1000
	var max_health := 1000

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


class DummyEnemy extends Node2D:
	var health := 500

	func _ready() -> void:
		add_to_group(&"enemies")

	func take_damage(amount: int, _from_dir: float) -> void:
		health = maxi(0, health - amount)


var failed := 0
var _hammers := 0
var _summons := 0
var _charges := 0
var _afterimages := 0
var _lasered := 0
var _orbed := 0
var _dummy_enemy: DummyEnemy


func _initialize() -> void:
	await process_frame

	var packed := load("res://scenes/binding_lord.tscn") as PackedScene
	check(packed != null, "boss scene loads")
	if packed == null:
		finish()
		return

	var world := Node2D.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var floor_col := CollisionShape2D.new()
	var floor_shape := RectangleShape2D.new()
	floor_shape.size = Vector2(2000, 40)
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	floor_body.position = Vector2(0, 340)
	world.add_child(floor_body)

	var player := DummyPlayer.new()
	player.position = Vector2(500, 320)
	world.add_child(player)

	_dummy_enemy = DummyEnemy.new()
	_dummy_enemy.position = Vector2(700, 320)
	world.add_child(_dummy_enemy)

	var boss = packed.instantiate()
	boss.position = Vector2(600, 320)
	world.add_child(boss)
	await physics_frame
	boss.set_physics_process(false)

	# --- sheet ------------------------------------------------------------
	check(boss.max_hp == 4000, "lord HP is 4000")
	check(boss.defense_capacity() == 1000, "lord defence is 1000")
	check(boss.damage == 180, "lord melee is 180")
	check(boss.hammer_damage == 200, "Hammer Strike is 200")
	check(boss.summon_count == 6, "Corpse Summon is 6")
	check(boss.charge_damage == 180, "Afterimage Charge body hit is 180")
	check(boss.afterimage_damage == 20, "afterimage explosion is 20")
	check(boss.afterimage_count == 4, "charge leaves four afterimages")
	check(boss.laser_damage == 50, "Laser Eye is 50")
	check(boss.orb_damage == 100, "Blood Orb is 100")

	# --- Afterimage Charge: ghosts + delayed explosion --------------------
	boss.charged.connect(_on_charged)
	boss.afterimages_exploded.connect(_on_afterimages_exploded)
	player.global_position = boss.global_position
	player.health = player.max_health
	var start_x: float = boss.global_position.x
	var end: Vector2 = boss.perform_afterimage_charge()
	await physics_frame
	check(_charges == 1, "charged signal fires")
	check(end.x < start_x, "lord charges in its facing direction")
	var ghosts := get_nodes_in_group(&"lord_afterimages")
	check(ghosts.size() == 4, "charge leaves four afterimages in the world")
	check(player.health == 1000, "afterimages have not exploded yet")
	await create_timer(3.35).timeout
	check(_afterimages == 4, "afterimages_exploded reports four ghosts")
	check(player.health == 980, "afterimages explode for 20 after 3 s")

	# --- direct charge contact (body) ------------------------------------
	player.global_position = boss.global_position + Vector2(30, 0)
	player.health = player.max_health
	check(boss.apply_charge_contact(), "charge contact detects the player")
	check(player.health == 820, "direct charge contact deals 180")

	# --- Laser Eye --------------------------------------------------------
	boss.lasered.connect(_on_lasered)
	player.global_position = boss.global_position + Vector2(80, 0)
	player.health = player.max_health
	_dummy_enemy.global_position = player.global_position
	var beam_target := player.global_position + Vector2(0, -16)
	var fired: int = boss._fire_lasers([beam_target])
	check(fired == 1, "Laser Eye commits one aimed beam")
	check(_lasered == 1, "lasered signal reports the beam count")
	await create_timer(0.95).timeout
	check(player.health == 950, "laser contact deals 50")
	check(_dummy_enemy.health == 500, "laser does not damage enemies")

	# --- Blood Orb --------------------------------------------------------
	boss.orbed.connect(_on_orbed)
	player.global_position = boss.global_position + Vector2(70, 0)
	boss._face_towards(player.global_position.x)
	player.health = player.max_health
	_dummy_enemy.global_position = player.global_position
	boss._fire_orb()
	check(_orbed == 1, "orbed signal fires")
	await create_timer(1.0).timeout
	check(player.health == 900, "Blood Orb explodes for 100")
	check(_dummy_enemy.health == 500, "Blood Orb does not damage enemies")

	# --- Hammer Strike ----------------------------------------------------
	boss.hammered.connect(_on_hammered)
	player.global_position = boss.global_position + Vector2(30, 0)
	player.health = player.max_health
	boss._apply_hammer()
	check(_hammers == 1, "hammered signal fires")
	check(player.health == 800, "Hammer Strike still deals 200")

	# --- Corpse Summon ----------------------------------------------------
	boss.summoned.connect(_on_summoned)
	boss._spawn_corpses()
	await physics_frame
	check(_summons == 6, "Corpse Summon still raises 6 corpses")

	# --- live state-machine smoke (forced, physics running) ---------------
	boss.set_physics_process(true)
	player.global_position = boss.global_position + Vector2(-120, 0)
	player.health = player.max_health
	var ghosts_before := get_nodes_in_group(&"lord_afterimages").size()
	boss._enter_charge()
	await create_timer(1.5).timeout
	var ghosts_after := get_nodes_in_group(&"lord_afterimages").size()
	check(ghosts_after - ghosts_before >= 4,
		"live charge state leaves four afterimages")
	boss._enter_laser()
	await create_timer(1.3).timeout
	check(_lasered >= 1, "live Laser Eye fires")
	boss._enter_orb()
	await create_timer(0.9).timeout
	check(_orbed >= 2, "live Blood Orb fires")

	# --- defence then death ----------------------------------------------
	boss.take_damage(1000, 1.0)
	check(boss.defense_left() == 0, "1000 damage breaks lord defence")
	check(boss.hp == 4000, "defence soaks the hit before HP")
	boss.take_damage(180, 1.0)
	check(boss.hp == 3820, "the next hit reaches lord HP")
	boss.take_damage(9999, 1.0)
	check(boss.dead, "lethal damage still kills the lord")

	finish()


func _on_hammered(_damage: int) -> void:
	_hammers += 1


func _on_summoned(count: int) -> void:
	_summons = count


func _on_charged(_from: Vector2, _to: Vector2) -> void:
	_charges += 1


func _on_afterimages_exploded(count: int) -> void:
	_afterimages = count


func _on_lasered(count: int) -> void:
	_lasered = count


func _on_orbed(_origin: Vector2, _direction: Vector2) -> void:
	_orbed += 1


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("lord skill checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
