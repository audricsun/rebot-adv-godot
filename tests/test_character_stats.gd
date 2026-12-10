extends SceneTree
## Headless checks for the designer stat sheet adapter.
##   godot --headless --path . --script res://tests/test_character_stats.gd

var failed := 0


func _initialize() -> void:
	await process_frame

	var stats := root.get_node_or_null("CharacterStats")
	check(stats != null, "CharacterStats autoload exists")
	if stats == null:
		finish()
		return

	var ids: Array = stats.ids()
	for id: String in ["firearm_mutant", "player", "crawler", "flyer",
			"scavenger", "dungeon_worm", "corpse", "corrosive_dragon",
			"binding_lord", "skeleton", "minotaur", "zeus_guard_spear",
			"zeus_guard_blade", "creation_stone", "mist_treant",
			"cloud_carp", "mutant_archer", "tree_king"]:
		check(ids.has(id), "sheet has row '%s'" % id)

	# --- existing cast ----------------------------------------------------
	check(stats.health("player") == 100, "player HP is 100")
	check(stats.defense("player") == 200, "player defence is 200")
	check(stats.melee_attack("player") == 40, "player melee is 40")
	check(stats.ranged_attack("player") == 80, "player ranged is 80")
	check(stats.speed_rating("player") == 20, "player speed rating is 20")
	check(is_equal_approx(stats.move_speed("player"), 118.0),
		"speed rating 20 converts to 118 px/s")

	check(stats.health("firearm_mutant") == 100, "mutant HP is 100")
	check(stats.defense("firearm_mutant") == 100, "mutant defence is 100")
	check(stats.ranged_attack("firearm_mutant") == 30,
		"mutant ranged is 30")

	check(stats.health("crawler") == 2,
		"crawler 0 HP falls back to its previous 2 HP")
	check(stats.health_warning("crawler") != "",
		"crawler 0 HP is flagged in the sheet")
	check(stats.defense("crawler") == 60, "crawler defence is 60")
	check(stats.health("flyer") == 1,
		"flyer 0 HP falls back to its previous 1 HP")

	check(stats.has_infinite_health("scavenger"),
		"scavenger health is infinite")
	check(stats.notes_en("scavenger").to_lower().contains("gem"),
		"scavenger note mentions gem trading")

	# --- new cast ---------------------------------------------------------
	check(stats.health("dungeon_worm") == 10, "worm HP is 10")
	check(stats.defense("dungeon_worm") == 40, "worm defence is 40")
	check(stats.melee_attack("dungeon_worm") == 20, "worm melee is 20")
	check(stats.speed_rating("dungeon_worm") == 10, "worm speed is 10")

	check(stats.health("corpse") == 30, "corpse HP is 30")
	check(stats.defense("corpse") == 0, "corpse defence is 0")
	check(stats.ranged_attack("corpse") == 10, "corpse ranged is 10")

	check(stats.health("corrosive_dragon") == 400, "dragon HP is 400")
	check(stats.defense("corrosive_dragon") == 400, "dragon defence is 400")
	check(stats.role("corrosive_dragon") == "mini_boss",
		"dragon is a mini-boss")
	check(stats.is_boss("corrosive_dragon"), "dragon counts as a boss")

	check(stats.health("binding_lord") == 4000, "boss HP is 4000")
	check(stats.defense("binding_lord") == 1000, "boss defence is 1000")
	check(stats.melee_attack("binding_lord") == 180, "boss melee is 180")
	check(stats.ranged_attack("binding_lord") == 100, "boss ranged is 100")
	check(stats.role("binding_lord") == "boss", "lord is the boss")
	check(stats.skill_damage("binding_lord", &"hammer_strike") == 200,
		"Hammer Strike deals 200")
	check(stats.skill_summon_count("binding_lord", &"corpse_summon") == 6,
		"Corpse Summon raises 6 corpses")
	check(stats.skill_summon_id("binding_lord", &"corpse_summon") == "corpse",
		"Corpse Summon uses the corpse scene id")

	check(stats.display_name("binding_lord") == "Lord of Binding",
		"English display name")
	check(stats.display_name_zh("binding_lord") == "禁锢之主",
		"Chinese display name")

	# --- 雾隐森林 cast ----------------------------------------------------
	check(stats.health("skeleton") == 20, "skeleton HP is 20")
	check(stats.defense("skeleton") == 160, "skeleton defence is 160")
	check(stats.melee_attack("skeleton") == 20, "skeleton melee is 20")
	check(stats.speed_rating("skeleton") == 20, "skeleton speed is 20")

	check(stats.health("minotaur") == 200, "minotaur HP is 200")
	check(stats.melee_attack("minotaur") == 50, "minotaur melee is 50")
	check(stats.ranged_attack("minotaur") == 10, "minotaur ranged is 10")
	check(stats.speed_rating("minotaur") == 20, "minotaur speed is 20")

	check(stats.health("zeus_guard_spear") == 260, "spear guard HP is 260")
	check(stats.defense("zeus_guard_spear") == 0, "spear guard has no pool")
	check(is_equal_approx(stats.shield_damage_reduction("zeus_guard_spear"),
		0.8), "spear guard shield reduction is 80%")

	check(stats.health("zeus_guard_blade") == 200, "blade guard HP is 200")
	check(is_equal_approx(stats.damage_reduction("zeus_guard_blade"), 0.2),
		"blade guard damage reduction is 20%")

	check(stats.has_infinite_health("creation_stone"),
		"creation stone has infinite health")
	check(stats.invulnerable("creation_stone"),
		"creation stone is invulnerable")

	check(stats.health("mist_treant") == 100, "mist treant HP is 100")
	check(stats.defense("mist_treant") == 0, "mist treant defence is 0")
	check(stats.ranged_attack("mist_treant") == 10,
		"mist treant ranged is 10")

	check(stats.health("cloud_carp") == 50, "cloud carp HP is 50")
	check(stats.role("cloud_carp") == "mount", "cloud carp is a mount")
	check(stats.defense("cloud_carp") == 0, "cloud carp defence is 0")

	check(stats.health("mutant_archer") == 100, "archer HP is 100")
	check(stats.ranged_attack("mutant_archer") == 30, "archer ranged is 30")
	check(stats.speed_rating("mutant_archer") == 30, "archer speed is 30")

	check(stats.health("tree_king") == 6000, "Tree King HP is 6000")
	check(stats.defense("tree_king") == 30, "Tree King defence is 30")
	check(stats.role("tree_king") == "boss", "Tree King is a boss")
	check(is_equal_approx(stats.phase_threshold("tree_king"), 0.5),
		"Tree King phase threshold is 50%")
	check(stats.skill_damage("tree_king", &"light_wave") == 130,
		"Light Wave deals 130")
	check(stats.skill_damage("tree_king", &"claw_grab") == 10,
		"Claw Grab deals 10")
	check(stats.skill_damage("tree_king", &"bomb_spit") == 40,
		"Bomb Spit deals 40")
	check(stats.skill_damage("tree_king", &"root_spikes") == 60,
		"Root Spikes deals 60")
	check(stats.skill_damage("tree_king", &"black_claw") == 100,
		"Black Claw deals 100")

	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("character stats checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
