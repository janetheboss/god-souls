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

## Done (2026-12-25)

- Bonus altar, ground, walls, dressing, light and hazards on all fourteen maps; round floor pieces in every arena (`tools/comfy/gen_seals.py`).
- `scripts/rooms/terrain.gd` (floor, wall fronts, tops, cliffs, sky), `scripts/rooms/dressing.gd` (what stands and lies about, mist, shafts, pools, flames);
  wall fronts from `tools/comfy/gen_walls.py` -> `art/world/face_<art>.jpg`. `tests/test_terrain.gd` holds the drawn walls to the grid.
- A floor's pictures are made ready on all cores, the next floor's while this one is fought on (`WeaponArt.fetch`).
- 1080p, 14 foes awake: 98-122 frames a second on an RTX 3060 laptop card.
- Props along back walls: paintings cut out and stood upright in the 3D world with a relief of their own, lit by the fires and throwing shadows
  (`Dressing._card`), bowls with a living flame (`tools/cold_bowls.py` takes the painted one off). Models were tried on four and dropped:
  piles of skulls came out as torn shells and all four looked worse than their paintings.
- A floor's creatures are loaded beside the game too (`Puppets.expect`): a portal takes about 0.7 s, it was 1.6.

# Built a second time, from real stone (user, 2026-12-25: "the maps look too much like ai make them not so ai make all of them more diablo 3 like")

- Nothing seen on a map is a generated painting any more (the pools of the hazards excepted): grounds, walls and tops are photographed materials (docs/CREDITS_SCANS.md) drawn through one hand
  (`tools/scans.py`: strokes instead of grain, even light, few colours, their own relief maps).
- Walls: courses of hewn stones along the crown, some fallen out and lying at the foot, buttresses, timber fronts with lit windows in the city, cases of books in the library; boulders from
  scans along living rock (`Terrain._stones`, `tools/scan_rocks.gd`).
- Props and litter: scanned models, carved stone, cloth, bark and crystal, photographed at the figures' angle (`tools/scan_props.gd`). Torches in irons on the walls, a living flame in every bowl.
- The arena is paved in rings, block by block (`Dressing.ROUND`), where a medallion was; worn rugs in the halls (`RUG`); weather instead of a painted landscape under the sky maps (`Terrain.ABYSS`).
- 1920x1080, 14 foes awake: 91-103 frames a second on the RTX 3060 laptop card.
