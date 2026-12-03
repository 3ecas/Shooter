# Shooter

A 3D third-person shooter prototype made with **Godot 4.3+** (GDScript).

## Getting it on your machine

```bash
cd /Users/creartbernardo/Desktop/PROJECTS/VFX
git clone https://github.com/3ecas/Shooter.git
```

Open Godot → **Import** → pick `Shooter/project.godot` → **F5** to play.

## Controls

| Input | Action |
|---|---|
| W A S D | Move |
| Mouse | Look |
| Left click | Throw ink (hold to keep throwing, hands alternate). Each throw adds heat; at full heat your hands overheat and lock until they cool. They cool whenever you stop throwing |
| Space | Jump |
| Esc | Pause menu: Resume, Settings (mouse sensitivity), Quit |

## Project layout

```
scenes/levels/      Playable levels, built only from prefab instances
  map_zone.tscn       Main map: floor, boundary, buildings, obstacles, targets,
                      enemies, nav region, player, HUD, pause menu
prefabs/            Reusable scenes ("prefabs") — drag into any level
  player/player.tscn    Small cube player with legs (Rig) + camera rig (SpringArm) + ink hands
                        + Health; AnimationPlayer with idle / run / jump / fall / land,
                        which also swings the hands through their "Sway" nodes
  weapons/ink_hands.tscn  The player's weapon: right + left hand, alternating throws;
                          references the projectile prefab
  weapons/ink_hand.tscn   One gloved hand holding an ink blob; AnimationPlayer with
                          "idle" and "throw" (release frame calls _release()); its
                          "Sway" node is left for the player's run/jump arm swing
  weapons/projectile.tscn       Player ink blob, blue (hits world + enemies)
  weapons/enemy_projectile.tscn Enemy ink blob, pink (hits world + player)
  enemies/ranged_enemy.tscn  Hunts you over the navmesh, shoots when it has a clear line
  enemies/melee_enemy.tscn   Hunts you, swings a sword (AnimationPlayer "swing") that
                             damages, knocks back and stuns
  environment/          floor, boundary_wall, building_small/large/tall,
                        wall_low, crate, pillar, lighting (sky + sun),
                        target (shootable, has Health, respawns),
                        nav_region (enemy navmesh, baked at start)
  effects/ink_splash.tscn  Droplets thrown off the surface on impact
  effects/ink_splat.tscn   Ink stain decal left on the surface (3 random shapes)
  effects/target_break.tscn  Target shatter particles
  ui/hud.tscn           Crosshair, heat bar, overheat warning, score, health bar, stun, damage flash
  ui/pause_menu.tscn    Esc menu: Resume / Settings (sensitivity slider) / Quit
scripts/            Behaviour only, one script per prefab that needs logic
  autoload/game_events.gd  Global signal bus (weapon heat, score, player health/stun, pause)
  autoload/settings.gd  Player settings (mouse sensitivity), saved to user://settings.cfg
  components/health.gd  Reusable Health node: take_damage(), damaged/died signals
  player/player.gd      Movement, mouse look, jump, fire, stun, respawn, picks locomotion animation
  weapons/ink_hands.gd  Throw rate, alternating hands, heat per throw, cooldown, overheat lockout
  weapons/ink_hand.gd   Plays the throw, reports the release point
  weapons/projectile.gd Ink blob: damage, ink colour, splash + stain on impact
  enemies/enemy.gd      Base enemy: idle -> chase (NavigationAgent3D) -> attack, hit flash, respawn
  enemies/ranged_enemy.gd  Line-of-sight check, aim spread, fire interval
  enemies/melee_enemy.gd   Sword swing, hit arc, damage, stun, knockback
  environment/target.gd Hit flash, break, respawn
  environment/nav_region.gd  Bakes the navmesh from the "navmesh_source" group at start
  effects/one_shot_particles.gd  Play once, then free
  effects/ink_splat.gd  Places/tints the stain, fades it out, caps the stain count
  ui/hud.gd             Updates HUD from GameEvents
  ui/pause_menu.gd      Pause/unpause, settings panel, quit
materials/          Shared material resources
  shaders/ink_blob.gdshader  Wobbling glossy liquid; colour is a per-instance uniform
textures/ink/       White ink-splat alpha textures, tinted per projectile
```

### Conventions

- **Structure lives in scenes, not code.** Meshes, collision, node hierarchy and
  references (e.g. which projectile the hands throw) are set in `.tscn` prefabs.
  Scripts only add behaviour and expose tunables with `@export`, so you tweak
  speed, throw rate, jump height etc. in the Inspector.
- Environment prefabs have their origin at the **bottom centre**, so placing
  one at `y = 0` sits it on the floor (the floor's origin is its top surface).
- Physics layers: `1 world`, `2 player`, `3 projectiles`, `4 enemies`. Player
  bullets hit world + enemies, enemy bullets hit world + player, so nobody
  shoots themselves or their own side.
- Enemies path over the navmesh baked from nodes in the `navmesh_source`
  group (Floor, Boundary, Buildings, Obstacles in the map). Put new static
  geometry under one of those so enemies walk around it.
- Anything with a child node named `Health` (using `components/health.gd`)
  can be damaged by projectiles.
- Cross-scene communication goes through the `GameEvents` autoload signals
  rather than direct node references.
- Signal wiring inside a prefab is done in the scene (`[connection]`), so it is
  visible in the editor's Node → Signals tab.
- To make a new building/obstacle: duplicate a prefab in `prefabs/environment/`,
  change the BoxMesh and BoxShape3D size, then drop it into the map.
