class_name MeleeEnemy
extends Enemy
## Hunts the player and swings its sword when close. The swing is the
## "swing" animation in the prefab's AnimationPlayer; a method track in that
## animation calls _deal_hit() at the moment the blade comes down.

@export_group("Sword")
@export var damage: float = 15.0
@export var stun_duration: float = 1.0
## Horizontal shove applied to the player on hit.
@export var knockback: float = 6.0
## The player must be this close when the blade lands to get hit.
@export var hit_range: float = 2.4
## Cosine of the half-angle in front of the enemy that the swing covers.
@export_range(-1.0, 1.0) var hit_arc_dot: float = 0.3
## Seconds between the end of one swing and the start of the next.
@export var swing_cooldown: float = 0.8

@onready var anim: AnimationPlayer = $AnimationPlayer

var _cooldown: float = 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	super(delta)


func _attack(_delta: float) -> void:
	if _cooldown > 0.0 or _is_busy():
		return
	anim.play("swing")
	_cooldown = anim.current_animation_length + swing_cooldown


func _is_busy() -> bool:
	return anim.is_playing() and anim.current_animation == "swing"


func _deal_hit() -> void:
	if target == null or health.is_dead:
		return
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	if to_target.length() > hit_range:
		return
	if -global_basis.z.dot(to_target.normalized()) < hit_arc_dot:
		return
	var target_health := target.get_node_or_null("Health") as Health
	if target_health:
		target_health.take_damage(damage)
	if target.has_method(&"stun"):
		target.call("stun", stun_duration, to_target.normalized() * knockback + Vector3.UP * 2.0)


func _reset_attack() -> void:
	_cooldown = 0.0
	anim.play("RESET")
	anim.advance(0.0)
