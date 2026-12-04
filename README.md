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

**Swing test** (`scenes/levels/swing_city.tscn`, open it and press F6): 64
towers (60-120 m) in 8 columns along 7 streets with a cross avenue through
the middle, nothing else, for trying the web. Webs stick to anything:
walls, roofs, the ground below you (a web shot downwards only pulls, it
never props you up; hold to reel down to it). The web keeps its length while you swing (no stretching, no slack),
bends around corners and roof edges it touches and comes off them as you
swing back. The character hangs from it: the hand on the web's side (left
or right) points up the web, the other reaches beside it, and the body leans
towards it. Dropping fast without a web, the body tips face down with arms
and legs spread like a skydiver. Arms swing with the legs when running, and each jump or launch
off a web has a 1 in 3 chance of a front flip. Gravity on the player is 2x
(heavier, more real-feeling jumps and falls). Falling off the edge of the map puts you back at the
start.

**Sailing test** (`scenes/levels/boat waves.tscn`, open it and press F6): a
human sailor (this scene only; the other maps keep the blocky dummy) on a
12 x 35 m wooden sailboat (31 m mast, boom, mainsail, jib, rigging, keel) on an
FFT ocean, with two low palm islands (one palm, three palms) to steer by;
their long beaches let you swim up, wade ashore and walk onto the sand.
The boat has a main deck, a hatch with stairs down to a cabin below deck
(its floor about 2.2 m under the waterline; no water is drawn inside the
hull), stairs on both sides up to a raised helm deck at the stern, boarding ladders on
both sides, an anchor at the bow, and torches on the mast, along the cabin
and on the helm rails. The weather cycles every minute: a minute of sun and gentle sea,
then a minute of storm (dark sky, light rain, lightning, big chaotic waves
with chop and swells), then calm again; each change takes 10 s. The wind
blows all the time (about 6 m/s, 15 m/s in the storm), with gusts, and every
25-55 s it shifts: it swings round 40-130 degrees over 8 s (the panel shows
"SHIFTING!"). A red flag on a pole at the stern, behind the helm, points
downwind. Stations on deck, each used with E (you keep your own view at
the sail controls):
- **Winch** at the mast: W/S raise and lower the sails.
- **Sheet handle** on the main deck, aft of the mast: A/D swing the boom
  and sails to port or starboard.
- **Helm** on the raised helm deck: A/D steer with the tiller. A chase camera follows,
  and the mouse swings it around the boat.
- **Anchor windlass** on the bow: E drops the anchor, E again raises it.
  Once it's down the boat holds its spot: it still rocks and heaves with
  the sea, but wind and sails can't move it.

Fall in (or jump in) and you swim: W/S/A/D swim where you're facing. At
the surface you do the front crawl flat on the water (or tread water when
still); look well down and press W to dive. Under water you swim where you
look (breaststroke and frog kick), Space swims up, and you drift up when
idle; the screen turns blue-green under water. Swim to a boarding ladder
and press Space to climb back aboard, or swim to an island: once your feet
find the beach you stand up and walk out of the water (and walking back in,
you start swimming when the water reaches your chest).

The wind pushes the sail along its normal, so the boat goes fastest with the
sail square to the wind and stops when the sail lines up with it. The keel
turns the sideways part into forward speed, and the boat heels under sail.
The top-right panel shows the weather and when it changes; where the wind
comes from relative to the bow; the sail's height, swing and how square it
is to the wind; the anchor; the boat's speed; swimming; time aboard, best
time and falls (each time you end up in the sea).

## Controls

| Input | Action |
|---|---|
| W A S D | Move |
| Mouse | Look |
| Left click | Throw ink (hold to keep throwing, hands alternate). Each throw adds heat; at full heat your hands overheat and lock until they cool. They cool whenever you stop throwing |
| Right click | Web. **Tap**: sticks to whatever is under the crosshair (walls, roofs, the ground) and swings you on it (crosshair turns green when there's something to grab). **Hold**: reels you in, building speed; let go to fling yourself with it. Space or another tap lets go (jumping off gives a little hop up). The web keeps its length and bends around corners |
| Space | Jump (lets go of the web while swinging). Swimming: swim up under water, climb a boarding ladder |
| E | Drop / raise the anchor at the windlass. Take / leave a boat station: winch (W/S sails up/down), sheet (A/D swing sails), helm (A/D steer) |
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
  swing_city.tscn     Web-swing test: 8 x 8 towers, 7 streets + avenue, player, HUD, fall reset
prefabs/            Reusable scenes ("prefabs") — drag into any level
  player/player.tscn    Blocky player: body, head, arms and legs (Rig) + camera rig (SpringArm) + ink hands;
                        the web is drawn as a multimesh, one segment per bend
                        + Grapple (web, with its Rope line) + Health; AnimationPlayer with idle / run / jump / fall / land,
                        which also swings the hands through their "Sway" nodes;
                        Swim (swimming) + UnderwaterTint
  player/sailor.tscn    Human sailor (inherits player.tscn: same controls and rig, human body,
                        1.78 m tall); used in the boat scene only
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
  game/raft_test.tscn     Sailing test panel: weather, wind, sail, speed, time aboard, falls, reset
  game/fall_reset.tscn    Box below a test map: anything falling in is respawned
  city/highrise_60/90/120.tscn  Office towers with a lit-window facade (swing test)
  city/city_ground.tscn   Sidewalk slab under the swing test
  city/street.tscn        16 x 156 m asphalt street with centre-line dashes
  city/avenue.tscn        16 x 352 m cross avenue
  environment/ocean.tscn  420 m detailed wave surface (storm waves + chop + swells),
                          a 2 km MidOcean ring (storm waves) and an 8 km FarOcean
  environment/sailboat.tscn  12 x 35 m sailboat (RigidBody, 21 float points, keel): hull with a cabin
                          below deck, main deck + hatch stairs, raised helm deck + two stairs, mast,
                          rigging, Sail rig (boom + mainsail, jib), stern flag pole (wind
                          vane), three stations, anchor windlass + anchor, boarding ladders,
                          seven torches and a WaterMask
  environment/boat_helm.tscn  Tiller station: seat, E prompt, interact zone, chase camera
  environment/sail_winch.tscn  Winch station with a crank: raises / lowers the sails
  environment/sail_sheet.tscn  Sheet station with a lever: swings the sails
  environment/wind.tscn   Wind (direction, drift, gusts, shifts)
  environment/torch.tscn  Torch: handle, flame, flickering warm OmniLight3D (shadows)
  environment/anchor_windlass.tscn  Bow windlass (E drop / raise) that lets down the boat's anchor
  environment/boarding_ladder.tscn  Hull ladder; Space climbs it from the water onto the deck
  environment/storm_weather.tscn  Sky, sun, fog, rain, lightning, Wind: sunny <-> storm cycle
  environment/palm_tree.tscn  Curved palm with fronds and coconuts (trunk collision)
  environment/island_one_palm.tscn / island_three_palms.tscn  Low sand islands (origin
                          at sea level): gentle top, walkable beach down to -3 m, steep skirt;
                          trimesh collision on the same rings as the mesh; palm trees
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
  game/raft_test.gd     Sailing test panel; counts falls into the sea
  game/fall_reset.gd    Calls respawn() on bodies that fall into it
  environment/ocean.gd  Two FFT layers (storm waves + chop) on worker threads, swells,
                        `storm` 0..1 sets their size; set_water_mask() hides water in a hull
                        (is_dry() tests it); height_at()
                        matches the shader so floaters ride the visible waves
  environment/ocean_fft.gd  Tessendorf FFT: Phillips wind spectrum -> heightfield grid
  environment/buoyancy.gd  Floats a RigidBody on the Ocean from its FloatPoints; keel_drag
                        resists sliding sideways
  environment/boat_station.gd  Base for boat stations: take/leave with E, seat, prompt
  environment/boat_helm.gd  Helm station: rudder turn (bites with speed), tiller, chase camera
  environment/sail_control.gd  Winch (HOIST: W/S) or sheet (TRIM: A/D) station
  environment/sail.gd   Sail push from the apparent wind (square = most, along = none,
                        less when heeled), boom/jib swing, hoist, wind vane
  environment/wind.gd   Wind velocity (calm/storm speed, drift, gusts) and random shifts
  environment/torch.gd  Flickers the torch light and flame
  environment/water_mask.gd  Sends a hull outline to the Ocean so no water is drawn inside it
  environment/boat_anchor.gd  Anchor windlass: lowers the anchor, then holds the boat in place
  environment/boarding_ladder.gd  Ladder grab zone and the climb path over the rail
  environment/weather.gd  Sunny <-> storm cycle (a minute each): sky, sun, fog, rain,
                        lightning, ocean.storm, wind.storm
  player/player.gd      Movement, mouse look, jump, fire, stun, respawn; keeps swing momentum in the air
  player/grapple.gd     Web grapple: aim check, tap = fixed-length swing that bends around corners,
                        hold = pull, release fling, jump-off hop; web leaves the hand on the anchor's side
  player/swing_arms.gd  Upper body on top of the animations: arms swing with the legs, web arm
                        points up the web and the body leans to it, free-fall spread, random flip on jumps;
                        swimming: front crawl / treading at the surface, breaststroke under water,
                        climbing a ladder
  player/swim.gd        Swimming: floats at the surface riding the waves, swims where you face,
                        dives and surfaces, wades in / out on beaches, underwater tint,
                        climbs BoardingLadders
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
  city_building(_warm).tres / shaders/city_windows.gdshader  Window-grid facade, some lit
  asphalt.tres / sidewalk.tres / road_line.tres  Street colours
  player_head.tres      Red head of the player
  ocean.tres / shaders/ocean.gdshader  Two FFT height layers + swells, storm colours, foam
  raft.tres             Deck planks colour
  boat_wood.tres / boat_metal.tres / sail_cloth.tres / rigging.tres / vane.tres  Sailboat
  sand.tres / palm_trunk.tres / palm_leaf.tres / coconut.tres  Islands
  flame.tres            Unshaded orange torch flame
  human_*.tres          Sailor: skin, hair, shirt, trousers, boots, eyes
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
