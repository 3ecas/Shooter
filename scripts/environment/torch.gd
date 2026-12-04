class_name Torch
extends Node3D
## A burning torch (prefabs/environment/torch.tscn): the light and the flame
## flicker together. Each torch starts at a random point so several don't
## flicker in step.

@export var light: OmniLight3D
@export var flame: Node3D
@export var base_energy: float = 1.6
## Energy flicker, +- this fraction.
@export_range(0.0, 1.0) var flicker: float = 0.25
## Flicker speed (higher = faster).
@export var flicker_speed: float = 9.0
## Flame height flicker, +- this fraction.
@export_range(0.0, 1.0) var flame_stretch: float = 0.15

var _t: float = 0.0


func _ready() -> void:
	_t = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta * flicker_speed
	var n := sin(_t) * 0.5 + sin(_t * 2.31 + 1.3) * 0.3 + sin(_t * 5.17 + 0.4) * 0.2
	if light:
		light.light_energy = base_energy * (1.0 + flicker * n)
	if flame:
		flame.scale = Vector3(1.0 - flame_stretch * n * 0.5, 1.0 + flame_stretch * n, 1.0 - flame_stretch * n * 0.5)
