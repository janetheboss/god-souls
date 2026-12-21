# Game Design
Title: Demon's Wager (from the repo folder; poster text like "Aethon"/"The Fallen God" is artwork only).
Run: hub -> 5 floors x 5 rooms (room 5 = boss) -> hub. Floors: Ashen Threshold, Eternal Forge, Thornwild Expanse,
Astral Citadel, Blackened Throne. Weapons (8, no staff): Sword, Spear, Hammer, Bow, Gun, Daggers, Elemental Claws, Chain Whip.
Rarity defaults: Common 50 / Rare 25 / Epic 15 / Legendary 10. See the master prompt in Fallen_God_Claude_Starter_Pack/ for full scope.
NOTE: the Combined_Weapon_Forms_Overview board still shows a Staff row; it is ignored.

## Equipment sets
Rooms offer 3 rewards; legendary relics (orange) roll randomly, set pieces (green) drop only for the weapon carried.
A set has 6 pieces in its own slots; (2), (4) and (6) bonuses are cumulative and come off with the pieces.
Nine set-equipment sets (scripts/data/relics_data.gd SETS + TIER_TEXT, numbers in scripts/data/set_mechanics_data.gd):
Spear: Holy Corpse (impalement, executions, Saint of the Dead), Dragon Sovereign (Fury, burn + poison, Dragon Breath,
Ascension), Demon Sovereign (Soul Energy, Imp / Void Lord / Succubus / Dread Knight summons, Army of the Damned).
Sword: Berserker Armour (Rage, regeneration, Dread Beast), Cyber Samurai (Overcharge, perfect parry, Storm of the Shattered Blade).
Hammer: Metalhead (Riff Energy, soundwaves, combo chain, Symphony of Destruction), Iron Revenant (Soul Dominion, spectral
soldiers, Emperor of the Dead). Bow: Wild Hunt (bat, hound, crow, fox pets; Pack Bond; Call of the Wild), Tempest
(360-degree barrage special, grenades, Avatar storm). These nine are the only sets for sword, spear, hammer and bow
(the older Pendragon, Allfather, Thunderer and Huntress sets were removed); Fire-Thief, Nyx and Ulfhednar stay for gun,
daggers and claws, and the three pairs stay.
Keys: F = the set's ultimate / transformation, C = summon. "Heavy attack" = a combo's last hit or the special.
Perfect parry = a dash that meets an enemy blow within 0.12 s of starting (the game has no block button).
Caps: every damage reduction is one armor stat capped at 60%; set healing at most 8% of max health a second; meters 0-100
and frozen while their own transformation runs; summons capped per tier (ultimates' armies go past it, 12 at most in all);
summons distract ordinary foes for 3 s at a time, never bosses; Tempest arrows do a fifth past 8 hits on one boss.
