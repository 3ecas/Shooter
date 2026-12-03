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

signal rival_defeated
signal duel_score_changed(player_score: int, rival_score: int, rounds_to_win: int)
signal duel_finished(player_won: bool)
