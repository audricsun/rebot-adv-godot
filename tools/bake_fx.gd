extends SceneTree
## Bakes the combat pixelfx effects into single-row PNG sheets at dev time, so
## levels load instantly and combat never bakes. Run:
##   godot --headless --path . --script res://tools/bake_fx.gd
## Then import the PNGs.

const Baker := preload("res://addons/pixelfx/bake/baker.gd")
const Px := preload("res://addons/pixelfx/core/px.gd")

const SPECS := [
	{
		"id": "projectiles/muzzle-shotgun",
		"slug": "muzzle_shotgun",
		# Keep the flash and the start of the smoke; skip the long tail that
		# would leave a grey cloud hanging after every shell.
		"max_frames": 40,
		"options": {"palette": Px.PAL["ice"], "height": 13},
	},
	{
		"id": "spawn/poof",
		"slug": "poof_fire",
		"options": {"palette": Px.PAL["fire"]},
	},
	{
		"id": "impacts/hit-spark",
		"slug": "hit_spark_ice",
		"options": {"palette": Px.PAL["ice"]},
	},
	# --- Boss skill replacements -------------------------------------------
	# Dragon Claw Swipe: three claw marks rake in front of the boss.
	{
		"id": "melee/claw-swipe",
		"slug": "claw_swipe",
		"options": {},
	},
	# Dragon Corrosive Breath: fire breath recoloured to acid green, attached
	# to the mouth and freed when the sweep ends.
	{
		"id": "fire/fire-breath",
		"slug": "fire_breath_poison",
		"options": {"palette": Px.PAL["poison"]},
	},
	# Dragon fire patch eruption: the first beat of the flame pillar, green.
	{
		"id": "fire/flame-pillar",
		"slug": "flame_pillar_poison",
		"max_frames": 30,
		"options": {"palette": Px.PAL["poison"], "height": 70},
	},
	# Dragon Pounce / Lord afterimage detonation: a punchy critical hit.
	{
		"id": "impacts/crit-hit",
		"slug": "crit_hit",
		"options": {},
	},
	# Lord Hammer Strike: the hammer slams in front of the boss.
	{
		"id": "melee/hammer-smash",
		"slug": "hammer_smash_blood",
		"max_frames": 30,
		"options": {"palette": Px.PAL["blood"]},
	},
	# Lord Corpse Summon: shadow arms claw up out of the ground.
	{
		"id": "shadow/grasping-hands",
		"slug": "grasping_hands_blood",
		"max_frames": 36,
		"options": {"palette": Px.PAL["blood"]},
	},
	# Lord Blood Orb: a recirculating fireball trails the projectile.
	{
		"id": "fire/fireball",
		"slug": "fireball_blood",
		"options": {"palette": Px.PAL["blood"]},
	},
	{
		"id": "spawn/respawn-beam",
		"slug": "respawn_beam",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "moves/dash-strike",
		"slug": "dash_strike",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "lightning/charge-up",
		"slug": "charge_up",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "lightning/thunderclap",
		"slug": "thunderclap",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "explosions/grenade",
		"slug": "grenade",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "scifi/jetpack",
		"slug": "jetpack",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "projectiles/homing-missile",
		"slug": "homing_missile",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "melee/sword-slash",
		"slug": "sword_slash",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "melee/heavy-cleave",
		"slug": "heavy_cleave",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "projectiles/cannonball",
		"slug": "cannonball",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "impacts/shield-block",
		"slug": "shield_block",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "melee/thrust",
		"slug": "thrust",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "melee/double-slash",
		"slug": "double_slash",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "projectiles/energy-disc",
		"slug": "energy_disc",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "nature/leaf-storm",
		"slug": "leaf_storm",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "nature/vine-whip",
		"slug": "vine_whip",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "moves/arrow-shot",
		"slug": "arrow_shot",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "projectiles/arrow",
		"slug": "arrow",
		"max_frames": 18,
		"options": {},
	},
	{
		"id": "water/ripples",
		"slug": "water_ripples",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "water/splash",
		"slug": "water_splash",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "holy/heal",
		"slug": "holy_heal",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "shadow/dark-explosion",
		"slug": "dark_explosion",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "arcane/arcane-beam",
		"slug": "arcane_beam",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "nature/earth-spike",
		"slug": "earth_spike",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "explosions/big-explosion",
		"slug": "big_explosion",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "spawn/shatter-death",
		"slug": "shatter_death",
		"max_frames": 36,
		"options": {},
	},
	{
		"id": "weather/fog",
		"slug": "weather_fog",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "weather/fireflies",
		"slug": "weather_fireflies",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "weather/falling-leaves",
		"slug": "weather_leaves",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "fire/campfire",
		"slug": "campfire",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "fire/torch",
		"slug": "torch",
		"max_frames": 24,
		"options": {},
	},
	{
		"id": "custom/thorn-lash",
		"slug": "custom_thorn_lash",
		"max_frames": 30,
		"options": {},
	},
	{
		"id": "custom/prismatic-cleave",
		"slug": "custom_prismatic_cleave",
		"max_frames": 30,
		"options": {},
	},
	{
		"id": "custom/root-eruption",
		"slug": "custom_root_eruption",
		"max_frames": 30,
		"options": {},
	},
]

const OUT_DIR := "res://assets/fx/baked"
const DATA_PATH := "res://scripts/baked_fx_data.gd"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var entries: Array[String] = []

	for spec: Dictionary in SPECS:
		var mod := load("res://addons/pixelfx/fx/%s.gd" % spec.id) as Script
		if mod == null:
			push_error("missing effect " + str(spec.id))
			continue
		var opts: Dictionary = spec.options
		var baked := Baker.bake(mod, opts, "")
		var w: int = baked.size.x
		var h: int = baked.size.y
		var n: int = baked.n
		if spec.has("max_frames"):
			n = mini(n, int(spec.max_frames))
		var sheet := Image.create(w * n, h, false, Image.FORMAT_RGBA8)
		for i in n:
			sheet.blit_rect(baked.combined[i], Rect2i(0, 0, w, h), Vector2i(i * w, 0))
		var png := "%s/%s.png" % [OUT_DIR, spec.slug]
		var err := sheet.save_png(ProjectSettings.globalize_path(png))
		if err != OK:
			push_error("save failed " + png)
		var origin: Vector2i = baked.origin
		entries.append(
			'\t"%s": {\n\t\t"texture": preload("%s"),\n\t\t"frames": %d,\n\t\t"fps": %.1f,\n\t\t"loop": %s,\n\t\t"origin": Vector2(%d, %d),\n\t},'
			% [spec.id, png, n, baked.fps, "true" if baked.loop else "false",
				origin.x, origin.y])
		print("baked %s -> %s (%d frames, %dx%d, %dpx wide)"
			% [spec.id, png, n, w, h, w * n])

	var f := FileAccess.open(ProjectSettings.globalize_path(DATA_PATH), FileAccess.WRITE)
	f.store_string("extends RefCounted\n")
	f.store_string("## Generated by tools/bake_fx.gd. Do not edit.\n")
	f.store_string("const FX := {\n")
	f.store_string("\n".join(entries))
	f.store_string("\n}\n")
	f.close()
	print("wrote ", DATA_PATH)
	quit()
