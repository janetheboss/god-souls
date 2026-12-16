# Known Issues / Limitations
- Player, weapon attacks and room props now use sprites cut from the supplied boards (see ASSET_MANIFEST.md). Enemies and bosses are hand-coded animated vector creatures (scripts/enemies/creature_art.gd), NOT painterly sprites like the supplied boards; NPCs are recolored hero sprites; floor tiles are still flat. Attack sprites only flip left/right (they do not rotate to aim up/down). Audio is fully procedural (scripts/core/audio.gd: 19 synthesized effects + a looping drone), not recorded sound.
- Weapon "forms" (8/weapon) are names + tier tint driven by weapon upgrades taken; no unique models. Sword/spear/hammer/bow/daggers form names are placeholders (only gun/claws/whip names come from the boards).
- Boss differences are pattern mix, stats and colors, not unique animations/mechanics.
- Floor hazards: static damage/slow rects plus per-floor periodic telegraphed strikes (Magma vents, Tidal geysers, Thorn eruptions, Lightning strikes, Void rifts; FloorsData "strike"), player-only damage, not in boss rooms. Enemy projectiles are stopped by obstacles (cover); the player's own arrows and bullets fly over scenery.
- Floor 2-5 props are simple shapes; fog/lighting is a tint + particles only.
- Balance is untuned; gamepad mapped but untested on hardware (left stick move, right stick aim, RT/RB attack, LT/LB special, A dash, X interact); settings only has volume and pixel filter.
- Only part of the art boards was inspected visually (Floor_1 terrain board and one weapon overview).
- tests/test_run.gd takes ~2.5 minutes.

Balance (tests/sim_balance.gd, bot skill 0.5, boss fights total for 5 bosses): sword 159s, spear 195s, hammer 192s, bow 195s, daggers 181s, claws 197s, whip 232s, gun ~268s before its last +11% damage. Sword damage 20, bow 26, gun 10, whip 23 after tuning.
Floors 1-3 tuning (bot skill 0.3 and 0.8): +1 enemy in combat/traversal/elite rooms, elite damage x1.5 and floor 1-3 elite HP +25%, Warden and Heart-Tree attack damage trimmed. Floor 1 boss now costs ~25-90 HP of 110.
Floors 4-5 tuning (bot skill 0.3/0.5/0.8): Storm Archon and God-King attack damage -10%, spear damage 23, Astral Sentinel projectile speed 340, Gilded Lancer damage 18. Bow bot (skill 0.5) still dies around 4-3; spear takes the most boss damage (close range).
Dagger backstab: hit an enemy from >105 degrees behind its facing for x2 damage (x1.4 on bosses). Enemies turn toward you at ~4 rad/s, so dash through them to get behind; telegraphing/charging enemies keep their locked direction.
Bow\/gun floors 4-5 (bot 0.5 and 0.8): the bow and gun bots were dying/stalling because their shots were blocked by pillars; player projectiles now ignore obstacles. Both now clear all five floors; bosses take 26-91s.
