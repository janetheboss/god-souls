# Third-party repositories

Cloned read-only (shallow) into `third_party/` (git-ignored, `.gdignore`d). Nothing from them was installed or executed.

| Repo | Type | Status |
|---|---|---|
| gamestack, claude-code-game-development, gd-skills, awesome-gamedev-agent-skills, gamedev-agent-skills | Markdown skill packs | Cloned; read as reference. Not registered as plugins/skills in Claude's config. |
| godot-visual-effects, godot-4-procedural-generation, awesome-godot | Godot examples / link list | Cloned; read as reference (the game already has dash trails, slash/ring/burst FX and procedural room planning). |
| rtk, cpr-compress-preserve-resume, glade-mcp, aseprite-mcp, pixelfx, agent-sprite-forge | Installable tools (binaries, hooks, MCP servers, plugins) | Cloned for reading only. **Not installed or run**: they execute third-party code and/or change Claude's own hooks/MCP/plugin config, and agent-sprite-forge also needs image-generation API keys or sign-ins. |

## To install them yourself (in your own terminal)
- cpr: `claude plugin marketplace add EliaAlberti/cpr-compress-preserve-resume` then `claude plugin install cpr@cpr`
- agent-sprite-forge: `claude plugin marketplace add 0x0funky/agent-sprite-forge --sparse .claude-plugin skills` then `claude plugin install agent-sprite-forge@agent-sprite-forge` (needs your own image-gen key/CLI sign-in)
- aseprite-mcp: needs Aseprite installed; see `third_party/aseprite-mcp/README.md` (`uvx --from git+https://github.com/MalloyTheDev/aseprite-mcp@v0.11.0 aseprite-mcp`)
- pixelfx: `npm i -g @patchgg/cli`
- rtk: see `third_party/rtk/INSTALL.md`
- glade-mcp: see `third_party/glade-mcp/README.md` (Godot bridge + MCP server)
Review each README first; tell me when one is installed and I will use it.

## Installed (project skills)
21 markdown-only skills from `gamedev-agent-skills` were copied into `.claude/skills/` (godot-* x15, roguelike, procedural-gen, shader-programming, game-feel, level-design, game-ui-ux). Their bundled scripts (`create-game-assets`) were NOT installed. aseprite-mcp: your `claude mcp add` failed because PowerShell swallowed `--`; retry with `claude mcp add aseprite --env "ASEPRITE_MCP_WORKSPACE=D:/Demon's Wager/art" --% -- uv --directory "D:/Demon's Wager/third_party/aseprite-mcp" run aseprite-mcp`.

## In the game
- GodotSteam 4.24 (GDExtension, MIT, `addons/godotsteam/license.md`), from https://codeberg.org/godotsteam/godotsteam/releases/tag/v4.24-gde, only its Windows 64-bit files; with it Valve's `steam_api64.dll` (Steamworks SDK 1.65).
