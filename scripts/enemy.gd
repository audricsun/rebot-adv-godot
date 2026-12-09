class_name Enemy
extends CharacterBody2D
## Shared enemy behaviour: gravity, contact damage, hurt stun and death.
## Subclasses implement `_ai(delta)` to set velocity and pick the clip.

signal died

## Row in data/character_stats.json. The sheet overrides HP/damage/defence.
@export var character_id: StringName = &""
@export var max_hp := 2
@export var damage := 1
## Depletable defence pool; damage hits this before HP.
@export var max_defense := 0
## Fraction of incoming damage ignored (0..1). Percentage armour, not a pool.
@export var damage_reduction := 0.0
## Scene units (e.g. the Creation Stone) can be hit but never lose HP.
@export var invulnerable := false
@export var gravity := 980.0
## Offset from the node origin to the body centre, used for sparks.
@export var hurt_offset := Vector2(0.0, -18.0)
@export var death_clip := &"death"

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var contact: Area2D = $ContactArea

var hp := 0
var defense := 0
var dead := false
var player: Node2D

var _defense := DefensePool.new()
var _stun := 0.0
var _anim := &""


func _ready() -> void:
	add_to_group("enemies")
	_apply_character_stats()
	hp = max_hp
	defense = max_defense
	_defense = DefensePool.new(max_defense)
	player = get_tree().get_first_node_in_group("player")


## Pull HP / melee damage / defence from the designer sheet. Unknown rows and
## missing autoloads keep the exported defaults (useful for isolated tests).
func _apply_character_stats() -> void:
	var stats := get_node_or_null("/root/CharacterStats")
	if stats == null or character_id.is_empty() or not stats.has(character_id):
		return
	max_hp = int(stats.health(character_id))
	damage = int(stats.melee_attack(character_id))
	max_defense = int(stats.defense(character_id))
	damage_reduction = clampf(float(stats.damage_reduction(character_id)),
		0.0, 1.0)
	invulnerable = bool(stats.invulnerable(character_id))


func _physics_process(delta: float) -> void:
	if dead:
		return

	if player == null:
		player = get_tree().get_first_node_in_group("player")

	if gravity > 0.0 and not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 700.0)

	if _stun > 0.0:
		_stun = maxf(_stun - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
	else:
		_ai(delta)

	move_and_slide()

	if player and contact.overlaps_body(player):
		var dx: float = player.global_position.x - global_position.x
		player.take_damage(damage, signf(dx) if absf(dx) > 0.01 else 1.0)


## Subclasses override this to shape velocity and choose a clip.
func _ai(_delta: float) -> void:
	pass


func _play(clip: StringName, force := false) -> void:
	if not force and clip == _anim:
		return
	_anim = clip
	sprite.play(clip)


func hit_point() -> Vector2:
	return global_position + hurt_offset


## Current clip, for tests and debug overlays.
func current_clip() -> StringName:
	return _anim


func take_damage(amount: int, from_dir: float) -> void:
	if dead:
		return
	if invulnerable:
		# Still flash and spark so the hit registers, but no HP is lost.
		_stun = 0.12
		_play(&"hurt", true)
		Sfx.play("enemy_hurt", -8.0)
		Combat.burst(hit_point(), Color("e0a54a"), 3, 55.0)
		return
	var incoming := amount
	if damage_reduction > 0.0:
		incoming = maxi(1, roundi(float(amount) * (1.0 - damage_reduction)))
	# 防御 is a depletable pool: soak damage first, then the overflow hits HP.
	var overflow := _defense.absorb(incoming)
	defense = _defense.current
	_stun = 0.16
	velocity = Vector2(from_dir * 130.0, -80.0 if gravity > 0.0 else 0.0)
	_play(&"hurt", true)
	Sfx.play("enemy_hurt", -6.0)
	Combat.hitstop(0.05)
	Combat.shake(0.28)
	if overflow <= 0:
		# Armour soaked the whole hit.
		Combat.burst(hit_point(), Color("e0a54a"), 4, 70.0)
		return
	hp -= overflow
	if hp <= 0:
		_die()


## Remaining defence, for the HUD and tests.
func defense_left() -> int:
	return _defense.current


## Defence capacity, for the HUD and tests.
func defense_capacity() -> int:
	return _defense.maximum


## 0..1 defence remaining.
func defense_ratio() -> float:
	return _defense.ratio()


func _die() -> void:
	dead = true
	died.emit()
	Combat.baked_fx("spawn/poof", hit_point(), false, get_parent(), 1.8)
	contact.monitoring = false
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", true)
	_play(death_clip, true)
	Sfx.play("enemy_death", -4.0)
	Combat.shake(0.45)
	await sprite.animation_finished
	Combat.burst(hit_point(), Color("ff8a28"), 16, 130.0)
	queue_free()
