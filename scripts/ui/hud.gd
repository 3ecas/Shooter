extends CanvasLayer
## Updates HUD labels from GameEvents. Layout lives in prefabs/ui/hud.tscn.

@export var damage_flash_alpha: float = 0.35
@export var damage_flash_time: float = 0.3

@onready var ammo_label: Label = $AmmoLabel
@onready var reload_label: Label = $ReloadLabel
@onready var score_label: Label = $ScoreLabel
@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var stun_label: Label = $StunLabel
@onready var damage_flash: ColorRect = $DamageFlash

var _score: int = 0
var _flash_tween: Tween


func _ready() -> void:
	GameEvents.ammo_changed.connect(_on_ammo_changed)
	GameEvents.reload_started.connect(func(_d): reload_label.visible = true)
	GameEvents.reload_finished.connect(func(): reload_label.visible = false)
	GameEvents.target_destroyed.connect(_add_score)
	GameEvents.enemy_killed.connect(_add_score)
	GameEvents.player_health_changed.connect(_on_player_health_changed)
	GameEvents.player_damaged.connect(_on_player_damaged)
	GameEvents.player_stunned.connect(func(_d): stun_label.visible = true)
	GameEvents.player_stun_ended.connect(func(): stun_label.visible = false)
	GameEvents.pause_changed.connect(func(paused): visible = not paused)
	reload_label.visible = false
	stun_label.visible = false
	damage_flash.modulate.a = 0.0
	_update_score()


func _on_ammo_changed(in_magazine: int, reserve: int) -> void:
	ammo_label.text = "%d / %d" % [in_magazine, reserve]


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


func _add_score(points: int) -> void:
	_score += points
	_update_score()


func _update_score() -> void:
	score_label.text = "Score: %d" % _score
