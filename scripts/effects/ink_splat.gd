class_name InkSplat
extends Decal
## Ink stain projected onto whatever a projectile hit. The projectile parents
## it to the hit body (so stains ride along on moving enemies) and calls
## place(). Old stains fade out, and only max_splats exist at once.

@export var textures: Array[Texture2D] = []
@export var min_size: float = 0.5
@export var max_size: float = 0.9
## Projection depth along the surface normal.
@export var depth: float = 0.3
## Seconds before the stain starts fading.
@export var lifetime: float = 25.0
@export var fade_time: float = 2.0
## Oldest stains are removed beyond this count.
@export var max_splats: int = 150

static var _live: Array[Decal] = []


func _ready() -> void:
	_live.append(self)
	while _live.size() > max_splats:
		var oldest: Decal = _live.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	get_tree().create_timer(lifetime, false).timeout.connect(_fade_out)


func _exit_tree() -> void:
	_live.erase(self)


## Centres the stain on `point`, facing out along `normal`, tinted `color`.
func place(point: Vector3, normal: Vector3, color: Color) -> void:
	if not textures.is_empty():
		texture_albedo = textures.pick_random()
	var s := randf_range(min_size, max_size)
	size = Vector3(s, depth, s)
	modulate = color
	# A Decal projects along its local -Y, so point +Y out of the surface.
	var b := basis_from_up(normal).rotated(normal, randf() * TAU)
	global_transform = Transform3D(b, point)


func _fade_out() -> void:
	var tween := create_tween()
	tween.tween_property(self, "albedo_mix", 0.0, fade_time)
	tween.tween_callback(queue_free)


## Orthonormal basis whose Y axis is `up`.
static func basis_from_up(up: Vector3) -> Basis:
	up = up.normalized()
	var ref := Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD
	var x := up.cross(ref).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)
