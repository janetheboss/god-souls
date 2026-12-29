# Together over Steam

The user's rules (30 December 2026), binding:

1. Tested through Spacewar (Steam's app 480).
2. In Esc a menu to invite Steam friends from inside the game; they join inside the game. Only if both have the same version of it.
3. Inviting and joining only in the town, never inside a rift.
4. In Esc another menu with the players' pictures and names. Right click on one: look at his armour and his abilities, or begin a trade. Either offers things out of his own chest.
5. What falls in a rift falls for each player by himself: each gets something, for his class or a legendary for everyone. In every kind of rift.
6. The owner of the party (who invited first) chooses the rift, or opens the keystone rift. Each player must have a keystone for it; who has none cannot go in.
7. Opening it takes all of them into the rift at once.
8. Anyone may leave at any time and come back through a portal to the exact spot he left. The rift keeps its progress, and a keystone rift its clock.
9. In a keystone rift nobody can change things or anything else about his character.
10. To close a rift before its end all in it must vote for it: "Abandon the rift" in Esc, for both kinds of rift.

Up to four players (the user's earlier wish).

## How it is built

- `Link` carries bytes: `SteamLink` (lobby for friends, messages straight from one to the other; GodotSteam 4.24, MIT, `addons/godotsteam`, loaded only when the party page is opened) and
  `WireLink` (by address: tests). `Party` knows who is there, their names and cards (a small save, cleaned by `SaveService.validate`), and compares versions: `PROTO` and every number of the rules.
- `OpenRift` is the rift that is open: opening, keystones, going in and out, the vote, the seal of a keystone rift. It is there for one player alone as well: whoever leaves a rift finds a portal beside the gate.
- `RiftNet`: each machine plays its own hero. One of them, the head, looks after the foes; the others have mirrors of them. A blow on a mirror goes to the head; what foes throw is born everywhere and
  strikes each player's own hero there. Other heroes are shown where they say they are, and do their spells again for show. If the head goes, the lowest number of those left takes over.
- `Trade`: done only when both have agreed to exactly the same table; any change takes back both agreements.
- Tests: `tests/test_net.gd` (two programs, one rift) and `tests/test_net.gd -- town` (two whole games by the rules above).

## Decided by Claude, open to change

- The clock stands while nobody is inside, and runs while anybody is.
- A friend's deeper keystone rift counts on the scoreboard, but opens no level one has not come to.
- Who has no keystone stays in the town; the others may go in, and he need not vote.
- The Burning Tree answers each player by himself.
- Everything counts for all when a guardian falls, but only for those inside.

## Not there yet

- The others are not seen walking about in the town.
- Raise `Party.PROTO` whenever what is sent changes.
- Cheating is not prevented: everybody's own machine says how hard he strikes.
