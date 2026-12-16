# MASTER PROMPT — Build the playable roguelike foundation using the supplied art references

You are the lead gameplay engineer, technical architect, and implementation agent for this game. Work directly in the currently opened repository/workspace. Your job is to build a maintainable, playable base game with all five floors, all eight weapon families, the hub/progression foundation, room flow, enemies, bosses, UI, and save data. Do not merely write a plan: inspect the project, implement in tested stages, and keep the game runnable after every stage.

## 0. First: inspect before changing anything

1. Inspect the complete repository, existing engine/version, project settings, scripts, scenes, assets, tests, and Git status.
2. Do not overwrite or delete working systems without understanding them. Preserve existing project conventions and useful code.
3. If this is an empty project, use **Godot 4.x** with typed GDScript unless the repository clearly specifies another engine. If a different engine is already in use, stay with it; do not migrate engines.
4. Identify the actual project title from the repository. Some supplied reference images have embedded poster text such as “Aethon” or “Demon’s Wager”; these are image artifacts and are NOT authority for the final title, story, or branding.
5. Create or update `PROJECT_STATUS.md`, `GAME_DESIGN.md`, `TECHNICAL_ARCHITECTURE.md`, `ASSET_MANIFEST.md`, and `IMPLEMENTATION_PLAN.md` before major implementation. Keep them accurate as work progresses.
6. Create a Git checkpoint/branch before large changes if Git is available. Never expose secrets or overwrite user data.

## 1. Art references — mandatory use

The supplied folder is `Art_References/` (or its location inside this starter pack). Inspect every image and create an asset manifest with:
- file path;
- what it depicts;
- which weapon/floor/system it informs;
- whether it is concept-only or safe for direct runtime use;
- any limitations such as embedded labels, multiple frames, backgrounds, or inconsistent scale.

Use the weapon references for the weapon silhouettes, visual upgrade progression, attack arcs, elemental colors, and effects. Use the environment references for architecture, terrain materials, lighting, room silhouettes, structures, props, portals, and biome identity. Keep a consistent dark, hand-painted mythological action-roguelike aesthetic with strong silhouettes, dramatic lighting, painterly textures, and readable combat effects. Take broad stylistic inspiration from atmospheric mythological roguelikes; do not copy any specific copyrighted game map, character, UI, or asset.

**Critical:** these are concept boards, NOT clean sprite sheets or production-ready tilesets. Do not place an entire poster into the game as a floor texture. Do not blindly crop the tiny figures out of the boards and claim they are usable animations. Use them as visual guides. For the first playable build, create clean placeholder geometry/materials/sprites and effects that match the references. Build the asset pipeline so production art can replace placeholders later. If an image contains individual usable art only after manual inspection, document the exact crop and licensing/source status before using it.

## 2. Core game structure

Build a complete playable vertical slice that covers the whole run structure:
- A central hub between runs.
- A dungeon/run entrance.
- Weapon selection before a run.
- Five sequential floors/stages.
- Five rooms per floor, for 25 rooms per full run.
- Room 5 of each floor is that floor's boss encounter.
- Rooms 1–4 are combat, elite, event, reward, or traversal rooms selected from data-driven room pools. Ensure each floor's path reaches its boss.
- A run ends on player death or after the final boss; return to hub and correctly apply permanent vs run-only rewards.
- A complete victory/defeat loop, restart flow, and persistent save/load.

Do not create 25 unrelated hard-coded scenes. Use reusable room templates, modular room pieces, spawn points, encounter definitions, and data-driven room generation/selection. Rooms should have clear entrances/exits, readable combat space, collision boundaries, and a consistent camera.

## 3. Five floors / biome identity

Floor 1 has the supplied environment concept boards. Use these as the primary visual reference for the first floor, but resolve the different pictured biome suggestions into ONE coherent floor identity and a consistent palette. Recommended interpretation: **The Ashen Threshold / Tartarus-like ruined underworld** — dark basalt and cracked marble, red-orange fissures, ancient Greek-inspired columns, chained gates, broken statues, braziers, ash, and occasional cold blue soul-fire. Keep this coherent; do not randomly mix every biome from the concept collage into every room.

Create four further original, distinct floors. Use this suggested progression unless existing game documentation says otherwise:
- **Floor 1 — Ashen Threshold:** ruined basalt halls, prison gates, ash courtyards, red fissures, blue soul flames. Boss arena: a vast sealed underworld gate.
- **Floor 2 — Drowned Reliquary:** flooded temple ruins, submerged walkways, broken aqueducts, algae, teal water light, pressure vents. Boss arena: sunken sanctum.
- **Floor 3 — Thornwild Expanse:** corrupted mythic forest, roots through marble, poisonous growth, bioluminescent flora, overgrown shrines. Boss arena: ancient heart-tree clearing.
- **Floor 4 — Astral Citadel:** high divine fortress, floating stone platforms, gold/white marble, storm clouds, blue lightning, celestial machinery. Boss arena: shattered observatory.
- **Floor 5 — The Blackened Throne:** final corrupted divine palace, black marble, crimson/gold energy, fractured architecture, void sky, throne hall. Boss arena: final god-king chamber.

Each floor needs a coherent kit: at least 2–3 floor materials, 3–5 structural modules, 5–8 props, floor-specific lighting/fog/particles, 2–3 room layout templates, hazards, an elite enemy variant, and a boss arena. Use reusable modular pieces rather than hand-building every room from scratch.

## 4. Eight weapon families — do not add a staff

Implement exactly these eight families in the initial roster:
1. Sword — balanced melee, clear combo, directional slash.
2. Spear — longer melee reach, fast thrusts, charged pierce.
3. Hammer — slow heavy swings, impact, ground shockwave.
4. Bow — ranged precision shots, charge, piercing arrow.
5. Gun — ranged rapid fire/burst, recoil, reload or heat/ammo mechanic (choose one simple coherent model).
6. Daggers — fast close-range combo, dash/backstab identity.
7. Elemental Claws — rapid combo, lunges, elemental claw trails.
8. Chain Whip — extended melee reach, sweeping arc, pull/control attack.

No staff, no ninth weapon family. Make all weapon stats configurable in data resources/config files, not scattered hard-coded constants. Each weapon must have:
- a basic attack;
- a secondary/heavy/special attack;
- a dash attack or a weapon-specific dash modifier;
- clear hit detection and damage timing;
- attack cooldown/recovery;
- hit feedback, sound hooks, VFX hooks;
- a weapon-specific upgrade pool;
- a placeholder visual that clearly communicates its silhouette.

The reference boards describe eight visual forms per weapon across Common, Rare, Epic, and Legendary tiers. Architect the upgrade/visual system to support these forms, but do not attempt to hand-author 64 separate production models in the first milestone. Implement a small functional set first and make the remaining forms data entries/placeholders. Upgrades must affect gameplay as well as appearance where appropriate. Separate attack logic from weapon appearance and VFX so one animation behavior can support multiple weapon forms.

## 5. Upgrade and rarity system

Use the current rarity weights as configurable defaults:
- Common: 50%
- Rare: 25%
- Epic: 15%
- Legendary: 10%

Normalize/validate weights in one place. A reward selection must only offer upgrades compatible with the selected weapon, plus explicitly tagged universal upgrades. Upgrade definitions should include id, name, rarity, description, stat modifiers, behavior hooks, and visual effect key. Ensure stacking rules and caps are explicit and tested. Do not let a visual-only upgrade silently claim to improve damage.

## 6. Player and combat foundation

Implement:
- responsive movement, acceleration/deceleration, facing direction;
- jump/fall/land only if compatible with the selected camera/physics design; do not add fake platforming if the game is top-down;
- dash with invulnerability window, cooldown, and readable trail;
- health, damage, temporary invulnerability, death, and run reset;
- basic attack state machine with interrupt/recovery rules;
- enemy targeting/hit detection that works with the 2.5D camera;
- damage numbers or clear hit feedback;
- pause/settings and game-over/victory screens.

Choose one camera/coordinate model after inspecting the project. If starting fresh, use a 2.5D presentation with a 3D environment and readable 2D/3D characters/effects, but keep combat collision and movement on a clear gameplay plane. Document the coordinate model and avoid mixing incompatible depth axes.

## 7. Enemies and bosses

Create a reusable enemy architecture with data-driven health, movement, attack patterns, damage, telegraphs, and drops. For the first complete version:
- at least 3 normal enemy archetypes per floor;
- at least 1 elite variant per floor;
- 1 unique boss per floor (5 bosses total).

Enemy attacks must telegraph clearly, have fair hitboxes, and be testable. Bosses need at least two phases or a clear escalation mechanic, a health bar, arena boundaries, and a reward on defeat. Avoid copy-pasting one boss with different colors; each boss should have a distinct combat identity.

## 8. Hub, progression, economy, and save system

Create a functional hub with:
- run entrance;
- weapon selection area;
- permanent upgrade/tree interaction point;
- reward/currency display;
- NPC placeholders with interaction prompts and short tutorial dialogue;
- clear route back from a completed/failed run.

Separate persistent currency/progression from temporary run rewards. Persist unlocked weapons, permanent upgrades, currency, settings, and basic run statistics. Use versioned save data with safe defaults and validation. Do not lose permanent progress on death. Keep economy values configurable and avoid unbalanced free infinite rewards.

## 9. UI/UX

Implement readable UI for:
- main menu / continue / new run / settings / quit;
- hub and interaction prompts;
- weapon selection and weapon descriptions;
- health, dash cooldown, selected weapon, current upgrades, room/floor progress;
- reward choice screen with rarity and stat changes;
- boss health bar;
- pause, defeat, and victory screens.

Keep UI data-driven and scalable. Use temporary fonts/icons if final UI assets are not available. Do not reproduce the typography or UI frame designs embedded in the concept posters.

## 10. Technical quality requirements

- Use modular scenes/components and data-driven definitions.
- Separate player, weapon, enemy, room, floor, reward, save, UI, and audio responsibilities.
- Avoid one giant script or a monolithic scene.
- Use typed code where supported, clear names, comments for non-obvious logic, and consistent formatting.
- Add unit/integration tests or automated smoke tests for critical systems: room progression, boss gate, weapon damage, dash invulnerability, upgrade compatibility/rarity, save/load, death reset, victory completion.
- Add a debug menu or developer commands to jump to a floor/room, spawn enemies, grant upgrades, and reset save data (with a confirmation).
- Ensure no missing-resource errors, no broken references, and no fatal runtime errors.
- Keep a `KNOWN_ISSUES.md` and report limitations honestly.

## 11. Implementation order — work in phases, but deliver the complete base game

Do not try to build everything in one uncontrolled pass. Implement and verify each phase before moving on:

**Phase 1 — Repository and playable foundation**
- Audit project, architecture, input, camera, player controller, collision, one test room, health, dash, UI shell.
- Deliver a runnable scene and a smoke-test report.

**Phase 2 — Eight weapon prototypes**
- Implement all eight weapons with distinct attack logic and hit detection.
- Add training dummy and automated damage tests.
- Add weapon selection.

**Phase 3 — Upgrade/reward system**
- Add rarity weights, weapon-specific pools, universal pool, stacking/caps, and reward UI.
- Add at least 2 functional upgrades per weapon as a first pass.

**Phase 4 — Floor framework and hub**
- Build hub, run state, floor/room data model, transition flow, save/load.
- Make all five floor themes loadable from data.

**Phase 5 — Five complete floor layouts**
- Build reusable room templates and 25 room definitions (five per floor, room 5 boss).
- Ensure room progression and rewards work from start to finish.
- Floor 1 must use the supplied environment images as visual guidance. Floors 2–5 use the original themes defined above.

**Phase 6 — Enemies and bosses**
- Implement at least 3 enemy archetypes and 1 boss per floor, then add elite variants.
- Test all five boss encounters.

**Phase 7 — Presentation and polish**
- Add environment props, lighting, VFX, audio hooks, UI feedback, animation placeholders, and performance optimization.
- Replace placeholders only when clean assets are available; never use the concept boards as finished atlases.

At the end of each phase:
1. Run the project and relevant tests.
2. Fix regressions before proceeding.
3. Update project docs and `PROJECT_STATUS.md`.
4. Report exactly what works, what is incomplete, and the next concrete task.

## 12. Definition of done for the base-game milestone

A player can launch the game, enter the hub, choose any of the eight weapons, start a run, play through five floors with five rooms each, receive appropriate rewards/upgrades, fight five distinct floor bosses, die or win, return to the hub, and retain permanent progression. All five floors must be visually distinguishable even if some final art is placeholder quality. All weapon attacks must be functional and distinct. Save/load and core smoke tests must pass.

Begin now with repository inspection and Phase 1. Do not stop after producing a plan. Do not claim the entire game is complete until the definition of done has been tested.
