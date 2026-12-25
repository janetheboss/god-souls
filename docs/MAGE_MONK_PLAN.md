# The user's own spell lists (25 December) and what each became

The numbers of the enhancements are the user's. What the user left open ("imagine the rest") is marked *mine*.

## Mage: fire, ice, thunder, arcane
The list says "3 elements fire ice and arcane", then asks for thunder in the elemental, the circle, the teleport, the boost and spells 9 and 11: so there are four.

| # | Asked for | Spell (`id`) | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|---|
| 1 | fireball, heavy damage | Fireball (`fireball`) | very big | explosion | three smaller | ring of fire |
| 2 | elemental, "like a stand" | Elemental (`elemental`): floats behind his shoulder, is upon whoever comes near with its fists, cannot be hurt | fire | ice | arcane | thunder |
| 3 | magic circle, boosts the chosen element | Magic Circle (`magic_circle`), +70 % on it | ice | fire | thunder | arcane |
| 4 | ice lance | Ice Lance (`ice_teeth`) | more damage | bigger | breaks into pieces that fly on | cheaper |
| 5 | frost nova | Frost Nova (`ring_of_frost`) | bigger | shorter cooldown | stuns instead of slowing | weakens |
| 6 | teleport | Teleport (`thunderstep`) | a dash, frost nova on landing | a dash, stunning thunder on landing | two teleports | leaves a ring of fire |
| 7 | spell boost, long cooldown | Spell Boost (`spell_boost`) | fire: cheaper and sooner | ice: tankier | arcane: far more damage | thunder: spells splash |
| 8 | frost armor | Frost Armor (`mail_of_frost`) *enhancements mine* | cuts who strikes him | bursts after 5 s | nothing can hurt him for 3 s | blades of ice circle him |
| 9 | thunder strike from the sky | Thunder Strike (`thunder_strike`) *mine* | nine bolts | leaps on | one huge bolt | a cloud that follows him |
| 10 | another fire spell | Meteor (`falling_sun`) *mine* | shower | molten ground | rolls on | two |
| 11 | another thunder spell | Chain Lightning (`leaping_light`) *mine* | endless | ball lightning | forked | a current from the hand |
| 12 | an arcane spell | Arcane Ray (`unmaking_ray`) *mine* | three rays | seven seeking bolts | a black star | a pillar of light |

## Monk
| # | Asked for | Spell (`id`) | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|---|
| 1 | pushes enemies away | Pushing Palm (`open_palm`) | pulls them in | *eight directions* | *three in a row* | *stuns* |
| 2 | thousand punches, then faster attacks | Thousand Punches (`hundred_fists`) | *90 % faster* | *burning* | *the fists fly* | *heals and brings Power* |
| 3 | dash | Flying Kick (`flying_kick`) | two charges | *burning trail* | *dodge and speed* | *a stunning landing* |
| 4 | an aura to pick | Aura of the Temple (`temple_aura`): always on while on the bar, stronger when called | tankier, with dodge | *fire* | *life and Power* | *speed and criticals* |
| 5 | marks a foe, who then takes more | Marked Strike (`bursting_palm`) | the mark explodes | it spreads on death | he deals less | *it feeds him* |
| 6 | seven-sided strike | Strike of Seven Sides (`seven_gates`) | *eleven* | *a last great blow* | *stuns* | *shadows do it for him* |
| 7 | (missing in the list) | Masters of the Temple (`spirit_host`): the spirits the user asked for when the classes were made | four | iron | breath | fist |
| 8 | roundhouse kick | Roundhouse Kick (`crane_kick`) | *whirlwind* | *its wind flies on* | *thunder leaps on* | *full turn* |
| 9 | law of the bell, summons pillars | Law of the Bell (`great_bell`) | dragon, massive fire | lightning tiger | ground turtle | wind dragon |
| 10 | ground strike | Ground Strike (`ground_strike`) | *fissure* | *stone teeth* | *three tremors* | *from the sky* |
| 11 | an ultimate | The Awakening (`waking_hour`) | earth: tankier | Power pours in | huge damage | wind: speed and cooldowns |
| 12 | another strike | Fist of the Five Beasts (`five_beasts`) *mine* | tiger | snake | dragon | bear |

## Knight, demon hunter, druid
"imagine the other character abilities in the same way": their spells stay, and almost every enhancement that was only "wider", "cheaper" or "sooner" now makes something else of the spell
(the shield is thrown, the hammers stay and circle, the bolt drags them back, the whirlwind stays around you, the knight's vows are auras). `scripts/data/skills_data.gd` is the list.

## How it works
An enhancement is laid over its spell, so it may give it another `shape`. New words any spell can use: `charges`, `gift` + `gift_s` (stats for a while afterwards), `aura` (stats while it lies on the bar),
`grace`, `also` and `leaves` (another shape that comes with it, or where it ends). New effects: `weak`, `brand` (the mark). New stats: `dodge`, `splash`, `thorns`, `el_<element>`.
Tests: `tests/test_spells.gd` (every spell with every enhancement), `tests/test_twists.gd` (what the new ones do beyond striking).
