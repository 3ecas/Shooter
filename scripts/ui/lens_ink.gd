extends Control
## Ink splattered on the camera "lens" when the player is hit. Each hit
## takes one of the child TextureRect slots (set up in prefabs/ui/hud.tscn),
## drops it somewhere towards the edge of the screen with a random shape,
## size and angle, lets it drip a little and fades it out over `lifetime`.

@export var textures: Array[Texture2D] = []
@export var ink_color: Color = Color(0.95, 0.1, 0.45, 0.85)
## Seconds from the hit until the splat is gone.
@export var lifetime: float = 3.0
## Part of `lifetime` the splat stays fully visible before fading.
@export_range(0.0, 1.0) var hold_fraction: float = 0.35
## Splat size as a fraction of the screen height.
@export var min_size: float = 0.35
@export var max_size: float = 0.6
## Keeps splats out of the middle of the screen (0 = anywhere, 1 = edges only).
@export_range(0.0, 0.9) var center_clearance: float = 0.35
## Pixels a splat slides down while it fades.
@export var drip_distance: float = 40.0

var _next_slot: int = 0


func _ready() -> void:
	GameEvents.player_damaged.connect(splat)
	for slot in _slots():
		slot.modulate.a = 0.0


func splat() -> void:
	var slots := _slots()
	if slots.is_empty() or textures.is_empty():
		return
	# Reuse the oldest slot when they're all busy.
	var slot: TextureRect = slots[_next_slot % slots.size()]
	_next_slot += 1
	if slot.has_meta(&"tween"):
		(slot.get_meta(&"tween") as Tween).kill()

	var screen := size
	var side := screen.y * randf_range(min_size, max_size)
	slot.texture = textures.pick_random()
	slot.size = Vector2(side, side)
	slot.pivot_offset = slot.size * 0.5
	slot.rotation = randf() * TAU
	slot.position = _edge_point(screen) - slot.size * 0.5
	slot.modulate = ink_color

	var tween := slot.create_tween()
	tween.tween_interval(lifetime * hold_fraction)
	var fade := lifetime * (1.0 - hold_fraction)
	tween.tween_property(slot, "modulate:a", 0.0, fade).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(slot, "position:y",
		slot.position.y + drip_distance, fade)
	slot.set_meta(&"tween", tween)


## Random point on screen, pushed away from the centre so the crosshair
## stays readable.
func _edge_point(screen: Vector2) -> Vector2:
	var half := screen * 0.5
	var dir := Vector2.from_angle(randf() * TAU)
	var reach := randf_range(center_clearance, 1.0)
	# Scale the unit direction so it touches the screen rectangle at reach 1.
	var to_edge := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	return half + dir * to_edge * reach


func _slots() -> Array[TextureRect]:
	var out: Array[TextureRect] = []
	for child in get_children():
		if child is TextureRect:
			out.append(child)
	return out
