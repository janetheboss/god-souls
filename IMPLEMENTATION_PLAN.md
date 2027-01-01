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
- Painted attacks: the local Wan 2.2 image-to-video animates the hero's own ready stance through each combo move
  (tools/comfy/gen_hero_attacks.py, 704 px, several seeds per move); tools/install_hero_attacks.py keys out the
  background, rejects frames that drift (size, colours, black slabs, sudden jumps) and takes that barely move, keeps the
  best take, and holds his feet on his spot. A weapon plays painted frames only with its whole 3-hit combo painted:
  sword, daggers, claws, spear and hammer now; bow and gun (and all specials and dash attacks) stay on the rig.
  REJECT in the installer lists takes failed by eye. All 160 relic icons are painted renders.
- Nine set-equipment sets (GAME_DESIGN.md "Equipment sets"): 54 pieces with painted icons (tools/comfy/gen_relics.py
  SET_LOOK), tiers as "mech_<set>" stats so RunState.refresh turns every mechanic on and off; SetEffects runs the meters,
  ultimates (F), summons (C), pets, procs and per-set auras; Ally is one data-driven body for all 12 summons and pets
  (painted by tools/comfy/gen_allies.py); enemies gained poison, damage-taken amps (wound, curse, mark) and a short
  aggro on nearby allies (never bosses); the equipment screen shows "2/6 Name: ACTIVE / LOCKED" and missing pieces;
  the HUD shows the set's meter and what F and C do. tests/test_sets.gd covers every set.
- Action-RPG attack flow: swings plant the hero (he all but stops) and holding attack keeps him attacking in place;
  once the blow lands and attack is let go, moving cuts the follow-through at once; a tap in the cooldown is buffered
  (0.15 s); only finishers, specials and big crits freeze the game (a held chain no longer stutters); painted moves
  have 16 frames and fade into the ready stance; faster acceleration and stops (3200 / 3800).
- Realistic hero (WeaponArt.REAL_HERO): a painted knight replaces the pixel sheet everywhere: idle, run,
  walk (a full two-step cycle from a mid-stride walk-in-place take, tools/comfy/gen_hero_walk.py), dash, hurt, death fall (tools/install_hero_moves.py), a ready
  stance per weapon holding its altar painting (tools/comfy/gen_hero_gear.py), and every weapon's full painted combo,
  dash and special (tools/comfy/gen_hero_attacks_real.py, cut by eye; install_hero_attacks.SEQ).
  The gun special plays the shot's frames. Charging (bow, spear) plays the painted
  shot's / second thrust's wind-up as the charge fills (Player.CHARGE_MOVE); the release plays its strike on.
- Weapons pass 2: new altar paintings for all seven (tools/comfy/gen_altar.py, ALTAR_DIR=altar2): real short daggers
  (crossed pair on the altar, one per fist in hand), a six-shot revolver, a gauntlet with three straight knuckle blades.
  Gun is a revolver: 6 heavy shots, R (or Q) reloads, auto-reload when empty, special fans the hammer to empty the
  cylinder; he holds his aim between shots. Claws play as a berserker: every slash steps him forward, hits build Frenzy
  (faster slashes, +0.4 HP per hit, lost after 1.6 s without a hit), three-line gash slashes, special pounces on the
  nearest foe and shreds it (6 slashes, the last a heavy cross).
  Every weapon's painted attacks re-rendered with the new altar weapon in hand (gen_hero_gear.py ->
  gen_hero_attacks_real.py -> install_hero_attacks.py, cut by eye): hammer
  slams that land, a levelled spear guard with level thrusts, an upright bow draw, a one-handed revolver shot,
  short daggers, three-bladed claws, and the sword with its new blade.
- Realistic enemies: all 32 spawned enemies repainted (tools/comfy/gen_enemies_real.py, art/enemies/real/); bosses
  load art/bosses_real/ when present.
- World repaint (grim realistic dark fantasy, painted locally): lobby, title, five floors, walls, abysses, hazards, props,
  litter, NPCs (tools/comfy/gen_world.py -> tools/install_world_real.py -> art/world, art/*/real), effects
  (tools/paint_fx_real.py), light pools and raised masonry (room.gd, tex_layer.gd), blackened iron menus (paint_ui.py).
- Cast repaint: the hero is a knight in battered steel, horned helm and torn crimson cape (gen_hero_base.py, movement
  gen_hero_moves.py + gen_hero_walk.py, 29 attacks gen_hero_attacks_real.py); moves cut by eye from the best frames are
  listed in install_hero_attacks.SEQ. All 5 bosses and 27 enemies are painted stills animated by gen_foe_moves.py and
  cut by install_foes.py (its SEQ): bosses in art/bosses_real/ (burning cracks from phase two), enemies in
  art/enemies/anim/. Many walks are one good step played there and back; archers and the thorn crawler barely step.
  A painted strike arrives as its blow deals damage (Player.painted_frame), shots leave from the aimed pose and are drawn
  from barrel height (Projectile.lift). Known flaws: the bow keeps an arrow on the string after a shot; the Throne
  Guard's shield warps at the end of his lunge. Summons are painted stills (art/allies/real/). Figures are brightened at install to read on dark floors (tools/lift.py).
- Relic icons repainted to match (tools/comfy/gen_relics_real.py -> tools/compose_real_icons.py): weapon relics start from
  the altar paintings, and boots, gauntlets and other shapes that words alone get wrong start from a picture of the right
  object (its START table).
- Rifts (GAME_DESIGN.md "Rifts") replaced the 5 x 5 rooms and the old skills. RiftMap (scripts/run/rift_map.gd) makes each long
  floor from a seed as one grid; RiftGround draws it, Room runs it (packs, bar, seal, boss, portal), RunController the run.
  Elite powers: AffixData + EliteKit. Levels, drops and all tuning: RiftData. Gem webs: GemData + scripts/ui/gem_web.gd.
  Items are owned (save.items id -> level) and worn per weapon (save.worn). SaveService converts version 1 saves once.
  Tests: tests/test_rift_map.gd, tests/test_rift.gd (balance table for levels 1-150), tests/test_play.gd (the whole way with
  real keys and buttons), tests/sim_balance.gd plays a rift (weapon, level, skill, floors, geared, theme, boss).
  Run the suites with --fixed-fps 60: they then take seconds, not minutes.
- Foe walks and strikes led by a drawn skeleton (tools/comfy/gen_foe_pose.py, Wan 2.2 Fun Control 5B) loop exactly.
- The redesign (GAME_DESIGN.md "The redesign: loot, abilities and wagers"), done:
  rolled items (scripts/data/item_data.gd; save.items id -> {level, lines, sealed}, save version 3);
  Power and 42 skills (skills_data.gd is the data, player/skill_runner.gd the shapes, player/skill_field.gd what stays on the
  ground; icons tools/comfy/gen_skill_icons.py), since replaced by four abilities a weapon, see Fast hands;
  character sheet on I (Screens.sheet, also the Reliquary); Wager Table and rift terms (wager_data.gd);
  Remains, blood, crit and drop feedback, Slaughter (RunController.streak), camera zoom (Player.ZOOM).
  Life steal is capped at 5% of max life a second (WeaponController.LEECH_PER_S). Curves: RiftData.hp_mult / dmg_mult,
  refitted with tests/sim_balance.gd, whose bot now casts skills (NOSKILL=1: blows only) and can take terms (last argument).
  Tests: tests/test_skills.gd casts all 42 at real foes; wagers in test_rift.gd; the way through the screens in test_play.gd.
  In the lobby Tab changes the weapon.
- Fast hands (GAME_DESIGN.md "Fast hands"), done:
  controls (Mover: click to walk round rock, run up to a foe, walk to and use things; InputSetup; tests/test_controls.gd drives
  it with real mouse events); four abilities a weapon (skills_data.gd, runes from the notable gems of arms 1-4, SkillRunner);
  hits know their source (WeaponController.source: "" a plain blow, an ability's id, "proc") and procs set nothing else off;
  stats lent for a while are named layers (Modifiers.set_layer), never added and subtracted;
  every item legendary or of a set (relics_data.gd), each with powers written as data (legend_data.gd), run by LegendFx, which
  also writes the card text; tests/test_legends.gd sets off all of them and measures the difference;
  21 sets, three a weapon (LegendData.SETS; the owner's nine also keep SetEffects); RewardRoller: a set calls its missing pieces;
  looks: look_data.gd (cloth, metal), art/hero/worn (tools/install_worn.py from the item paintings, tools/comfy/gen_backs.py for
  the back pieces), pinned by art/hero/anchors.json (tools/hero_anchors.py: where his head is in all 400 frames).
  Save version 4; the save from before is kept beside it as .v<n>.bak.
- Elements, three legendaries, sets rebuilt (GAME_DESIGN.md "Items", "Sets"), done: SkillsData "el" / ELEMENTS / PLAIN_EL,
  LegendFx.hour / swell / clocks (the HUD's timers), RelicsData.JOKER, Modifiers "guard" and "might", the Reliquary and saves
  legendaries only, RewardRoller 60% sets until one is whole, RiftData.DEEP_HP / DEEP_DMG, Ally.power by the hero's own strength,
  tests/bench_sets.gd. docs/LEGENDARIES.md and docs/SETS.md are written by tools/list_items.gd.
- Seven floors, twenty-one bosses, the solid world (GAME_DESIGN.md "Seven floors, twenty-one bosses, a solid world"):
  Stage (3D under the 2D fight), Hazard, BossMoves, Barrier, EliteKit's eleven new powers, SkillTree, 84 runes (SkillsData),
  Screens.swap and one _back per screen, three new themes (art 10-12). Tests: test_bosses.gd (in four parts), test_menus.gd.
  Art: tools/comfy/gen_foes.py BOSS2 + gen_foe_moves.py ACT2 -> tools/install_foes.py boss2 (.webp); gen_tree_icons.py;
  gen_world.py floor/10-12 -> install_world_real.py more.
- Next: 8-direction facing (the hero is side view only);
    set transformations change only auras and the relic tint, not the hero's body art; minions have no sounds of their own;
  hand-play balance of relic stats, set mechanics and boss fights.

## 3D bodies and magic (24 December 2026)

- [x] Item cards under the mouse (altar, pause menu, wager table), 14 two-piece combos with pictures
- [x] All 21 bosses painted and moving
- [x] `tools/comfy/gen_3d.py` (painting to model), `tools/rig3d.py` (skeleton, weights, cape), `tools/merge_clips.py` (70 clips), `Puppets`, `Fallen`
- [x] `Spells`: every effect and all 28 abilities in 3D
- [x] The Rime Colossus and the hero's body
- [x] The hero's seven weapons, all 27 foes, 21 bosses, 12 helpers and the lobby's two as models
- [x] A set's cloth and metal colours, its emblem on his back and its six-piece light on the 3D body
- [x] Frame rate with an idle card (RTX 3060 laptop, 1280x720): 140 fps empty, 94 with 30 mixed foes, 84 with 30 of the heaviest
- [x] Crowns (one ring, nine metals), the helms of Ajax and the Tarnhelm on his head
- [x] Item text whole and inside its frame in every menu, however long the set (`Screens._panel`, `test_menus`)
- [x] Attack effects with volume: blades of force, standing waves, wound light, horns; boss and elite hazards (`HazardBody`)
- [x] Elite rings and signs, set sigils and auras, relic spirits and raised walls in 3D (`Auras`)
- [x] Stun, chill, burn and root marks in 3D (`Auras.marks`); a stun holds foes, elites' powers and the hero himself completely (`test_stun`)
- [x] Bug hunt: saves written beside the old one and kept in pairs (`test_save`), the whole game on a gamepad alone (`test_pad`), the Mirror Queen's likenesses in 3D, a run left while dying
- [x] The double (his own body, arms and dress), the spider and the glow under every boss in 3D
- [x] Healing orbs, the light on loot, the ring under his feet and the portal in 3D
- [x] Damage numbers in solid letters, blood that flies and stains, dropped weapons, helms and pauldrons as objects (`art/models/loot.json`, `tools/match_loot.py`)
- [x] Rings, amulets, armour, gloves, belts and boots on the ground as objects (matched by `tools/match_loot.py`; trousers lie as belts: the model maker tears them)
- [x] New attacks for spear, hammer, daggers, claws, bow and gun, each blow running into the next (`tools/merge_clips.py`, `Player.MOVES3`)
- [x] Life over the foes' heads as a glass of blood in a trough, gold for elites, green for helpers with a band that runs out with their time (`Auras.life_bar`)
- [x] The sword's three blows made anew, each running into the next (`SwordR`, `SwordL`, `SwordOver` in `tools/merge_clips.py`); the practice dummy in 3D
- [x] All 20 helms and all 30 pauldrons on the 3D hero
- [x] The Plague Quarter: streets, house fronts, four foes, the Carrion Regent and the Bell Tyrant (`tools/_gen/new3d.py` was the builder: painting, model, joints by eye)
- [x] The Shattered Isles: islands and bridges over the night sky, four foes, the Thousandfold Eye and Gravewing
- [x] The Flesh Warrens: a knot of living tunnels, four foes, the Hungering Maw and the Flayed King
- [x] The Endless Library: halls of shelves, four foes, the Blind Archivist and the Wax Matriarch
- [x] Every six-piece set has a mechanic of its own (`SetSigns`, `test_signs`), level with what it was before (`bench_sets`)
- [x] Fluid combat: bodies glide between game steps on fast screens (`Stage.actor/where`), one movement melts into the next (`Puppets.pose`), blows bite and follow through, foes gather speed, recoil and are thrown by the last blow (`Fallen`); in a horde of more than 14 each foe is posed every other frame
- [x] A find (user, 2026-12-25): what he wears to the left, or nothing at all if the place is empty; the find to the right (`Screens.loot`, `_versus`). An item's card names its set with how many he has (4/6), every piece, his in the light, and each step's gift (`_brief`, `_set_says`); the same card at the mouse in every menu, the count under the ground's label too
- [x] Spinning hammers, hazards and wind-up warnings are drawn at the moment on the screen (`Stage.seen`, `Hazard._s`, `Enemy.shown_dir`)
- [x] The weapon altar shows each weapon in a painted scene of its own (`tools/comfy/gen_altar_scenes.py`)
- [x] Nine bosses for the three maps that borrowed theirs, three moves each that nobody else has: the Buried Sun-King, the Ossuary Giant and the Sirocco (Bone Dunes); the Red Cardinal, the Abbess of Thorns and the Grand Organist (Crimson Cathedral); Old Lanternjaw, the Geode Queen and the Moth Empress (Glimmering Deep). Wings that beat (`Puppets.flap`), organ pipes that sound (`Puppets.pipes`), a lantern that shines, whirlwinds (`HazardBody.funnel`)
- [x] The daggers are an assassin's: a fourth blow past the foe and into its back, Fan of Knives, Shadow Step that leaves foes open, Smoke Bomb and ambush (`SkillRunner.hidden`), Seven Unspoken Names from back to back; the claws' damage cut by a third
- [x] Seven brand-new altar weapons, each with a place of its own, in his hands in 3D as well (`tools/comfy/gen_altar_weapons.py`, `gen_altar_scenes.py`)
- [x] The wager shrine (heal / a set piece / shards): a demon's hand with a flame over it, the three gifts round it and a shaft of light, the same on every floor, a gold star on the map from the start (`Auras.shrine`)
- [x] All fourteen maps built anew: painted grounds, whole wall fronts, cliffs, round floor pieces, fires and statues along the walls, mist and falling light (`Terrain`, `Dressing`, `test_terrain`, docs/MAPS_PLAN.md); pools hurt where they are drawn (`Room.burns`)
- [x] Portals: the next floor's paintings and creatures are made ready beside the game (`WeaponArt.fetch`, `Puppets.expect`): 0.7 s instead of 1.6
- [x] Speed at 1920x1080 with 14 foes awake on the new maps: 97-117 frames a second (RTX 3060 laptop); 30 foes at 1280x720: 78-90
- [x] One look for everything (user, 2026-12-25: "make everything in the art style of dablo 3"), all of it our own designs:
  - every 3D figure drawn with a mean of nine samples, a soft dark edge, a warm rim to his lamp and a cold one from above (`Outline.SOLID`), new lights (`Puppets`)
  - the hero anew: ornate plate, horned skull helm, a cape of real folds (`tools/_gen/m3d/hero_new.glb` -> `rig3d.py hero`); the ferryman and the keeper too
  - HUD: life in a gargoyle's claws, Power between an angel's wings, orbs of moving liquid (`Hud.ORB`), a carved bar, a horned skull over the boss bar, a framed map
  - menus: carved gold frames (`FrameBox`), enamel plaques (`PlaqueBox`), sockets with the shape of what belongs there, gems, molten titles in Cinzel (OFL, art/fonts), painted scenes and portraits (`tools/comfy/gen_ui.py` -> `tools/ui_from_paint.py`)
  - the lobby's marble floor, its furniture standing lit in the hall (`Hub._furnish`); blood stones for warnings, golden signs for news, round glowing dust
- [x] Every icon anew (user, 2026-12-25: "redo the item and skill icons as well"): 283 items, 12 pieces of the armour shop (which had none), 28 abilities and 25 pictures of what items set off, 7 plain blows, 84 runes, 47 passives and great powers.
  - what each shows is written in `tools/comfy/icon_words.py`; `tools/comfy/gen_icons.py` paints it (from a rough sketch where words alone draw the wrong thing: pauldrons, spears, hammers, bows, gloves, belts); `tools/icons_from_paint.py` cuts, lights and installs it
  - an item lies on smoke in the colour of its worth, an ability is one act in one burning colour; every picture in a menu sits in a carved socket (`Screens.socket`); the bar shows the potion, the dash and the blow as pictures too
  - `test_weapons` holds every two pictures of a kind apart (1,106 pairs of the old item icons were all but the same)
  - the 20 helms and 21 pairs of pauldrons he wears are modelled from the new pictures, and the 9 sets without pauldrons of their own got new ones; every pauldron faces outward and domes over the shoulder (`rig3d.worn`), hung on the shoulder instead of the arm (`Puppets.wear`)
- [x] The Wager Table (user, 2026-12-25): items on a shelf by place, each stat with its range, its roll as a bar and its own button, all at once, or the Last Bet; an item is found in a run with the lines he left on it there (`ItemData.meet`), and a find never spoils a better copy
- [x] The Reliquary: three places to the left, every legendary in order to the right (`Screens._reliquary`, `_shelf`)
- [x] The mouse pointer: the system's own in another dress, so no effect lies over it; red on a foe (`Pointer`, `tools/pointer.py`)
- [x] All fourteen maps and the lobby built from real scanned stone, wood, sand, snow and models instead of generated paintings (`tools/scans.py`, `tools/scan_props.gd`, `Terrain._stones`, docs/MAPS_PLAN.md, docs/CREDITS_SCANS.md)

## Classes instead of weapons (25 December 2026, docs/CLASSES_PLAN.md)

- [x] Five classes with twelve spells each and four enhancements a spell, unlocked with shards (`ClassData`, `SkillsData`, `GemData`; docs/SPELLS.md)
- [x] The druid's bear, wolf and stag: bodies, blows and stats of their own
- [x] One altar for class, spells and enhancements (`Screens.altar`); the weapon altar and the skill tree are gone
- [x] The Reliquary per class, with three legendaries owned from the start
- [x] All 21 sets, the pairs and every legendary made anew around the classes' spells; 24 new weapons (`tools/item_lists.gd` writes docs/SETS.md and docs/LEGENDARIES.md)
- [x] Bodies for hunter, druid, monk and mage, staff, axe, orb and shield in hand, portraits, 40 spell icons, 28 weapon icons
- [x] Saves turned over: items stay, what the trees cost comes back (`SaveService.validate`, version 6)
- [ ] Played by hand by the user, and tuned by what they say

## Five classes reworked from the user's own lists (26 December 2026)

The user wrote out the mage's twelve spells and the monk's, each with four enhancements ("a fire ball with 4 enhances to 1 will make it very big 2 will make it an explosion ..."), and "imagine the other character abilities in the same way".
The lists, and what each line became: docs/MAGE_MONK_PLAN.md. All spells: docs/SPELLS.md.

- [x] Mage: fire, ice, thunder and the arcane; an elemental that stands behind his shoulder and fights with its fists (a body of its own), circles for each element, two teleports or a dash, four boosts
- [x] Monk: palms, a thousand punches that quicken him, dashes, an aura that is on while it lies on the bar, a mark, seven sides, five temple pillars (bell, dragon, tiger, tortoise, wind dragon), four stances, five beasts; real kicks, palms and prayer (seven new clips)
- [x] Knight, demon hunter, druid: enhancements that make something else of a spell, not only "wider" or "cheaper"
- [x] An enhancement may change a spell's shape; charges, gifts, auras, marks, weakness, dodge, splash (`SkillsData`, `SkillRunner`, `SkillField`)
- [x] Old saves: what was learned for a spell that is gone is learned for the one in its place (`SkillsData.NOW`)
- [x] The sets and legendaries of mage and monk follow their new spells; all 21 sets within a band of each other at level 50 (`tests/bench_sets.gd`)
- [ ] Played by hand by the user

## The hunter by the user's own list, a druid and a knight closer to what they asked for (26 December 2026, docs/HUNTER_DRUID_KNIGHT_PLAN.md)

- [x] Demon hunter: the user's eleven abilities and two more, enhancement order kept; Multishot in four elements, a back flip, four beasts at heel, a knife that frees the flip, an avatar with wings, grenades and rockets, a refused death every 90 s
- [x] Power has a name for each: Fury, Spirit, Wrath (`ClassData.FUEL`); some attacks bring it instead of costing it (`gain`)
- [x] Druid: the beast comes with the spell and stays until he works nature's magic or eight seconds pass without a blow; no spell is only a change of shape any more
- [x] Knight: a war horse he rides through them, a law that is always about him, heaven's fist, a sentence that is carried out a breath later
- [x] New kinds of spell (`flip`, `ride`, `vow`) and what may lie upon him (`answer`, `salvo`, `grows`, `saves`, `hide`), in `SkillRunner`; `tests/test_twists.gd -- hunter|druid|knight`
- [x] A panther, a wolf and a war horse made here (`tools/comfy/gen_spirits.py`, `tools/rig3d.py`); two new moves (`KnifeThrow`, `Ride`); 19 icons
- [x] Hiding ends by itself (it had lasted until he struck)
- [x] Their 13 sets retuned: all between 2,300 and 3,600 at level 50 (`tests/bench_sets.gd`)
- [ ] Played by hand by the user

## Auto aim, free rerolls, and nothing that stops the game when a room is entered (27 December 2026)
The user: a smaller tornado for the Monkey King, auto aim for the controller for every class, every stat rerolled into any other but none twice on an item, only what is worn
and what lies in the chest on the wager table, no lag on entering a room, and the game easier to read.
- [x] Monkey King: the tornado reaches 145 px instead of 215 and is drawn narrower, lower and thinner, with half the dust; its blows are as strong as they were, but it reaches fewer
- [x] Auto aim (`Player._pad_aim`, `_ahead`, `_short`): with a gamepad he finds his foe by himself, whatever his class, stays with it, leads his shots, and in melee runs the last steps up to it; the right stick chooses another. The foe he means has a red ring (`Auras.aimed`) and a red edge (`Outline.meant`), with the mouse the one it points at. `tests/test_aim.gd -- <class>` plays every arm and every spell that way
- [ ] Auto aim tried with a real controller by the user
- [x] Rerolls (`WagerData.places`, `open_stats`): the fixed stats of an item can be thrown again as well as the rolled ones (`item.made`), each into any of the 22 there are, never into one the item has already; what a fixed stat becomes is as strong as it was. What only one item can do is thrown one by one, never with "Reroll all": it does not come back. A throw costs 15 instead of 40 (times the item's level), because a certain stat is about three times as rare as before; the Last Bet costs what it did
- [x] The wager table shows what the chosen class wears and, below it, what lies in the chest and nobody wears
- [x] Entering a room: what takes its time to make is made one to a picture (`Stage.turn`), the numbers of a floor lie ready, only foes in sight have a body (`Enemy.in_sight`), and the bodies' sheet holds 36 instead of 64, with a second one for crowds (`Puppets.MORE`). Past 100 pictures a second the sheet is painted for every other one, and `Pace` goes down to the next even rate (72 of 144) where the computer cannot keep up: the user's own setting ran the graphics card at 95 % and 86 degrees
- [x] The lag measured in a real window at 1920 x 1080 with the user's setting (`tools/_gen/_floor2.gd`, `_deathcost.gd`, `_hitch.gd`, on a desktop nobody sees). In one go, before and after: the step to the next floor 380 to 600 ms, now 111 to 188; ten foes falling to one blow for the first time on a floor 137 ms, now 7; a great item falling 6 to 99 ms, now 1.4; the longest stop within a fight 54 ms, now 33
- [x] What made it so: a floor's map, collision walls and rock are reckoned on another core while he still fights on the one before (`Room.ahead`, `Terrain.lay`), its pictures are read, cut and laid on the graphics card from there too (`WeaponArt.fetch`, `Dressing.pictures`), the models of all loot are read once in the lobby and kept (`Auras.fetch`), blood, sparks and blots lie ready (`Spells.READY`), and whoever has fallen no longer has a second body made for its last picture
- [x] What is left of a change of place happens in the dark (`Game.behind`, `Veil`): a fade of 0.14 s, 0.3 s of black between floors, 0.8 s from the lobby into a run, 2.8 s into the first lobby ("Loading")
- [ ] An effect that is seen for the very first time on a computer may still stop the game once for up to 0.1 s (its shader is made then)
- [x] The camera stands farther off (1.0 instead of 1.22, with a boss 0.92 instead of 1.0): a fifth more to be seen to every side
- [x] Easier to read: one number over each foe that counts up ("10.4K") instead of a heap of them (`Fx.hurt`, `Spells.tally`); the hero's outline in gold over foes and fire alike (`Player._show_edge`); a struck foe flares up four times a second at most and no longer to white; fire on foes thin enough to see them in it; stronger letters in every text

## The druid's sets, and menus and altars that work as in Diablo 3 (27 December 2026)
The user: the druid's sets anew, one that makes the wolf's spells strong, one for the bear's, one for a pure spell build; and "make how the menus and all altars work like in diablo 3".
- [x] A power may mean a whole kind of spells: `form:wolf`, `form:bear`, `form:nature` (`SkillsData.meant`), an enhancement that makes another beast's of a spell counted; every card lists them by name
- [x] **Skin of the Howling Moon** is the wolf's: his spells at half cost and half cooldown, each hit a scent of blood (20: +45% each, and faster), half the harm, the pack every 14th hit
- [x] **Weight of the Mountain Bear** (before: Harvest of Jade Teeth, the pieces one has stay; new names and paintings) is the bear's: a stack of wrath for every second he is it (10: +150% each), half the harm, an earthquake with every fourth of his spells
- [x] **Dragon Sovereign** is the caster's: nine times the damage for all he does as neither of them, storm and stone call each other, up to five different spells count
- [x] Measured (`tests/bench_sets.gd`, rift 100): wolf 8900, bear 7900, caster 7850, the summoner's Loom Mother 7540 (raised); before all four lay between 4700 and 6900. The bear and the caster stand twice what the wolf does
- [x] How Diablo 3 does it, looked up, not remembered: the enchanter shows three choices, the first being what it was; the cube has a list of recipes and one button; pylons work at a touch for 30 s
- [x] **The Wager Table is the enchanter** (`Screens.wager_table`, `_bag`): to the left the thing on the table, to the right what he wears and what lies in the chest. One stat is chosen and paid for (30 a throw), two others are thrown, and he takes one of them or keeps what it was. The throw lies with the item (`item.offer`, checked in `ItemData.clean`) until he has chosen: leaving loses nothing and wins nothing. Kept against Diablo 3, because the user wants it so: every stat can be replaced, not one per item
- [x] **What wearing it changes** stands on every card: damage, toughness, healing in green and red (`RunState.would`, worked out on a copy of his stats; `tests/test_chest.gd` puts the things on and compares), a green arrow on what would make him better, and the right mouse button puts on and takes off at once (it used to take things apart). His three numbers head the list of them all
- [x] **The Altar of Powers is the cube**: beside its powers a second page, "Transmute" (`Screens.transmute`, `Cube.RECIPES`): reforge a legendary or a piece of a set (all of it thrown anew, perhaps ancient or primal, and it stays where it is worn), raise an epic thing to a legendary of its kind, turn a piece of a set into another he lacks. The first press asks, the second does it. What is worn or part of a build is never used up, and no recipe makes shards (both in `tests/test_chest.gd`). "Reroll all" is gone from the table: reforging does it
- [x] **The Altar of Paths is the skill window**: a place on the bar first, then a spell for it out of four kinds, one button that puts it there. The same page opens during a run (Esc or I, then "Spells"; Y on a gamepad) as long as nobody who has seen him is near (`RunController.calm`, `respell`): what is new on the bar must first cool down
- [x] A gamepad on every page: the shoulders turn the pages of his things, Y goes on to the next tab, and after each press the focus stands on what comes next
- [x] ~~Stones in the rifts~~: taken out again at the user's wish (29 December 2026). Whatever lends the hero something on a floor, the Burning Tree gives; `tests/test_stones.gd` holds every floor to it
- [x] Helm and shoulders of the bear in 3D (`wr_g_jade_*`, made from their paintings)

## Summons that come along, nothing but legendaries, a clock in the rifts, a town (27 December 2026)

The user: "make the game remember if you have summoner som ething and to keep it inside of the dungeon/rift only when entering the new part of the rift another thing remove all other items except the legendary and set items ancient and primal ancient items make ancient and ancient primal items a bit more rare shards can only be gained inside of the bigger rifts add timer to them same as in diablo 3 rework elites make them harder to kill deal more dmg add more effects for them like in diablo 3 and the bar when it goes to full in the normal dungeon it will summon a random boss and make that one harder as well for normal dungeons for the rift it will do the same but not kill all enemies in the rift all enemies die so that you can focus on the the rift and rework the spells of the knight since I do not like them make them more like diablo 3 what else I want is make proper controls for the menus for both of the controllers the xbox/ps5 make the lobby be like a little town with each section for each thing everything for the weapons in one place the skills in another also I want the keeper of the wager to explain how abilities work and give you sets for the abilities and explain which set helps which ability with proepr icons and enhances the other npc will exaplain how the chest set and altar of power and the wardrobe work".

- [x] What a hero has called comes along to the next floor of the same run, with its enhancement, its time and its wounds (`SkillRunner.packed`, `unpack`); in the lobby and in a new run he is alone again. `tests/test_follow.gd`
- [x] Only legendaries and pieces of sets are left (three thrown stats each). Five a floor fall instead of four great and fourteen small things, and a set comes together as fast as before. The cube's recipe "raise" became "Another of its kind": a legendary into another one for the same place
- [x] Ancient 6 in a hundred in the first rift, 15 at level 150 (it was 10 and more), primal 0.4 to 1.6; in the dungeon 2 and 0.1
- [x] An old save is turned over once (`SaveService`, version 8, the file before it stays as `.v7.bak`): legendaries and set pieces are not touched, a small thing that was worn or part of a build becomes a legendary for the same place, class and level, the others become shards; the Keeper says so once
- [x] Shards come only from enhanced rifts: from foes, bosses, shrines, the bonus for closing one, and from things found there when they are taken apart. The dungeon gives things and a keystone, and its things bring no shards (`ItemData.shards`)
- [x] An enhanced rift has 15 minutes for its seven floors (`RiftData.TIME`, `HASTE`, `RunController._tick_clock`): the clock is under the map, with a line that shows whether one is ahead of it; it stands while a menu is open and on a floor that is won. In time: keystone back and the next level, two with 5 minutes left, three with 8. Too late: everything found is kept, the keystone is spent. `tests/test_rift.gd -- clock`
- [x] When the bar is full the ground breaks open where he stands (`Upheaval`): a sign and a line of light, a second and a half of trembling, then the rock within a stage of 20 x 11 cells bursts, rock closes round it, and a boss climbs out: any of the 38, none twice in a run (`RunController.make_plan`). When he is dead the rock falls and the way back is open; the portal opens in the middle of the stage. The locked arena at the end of a map is a great hall like any other now, with packs of its own
- [x] In the dungeon the others live, and those on his heels fight on beside the boss; the boss has a third more life (`DEEP_BOSS`), everything hurts a fifth more while he lives (`DEEP_FURY`), and he has one power of the elites, two from the fifth floor on. In an enhanced rift a wave sweeps everybody else away: no kill, no shards, no things
- [x] It does not stop the game: walls and terrain are reckoned on another core, meshes and bodies are made in parts of at most 0.5 ms while the ground trembles, and the picture in which all of it changes costs 14 to 17 ms. The step to the next floor gains by it too: what had to be made there took 43 to 78 ms and takes 10 to 14 now (`Terrain.steps`)
- [x] `tests/test_rising.gd`: nine places on each of the seven kinds of map, the tightest passages among them
- [x] Elites (`AffixData`, `EliteKit`): five times the life they had (half of that on the dungeon's first floor), blows that hurt a quarter to two fifths more, one to three powers in the dungeon and three to five in the rifts, no more than two that hold him; ten new powers (Life Bond, Horde, Giant's Blood, Hurling, Dread, Arrow Ward, Rift Doors, Burning Ground, Grave Call, Doom), 33 in all; leaders have names of their own
- [x] Balance of elites, bosses and the 15 minutes, measured with what heroes really deal (`PROBE`, `SAVE` in `tests/sim_balance.gd`): a beginner deals about 1,000 a second to one foe, a dressed hero in the same dungeon up to 850,000. So the dungeon measures him: elites and bosses live so many seconds of what he dealt to the last ones (`RiftData.LASTS`, `RunState.deals`, kept in the save for each class), and blows grow with his toughness (`RiftData.answers`). In rifts one curve for everyone, an elite a share of its floor's boss (`SHARE`), bosses five times what they had from level 25 on, and a gentle way in below it (`RIFT_BOSS`, `ease_in`). Leaders now stand 5 to 15 seconds, champions 2 to 7, bosses 10 to 50; whole dungeons take 9 to 13 minutes, rifts at the level of one's gear 8 to 18, so not every set is in time there
- [x] Controllers in every menu, Xbox and PlayStation: shoulders change the tabs, triggers turn the pages (at the gate: ten levels and one), A does the main thing, X the second, B goes back, the right stick reads on; their signs stand where they act, a bar at the foot says what they do for the very thing one stands on, a bright frame glides to it (`PadBar`, `PadSign.Mark`), what is held goes on by itself; each page begins on what it is for; in the lobby A opens what he stands at (`tests/test_pad.gd`)
- [x] The Keeper of Wagers explains spells (how they work, each with its enhancements and with every set and legendary that speaks of it), and sets with the spells they are about; of one set for each class he gives a piece, once. The Ferryman explains the chest, sets, the Altar of Powers and the wardrobe. New stories come first (`GuideUi`, `tests/test_guides.gd`)
- [x] The new powers of the elites looked at in pictures: Burning Ground, Doom, Rift Doors, Life Bond and the Arrow Ward have a shape of their own; Dread, Hurling, Avenger and Grave Call show in a ring at its feet and in what they do
- [x] The knight's spells anew, after the crusader (`SkillsData`, seventeen of them; `OathFx` for what they look like; the ids of the old ones stay, so nothing learned is lost). Each has a shape of its own now: Punish (a hammer of light falls), Sweeping Flail (a spiked head on a chain), Shield Bash (a shield as tall as a door), Shield Throw (new), Hammers of Light, Fist of Heaven, Pillar of Heaven (new), Condemn, Consecration (golden ground), Law of Iron (its seal stands up), Iron Skin (new), Blinding Shield with The Challenge (new), War Horse, Sword from Heaven, Phalanx (knights of light of his own height, whose shields run the enemy down first), Bombardment, Champion of Light (wings of light, and light leaps from his blows)
- [x] And his sets: Choir of the Falling Bell (each hammer that strikes makes the next sword stronger), Holy Corpse (Fist, Pillar and Consecration), Berserker Armour (the Champion), Reapers of the Red Waste (flail and bash, stronger with every one), Symphony of Destruction (notes, played by Condemn), Iron Revenant (the Phalanx): 8,500 to 11,000 at level 50 (`tests/bench_sets.gd`)
- [x] What falls is his: it lies under its light for a moment, and whatever he walks past goes into the inventory and the chest, without a window that asks; the side of the screen says what it was and how much of its set he has with it; what he passes by comes along when he leaves the floor. He puts it on in the inventory
- [x] The Burning Tree (the demon's hand on its roots, once a floor) offers a thing (a legendary, or a piece of a set, on top of what the floor has to give) or a blessing for the rest of the run, chance deciding which: Might (20% more damage), Haste (15% faster feet and hands), Life (25% more, and all of it back), Insight (spells ready 15% sooner). The same one adds up; each multiplies on its own, so it is worth what it says whatever he wears (`Boons.BLESSINGS`)
- [x] The knight's new spells looked at in pictures and put right: weapons of light glow, shields show their face, the glare is rays instead of a white wall, the pillar a soft shaft, the champion's wings feathers of light
- [x] The lobby is a small town (`Hub`): built by the rifts' own builder from a plan drawn in text (`Hub.PLAN`, `RiftMap.drawn`), cobbles, stone and timber houses with lit windows, street lamps; the camera follows him. In the middle the square with the Rift Gate and a fire; the Smiths' Yard to the left with everything about things (chest and wardrobe, Altar of Powers, Wager Table, the Ferryman), the Masters' Yard to the right with everything about spells (Altar of Paths, practice dummy, the Keeper). `Hub.AT` says where everything stands, all else is reckoned from it; he finds his way around what stands there; no place is farther than three and a half seconds (`tests/test_lobby.gd`)
- [x] Pictures of the new pages, the town, the knight's spells
- [x] An enhanced rift closed with much time left opens up to ten levels at once (`RiftData.HASTE`), so that a strong hero soon meets his match
- [ ] The pictures of the 108 small things (`art/icons/relics/n_*.png`) are in the project still, unused

## Lag, dismantling, and every menu anew (26 December 2026)

The user: "there is some lag in the game investigate that and fix it next after each run in the altar for the weapos you can dismantle weapons and armor that you dont need or have duplicates for same with the chest"; "when you pick an ability or item and the text is long it breaks and changes the size of the fields make it so it does not do that and make the layout and design of all menus a lot better looking for the eye also the equipped items from the altar they are not in your inventory and do not equip to you they are in the altar and give you just the effect ... so when you have 5 set items it automaticly makes them 6".

- [x] The cause of the lag, measured while it was played: the graphics card ran at 95 % for the 144 pictures a second of the screen, reached 87 degrees and slowed itself to half its speed. Now a whole part of the screen's rate, 100 at most (`Game.calm`, `pace`; a button in the settings for all of them)
- [x] What cost time for nothing: the hero's looks counted his sets anew five times a picture (2.8 ms, now 0.16: `RelicsData.counts`); a sheet for 64 figures in the lobby, where 36 do (`Puppets.fit`, `crowd`); contact shadows nobody can see
- [x] Freezes: the first spell 200 ms, now about 60 (`Spells._warm_up`); packs come one foe a step (`Room._bring`); paintings nobody sees are no longer read in a fight (`CreatureArt._figure`); damage numbers are written on used ones
- [x] The druid's bodies are kept and swapped (`Puppets._aside`): each change of shape had made a whole new one, 40 to 50 ms at every claw strike. The monk's carved things are fetched beside the game (154 ms at their first use)
- [x] Measured by a bot that plays through the real game, one picture after the other (1920 x 1080, 72 a second): the card at 37 to 46 % and not slowed down; 85 to 98 % of the pictures ready in time; the opening of a fight still costs one of 40 to 75 ms
- [x] Dismantling at the Altar of Powers, in the chest and after a run: duplicates, whole worths, single things; what any class wears or a build holds is safe
- [x] What the altar gives is an effect and nothing else: with five pieces worn the ring there makes every great set whole (`tests/test_combine.gd`), and the inventory says so: "5 worn, and 1 from the altar"
- [x] Every page is of one size and every text has a field that stays as it is; the words are written smaller until they fit (`Screens._page`, `_pane`, `UiTheme.fit`). `tests/test_menus.gd` looks at every spell, every power and every item there is
- [x] A new face for all of them: calm panes (`PaneBox`), thin sockets (`SocketBox`), red only for what a page is there for, a painting of its own for gate, altar, forge and armoury (`tools/comfy/gen_ui.py`), the card of an item in a place of its own instead of over the others
- [x] The user: "show on the set what it does fully for what spells". Every bonus marks the spells it means (`LegendData.marked`, `stands_for`), so a card shows them with their pictures (`Screens._words`), says which spells are meant by "a strike", "a great spell" or "a helper", and tells what a spell does when it is pointed at; the steps stand before the list of pieces and are read without scrolling. The set's name beside the hero opens its own sheet (`_set_sheet`). `tests/test_menus.gd` holds this for every set, in the chest and in a run
- [x] The user: "do the same for the legendary items". A legendary's card, its power at the altar (whose reading field is twice as high now) and on a find say every power, below them which spells are meant by "a strike", "a helper", "in the shape of the bear", "burning", "chilled or stunned", "marked" or an element, with the enhancement where it takes one, then each spell it names, explained (`Screens._power_says`, `_meant`; `LegendData.means`, `lays`). `tests/test_spells.gd` casts every spell with every enhancement at real foes and holds these lists against what it did to them and with which element; `tests/test_told.gd -- <class>` reads every power of a class in the chest, in a run and at the altar
- [x] Three mistakes of the day before, found on the way: the mouse could not get from an item to a spell on its card, because the items it crossed took the card over (now it stays while the mouse heads for it: `Screens._passes`); where cards float (wager table, wardrobe) the next card closed at once when one went straight from item to item (`_unhover`); and a set that did not fit at once was written in the smallest letters straight away
- [ ] Played by hand by the user: does it still stutter anywhere, on his own screen and after an hour?

## A great set and a small one together (26 December 2026)

The user: "make sets be able to be combined so the idea is 1 big set 6 items can work along side and be equipped with another one so you can have a full set and the peices that are are not equipped you can have the small set items".

- [x] Every great set has eight pieces for eight different places, and any six make it whole (`RelicsData.pieces`, `set_size`, `set_count`): 44 new pieces with names, pictures and 3D shapes. Whichever two places a small set needs, they can be spared
- [x] All 252 combinations a class can wear, put on through the game's own rules, both sets at work (`tests/test_combine.gd`); 473 more with two small sets beside the great one
- [x] The user's rules hold: no boots among the old masters' pieces, no weapon in the Wild Hunt
- [x] Measured together: a small set adds about 10 to 190 percent; Thought and Memory shortened cooldowns with every hit on every foe and does so four times a second now
- [ ] Played by hand by the user

## Balance, the lobby in 3D, and how the pets move (26 December 2026)

The user: "balance out the whole game and make the altarts in the loby more 3d", then "make proper animtions for all sumkmons/pets".

- [x] Every summon and pet moves like what it is (`tools/beast_moves.py`, `HelpersData.MOVES`, `Ally._act`): feet that hold the ground (two-bone IK), walk, trot, gallop, bite, paw strikes, leap, howl, sitting down; flight with a glide; eight legs in two groups. Blows are drawn back while the attack timer runs out, so no damage shifted. Arrivals and farewells of their own (`Fallen.part`). `tests/test_pets.gd`
- [x] The lobby solid (`Shrines`, models by `tools/comfy/gen_lobby.py`): Altar of Powers, Altar of Paths, chest that opens, wager table with dice, rift gate, columns, braziers, round stones whose gold lights up; obstacles, clicks and ways (`Hub.SOLID`, `spots.box`, `around`). `tests/test_lobby.gd`
- [x] One ruler for spells, enhancements, legendaries, pairs and sets (`tests/bench_any.gd`), targets in `docs/BALANCE.md`; all evened out, the user's own numbers untouched
- [x] Classes, foes and bosses by whole floors, some 240 of them (`tests/sim_balance.gd`): bosses last 10 to 40 s instead of 2 to 15, the deep is dangerous, the first floor gentle (`RiftData`)
- [ ] Played by hand by the user

## The sets and legendaries by the user's list (26 December 2026, docs/SETS_REWORK_PLAN.md)

- [x] Monk: the old masters (1, 2, 3, 5 spirits, twice as many with the boots), the Monkey King's Grace (stacks with an icon, a tornado, up to 20 times the damage), Explosive Strike (marks that burst, spread, and go off with Strike of Seven Sides)
- [x] Demon hunter: Multishot with four beasts at once and the Fury he has; knives (he can hold them now, four legendary ones of his own); turrets
- [x] Knight: notes that The Sentence plays, flying hammers, ground that is his. Druid: changing shape, storm and stone, the wild pack. Mage: all four elements, the battle mage, four stands with great powers of their own (`TimeStop`, `Ally._give`)
- [x] The words sets are written in: `stack`, `lift`, `spend`, `swirl`, `blast`, `pop`, `blade`, `dream` ... (`LegendData`); the HUD shows stacks (`Hud._stack`)
- [x] 12 new legendaries, the Dream of Morpheus among them, and all others several times stronger; every one of them at the Altar of Powers
- [x] All 22 sets between about 6,000 and 10,500 at level 50 (`tests/bench_sets.gd`); `tests/test_sets.gd` holds the user's numbers
- [ ] Played by hand by the user

## Items of his own, the chest, the altar of powers, controllers (25 December 2026)

The user: "lets rework the items we will make it like in diablo 3 we will have a huge chest where we can store all of our items add random rare and common plus epic items only legenrady and set items keep special effects ... after dying or abandoning or winning a run thye will keep all items ... ancient legendary/set items that will be insanely good items and primal ... a warderobe where the player can save a set of items and ability loadout ... serach for the items", then "make the game playable via controller both via xbox and ps5 ... the item altar ... like the cube ... in the esc menu we will also see the the inventory".

- [x] Every find is a thing of its own (`ItemData`: id, uid, level, rank, lines); 54 plain things in three worths with random names (`RelicsData.PLAIN`), 1, 2 and 4 rolled stats
- [x] Ancient (every stat x1.5, four rolled) and primal (x2.2, five rolled, all perfect); odds by rift level and terms (`ItemData.ancient_odds`, `primal_odds`)
- [x] What falls: 4 great things and up to 14 plain ones a floor (`RiftData.DROPS`, `RewardRoller.plain`); with a whole set on, its pieces fall again for a better copy
- [x] Plain things are picked up in passing; what lies on a floor comes along when he leaves it, dies, abandons or wins (`RunController.keep`, `sweep`)
- [x] Full gear goes down with him and stays on him, for each class (this replaces "three relics, no sets" of the Reliquary)
- [x] The chest and the wardrobe (`Chest`, `ChestUi`): 2,000 items, pages, search, filters, five orders, breaking down one by one or by worth; builds hold class, items, altar powers, spells and enhancements, and protect their items
- [x] The Altar of Powers (`Cube`): the power of any legendary for 400 shards, three with him for a whole run (weapon, armour, jewel), fixed while he is down there
- [x] Esc in a run is the inventory: what he wears, his bag, and the card of what he points at, with the pieces of its set he wears, owns and lacks
- [x] Controllers (`InputSetup`, `PadSign`): Xbox and PlayStation, their own signs on screen, aim that finds the foe the stick points at, every screen (no vibration: taken out on 27 December 2026 at the user's wish)
- [x] Saves turned over (`SaveService.validate`, version 7; the old file stays beside it as `.v6.bak`)
- [x] Enhanced rifts have a curve for a hero who comes fully dressed (`RiftData.RIFT_HP`, `RIFT_DMG`, `RIFT_BOSS`)
- [x] A question before something is dismantled lasts only as long as it is on the screen; finds fly into the bag and the side says how many he has of it; a button held as a window closes is no order to the hero (`Player._deaf`)
- [x] The Burning Tree is a real tree in 3D (`tools/burning_tree.py` grows it, `Auras.tree`): roots, bark with embers, leaves of flame; spent, the black wood is left; its trunk is solid (`Room._round_the_trunk`), and it opens round the hero when he stands behind it
- [x] Paragon (`ParagonData`, a tab beside the spells at the Altar of Paths): 16 raw stats in four groups for shards, shared by all classes; Might and Vitality without an end and beside every cap, the others 50 points each; a group can be taken back for every shard
- [x] The mage's nine orbs have bodies of their own (`tools/orbs.py`; they were plain balls of glass); what floats leans back and shows its face
- [x] The bought armour is gone: its page, its stats, its look; its price came back in shards once (`SaveService.validate`, "paid_back")
- [x] The Paragon Stone stands right of the Altar of Paths (`tools/paragon_stone.py`, `Shrines._paragon`): the level over it, a stone for each group
- [x] The cursor is an arrowhead of black iron, thorned old bronze and crimson enamel, painted like the frames of the pages; red-hot over a foe (`tools/pointer.py`)
- [x] The battle mage (The Phoenix Ledger): nine spells with all their enhancements as blows of two chains (`CloseData`, `ChainFx`, tests/test_close.gd), healed by a share of his damage up to a cap a second (`WeaponController._drink`)
- [x] The loop after Diablo's: ten tiers for the dungeon, chosen at the gate (`TierData`); a dungeon he leaves waits (`RunController.kept`); he rises after a fall, for a price; keystones on the way; straight on into the next run (tests/test_loop.gd)
- [x] The Debtor (`Debtor`), a thief on the run with things in his sack; the unknown at the Wager Table: shards for something for a chosen place (`WagerData.blind`)
- [x] All great sets measured side by side, the weak ones raised (docs/BALANCE.md)
- [x] All fourteen places built a third time: halls that stand over lava, water, mist and city canals; architecture made in Blender (`tools/kit.py`), each place its own stone, cold sky and warm fire, its own arena floor (docs/MAPS_PLAN.md)
- [x] Creatures: a second move for each (`FoeTricks`), packs that lie in wait under the ground, encircling, sizes by weight, frost, fire and venom on the body itself; new bodies (`tools/comfy/gen_foes2.py`), the Cinder Hulk
- [x] Bosses: a quarter taller, they climb out and roar, their first life bursts out of them, they end in a chain of blasts; fourteen of them with new bodies (gate warden, forge titan, tree demon, storm archon, god-king, headsman, rime colossus, stitched king, bell tyrant, bone giant, sun king, huntress, crystal queen, oracle), gravewing and maw mended
- [x] Effects: films of computed fire, smoke and blood (`tools/fluid.py`), explosions, danger burnt into the floor (`Spells.warn`) in place of outlines
- [x] Rifts like Diablo 3's (28 December 2026; replaces the seven floors with a boss each, `HASTE`, the limit of falls and the shards for every kill): up to five random places, one bar for all of them, one guardian who comes on whichever floor it is full; the way down stands at the far end from the start (`Room.way`), and on the last floor others come until the bar is full (`_more_come`). Normal rift: things fall anywhere, the guardian leaves keystones and a few shards. Keystone rift: 15 minutes, nothing before the guardian, he has it all; only the level behind the last one beaten in time is open (`Game.opened`). What a guardian pays is credited the moment he dies (`RunController._win`, `Game._credit`)
- [x] The five heroes anew (28 December 2026): new bodies and portraits (`tools/comfy/gen_heroes2.py`, `tools/rig3d.py`), monk and demon hunter are women; the effects of all 67 abilities reworked (`Spells`: `_nova`, `column`, `cast`, `star`, `wake`, `wisp`), at the same frame times as before
- [x] Every enhancement can be seen: all 268 photographed and gone through; each shows what it does on the hero and on whom it strikes (RuneFx) and spells of light, steel, stone and wind take the colour of what the enhancement does (fire stays fire, ice stays ice); test_runes
- [x] Sharper maps: ground, rock and walls at 2048 px from the original scans, 4x edge smoothing; the stone of places left behind is let go
- [x] The game opens borderless over the whole screen
- [x] Three great sets and two small ones for each class, ten small ones for everybody (28 December 2026, the user's wish); what was cut lives on: Cyber Samurai, Tempest and Unshackled Star as small sets, all other pieces of the seven as legendaries under the same ids, so no chest lost anything
- [x] 72 more legendaries, each for certain spells (50 out of those sets, 22 new with icons of their own); thirteen whole outfits without a set for the Dream of Morpheus (`tests/outfits.json`, `tests/test_sets.gd`, measured in docs/BALANCE.md); the gate counts the Dream as it counts a set (`RunState.dream`)
- [x] A whole great set grows with ancient and primal items as the Dream of Morpheus does (`RelicsData.RISE`); all 15 great sets and 13 outfits without one brought together at every rank (docs/BALANCE.md)
- [x] What a normal rift gave is worth shards too (10, half of the first keystone rift's 21); the result stands large where he pressed
- [x] Every spell, enhancement, set and item gone through, name against effect and picture: 18 enhancements, 15 items and the slots renamed, cards name the spell a hit must come from and count knives, arrows, stones by their name
- [x] The bear anew at the user's wish (28 December 2026): Crushing Paws, Trampling Bear and The Great Bear with new enhancements and a look of their own, the floor breaking under him (`BearFx`); his set: every blow makes him heavier and bigger, struck his hide breaks open, at full weight boulders come down
- [x] The battle mage's chains forged anew (`ChainFx`): dark links lit from within, a hooked blade, the motion of a whip, fire along the blade's own way
- [x] The Knife in the Dark level with the hunter's other sets at every rank (its knives ready sooner)
- [x] All 67 spells, their 268 enhancements and the Phoenix Ledger's 9 chain spells explained anew (28 December 2026): what happens, to whom, how hard, how far, how long, what it costs. The words stand in `SpellWords`, every number in them comes from the spell itself; `tests/test_words.gd` holds them to it
- [x] The monk's right leg and the hunter's left one run again (29 December 2026): in the models they stand back, and had been hung on the sash and the cloak. A point now goes with whatever is nearer to it through the body (`legs` in `rig_marks.json`); the druid's and mage's back legs bend where they really are; `tests/test_legs.gd` holds all five to it
- [x] The Dream of Morpheus counts pieces of sets as well, by their rank; only an active set bonus (two pieces of one set) puts it to sleep (the user's rule, 29 December 2026)
- [x] All whom the hero calls keep to him (the user's rule, 29 December 2026): rock stops every one of them and they walk round it (`Mover.towards`); they fight whoever is nearest of those within 520 px of him and 13 steps on foot, wake nobody, and come to him anew when left behind (`Ally`, `tests/test_pets.gd`). What floats behind his shoulder goes over a chasm, not through a wall
- [x] Dream builds and sets measured again now that pieces of sets may stand in both (29 December 2026): both sides with the best single pieces, weak ones raised, Metalhead and the demon set lowered; the Ring of Proteus makes only one great set whole (`RelicsData.counts`, `tests/test_combine.gd`, docs/BALANCE.md)
- [x] Every set, great or small, makes its main spells cheaper or gives resource when they are used, from two pieces on (the user's rule, 29 December 2026; `tests/test_sets.gd` `_thrift` casts each of them)
- [x] High rifts are hard (29 December 2026): from level 25 on enemies live about 7% longer with each level instead of 2%; level 150 is the edge for whole primal outfits (`RiftData.STEEP`, docs/BALANCE.md "The ladder")
- [x] The scoreboard (29 December 2026): each class's best time at every keystone level, highest level first, then the fastest; at the Rift Gate and after each rift, and a golden mark on the clock for the time to beat (`Ladder`, `tests/test_ladder.gd`). On this computer only
- [x] Things have no level (the user's rule, 30 December 2026): all as strong as one of level 50 was; the higher the rift, the likelier ancient and primal ones, up to 45% and 7.9% (`ItemData.ancient_odds`, `primal_odds`, `RiftData.ITEM`)
- [x] Up to four in one rift over the network (docs/COOP_PLAN.md, the user's ten rules): party, invitations through Steam, own drops, keystones, leaving and coming back, the vote, looking at each other, trading; tested with two programs on one computer (`tests/test_net.gd`)
- [x] The gate lets him in again (29 December 2026): a rift asked for in the dark between two places was thrown away like a second press, so none could be entered from the gate; the tests went without that dark. `tests/test_gate.gd` goes with it, through every button of the gate
- [x] A build saved without a name is called by its set, or the Dream, and the two spells it strikes with (`Chest.called`); the name has a line of its own on the card, and the chosen class stands first
- [x] Foes act (the user's wish, 30 December 2026): elites use their powers at once, a leader has a guard of its own kind, guardians strike, choose by distance and stagger, small ones scatter when the strong one falls (`EliteKit.plan`, `Boss.choose`, `Enemy.scatter`, `tests/test_packs.gd`, docs/BALANCE.md "Foes that act")
- [x] Open maps besides the labyrinths, and a way back to every earlier floor, which stands as it was left, in a party too (`RiftMap.kind_for`, `RunController.floors`, `tests/test_floors.gd`, docs/MAPS_PLAN.md)
- [x] The Veteran of the Rifts, in the Smiths' Yard: the best builds of every class, each thing, power, spell and enhancement by name, and which of them one has (the user's wish, 30 December 2026; `OutfitsData`, `GuideUi._outfits`)
- [x] The game no longer falls over at the start: one start in six did on a busy machine, in the engine's picture reader, while other cores made the town ready (`Game.show_menu`)
- [x] Who begins has nothing: empty chest, no powers, no enhancements (the user's rule, 30 December 2026; `SaveService._begin`); every rift has two or three open floors and the rest mazes (`RunController.make_plan`)
- [x] A new start page (the user's wish, 30 December 2026): the rift gate in 3D and before it the chosen hero in what they wear, the five classes to choose from; New Game asks before it erases anything and lays the old save aside (`TitleScene`, `TitleScreen`, `SaveService.keep_aside`)
- [x] Buttons, tabs, page heads and fields anew (`PlaqueBox`, `UiTheme`), pause, settings and the Burning Tree laid out anew, no page empty any more (`Screens._nothing`)
- [x] However many buttons hang below a page, they stay on it (`Screens._fit_foot`, `tests/test_chest.gd`); the game closes at once even while the town is still being read (`Game._exit_tree`): four of six quick closings had hung
- [x] The heroes on the start page stand on the floor, each weapon held so that it is seen, in a calmer light (`TitleScene.STANCE`, `_stand`, `_hold`; the user's wish, 30 December 2026)
- [x] Sprint: after a dash he runs on half as fast again as long as he keeps moving; a blow, a spell or a halt ends it (`Player.SPRINT`, `tests/test_controls.gd`; the user's wish, 30 December 2026)
- [x] The start page is one picture now, the user's own, in place of the 3D scene of the two entries above, and has no choice of class any more: that is made in the town (`art/ui/title.jpg`; the user's wish, 30 December 2026)
- [x] Strike of Seven Sides: the monk flies in and right through the enemies from seven sides, a golden image staying at each; no enhancement, item or set changes how it looks (the user's rule, 30 December 2026; `SkillRunner._seven_sides`, `SideGhost`, `tests/test_twists.gd`)
- [x] Space casts the dash of the class in place of the plain dash, so that it can be enhanced (`SkillsData.DASH`: War Horse, Back Flip, Flying Kick, Teleport, Trampling Bear; the user's wish, 30 December 2026): a place of its own beside the four of the bar, never on the bar itself; works with an empty orb (it takes what there is); dash cooldown, charges and distance of items change it, "when you dash" means it, and he sprints after it. Old bars and builds get another spell where it lay (`GemData.clean`, `tests/test_dash.gd`)
- [x] A script run with `-s` (tests, tools) never uses the player's own save unless it names it (`SaveService.path`)
- [x] Settings with four leaves (the user's wish, 30 December 2026): every key and gamepad button of the fight can be laid elsewhere (`InputSetup.lay`), window, size, quality, sharpness of the 3D world, size of the text, shaking (`Looks`); kept in the save and through a new game (`tests/test_settings.gd`)
- [x] The town is shared: whoever is in the party is seen there, walks and tries spells, with a name and what they are busy with over their head; chest, wardrobe, Paragon and altars open each player's own (`TownNet`, `tests/net_town.gd`; the user's wish, 30 December 2026)
- [x] The demon's bets: once in a rift he sits on one of the first three floors and offers three of six bets for shards, or a quarter of one's life (`BetsData`, `Surprises`, `RunController.take_bet`; the user's wish, 30 December 2026)
- [x] Surprises in normal rifts: a cursed chest (three waves in 45 s), a hidden room behind a crack in a wall (`RiftMap.hide_room`), and two more who carry a sack: the Purse-Cutter and the Key Thief (`Debtor.KINDS`). Each once, however one comes back (`tests/test_surprises.gd`)
- [x] Saves are encrypted and signed (`Seal`, key in `seal.txt`, never in the repository), with a copy for each of the last seven days; the cheat menu exists only in the workshop; what other computers send is checked (`Guard`; `tests/test_seal.gd`; the user's wish, 30 December 2026)
- [x] Anti-cheat (the user's wish, 30 December 2026): a `Referee` watches every keystone rift (life, power, clock, bar, strength, weapon, spells and the guardian's life are kept twice, `Twin`; game time against real time; the guardian must fall by blows); one that was tampered with opens no level and does not reach the scoreboard, for nobody in the party. `Books` watches shards, keystones, levels, Paragon, scoreboard and items while the game runs, and puts back what was changed from outside. Every line of the scoreboard is signed (`Ladder.signature`). `tests/test_referee.gd`
- [x] Lag and stutter (the user's wish, 30 December 2026). Causes, all measured in played rifts: corner shading (SSAO) and fourfold edge smoothing were half of the graphics card's work and could not be seen (`Looks`, `Stage`); a material nobody holds any more takes its compiled shader with it, so every gilded weapon and every cloud of blood was compiled anew (`Spells.gild`, `Spells._cloud`: keep such materials); pictures, thrown weapons and the foes' shader were read at their first use (`Spells.pictures`, `Spells._warm_up`, `Hub.ahead`, `Puppets._init`); saving at each pick-up now happens on another core; the HUD is painted twenty times a second; one foe gets its body per picture; the fade waits for the foes of the floor (`Puppets.ready`). The same four rifts, plugged in: longest picture 79-102 ms before, 35-49 ms after. On battery the NVIDIA driver holds every game at 30 pictures a second (Battery Boost)
- [x] Weapons anew (the user's wish, 30 December 2026): three kinds for each class (`ClassData.ARMS`, `LegendData.MADE_FOR`), a second hand (`RelicsData.SLOTS` "weapon_2"; only the left one is seen: `Puppets.HOLDS`), any three powers at the altar (`Cube.PLACES`, older saves keep theirs: `Cube.clean_on`), 62 new legendary weapons, weapons for an element (`"el:storm"`) and for whoever carries a spell (`"while": "have"`); `tests/test_arms.gd`, GAME_DESIGN.md "What each class holds"
- [x] The downloaded game froze at the title, at the gate of the town or at the first chest, most of all on computers with few cores: too many models asked for at once, and this core waiting for the others while they waited for it. They are read one or two at a time now (`Cores`, `tests/test_cores.gd`). With three worker threads: before 4 of 4 starts frozen, now none (31 December 2026)
- [x] The demon of the bets, his table, and all in the town are used from every side, by a click anywhere on them (`Mover.gap`, "round" and "box" of a thing; the user's wish, 31 December 2026)
- [x] Icons of items, props, hazards, floor marks, ground, walls and roofs painted anew by one hand (`tools/hand.py`), calm light, dark depths, more lying about (`Stage.calm`; the user's wish, 31 December 2026: "a lot less ai style"). Not yet: icons of spells, portraits, menu paintings
- [x] Over the bar: turrets and companions as "3/8", every spell that lends strength with the seconds it stays (`SkillRunner.standing`, `LegendFx.clocks`, `tests/test_standing.gd`; the user's wish, 31 December 2026). In a party each counts and replaces only his own turrets
- [x] The war horse walks, trots and gallops by its real speed, and the knight sits on its back (`tools/beast_moves.py`, `SkillRunner.seat`)
- [x] The war horse as a real one (the user's wish, 31 December 2026): blades, thighs, mane and a longer tail as bones, a four-beat gallop (`horse` in `tools/beast_moves.py`), its own steel, hoof beats with dust, sparks and sound, it leans into turns and gallops on when he is down
- [x] The rift's map anew: smooth walls, goes along with the hero, signs for ways, tree, elites, guardian and finds; M (D-pad left) lays the whole floor over the screen (`MapView`, `tests/test_map.gd`)
- [x] Nothing is taken apart at the end of a rift any more; the chest and the altar still do it
- [x] Toughness and healing have limits, the outlying builds are closer together (docs/BALANCE.md, 31 December 2026)
- [x] Armed foes hold their weapons and wear their colours again (broken since the weapons rework)
- [x] Every button, item, spell and plate that can be pressed lights up in red under the mouse or the pad (`UiTheme.HOT`, `Screens._lit`; the user's wish, 31 December 2026); a power at the altar is put back by a press on its words as well
- [x] The war horse runs softer (the user's wish, 31 December 2026): hooves on one flowing curve, longer and calmer strides, one gait flows into the next at the same point of the stride and does not waver between two (`flow`, `hoof` in `tools/beast_moves.py`, `SkillRunner._trot`), no shaking of the picture
- [x] All 15 great sets strong when whole, the ten small ones worth their two places, builds without a set beside them (docs/BALANCE.md, "Every set strong when it is whole"; the user's wish, 31 December 2026)
- [x] One option is lit at a time on every page (the user's wish, 31 December 2026): no button is red by itself any more, what is open or chosen is gold; the mouse takes the light from the keys and they from it (`Screens._steered`, `_let_go`)
- [x] The Altar of Powers: press one of the three places, then the power that goes there (mouse, arrows and Enter, gamepad); X, the right button or a press on the power itself puts it back (`Cube.choose` with a place, `Screens._laying`; the user's wish, 31 December 2026)
- [x] Hordes (the user's wish, 31 December 2026: "a lot more numbers of the enemies"): about 330 foes on a floor instead of 125, in packs of 9 to 23, and some follow every elite pack (`RiftData.HORDES`, `FOLLOW`, `Room._horde`, `_stands`). Each of them has less life, a weaker blow and is worth less on the bar (`THIN`), and only seven with their hands and four from afar strike at the same time (`AT_ONCE`, `Enemy.waits`): docs/BALANCE.md. What made room for them: one shadow for all (`Stage.HORDE`), poses shared out (`Enemy._process`), 96 bodies instead of 60 (`Puppets.MORE`)
- [x] Elites anew (the same day): a burning sign in the colours of all its powers, veins of its power in the body itself (`Puppets.FOE`), what is most telling of it circles it; rays of fire, maelstrom, plague, shields, chains and sentries of their own; it shows itself when it wakes and goes up in its colours when it falls (`EliteFx`). Four new powers: Starfall, Bone Storm, Cyclone, Reaping
- [x] All 14 places anew (the same day): a low sun with long shadows, boughs, broken vaults, clouds and tall windows that throw theirs on everything (`Stage.CANOPY`, FloorsData "shade"), paths worn into uneven ground (`Terrain._walked`, GROUND), darkness where things stand, 16 kinds of monuments on the blocks that stand alone, on the rock and in the depth (`RiftMap.marks`, "marks"; shots fly over their low plinths: `Room.stops_shot`), twelve kinds of things that grow and lie on the floor ("strew"), dark corners (`Room._corners`). The parts are made by `tools/kit.py`
- [x] Every build measured and evened out (the user's wish, 31 December 2026): sets alone, with things, with the altar, each legendary, the Dream; 28 primal builds through rifts 50, 100 and 150 (docs/BALANCE.md, "All 28 builds"). Sandals of Theseus no longer bring the dash itself back
- [x] Spells cast all the time are drawn fainter, those of others in the party fainter still (`SkillRunner.loud`, `Spells.say`; the same day)
- [x] All 15 great sets level at rifts 50, 100 and 150, Monkey King with each of its three spells, and faster hordes (1 January 2027; docs/BALANCE.md)
- [x] Hammers of Light circle the hero, one more with every cast, real war hammers, longer with each step of the set; Consecration and Magic Circle lie under the hero and make him stronger (the user's wish, 1 January 2027)
- [x] Symphony of Destruction is the knight's basic-attack build: notes, chords and riffs, two giant swords (Ascalon, Hrotti), items and abilities for basic attacks (the user's wish, 1 January 2027)
- [x] All 15 big sets timed at five rift levels and with plain things, and made level; lists of all enemies, maps and bosses (the user's wish, 1 January 2027)
- [x] Six new places (the user's wish, 1 January 2027), twenty in all, each with land of its own in a maze and in an open form (`RiftMap`: strand/bay, mire/fen, caldera/crater, trench/field, steps/terraces, wheel/dial): the Wreckers' Shore (cliffs, surf: `Terrain._tides`), the Weeping Mire (plank walks: `RiftMap.wood`, `Terrain._carpentry`), the Black Caldera, the Field of the Last War, the Thousand Steps (`RiftMap.stairs`), the Clockwork Deep (cogs that turn: `COGS`). Materials from scans, 28 hand-built props (`tools/kit.py`)
- [x] 18 new enemies and 12 new guardians for them (62 and 50 in all); six of them built by hand in Blender from scanned stone, brass, wood and mud (`tools/kit_foes.py`), the others painted and made solid (`tools/comfy/gen_foes3.py`)
- [x] Every guardian has five great moves of its own instead of three, and the shots they all shared are gone (`BossMoves`, `BossMovesMore`: 136 new ones). New kinds of danger (`Hazard`): rings to stand inside or outside of, stones to hide behind, chains that hold one to a place, things thrown in an arc, cracks that bend after him, patches that creep (`tests/test_bosses.gd`: each can be read and avoided)
- [x] The powers of elites reworked, three new ones (Tethering, Tidal, Ringing), 40 in all (`EliteKit`, `tests/test_rift.gd powers`)
- [x] Seven-Sided Strike: he flies in with a bow, strikes from beside the foe and leaves a golden likeness at each of the seven sides (the user's wish, 1 January 2027)
- [ ] A scoreboard for everybody needs a server that checks each rift itself: what a player's own computer says can in the end always be forged
- [ ] Cannot be prevented on the player's own computer: taking the program apart for its key, or changing its memory while it runs. For that the rules would have to live on a server
- [ ] The same between two Steam accounts, through Spacewar
- [x] A Windows version for whoever plays with the user (both need the same one): `python tools/make_build.py stage <folder>` makes a clean copy with only what the game needs, Godot exports it (`export_presets.cfg`), `steam/` lies beside the exe
- [ ] The scoreboard for everybody: needs a server that the user chooses
- [ ] Played by hand by the user, on keyboard and on both controllers
