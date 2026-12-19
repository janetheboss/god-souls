class_name BossesData
extends RefCounted
## Bosses. phases: list sorted by descending "below" (health fraction at which the phase starts).
## Patterns: radial{n,speed,dmg} volley{n,spread,speed,dmg} zones{count,radius,delay,dmg,mode:random|player|ring}
## charge{dmg} summon{id,n} wave{n,gap,speed,dmg} slam{dmg,radius,reach,n,speed,ring_dmg,repeat}: a ground strike `reach` ahead
## that throws a ring of n shots from where it lands. Any pattern may set wind (wind-up seconds) and label (its warning name). Each boss mixes these differently and has its own cadence.

const BOSSES: Dictionary = {
	# a towering gaoler: padlock helm, portcullis shield with the gate's seal, a giant key for a maul (tools/paint_gate_warden.py).
	# Below half health the seal breaks: double slams, chain rings and thralls through the open gate.
	"gate_warden": {"name": "Warden of the Sealed Gate", "hp": 5220.0, "speed": 55.0, "radius": 38.0, "color": Color(0.95, 0.42, 0.12), "reward": 60,
		"phases": [
			{"below": 1.0, "cadence": 2.2, "patterns": [
				{"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 10, "speed": 200.0, "ring_dmg": 11.0, "wind": 0.75, "label": "GATE SLAM", "art": "seal"},
				{"t": "charge", "dmg": 18.0, "label": "SHIELD BASH"},
				{"t": "wave", "n": 14, "gap": 3, "speed": 190.0, "dmg": 13.0, "label": "PORTCULLIS - FIND THE GAP", "art": "bar"},
				{"t": "radial", "n": 10, "speed": 210.0, "dmg": 12.0, "label": "SEAL BURST", "art": "seal"}]},
			{"below": 0.5, "cadence": 1.6, "patterns": [
				{"t": "slam", "dmg": 24.0, "radius": 100.0, "reach": 125.0, "n": 14, "speed": 230.0, "ring_dmg": 12.0, "wind": 0.65, "repeat": 2, "label": "GATE SLAM", "art": "seal"},
				{"t": "zones", "count": 6, "radius": 80.0, "delay": 0.9, "dmg": 18.0, "mode": "ring", "label": "CHAINS", "art": "chain"},
				{"t": "charge", "dmg": 22.0, "label": "SHIELD BASH"},
				{"t": "summon", "id": "ash_thrall", "n": 2, "label": "THE GATE OPENS"},
				{"t": "wave", "n": 16, "gap": 2, "speed": 230.0, "dmg": 14.0, "label": "PORTCULLIS - FIND THE GAP", "art": "bar"},
				{"t": "radial", "n": 14, "speed": 230.0, "dmg": 12.0, "label": "SEAL BURST", "art": "seal"}]}]},
	"forge_titan": {"name": "The Forge Titan", "hp": 6300.0, "speed": 45.0, "radius": 42.0, "color": Color(1.0, 0.4, 0.15), "reward": 80,
		"phases": [
			{"below": 1.0, "cadence": 2.0, "patterns": [{"t": "volley", "n": 5, "spread": 50.0, "speed": 320.0, "dmg": 12.0}, {"t": "wave", "n": 14, "gap": 3, "speed": 200.0, "dmg": 14.0}, {"t": "zones", "count": 3, "radius": 90.0, "delay": 1.0, "dmg": 20.0, "mode": "player"}]},
			{"below": 0.5, "cadence": 1.5, "patterns": [{"t": "volley", "n": 7, "spread": 70.0, "speed": 360.0, "dmg": 12.0}, {"t": "wave", "n": 16, "gap": 2, "speed": 260.0, "dmg": 15.0}, {"t": "summon", "id": "forge_cultist", "n": 3}, {"t": "zones", "count": 6, "radius": 85.0, "delay": 0.9, "dmg": 22.0, "mode": "ring"}]}]},
	"heart_tree": {"name": "The Heart-Tree", "hp": 10440.0, "speed": 0.0, "radius": 46.0, "color": Color(0.35, 0.75, 0.3), "reward": 100,
		"phases": [
			{"below": 1.0, "cadence": 2.2, "patterns": [{"t": "radial", "n": 10, "speed": 170.0, "dmg": 12.0}, {"t": "summon", "id": "root_stalker", "n": 2}, {"t": "zones", "count": 4, "radius": 95.0, "delay": 1.1, "dmg": 17.0, "mode": "random"}]},
			{"below": 0.5, "cadence": 1.6, "patterns": [{"t": "radial", "n": 16, "speed": 200.0, "dmg": 12.0}, {"t": "summon", "id": "thorn_crawler", "n": 3}, {"t": "zones", "count": 6, "radius": 90.0, "delay": 1.0, "dmg": 19.0, "mode": "ring"}, {"t": "volley", "n": 5, "spread": 40.0, "speed": 330.0, "dmg": 14.0}]}]},
	"storm_archon": {"name": "The Storm Archon", "hp": 15300.0, "speed": 70.0, "radius": 36.0, "color": Color(0.5, 0.7, 1.0), "reward": 120,
		"phases": [
			{"below": 1.0, "cadence": 1.8, "patterns": [{"t": "zones", "count": 5, "radius": 60.0, "delay": 0.7, "dmg": 21.5, "mode": "player"}, {"t": "volley", "n": 3, "spread": 20.0, "speed": 420.0, "dmg": 12.5}, {"t": "charge", "dmg": 21.5}]},
			{"below": 0.5, "cadence": 1.2, "patterns": [{"t": "zones", "count": 8, "radius": 60.0, "delay": 0.6, "dmg": 23.5, "mode": "random"}, {"t": "volley", "n": 5, "spread": 30.0, "speed": 460.0, "dmg": 13.5}, {"t": "charge", "dmg": 25.0}, {"t": "summon", "id": "storm_wisp", "n": 2}]}]},
	"god_king": {"name": "The God-King of the Blackened Throne", "hp": 28800.0, "speed": 60.0, "radius": 44.0, "color": Color(0.85, 0.15, 0.25), "reward": 200,
		"phases": [
			{"below": 1.0, "cadence": 1.9, "patterns": [{"t": "volley", "n": 5, "spread": 45.0, "speed": 360.0, "dmg": 12.5}, {"t": "radial", "n": 10, "speed": 250.0, "dmg": 11.5}, {"t": "charge", "dmg": 23.5}]},
			{"below": 0.66, "cadence": 1.5, "patterns": [{"t": "wave", "n": 16, "gap": 3, "speed": 280.0, "dmg": 14.5}, {"t": "zones", "count": 6, "radius": 85.0, "delay": 0.9, "dmg": 21.5, "mode": "ring"}, {"t": "summon", "id": "throne_guard", "n": 2}]},
			{"below": 0.33, "cadence": 1.0, "patterns": [{"t": "radial", "n": 16, "speed": 300.0, "dmg": 12.5}, {"t": "zones", "count": 8, "radius": 80.0, "delay": 0.7, "dmg": 23.5, "mode": "random"}, {"t": "charge", "dmg": 27.0}, {"t": "volley", "n": 9, "spread": 80.0, "speed": 400.0, "dmg": 12.5}, {"t": "summon", "id": "shade_stalker", "n": 2}]}]},
}

static func get_def(id: String) -> Dictionary:
	return BOSSES.get(id, {}) as Dictionary
