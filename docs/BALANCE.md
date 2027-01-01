# Balance: what everything is measured against (26 December 2026)

Damage is counted in **seconds of the class's own plain blows**, so all classes share one ruler. `tests/bench_any.gd` measures any spell,
enhancement, item or set in two fights: a crowd of eight, and one great foe. `tests/sim_balance.gd` lets a bot play whole floors.

| What | Should be worth |
|---|---|
| Strikes of one class | about the same as each other (half its crowd damage per 5 foes + half its damage on one foe) |
| Generators (Triple Shot, Righteous Blow, Cutting Gale) | not a strike: judged together with the strike they pay for |
| Enhancement of a strike | ~1.35 × the plain spell if it is pure damage, ~1.15 × if it also stuns, pulls, heals or saves Power |
| Power spell | +30-40% beside the class's main strike; with an enhancement +45-70% |
| Summoning spell | +25-35%; enhanced +40-60% |
| Great spell | +35-45% over its whole cycle; enhanced +60-90% |
| Guard spell | stands 40-60% more while it can be kept up |
| Movement spell | judged per cast, not per second: about one strike's worth |
| What a hit leaves on the floor | 35-40% of the hit, if the spell can be cast again and again |
| Each legendary | at least ~15% for some build; none far above the rest |
| A six-piece set | damage × √toughness within ±15% of the others |
| A boss | 25-45 s in fitting gear; hordes may melt |

**Not up for balancing, because the user set them:** 1 / 2 / 3 / 5 / 10 spirits; 20 Grace stacks gone after 5 s (20 s and three times as much with four
pieces), the tornado's stacks × 3 and up to 20 × for Roundhouse Kick, Law of the Bell and Five Beasts; Explosive Strike's double damage and Seven Sides'
half cooldown; Multishot's half cost and four companions; three knives instead of one, their cost given back; the +1 ring; the Dream amulet; the three
places of the Altar of Powers; a whole great set and a small one must always fit together (six of eight pieces). Massive damage is wanted: the weak are raised, only true outliers are lowered.

## Whole floors, played by a bot (26 December 2026)

Five classes, three sets each, seven stages of the game, one floor each time (`tests/sim_balance.gd`, reaction 0.8 of 1).

| | Before | Now |
|---|---|---|
| A boss lives | 2-15 s | 10-40 s, so that all he can do is seen |
| Life at its lowest in a rift | ~90% | 50-90%, and now and then a death |
| The slowest class (knight) | the last everywhere | strikes a tenth harder; he is also the one hardest to kill |
| Foes among themselves | fair (common 32-168 life, elites 288-353) | unchanged |

## The dungeon measures him (27 December 2026)

What was measured before was a bot that began with nothing. Measured with a copy of a real save (`SAVE=`) and against one boss who cannot die (`PROBE=`), it
looks different:

| Who | Deals to one foe in a second |
|---|---|
| A beginner of any class | 600-2,800 |
| Real players' classes in the dungeon | druid (four pieces) 7,000, knight 60,000, monk 250,000, hunter 850,000 |
| Great sets of level 1 / 35 / 70 / 110 / 150, the middle one of 22 | 84,000 / 595,000 / 1.2 million / 3.1 million / 3.3 million |

So bosses had life for three to five seconds at every level, and for no second at all in the dungeon. No fixed life fits a thousandfold difference:

- **The dungeon** was, for one day, made for whoever came down: its elites and bosses lived so many seconds of what he had dealt to the last ones. Since then he chooses (below).
- **Enhanced rifts** have one curve for everyone. Its shape was right; from level 25 on bosses have five times the life (`RIFT_BOSS`), an elite a share of its floor's
  boss (`SHARE`). The first levels are a way in: a tenth of that at level 1, by about 17% more with each (`ease_in`). Who has much time left skips up to ten (`HASTE`).
- **Vampiric** elites drink by the wound, a fifth of what it was worth to him; by the blow they healed faster than a weaker hero could strike, for ever.

| | Before | Now |
|---|---|---|
| A leader / a champion stands | 0-2 s / 0-1 s | 5-15 s / 2-7 s |
| A boss of the dungeon, fully dressed | 0-7 s | 10-50 s |
| Life at its lowest, first floor / last floors | 97-100% | 88-95% / 6-40% |
| A whole dungeon | 4-5 min | 9-13 min |
| A whole rift of level 35 in a whole set of that level (six sets, one run each) | about 4 min | 8, 10½, 10½ and 17½ min; two fell on the last floors, after 10 and 18 min |

The same player's classes in rifts, with the clock of 15 minutes (one or two runs each, by the bot):

| | Level 1 | Level 11 | Level 20 |
|---|---|---|---|
| Hunter, whole set | 3 min | 4½ min | 6 min |
| Monk, whole set | 4½ min | 6 min | 6 min |
| Knight, whole set | 6 min | 8½ min | - |
| Druid, four pieces | 8 min, or falls on the last floor | falls | - |

## How hard it burns is his choice (27 December 2026, later)

The user: "make the gameplay loop more like diablo 3 and more balanced". A dungeon that measures whoever comes is as long for the strongest as for the weakest: nobody
ever felt what he had found. So now (`TierData`):

- **Ten tiers**, Candle to The Demon's Own, each made for 2.4 times the damage of the one before (1,200 a second to 3.2 million). Elites and bosses live `LASTS` seconds of
  that. The common foes' life grows with its 0.7th power, all harm from once to three times (a whole ancient set withstands two to five times what a bare hero does).
- **The gate says which fits him**: from what he dealt to the last elites and bosses (`RunController._measure`, `TierData.fits`), no higher than his toughness allows. The
  same measure opens the enhanced rifts as deep as he could have the first boss down in 12 s (`RiftData.fits`).
- **Higher pays**: up to three more things a floor, ancient ones up to half again as often (0.02 to 0.03: they shall stay rare), a keystone with the third and the fifth boss, one or two for closing.
- **A dungeon waits**: it is written down at the start of each floor, and from the moment its guardian falls it is the next one; falls and keystones stay as they are. **He rises again**: three times in a dungeon; in a rift always, for 5, 10 ... 30 s of the clock.
- **The Debtor** is on about every fifth floor: four things, beside what the floor has to give. **The unknown** costs 450 to 700 shards times the level's bonus.

One player's classes, each at the tier that fits (bot, whole dungeon): druid 10 min (Torch), knight about 9 (Inferno), monk 6 (Inferno), mage 5½ (Hellfire), hunter 4 (Inferno); bosses 2-49 s,
nobody fell. Before, all of them needed 8 to 12 minutes and the druid fell on the fifth floor.

**Sets**, worth = damage x sqrt(toughness), all worn whole at level 50 (`tools/_gen/setbench.sh`): from 0.71-1.58 of the middle one before to 0.80-1.32 (the battle mage shows 0.66, but the bench does not count what he heals himself for). Raised: Wild Hunt, Mountain
Bear, Explosive Strike (Seven Sides), Old Masters (what he withstands), Unshackled Star, Threefold Verdict, Berserker, Symphony. Lowered a little: Loom Mother, Revenant.

## Creatures with a second move (27 December 2026, evening)

Shield walls, boulders, howls, diggers and packs that lie in wait came in without a change to life or harm (`FoeTricks`). One player's classes, a whole dungeon each, by the bot (before -> now): druid 599 -> 500 s,
monk 374 -> 417 s, hunter 248 -> 337 s, mage 403 s; life at its lowest 33-60%, nobody fell. A guard lets 45% of a blow through from the front for 1.8 s, all of it from the side; at first it was 25% for 2.2 s, and great spells died on it.
Tests and benches that measure blows switch the tricks off (`FoeTricks.still`).

## One guardian (28 December 2026)

A rift is up to five floors and one bar (`RiftData.SURPLUS / FLOORS`: a floor slain clean is 28% of it), so it ends on the fourth floor for whoever leaves nobody standing. Strength is the
same on every floor, for the guardian comes wherever the bar is full: a normal rift's foes have what the old second to third floor had, its guardian lives 32 s of what the tier is made for;
a keystone rift's only guardian has a little more life than the old seventh one of that level (`RIFT_BOSS`), its foes what the old third floor had.

| Bot | Time | Falls | Things | Shards |
|---|---|---|---|---|
| Five beginners, Candle, first rift | 4-6½ min | 0-1 | 13-14 | 150 |
| One player's mage, Inferno / monk, Blaze | 3 / 3½ min | 0 | 18 / 15 | 400 / 350 |
| The same, keystone rift level 4 | 3 min | 0 | 10, all from the guardian | 3,720 |

The same player's mage and monk against the guardian alone: level 10 1 s, level 30 14 s, level 60 40-50 s, down to a third of their life; the last tier's guardian 81-104 s.
Before, a dungeon of seven floors took them 4½-7 min for about 32 things. Shards for a keystone rift: 3,000 times the level's bonus (before about 6,000 for twice the time).

## Sets and the Dream of Morpheus side by side (28 December 2026)

The user: a hero in a whole set, all of it primal, should match one in primal legendaries with the Dream of Morpheus, "or something close to that".

- **A whole great set grows with the rank of everything worn** (`RelicsData.RISE`): +9% damage for each ancient thing, +32.5% for each primal, multiplied on its own. Over eleven
  things that is what the Dream gains from ancient and primal ones, so both keep the same distance at every rank. An ordinary set is what it was.
- Then all 28 builds were brought together, the weak raised; Iron Eye and Howling Moon, far above the rest, lowered. The Monkey King's numbers are the user's and stay.
- Within a class each great set stands between about 0.7 and 1.3 times the middle of its outfits without a set.

`OutfitsData` (scripts/data): every build with its spells and the best enhancement of each (all four tried). Sets wear five pieces, six other things and at the altar the Ring of Proteus and two
powers; the others eleven things of which no two are of one set, the Dream and two powers. `tests/bench_any.gd`, level 50, 14 s a fight; crowd and one foe taken together, in seconds of the
class's own plain blows. One run each: 10-20% either way is chance (the kick build up to 30%). Half of the difference between ranks are the items' own stats.

29 December 2026, since pieces of sets count for the Dream: every place of every outfit was tried with the best single piece of a set, on both sides, and what was better by a tenth stays in the
list. It helps sets as much as the Dream, for with the ring one piece of another great set already gives that set's first bonus. Two great sets whole at once (five, five and the ring) did up to
3.8 times what anything else did: only one can be whole now.

Every set makes the spells it is about cheaper or gives back what they cost, from two pieces on (the user's rule, the same day). The sets below are measured with it; Metalhead, the demon set and the
Threefold Verdict strike less hard for it, the last above all: its spells used to run dry.

| Class | Build | Ordinary | Ancient | Primal |
|---|---|---|---|---|
| knight | champion | 59,400 | 175,000 | 483,000 |
| knight | flail | 45,200 | 153,000 | 618,000 |
| knight | phalanx | 61,000 | 163,000 | 397,000 |
| knight | set: bell | 54,000 | 149,000 | 514,000 |
| knight | set: holy | 50,400 | 152,000 | 594,000 |
| knight | set: metal | 48,400 | 170,000 | 591,000 |
| hunter | laden | 51,100 | 123,000 | 461,000 |
| hunter | strafe | 49,200 | 125,000 | 370,000 |
| hunter | set: eye | 40,400 | 120,000 | 446,000 |
| hunter | set: knives | 49,000 | 146,000 | 417,000 |
| hunter | set: wildhunt | 63,900 | 148,000 | 374,000 |
| monk | kick | 51,900 | 145,000 | 589,000 |
| monk | palm | 67,400 | 214,000 | 578,000 |
| monk | set: faces | 75,700 | 186,000 | 488,000 |
| monk | set: names | 72,800 | 183,000 | 457,000 |
| monk | set: storms | 68,500 | 186,000 | 617,000 |
| mage | ice | 48,000 | 132,000 | 379,000 |
| mage | lightning | 51,900 | 137,000 | 436,000 |
| mage | ray | 41,300 | 131,000 | 447,000 |
| mage | set: demon | 47,000 | 148,000 | 515,000 |
| mage | set: phoenix | 62,700 | 173,000 | 472,000 |
| mage | set: verdict | 45,200 | 143,000 | 476,000 |
| druid | bite | 38,200 | 121,000 | 369,000 |
| druid | hunt | 45,100 | 118,000 | 312,000 |
| druid | whirl | 44,800 | 118,000 | 362,000 |
| druid | set: dragon | 44,800 | 122,000 | 381,000 |
| druid | set: jade | 50,400 | 131,000 | 395,000 |
| druid | set: moon | 47,800 | 121,000 | 368,000 |

## The ladder (29 December 2026)

The user: fast, strong builds, stronger rifts, and a scoreboard for the highest level and the best time. Measured with the bot, before:

- One player's mage and monk, nearly all in ordinary things, closed level 50 in 4½ to 5 of the 15 minutes, though they stood at level 12.
- Whole primal sets closed level 150, the last one, in 3 to 3½ minutes. The best outfits deal 360 to 920 million a second to a guardian; that of level 150 had 200 million life.

The pace was right, so floors, packs and clock stay. What grew too slowly was the enemies' life: 2% a level from 25 to 150, while the best things are worth three hundred times a first whole set.
From level 25 on it grows by 4.8% more with each level (`RiftData.STEEP`), about 7% together; common foes take that to the power 0.7 (`DEEP_SHARE`), so that they still fall in droves.
Damage, shards and levels 1 to 25 are as they were. A whole rift is reckoned as three and a half times its first floor and the guardian:

| Bot | Level | First floor | Guardian | Whole rift, about |
|---|---|---|---|---|
| One player's mage, as it is now | 50 | 104 s | 63 s | 7 min |
| The same | 65 | 196 s | 183 s | 14½ min, two falls on that floor |
| One player's monk, as it is now | 50 | 107 s | 135 s | 8½ min |
| Hunter, Knife in the Dark, all primal of level 150, Paragon 200 | 150 | 177-222 s | 72 s | 11½-14 min |
| Monk, the kicking Dream outfit, the same | 130 / 150 | 56 / 180 s | not measured | about 12 min at 150, with a guardian of 90 s |
| Knight, Falling Bell, the same | 150 | not over in time | 140 s | |
| Mage, Phoenix Ledger, the same | 130 / 150 | 125 s / not over in time | - / 195 s | |

One run each. "Not over in time" is the measuring's own limit (some minutes of computing), not the rift's clock.

## Things have no level (30 December 2026)

The user: "remove levels of items just make the chance to get ancient and primal items bigger drop the higher the level of the rift". Every thing is now as strong as one of level 50 was
(`RiftData.ITEM`, 1.5), for which sets and legendaries were balanced; nothing in the user's chest was deeper than 15, so nothing of theirs grew weaker.

| Rift | normal | 1 | 25 | 50 | 100 | 150 |
|---|---|---|---|---|---|---|
| Ancient | 2% | 6.3% | 12.5% | 19% | 32% | 45% |
| Primal | 0.1% | 0.45% | 1.65% | 2.9% | 5.4% | 7.9% |

Each of the demon's terms makes that a quarter more. The whole primal outfits deal 300 to 940 million a second to a guardian (with levels, at 150: 360 to 920), so `STEEP` stays.
A thing broken down is worth 20 shards, an ancient one 80, a primal one 400; a reroll costs 60. The altar and the unknown throw for ancient and primal as in the deepest rift closed, and cost by it.

## Foes that act (30 December 2026)

The user: "make the enemies better as well as all elite enemies and bosses make them act in the same way as in diablo 3". There were powers enough; they came too late, and nobody chose.
With one player's own things a leader lived 1.1 s and a champion 1.8 s, while the first power came after 2 to 6 s.

- **Elites** use their first power half a second after waking, the next 1.1 s later; of three champions each begins with another (`EliteKit.plan`). A leader's guard is of its own kind and has
  the powers of its body (`AffixData.GUARD`, `Enemy.kind` "guard"). Arcane is a sentry beside the hero whose ray sweeps round.
- **Guardians** come on, strike whoever is within reach once a second (`Boss.BLOW`), take of their moves the one that fits the distance and has rested longest (`choose`), and leap no more about at
  random but close in on whoever keeps away. Great moves come at 0.85 of the data's cadence instead of 0.6, for there are blows between them. Stuns add up: at 5 s they stagger for 2.6 s, each time
  it takes 1.4 times as much.
- **Common packs** are 4-7 instead of 3-6: small ones round a strong one, and they scatter for a second when it falls. Who shoots stands its ground; of rolling, blinking and fading away only one of
  all may do it every 2.5 s.

The bot, ten runs each, medians, before -> now:

| | A floor | Leader lives | Hurt on it | Foes at once | Guardian |
|---|---|---|---|---|---|
| Nothing on, first tier | 117 -> 110 s | 6.0 -> 8.7 s | 105 -> 100 | 27 -> 34 | 24 -> 24 s |
| One player's things, the tier that fits | 73 -> 72 s | 1.1 -> 2.6 s | 10 -> 54 | 27 -> 32 | 2 -> 2 s |
| The same, level 15 | 68 -> 67 s | 0.3 -> 0.4 s | 22 -> 0 | 25 -> 32 | 1 -> 1 s |
| Best primal outfits, level 100 | 66 -> 65 s | 3.9 -> 3.1 s | 88 -> 116 | 32 -> 32 | 13 -> 12 s |

Nobody fell. A horde of 24 / 32 / 40 / 48 awake costs 12.5 / 14.7 / 16.5 / 18.4 ms a frame at 1920x1080 on the RTX 3060 laptop: that is why packs are not larger.

## A beginning with nothing (30 December 2026)

The user: no items, no powers, no enhancements for whoever begins. Each class used to be given three legendaries. The bot in the first tier, ten runs each, with them -> without: a floor 102 -> 162 s, lowest
life on it 73 -> 40%, a leader 9.6 -> 22 s, the guardian 22 -> 50 s (lowest 72 -> 32%), falls 2 -> 1 in 20 runs. Harder, and it can be won; what falls on the first floor is worn on the second.

## Two hands and a free altar (30 December 2026)

The user: two weapons, any three powers at the altar, more weapons for each spell. Every outfit was tried with each fitting weapon in the other hand, then with the better ones on the altar
(`tests/bench_any.gd`, 14 s, one great foe, two runs). A second weapon that fits makes the primal outfits about **2.4 times** as strong against a guardian; the rifts were left as they are.
A whole set against the Dream of Morpheus (the means of a class, primal, guardian), before -> now: knight 0.94 -> 1.10, hunter 0.94 -> 1.24, monk 0.43 -> 0.72, mage 0.86 -> 1.05, druid 3.5 -> 1.54.
Fire of Agni takes 35% off the Laden Arrow's cooldown instead of 60%: with a second weapon beside it that outfit was five times what it had been.

Damage to one great foe, in seconds of the class's own plain blows. Not to be compared with the older table above, which takes crowd and foe together.

| Class | Build | Ordinary | Ancient | Primal |
|---|---|---|---|---|
| knight | champion | 121,100 | 408,600 | 1,933,100 |
| knight | flail | 47,600 | 213,500 | 1,021,700 |
| knight | phalanx | 186,700 | 616,100 | 2,805,900 |
| knight | set: bell | 59,400 | 205,900 | 822,800 |
| knight | set: holy | 61,600 | 342,300 | 2,757,100 |
| knight | set: metal | 285,600 | 784,000 | 2,769,300 |
| hunter | laden | 101,000 | 293,000 | 1,278,800 |
| hunter | strafe | 84,700 | 258,300 | 887,700 |
| hunter | set: eye | 41,800 | 151,900 | 655,700 |
| hunter | set: knives | 144,200 | 535,200 | 2,070,700 |
| hunter | set: wildhunt | 160,500 | 441,100 | 1,295,900 |
| monk | kick | 105,600 | 232,600 | 727,000 |
| monk | palm | 88,800 | 284,000 | 981,000 |
| monk | set: faces | 74,900 | 230,700 | 772,400 |
| monk | set: names | 35,400 | 137,400 | 566,800 |
| monk | set: storms | 11,900 | 56,300 | 493,900 |
| mage | ice | 67,700 | 257,400 | 788,100 |
| mage | lightning | 183,500 | 496,100 | 2,067,100 |
| mage | ray | 80,800 | 329,300 | 1,107,700 |
| mage | set: demon | 149,900 | 526,000 | 2,365,300 |
| mage | set: phoenix | 69,400 | 254,200 | 651,900 |
| mage | set: verdict | 88,500 | 298,200 | 1,161,300 |
| druid | bite | 17,900 | 122,400 | 512,900 |
| druid | hunt | 59,200 | 170,900 | 543,900 |
| druid | whirl | 16,600 | 52,800 | 585,300 |
| druid | set: dragon | 90,700 | 294,900 | 1,169,100 |
| druid | set: jade | 56,700 | 187,000 | 633,900 |
| druid | set: moon | 68,800 | 192,000 | 731,800 |

## Too tanky, too well healed (31 December 2026)

The user: "nerf some classes since they are a bit too tanky and heal a bit too much". Measured with the 28 primal outfits, his life held at half so that all healing counts (`tests/bench_any.gd`):
Holy Corpse healed 119% of its life a second (the Mail of Beowulf: 20% for every eight kills, without a limit), the battle mage 19%, most others 0-6%; knights and the bear stood two to three times what the
others do, because armor (60% at most) and guard (60%) multiply. So:

- **At least 28% of every blow gets through** (`Modifiers.LEAST`), whatever he wears. Guard ends at 55%, life regained by itself at 3% a second.
- **All that hits and kills give back shares one limit**: 4.5% of his life a second (`Health.WON`), a second and a half's worth saved up. Spells that heal when cast, potions and blood orbs do not count towards it.
  The battle mage drinks beside it: 8% a second, half as much again below 40% life (it was 20%, twice that).
- Knight: 20% more life and 8% guard from the start (30%, 12%); Iron Skin and Law of Justice half the damage (60%). Druid 10% (15%); the bear 10% life, 12% guard (20%, 18%), Wrath 1% life each (4%). Aura of Breath 2% a second (3.5%).
- Damage: Holy Corpse, Demon Sovereign and the Phalanx lower; weapons and things of the weak builds stronger (Rabid Bite, Roundhouse Kick and Five Beasts, Crushing Paws, the Hunt, Seven Sides, Ice Lance, Arcane Ray, Whirlwind).

Toughness: how much he could take before he falls. Healing: % of his life a second. Damage: to one great foe, millions a second.

| Class | Build | Toughness | Healing | Damage |
|---|---|---|---|---|
| knight | bell | 627 -> 539 | 5.5 -> 4.7 | 59 -> 62 |
| knight | champion | 1429 -> 782 | 5.5 -> 4.4 | 140 -> 139 |
| knight | flail | 655 -> 565 | 3.6 -> 3.3 | 76 -> 74 |
| knight | holy | 1059 -> 879 | 118.8 -> 2.6 | 196 -> 119 |
| knight | metal | 1169 -> 743 | 0.0 -> 0.0 | 93 -> 97 |
| knight | phalanx | 1099 -> 758 | 0.0 -> 0.0 | 199 -> 138 |
| hunter | eye | 450 -> 410 | 0.0 -> 0.0 | 39 -> 39 |
| hunter | knives | 438 -> 390 | 1.2 -> 1.2 | 124 -> 119 |
| hunter | laden | 306 -> 281 | 0.0 -> 0.0 | 76 -> 76 |
| hunter | strafe | 601 -> 541 | 0.0 -> 0.0 | 52 -> 52 |
| hunter | wildhunt | 366 -> 364 | 5.0 -> 4.7 | 80 -> 81 |
| monk | faces | 561 -> 499 | 6.0 -> 5.3 | 44 -> 70 |
| monk | kick | 487 -> 487 | 9.1 -> 7.3 | 48 -> 47 |
| monk | names | 450 -> 407 | 8.6 -> 4.2 | 34 -> 48 |
| monk | palm | 300 -> 300 | 4.9 -> 4.6 | 60 -> 61 |
| monk | storms | 549 -> 492 | 7.0 -> 4.5 | 28 -> 56 |
| mage | demon | 341 -> 341 | 9.8 -> 4.0 | 141 -> 107 |
| mage | ice | 561 -> 498 | 0.0 -> 0.0 | 47 -> 76 |
| mage | lightning | 389 -> 359 | 0.0 -> 0.0 | 84 -> 84 |
| mage | phoenix | 348 -> 335 | 18.9 -> 7.5 | 40 -> 45 |
| mage | ray | 561 -> 518 | 0.0 -> 0.0 | 66 -> 93 |
| mage | verdict | 387 -> 378 | 0.0 -> 0.0 | 57 -> 57 |
| druid | bite | 474 -> 427 | 4.8 -> 4.3 | 16 -> 60 |
| druid | dragon | 816 -> 623 | 5.0 -> 4.7 | 70 -> 71 |
| druid | hunt | 672 -> 582 | 5.0 -> 4.7 | 22 -> 25 |
| druid | jade | 1213 -> 905 | 5.6 -> 4.5 | 39 -> 70 |
| druid | moon | 493 -> 481 | 6.4 -> 3.7 | 45 -> 45 |
| druid | whirl | 517 -> 454 | 5.0 -> 4.7 | 36 -> 62 |

## Every set strong when it is whole (31 December 2026, later)

The user: "make it so all sets for each character can be player properly and have a high tier set so balance those and make them all be strong when full built". The crowd of the measure died of one blow in primal things,
so more damage against many did not show; it has the life of a deep rift now (`"hp": 120000`). All in primal things, two runs of 14 s, millions a second; worth = the middle of both x the root of toughness, in thousands.

| Class | Whole set | Against eight | Against one | Toughness | Worth |
|---|---|---|---|---|---|
| mage | phoenix | 147 -> 258 | 39 -> 137 | 377 | 1.5 -> 3.7 |
| druid | dragon | 192 -> 226 | 70 -> 108 | 623 | 2.9 -> 3.9 |
| monk | faces | 236 -> 310 | 71 -> 118 | 499 | 2.9 -> 4.3 |
| knight | metal | 55 -> 92 | 75 -> 258 | 743 | 1.8 -> 4.2 |
| mage | demon | 212 -> 289 | 106 -> 158 | 341 | 2.8 -> 4.0 |
| druid | moon | 111 -> 223 | 45 -> 124 | 481 | 1.5 -> 3.6 |
| monk | storms | 82 -> 114 | 58 -> 278 | 492 | 1.5 -> 3.9 |
| mage | verdict | 125 -> 210 | 58 -> 173 | 378 | 1.6 -> 3.7 |
| hunter | wildhunt | 431 -> 456 | 79 -> 115 | 362 | 3.5 -> 4.4 |
| monk | names | 200 -> 250 | 44 -> 120 | 406 | 1.9 -> 3.5 |
| knight | holy | 333 -> 296 | 120 -> 105 | 879 | 5.9 -> 5.2 |
| hunter | knives | 46 -> 105 | 135 -> 327 | 390 | 1.6 -> 3.7 |
| knight | bell | 238 -> 298 | 59 -> 94 | 537 | 2.7 -> 3.9 |
| hunter | eye | 140 -> 277 | 38 -> 126 | 410 | 1.5 -> 3.8 |
| druid | jade | 152 -> 158 | 72 -> 118 | 905 | 3.2 -> 4.1 |

And without a set, with the Dream of Morpheus, so that both ways stay side by side:

| Class | Build | Against eight | Against one | Toughness | Worth |
|---|---|---|---|---|---|
| knight | flail | 213 -> 258 | 75 -> 98 | 565 | 3.0 -> 3.8 |
| hunter | laden | 140 -> 198 | 79 -> 187 | 281 | 1.8 -> 3.2 |
| knight | phalanx | 190 -> 193 | 134 -> 134 | 758 | 4.4 -> 4.4 |
| mage | ray | 55 -> 82 | 84 -> 176 | 527 | 1.6 -> 2.8 |
| druid | bite | 37 -> 45 | 56 -> 331 | 425 | 0.9 -> 2.5 |
| hunter | strafe | 106 -> 161 | 51 -> 126 | 543 | 1.7 -> 3.3 |
| knight | champion | 173 -> 149 | 139 -> 136 | 782 | 4.3 -> 4.0 |
| druid | hunt | 57 -> 109 | 28 -> 108 | 584 | 1.0 -> 2.6 |
| mage | ice | 125 -> 137 | 79 -> 150 | 498 | 2.2 -> 3.2 |
| druid | whirl | 105 -> 122 | 63 -> 157 | 447 | 1.7 -> 2.9 |
| monk | kick | 123 -> 187 | 54 -> 104 | 486 | 1.8 -> 3.1 |
| mage | lightning | 97 -> 160 | 79 -> 167 | 359 | 1.7 -> 3.1 |
| monk | palm | 216 -> 305 | 61 -> 119 | 300 | 2.0 -> 3.3 |

- Only what the sixth piece gives was changed in the great sets (`LegendData.SETS`). The Monkey King's own numbers are the user's and stay; whole, his stacks strengthen everything besides. Holy Corpse, far above all others, a little lower.
- Without a set: one or two things of each build that belong to its spell.
- **Small sets**, worth beside the great set they go best with: bargain 4.1 (bell), bridge 3.9 (dragon), cyber 4.1 (storms), exile 4.3 (wildhunt), lioness 4.9 (dragon), lotus 3.4 (phoenix), mallet 4.2 (bell), serpent 4.1 (names), star 5.2 (phoenix), tempest 4.0 (knives). The bridge and the tempest strengthen everything while their spell is in use, the lioness with each plain blow.

A bot in each whole set, a whole keystone rift of level 130, 15 minutes on the clock (old numbers -> new ones, one run each):

| Class | Set | Seconds | Falls | Life at its lowest, % |
|---|---|---|---|---|
| druid | dragon | 227 -> 183 | 0 -> 0 | 85 -> 78 |
| druid | jade | 282 -> 218 | 0 -> 0 | 94 -> 86 |
| druid | moon | 517 -> 242 | 0 -> 0 | 35 -> 60 |
| hunter | eye | not over -> 325 | not over -> 0 | 67 -> 46 |
| hunter | knives | 228 -> 209 | 0 -> 0 | 81 -> 81 |
| hunter | wildhunt | 228 -> 196 | 0 -> 0 | 79 -> 70 |
| knight | bell | 363 -> 270 | 0 -> 0 | 28 -> 81 |
| knight | holy | 318 -> 331 | 0 -> 0 | 65 -> 37 |
| knight | metal | 269 -> 250 | 0 -> 0 | 94 -> 93 |
| mage | demon | 346 -> 277 | 0 -> 0 | 6 -> 32 |
| mage | phoenix | 413 -> 248 | 0 -> 0 | 65 -> 46 |
| mage | verdict | 585 -> 282 | 0 -> 0 | 6 -> 14 |
| monk | faces | 608 -> 407 | 0 -> 0 | 33 -> 55 |
| monk | names | 290 -> 226 | 0 -> 0 | 76 -> 65 |
| monk | storms | 445 -> 175 | 0 -> 0 | 37 -> 93 |

## Hordes (31 December 2026, evening)

The user asked for far more foes. A floor holds about 330 now (125 before). So that this changes how it feels and not how hard it is, a common one of a pack has 0.36 of
the life, 0.62 of the blow and 0.38 of the worth on the bar it had, orbs fall from 0.9 % of them instead of 2.5 %, things from 0.3 % instead of 0.8 %, Slaughter
gives Power with every 25th kill instead of every tenth, the bet of the Quick Harvest asks for 75 instead of 30, and only seven with their hands and four from afar begin
a blow at the same time; the others close in and wait their turn. Elites and guardians are as they were. Foes that come alone, are bred, raised or called by a boss keep
their full strength. Items that do something with a kill do it more often than before; that is not weighed up.

Level 130, a whole primal set, played by the bot, one rift each (measured with 0.45 of the life; seconds, and how low his life fell):

| Set | Seconds before -> now | Lowest life before -> now |
|---|---|---|
| Eye (hunter) | 325 -> 302 | 46 % -> 69 % |
| Holy (knight) | 331 -> 300 | 37 % -> 64 % |
| Verdict (mage) | 282 -> 284 | 14 % -> 75 % |
| Faces (monk) | 407 -> 393 | 55 % -> 78 % |
| Howling Moon (druid) | 242 -> 262 | 60 % -> 49 % |
| Jade (druid), with 5 to 8 followers at an elite pack instead of 8 to 12 | 218 -> 210 | 86 % -> 90 % |
| Bell (knight), the same | 270 -> 280 | 81 % -> 84 % |
| Phoenix (mage), the same | 248 -> 258 | 46 % -> 59 % |
| Storms (monk), the same | 175 -> 186 | 93 % -> 86 % |

A normal rift, first tier, nothing worn at the start (one rift each; with 0.45 of the life the mage took 482 s and the hunter 560 s, so it was lowered to 0.36):

| Class | Seconds before -> now | Lowest life before -> now | Slain |
|---|---|---|---|
| Knight | 317 -> 322 | 45 % -> 83 % | 414 -> 1210 |
| Hunter | 403 -> 346 | 36 % -> 70 % | 412 -> 1238 |
| Mage | 355 -> 450 | 67 % -> 38 % | 410 -> 1205 |

Nobody fell in any of them. One rift each: 20 % more or less says little.

## The Bow of Arawn (31 December 2026, late)

The user: "nerf the bow of arawin remove the option where the pet shoots the spells as well that is trbo broken". Every companion repeated every strike at half its
damage: the bow alone made a full Pact of the Wild Hunt 2.8 times as strong. The copying is gone; it still brings the companions back 40 % sooner, and minions strike 50 %
harder while Companion is on the bar.

The set had been measured with that bow in hand and fell far below the other great sets without it. The recommended outfit carries the Bow of Ullr now, and the sixth
piece gives Multishot 44 % instead of 17 % for each point of resource. All primal, the same measure as above:

| Wild Hunt with | Worth before | Worth now |
|---|---|---|
| Bow of Arawn | 4258 | 2526 |
| Bow of Ullr | 2063 (old sixth piece) | 3617 |

## All 28 builds, all sets, every item (31 December 2026, night)

The user: "some builds deal billions of dmg other do 100 mil", "check out all builds at lv 50 rift 100 and 150 check the times", "test the sets by themselves then with items and
with items in the altar", "check out the dmg of each class with the dream item". Everything was measured with things as they really fall, their rolled lines included: the earlier
tables used things without lines, which is why they hid how far apart the builds were.

**What was wrong**

- Sandals of Theseus took 1.6 s off every cooldown at each dash, the dash's own too: with primal lines it was always ready, a charge in every frame. Now it is "all other cooldowns".
- Rabid Bite (Loviatar x20, Amarok x8, Jormungandr x4 one upon the other) dealt 29 bn a second, the weakest primal build 1.5 bn. Symphony of Destruction 16 bn.
- The Spinneret of the Loom Mother made the whole pack copy each strike at eight times its worth: gone, as with the Bow of Arawn. It strengthens Rending Claws and the Great Hunt for each companion.
- The rift bot never dashed on purpose, so Flying Kick (the monk's dash) and the horse looked weak; it does now (tests/sim_balance.gd). Pushing Palm throws its foe out of its own reach: strong at the dummy, slow in a rift, so its things give more.
- Turrets copied Multishot with every arrow: a third of them now, each worth more. The same damage, about a third of the work for the computer.

**Damage a second** (all primal; geometric mean of a crowd and one boss, in billions): the 28 builds lay between 1.5 and 29.4, now between 1.4 and 5; only Pushing Palm has 8.6, at a dummy that stands still. In plain things (rank 0)
30 to 390 million before, 54 to 245 million now.

| | set's six alone | with the other things | with the altar |
|---|---|---|---|
| Great sets, plain, before | 0.2 - 3 M | 3 - 164 M | 30 - 367 M |
| Dream of Morpheus, plain, before | - | 1 - 15 M, with the amulet 5 - 54 M | 33 - 386 M |
| Great sets, primal, before | 6 - 80 M | 33 M - 10.2 bn | 1.0 - 9.2 bn |
| Dream of Morpheus, primal, before | - | 12 - 108 M, with the amulet 0.2 - 2.3 bn | 1.3 - 12.3 bn |
| Great sets, primal, now | | | 2.1 - 5.0 bn |
| Dream of Morpheus, primal, now | | | 1.4 - 4.5 bn (Pushing Palm 8.6) |

Small sets beside a whole great one: every one leaves room for the six pieces and multiplies the damage by 1.4 to 4.9 (two single legendaries: about 3.5).
Every one of the legendaries alone on a hero with nothing else (293 tries): half of them give x1.5 to x2.4; the Claws of Flying Kick gave x22 (now 16 and 8 instead of 26 and 32).

**Whole keystone rifts**, his own primal builds, seconds (one rift each: 20 % more or less says little). Nobody fell in the runs of now.
The Flying Kick, turret and Whirlwind builds also gained from the bot that dashes and from more time on the clock, not from their numbers alone. After the runs at 50 and 100
seven numbers were still raised a little (Pushing Palm, the temple masters, turrets, Flying Kick's knives, the Drowned pair).

| Class | Build | 50 before | 50 now | 100 before | 100 now | 150 before | 150 now |
|---|---|---|---|---|---|---|---|
| knight | Holy Corpse: Fist of Heaven, Pillar of Heaven  | 135 | 118 | 176 | 146 | 606 | 366 |
| knight | Choir of the Falling Bell: Hammers of Light, S | 164 | 173 | 195 | 169 | 435 | 329 |
| knight | Symphony of Destruction: Condemn, Hammers of L | 186 | 195 | 212 | 206 | 249 | 319 |
| knight | Dream of Morpheus: Sweeping Flail, Shield Bash | 146 | 145 | 154 | 145 | 459 | 332 |
| knight | Dream of Morpheus: Punish, Shield Throw | 162 | 164 | 174 | 151 | 430 | 315 |
| knight | Dream of Morpheus: Phalanx, Sweeping Flail | 162 | 183 | 190 | 186 | 510 | 397 |
| hunter | Pact of the Wild Hunt: Companion, Multishot | 141 | 157 | 136 | 177 | 201 | 311 |
| hunter | The Knife in the Dark: Knife Throw, Fan of Kni | 197 | 228 | 216 | 218 | 270 | 292 |
| hunter | Wardens of the Iron Eye: Turret, Multishot | 120 | 117 | 157 | 149 | > 900 | 368 |
| hunter | Dream of Morpheus: Running Fire, Triple Shot | 145 | 145 | 153 | 151 | 394 | 322 |
| hunter | Dream of Morpheus: Laden Arrow, Triple Shot | 156 | 157 | 154 | 166 | 268 | 332 |
| monk | Monkey King's Grace: Roundhouse Kick, Law of t | 142 | 133 | 143 | 140 | 224 | 310 |
| monk | Circle of the Old Masters: Masters of the Temp | 193 | 206 | 216 | 192 | 722 | 473 |
| monk | Explosive Strike: Strike of Seven Sides, Thous | 188 | 148 | 173 | 152 | 234 | 283 |
| monk | Dream of Morpheus: Flying Kick, Masters of the | 245 | 135 | 649 | 143 | > 900 | 363 |
| monk | Dream of Morpheus: Pushing Palm, Ground Strike | 133 | 132 | 185 | 189 | 1055 | 515 |
| mage | Demon Sovereign: Elemental, Arcane Ray | 129 | 137 | 156 | 144 | 346 | 266 |
| mage | The Phoenix Ledger: Fireball, Thunder Strike | 169 | 142 | 185 | 160 | 377 | 280 |
| mage | The Threefold Verdict: Fireball, Ice Lance | 123 | 123 | 145 | 137 | 437 | 337 |
| mage | Dream of Morpheus: Arcane Ray, Magic Circle | 155 | 122 | 182 | 144 | 570 | 244 |
| mage | Dream of Morpheus: Ice Lance, Frost Nova | 157 | 125 | 168 | 157 | 493 | 260 |
| mage | Dream of Morpheus: Chain Lightning, Thunder St | 171 | 168 | 190 | 196 | 340 | 312 |
| druid | Weight of the Mountain Bear: Crushing Paws, Cu | 145 | 151 | 144 | 145 | 320 | 355 |
| druid | Skin of the Howling Moon: Rending Claws, Rabid | 142 | 134 | 178 | 163 | 368 | 365 |
| druid | Dragon Sovereign: Storm Call, Rolling Stone | 145 | 136 | 147 | 145 | 282 | 294 |
| druid | Dream of Morpheus: The Great Hunt, Rending Cla | 123 | 119 | 173 | 133 | 494 | 307 |
| druid | Dream of Morpheus: Rabid Bite, Rending Claws | 171 | 125 | 160 | 145 | 207 | 204 |
| druid | Dream of Morpheus: Child of the Whirlwind, Cla | 178 | 152 | 252 | 177 | 760 | 238 |

How it is measured: `tests/bench_any.gd` with job files (six pieces alone, the worn things, the altar, each item by itself), `tests/sim_balance.gd` with a copy of a save.

## Spells that are cast all the time (31 December 2026, night)

The more often a spell is cast the fainter its next one is drawn (`SkillRunner.loud`), and what others in the party cast is fainter still, throws no numbers and shakes no camera
(`Spells.voice`, `Spells.theirs`). At most 16 hammers are drawn (6 of another player's); all of them strike. Strike of Seven Sides is left as it is.

### A second round (31 December 2026, night)

The user: "buff the holly coprse too and balance them out". One rift 150 each, all primal; the other builds are as in the table above.

| Build | Rift 150 before | Now | What changed |
|---|---|---|---|
| Holy Corpse | 366 | 323 | sixth piece x15 instead of x10 on its ground, 45 % protection there instead of 35 %, more healing |
| Circle of the Old Masters | 473 | 338 | more damage for each spirit |
| Pushing Palm (Dream) | 515 | 293 | Girdle `p_zhongkui`: the palm no longer throws its foes out of reach |
| Phalanx (Dream) | 397 | 314 | more protection for each soldier, Mjolnir and Perun stronger |
| Explosive Strike | 283 | 250 | Seven Sides twice as strong (its look untouched), explosions a little weaker: guardian 38 s -> 22 s |
| Threefold Verdict | 337 | 310 | a little more for each element |
| Rabid Bite (Dream) | 204 | 236 | Loviatar 5 instead of 7 |

Small sets: Tempest had been measured without its own spell on the bar; with it, it multiplies by 4 and more, so it stays as it was. Koschei gives damage at high life too now
(the bench keeps his life low, so this part of it is checked by its text and rule only, not by numbers). At the dummy the Old Masters (8.5 bn) and Pushing Palm (9.1 bn) look far too strong; in a rift they are level.

## All great sets level at 50, 100 and 150 (1 January 2027)

The user: "all sets the big ones to be all close to balanced and equal to time and dmg to the lv50 lv100 and lv150 rifts check the monkey king set ... a build with each of the
dmg spells the kick the bell and the fist". Two rifts each (another map, other foes), all primal, mean of the two in seconds:

| Set | 50 | 100 | 150 |
|---|---|---|---|
| Holy Corpse | 127 | 158 | 313 |
| Falling Bell | 164 | 162 | 298 |
| Symphony of Destruction | 170 | 183 | 269 |
| Wild Hunt | 164 | 181 | 281 |
| Knife in the Dark | 166 | 181 | 270 |
| Iron Eye | 126 | 154 | 300 |
| Monkey King, all three spells | 132 | 134 | 224 |
| Old Masters | 193 | 187 | 313 |
| Explosive Strike | 161 | 155 | 269 |
| Demon Sovereign | 144 | 146 | 268 |
| Phoenix Ledger | 175 | 169 | 309 |
| Threefold Verdict | 152 | 153 | 308 |
| Mountain Bear | 153 | 152 | 319 |
| Howling Moon | 137 | 152 | 298 |
| Dragon Sovereign | 154 | 165 | 286 |
| Monkey King, only Roundhouse Kick | 203 | 183 | 367 |
| Monkey King, only Law of the Bell | 164 | 164 | 324 |
| Monkey King, only Five Beasts | 158 | 168 | 290 |

(Corrected later the same day: in the three single builds one altar power each was missing in the save. With it, and with Ganjiang, Muramasa, Asi, Moye and Baldr weaker for it, rift 150 takes 248, 280 and 284 s, all three together 267.)

- Before: 121 to 223 at 50, 146 to 234 at 100, 234 to 387 at 150 for the sets; the three single Monkey King builds took 421, 333 and 534 at 150, Five Beasts 311 at 50.
- At 50 and 100 everything falls at the first blow: there speed and reach count, not damage. Symphony, Knives, Old Masters, Falling Bell and Wild Hunt make him faster; Knife Throw passes through everyone; Condemn, Roundhouse Kick and Five Beasts reach further.
- Monkey King: Grace came from criticals only and filled too slowly against one foe (2 million a second in the first ten seconds, 20 after forty). With four pieces every spell gives a stack too. Roundhouse Kick no longer throws its foes out of its own reach. Turtle Pillar and The Dragon did next to no damage and do now.
- At the dummy the sets lie between 2.6 and 6.5 bn a second, Old Masters at 10.5 (its spirits must reach the foes first).
- Texts: what is said of several spells in the same words is said once (`LegendData.tier_marked`).

## Lag (1 January 2027)

The game runs on the graphics card (Vulkan, RTX 3060), at 72 pictures a second at most. Its own rules run on one processor core. The user's lag came from test rifts running beside the game: the same scene
64 to 69 pictures a second alone, 22 beside eleven of them. The tests now wait for the game (tools/_gen/guard.ps1). What the hordes cost was real too: every hammer and arrow asked
each foe exactly how far it is; `WeaponController.about` sorts out roughly first, and set pieces are counted once instead of with every picture (`RelicsData.counts`). Falling Bell at 100: 71 to 72 a second,
the slowest hundredth of its pictures 21 to 26 ms instead of 29 to 31.

## Hammers that stay, and circles under the hero (1 January 2027)

The user: "concecration to cast under the chracter magic cicle stays inder the mage ... both spells should deal dmg but also guive them a boost to the dmg", "the hamers should continue to spin around
... make them legit hammers ... with each set checkpint 2/4/6 the duration of the hammers is increased so ... with each cast a new hammer starts spinning around the user".

- Hammers of Light: every cast adds a hammer that swings out to a place of its own in one of three rows and circles the hero wherever he goes (`SkillField.round_him`, `SkillRunner.belt`). 5 s by themselves,
  7.5 / 11.3 / 16.9 s with two, four and six pieces of Falling Bell. 8 at once, two more for each further hammer a cast adds, 20 at most; then a cast renews the oldest and makes it a quarter stronger, up to double.
  Before, hammers flew outward for 1.7 s without any limit to their number, at most 16 of them drawn. Now as many strike as are seen.
- The hammer is a model of its own (`tools/kit.py lighthammer`, `OathFx.warhammer`): steel, gold and leather; The Great Hammer is larger, Burning Hammers glow from the forge, They Stay with You is blued steel, keeps close, and each of them takes 1.5 % off what strikes him.
- Consecration is laid under the knight, Magic Circle lies under the mage and goes with him. On them he deals 35 % and 40 % more damage (`might`: beside everything else, never under the cap of spell damage), and both strike about twice as hard as before.

## Symphony of Destruction lives by basic attacks (1 January 2027)

The user: "change that to a basic attack orientated build", "change all items that were connected with the dmg of those abilities to be basic attack orientated as well as the abilities ... to give bonus basic
attack dmg and add a swords for basic attacks so he looks like he is holding [a] big sword".

- The set: (2) every basic attack that hits is a note, ten at most, each 5 % attack speed; it heals 1 %, brings Wrath and takes 0.3 s off all cooldowns. (4) each note 4 % less harm and 3 % speed; every fourth hit is a power chord.
  (6) basic attacks strike three times as hard, throw nobody back and take the spell damage he wears; each note 60 % more damage; every swing, whether it hits or not, sends a riff through all before him.
- New: Ascalon (x2.4, reach +45 %) and Hrotti (x2, every fifth hit a quake): `tools/slab.py` makes the slab of iron, `Puppets.GREAT` puts it in his hand. Kanabo, the Shield of Abas and the Greaves of Telamon were for Condemn and are for basic attacks now.
- Condemn, Champion of Light, Law of Iron and Iron Skin lend basic attack damage for a while (`plain_dmg`). A legendary's "blows" multiply one another.
- Knockback was the brake again: with it a rift at 150 took 813 s, without, and with every altar power, 294 (the two altar powers missing in the first runs had their share in it).
- Chord and riff are seen as the bars of an amplifier (`OathFx.chord`, `riff`) and heard as a guitar (`Audio._guitar`).

## Every big set timed anew and made level (1 January 2027, evening)

The user: "check each set clear times and tell me which sets are bad and good and to balance all sets out to have simular clears to all rifts". Seconds for a whole keystone rift, the same rifts for everybody, mean of
one to three; all primal at 50 to 150, all plain (rank 0) at 60 and 90.

| Set | 50 | 75 | 100 | 125 | 150 | plain 60 | plain 90 |
|---|---|---|---|---|---|---|---|
| Demon Sov. (mage) | 136 | 131 | 149 | 172 | 261 | 172 | 245 |
| Iron Eye (hunter) | 132 | 125 | 154 | 167 | 289 | 152 | 243 |
| Verdict (mage) | 136 | 136 | 152 | 160 | 288 | 171 | 243 |
| Holy Corpse (knight) | 130 | 135 | 152 | 186 | 266 | 190 | 287 |
| Monkey King (monk) | 146 | 128 | 146 | 187 | 279 | 186 | 248 |
| Howling Moon (druid) | 132 | 139 | 167 | 175 | 272 | 196 | 285 |
| Dragon Sov. (druid) | 152 | 152 | 160 | 161 | 266 | 185 | 290 |
| Mountain Bear (druid) | 147 | 154 | 153 | 166 | 293 | 175 | 261 |
| Falling Bell (knight) | 148 | 145 | 161 | 165 | 302 | 154 | 227 |
| Symphony (knight) | 161 | 146 | 156 | 161 | 311 | 158 | 229 |
| Phoenix (mage) | 145 | 147 | 175 | 197 | 271 | 174 | 252 |
| Explosive Str. (monk) | 159 | 147 | 163 | 181 | 304 | 144 | 234 |
| Wild Hunt (hunter) | 171 | 144 | 177 | 169 | 283 | 152 | 240 |
| Old Masters (monk) | 169 | 157 | 165 | 179 | 303 | 154 | 204 |
| Knife in Dark (hunter) | 174 | 162 | 180 | 184 | 260 | 205 | 292 |

- Before: 126 to 183 at 50, 137 to 197 at 100, 258 to 416 at 150; plain 162 to 226 at 60, 224 to 351 at 90. Worst was Falling Bell: its build wore one ring of Symphony, which the Ring of Proteus made two pieces of, and the
  old two-piece bonus had doubled its damage.
- Stronger: Falling Bell, Mountain Bear, Dragon Sovereign, Iron Eye, Verdict, Howling Moon, Phoenix. Weaker: Explosive Strike, Monkey King, Old Masters, Holy Corpse. Faster or farther: Knife in the Dark, Old Masters, Symphony,
  Explosive Strike; Fan of Knives and Thousand Punches reach farther for everybody.
- One rift plays out 10 to 20 % quicker or slower than another: differences below that mean nothing.
- Who and what there is: docs/ENEMIES.md, docs/MAPS.md, docs/BOSSES.md (`tools/world_lists.gd`).

## Six new places (1 January 2027)

Each floor alone at rift 100, two builds, four to six maps of each form (seconds):

| Place | Maze | Open |
|---|---|---|
| The Wreckers' Shore | 36 | 44 |
| The Weeping Mire | 69 (three maps only) | 55 |
| The Black Caldera | 50 | 48 |
| The Field of the Last War | 56 | 58 |
| The Thousand Steps | 57 | 60 |
| The Clockwork Deep | 45 | 60 |
| For comparison: The Eternal Forge / The Plague Quarter / The Bone Dunes | 37 / - / 51 | 43 / 50 / 47 |

Seven builds, each of a big set, through whole rifts with the new places, guardians and elite powers: from 91 % to 109 % of the average at rifts 50, 100 and 150 (Symphony fell once in one of its two rifts at 150 and still closed it, 383 s).
Every one of the 250 great moves of the 50 guardians strikes one who stands still and can be avoided by one who reads it (`tests/test_bosses.gd`).
