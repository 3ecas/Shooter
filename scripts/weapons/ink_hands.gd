class_name InkHands
extends Node3D
## The player's weapon: two hands that take turns throwing ink blobs.
## No ammo: every throw adds heat and the hands cool down while you're not
## throwing. Hitting full heat overheats them, locking throwing until heat
## drops below recover_below. The hands themselves (meshes, throw animation,
## release point) are prefabs/weapons/ink_hand.tscn, placed and wired in
## prefabs/weapons/ink_hands.tscn.

@export var projectile_scene: PackedScene
@export var projectile_speed: float = 45.0
## Throws per second while the fire button is held (alternating hands).
@export var fire_rate: float = 8.0
## Colour of the blobs held in the palms (match the projectile's ink_color).
@export var ink_color: Color = Color(0.1, 0.55, 1.0)
## Overrides the sleeve cuff colour; leave empty to keep the hand prefab's.
@export var cuff_material: Material
## Send heat to the HUD. Only the player's hands should; off for the rival.
@export var report_heat: bool = true

@export_group("Heat")
## Heat added per throw (heat runs from 0 to 1).
@export_range(0.0, 1.0) var heat_per_shot: float = 0.05
## Heat lost per second once cooling starts.
@export var cool_rate: float = 0.6
## Seconds after the last throw before cooling starts.
@export var cool_delay: float = 0.3
## Heat lost per second while overheated (no delay).
@export var overheat_cool_rate: float = 0.45
## After overheating, throwing works again once heat drops below this.
@export_range(0.0, 1.0) var recover_below: float = 0.25

@onready var right_hand: InkHand = $RightHand
@onready var left_hand: InkHand = $LeftHand

var heat: float = 0.0
var overheated: bool = false
var _cooldown: float = 0.0
var _since_shot: float = INF
var _right_next: bool = true
var _aim_point: Vector3


func _ready() -> void:
	right_hand.set_ink_color(ink_color)
	left_hand.set_ink_color(ink_color)
	if cuff_material:
		right_hand.set_cuff_material(cuff_material)
		left_hand.set_cuff_material(cuff_material)
	# Deferred so the HUD (later in the tree) is connected before the first update.
	_emit_heat.call_deferred()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_since_shot += delta
	if heat <= 0.0:
		return
	if overheated:
		heat = maxf(heat - overheat_cool_rate * delta, 0.0)
		if heat <= recover_below:
			overheated = false
			GameEvents.weapon_cooled.emit()
	elif _since_shot >= cool_delay:
		heat = maxf(heat - cool_rate * delta, 0.0)
	else:
		return
	_emit_heat()


## Starts a throw with the next hand. The blob leaves the hand a moment
## later, when that hand's animation reaches its release frame.
func try_fire(aim_point: Vector3) -> void:
	_aim_point = aim_point
	if _cooldown > 0.0 or overheated or projectile_scene == null:
		return
	var hand := right_hand if _right_next else left_hand
	if hand.is_throwing():
		return
	_right_next = not _right_next
	_cooldown = 1.0 / fire_rate
	_since_shot = 0.0
	heat = minf(heat + heat_per_shot, 1.0)
	if heat >= 1.0:
		overheated = true
		GameEvents.weapon_overheated.emit()
	_emit_heat()
	hand.throw()


func _on_right_hand_released() -> void:
	_spawn_projectile(right_hand.release_point())


func _on_left_hand_released() -> void:
	_spawn_projectile(left_hand.release_point())


func _spawn_projectile(from: Vector3) -> void:
	var projectile: Projectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	var dir := from.direction_to(_aim_point)
	if dir.is_zero_approx():
		dir = -global_basis.z
	projectile.global_position = from
	projectile.look_at(from + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	projectile.launch(dir * projectile_speed)


func _emit_heat() -> void:
	if report_heat:
		GameEvents.weapon_heat_changed.emit(heat, overheated)
