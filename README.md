<p align="center"><img src="docs/readme/icon.png" width="120" alt=""></p>
<h1 align="center">Demon's Wager</h1>
<p align="center">A fast dark-fantasy action RPG. Go into a rift, fill the bar, kill its guardian, wear what falls, go deeper.<br>Alone, or with up to three friends over Steam.</p>

<p align="center"><b><a href="https://github.com/janetheboss/god-souls/releases/latest/download/DemonsWager-Windows.zip">Download version 1.1 for Windows</a></b> (31 December 2026, about 1 GB, 64-bit)<br><a href="https://github.com/janetheboss/god-souls/releases/latest">What is new in it</a></p>

![The title screen](docs/readme/title.jpg)

## Play

1. Download the zip and unpack it.
2. Open the folder and double click **Demon's Wager.exe**. Keep all files of the folder together.
3. If Windows says it protected your PC, press *More info*, then *Run anyway*. The game is not signed.

There is nothing to install. To update, download it again and replace the folder with the new one: your progress lies elsewhere, in `%APPDATA%\Godot\app_userdata\Demon's Wager`, and progress from the version of 30 December goes on in this one.

You need Windows 10 or 11 (64-bit), a graphics card that knows Vulkan, and about 1.1 GB of space.

## Play together over Steam

Up to four, each with their own hero, chest and drops.

1. Everybody starts Steam, signs in, then starts the game. All of you need **the same version** (now 1.1).
2. In the town, press **Esc**, then **Party**. Your friends must open that page once too, or no invitation reaches them.
3. Press **Invite** beside a friend. They press **Join** on the same page.
4. Whoever invited first opens the rift, and all of you are in it at once.

Steam shows you as playing *Spacewar*. That is Valve's test game: this one borrows its number until it has its own.

![Three heroes in one rift](docs/readme/together.jpg)

- **Drops:** when something falls, it falls for each of you, for your own class or for everyone.
- **Keystone rifts:** each player pays a keystone. Without one you stay in the town.
- **Leaving:** go back to the town whenever you like. A portal beside the gate leads back to the spot where you stood.
- **Abandoning a rift:** Esc, *Abandon the rift*. It closes when all of you want it.
- **Looking and trading:** right click a player on the Party page. You trade out of your chests, in the town.

## Controls

| | Mouse and keyboard | Xbox | PlayStation |
|---|---|---|---|
| Walk | right button, or arrows | left stick | left stick |
| Strike | left button | RT | R2 |
| Spells | Q W E R | X Y B RB | Square Triangle Circle R1 |
| Potion | D | LB | L1 |
| Your class's dash | Space | A | Cross |
| Sprint | Space, then keep moving | A, then keep moving | Cross, then keep moving |
| Use, pick up | G, or click it | LT | L2 |
| Inventory | I | View | Create |
| Spells page | S | in the inventory | in the inventory |
| The whole map, in a rift | M | D-pad left | D-pad left |
| Menu | Esc | Menu | Options |
| Strike without walking up | Shift | | |

## How it works

**You begin with nothing:** an empty chest, no powers, no enhancements. All of it is won.

**The rift.** Up to five floors out of 14 places, two or three of them open country and the rest mazes. Slay whatever comes, and the bar at the top fills; once it is full, one of 38 guardians comes for you. You can go back to earlier floors, and they are as you left them.
- **Normal rifts** come in ten strengths, from Candle to The Demon's Own. They bring shards, things and keystones.
- **Keystone rifts** cost a keystone and have 150 levels, each against a 15-minute clock. Beat one in time and the next opens. Only the guardian drops things. The scoreboard keeps your best times, on your own computer.
- **On the way:** the Burning Tree offers a thing or a blessing; there are cursed chests, hidden rooms and creatures that carry treasure; and the demon at his table bets with you.

**The map.** It goes along with you in the corner, with signs for the ways, the tree, elites, the guardian and what you have found. Press M (D-pad left) for the whole floor.

**Your class.** Knight, Demon Hunter, Monk, Mage or Druid. You choose four of its spells, and Space is its own way to move: a war horse, a back flip, a flying kick, a teleport, a trampling bear. Of all 67 spells each has four enhancements, and each makes something else of it. Icons over the skill bar show how many turrets and companions stand out of how many you can have, and how long each spell still makes you stronger.

**Two weapons.** The left hand's is the one you see and strike with; the powers of both count.

| Class | Weapons |
|---|---|
| Knight | sword, hammer, shield |
| Demon Hunter | bow, crossbow, knife |
| Monk | claws, daggers, sword |
| Mage | staff, orb, spell book |
| Druid | trident, staff, claws |

**Things.** 293 legendaries, each with a power of its own, and 35 sets. A great set has eight pieces, any six of them are the whole of it, and it leaves room for a small one. Without a set, the Dream of Morpheus makes every legendary count more. Any thing can be ancient or primal, with more and stronger stats; a higher rift makes that likelier. Things have no level.

**The town.**
- **The Chest** holds everything you find. The Wardrobe in it keeps whole builds, and there you take apart what you do not need, for shards.
- **The Altar of Powers** unlocks what a legendary does, for good. Any three go with you, on top of what you wear. It also turns one thing into another.
- **The Wager Table** rerolls any stat of a thing.
- **Paragon** goes on without an end, and **the Veteran** shows the best builds of every class.

**Staying alive.** Armor and other protection multiply, but at least 28% of every blow reaches you. What your hits and kills heal has a limit too: 4.5% of your life a second. Potions, blood orbs and healing spells come on top.

| | |
|---|---|
| ![Turrets, companions and the icons over the bar](docs/readme/hunter.jpg) | ![The whole map of a floor](docs/readme/map.jpg) |
| ![The town](docs/readme/town.jpg) | ![The Rift Gate](docs/readme/gate.jpg) |
| ![The Storm Archon](docs/readme/storm_archon.jpg) | ![Trading](docs/readme/trade.jpg) |

All of it in lists: [spells](docs/SPELLS.md), [sets](docs/SETS.md), [legendaries](docs/LEGENDARIES.md).

## If something is wrong

- **"Start Steam first, then try again":** Steam is closed or not signed in.
- **"Different versions of the game":** download the newest one, all of you.
- **No invitation arrives:** your friend has to open Esc, Party once, in the town.
- **It does not start:** update your graphics driver, and check that `Demon's Wager.pck` lies beside the exe.

## Work on it

The game is made with [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/). Clone the repository, open `project.godot`, let it import, press F5.

```
godot --headless --path . --import                      # after cloning, once
godot --headless --fixed-fps 60 --path . -s tests/test_run.gd    # one of the tests
godot --headless --path . -s tests/test_net.gd -- town  # two games playing together on one computer
python tools/make_build.py stage D:/dw_build            # a clean copy with only what the game needs, to be exported
```

How it is built: [architecture](TECHNICAL_ARCHITECTURE.md), [playing together](docs/COOP_PLAN.md), [balance](docs/BALANCE.md), [plan](IMPLEMENTATION_PLAN.md).

## Made with

- [Godot Engine](https://godotengine.org) (MIT)
- [GodotSteam](https://godotsteam.com) (MIT) and Valve's Steamworks
- Scanned stone, bark and props from [Poly Haven](https://polyhaven.com) (CC0): [list](docs/CREDITS_SCANS.md)
- The typeface [Cinzel](art/fonts/Cinzel_OFL.txt) (SIL Open Font License)
