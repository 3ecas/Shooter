# Shooter

A 3D third-person shooter prototype made with **Godot 4.3+** (GDScript).

## Getting it on your machine

```bash
cd /Users/creartbernardo/Desktop/PROJECTS/VFX
git clone https://github.com/3ecas/Shooter.git
```

Open Godot → **Import** → pick `Shooter/project.godot` → **F5** to play.

## The game

**5v5 team deathmatch** (main scene `arena_5v5.tscn`): you and 4 blue bots
against 5 pink bots on a 100 × 200 m arena. Each base opens onto three lanes:
a lit tunnel, a narrow centre doorway (choke point) and an open field; they
all lead into the big open midfield around the central tower. Every death
scores for the other team, fighters respawn at their base (bots after 3 s),
first team to 30 kills wins and the match restarts.

The old 1v1 duel against one rival is still in `map_zone.tscn`.

**Raft test** (`boat waves.tscn`, open it and press F6): the player on a
4 x 6 m raft floating on an FFT ocean. It's sunny with a gentle sea for 8 s,
then over 10 s the sky turns dark, rain and lightning start and the sea
builds into a chaotic storm: big waves (about 9 m significant height, 12 m
from trough to crest) crossing in every direction, with chop and swells on
top. Walk to the helm at the back of the raft and press E to steer (W/S
forward/back, A/D turn, mouse swings the camera around the raft); E again
lets go and returns to the shoulder view. The top-right panel shows the
weather, the wave height at the raft, time on the raft, best time and falls
(falling in puts you back on the raft).

## Controls

| Input | Action |
|---|---|
| W A S D | Move |
| Mouse | Look |
| Left click | Throw ink (hold to keep throwing, hands alternate). Each throw adds heat; at full heat your hands overheat and lock until they cool. They cool whenever you stop throwing |
| Right click | Web. **Tap**: sticks to the wall/building under the crosshair and swings you on it (crosshair turns green when there's something to grab). **Hold**: reels you in, building speed; let go to fling yourself with it. Space or another tap lets go |
| Space | Jump (lets go of the web while swinging) |
| E | Take / leave the raft helm (raft test) |
| Esc | Pause menu: Resume, Settings (mouse sensitivity), Quit |

## Project layout

```
scenes/levels/      Playable levels, built only from prefab instances
  arena_5v5.tscn      Main map: 5v5 arena (floors, high boundary, lanes with tunnel /
                      choke door / open field, midfield, BlueTeam + PinkTeam with
                      spawn pads, Routes (one lane point per team per lane), TeamMatch)
  map_zone.tscn       Main map: floor, boundary, buildings, obstacles, targets,
                      nav region, Duel (spawn pads, player, rival, duel manager),
                      HUD, pause menu
prefabs/            Reusable scenes ("prefabs") — drag into any level
  player/player.tscn    Small cube player with legs (Rig) + camera rig (SpringArm) + ink hands
                        + Grapple (web, with its Rope line) + Health; AnimationPlayer with idle / run / jump / fall / land,
                        which also swings the hands through their "Sway" nodes
  weapons/ink_hands.tscn  The player's weapon: right + left hand, alternating throws;
                          references the projectile prefab
  weapons/ink_hand.tscn   One gloved hand holding an ink blob; AnimationPlayer with
                          "idle" and "throw" (release frame calls _release()); its
                          "Sway" node is left for the player's run/jump arm swing
  weapons/projectile.tscn       Player ink blob, blue (hits world + enemies)
  weapons/enemy_projectile.tscn Enemy ink blob, pink (hits world + player)
  bots/bot_pink.tscn    AI fighter: player-shaped body + ink hands (pink ink), team_pink
  bots/bot_blue.tscn    Inherits bot_pink: blue look, blue ink, team_blue, layer 2
  characters/locomotion_library.tres  idle / run / jump / fall / land animations,
                        shared by the player and the rival
  game/duel_manager.tscn  Keeps the duel score and resets rounds (1v1 map)
  game/team_match.tscn    Team deathmatch score, win at 30 kills, restart
  game/route_point.tscn   Lane marker; bots pick one of their team's at spawn
  game/raft_test.tscn     Raft test panel: weather, time on raft, falls, reset
  environment/ocean.tscn  420 m detailed wave surface (storm waves + chop + swells),
                          a 2 km MidOcean ring (storm waves) and an 8 km FarOcean
  environment/raft.tscn   4 x 6 m floating raft (RigidBody + 9 float points) with a helm
  environment/raft_helm.tscn  Steering console: seat, E prompt, interact zone, chase camera
  environment/storm_weather.tscn  Sky, sun, fog, rain, lightning: sunny -> storm
  enemies/ranged_enemy.tscn  (not in the duel map) Hunts you over the navmesh, shoots when it has a clear line
  enemies/melee_enemy.tscn   (not in the duel map) Hunts you, swings a sword (AnimationPlayer "swing") that
                             damages, knocks back and stuns
  environment/          floor, boundary_wall, building_small/large/tall,
                        building_tower (30 m) / building_skyscraper (42 m),
                        block_long / block_short (lane walls), tunnel (lit, 6 m wide),
                        boundary_wall_high (12 m),
                        wall_low, crate, pillar, lighting (sky + sun),
                        target (shootable, has Health, respawns),
                        nav_region (enemy navmesh, baked at start),
                        spawn_pad_player / spawn_pad_rival (start markers)
  effects/ink_splash.tscn  Droplets thrown off the surface on impact
  effects/ink_splat.tscn   Ink stain decal left on the surface (3 random shapes)
  effects/target_break.tscn  Target shatter particles
  ui/hud.tscn           Crosshair, heat bar, overheat warning, duel score + win/lose banner, health bar, stun, damage flash,
                        LensInk (ink splatters on the screen when you're hit, gone after 3 s)
  ui/pause_menu.tscn    Esc menu: Resume / Settings (sensitivity slider) / Quit
scripts/            Behaviour only, one script per prefab that needs logic
  autoload/game_events.gd  Global signal bus (weapon heat, duel score, player health/stun, pause)
  autoload/settings.gd  Player settings (mouse sensitivity), saved to user://settings.cfg
  components/health.gd  Reusable Health node: take_damage(), damaged/died signals
  components/locomotion_animator.gd  Picks idle/run/jump/fall/land from the parent body's movement
  game/duel_manager.gd  Round scoring, resets both fighters, win/lose, restart
  game/team_match.gd    Team kill score from GameEvents.fighter_died, win/lose, restart
  game/raft_test.gd     Raft test timer, fall detection and reset
  environment/ocean.gd  Two FFT layers (storm waves + chop) on worker threads, swells,
                        `storm` 0..1 sets their size; height_at()
                        matches the shader so floaters ride the visible waves
  environment/ocean_fft.gd  Tessendorf FFT: Phillips wind spectrum -> heightfield grid
  environment/buoyancy.gd  Floats a RigidBody on the Ocean from its FloatPoints
  environment/raft_helm.gd  Take/leave the helm (E), push and turn the raft, chase camera
  environment/weather.gd  Sunny -> storm timeline: sky, sun, fog, rain, lightning, ocean.storm
  player/player.gd      Movement, mouse look, jump, fire, stun, respawn; keeps swing momentum in the air
  player/grapple.gd     Web grapple: aim check, tap = swing on a rope, hold = pull, release fling
  weapons/ink_hands.gd  Throw rate, alternating hands, heat per throw, cooldown, overheat lockout
  weapons/ink_hand.gd   Plays the throw, reports the release point
  weapons/projectile.gd Ink blob: damage, ink colour, splash + stain on impact
  enemies/enemy.gd      Base enemy: idle -> chase (NavigationAgent3D) -> attack, hit flash, respawn
  enemies/bot.gd        Team AI: joins its team, heads out through a random lane, hunts the
                        nearest enemy, strafes, keeps range, hops, throws in bursts
                        (aim error, leading, heat limits are all tunable)
  enemies/ranged_enemy.gd  Line-of-sight check, aim spread, fire interval
  enemies/melee_enemy.gd   Sword swing, hit arc, damage, stun, knockback
  environment/target.gd Hit flash, break, respawn
  environment/nav_region.gd  Bakes the navmesh from the "navmesh_source" group at start
  effects/one_shot_particles.gd  Play once, then free
  effects/ink_splat.gd  Places/tints the stain, fades it out, caps the stain count
  ui/hud.gd             Updates HUD from GameEvents
  ui/lens_ink.gd        Splats ink on the screen on player_damaged, drips and fades it
  ui/pause_menu.gd      Pause/unpause, settings panel, quit
materials/          Shared material resources
  web.tres              White unshaded web line
  ocean.tres / shaders/ocean.gdshader  Two FFT height layers + swells, storm colours, foam
  raft.tres             Wood colour for the raft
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
- Physics layers: `1 world`, `2 player / blue team`, `3 projectiles`,
  `4 enemies / pink team`. Blue ink hits world + layer 4, pink ink hits
  world + layer 2, so there is no friendly fire.
- Teams are the groups `team_blue` / `team_pink` (set by the `team` export on
  the player and bots). Enemies hunt the nearest node of their `target_group`.
- Enemies path over the navmesh baked from nodes in the `navmesh_source`
  group (Floor, Boundary, Buildings, Obstacles, Targets in the map). Put new static
  geometry under one of those so enemies walk around it.
- Start spots: the player and the rival respawn wherever their instances are
  placed in the level (the spawn pads are just markers under them). Move
  `Duel/Player` + `Duel/SpawnPadPlayer` or `Duel/Rival` + `Duel/SpawnPadRival`
  together in `map_zone.tscn` to change them.
- Anything with a child node named `Health` (using `components/health.gd`)
  can be damaged by projectiles.
- Cross-scene communication goes through the `GameEvents` autoload signals
  rather than direct node references.
- Signal wiring inside a prefab is done in the scene (`[connection]`), so it is
  visible in the editor's Node → Signals tab.
- To make a new building/obstacle: duplicate a prefab in `prefabs/environment/`,
  change the BoxMesh and BoxShape3D size, then drop it into the map.
