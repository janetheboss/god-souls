# Known Issues / Limitations
- Art: the hero, weapon attacks and the floor 2 board are the supplied art; enemies, bosses, NPCs, structures, floor tiles and altar
  weapons are local ComfyUI (Wan 2.2 5B) renders. Everything gets a Dead Cells-style pass (tools/deadcells_hero.py: pixel grid, banded
  pseudo normal-map light, rim, palette, coloured outline). Rebuild order: extract_* + gen_death + deadcells_hero (hero);
  install_hades + install_attacks + the style loop in the commit history (enemies); install_world (NPCs, structures); install_tiles (floors).
- Enemies/bosses have one painted standing pose and one attack pose each; walk, hurt and the strike motion are code-animated
  (lean, surge, bob, flash). The hero's attack frames only flip left/right (no up/down aim poses). Audio is procedural.
- Weapon "forms" (8/weapon) are names + tier tint driven by weapon upgrades taken; no unique models. Sword/spear/hammer/bow/daggers form names are placeholders (only gun/claws/whip names come from the boards).
- Boss differences are pattern mix, stats and colors, not unique animations/mechanics.
- Floor hazards: static damage/slow rects plus per-floor periodic telegraphed strikes (Magma vents, Tidal geysers, Thorn eruptions, Lightning strikes, Void rifts; FloorsData "strike"), player-only damage, not in boss rooms. Enemy projectiles are stopped by obstacles (cover); the player's own arrows and bullets fly over scenery.
- Rooms are octagonal platforms over an abyss; lighting is a tint + particles + the hero's light, not per-pixel normal-map lighting.
- Balance is untuned; gamepad mapped but untested on hardware (left stick move, right stick aim, RT/RB attack, LT/LB special, A dash, X interact); settings only has volume and pixel filter.
- Only part of the art boards was inspected visually (Floor_1 terrain board and one weapon overview).
- tests/test_run.gd takes ~2.5 minutes.

Balance (tests/sim_balance.gd, bot skill 0.5, boss fights total for 5 bosses): sword 159s, spear 195s, hammer 192s, bow 195s, daggers 181s, claws 197s, whip 232s, gun ~268s before its last +11% damage. Sword damage 20, bow 26, gun 10, whip 23 after tuning.
Floors 1-3 tuning (bot skill 0.3 and 0.8): +1 enemy in combat/traversal/elite rooms, elite damage x1.5 and floor 1-3 elite HP +25%, Warden and Heart-Tree attack damage trimmed. Floor 1 boss now costs ~25-90 HP of 110.
Floors 4-5 tuning (bot skill 0.3/0.5/0.8): Storm Archon and God-King attack damage -10%, spear damage 23, Astral Sentinel projectile speed 340, Gilded Lancer damage 18. Bow bot (skill 0.5) still dies around 4-3; spear takes the most boss damage (close range).
Dagger backstab: hit an enemy from >105 degrees behind its facing for x2 damage (x1.4 on bosses). Enemies turn toward you at ~4 rad/s, so dash through them to get behind; telegraphing/charging enemies keep their locked direction.
Bow\/gun floors 4-5 (bot 0.5 and 0.8): the bow and gun bots were dying/stalling because their shots were blocked by pillars; player projectiles now ignore obstacles. Both now clear all five floors; bosses take 26-91s.

## Update: dash / armor / tree / hitboxes
- Dash phases through enemies, pillars and walls (room bounds still clamp); i-frames unchanged. Ending a dash inside a pillar pushes the hero out the nearest edge.
- All 8 weapons are unlocked from the start; the 8 visual forms are no longer shown in the weapon select (they still evolve in-run).
- Enemies, bosses and the dummy are hit on their whole sprite body (ellipse from the drawn sprite), not just a foot circle; enemy sprites get a pale rim-light shader.
- Wager Tree: tabs for General, Armor and each weapon (4 tiers x 2 specific nodes, tiers gate on the previous one). Totals are modest on purpose; NOT yet re-run through the balance sim.
- Armor: helm / chest / boots x 4 tiers, bought in the tree, worn pieces tint that band of the hero sprite in the tier colour (not new hand-drawn armour art; weapon-attack frames are not tinted).
- Structure outlines and hub labels removed; enemy "!" markers kept.
- NOT done: a full redraw of the hero's animations (the installed model cannot keep one character consistent across frames).
