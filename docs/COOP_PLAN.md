# Four in one rift

The user (30 December 2026): "can we make it multiplayer so that up to 4 people can enter a dungeon". The scoreboard's online connection waits until this is done.

## In two steps
1. **On one screen**, as Diablo 3 does it on consoles: up to four heroes, each with a controller, one of them with mouse and keyboard if they like. Everything a rift needs for several heroes
   (whom a foe turns to, the camera, falls, loot, the display) is made and tested here.
2. **Over the network.** One computer holds the rift; the others send what they press (`Pilot`) and see what happens. Needs step 1 as it is.

## Rules of step 1
- In the town whoever presses Menu (or Enter) on a controller that nobody holds joins, as a class nobody plays yet. D-pad right: the next free class. View held in the town: leaves.
- One save for all: chest, shards, keystones, Paragon. Each class wears what it wears, so no class is there twice.
- `Pilot`: what one player presses. Alone it is every device at once, as ever.
- `RunController.party`: [{p: Player, rs: RunState}]; the first is he who opened the rift. `Room.heroes`: all of them. A foe turns to the nearest who stands.
- Life of foes: half again for each hero more (Diablo 3's measure). Things: each hero has drops of his own class.
- The camera holds all of them; who would be left outside is brought along. Any of them may take the way down: all go.
- Who falls rises by himself, as alone; every fall costs the clock its toll.
- Scoreboard: rifts closed together stand on a page of their own.
- Inventory and altar open for whoever pressed; the game stands still meanwhile for all.
