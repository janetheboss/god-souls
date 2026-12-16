# Project Status — Demon's Wager

Engine: Godot 4.7 (typed GDScript). Run: `godot --path .` (main scene `scenes/main.tscn`).
Tests (all pass, 88+ checks):
- `godot --headless --path . --script res://tests/test_weapons.gd`
- `godot --headless --path . --script res://tests/test_run.gd`  (~2.5 min: full 25-room run, bosses, enemies, save, UI)

## Done (all phases, placeholder art)
1. Player: accelerated movement, i-frame dash + trail, health, death, pause, HUD.
2. Eight weapons (sword, spear, hammer, bow, gun, daggers, claws, whip), each: basic, special, dash attack, windup/recovery, hit VFX/SFX hooks. Data in `scripts/data/weapons_data.gd`.
3. Upgrades: 11 universal + 4 per weapon, rarity 50/25/15/10 (normalized in `RewardRoller`), stack + stat caps, reward UI.
4. Hub (run gate, weapon altar with unlock costs, Wager Tree permanent upgrades, 2 NPC dialogues, practice dummy), versioned/validated save, run-only vs permanent split.
5. 5 floors x 5 rooms from `RoomPlanner` (slot 5 = boss), 6 obstacle templates, hazards, floor palettes/props/particles.
6. 20 enemies (3 normal + 1 elite per floor, 4 behaviors, telegraphed), 5 bosses with 2–3 phases.
7. Debug menu (F1): jump floor/room, spawn enemy, grant upgrade, kill all, god mode, +shards, reset save (2-click confirm).

## Verification honesty
Automated: full headless run through all 25 rooms to victory, boss gate, death/victory banking, every enemy and boss.
NOT done: extended human playtesting; balance is untuned.

## Launching
Desktop shortcut "Demon's Wager" runs `Godot_v4.7.2-stable_win64.exe --path "D:\Demon's Wager"` (needs the WinGet Godot install; no export templates, so no standalone .exe).
Animations (code-drawn placeholders): player idle/run/dash/death, per-weapon swing/thrust/slam/recoil, enemy pop-in/bob/wind-up/charge/death burst, boss aura, hit sparks, hub pulses and NPC bob.
