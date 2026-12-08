class_name Enemy
extends CharacterBody2D
## Shared enemy behaviour: gravity, contact damage, hurt stun and death.
## Subclasses implement `_ai(delta)` to set velocity and pick the clip.

@export var max_hp := 2
@export var damage := 1
@export var gravity := 980.0
## Offset from the node origin to the body centre, used for sparks.
@export var hurt_offset := Vector2(0.0, -18.0)
@export var death_clip := &"death"

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var contact: Area2D = $ContactArea

var hp := 0
var dead := false
var player: Node2D

var _stun := 0.0
var _anim := &""


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")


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


func take_damage(amount: int, from_dir: float) -> void:
	if dead:
		return
	hp -= amount
	_stun = 0.16
	velocity = Vector2(from_dir * 130.0, -80.0 if gravity > 0.0 else 0.0)
	_play(&"hurt", true)
	Sfx.play("enemy_hurt", -6.0)
	Combat.hitstop(0.05)
	Combat.shake(0.28)
	if hp <= 0:
		_die()


func _die() -> void:
	dead = true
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
