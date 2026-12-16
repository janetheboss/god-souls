# Technical Architecture
- Coordinate model: 2D top-down, gameplay plane = screen x/y; look inspired by the isometric concept art but no depth axis. Aim = mouse.
- scripts/core: Health component, InputSetup (input map registered in code). scripts/player: Player + PlayerStats resource (tunables).
- scripts/enemies, scripts/ui, scripts/rooms: sandbox pieces. Damage contract: nodes in group "damageable" implement take_hit(amount, from)->bool.
- Placeholders are drawn in code (_draw) so production art can replace them later.
- Planned: data/ Resources for weapons, upgrades, enemies, floors, rooms; save service with versioned JSON.
