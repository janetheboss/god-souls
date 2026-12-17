<!-- FALLEN_GOD_GUIDANCE_START -->
## Fallen God - Claude Code project instructions

### Required skills
- For every game-development task, load the GameDev Agent Skills `router` first.
- Follow the router's selected Godot skill(s). Use the installed Godot plugin skills for engine-specific work.
- Load only skills relevant to the current task; do not dump every skill into context.
- If a skill is unavailable, say so honestly and proceed carefully.

### Project rules
- This is intended to be a Godot 4 project. First inspect `project.godot`, current scenes, scripts, assets and architecture.
- Preserve working systems. Do not replace whole files or systems without understanding dependencies and explaining why.
- Prefer modular, data-driven systems over giant scripts and hard-coded weapon/enemy logic.
- Keep player movement, weapons, attack hitboxes, damage, enemies, rooms, bosses, upgrades, UI, saving and progression independently testable.
- Do not silently change established game-design decisions.
- Inspect existing assets and `Art_References/` before inventing or replacing art.

### Game direction
- 2.5D dark-fantasy action roguelike with hand-painted, myth-inspired visuals.
- Eight weapon families: sword, spear, hammer, bow, gun, daggers, elemental claws and chain whip.
- Five floors, five rooms per floor, with a boss room at the end of each floor.
- Use supplied images as visual references. Concept boards are not production-ready sprite sheets or tilesets: never import an entire poster as a finished asset. Extract/clean individual elements only when appropriate, preserve originals, and report manual cleanup required.
- Keep combat readable: anticipation, active frames, recovery, clear hit feedback, enemy telegraphs and distinct weapon identities.

### Implementation and verification
- Build a playable vertical slice before attempting the entire game.
- Implement real gameplay, not mockups: input, movement, collision, hitboxes, damage, enemy reactions, room transitions and win/lose states must function.
- After meaningful changes, run relevant Godot headless checks/tests where available. If GUI testing is required, provide exact manual steps.
- Never claim a feature works unless it has been run or tested. Report commands, results, failures and remaining work honestly.
- Avoid destructive commands. Never delete or overwrite user assets without explicit approval.
- Maintain `docs/IMPLEMENTATION_PLAN.md` and update milestones as they are completed.
<!-- FALLEN_GOD_GUIDANCE_END -->
