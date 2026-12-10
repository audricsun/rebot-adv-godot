extends Node
## Central access to the 244-effect pixelfx library plus 3 custom attacks.
##
## `preload_all()` loads every effect script once at scene load so the first
## combat frame never pays for a resource lookup. `play()`/`loop()` create a
## PixelFx2D (baked mode, cached by the library) and free one-shots themselves.
## `warm_effects()` additionally bakes the frame tracks for a curated list of
## short effects used by a level, avoiding the first-play bake hitch.

const Registry := preload("res://addons/pixelfx/fx/registry.gd")

## Effects that can be triggered during a run. The loading screen bakes capped
## frame tracks for these once, so gameplay never pays the first-play cost.
const CUSTOM_FX := [
	"custom/thorn-lash",
	"custom/prismatic-cleave",
	"custom/root-eruption",
]

const GAMEPLAY_FX := [
	"custom/thorn-lash",
	"custom/prismatic-cleave",
	"custom/root-eruption",
	"spawn/respawn-beam",
	"moves/dash-strike",
	"lightning/charge-up",
	"lightning/thunderclap",
	"explosions/grenade",
	"scifi/jetpack",
	"projectiles/muzzle-shotgun",
	"projectiles/homing-missile",
	"melee/sword-slash",
	"melee/heavy-cleave",
	"projectiles/cannonball",
	"impacts/shield-block",
	"melee/thrust",
	"melee/double-slash",
	"projectiles/energy-disc",
	"nature/leaf-storm",
	"nature/vine-whip",
	"moves/arrow-shot",
	"projectiles/arrow",
	"water/ripples",
	"water/splash",
	"holy/heal",
	"shadow/dark-explosion",
	"arcane/arcane-beam",
	"melee/claw-swipe",
	"nature/earth-spike",
	"shadow/grasping-hands",
	"explosions/big-explosion",
	"spawn/shatter-death",
	"weather/fog",
	"weather/fireflies",
	"weather/falling-leaves",
	"fire/campfire",
	"fire/torch",
]
const PixelFx2DNode := preload("res://addons/pixelfx/nodes/pixel_fx_2d.gd")
const Baker := preload("res://addons/pixelfx/bake/baker.gd")
const BakedData := preload("res://scripts/baked_fx_data.gd")

var _scripts: Dictionary = {}
var _loaded_all := false
var _warmed: Dictionary = {}


func preload_all() -> int:
	if _loaded_all:
		return _scripts.size()
	for id: String in Registry.ids():
		var info: Dictionary = Registry.EFFECTS.get(id, {})
		var path := String(info.get("path", ""))
		if path.is_empty() or _scripts.has(id):
			continue
		var script: Script = load(path) as Script
		if script != null:
			_scripts[id] = script
	for id: String in CUSTOM_FX:
		if _scripts.has(id):
			continue
		var script: Script = load("res://addons/pixelfx/fx/%s.gd" % id) as Script
		if script != null:
			_scripts[id] = script
	_loaded_all = _scripts.size() >= Registry.ids().size() + CUSTOM_FX.size()
	return _scripts.size()


func loaded_count() -> int:
	return _scripts.size()


func effect_count() -> int:
	return Registry.ids().size() + CUSTOM_FX.size()


func has_effect(id: String) -> bool:
	return _scripts.has(id)


## Create a one-shot effect. Returns the PixelFx2D node, or null on bad input.
func play(id: String, pos: Vector2, parent: Node = null, flip := false,
		fx_scale := 1.0, options: Dictionary = {}, z := 6) -> Node2D:
	return _spawn(id, pos, parent, flip, fx_scale, options, true, z)


## Create a continuous/loop effect. The caller owns the returned node.
func loop_effect(id: String, pos: Vector2, parent: Node = null, flip := false,
		fx_scale := 1.0, options: Dictionary = {}, z := -1) -> Node2D:
	return _spawn(id, pos, parent, flip, fx_scale, options, false, z)


func _spawn(id: String, pos: Vector2, parent: Node, flip: bool,
		fx_scale: float, options: Dictionary, free_when_done: bool,
		z: int) -> Node2D:
	if id.is_empty():
		return null
	var host: Node = parent
	if host == null:
		host = get_tree().current_scene
	if host == null:
		host = self

	# Offline-baked sheets are the fast path: no CPU simulation or first-play
	# baking during the run. The tool is tools/bake_fx.gd.
	if BakedData.FX.has(id) and options.is_empty():
		var combat := get_node_or_null("/root/Combat")
		if combat != null:
			var baked = combat.call(&"baked_fx", id, pos, flip, host,
				1.0, fx_scale)
			if baked != null:
				baked.z_index = z
				baked.set_meta(&"fx_id", id)
				return baked as Node2D

	# Fallback for effects that have not been baked yet (codex previews, etc.).
	var fx = PixelFx2DNode.new()
	fx.effect = id
	fx.flip = flip
	fx.scale = Vector2(fx_scale, fx_scale)
	fx.options = options
	fx.free_when_done = free_when_done
	fx.z_index = z
	fx.set_meta(&"fx_id", id)
	host.add_child(fx)
	fx.global_position = pos
	return fx


## Bake every frame of a short one-shot effect and store it in PixelFx2D's
## shared cache. Long loops are skipped by the caller's curated list.
func warm_effect(id: String, flip := false, options: Dictionary = {},
		max_frames := 0) -> bool:
	if not _scripts.has(id):
		preload_all()
	var script: Script = _scripts.get(id) as Script
	if script == null:
		return false
	var opts := options.duplicate()
	if flip:
		opts["flip"] = true
	var path := script.resource_path
	var key := "%s|%s|%s" % [path, JSON.stringify(opts), ""]
	if PixelFx2DNode._cache.has(key):
		_warmed[key] = true
		return true
	var track = Baker.track(script, opts, "")
	if max_frames > 0:
		track.n = mini(track.n, max_frames)
	for i in track.n:
		track.get_textures(i)
	PixelFx2DNode._cache[key] = track
	_warmed[key] = true
	return true


func warm_effects(ids: PackedStringArray, max_frames := 0) -> int:
	var count := 0
	for id in ids:
		if warm_effect(String(id), false, {}, max_frames):
			count += 1
		if warm_effect(String(id), true, {}, max_frames):
			count += 1
	return count


func warmed_count() -> int:
	return _warmed.size()
