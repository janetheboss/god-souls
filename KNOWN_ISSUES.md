# Known Issues / Limitations
- All art is code-drawn placeholder (circles/rects). No concept board is used at runtime. No real audio: Sfx.play() hooks only.
- Weapon "forms" (8/weapon) are names + tier tint driven by weapon upgrades taken; no unique models. Sword/spear/hammer/bow/daggers form names are placeholders (only gun/claws/whip names come from the boards).
- Daggers have no true backstab, only a strong dash attack. Boss differences are pattern mix, stats and colors, not unique animations/mechanics.
- Floor hazards are static rects (no periodic vents/lightning). Projectiles ignore obstacles (only room bounds stop them).
- Floor 2-5 props are simple shapes; fog/lighting is a tint + particles only.
- Balance is untuned; no controller support; settings only has volume.
- Only part of the art boards was inspected visually (Floor_1 terrain board and one weapon overview).
- tests/test_run.gd takes ~2.5 minutes.
