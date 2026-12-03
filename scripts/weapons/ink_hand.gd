class_name InkHand
extends Node3D
## One throwing hand. The "throw" and "idle" animations live in the prefab's
## AnimationPlayer; a method track in "throw" calls _release() at the moment
## the blob leaves the palm, which emits `released` for InkHands to spawn
## the projectile. Build/look of the hand is all in prefabs/weapons/ink_hand.tscn.
## The "Sway" node above the wrist is left free for the player's own
## locomotion animation (run/jump arm swing), so it layers on top of throws.

signal released

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var blob: Node3D = $Sway/Wrist/Blob
@onready var cuff: MeshInstance3D = $Sway/Wrist/Cuff


func is_throwing() -> bool:
	return anim.is_playing() and anim.current_animation == "throw"


func throw() -> void:
	anim.play("throw")
	anim.queue("idle")


## Where the projectile should start: the blob held in the palm.
func release_point() -> Vector3:
	return blob.global_position


## Tints the blob held in the palm.
func set_ink_color(color: Color) -> void:
	blob.set_instance_shader_parameter(&"ink_color", color)


## Recolours the sleeve cuff (e.g. the rival's team colour).
func set_cuff_material(material: Material) -> void:
	cuff.material_override = material


func _release() -> void:
	released.emit()
