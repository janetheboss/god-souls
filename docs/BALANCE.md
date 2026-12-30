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
