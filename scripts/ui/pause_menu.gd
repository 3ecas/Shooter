extends CanvasLayer
## Esc menu: pauses the game, opens Settings, quits. Layout lives in
## prefabs/ui/pause_menu.tscn; process_mode is "Always" there so it keeps
## working while the tree is paused. Button signals are wired in the prefab.

@onready var main_panel: Control = $Root/MainPanel
@onready var settings_panel: Control = $Root/SettingsPanel
@onready var sensitivity_slider: HSlider = $Root/SettingsPanel/VBox/SensitivityRow/SensitivitySlider
@onready var sensitivity_value: Label = $Root/SettingsPanel/VBox/SensitivityRow/SensitivityValue
@onready var resume_button: Button = $Root/MainPanel/VBox/ResumeButton


func _ready() -> void:
	sensitivity_slider.set_value_no_signal(Settings.mouse_sensitivity)
	_update_sensitivity_label(Settings.mouse_sensitivity)
	_set_open(false)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	if not get_tree().paused:
		_set_open(true)
	elif settings_panel.visible:
		_show_main()
	else:
		_set_open(false)


func _set_open(open: bool) -> void:
	$Root.visible = open
	get_tree().paused = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		_show_main()
	GameEvents.pause_changed.emit(open)


func _show_main() -> void:
	settings_panel.visible = false
	main_panel.visible = true
	resume_button.grab_focus()


func _on_resume_pressed() -> void:
	_set_open(false)


func _on_settings_pressed() -> void:
	main_panel.visible = false
	settings_panel.visible = true
	sensitivity_slider.grab_focus()


func _on_back_pressed() -> void:
	_show_main()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_sensitivity_changed(value: float) -> void:
	Settings.set_mouse_sensitivity(value)
	_update_sensitivity_label(value)


func _update_sensitivity_label(value: float) -> void:
	sensitivity_value.text = "%.2fx" % value
