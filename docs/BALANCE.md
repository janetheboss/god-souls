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

- **The dungeon** gives its elites and bosses so many seconds of what he dealt to the last ones (`RiftData.LASTS`; `RunController._measure`; the save keeps it for
  each class). One blow counts for no more than the foe's whole life, and what the game itself ends counts for nothing (`Health.NO_BLOW`). Its blows grow with his
  toughness (`answers`), up to eightfold. Does he come back in other things, what is known of him is weighed by what he wears now (`RiftData.known`), and a foe made
  for a far stronger hero is brought down to what he can do while they fight (`RunController._relent`).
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

