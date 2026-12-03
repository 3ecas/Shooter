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
| Left click | Fire (hold for auto) |
| Space | Jump |
| Esc | Release mouse (click to recapture) |

## Project layout

```
scenes/levels/      Playable levels, built only from prefab instances
  map_zone.tscn       Main map: floor, boundary, buildings, obstacles, player, HUD
prefabs/            Reusable scenes ("prefabs") — drag into any level
  player/player.tscn    Cube player + camera rig (SpringArm) + gun mount
  weapons/gun.tscn      Gun mesh + Muzzle marker; references the projectile prefab
  weapons/projectile.tscn  Small cube bullet (RigidBody3D)
  environment/          floor, boundary_wall, building_small/large/tall,
                        wall_low, crate, pillar, lighting (sky + sun)
  ui/hud.tscn           Crosshair + controls hint
scripts/            Behaviour only, one script per prefab that needs logic
  player/player.gd      Movement, mouse look, jump, fire input
  weapons/gun.gd        Fire rate + spawning projectiles at the muzzle
  weapons/projectile.gd Lifetime + destroy on impact
materials/          Shared StandardMaterial3D resources
```

### Conventions

- **Structure lives in scenes, not code.** Meshes, collision, node hierarchy and
  references (e.g. which projectile a gun fires) are set in `.tscn` prefabs.
  Scripts only add behaviour and expose tunables with `@export`, so you tweak
  speed, fire rate, jump height etc. in the Inspector.
- Environment prefabs have their origin at the **bottom centre**, so placing
  one at `y = 0` sits it on the floor (the floor's origin is its top surface).
- Physics layers: `1 world`, `2 player`, `3 projectiles`. Projectiles only
  collide with the world, so you can't shoot yourself.
- To make a new building/obstacle: duplicate a prefab in `prefabs/environment/`,
  change the BoxMesh and BoxShape3D size, then drop it into the map.
