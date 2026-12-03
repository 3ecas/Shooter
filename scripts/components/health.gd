class_name Health
extends Node
## Reusable health component. Add as a child named "Health" to anything that
## can take damage; projectiles look for it on the body they hit.

signal damaged(amount: float, current: float)
signal died

@export var max_health: float = 100.0

var current: float
var is_dead: bool = false


func _ready() -> void:
	reset()


func take_damage(amount: float) -> void:
	if is_dead:
		return
	current = maxf(current - amount, 0.0)
	damaged.emit(amount, current)
	if current <= 0.0:
		is_dead = true
		died.emit()


func reset() -> void:
	current = max_health
	is_dead = false
