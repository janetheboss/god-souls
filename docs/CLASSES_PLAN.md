# Classes instead of weapons (user, 2026-12-25)

The request, in the user's own words:

> lets remove the weapon one and make it classes we will have a demon hunter ranged like the one in diablo 3/ druid that can change different forms
> imagine spirit guard udyr big strong/ monk strong spiritual like the one in diablo 3 mage like in diablo 4 and a knight like the a crusaited the one
> in diablo 3 tanky slower stornger imagine that now each one will have about 12 spells with enhancements like the ones in diablo 3 you unlock the
> enchancements with shards next change the skill tree it will be with the encahncements unlocking combine voth the weapon altar and the skill tree in
> one that will be for picking the class the spells and the enhancements and I want you to add more weapon items rework all sets all legendaries to match
> the new classes and the characters classes and to find them at the other alter you will get to take 3 legenrady items to be able to enter the dungeon
> with something and not be useless rework that as well make the sets upgrade specific things about the kit of the character like the ones in diablo 3
> and diablo 4 so in our case imagine the monk has a special ability that summons spirits with the enhancement with the set we can get more sprits and
> this wont buff the spirits it will give the character bonus effects bonus dmg imagine the inna set that is in diablo 3 and the boots there are that
> doulbe the spirits imagine that make the whole item system more like diablo 3

What that means here:
1. Five classes: Demon Hunter (ranged), Druid (beast forms, big and strong), Monk (spirits, fists), Mage (elements), Knight (shield, slow, tanky, hits hardest).
2. About 12 spells a class, each with enhancements (like runes: they change what the spell does), unlocked with shards. Four spells on the bar.
3. One altar for class, spells and enhancements. The weapon altar and the skill tree both go.
4. The Reliquary: three legendaries taken into every run.
5. All sets and legendaries made anew for the classes; more weapon items. A set changes named spells of the kit; what is summoned gives the HERO its bonus
   (more spirits = more damage for him, not stronger spirits); single legendaries bend a set further (boots that double the spirits).
6. Names, looks and texts are our own.

Order: after the maps (docs/MAPS_PLAN.md, second rebuild) are done.

# What was built (2026-12-25)

**How it is built.** A class (`ClassData`: knight, hunter, monk, mage, druid) stands beside the arm he holds (`weapon_id`: bow, gun, sword, hammer, claws, daggers,
staff, orb, spear, axe), which comes from the weapon he found. Blows are worth the class's damage a second whatever he holds; the arm decides how he moves and strikes.
Everything saved by weapon before (bar, enhancements, chosen relics) is saved by class (`save["class"]`, version 6).

**Spells** (`SkillsData`, docs/SPELLS.md). Sixty: twelve a class, any four on Q W E R, all free to pick. Four enhancements a spell, one in use, bought with shards (150, 300,
600, 1000); every one learned also makes the class a little stronger for good (`GemData.EACH`). `READS` says which numbers each shape of spell looks at; `test_spells`
casts every spell plain and with each enhancement and wants something measurable to change.

**The druid's shapes** (`ClassData.FORMS`, `SkillRunner.change`): bear, wolf and stag have their own body, blows and stats; cast again he is himself.

**Items** (`LegendData`, `RelicsData`, docs/SETS.md, docs/LEGENDARIES.md). Every legendary and set names spells of its class. Sets: (2) opens a spell up, (4) protects him for
playing it, (6) makes it terrible. Whoever he summons never grows stronger by a set: HE does, for each that stands (`while: per, per: ally`). The Seven-League Boots double
the monk's spirits. 24 new weapons: 8 staves, 8 orbs, 8 axes. The set meter and the keys F and C are gone.

**The Altar of Paths** (`Screens.altar`): class at the top, the four on the bar, the twelve he knows, the chosen spell's enhancements; the armourer's things behind a button.
It stands where the skill tree stood; the Reliquary took the old weapon altar's place. Tab in the lobby is the next class.

**The Reliquary**: three legendaries a class goes down with. Every class owns three from the start (`ClassData.start`), so nobody goes empty-handed.

**Bodies** (`tools/comfy/gen_classes.py`, `bodies3d.py`, `tools/rig3d.py`): the plate hero is the Knight, with Poly Haven's kite shield (`tools/scan_shield.gd`) on his left arm; hunter, druid,
monk, mage, bear, wolf and stag were painted, made solid and given the library's skeleton. `Puppets.MATT` says how little fur and linen shine.

**Saves.** Items are kept. What weapons' webs and trees had cost comes back in shards. Who fought with claws is a monk now, and so on. The old file is kept beside the new one
(`.v5.bak`).

**Balance** (`tests/bench_sets.gd`, `tests/sim_balance.gd`, `tests/bot.gd`), against the weapons it replaced: a bare hero of level 50 deals 520 to 700 (370 to 1000 before), in a
whole set 2150 to 4250, most 2700 to 3500 (2000 to 3750 before). At level 90 with three legendaries and no set it is harder than it was: the bot falls with hunter, mage and monk
(only with the spear before); in a whole set it clears a floor in 40 to 46 s.
