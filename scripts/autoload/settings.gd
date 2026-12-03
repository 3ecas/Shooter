extends Node
## Player settings (autoload "Settings"). Saved to user://settings.cfg so
## they survive restarts. Read values directly, e.g. Settings.mouse_sensitivity.

signal changed

const PATH := "user://settings.cfg"

## Multiplier applied to the player's base mouse sensitivity.
var mouse_sensitivity: float = 1.0


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		mouse_sensitivity = cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity)


func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = value
	changed.emit()
	save()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.save(PATH)
