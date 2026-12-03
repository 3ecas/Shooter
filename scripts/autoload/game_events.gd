extends Node
## Global signal bus (autoload "GameEvents"). Lets prefabs talk to the HUD
## and menus without hard references between scenes.

signal ammo_changed(in_magazine: int, reserve: int)
signal reload_started(duration: float)
signal reload_finished
signal target_destroyed(points: int)
signal enemy_killed(points: int)

signal player_health_changed(current: float, max_health: float)
signal player_damaged
signal player_died
signal player_stunned(duration: float)
signal player_stun_ended

signal pause_changed(paused: bool)
