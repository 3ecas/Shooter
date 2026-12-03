extends CanvasLayer
## Updates HUD labels from GameEvents. Layout lives in prefabs/ui/hud.tscn.

@export var damage_flash_alpha: float = 0.35
@export var damage_flash_time: float = 0.3
@export_group("Heat bar")
@export var heat_cool_color: Color = Color(1.0, 0.8, 0.25)
@export var heat_hot_color: Color = Color(1.0, 0.15, 0.1)
## Blinks per second of the bar and label while overheated.
@export var overheat_blink_rate: float = 6.0
@export_group("Crosshair")
@export var crosshair_color: Color = Color(1, 1, 1)
## Crosshair colour when the web can stick to what you're aiming at.
@export var crosshair_grapple_color: Color = Color(0.4, 1.0, 0.55)

@onready var heat_bar: ProgressBar = $HeatBar
@onready var overheat_label: Label = $OverheatLabel
@onready var score_label: Label = $ScoreLabel
@onready var rounds_label: Label = $RoundsLabel
@onready var result_label: Label = $ResultLabel
@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var stun_label: Label = $StunLabel
@onready var damage_flash: ColorRect = $DamageFlash
@onready var crosshair: Control = $Crosshair

var _flash_tween: Tween
var _heat_fill: StyleBoxFlat
var _overheated: bool = false
var _blink_time: float = 0.0


func _ready() -> void:
	GameEvents.weapon_heat_changed.connect(_on_weapon_heat_changed)
	GameEvents.score_changed.connect(_on_score_changed)
	GameEvents.match_finished.connect(_on_match_finished)
	GameEvents.player_health_changed.connect(_on_player_health_changed)
	GameEvents.player_damaged.connect(_on_player_damaged)
	GameEvents.player_stunned.connect(func(_d): stun_label.visible = true)
	GameEvents.player_stun_ended.connect(func(): stun_label.visible = false)
	GameEvents.pause_changed.connect(func(paused): visible = not paused)
	GameEvents.grapple_target_changed.connect(_on_grapple_target_changed)
	overheat_label.visible = false
	# Own copy of the fill style so tinting it doesn't touch the prefab resource.
	_heat_fill = heat_bar.get_theme_stylebox("fill").duplicate()
	heat_bar.add_theme_stylebox_override("fill", _heat_fill)
	stun_label.visible = false
	damage_flash.modulate.a = 0.0
	result_label.visible = false


func _process(delta: float) -> void:
	if not _overheated:
		return
	_blink_time += delta
	var on := fmod(_blink_time * overheat_blink_rate, 1.0) < 0.5
	heat_bar.modulate.a = 1.0 if on else 0.45
	overheat_label.modulate.a = heat_bar.modulate.a


func _on_weapon_heat_changed(heat: float, overheated: bool) -> void:
	heat_bar.value = heat
	_heat_fill.bg_color = heat_hot_color if overheated \
		else heat_cool_color.lerp(heat_hot_color, heat)
	if overheated != _overheated:
		_overheated = overheated
		_blink_time = 0.0
		overheat_label.visible = overheated
		heat_bar.modulate.a = 1.0


func _on_grapple_target_changed(can_grab: bool) -> void:
	crosshair.modulate = crosshair_grapple_color if can_grab else crosshair_color
	crosshair.scale = Vector2.ONE * (1.4 if can_grab else 1.0)


func _on_player_health_changed(current: float, max_health: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = current
	health_label.text = "HP %d" % ceili(current)


func _on_player_damaged() -> void:
	if _flash_tween:
		_flash_tween.kill()
	damage_flash.modulate.a = damage_flash_alpha
	_flash_tween = create_tween()
	_flash_tween.tween_property(damage_flash, "modulate:a", 0.0, damage_flash_time)


func _on_score_changed(blue_score: int, pink_score: int, blue_name: String,
		pink_name: String, goal_text: String) -> void:
	score_label.text = "%s %d  –  %d %s" % [blue_name, blue_score, pink_score, pink_name]
	rounds_label.text = goal_text


func _on_match_finished(player_won: bool) -> void:
	result_label.text = "YOU WIN" if player_won else "YOU LOSE"
	result_label.add_theme_color_override(&"font_color",
		Color(0.3, 0.75, 1.0) if player_won else Color(1.0, 0.3, 0.45))
	result_label.visible = true
