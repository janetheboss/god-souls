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
