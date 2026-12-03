class_name DuelManager
extends Node
## Runs the 1v1: every kill is a round. The killer scores, and both the
## player and the rival go back to their own starting spots (where they are
## placed in the level). First to rounds_to_win wins, then the level restarts.
## Listens to GameEvents.fighter_died: a blue death is a point for the rival,
## a pink death a point for the player. Resets everyone in the team groups.

@export var rounds_to_win: int = 5
## Seconds the result stays on screen before the match restarts.
@export var restart_delay: float = 4.0

var player_score: int = 0
var rival_score: int = 0
var finished: bool = false


func _ready() -> void:
	GameEvents.fighter_died.connect(_on_fighter_died)
	_emit_score.call_deferred()


func _on_fighter_died(team: StringName) -> void:
	if finished:
		return
	if team == &"team_blue":
		rival_score += 1
	else:
		player_score += 1
	_after_point()


func _after_point() -> void:
	_emit_score()
	_reset_round.call_deferred()
	if player_score < rounds_to_win and rival_score < rounds_to_win:
		return
	finished = true
	GameEvents.match_finished.emit(player_score >= rounds_to_win)
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()


func _reset_round() -> void:
	for group in [&"team_blue", &"team_pink"]:
		for fighter in get_tree().get_nodes_in_group(group):
			if fighter.has_method(&"respawn"):
				fighter.respawn()


func _emit_score() -> void:
	GameEvents.score_changed.emit(player_score, rival_score, "YOU", "RIVAL",
		"First to %d" % rounds_to_win)
