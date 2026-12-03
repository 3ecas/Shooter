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
