# Game Design
Title: Demon's Wager (from the repo folder; poster text like "Aethon"/"The Fallen God" is artwork only).
Run: hub -> a rift (see Rifts) -> hub. Floors: Ashen Threshold, Eternal Forge, Thornwild Expanse,
Astral Citadel, Blackened Throne, Drowned Catacombs, Frostbound Hollow. Weapons: see "What each class holds" (30 December 2026; the first eight families are history).
Rarity defaults: Common 50 / Rare 25 / Epic 15 / Legendary 10. See the master prompt in Fallen_God_Claude_Starter_Pack/ for full scope.
NOTE: the Combined_Weapon_Forms_Overview board still shows a Staff row; it is ignored.

## Rifts (replaces the 5 floors x 5 rooms)
- Seven floor themes. A run is 3 floors (RiftData.FLOORS), each a random theme (never the same twice in a run) with a random
  boss. A floor is ONE long map: caves (Ashen, Frostbound), dungeons of halls and corridors (Forge, Throne, Catacombs) or
  open country (Thornwild, Astral), generated from a seed, start at one end and the boss's arena at the other.
- Enemies wait in packs along the way and wake when the hero comes near. Every kill fills the floor's bar; elites fill far
  more. There are about 1.4x as many as the bar needs, so nobody hunts for the last one. At 100% the seal on the arena breaks
  and the floor's boss wakes there. Slaying it opens the portal to the next floor; after the last one the rift is closed.
- Elites: a champion pack (3, one shared power) or a leader with minions. Powers (scripts/data/affix_data.gd) are telegraphed.
  They can be any enemy in the game, not only the floor's own.
- Slain foes sometimes spill blood orbs that heal; elites always do.
- Up to 5 items drop on each floor (elites, boss, rarely others). They lie on the ground: E compares and takes or salvages.
- Items are kept. At the Reliquary each weapon chooses 3 legendaries (no more, and no set pieces) to begin a run with; what is found in a rift is worn
  for that run and joins the collection. An item found again at a higher level improves.
- Normal dungeon: always open. Finishing it gives a keystone (closing an enhanced rift gives its keystone back). A keystone opens an enhanced rift at any level from 1 to one
  past the highest beaten (150 at most). Higher levels: more health and damage, more powers per elite, bosses keep their
  own attacks and gain powers too, more shards, and items whose percentages grow 1% per level (counts and set powers do not).
- Gem web (replaces the general and weapon skills; what was spent on them is given back): one web per weapon, bought and
  upgraded with shards; a gem opens when it touches one already set. Six arms, each ending in a great gem with a power.
- New legendaries and sets: waiting for the owner's ideas; none are invented here.

## The redesign: loot, abilities and wagers
Aim: the depth and pull of the great action RPGs, in our own world. Our own idea runs through it: everything good is a bet
with the demon. Approaches weighed: (a) copy a fixed item game and only add content - no reason to pick up a second copy;
(b) full item instances with a grid bag - replaces every system that knows an item by its id; (c, chosen) every named item
keeps its identity and set, and each copy found rolls its own extra lines - the chase is for a better copy.

Rolled items
- An item is its named self (fixed stats, set, power) plus three random lines.
- Each line is a stat fitting its slot, rolled between a low and a high value that grow with item level. The card shows the
  range and how good the roll is. You own one copy of each item; finding another shows both and you keep the one you want.

Power and abilities
- The right orb is Power (0-100): landed hits fill it, abilities spend it. What the abilities are: "Fast hands" below.
- Their hits count as hits: crits, life steal, relic and set powers all work on them, each by its weight (coef).

Inventory (I)
- What you wear, what you found this run, your numbers, and the four abilities, open at any time. Click to wear or compare.

Wagers
- The Wager Table (Keeper of Wagers, lobby): stake shards on one line of an item. The line is rolled again: better or worse,
  no take-backs. The Last Bet, once per item: it gains a demonic line stronger than any other, or loses one, and is sealed.
- Rift wagers: before an enhanced rift the demon offers terms (enemies swift, no healing orbs, two bosses' powers...).
  Each accepted term makes the rift crueller and pays more shards and better rolls. Up to three.

Weight
- Closer camera on the hunt, the boss's arena seen whole. Blood and bodies stay on the ground. Crits, elite deaths and great
  drops each have their own sound, light and pause. Slaughter: kills with less than 3 s between them; every tenth gives
  25 Power at once, and when it ends it pays half a shard a kill (times the rift's bonus).

Not in this: new legendaries or sets (the owner's to invent), trading, seasons, story acts.

Balance
- Life steal gives back at most 5% of his life a second, however hard he hits.
- The first dungeon is there to be won with nothing (that is where keystones come from); rift 1 is already harder than it.
  Enemy health: x1.5 in the dungeon, x2.7 at level 1, x20 at 50, x107 at 150; their damage x0.72, x1.2, x3, x6.7. Bosses share
  17000 health before that. The first floor is met with legendaries only; the second and third climb steeply (RiftData.DEEP_HP,
  DEEP_DMG, DEEP_BOSS), because a set comes together on the way.
- Sets are measured against each other with tests/bench_sets.gd (whole set, plain items beside it, a crowd and a boss, 45 s each)
  and then on a real third floor with tests/sim_balance.gd (SET=, DEPTH=2).

## Seven floors, twenty-one bosses, a solid world
Asked for: seven floors every run, more places, twenty-one bosses each with abilities of its own, more elite powers with real effects, a
reworked skill tree with proper icons, a more three-dimensional look, no slow motion, rarer healing orbs, a question before worn
equipment is replaced, and Esc out of every menu.

The world (scripts/rooms/stage.gd)
- What fights stays flat; what it stands on is 3D: floor, rock and masonry as one sheet with heights, torches, shadows, spells that light
  the walls. The camera is orthographic and tilted, and the floor's depth is stretched by what the tilt squeezes, so every point of the
  floor lies on screen exactly where the 2D game has it. Clicks, collisions and warnings know nothing of it.
- Rock rises gently away from the near side of every space, so nothing hides the floor behind it. Pillars and props are sorted by depth
  among the living and turn to glass when he is behind them. Creatures cast real shadows and catch the light of his lamp.

Floors: ten places (scripts/data/floors_data.gd), a run visits seven, none twice. Health and damage climb per floor (RiftData.DEEP_*):
three legendaries at first, a whole set around the third or fourth floor.

Bosses (scripts/data/bosses_data.gd): twenty-one, three at home on each of the first seven themes. Each keeps a few common attacks and has
three signatures nobody else has (scripts/enemies/boss_moves.gd), amplified in its second life. All are made of Hazards
(scripts/enemies/hazard.gd): each warns, hurts, tells anyone who asks whether a spot is about to be dangerous, and dies with its maker.
- Ashen: Warden (cell, thrown key, roll call), Cinder Widow (burning web, ember sacs, pounce), Pyre Saint (wheel of stakes, immolation, penance).
- Forge: Titan (anvil, rivers of slag, three blows), Bellows Drake (inhale, rolling magma, vents), Brass Magistrate (scales, cogs, clock).
- Thornwild: Heart-Tree (marching roots, heartbeat, stranglehold), Antlered Hunger (ricochet, dark hunt, bone bloom), Rot Matron (tongue, hops, spores).
- Astral: Storm Archon (rods, thunder dive, storm front), Eclipse Oracle (eclipse, moons, gravity), Comet Serpent (star trail, coil, meteors).
- Throne: God-King (decree, crown, kneel), Mirror Queen (reflections, shards, mirror), Headsman (guillotine, returning axe, condemned).
- Drowned: Abyss Priest (tide, whirlpool, follow the light), Hydra (three breaths, venom rain, necks), Casket Saint (graves, interment, procession).
- Frost: Rime Colossus (avalanche, spikes, deep freeze), Pale Huntress (ricochet arrows, aim, pack), Frozen Choir (hymn, dissonance, silence).

Elites: twenty-three powers (scripts/data/affix_data.gd). New: Thunderstorm, Orbiting, Erupting, Fire Chains, Walling, Frost Pulse, Toxic,
Illusionist, Thorned, Unstoppable, Avenger.

Skill trees (scripts/data/gem_data.gd, ui/skill_tree.gd): a trunk of basics; a branch for each ability with its mastery, three runes to
choose between, two passives and a great power; a branch for the potion and one for the dash. A whole tree gives exactly what a whole gem
web gave. Shards spent on the old webs come back (save version 5).

## Fast hands: seven classes, legendaries only, three sets a weapon
Asked for: Diablo 3's sets, legendaries and class skills studied and reimagined as ours; 3 sets per weapon; four abilities per
weapon on Q W E R; a potion; move with the right button, attack with the left; only legendary and set items; sets change
how he looks. Studied: all 524 legendaries, 315 set pieces and every active skill in Blizzard's own item and class pages.
Names, numbers and stories are ours; nothing is copied word for word.

Controls
- Right button: walk there (hold to keep walking; he finds the way round rock). On an item, shrine, portal or person: go and use it.
- Left button: attack toward the cursor; on a foe out of reach he runs to it first. Space: dash. Q W E R: abilities, at the cursor.
- D: potion, 60% life, 20 s. (Asked for on Q, which is also an ability: D lies beside them. One line in InputSetup.)
- F: a set's ultimate, C: its summons. X or an empty cylinder: reload. Arrows still walk; a gamepad keeps its sticks.
- The old charged special leaves the mouse: abilities replace it. Its stats ("special damage", "special cooldown") now count for abilities.

Weapons and abilities (class studied): Q cheap and often, W movement, E control, R the great one (30-45 s)
- Sword (barbarian): Reaping Circle, Crimson Rush, Oath Wave, Wrath of the Oathbreaker (form).
- Spear (necromancer): Skewering Line, Vaulting Thrust, Grave Bloom (bodies on the floor burst), The Host Below (the dead strike).
- Hammer (crusader): Circling Bells (hammers spiral out), Falling Star, The Deep Pull, Day of Stones (five great stones).
- Bow (demon hunter): Splinter Volley, Vault and Loose, The Watcher (sentry), Arrow Storm.
- Gun (wizard): Dead Man's Ricochet, Smoke Step, The Hungry Dark (a pulling void), Falling Sun (meteor, burning ground).
- Daggers (monk): Bursting Wound (the slain explode), Shadow Step, Drawn Breath (pull and cut), Seven Unspoken Names (seven strikes).
- Claws (witch doctor): Rending Gale, Savage Leap, Locust Crown (a plague that walks with you), The Great Hunt (spirit wolves).
All four are his from the start; their runes are in the skill tree. The other fourteen old skills become what items set off.

Items
- Shoulders are an eleventh slot (the owner's wish): eight legendaries of their own, and a pauldron in most sets.
- Only legendary and set items exist. Every one of the 123 legendaries has a power of its own; what a player owns already
  stays his and becomes legendary. A weapon's eight relics each rework one ability (two per ability).
- One engine (LegendFx) runs every power from data (LegendData): when (hit, crit, kill, hurt, dash, potion, an ability, every
  few seconds) - how often - what (cast a shape, a stacking buff, heal, Power, cooldowns, a helper), standing conditions
  (moving, still, wounded, crowded...) and changes to an ability. Its text is written from the same data, so it cannot lie.
- Sets are won in the rift, never brought (the owner's rule). Six drops in ten are set pieces until a set is whole; once one piece
  is worn, those that fall are the ones still missing. About 4 pieces after the first floor, whole during the second.
- The owner's three: Ring of Proteus (one more piece of every set worn), Witching Hour (left arm: every 10 s, 5 s of +50% critical
  chance and damage, past the usual limits), Mantle of Empedocles (every 5 s another element, +100% damage of it).
- Four elements (SkillsData.ELEMENTS): fire, frost, storm, shadow. Every ability, every plain blow and all that items set off is of
  one; burning is fire, poison and helpers are shadow. A weapon's abilities are of three or four kinds, so the mantle asks for timing. What
  the nine first sets do by themselves (soundwaves, slashes, dragon fire) has none.

Sets (6 pieces, bonuses at 2, 4, 6), all built one way: 2 betters the ability the set is about; 4 is less damage taken while it is
played its way ("guard", outside the armour cap); 6 is a great multiplier on it ("might" or the ability's own). Both multiply on their
own, so a set is worth the same at level 10 and 150. The owner's nine keep their mechanics. Twelve were new:
- Sword: Berserker (Immortal King, Savages), Cyber Samurai (Raekor), NEW Reapers of the Red Waste (Wastes, Earth).
- Spear: Holy Corpse (Inarius, Pestilence), Dragon Sovereign (Trag'Oul), Demon Sovereign (Rathma, Carnival).
- Hammer: Metalhead (Earth, Roland), Iron Revenant (Akkhan), NEW Choir of the Falling Bell (Light, Valor, Invoker).
- Bow: Wild Hunt (Marauder), Tempest (Unhallowed), NEW Wardens of the Iron Eye (Marauder's sentries, Natalya).
- Gun: NEW Phoenix Ledger (Firebird), NEW Fourfold Verdict (Tal Rasha, Delsere), NEW Unshackled Star (Vyr, Typhon, Chantodo).
- Daggers: NEW Thousand Storms (Raiment, Justice), NEW Hundred Faces (Sunwuko, Inna), NEW Unspoken Names (Uliana, Shadow).
- Claws: NEW Jade Teeth (Jade Harvester, Helltooth), NEW Loom Mother's Brood (Arachyr, Zunimassa), NEW Howling Moon (Mundunugu, Trag'Oul).
- The three pairs take the small sets: Focus and Restraint, Endless Walk, Legacy of Nightmares.

Since 28 December 2026 (the user): three great sets and two small ones for each class, ten small ones for everybody. Great: knight Holy Corpse, Metalhead,
Falling Bell; hunter Wild Hunt, Knife in the Dark, Iron Eye; monk Monkey King's Grace, Old Masters, Explosive Strike; mage Demon Sovereign, Phoenix Ledger,
Threefold Verdict; druid Howling Moon, Mountain Bear, Dragon Sovereign. The pieces of the seven others became legendaries for single spells, for whoever
wears no set and the Dream of Morpheus (tests/outfits.json). docs/SETS.md and docs/LEGENDARIES.md list everything.

Looks
- With two pieces of a set on, he is dressed in it live: his cloth and steel take the set's colours in the form shader, and a
  painted crown or horns, pauldrons and a back piece sit on him, pinned to where his head and shoulders are in every frame
  (tools/hero_anchors.py finds them once). Four and six pieces add light and the set's aura. Repainting every frame was
  tried: it kept the red cape at a light touch and turned runners into dragons at a heavy one.

Pace
- Fast: 385 px/s on foot; a common foe falls in 1-2 s, a pack to one or two abilities, a floor in 2-4 minutes. A move order
  cancels a swing the moment it has landed; an ability cancels anything.

## Equipment sets
Legendary relics (orange) roll randomly, set pieces (green) drop only for the weapon carried.
A set has 6 pieces in its own slots; (2), (4) and (6) bonuses are cumulative and come off with the pieces.
Nine set-equipment sets (scripts/data/relics_data.gd SETS + TIER_TEXT, numbers in scripts/data/set_mechanics_data.gd):
Spear: Holy Corpse (impalement, executions, Saint of the Dead), Dragon Sovereign (Fury, burn + poison, Dragon Breath,
Ascension), Demon Sovereign (Soul Energy, Imp / Void Lord / Succubus / Dread Knight summons, Army of the Damned).
Sword: Berserker Armour (Rage, regeneration, Dread Beast), Cyber Samurai (Overcharge, perfect parry, Storm of the Shattered Blade).
Hammer: Metalhead (Riff Energy, soundwaves, combo chain, Symphony of Destruction), Iron Revenant (Soul Dominion, spectral
soldiers, Emperor of the Dead). Bow: Wild Hunt (bat, hound, crow, fox pets; Pack Bond; Call of the Wild), Tempest
(360-degree barrage special, grenades, Avatar storm). The twelve others are in "Fast hands".
Keys: F = the set's ultimate / transformation, C = summon. "Heavy attack" = a combo's last hit or the special.
Perfect parry = a dash that meets an enemy blow within 0.12 s of starting (the game has no block button).
Summons hit and last in measure with the hero, at every level.
Caps: armor is capped at 60%, a set's guard multiplies after it (55% at most), and at least 28% of every blow gets through; all that hits and kills give back is at most 4.5% of max health a second (the battle mage 8% more); meters 0-100
and frozen while their own transformation runs; summons capped per tier (ultimates' armies go past it, 12 at most in all);
summons distract ordinary foes for 3 s at a time, never bosses; Tempest arrows do a fifth past 8 hits on one boss.

## Real 3D bodies and magic

- **Bodies.** A character's painting becomes a textured model (TRELLIS.2, MIT, local), gets the skeleton of the Universal Animation Library (CC0) fitted
  to it, and is posed every frame from one library of 70 clips. `Puppets` renders all of them into one sheet from the floor's own angle; the flat
  fight draws the cell where it drew the painting, so collisions, sorting and warnings are unchanged. Without a model, the painting is drawn.
- **The hero** has his own moves for each weapon, both fists hold real weapons, and his cape has bones of its own that speed and turns swing.
- **Magic** (`Spells`) stands in the Stage's 3D world: blade trails, shocks, cracks that cool, rubble, ice, bolts, falling suns. Fx sends every slash,
  ring, burst and beam there; the 28 abilities add their own shapes.
- **Pairs.** Fourteen two-piece combos (seven for anyone, a weapon and a ring for each weapon). A fifth of ordinary drops is half of one, the missing
  half first. The Ring of Proteus completes six-piece sets only.
- **Frenzy** (claws): each hit in a row also takes 2.5% off the blows he suffers, a fifth at most; it fades with the frenzy.
- **Item cards.** Pointing at an item anywhere shows its card at once, beside what is worn in that place.

## Fourteen places, twenty-nine bosses, and sets that do one great thing

Four places joined the ten, each with a floor plan of its own (`RiftMap`): the Plague Quarter (`city`: streets, squares, barred ways, house
fronts for walls), the Shattered Isles (`isles`: islands and bridges over a chasm), the Flesh Warrens (`warren`: a knot of tunnels) and the
Endless Library (`stacks`: halls of shelves). A run still visits seven. Each new place has four foes and two bosses of its own and a third
boss as a guest; `guests` in `FloorsData` lets the new foes turn up on the old floors. What has no painting yet is never drawn into a run.

The sixteen new foes bring seven new ways of fighting (`FoeMoves`): bursting, leaping, a ray that follows and then holds still, striking the
ground all round, vanishing to stand behind you, breeding, mending. Every one warns; a stun breaks what it was doing.

Each six-piece set is about one thing (`SetSigns`, one row of numbers a set in `N`, the words written from them): two pieces begin to gather
it, four feed or guard it, six let it go. Names written on foes and read aloud, a poisoned harvest, faces that fight beside you, arrows called
home, brands of four elements, a stage with eight beats, bells that toll louder, a red whirlwind, a blade that is sheathed. `POWER` keeps the
sets of a weapon level (`tests/bench_sets.gd`), `tests/test_signs.gd` plays every one.

## What each class holds (the user's list, 30 December 2026)

| Class | Weapons |
|---|---|
| Knight | sword, hammer, shield |
| Demon Hunter | bow, crossbow, one knife |
| Monk | claws, daggers, sword |
| Mage | staff, orb, spell book |
| Druid | trident, staff, claws |

- **Two hands.** Everyone wears two weapons, any two of the class's. The left one is seen on the hero and strikes the plain blows; the right one lends its stats and its power, and counts for sets,
  the Dream of Morpheus and ancient or primal bonuses. "Swap hands" in the inventory changes which is which. The knight's shield is a weapon now and only seen when it lies in the left hand.
- **The altar's three places are free:** any three legendary powers, three weapons or three jewels if one likes. A fourth pushes nothing out: one has to be put back first.
- **At least two weapons for every spell** that deals damage or calls somebody (`tests/test_arms.gd` counts them). They differ in kind: more damage, another cast for nothing, a second spell that goes
  off with it, life back, a buff.
- **Weapons for an element** make all its spells cheaper (Tizona, Libri Fulgurales, Oak of Dodona ...), **weapons that protect** lower the harm taken as long as a certain spell lies on the bar
  (Shield of Abas: Condemn; Asi: Law of the Bell ...).
- What was a gun is a crossbow; the druid's spears are tridents and the axes staffs or claws; the hunter's knives are one knife each. Every item kept its id, its class and its power.
