extends NavigationRegion3D
## Bakes the enemy navmesh when the level starts (on a background thread),
## from every node in the "navmesh_source" group and their children. Which
## geometry counts, agent size etc. are set on the NavigationMesh in
## prefabs/environment/nav_region.tscn. Press "Bake NavigationMesh" in the
## editor to pre-bake instead; a baked mesh is used as-is.


func _ready() -> void:
	if navigation_mesh and navigation_mesh.get_polygon_count() == 0:
		# Deferred so every level node has entered the tree before parsing.
		bake_navigation_mesh.call_deferred(true)
