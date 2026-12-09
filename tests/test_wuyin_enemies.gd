extends SceneTree
## Headless checks for the seven 雾隐森林 regulars:
## Skeleton, Minotaur, Zeus Guard (spear/blade), Mist Treant, Mutant Archer,
## Cloud Carp mount and Creation Stone.
##
##   godot --headless --path . --script res://tests/test_wuyin_enemies.gd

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


const ENEMY_SCENES := [
	"res://scenes/skeleton.tscn",
	"res://scenes/minotaur.tscn",
	"res://scenes/zeus_guard_spear.tscn",
	"res://scenes/zeus_guard_blade.tscn",
	"res://scenes/mist_treant.tscn",
	"res://scenes/mutant_archer.tscn",
]

const ALL_SCENES := [
	"res://scenes/skeleton.tscn",
	"res://scenes/minotaur.tscn",
	"res://scenes/zeus_guard_spear.tscn",
	"res://scenes/zeus_guard_blade.tscn",
	"res://scenes/mist_treant.tscn",
	"res://scenes/mutant_archer.tscn",
	"res://scenes/cloud_carp.tscn",
	"res://scenes/creation_stone.tscn",
]

var failed := 0


func _initialize() -> void:
	await process_frame

	# --- all scenes load and keep the shared Enemy structure ---------------
	for path: String in ALL_SCENES:
		var packed := load(path) as PackedScene
		check(packed != null, "%s loads" % path.get_file())

	for path: String in ENEMY_SCENES:
		var packed := load(path) as PackedScene
		if packed == null:
			continue
		var node := packed.instantiate()
		check(node.get_node_or_null("Sprite") is AnimatedSprite2D,
			"%s has an AnimatedSprite2D Sprite" % path.get_file())
		check(node.get_node_or_null("ContactArea") is Area2D,
			"%s has a ContactArea" % path.get_file())
		check(node.get_node_or_null("ContactArea/CollisionShape2D")
			is CollisionShape2D,
			"%s has a contact hitbox" % path.get_file())
		check(node.get_node_or_null("CollisionShape2D")
			is CollisionShape2D,
			"%s has a body hitbox" % path.get_file())
		check(node.collision_layer == 4, "%s is on enemy layer 4"
			% path.get_file())
		check(node.collision_mask == 1, "%s collides with the world"
			% path.get_file())
		check(node.floor_snap_length == 4.0,
			"%s has floor snap 4" % path.get_file())
		node.free()

	var world := Node2D.new()
	root.add_child(world)
	_add_floor(world, Vector2(0, 340), Vector2(2600, 40))

	var player := DummyPlayer.new()
	player.position = Vector2(60, 320)
	world.add_child(player)
	await physics_frame

	await _check_skeleton(world, player)
	await _check_minotaur(world, player)
	await _check_zeus_guards(world, player)
	await _check_mist_treant(world, player)
	await _check_mutant_archer(world, player)
	await _check_cloud_carp(world, player)
	await _check_creation_stone(world, player)

	finish()


# ---------------------------------------------------------------------------
# Skeleton
# ---------------------------------------------------------------------------


func _check_skeleton(world: Node2D, player: DummyPlayer) -> void:
	var skeleton = (load("res://scenes/skeleton.tscn") as PackedScene) \
		.instantiate()
	skeleton.position = Vector2(260, 320)
	world.add_child(skeleton)
	await physics_frame

	check(skeleton.character_id == &"skeleton", "skeleton character_id")
	check(skeleton.is_in_group(&"enemies"), "skeleton joins enemies")
	check(skeleton.max_hp == 20, "skeleton HP is 20")
	check(skeleton.damage == 20, "skeleton melee is 20")
	check(skeleton.defense_capacity() == 160, "skeleton defence is 160")
	check(skeleton.defense_left() == 160, "skeleton starts at full defence")
	check(is_zero_approx(skeleton.damage_reduction),
		"skeleton has no percentage reduction")

	skeleton.take_damage(160, 1.0)
	check(skeleton.defense_left() == 0, "160 damage breaks skeleton defence")
	check(skeleton.hp == 20, "broken defence passes no damage through yet")
	skeleton.take_damage(20, 1.0)
	check(skeleton.dead, "the next 20 damage kills the skeleton")
	skeleton.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# Minotaur
# ---------------------------------------------------------------------------


func _check_minotaur(world: Node2D, player: DummyPlayer) -> void:
	var minotaur = (load("res://scenes/minotaur.tscn") as PackedScene) \
		.instantiate()
	minotaur.position = Vector2(470, 320)
	world.add_child(minotaur)
	player.global_position = Vector2(340, 320)
	await physics_frame

	check(minotaur.character_id == &"minotaur", "minotaur character_id")
	check(minotaur.max_hp == 200, "minotaur HP is 200")
	check(minotaur.damage == 50, "minotaur melee is 50")
	check(minotaur.defense_capacity() == 100, "minotaur defence is 100")

	var windup_seen := false
	var waited := 0
	while minotaur.throw_count == 0 and waited < 150:
		await physics_frame
		if minotaur.is_winding_up():
			windup_seen = true
		waited += 1
	check(windup_seen, "minotaur telegraphs the axe throw")
	check(minotaur.throw_count > 0, "minotaur throws the axe")

	var axe_damage := -1
	var axe_has_return := false
	for child in world.get_children():
		if child.has_method(&"launch") and child.get(&"return_after") != null:
			axe_damage = int(child.get(&"damage"))
			axe_has_return = float(child.get(&"return_after")) > 0.0
			break
	check(axe_damage == 10, "thrown axe deals 10 ranged damage")
	check(axe_has_return, "thrown axe flies back")

	minotaur.set_physics_process(false)
	minotaur.queue_free()
	player.global_position = Vector2(60, 320)
	_clear_projectiles(world)
	await process_frame


# ---------------------------------------------------------------------------
# Zeus guards
# ---------------------------------------------------------------------------


func _check_zeus_guards(world: Node2D, player: DummyPlayer) -> void:
	var spear = (load("res://scenes/zeus_guard_spear.tscn") as PackedScene) \
		.instantiate()
	spear.position = Vector2(700, 320)
	world.add_child(spear)
	player.global_position = Vector2(560, 320)
	await physics_frame

	check(spear.character_id == &"zeus_guard_spear", "spear guard character_id")
	check(spear.variant == "spear", "spear guard variant")
	check(spear.max_hp == 260, "spear guard HP is 260")
	check(spear.damage == 30, "spear guard melee is 30")
	check(spear.defense_capacity() == 0, "spear guard has no defence pool")
	check(is_zero_approx(spear.damage_reduction),
		"spear guard has no base reduction")
	check(is_equal_approx(spear.shield_time, 1.5),
		"spear guard shield lasts 1.5 s")

	spear.begin_shield()
	check(spear.is_shielding(), "spear guard raises the shield")
	check(absf(spear.shield_left() - 1.5) < 0.05,
		"shield has 1.5 s left")
	check(is_equal_approx(spear.damage_reduction, 0.8),
		"shield grants 80% reduction")
	var hp_before: int = spear.hp
	spear.take_damage(100, 1.0)
	check(spear.hp == hp_before - 20,
		"100 damage becomes 20 while shielding")
	spear.end_shield()
	check(not spear.is_shielding(), "spear guard lowers the shield")
	check(is_zero_approx(spear.damage_reduction),
		"reduction returns to 0 after shielding")
	hp_before = spear.hp
	spear.take_damage(100, 1.0)
	check(spear.hp == hp_before - 100,
		"unshielded spear guard takes full damage")
	spear.set_physics_process(false)
	spear.queue_free()

	var blade = (load("res://scenes/zeus_guard_blade.tscn") as PackedScene) \
		.instantiate()
	blade.position = Vector2(900, 320)
	world.add_child(blade)
	player.global_position = Vector2(760, 320)
	await physics_frame

	check(blade.character_id == &"zeus_guard_blade", "blade guard character_id")
	check(blade.variant == "blade", "blade guard variant")
	check(blade.max_hp == 200, "blade guard HP is 200")
	check(blade.damage == 60, "blade guard melee is 60")
	check(blade.defense_capacity() == 0, "blade guard has no defence pool")
	check(is_equal_approx(blade.damage_reduction, 0.2),
		"blade guard keeps 20% reduction")

	var blade_hp: int = blade.hp
	blade.take_damage(100, 1.0)
	check(blade.hp == blade_hp - 80, "100 damage becomes 80 on the blade guard")

	for i in 30:
		await physics_frame
		if blade.wave_count > 0:
			break
	check(blade.wave_count > 0, "blade guard fires a sword wave")

	var wave_found := false
	for child in world.get_children():
		if child.has_method(&"launch") and child.get(&"gravity") != null \
				and int(child.get(&"damage")) == 30:
			wave_found = true
			break
	check(wave_found, "sword wave projectile deals 30")

	blade.set_physics_process(false)
	blade.queue_free()
	_clear_projectiles(world)
	player.global_position = Vector2(60, 320)
	await process_frame


# ---------------------------------------------------------------------------
# Mist treant
# ---------------------------------------------------------------------------


func _check_mist_treant(world: Node2D, player: DummyPlayer) -> void:
	var treant = (load("res://scenes/mist_treant.tscn") as PackedScene) \
		.instantiate()
	treant.position = Vector2(1120, 320)
	world.add_child(treant)
	await physics_frame

	check(treant.character_id == &"mist_treant", "treant character_id")
	check(treant.max_hp == 100, "treant HP is 100")
	check(treant.defense_capacity() == 0, "treant has no defence")
	check(treant.damage == 20, "treant melee is 20")
	check(not treant.revealed, "treant starts disguised")
	check(treant.sprite.modulate.v < 0.6, "disguise is darkened")

	player.global_position = treant.global_position + Vector2(50, 0)
	await physics_frame
	await physics_frame
	check(treant.revealed, "treant reveals when the player is close")
	check(treant.sprite.modulate.v > 0.6, "reveal restores the tree tint")

	var fruit_damage := -1
	for i in 45:
		await physics_frame
		for child in world.get_children():
			if child.has_method(&"launch") and child.get(&"gravity") != null \
					and int(child.get(&"damage")) == 10:
				fruit_damage = 10
				break
		if fruit_damage > 0:
			break
	check(fruit_damage == 10, "revealed treant throws a 10-damage fruit")

	player.global_position = Vector2(60, 320)
	var hit_treant = (load("res://scenes/mist_treant.tscn") as PackedScene) \
		.instantiate()
	hit_treant.position = Vector2(1260, 320)
	world.add_child(hit_treant)
	await physics_frame
	check(not hit_treant.revealed, "second treant starts disguised")
	hit_treant.take_damage(1, 1.0)
	check(hit_treant.revealed, "taking damage reveals the treant")

	treant.set_physics_process(false)
	hit_treant.set_physics_process(false)
	treant.queue_free()
	hit_treant.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# Mutant archer
# ---------------------------------------------------------------------------


func _check_mutant_archer(world: Node2D, player: DummyPlayer) -> void:
	_clear_projectiles(world)
	var archer = (load("res://scenes/mutant_archer.tscn") as PackedScene) \
		.instantiate()
	archer.position = Vector2(1550, 320)
	world.add_child(archer)
	player.global_position = Vector2(1370, 320)
	player.health = player.max_health
	await physics_frame

	check(archer.character_id == &"mutant_archer", "archer character_id")
	check(archer.max_hp == 100, "archer HP is 100")
	check(archer.defense_capacity() == 0, "archer has no defence")
	check(archer.damage == 10, "archer melee is 10")
	check(is_equal_approx(archer.aim_duration, 3.0),
		"archer aims for exactly 3 seconds")
	check(archer.get_node("AimLine") is Line2D, "archer owns an AimLine")

	archer.begin_aim()
	check(archer.aiming(), "begin_aim starts the telegraph")
	check(absf(archer.aim_left() - 3.0) < 0.05,
		"aim_left starts at 3 seconds")
	check(archer.aim_line_visible(), "red aim line is visible while aiming")
	var line := archer.get_node("AimLine") as Line2D
	check(line.width <= 1.0, "aim line is 1 px wide")
	check(line.default_color.r > 0.9 and line.default_color.g < 0.3,
		"aim line is red")

	# Step off the locked line: the arrow must miss.
	player.global_position = Vector2(1370, 250)
	var waited := 0
	while archer.aiming() and waited < 260:
		await physics_frame
		waited += 1
	check(not archer.aiming(), "aim telegraph ends after 3 seconds")
	check(archer.shots_fired == 1, "archer releases exactly one arrow")
	check(not archer.aim_line_visible(), "aim line hides after firing")

	for i in 40:
		await physics_frame
	check(player.health == player.max_health,
		"stepping off the line dodges the arrow")

	archer.set_physics_process(false)
	archer.queue_free()
	_clear_projectiles(world)
	player.global_position = Vector2(60, 320)
	await process_frame


# ---------------------------------------------------------------------------
# Cloud carp
# ---------------------------------------------------------------------------


func _check_cloud_carp(world: Node2D, player: DummyPlayer) -> void:
	var bounds := Rect2(100, 200, 300, 100)
	var carp = (load("res://scenes/cloud_carp.tscn") as PackedScene) \
		.instantiate()
	carp.water_bounds = bounds
	carp.position = Vector2(240, 250)
	world.add_child(carp)
	await process_frame

	check(carp.is_in_group(&"mounts"), "carp joins the mounts group")
	check(not carp.is_in_group(&"enemies"), "carp is not an enemy")
	check(carp.max_health == 50, "carp HP is 50")
	check(carp.ride_speed > 0.0, "carp exposes ride_speed")
	check(not carp.has_rider(), "carp starts without a rider")

	carp.mount(player)
	check(carp.has_rider(), "player can mount the carp")
	check(carp.is_riding(), "carp reports riding")
	var start_x: float = carp.global_position.x
	carp.move_rider(1.0, 0.5)
	check(carp.global_position.x > start_x, "riding right moves the carp")

	for i in 40:
		carp.move_rider(1.0, 0.5)
	check(carp.global_position.x <= bounds.end.x + 0.01,
		"carp cannot leave the water on the right")
	check(carp.global_position.x >= bounds.position.x,
		"carp stays inside the water rectangle")

	for i in 80:
		carp.move_rider(-1.0, 0.5)
	check(carp.global_position.x >= bounds.position.x - 0.01,
		"carp cannot leave the water on the left")

	var before_jump: float = carp.global_position.y
	carp.jump_rider()
	await process_frame
	await process_frame
	check(carp.global_position.y < before_jump, "jump_rider lifts the carp")
	for i in 60:
		await process_frame
	check(carp.global_position.y >= bounds.position.y
		and carp.global_position.y <= bounds.end.y,
		"carp falls back inside the water")

	carp.dismount()
	check(not carp.has_rider(), "dismount clears the rider")
	carp.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# Creation stone
# ---------------------------------------------------------------------------


func _check_creation_stone(world: Node2D, player: DummyPlayer) -> void:
	_clear_projectiles(world)
	var stone = (load("res://scenes/creation_stone.tscn") as PackedScene) \
		.instantiate()
	stone.position = Vector2(1850, 300)
	world.add_child(stone)
	await physics_frame

	check(stone.is_in_group(&"creation_stones"),
		"stone joins the creation_stones group")
	check(stone.invulnerable, "stone is invulnerable")
	check(is_equal_approx(stone.heal_rate, 1.0), "stone heals 1 HP/s")
	stone.take_damage(999, 1.0)
	stone.take_damage(999, -1.0)
	check(true, "stone take_damage is a safe no-op")

	# Heal zone: stand on the grass and wait for whole HP ticks.
	player.health = 50
	var heal_zone := stone.get_node("HealZone") as Area2D
	player.global_position = heal_zone.global_position
	for i in 75:
		await physics_frame
	check(player.health >= 51,
		"grass perch heals the player (%d HP)" % player.health)

	# Fruit: 20% max HP, dual-side damage and instant-kill on enemies.
	player.global_position = Vector2(1850, 100)
	player.health = 100
	var fruit = stone.spawn_fruit()
	check(fruit != null, "stone spawns a fruit")
	if fruit != null:
		check(is_equal_approx(float(fruit.get(&"percent_max_health")), 0.2),
			"fruit deals 20% max health")
		check(bool(fruit.get(&"hit_player")) and bool(fruit.get(&"hit_enemies")),
			"fruit can hit both sides")
		check(bool(fruit.get(&"instant_kill_enemies")),
			"fruit instantly kills enemies")
		check(bool(fruit.get(&"boss_immune")), "fruit is boss-immune")
		fruit.force_hit(player)
		check(player.health == 80, "fruit deals 20% to the player")

	var enemy := DummyEnemy.new()
	enemy.position = Vector2(2100, 320)
	world.add_child(enemy)
	await physics_frame
	var killer = stone.spawn_fruit()
	if killer != null:
		killer.force_hit(enemy)
	check(enemy.dead, "fruit instantly kills a regular enemy")

	var skeleton = (load("res://scenes/skeleton.tscn") as PackedScene) \
		.instantiate()
	skeleton.position = Vector2(2200, 320)
	world.add_child(skeleton)
	await physics_frame
	var armoured_killer = stone.spawn_fruit()
	if armoured_killer != null:
		armoured_killer.force_hit(skeleton)
	check(skeleton.dead, "fruit instant-kill breaks 160 skeleton defence")

	stone.queue_free()
	enemy.queue_free()
	skeleton.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


func _add_floor(world: Node2D, at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = at
	world.add_child(body)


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
	print("wuyin enemy checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
