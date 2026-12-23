# Game Design
Title: Demon's Wager (from the repo folder; poster text like "Aethon"/"The Fallen God" is artwork only).
Run: hub -> a rift (see Rifts) -> hub. Floors: Ashen Threshold, Eternal Forge, Thornwild Expanse,
Astral Citadel, Blackened Throne, Drowned Catacombs, Frostbound Hollow. Weapons (8, no staff): Sword, Spear, Hammer, Bow, Gun, Daggers, Elemental Claws, Chain Whip.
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
- Items are kept. At the Reliquary each weapon chooses 3 of them (no more) to begin a run with; what is found in a rift is worn
  for that run and joins the collection. An item found again at a higher level improves.
- Normal dungeon: always open. Finishing it gives a keystone (closing an enhanced rift gives its keystone back). A keystone opens an enhanced rift at any level from 1 to one
  past the highest beaten (150 at most). Higher levels: more health and damage, more powers per elite, bosses keep their
  own attacks and gain powers too, more shards, and items whose percentages grow 1% per level (counts and set powers do not).
- Gem web (replaces the general and weapon skills; what was spent on them is given back): one web per weapon, bought and
  upgraded with shards; a gem opens when it touches one already set. Six arms, each ending in a great gem with a power.
- New legendaries and sets: waiting for the owner's ideas; none are invented here.

## The redesign: loot, skills and wagers
Aim: the depth and pull of the great action RPGs, in our own world. Our own idea runs through it: everything good is a bet
with the demon. Approaches weighed: (a) copy a fixed item game and only add content - no reason to pick up a second copy;
(b) full item instances with a grid bag - replaces every system that knows an item by its id; (c, chosen) every named item
keeps its identity and set, and each copy found rolls its own extra lines - the chase is for a better copy.

Rolled items
- An item is its named self (fixed stats, set, power) plus random lines: common 1, rare 2, epic 3, set 2, legendary 3.
- Each line is a stat fitting its slot, rolled between a low and a high value that grow with item level. The card shows the
  range and how good the roll is. You own one copy of each item; finding another shows both and you keep the one you want.

Power and skills
- The right orb is Power (0-100): landed hits and kills fill it, skills spend it. The right-click special stays on its cooldown.
- Six skills per weapon, four on the bar (1-4). The first is known from the start; the other five are taught by the notable
  gem on each arm of the weapon's web. Notable and great gem ranks on that arm strengthen its skill.
- Skills are data (scripts/data/skills_data.gd) run by a few shapes: whirl, wave, leap, rush, rain, volley, field, pull,
  orbit, blink, sentry, cry. Their hits count as hits: crits, life steal, relic and set powers all work on them.

Inventory (I)
- What you wear, what you found this run, your numbers, and the four skills, open at any time. Click to wear or compare.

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
  Enemy health grows from 1.3x at level 1 to 28x at 150, their damage from 1.03x to 5.5x, both steadily.

## Equipment sets
Legendary relics (orange) roll randomly, set pieces (green) drop only for the weapon carried.
A set has 6 pieces in its own slots; (2), (4) and (6) bonuses are cumulative and come off with the pieces.
Nine set-equipment sets (scripts/data/relics_data.gd SETS + TIER_TEXT, numbers in scripts/data/set_mechanics_data.gd):
Spear: Holy Corpse (impalement, executions, Saint of the Dead), Dragon Sovereign (Fury, burn + poison, Dragon Breath,
Ascension), Demon Sovereign (Soul Energy, Imp / Void Lord / Succubus / Dread Knight summons, Army of the Damned).
Sword: Berserker Armour (Rage, regeneration, Dread Beast), Cyber Samurai (Overcharge, perfect parry, Storm of the Shattered Blade).
Hammer: Metalhead (Riff Energy, soundwaves, combo chain, Symphony of Destruction), Iron Revenant (Soul Dominion, spectral
soldiers, Emperor of the Dead). Bow: Wild Hunt (bat, hound, crow, fox pets; Pack Bond; Call of the Wild), Tempest
(360-degree barrage special, grenades, Avatar storm). These nine are the only sets; the older ones (Pendragon, Allfather,
Thunderer, Huntress, Fire-Thief, Nyx, Ulfhednar) were removed, so gun, daggers and claws have no set for now. The three pairs stay.
Keys: F = the set's ultimate / transformation, C = summon. "Heavy attack" = a combo's last hit or the special.
Perfect parry = a dash that meets an enemy blow within 0.12 s of starting (the game has no block button).
Caps: every damage reduction is one armor stat capped at 60%; set healing at most 8% of max health a second; meters 0-100
and frozen while their own transformation runs; summons capped per tier (ultimates' armies go past it, 12 at most in all);
summons distract ordinary foes for 3 s at a time, never bosses; Tempest arrows do a fifth past 8 hits on one boss.
