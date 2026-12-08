class_name DefensePool
extends RefCounted
## A depletable defence/armor pool.
##
## The designer's sheet says "防御被打光之后，防御消失": defence is damage that
## must be chewed through before health, and once it is gone it stays gone. This
## tiny value object keeps that rule identical for the player and every enemy.

var maximum := 0
var current := 0


func _init(maximum_value: int = 0) -> void:
	maximum = maxi(maximum_value, 0)
	current = maximum


## Apply incoming damage to the pool. Returns the overflow that reaches health.
## A broken pool (0 defence) passes the full amount through.
func absorb(amount: int) -> int:
	if amount <= 0:
		return 0
	if current <= 0:
		return amount
	var taken := mini(current, amount)
	current -= taken
	return amount - taken


## Restore the pool. With no argument it refills to maximum.
func reset(amount: int = -1) -> void:
	current = maximum if amount < 0 else clampi(amount, 0, maximum)


func ratio() -> float:
	return 0.0 if maximum <= 0 else float(current) / float(maximum)


func is_broken() -> bool:
	return current <= 0


func is_full() -> bool:
	return current >= maximum
