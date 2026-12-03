class_name Enemy
extends CharacterBody3D
## Shared enemy behaviour: notice the player, path to them over the navmesh
## (NavigationAgent3D), face them, and hand over to the subclass's attack
## when in position. Takes damage via the child Health node, flashes, breaks
## and respawns at its start point. Nodes and signal wiring live in the prefab.

enum State { IDLE, CHASE, ATTACK }

@export_group("Senses")
## Starts hunting the player inside this distance (no line of sight needed).
@export var detect_range: float = 30.0
## Gives up the hunt past this distance.
@export var lose_range: float = 45.0

@export_group("Movement")
@export var move_speed: float = 4.0
@export var acceleration: float = 10.0
@export var turn_speed: float = 8.0
## Seconds between path updates while chasing.
@export var repath_interval: float = 0.25

@export_group("Combat")
@export var attack_range: float = 2.0
@export var points: int = 25

@export_group("Feedback")
## Mesh that flashes when hit and marks where the break effect spawns.
@export var flash_mesh: MeshInstance3D
@export var hit_flash_material: Material
@export var hit_flash_time: float = 0.08
@export var break_effect: PackedScene

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var health: Health = $Health
@onready var respawn_timer: Timer = $RespawnTimer

var state: State = State.IDLE
var player: Node3D

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _repath_left: float = 0.0
var _spawn_transform: Transform3D


func _ready() -> void:
	_spawn_transform = global_transform


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D
	var dist := INF if player == null else global_position.distance_to(player.global_position)
	_update_state(dist)

	var move_dir := Vector3.ZERO
	match state:
		State.CHASE:
			move_dir = _chase_direction(delta)
			if move_dir != Vector3.ZERO:
				_face(move_dir, delta)
		State.ATTACK:
			_face(player.global_position - global_position, delta)
			_attack(delta)
			move_dir = _attack_move_direction(delta)

	var target := move_dir * move_speed
	var t := clampf(acceleration * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, target.x, t)
	velocity.z = lerpf(velocity.z, target.z, t)
	move_and_slide()


func _update_state(dist: float) -> void:
	match state:
		State.IDLE:
			if dist <= detect_range:
				state = State.CHASE
		State.CHASE:
			if dist > lose_range:
				state = State.IDLE
			elif _in_attack_position(dist):
				state = State.ATTACK
		State.ATTACK:
			if not _in_attack_position(dist) and not _is_busy():
				state = State.CHASE


func _chase_direction(delta: float) -> Vector3:
	_repath_left -= delta
	if _repath_left <= 0.0:
		_repath_left = repath_interval
		nav_agent.target_position = player.global_position
	if nav_agent.is_navigation_finished():
		return Vector3.ZERO
	var dir := nav_agent.get_next_path_position() - global_position
	dir.y = 0.0
	return dir.normalized()


func _face(direction: Vector3, delta: float) -> void:
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return
	var yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, yaw, clampf(turn_speed * delta, 0.0, 1.0))


## True when the enemy can see `point` (nothing on the world layer in between).
func has_line_of_sight(from: Vector3, point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, point, 1) # layer 1 = world
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# --- Overridden by ranged_enemy.gd / melee_enemy.gd ---------------------------

func _in_attack_position(dist: float) -> bool:
	return dist <= attack_range


## Called every physics frame while in the ATTACK state.
func _attack(_delta: float) -> void:
	pass


## Where to move while attacking (default: stand still).
func _attack_move_direction(_delta: float) -> Vector3:
	return Vector3.ZERO


## While true the enemy stays in ATTACK (e.g. mid sword swing).
func _is_busy() -> bool:
	return false


## Called on death and respawn so subclasses can cancel attacks.
func _reset_attack() -> void:
	pass


# --- Health / respawn (wired in the prefab) -----------------------------------

func _on_damaged(_amount: float, _current: float) -> void:
	# Getting shot always makes the enemy come for you.
	if state == State.IDLE:
		state = State.CHASE
	if hit_flash_material == null or flash_mesh == null:
		return
	flash_mesh.material_override = hit_flash_material
	await get_tree().create_timer(hit_flash_time).timeout
	if is_instance_valid(flash_mesh):
		flash_mesh.material_override = null


func _on_died() -> void:
	GameEvents.enemy_killed.emit(points)
	if break_effect:
		var fx: Node3D = break_effect.instantiate()
		get_tree().current_scene.add_child(fx)
		fx.global_position = flash_mesh.global_position if flash_mesh else global_position
	_reset_attack()
	_set_active(false)
	respawn_timer.start()


func _on_respawn_timer_timeout() -> void:
	respawn()


## Back to the starting spot with full health, active again.
func respawn() -> void:
	respawn_timer.stop()
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	state = State.IDLE
	health.reset()
	_reset_attack()
	_set_active(true)


func _set_active(active: bool) -> void:
	visible = active
	$CollisionShape3D.set_deferred("disabled", not active)
