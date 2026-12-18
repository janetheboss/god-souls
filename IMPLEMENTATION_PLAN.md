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
