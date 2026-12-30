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

# Built a third time (user, 2026-12-27: "redo all maps make them a lot better ... better enemies and redo the enemies as well as the bosses and make the effects look a lot better")

What was wrong (photographed, all 14 places and real fights): a third of the screen is unlit wall top (a black hole between the halls); every place is one hue, tinted in the picture,
in the ambient, in the sun and in the torches, so fire is lost on an orange floor; the same round paving in every arena; nothing large stands anywhere.

Order: 1 light and colour (cool sky/ambient against warm fires, less tint in the materials); 2 the void (thin rock lit and dressed, thick rock opened onto a lower level: lava, water,
mist with ruins); 3 two or three large set-pieces a place; 4 an arena of its own for each place; pilots Forge (built), Ashen (rock), Isles (chasm), then the other eleven by data.
Then enemies (one shared change to material and light, broken bodies made anew, new silhouettes, roles mixed in every place), bosses (photograph fights first), effects (the shared
primitives of spells.gd, telegraph.gd and hazard.gd marks; clear core, dark smoke, shorter, less of the screen).
Holds: the grid, `_rise` (nothing hides floor), lay() numbers only, WeaponArt.fetch for pictures, Dressing through _note, 90 frames a second at 1080p, room entry no slower.

## Done (2026-12-27)

- The depth: rock within one cell of a path is a wall, thicker rock is open (`Terrain._firm`, `_drops`, `_brink`, FloorsData "below": lava, water, mist; "down" how deep, "shine" how far up it lights the stones).
- The kit (`tools/kit.py`, Blender without a window -> `tools/kit_res.gd` -> `art/models/kit/<name>_<material>.res`): 29 parts dressed in the place's own stone (`Terrain.PARTS`, `_furnish`, FloorsData "kit"):
  great/bay/rest/rib/crown along the walls, drop/swag/hung under a hall, deep in the depth, wild on living rock, fringe along it, roof between streets.
- Light: a cold ambient and sun ("sky"), fires in their own colour ("fire"), ambient shadow (SSAO, 1 ms of 5 on the RTX 3060 laptop at 1080p), materials far less tinted (`tools/scans.py`).
- Every hall its own floor (`Dressing.ROUND`, STYLE), pools with a far bank and stones round them (`Dressing.POOL`: molten, liquid, split plates, a hole, sand), props photographed again in the new stone.
- tests/test_terrain.gd: no path is cut by the depth, its lines are closed, nothing hides a floor.

# Open country, and the way back (user, 2026-12-30: "we can have open maps not only these big labirints and make it so the players can go back to the earlier floors")

- Two shapes that are open from end to end (`RiftMap`): `plain` (a ragged edge, groves, rocks or holes strewn over it) and `court` (made by hands: bays along the walls, houses, pillars, corners of
  walls). Every place is one of them every second time, its seed says which (`kind_for`); Thornwild, Astral Citadel and Bone Dunes, whose ridges made a labyrinth of them, always.
- Packs stand 8 cells apart there instead of 5.5, for one is seen from all sides (`apart`).
- Where he came in a portal leads back to the floor before (`Room.up`). A floor stands as he left it (`RunController.floors`, the shot that co-op already had: `RiftNet.shot_of`, `restore`): who lives,
  what he has seen, whether its tree has answered. Bar, clock and falls belong to the rift. All of a party go together; take two of them two ways at once, all end up where the head is.
- `tests/test_floors.gd`, `tests/net_peer.gd`, `tests/test_rift_map.gd`.
- The same day, the user's rule: every rift has both kinds, two or three of its five floors open and the rest mazes, in any order (`RunController.make_plan`). Thornwild, Astral Citadel and Bone Dunes have their maze (`open`) again beside the open shape.
