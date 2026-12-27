class_name BossesData
extends RefCounted
## Bosses. phases: list sorted by descending "below" (health fraction at which the phase starts).
## Patterns: radial{n,speed,dmg} volley{n,spread,speed,dmg} zones{count,radius,delay,dmg,mode:random|player|ring}
## charge{dmg} summon{id,n} wave{n,gap,speed,dmg} slam{dmg,radius,reach,n,speed,ring_dmg,repeat}: a ground strike `reach` ahead
## that throws a ring of n shots from where it lands. Any other "t" is a signature (BossMoves.MOVES): three moves each boss has alone.
## Any pattern may set wind (wind-up seconds) and label (its warning name). Each boss mixes these differently and has its own cadence.

const BOSSES: Dictionary = {
	# a towering gaoler: padlock helm, portcullis shield with the gate's seal, a giant key for a maul (tools/paint_gate_warden.py).
	# Below half health the seal breaks: double slams, chain rings and thralls through the open gate.
	"gate_warden": {"name": "Warden of the Sealed Gate", "hp": 5220.0, "speed": 55.0, "radius": 38.0, "color": Color(0.95, 0.42, 0.12), "reward": 60,
		"phases": [
			{"below": 1.0, "cadence": 2.2, "patterns": [
				{"t": "cell"}, {"t": "thrown_key"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 10, "speed": 200.0, "ring_dmg": 11.0, "wind": 0.75, "label": "GATE SLAM", "art": "seal"},
				{"t": "charge", "dmg": 18.0, "label": "SHIELD BASH"},
				{"t": "wave", "n": 14, "gap": 3, "speed": 190.0, "dmg": 13.0, "label": "PORTCULLIS - FIND THE GAP", "art": "bar"},
				{"t": "radial", "n": 10, "speed": 210.0, "dmg": 12.0, "label": "SEAL BURST", "art": "seal"}]},
			{"below": 0.5, "cadence": 1.6, "patterns": [
				{"t": "cell"}, {"t": "roll_call"}, {"t": "thrown_key"}, {"t": "slam", "dmg": 24.0, "radius": 100.0, "reach": 125.0, "n": 14, "speed": 230.0, "ring_dmg": 12.0, "wind": 0.65, "repeat": 2, "label": "GATE SLAM", "art": "seal"},
				{"t": "zones", "count": 6, "radius": 80.0, "delay": 0.9, "dmg": 18.0, "mode": "ring", "label": "CHAINS", "art": "chain"},
				{"t": "charge", "dmg": 22.0, "label": "SHIELD BASH"},
				{"t": "summon", "id": "ash_thrall", "n": 2, "label": "THE GATE OPENS"},
				{"t": "wave", "n": 16, "gap": 2, "speed": 230.0, "dmg": 14.0, "label": "PORTCULLIS - FIND THE GAP", "art": "bar"},
				{"t": "radial", "n": 14, "speed": 230.0, "dmg": 12.0, "label": "SEAL BURST", "art": "seal"}]}]},
	"forge_titan": {"name": "The Forge Titan", "hp": 6300.0, "speed": 45.0, "radius": 42.0, "color": Color(1.0, 0.4, 0.15), "reward": 80,
		"phases": [
			{"below": 1.0, "cadence": 2.0, "patterns": [{"t": "three_blows"}, {"t": "anvil"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 320.0, "dmg": 12.0}, {"t": "wave", "n": 14, "gap": 3, "speed": 200.0, "dmg": 14.0}, {"t": "zones", "count": 3, "radius": 90.0, "delay": 1.0, "dmg": 20.0, "mode": "player"}]},
			{"below": 0.5, "cadence": 1.5, "patterns": [{"t": "three_blows"}, {"t": "slag_rivers"}, {"t": "anvil"}, {"t": "volley", "n": 7, "spread": 70.0, "speed": 360.0, "dmg": 12.0}, {"t": "wave", "n": 16, "gap": 2, "speed": 260.0, "dmg": 15.0}, {"t": "summon", "id": "forge_cultist", "n": 3}, {"t": "zones", "count": 6, "radius": 85.0, "delay": 0.9, "dmg": 22.0, "mode": "ring"}]}]},
	"heart_tree": {"name": "The Heart-Tree", "hp": 10440.0, "speed": 0.0, "radius": 46.0, "color": Color(0.35, 0.75, 0.3), "reward": 100,
		"phases": [
			{"below": 1.0, "cadence": 2.2, "patterns": [{"t": "root_rows"}, {"t": "stranglehold"}, {"t": "radial", "n": 10, "speed": 170.0, "dmg": 12.0}, {"t": "summon", "id": "root_stalker", "n": 2}, {"t": "zones", "count": 4, "radius": 95.0, "delay": 1.1, "dmg": 17.0, "mode": "random"}]},
			{"below": 0.5, "cadence": 1.6, "patterns": [{"t": "root_rows"}, {"t": "heartbeat"}, {"t": "stranglehold"}, {"t": "radial", "n": 16, "speed": 200.0, "dmg": 12.0}, {"t": "summon", "id": "thorn_crawler", "n": 3}, {"t": "zones", "count": 6, "radius": 90.0, "delay": 1.0, "dmg": 19.0, "mode": "ring"}, {"t": "volley", "n": 5, "spread": 40.0, "speed": 330.0, "dmg": 14.0}]}]},
	"storm_archon": {"name": "The Storm Archon", "hp": 15300.0, "speed": 70.0, "radius": 36.0, "color": Color(0.5, 0.7, 1.0), "reward": 120,
		"phases": [
			{"below": 1.0, "cadence": 1.8, "patterns": [{"t": "pylons"}, {"t": "storm_front"}, {"t": "zones", "count": 5, "radius": 60.0, "delay": 0.7, "dmg": 21.5, "mode": "player"}, {"t": "volley", "n": 3, "spread": 20.0, "speed": 420.0, "dmg": 12.5}, {"t": "charge", "dmg": 21.5}]},
			{"below": 0.5, "cadence": 1.2, "patterns": [{"t": "pylons"}, {"t": "thunder_dive"}, {"t": "storm_front"}, {"t": "zones", "count": 8, "radius": 60.0, "delay": 0.6, "dmg": 23.5, "mode": "random"}, {"t": "volley", "n": 5, "spread": 30.0, "speed": 460.0, "dmg": 13.5}, {"t": "charge", "dmg": 25.0}, {"t": "summon", "id": "storm_wisp", "n": 2}]}]},
	"god_king": {"name": "The God-King of the Blackened Throne", "hp": 28800.0, "speed": 60.0, "radius": 44.0, "color": Color(0.85, 0.15, 0.25), "reward": 200,
		"phases": [
			{"below": 1.0, "cadence": 1.9, "patterns": [{"t": "decree"}, {"t": "kneel"}, {"t": "volley", "n": 5, "spread": 45.0, "speed": 360.0, "dmg": 12.5}, {"t": "radial", "n": 10, "speed": 250.0, "dmg": 11.5}, {"t": "charge", "dmg": 23.5}]},
			{"below": 0.66, "cadence": 1.5, "patterns": [{"t": "decree"}, {"t": "crown_of_thorns"}, {"t": "kneel"}, {"t": "wave", "n": 16, "gap": 3, "speed": 280.0, "dmg": 14.5}, {"t": "zones", "count": 6, "radius": 85.0, "delay": 0.9, "dmg": 21.5, "mode": "ring"}, {"t": "summon", "id": "throne_guard", "n": 2}]},
			{"below": 0.33, "cadence": 1.0, "patterns": [{"t": "decree"}, {"t": "crown_of_thorns"}, {"t": "kneel"}, {"t": "radial", "n": 16, "speed": 300.0, "dmg": 12.5}, {"t": "zones", "count": 8, "radius": 80.0, "delay": 0.7, "dmg": 23.5, "mode": "random"}, {"t": "charge", "dmg": 27.0}, {"t": "volley", "n": 9, "spread": 80.0, "speed": 400.0, "dmg": 12.5}, {"t": "summon", "id": "shade_stalker", "n": 2}]}]},
	# --- sixteen more. tall: height on screen, px
	"cinder_widow": {"name": "The Cinder Widow", "hp": 6000.0, "speed": 85.0, "radius": 44.0, "color": Color(1.0, 0.45, 0.15), "reward": 90, "tall": 215.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "burning_web"}, {"t": "volley", "n": 3, "spread": 24.0, "speed": 330.0, "dmg": 12.0}, {"t": "ember_sacs"}, {"t": "zones", "count": 3, "radius": 70.0, "delay": 0.9, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "burning_web"}, {"t": "volley", "n": 5, "spread": 40.0, "speed": 360.0, "dmg": 12.0}, {"t": "pounce"}, {"t": "radial", "n": 12, "speed": 240.0, "dmg": 11.0}, {"t": "ember_sacs"}, {"t": "summon", "id": "spawnling", "n": 2}]}]},
	"pyre_saint": {"name": "The Pyre Saint", "hp": 6000.0, "speed": 50.0, "radius": 34.0, "color": Color(1.0, 0.55, 0.15), "reward": 90, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "wheel_of_stakes"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 300.0, "dmg": 12.0}, {"t": "penance"}, {"t": "radial", "n": 10, "speed": 220.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "wheel_of_stakes"}, {"t": "radial", "n": 14, "speed": 240.0, "dmg": 12.0}, {"t": "immolation"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 340.0, "dmg": 12.0}, {"t": "penance"}, {"t": "summon", "id": "cinder_archer", "n": 2}]}]},
	"bellows_drake": {"name": "The Bellows Drake", "hp": 6000.0, "speed": 60.0, "radius": 48.0, "color": Color(1.0, 0.42, 0.12), "reward": 100, "tall": 240.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "inhale"}, {"t": "charge", "dmg": 20.0, "label": "THE DRAKE CHARGES"}, {"t": "magma_balls"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 320.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "inhale"}, {"t": "charge", "dmg": 24.0, "label": "THE DRAKE CHARGES"}, {"t": "vents"}, {"t": "zones", "count": 5, "radius": 80.0, "delay": 0.9, "dmg": 19.0, "mode": "ring"}, {"t": "magma_balls"}, {"t": "volley", "n": 7, "spread": 70.0, "speed": 360.0, "dmg": 12.0}]}]},
	"brass_magistrate": {"name": "The Brass Magistrate", "hp": 6000.0, "speed": 45.0, "radius": 36.0, "color": Color(0.95, 0.75, 0.35), "reward": 100, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "scales"}, {"t": "volley", "n": 3, "spread": 16.0, "speed": 400.0, "dmg": 13.0}, {"t": "cogs"}, {"t": "radial", "n": 12, "speed": 200.0, "dmg": 11.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "scales"}, {"t": "volley", "n": 5, "spread": 30.0, "speed": 420.0, "dmg": 13.0}, {"t": "clock_hands"}, {"t": "zones", "count": 4, "radius": 75.0, "delay": 0.8, "dmg": 18.0, "mode": "player"}, {"t": "cogs"}, {"t": "radial", "n": 16, "speed": 230.0, "dmg": 11.0}]}]},
	"antlered_hunger": {"name": "The Antlered Hunger", "hp": 6000.0, "speed": 90.0, "radius": 38.0, "color": Color(0.8, 0.85, 0.65), "reward": 110, "tall": 280.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "ricochet"}, {"t": "charge", "dmg": 20.0, "label": "IT LUNGES"}, {"t": "bone_bloom"}, {"t": "zones", "count": 3, "radius": 75.0, "delay": 0.9, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "ricochet"}, {"t": "charge", "dmg": 24.0, "label": "IT LUNGES"}, {"t": "dark_hunt"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 340.0, "dmg": 12.0}, {"t": "bone_bloom"}, {"t": "summon", "id": "root_stalker", "n": 2}]}]},
	"rot_matron": {"name": "The Rot Matron", "hp": 6000.0, "speed": 40.0, "radius": 50.0, "color": Color(0.6, 0.9, 0.25), "reward": 110, "tall": 235.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "tongue"}, {"t": "volley", "n": 5, "spread": 70.0, "speed": 260.0, "dmg": 12.0}, {"t": "hop_quake"}, {"t": "summon", "id": "spore_shaman", "n": 1}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "tongue"}, {"t": "radial", "n": 14, "speed": 210.0, "dmg": 12.0}, {"t": "spore_clouds"}, {"t": "volley", "n": 7, "spread": 90.0, "speed": 290.0, "dmg": 12.0}, {"t": "hop_quake"}, {"t": "summon", "id": "thorn_crawler", "n": 2}]}]},
	"eclipse_oracle": {"name": "The Eclipse Oracle", "hp": 6000.0, "speed": 45.0, "radius": 34.0, "color": Color(1.0, 0.82, 0.4), "reward": 120, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "moons"}, {"t": "volley", "n": 3, "spread": 30.0, "speed": 360.0, "dmg": 12.0}, {"t": "gravity"}, {"t": "radial", "n": 12, "speed": 210.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "moons"}, {"t": "radial", "n": 16, "speed": 230.0, "dmg": 12.0}, {"t": "eclipse"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 380.0, "dmg": 12.0}, {"t": "gravity"}, {"t": "zones", "count": 5, "radius": 70.0, "delay": 0.8, "dmg": 19.0, "mode": "ring"}]}]},
	"comet_serpent": {"name": "The Comet Serpent", "hp": 6000.0, "speed": 95.0, "radius": 40.0, "color": Color(0.55, 0.7, 1.0), "reward": 120, "tall": 255.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "star_trail"}, {"t": "volley", "n": 5, "spread": 40.0, "speed": 400.0, "dmg": 12.0}, {"t": "coil"}, {"t": "charge", "dmg": 20.0, "label": "IT DIVES THROUGH"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "star_trail"}, {"t": "volley", "n": 7, "spread": 60.0, "speed": 430.0, "dmg": 12.0}, {"t": "meteor_shower"}, {"t": "charge", "dmg": 24.0, "label": "IT DIVES THROUGH"}, {"t": "coil"}, {"t": "radial", "n": 14, "speed": 270.0, "dmg": 12.0}]}]},
	"mirror_queen": {"name": "The Mirror Queen", "hp": 6000.0, "speed": 50.0, "radius": 34.0, "color": Color(0.9, 0.6, 0.95), "reward": 140, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "reflections"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 360.0, "dmg": 12.0}, {"t": "shard_beams"}, {"t": "radial", "n": 12, "speed": 240.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "reflections"}, {"t": "volley", "n": 7, "spread": 70.0, "speed": 390.0, "dmg": 12.0}, {"t": "mirror_mirror"}, {"t": "radial", "n": 18, "speed": 260.0, "dmg": 12.0}, {"t": "shard_beams"}, {"t": "zones", "count": 6, "radius": 70.0, "delay": 0.8, "dmg": 19.0, "mode": "ring"}]}]},
	"headsman": {"name": "The Headsman of Saints", "hp": 6000.0, "speed": 70.0, "radius": 40.0, "color": Color(0.95, 0.3, 0.25), "reward": 140, "tall": 280.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "guillotine"}, {"t": "charge", "dmg": 22.0, "label": "HE COMES FOR YOU"}, {"t": "returning_axe"}, {"t": "slam", "dmg": 24.0, "radius": 95.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE AXE FALLS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "guillotine"}, {"t": "charge", "dmg": 26.0, "label": "HE COMES FOR YOU"}, {"t": "condemned"}, {"t": "slam", "dmg": 26.0, "radius": 100.0, "reach": 120.0, "n": 12, "speed": 240.0, "ring_dmg": 12.0, "wind": 0.6, "repeat": 2, "label": "THE AXE FALLS"}, {"t": "returning_axe"}, {"t": "summon", "id": "throne_guard", "n": 2}]}]},
	"abyss_priest": {"name": "The Abyss Priest", "hp": 6000.0, "speed": 50.0, "radius": 38.0, "color": Color(0.3, 0.85, 0.8), "reward": 130, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "tide"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 320.0, "dmg": 12.0}, {"t": "follow_light"}, {"t": "zones", "count": 4, "radius": 80.0, "delay": 1.0, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "tide"}, {"t": "volley", "n": 7, "spread": 70.0, "speed": 350.0, "dmg": 12.0}, {"t": "whirlpool"}, {"t": "radial", "n": 14, "speed": 220.0, "dmg": 12.0}, {"t": "follow_light"}, {"t": "summon", "id": "soul_wraith", "n": 2}]}]},
	"tidebound_hydra": {"name": "The Tidebound Hydra", "hp": 6000.0, "speed": 0.0, "radius": 52.0, "color": Color(0.35, 0.9, 0.65), "reward": 130, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "three_breaths"}, {"t": "volley", "n": 3, "spread": 40.0, "speed": 340.0, "dmg": 13.0}, {"t": "snapping_necks"}, {"t": "radial", "n": 10, "speed": 210.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "three_breaths"}, {"t": "volley", "n": 9, "spread": 100.0, "speed": 340.0, "dmg": 12.0}, {"t": "venom_rain"}, {"t": "radial", "n": 16, "speed": 230.0, "dmg": 12.0}, {"t": "snapping_necks"}, {"t": "zones", "count": 5, "radius": 80.0, "delay": 0.9, "dmg": 19.0, "mode": "ring"}]}]},
	"casket_saint": {"name": "The Casket Saint", "hp": 6000.0, "speed": 60.0, "radius": 42.0, "color": Color(0.65, 0.95, 0.75), "reward": 130, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "interment"}, {"t": "radial", "n": 12, "speed": 220.0, "dmg": 12.0}, {"t": "procession"}, {"t": "charge", "dmg": 20.0, "label": "THE COFFIN COMES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "interment"}, {"t": "radial", "n": 16, "speed": 240.0, "dmg": 12.0}, {"t": "open_graves"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 350.0, "dmg": 12.0}, {"t": "procession"}, {"t": "charge", "dmg": 24.0, "label": "THE COFFIN COMES"}]}]},
	"rime_colossus": {"name": "The Rime Colossus", "hp": 6000.0, "speed": 45.0, "radius": 50.0, "color": Color(0.55, 0.82, 1.0), "reward": 130, "tall": 290.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "glacier_spikes"}, {"t": "slam", "dmg": 24.0, "radius": 110.0, "reach": 120.0, "n": 10, "speed": 200.0, "ring_dmg": 11.0, "wind": 0.8, "label": "THE FIST"}, {"t": "avalanche"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 280.0, "dmg": 13.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "glacier_spikes"}, {"t": "slam", "dmg": 26.0, "radius": 115.0, "reach": 125.0, "n": 14, "speed": 230.0, "ring_dmg": 12.0, "wind": 0.65, "repeat": 2, "label": "THE FISTS"}, {"t": "deep_freeze"}, {"t": "charge", "dmg": 24.0, "label": "IT ROLLS FORWARD"}, {"t": "avalanche"}, {"t": "radial", "n": 14, "speed": 220.0, "dmg": 12.0}]}]},
	"pale_huntress": {"name": "The Pale Huntress", "hp": 6000.0, "speed": 85.0, "radius": 34.0, "color": Color(0.7, 0.9, 1.0), "reward": 130, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "hunters_eye"}, {"t": "volley", "n": 3, "spread": 14.0, "speed": 480.0, "dmg": 13.0}, {"t": "ricochet_arrows"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 340.0, "dmg": 11.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "hunters_eye"}, {"t": "volley", "n": 5, "spread": 24.0, "speed": 500.0, "dmg": 13.0}, {"t": "wolf_pack"}, {"t": "radial", "n": 14, "speed": 280.0, "dmg": 11.0}, {"t": "ricochet_arrows"}, {"t": "volley", "n": 9, "spread": 100.0, "speed": 360.0, "dmg": 11.0}]}]},
	"frozen_choir": {"name": "The Frozen Choir", "hp": 6000.0, "speed": 35.0, "radius": 46.0, "color": Color(0.65, 0.85, 1.0), "reward": 130, "tall": 250.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "hymn"}, {"t": "radial", "n": 14, "speed": 190.0, "dmg": 12.0}, {"t": "dissonance"}, {"t": "volley", "n": 5, "spread": 70.0, "speed": 300.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "hymn"}, {"t": "radial", "n": 18, "speed": 210.0, "dmg": 12.0}, {"t": "silence"}, {"t": "volley", "n": 7, "spread": 90.0, "speed": 320.0, "dmg": 12.0}, {"t": "dissonance"}, {"t": "zones", "count": 6, "radius": 75.0, "delay": 0.9, "dmg": 18.0, "mode": "random"}]}]},
	# --- two for each of the four last places
	"carrion_regent": {"name": "The Carrion Regent", "hp": 6000.0, "speed": 60.0, "radius": 38.0, "color": Color(0.72, 0.95, 0.3), "reward": 140, "tall": 275.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "censer"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 330.0, "dmg": 12.0}, {"t": "the_flock"}, {"t": "zones", "count": 3, "radius": 75.0, "delay": 0.9, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "censer"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 350.0, "dmg": 12.0}, {"t": "quarantine"}, {"t": "radial", "n": 14, "speed": 230.0, "dmg": 12.0}, {"t": "the_flock"}, {"t": "summon", "id": "carrion_rat", "n": 3}]}]},
	"bell_tyrant": {"name": "The Bell Tyrant", "hp": 6000.0, "speed": 45.0, "radius": 46.0, "color": Color(0.55, 0.95, 0.65), "reward": 140, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "toll"}, {"t": "slam", "dmg": 24.0, "radius": 105.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE FIST TOLLS"}, {"t": "falling_bells"}, {"t": "radial", "n": 12, "speed": 200.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "toll"}, {"t": "slam", "dmg": 26.0, "radius": 105.0, "reach": 115.0, "n": 12, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "repeat": 2, "label": "THE FISTS TOLL"}, {"t": "twelve_strokes"}, {"t": "charge", "dmg": 24.0, "label": "THE BELL COMES DOWN"}, {"t": "falling_bells"}, {"t": "summon", "id": "toll_warden", "n": 1}]}]},
	"thousand_eye": {"name": "The Thousandfold Eye", "hp": 6000.0, "speed": 50.0, "radius": 44.0, "color": Color(0.75, 0.45, 1.0), "reward": 145, "tall": 205.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "many_gazes"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 340.0, "dmg": 12.0}, {"t": "opening_eyes"}, {"t": "radial", "n": 12, "speed": 220.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "many_gazes"}, {"t": "volley", "n": 7, "spread": 70.0, "speed": 360.0, "dmg": 12.0}, {"t": "unblinking"}, {"t": "radial", "n": 16, "speed": 240.0, "dmg": 12.0}, {"t": "opening_eyes"}, {"t": "summon", "id": "prism_watcher", "n": 1}]}]},
	"gravewing": {"name": "Gravewing", "hp": 6000.0, "speed": 80.0, "radius": 44.0, "color": Color(0.7, 0.55, 1.0), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "crystal_strafe"}, {"t": "charge", "dmg": 20.0, "label": "IT SWOOPS"}, {"t": "wing_gale"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 350.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "crystal_strafe"}, {"t": "charge", "dmg": 24.0, "label": "IT SWOOPS"}, {"t": "shatterfall"}, {"t": "radial", "n": 14, "speed": 250.0, "dmg": 12.0}, {"t": "wing_gale"}, {"t": "zones", "count": 5, "radius": 75.0, "delay": 0.9, "dmg": 19.0, "mode": "ring"}]}]},
	"hungering_maw": {"name": "The Hungering Maw", "hp": 6000.0, "speed": 38.0, "radius": 52.0, "color": Color(1.0, 0.25, 0.3), "reward": 145, "tall": 232.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "swallow"}, {"t": "volley", "n": 5, "spread": 80.0, "speed": 280.0, "dmg": 12.0}, {"t": "rows_of_teeth"}, {"t": "zones", "count": 4, "radius": 80.0, "delay": 1.0, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "swallow"}, {"t": "volley", "n": 9, "spread": 110.0, "speed": 300.0, "dmg": 12.0}, {"t": "digestion"}, {"t": "radial", "n": 16, "speed": 220.0, "dmg": 12.0}, {"t": "rows_of_teeth"}, {"t": "summon", "id": "blood_leech", "n": 2}]}]},
	"stitched_king": {"name": "The Flayed King", "hp": 6000.0, "speed": 65.0, "radius": 44.0, "color": Color(0.95, 0.4, 0.35), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "four_cleavers"}, {"t": "slam", "dmg": 24.0, "radius": 105.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HE HEAVES"}, {"t": "sutures"}, {"t": "charge", "dmg": 22.0, "label": "THE KING RUNS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "four_cleavers"}, {"t": "slam", "dmg": 26.0, "radius": 105.0, "reach": 115.0, "n": 12, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "repeat": 2, "label": "HE HEAVES"}, {"t": "come_apart"}, {"t": "charge", "dmg": 26.0, "label": "THE KING RUNS"}, {"t": "sutures"}, {"t": "summon", "id": "spine_spitter", "n": 2}]}]},
	"blind_archivist": {"name": "The Blind Archivist", "hp": 6000.0, "speed": 45.0, "radius": 38.0, "color": Color(1.0, 0.72, 0.35), "reward": 150, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "loose_pages"}, {"t": "volley", "n": 3, "spread": 24.0, "speed": 380.0, "dmg": 13.0}, {"t": "redaction"}, {"t": "radial", "n": 12, "speed": 220.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "loose_pages"}, {"t": "volley", "n": 5, "spread": 40.0, "speed": 400.0, "dmg": 13.0}, {"t": "the_index"}, {"t": "zones", "count": 5, "radius": 70.0, "delay": 0.8, "dmg": 19.0, "mode": "ring"}, {"t": "redaction"}, {"t": "summon", "id": "ink_wraith", "n": 1}]}]},
	"wax_matriarch": {"name": "The Wax Matriarch", "hp": 6000.0, "speed": 50.0, "radius": 38.0, "color": Color(1.0, 0.82, 0.45), "reward": 150, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "snuffed_candles"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 310.0, "dmg": 12.0}, {"t": "dripping_wax"}, {"t": "radial", "n": 12, "speed": 210.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "snuffed_candles"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 330.0, "dmg": 12.0}, {"t": "wax_daughters"}, {"t": "radial", "n": 16, "speed": 230.0, "dmg": 12.0}, {"t": "dripping_wax"}, {"t": "summon", "id": "candle_monk", "n": 1}]}]},
	# --- three each for the Bone Dunes, the Crimson Cathedral and the Glimmering Deep
	"sun_king": {"name": "The Buried Sun-King", "hp": 6000.0, "speed": 50.0, "radius": 38.0, "color": Color(1.0, 0.78, 0.3), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_scarabs"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 320.0, "dmg": 12.0}, {"t": "sarcophagi"}, {"t": "radial", "n": 12, "speed": 215.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_scarabs"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 340.0, "dmg": 12.0}, {"t": "the_hourglass"}, {"t": "zones", "count": 5, "radius": 72.0, "delay": 0.9, "dmg": 19.0, "mode": "ring"}, {"t": "sarcophagi"}, {"t": "summon", "id": "ash_thrall", "n": 2}]}]},
	"ossuary_giant": {"name": "The Ossuary Giant", "hp": 6000.0, "speed": 45.0, "radius": 46.0, "color": Color(0.95, 0.82, 0.55), "reward": 145, "tall": 238.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "skull_bowling"}, {"t": "slam", "dmg": 24.0, "radius": 105.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE SKULLS COME DOWN"}, {"t": "spine_rows"}, {"t": "radial", "n": 12, "speed": 205.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "skull_bowling"}, {"t": "slam", "dmg": 26.0, "radius": 105.0, "reach": 115.0, "n": 12, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "repeat": 2, "label": "THE SKULLS COME DOWN"}, {"t": "rib_cage"}, {"t": "charge", "dmg": 24.0, "label": "A LANDSLIDE OF BONES"}, {"t": "spine_rows"}, {"t": "summon", "id": "carrion_rat", "n": 3}]}]},
	"sirocco": {"name": "The Sirocco", "hp": 6000.0, "speed": 80.0, "radius": 40.0, "color": Color(1.0, 0.62, 0.3), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "twisters"}, {"t": "volley", "n": 5, "spread": 50.0, "speed": 350.0, "dmg": 12.0}, {"t": "sand_to_glass"}, {"t": "charge", "dmg": 20.0, "label": "THE WIND TURNS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "twisters"}, {"t": "volley", "n": 7, "spread": 70.0, "speed": 370.0, "dmg": 12.0}, {"t": "mirages"}, {"t": "radial", "n": 16, "speed": 240.0, "dmg": 12.0}, {"t": "sand_to_glass"}, {"t": "summon", "id": "geode_golem", "n": 1}]}]},
	"red_cardinal": {"name": "The Red Cardinal", "hp": 6000.0, "speed": 55.0, "radius": 38.0, "color": Color(1.0, 0.16, 0.2), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "communion"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 330.0, "dmg": 12.0}, {"t": "stained_glass"}, {"t": "zones", "count": 3, "radius": 76.0, "delay": 0.9, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "communion"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 350.0, "dmg": 12.0}, {"t": "hundred_bats"}, {"t": "radial", "n": 16, "speed": 235.0, "dmg": 12.0}, {"t": "stained_glass"}, {"t": "summon", "id": "forge_cultist", "n": 2}]}]},
	"thorn_abbess": {"name": "The Abbess of Thorns", "hp": 6000.0, "speed": 60.0, "radius": 38.0, "color": Color(0.9, 0.25, 0.42), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_lash"}, {"t": "volley", "n": 5, "spread": 60.0, "speed": 320.0, "dmg": 12.0}, {"t": "rosary"}, {"t": "zones", "count": 3, "radius": 76.0, "delay": 0.9, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_lash"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 340.0, "dmg": 12.0}, {"t": "iron_maiden"}, {"t": "zones", "count": 5, "radius": 74.0, "delay": 0.9, "dmg": 19.0, "mode": "ring"}, {"t": "rosary"}, {"t": "summon", "id": "candle_monk", "n": 1}]}]},
	"grand_organist": {"name": "The Grand Organist", "hp": 6000.0, "speed": 48.0, "radius": 40.0, "color": Color(1.0, 0.42, 0.24), "reward": 145, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "organ_pipes"}, {"t": "volley", "n": 5, "spread": 55.0, "speed": 330.0, "dmg": 12.0}, {"t": "crescendo"}, {"t": "radial", "n": 12, "speed": 215.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "organ_pipes"}, {"t": "volley", "n": 7, "spread": 75.0, "speed": 350.0, "dmg": 12.0}, {"t": "fugue"}, {"t": "zones", "count": 5, "radius": 74.0, "delay": 0.9, "dmg": 19.0, "mode": "player"}, {"t": "crescendo"}, {"t": "summon", "id": "spawnling", "n": 3}]}]},
	"lantern_jaw": {"name": "Old Lanternjaw", "hp": 6000.0, "speed": 65.0, "radius": 50.0, "color": Color(0.35, 0.95, 0.9), "reward": 145, "tall": 240.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "snapping_jaws"}, {"t": "volley", "n": 5, "spread": 70.0, "speed": 300.0, "dmg": 12.0}, {"t": "the_shoal"}, {"t": "charge", "dmg": 22.0, "label": "IT LUNGES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "snapping_jaws"}, {"t": "volley", "n": 9, "spread": 110.0, "speed": 310.0, "dmg": 12.0}, {"t": "the_lure"}, {"t": "charge", "dmg": 26.0, "label": "IT LUNGES"}, {"t": "the_shoal"}, {"t": "summon", "id": "spine_spitter", "n": 2}]}]},
	"geode_queen": {"name": "The Geode Queen", "hp": 6000.0, "speed": 45.0, "radius": 42.0, "color": Color(0.4, 0.85, 1.0), "reward": 145, "tall": 268.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "refraction"}, {"t": "volley", "n": 5, "spread": 55.0, "speed": 330.0, "dmg": 12.0}, {"t": "crystal_bloom"}, {"t": "radial", "n": 12, "speed": 215.0, "dmg": 12.0}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "refraction"}, {"t": "volley", "n": 7, "spread": 75.0, "speed": 350.0, "dmg": 12.0}, {"t": "resonance"}, {"t": "zones", "count": 5, "radius": 74.0, "delay": 0.9, "dmg": 19.0, "mode": "ring"}, {"t": "crystal_bloom"}, {"t": "summon", "id": "geode_golem", "n": 1}]}]},
	"moth_empress": {"name": "The Moth Empress", "hp": 6000.0, "speed": 70.0, "radius": 38.0, "color": Color(0.62, 1.0, 0.9), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "wing_dust"}, {"t": "radial", "n": 12, "speed": 210.0, "dmg": 12.0}, {"t": "to_the_flame"}, {"t": "zones", "count": 3, "radius": 76.0, "delay": 0.9, "dmg": 17.0, "mode": "player"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "wing_dust"}, {"t": "radial", "n": 16, "speed": 230.0, "dmg": 12.0}, {"t": "chrysalis"}, {"t": "volley", "n": 7, "spread": 80.0, "speed": 340.0, "dmg": 12.0}, {"t": "to_the_flame"}, {"t": "summon", "id": "spore_shaman", "n": 1}]}]},
}

## Who may guard each floor theme (FloorsData order). The first ten are the home of three each; the last four have two of their own and a guest.
const HOME: Array = [["gate_warden", "cinder_widow", "pyre_saint"], ["forge_titan", "bellows_drake", "brass_magistrate"], ["heart_tree", "antlered_hunger", "rot_matron"],
	["storm_archon", "eclipse_oracle", "comet_serpent"], ["god_king", "mirror_queen", "headsman"], ["abyss_priest", "tidebound_hydra", "casket_saint"], ["rime_colossus", "pale_huntress", "frozen_choir"],
	["sun_king", "ossuary_giant", "sirocco"], ["red_cardinal", "thorn_abbess", "grand_organist"], ["lantern_jaw", "geode_queen", "moth_empress"],
	["carrion_regent", "bell_tyrant", "headsman"], ["thousand_eye", "gravewing", "eclipse_oracle"], ["hungering_maw", "stitched_king", "rot_matron"], ["blind_archivist", "wax_matriarch", "brass_magistrate"]]

## Those whose paintings are in the game (all of them, unless some are still being made).
static var everyone: bool = false   ## the test bot needs no paintings
static func ready_ones(theme: int) -> Array:
	return (HOME[theme] as Array).filter(func(id: String) -> bool: return everyone or FileAccess.file_exists("res://art/bosses_real/%s/frames.json" % id))

static func ready_all() -> Array:
	return BOSSES.keys().filter(func(id: String) -> bool: return everyone or FileAccess.file_exists("res://art/bosses_real/%s/frames.json" % id))

static func get_def(id: String) -> Dictionary:
	return BOSSES.get(id, {}) as Dictionary
