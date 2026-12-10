extends SceneTree
## Verify every effect id used by the 雾隐森林 integration exists in pixelfx.
##   godot --headless --path . --script res://tests/test_effect_ids.gd

const USED := [
	"spawn/respawn-beam",
	"moves/dash-strike",
	"projectiles/muzzle-shotgun",
	"projectiles/homing-missile",
	"lightning/charge-up",
	"lightning/thunderclap",
	"explosions/grenade",
	"scifi/jetpack",
	"melee/sword-slash",
	"melee/heavy-cleave",
	"melee/hammer-smash",
	"projectiles/cannonball",
	"impacts/shield-block",
	"melee/thrust",
	"melee/double-slash",
	"projectiles/energy-disc",
	"nature/leaf-storm",
	"nature/vine-whip",
	"fire/fire-breath",
	"spawn/summon-rise",
	"spawn/shatter-death",
	"impacts/hit-spark",
	"moves/arrow-shot",
	"projectiles/arrow",
	"projectiles/muzzle-smg",
	"projectiles/plasma-shot",
	"projectiles/laser-bolt",
	"arcane/arcane-orb",
	"ui/coin-collect",
	"water/ripples",
	"water/splash",
	"holy/heal",
	"shadow/dark-explosion",
	"arcane/arcane-beam",
	"melee/claw-swipe",
	"nature/earth-spike",
	"shadow/grasping-hands",
	"explosions/big-explosion",
	"weather/fog",
	"weather/fireflies",
	"weather/falling-leaves",
	"fire/campfire",
	"fire/torch",
	"custom/thorn-lash",
	"custom/prismatic-cleave",
	"custom/root-eruption",
]

var failed := 0


func _initialize() -> void:
	await process_frame
	var fx := root.get_node_or_null("FxLib")
	check(fx != null, "FxLib autoload exists")
	if fx:
		fx.call(&"preload_all")
		for id: String in USED:
			check(bool(fx.call(&"has_effect", id)),
				"effect exists: %s" % id)
	finish()


func check(ok: bool, label: String) -> void:
	if ok:
		print("ok   ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func finish() -> void:
	print("effect id checks failed: %d" % failed)
	quit(1 if failed > 0 else 0)
