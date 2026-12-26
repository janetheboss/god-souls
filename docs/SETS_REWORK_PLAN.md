# The sets and legendaries, reworked by the user's list (26 December)

The user's words are binding; what they left open ("imagine 3 sets in the same way") is marked *mine*. Item ids stay, so nobody loses a thing out of the chest.

## Monk
| Asked for | What it is |
|---|---|
| Set 1: about the spirits, more damage by their number, six items without the legs; the spell summons only 1, the full set 5, with the shoes 10; every spirit boosts the damage of all abilities | **Circle of the Old Masters** (`faces`, no boots in it). Masters of the Temple calls 1 (its enhancement "Four Masters" becomes one greater master, so the numbers hold). (2) 2 spirits, (4) 3 and less harm for each, (6) 5, and all damage up for each. **Seven-League Boots**: twice as many |
| Set 2, Monkey King's Grace: roundhouse kick, the bell and one more spell; (2) every crit stacks a buff with a small icon, up to 20, gone after 5 s without dealing damage; (4) they stay 20 s, are worth three times as much, and a tornado with the player in its middle deals the stacks' damage times 3; (6) the three spells up to 20 times | `storms` renamed. Roundhouse Kick, Law of the Bell and Fist of the Five Beasts (it begins as the Monkey). (2) +5 % a stack, (4) +15 %, tornado, (6) up to 20 times at 20 stacks |
| Set 3, explosive strike: (2) Thousand Punches leaves the exploding mark and it spreads; (4) double damage, the mark passes to the nearest when they explode; (6) all marks go off at once with Strike of Seven Sides, whose cooldown is halved | **Explosive Strike** (`names` renamed), exactly that |

## Demon hunter
| Asked for | What it is |
|---|---|
| Set 1, Multishot: (2) half the cost, more damage; (4) all four pets at once with all their blessings, Multishot stronger for each; (6) stronger by the Fury he has, cheaper still, the spell that returns Fury sooner | **Pact of the Wild Hunt** (`wildhunt`, no weapon in it, so that the bow goes with it). The bow: **Bow of Odysseus**, Multishot far stronger |
| Set 2, knives: (2) the darkness has all its enhancements and buffs his damage; (4) tankier with a knife as the weapon, Knife Throw and Fan of Knives give back their cost; (6) both deal massive damage, 3 knives instead of 1 | **The Knife in the Dark** (`knives`, new). The hunter can hold knives now: the set's own and four legendary ones |
| Set 3, turrets: an ability that is a little turret; stronger turrets, more of them, and he deals more for each | **Wardens of the Iron Eye** (`eye`). The Watcher was that ability: it is called **Turret** now |

## The other three (*mine*, after "stack some spells", "the flying hammers", "form changes", "the damage abilities", "something in between with the summons", "all spell types", "a battle mage", "something special")
| Class | Sets |
|---|---|
| Knight | **Symphony of Destruction** (`metal`): every spell is a note, up to ten; The Sentence plays them all at once. **Choir of the Falling Bell** (`bell`): flying hammers, more of them, and Falling Star throws them. **Holy Corpse** (`holy`): Hallowed Ground and Fist of Heaven: he fights from ground that is his |
| Druid | **Skin of the Howling Moon** (`moon`): changing shape: each shape worn lately lends its strength, the blow after a change strikes far harder. **Dragon Sovereign** (`dragon`): storm and stone: each calls the other. **Brood of the Loom Mother** (`brood`): wolves, ravens and spiders together, who do as he does in any shape |
| Mage | **The Threefold Verdict** (`verdict`): fire, ice, thunder and arcane, stronger with each one used. **The Phoenix Ledger** (`phoenix`): the battle mage: his blows are a blade of fire, he belongs in the middle of them. **The Unshackled Star** (`star`): seven stars light above him, one for each spell, and then all of them fall |

The older sets that nobody named (Cyber Samurai, Tempest, Berserker, Red Waste, Iron Revenant, Jade Teeth, Demon Sovereign) stay, brought up to the strength of the new.

## Legendaries
- **The Dream of Morpheus** (amulet, new): many stats; while no set bonus is at work, more damage for every legendary worn, far more for an ancient, enormously more for a primal.
- **Ring of Proteus**: one more piece of every set, as before: five pieces and the ring are six.
- Every class has for every part of the body one that feeds these builds, and all are several times stronger than they were: a legendary changes how a spell goes, as in the great games of this kind.
- All of them can be unlocked at the Altar of Powers for shards, three at a time (weapon, armour, jewel), as before.

## How
New words a power may use (`LegendData`): `stack` (STACKS: what is counted, how long it stays, its icon), `keep`, `lift` (a spell's damage grows per stack, helper, turret or Fury), `spend`, `swirl` (the tornado), on `full`, on `change`, `next`, `refund`, `pop` + `blast` (the marks), `dream`, `blade`. The HUD shows every stack with an icon and its number.
Every set at six pieces within a factor of about 1.6 of the others (`tests/bench_sets.gd`, level 50); the deepest rifts grow so that 150 is still a mountain.
