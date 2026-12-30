# A build for others

1. Copy `project.godot`, `export_presets.cfg`, `icon.*`, `scripts`, `scenes`, `art`, `addons` and **`seal.txt`** into the build folder.
2. Export "Windows" from there.

`seal.txt` holds the key the saves are signed with (`scripts/core/seal.gd`). It is not in the repository. Without it the build works, but cannot read the saves of the real
game. Keep a copy of it somewhere safe: if it is lost, no later build can open the saves players have.
