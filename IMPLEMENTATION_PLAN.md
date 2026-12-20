# Implementation Plan
All 7 phases implemented at placeholder-art level; see PROJECT_STATUS.md. Next: real art, balance pass, audio, unique boss mechanics.
5 25 rooms from templates · 6 Enemies/bosses/elites · 7 Polish, audio hooks, VFX. Verify with smoke tests at each phase.

## Hades-direction pass (done)
- NPC story: StoryData conversations unlock with run history; milestone beats grant lasting gifts (tested).
- Hub dressed as a great hall (runner, colonnade, daises); rooms are octagonal platforms over an abyss.
- Art via local ComfyUI (Wan 2.2 5B): floors 1 and 3-5 enemies and all bosses (idle + attack pose), structures, floor tiles,
  altar weapons, Ferryman and Keeper. Floor 2 and its boss use the supplied Eternal Forge board.
- Hero: the supplied sheets re-cut whole (tools/hero_cut.py) plus a Hades-style pass (tools/hades_hero.py).
- Not possible with the installed model: a frame-consistent full redraw of the hero's animations.

## Relics and art pass (done)
- Room rewards are myth relics (RelicsData): 10 slots, 8 relics per slot and per weapon (2 per rarity), a 4-piece set per
  weapon whose full set summons a spirit; a new relic replaces the one in its slot. Stats below the old stacking boons
  (a power-ceiling test guards it). Effects: thunder, echo, nova, spirit (RelicEffects). Tests: tests/test_weapons.gd.
- Relic icons (tools/paint_relics.py), item cards with "replaces", the Esc menu slot grid with set bonuses; relics recolour
  the hero's parts and add a crown, glints, motes and a set sigil.
- Posed boss art for all five bosses (tools/paint_gate_warden.py, tools/paint_bosses.py); floor 1 spell sprites
  (tools/paint_spells.py); an enemy detail pass (tools/detail_enemies.py -> art/enemies/detail, originals kept).
- Each weapon has 3 relic powers of its own; sets have 6 pieces with (2) stat, (4) power, (6) huge bonus; three 2-piece
  pairs (Thought and Memory, Sun and Moon, the Dioscuri) drop for every weapon. The hub's Reliquary enshrines one found
  relic (shards, once) to wear into every run.
- Painted look: altar weapons and relic icons rendered by the local ComfyUI (tools/comfy/gen_relics.py ->
  tools/compose_real_icons.py; relics without a render keep their painted icon); leather-and-bronze menus and a HUD with
  health / power orbs, an action bar and an ornate boss bar (tools/paint_ui.py, scripts/ui/hud.gd).
- Hero attacks: the rigged moves (tools/rig_spear.py) now carry real body motion: AMP scales the step, crouch and lean
  per weapon (hands ride on the torso, feet planted, a jump lifts), and the blade trail is a smooth band.
- Next: painted attack frames from Wan image-to-video (test clip: tools/_gen/hero_i2v); finish composing relic icons as
  the render batch completes; hand-play balance of relic stats and boss fights.
