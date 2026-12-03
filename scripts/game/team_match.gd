class_name TeamMatch
extends Node
## Team deathmatch (5v5: the player + 4 blue bots against 5 pink bots).
## Every death scores a point for the other team; fighters respawn on their
## own (bots after their RespawnTimer, the player at once) where they are
## placed in the level. First team to kills_to_win wins, then the level
## restarts. Listens to GameEvents.fighter_died.

@export var kills_to_win: int = 30
## Seconds the result stays on screen before the match restarts.
@export var restart_delay: float = 5.0
@export var blue_name: String = "BLUE"
@export var pink_name: String = "PINK"

var blue_score: int = 0
var pink_score: int = 0
var finished: bool = false


func _ready() -> void:
	GameEvents.fighter_died.connect(_on_fighter_died)
	_emit_score.call_deferred()


func _on_fighter_died(team: StringName) -> void:
	if finished:
		return
	if team == &"team_blue":
		pink_score += 1
	else:
		blue_score += 1
	_emit_score()
	if blue_score < kills_to_win and pink_score < kills_to_win:
		return
	finished = true
	GameEvents.match_finished.emit(blue_score >= kills_to_win)
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()


func _emit_score() -> void:
	GameEvents.score_changed.emit(blue_score, pink_score, blue_name, pink_name,
		"First to %d kills" % kills_to_win)
