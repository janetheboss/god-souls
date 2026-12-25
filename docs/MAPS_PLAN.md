# The maps, rebuilt (user, 2026-12-25: "redo all maps make them match the art and look a lot better do better maps they look very bad")

What was wrong: mirrored floor paintings (butterfly patterns), stones as big as the hero, staircase walls with stretched paint, flat black slabs,
few flat props, empty arenas, square hazard stickers, hard wedges of light, smeared sky under the Isles.

Rule: only what is SEEN changes. `RiftMap.grid`, `solid_at`, collision, spots and paths stay as they are.

1. **Bonus altar**: one look on all floors, seen from a screen away; its own sign on the minimap. Pushed by itself.
2. **Ground** (`tools/comfy/gen_grounds.py` -> `art/world/ground_<art>_<a|b>.jpg`): two seamless top-down materials a place, in the colours of that place's
   own paintings, laid out in world units (`p.y / sin(PITCH)`), blended by noise and by how near a wall is.
3. **Walls** (`Stage`): a mesh along the edge lines `wall_polygons()` implies, softened by at most 10 px; paint runs along its length (u = arc length,
   v = up / cos(PITCH)). How high a wall may stand is still what `Stage.heights()` says: nothing hides the floor. Chasms get the same faces going down.
4. **Props**: against back walls real meshes in the Stage world; free-standing ones stay in the y-sort. Banners are cloth on the wall.
5. **Dressing** with its own random numbers (`_look`, never `_rng`): groups, rubble at wall feet, decals, hazards that fill their rect without square edges.
6. **Light**: find where the hard wedges come from; lights with a visible source; floor glow stays well under warnings and hazards.

Order: Ashen Threshold end to end, then the Forge (built) and the Isles (chasm), then the other eleven.
