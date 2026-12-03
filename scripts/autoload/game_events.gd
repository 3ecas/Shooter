extends Node
## Global signal bus (autoload "GameEvents"). Lets prefabs talk to the HUD
## without hard references between scenes.

signal ammo_changed(in_magazine: int, reserve: int)
signal reload_started(duration: float)
signal reload_finished
signal target_destroyed(points: int)
