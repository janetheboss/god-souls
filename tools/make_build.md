# A build for others

1. `python tools/make_build.py stage <folder>` makes `<folder>/game`: only what the game needs, the bodies' textures packed smaller.
2. Copy **`seal.txt`** into it, and name Godot's Windows release template in its `export_presets.cfg` (`custom_template/release`) if none is installed.
3. `godot --headless --path <folder>/game --import`, then `--export-release Windows <exe>`.
4. Lay `steam/` (the GodotSteam release library, `steam_api64.dll`, its `.gdextension` and license) and `How to play.txt` beside the exe, and zip the folder.

`seal.txt` holds the key the saves are signed with (`scripts/core/seal.gd`). It is not in the repository. Without it the build works, but cannot read the saves of the real
game. Keep a copy of it somewhere safe: if it is lost, no later build can open the saves players have.
