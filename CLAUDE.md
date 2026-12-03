# Notes for Claude sessions

- Godot 4.3+ project, GDScript. Main scene: `scenes/levels/map_zone.tscn`.
- Keep everything in this repo, in the folders described in README.md
  (`scenes/`, `prefabs/`, `scripts/`, `materials/`).
- Build things as prefabs (`.tscn`) with nodes, meshes, collision and resource
  references set in the scene file. Scripts hold behaviour only and expose
  tunables via `@export`. Don't construct node trees in code.
- Levels are composed of prefab instances only.
- Physics layers: 1 world, 2 player, 3 projectiles.
- Update README.md's layout section when adding prefabs or scripts.
- Damage: give a prefab a child `Health` node (scripts/components/health.gd).
- Cross-scene events go through the `GameEvents` autoload; wire signals inside
  a prefab via `[connection]` entries in the .tscn.
