extends Node
## Global signal bus (autoload "GameEvents"). Lets prefabs talk to the HUD
## and menus without hard references between scenes.

signal weapon_heat_changed(heat: float, overheated: bool)
signal weapon_overheated
signal weapon_cooled
signal target_destroyed(points: int)
signal enemy_killed(points: int)

signal player_health_changed(current: float, max_health: float)
signal player_damaged
signal player_died
signal player_stunned(duration: float)
signal player_stun_ended

signal pause_changed(paused: bool)
signal grapple_target_changed(can_grab: bool)

## A player or bot died; `team` is the group of the one who died.
signal fighter_died(team: StringName)
## Score for the HUD. `goal_text` is e.g. "First to 5".
signal score_changed(blue_score: int, pink_score: int, blue_name: String, pink_name: String, goal_text: String)
## The match is over; the player is always on the blue team.
signal match_finished(blue_won: bool)
