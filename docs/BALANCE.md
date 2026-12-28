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

## Without a set: the Dream of Morpheus (28 December 2026)

Thirteen outfits of eleven legendaries (`tests/outfits.json`), the Dream and two more powers at the altar, against each great set with six pieces, five other legendaries and
three powers. `tests/bench_any.gd`, level 50, 14 s a fight, half of all enhancements on both sides; damage to a crowd and to one foe taken together, in seconds of the class's own plain blows.

| Class | Without a set | Its great sets | Without a set, ancient | Sets, ancient | Without a set, primal | Sets, primal |
|---|---|---|---|---|---|---|
| Knight | Phalanx 13,100, Flail and Bash 6,800, Champion 6,200 | 2,600-8,700 | 13,200-27,400 | 3,100-11,900 | 29,200-64,700 | 4,000-17,300 |
| Hunter | Laden Arrow 9,800, Running Fire 7,200 | 11,600-16,200 | 17,600-19,600 | 15,100-24,500 | 43,600-55,200 | 16,100-38,300 |
| Monk | Flying Kick 12,400, Pushing Palm 4,900 | 6,500-10,400 | 9,900-26,400 | 12,100-21,100 | 20,000-36,500 | 18,700-21,600 |
| Mage | Lightning 19,000, Ice 18,500, Arcane Ray 16,000 | 6,600-8,000 | 37,200-41,000 | 8,300-12,400 | 81,800-96,000 | 10,800-15,900 |
| Druid | Great Hunt 11,400, Rabid Bite 10,000, Whirlwind 9,500 | 2,900-13,000 | 19,900-24,200 | 3,200-17,600 | 34,200-56,000 | 3,700-24,200 |

- The bot takes the first enhancement of every spell here, and that is a poor one for Holy Corpse, Dragon Sovereign and the Pushing Palm. With other spells and enhancements
  `tests/bench_sets.gd` finds Holy Corpse and Dragon Sovereign level with the others (9,700-11,500).
- That the Dream runs away with ancient and primal items is the user's own rule.
- **The mage without a set is about twice as strong as his sets.** With only the legendaries that were there before he stood at 10,700-15,000 already, so the new ones were kept
  small; to bring him down his old staves, or to bring his sets up, would be a change of its own.
