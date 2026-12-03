extends CanvasLayer
## Updates HUD labels from GameEvents. Layout lives in prefabs/ui/hud.tscn.

@onready var ammo_label: Label = $AmmoLabel
@onready var reload_label: Label = $ReloadLabel
@onready var score_label: Label = $ScoreLabel

var _score: int = 0


func _ready() -> void:
	GameEvents.ammo_changed.connect(_on_ammo_changed)
	GameEvents.reload_started.connect(func(_d): reload_label.visible = true)
	GameEvents.reload_finished.connect(func(): reload_label.visible = false)
	GameEvents.target_destroyed.connect(_on_target_destroyed)
	reload_label.visible = false
	_update_score()


func _on_ammo_changed(in_magazine: int, reserve: int) -> void:
	ammo_label.text = "%d / %d" % [in_magazine, reserve]


func _on_target_destroyed(points: int) -> void:
	_score += points
	_update_score()


func _update_score() -> void:
	score_label.text = "Score: %d" % _score
