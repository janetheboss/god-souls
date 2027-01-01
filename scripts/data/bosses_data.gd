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
				{"t": "gates_drop"}, {"t": "cell"}, {"t": "thrown_key"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 10, "speed": 200.0, "ring_dmg": 11.0, "wind": 0.75, "label": "GATE SLAM", "art": "seal"},
				{"t": "charge", "dmg": 18.0, "label": "SHIELD BASH"},
				{"t": "wave", "n": 14, "gap": 3, "speed": 190.0, "dmg": 13.0, "label": "PORTCULLIS - FIND THE GAP", "art": "bar"}]},
			{"below": 0.5, "cadence": 1.6, "patterns": [
				{"t": "gates_drop"}, {"t": "key_ring"}, {"t": "cell"}, {"t": "roll_call"}, {"t": "thrown_key"}, {"t": "slam", "dmg": 24.0, "radius": 100.0, "reach": 125.0, "n": 14, "speed": 230.0, "ring_dmg": 12.0, "wind": 0.65, "repeat": 2, "label": "GATE SLAM", "art": "seal"},
				{"t": "charge", "dmg": 22.0, "label": "SHIELD BASH"},
				{"t": "summon", "id": "ash_thrall", "n": 2, "label": "THE GATE OPENS"},
				{"t": "wave", "n": 16, "gap": 2, "speed": 230.0, "dmg": 14.0, "label": "PORTCULLIS - FIND THE GAP", "art": "bar"}]}]},
	"forge_titan": {"name": "The Forge Titan", "hp": 6300.0, "speed": 45.0, "radius": 42.0, "color": Color(1.0, 0.4, 0.15), "reward": 80,
		"phases": [
			{"below": 1.0, "cadence": 2.0, "patterns": [{"t": "quench"}, {"t": "three_blows"}, {"t": "anvil"}]},
			{"below": 0.5, "cadence": 1.5, "patterns": [{"t": "quench"}, {"t": "hammer_rain"}, {"t": "three_blows"}, {"t": "slag_rivers"}, {"t": "anvil"}, {"t": "summon", "id": "forge_cultist", "n": 3}]}]},
	"heart_tree": {"name": "The Heart-Tree", "hp": 10440.0, "speed": 0.0, "radius": 46.0, "color": Color(0.35, 0.75, 0.3), "reward": 100,
		"phases": [
			{"below": 1.0, "cadence": 2.2, "patterns": [{"t": "sap_tide"}, {"t": "root_rows"}, {"t": "stranglehold"}, {"t": "summon", "id": "root_stalker", "n": 2}]},
			{"below": 0.5, "cadence": 1.6, "patterns": [{"t": "sap_tide"}, {"t": "branches_fall"}, {"t": "root_rows"}, {"t": "heartbeat"}, {"t": "stranglehold"}, {"t": "summon", "id": "thorn_crawler", "n": 3}]}]},
	"storm_archon": {"name": "The Storm Archon", "hp": 15300.0, "speed": 70.0, "radius": 36.0, "color": Color(0.5, 0.7, 1.0), "reward": 120,
		"phases": [
			{"below": 1.0, "cadence": 1.8, "patterns": [{"t": "forked_lightning"}, {"t": "pylons"}, {"t": "storm_front"}, {"t": "charge", "dmg": 21.5}]},
			{"below": 0.5, "cadence": 1.2, "patterns": [{"t": "forked_lightning"}, {"t": "eye_of_the_storm"}, {"t": "pylons"}, {"t": "thunder_dive"}, {"t": "storm_front"}, {"t": "charge", "dmg": 25.0}, {"t": "summon", "id": "storm_wisp", "n": 2}]}]},
	"god_king": {"name": "The God-King of the Blackened Throne", "hp": 28800.0, "speed": 60.0, "radius": 44.0, "color": Color(0.85, 0.15, 0.25), "reward": 200,
		"phases": [
			{"below": 1.0, "cadence": 1.9, "patterns": [{"t": "his_swords_fall"}, {"t": "decree"}, {"t": "kneel"}, {"t": "charge", "dmg": 23.5}]},
			{"below": 0.66, "cadence": 1.5, "patterns": [{"t": "his_swords_fall"}, {"t": "iron_court"}, {"t": "decree"}, {"t": "crown_of_thorns"}, {"t": "kneel"}, {"t": "summon", "id": "throne_guard", "n": 2}]},
			{"below": 0.33, "cadence": 1.0, "patterns": [{"t": "his_swords_fall"}, {"t": "iron_court"}, {"t": "decree"}, {"t": "crown_of_thorns"}, {"t": "kneel"}, {"t": "charge", "dmg": 27.0}, {"t": "summon", "id": "shade_stalker", "n": 2}]}]},
	# --- sixteen more. tall: height on screen, px
	"cinder_widow": {"name": "The Cinder Widow", "hp": 6000.0, "speed": 85.0, "radius": 44.0, "color": Color(1.0, 0.45, 0.15), "reward": 90, "tall": 215.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "on_her_thread"}, {"t": "burning_web"}, {"t": "ember_sacs"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "on_her_thread"}, {"t": "brood_rain"}, {"t": "burning_web"}, {"t": "pounce"}, {"t": "ember_sacs"}, {"t": "summon", "id": "spawnling", "n": 2}]}]},
	"pyre_saint": {"name": "The Pyre Saint", "hp": 6000.0, "speed": 50.0, "radius": 34.0, "color": Color(1.0, 0.55, 0.15), "reward": 90, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "wings_of_fire"}, {"t": "wheel_of_stakes"}, {"t": "penance"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "wings_of_fire"}, {"t": "last_sermon"}, {"t": "wheel_of_stakes"}, {"t": "immolation"}, {"t": "penance"}, {"t": "summon", "id": "cinder_archer", "n": 2}]}]},
	"bellows_drake": {"name": "The Bellows Drake", "hp": 6000.0, "speed": 60.0, "radius": 48.0, "color": Color(1.0, 0.42, 0.12), "reward": 100, "tall": 240.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "furnace_sweep"}, {"t": "inhale"}, {"t": "charge", "dmg": 20.0, "label": "THE DRAKE CHARGES"}, {"t": "magma_balls"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "furnace_sweep"}, {"t": "coal_belly"}, {"t": "inhale"}, {"t": "charge", "dmg": 24.0, "label": "THE DRAKE CHARGES"}, {"t": "vents"}, {"t": "magma_balls"}]}]},
	"brass_magistrate": {"name": "The Brass Magistrate", "hp": 6000.0, "speed": 45.0, "radius": 36.0, "color": Color(0.95, 0.75, 0.35), "reward": 100, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "weights"}, {"t": "scales"}, {"t": "cogs"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "weights"}, {"t": "verdict"}, {"t": "scales"}, {"t": "clock_hands"}, {"t": "cogs"}]}]},
	"antlered_hunger": {"name": "The Antlered Hunger", "hp": 6000.0, "speed": 90.0, "radius": 38.0, "color": Color(0.8, 0.85, 0.65), "reward": 110, "tall": 280.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "antler_rake"}, {"t": "ricochet"}, {"t": "charge", "dmg": 20.0, "label": "IT LUNGES"}, {"t": "bone_bloom"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "antler_rake"}, {"t": "the_herd"}, {"t": "ricochet"}, {"t": "charge", "dmg": 24.0, "label": "IT LUNGES"}, {"t": "dark_hunt"}, {"t": "bone_bloom"}, {"t": "summon", "id": "root_stalker", "n": 2}]}]},
	"rot_matron": {"name": "The Rot Matron", "hp": 6000.0, "speed": 40.0, "radius": 50.0, "color": Color(0.6, 0.9, 0.25), "reward": 110, "tall": 235.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "she_retches"}, {"t": "tongue"}, {"t": "hop_quake"}, {"t": "summon", "id": "spore_shaman", "n": 1}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "she_retches"}, {"t": "ring_of_rot"}, {"t": "tongue"}, {"t": "spore_clouds"}, {"t": "hop_quake"}, {"t": "summon", "id": "thorn_crawler", "n": 2}]}]},
	"eclipse_oracle": {"name": "The Eclipse Oracle", "hp": 6000.0, "speed": 45.0, "radius": 34.0, "color": Color(1.0, 0.82, 0.4), "reward": 120, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "waning_moons"}, {"t": "moons"}, {"t": "gravity"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "waning_moons"}, {"t": "black_sun"}, {"t": "moons"}, {"t": "eclipse"}, {"t": "gravity"}]}]},
	"comet_serpent": {"name": "The Comet Serpent", "hp": 6000.0, "speed": 95.0, "radius": 40.0, "color": Color(0.55, 0.7, 1.0), "reward": 120, "tall": 255.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_loop"}, {"t": "star_trail"}, {"t": "coil"}, {"t": "charge", "dmg": 20.0, "label": "IT DIVES THROUGH"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_loop"}, {"t": "tail_lash"}, {"t": "star_trail"}, {"t": "meteor_shower"}, {"t": "charge", "dmg": 24.0, "label": "IT DIVES THROUGH"}, {"t": "coil"}]}]},
	"mirror_queen": {"name": "The Mirror Queen", "hp": 6000.0, "speed": 50.0, "radius": 34.0, "color": Color(0.9, 0.6, 0.95), "reward": 140, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "broken_glass"}, {"t": "reflections"}, {"t": "shard_beams"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "broken_glass"}, {"t": "false_queen"}, {"t": "reflections"}, {"t": "mirror_mirror"}, {"t": "shard_beams"}]}]},
	"headsman": {"name": "The Headsman of Saints", "hp": 6000.0, "speed": 70.0, "radius": 40.0, "color": Color(0.95, 0.3, 0.25), "reward": 140, "tall": 280.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_block"}, {"t": "guillotine"}, {"t": "charge", "dmg": 22.0, "label": "HE COMES FOR YOU"}, {"t": "returning_axe"}, {"t": "slam", "dmg": 24.0, "radius": 95.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE AXE FALLS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_block"}, {"t": "long_swing"}, {"t": "guillotine"}, {"t": "charge", "dmg": 26.0, "label": "HE COMES FOR YOU"}, {"t": "condemned"}, {"t": "slam", "dmg": 26.0, "radius": 100.0, "reach": 120.0, "n": 12, "speed": 240.0, "ring_dmg": 12.0, "wind": 0.6, "repeat": 2, "label": "THE AXE FALLS"}, {"t": "returning_axe"}, {"t": "summon", "id": "throne_guard", "n": 2}]}]},
	"abyss_priest": {"name": "The Abyss Priest", "hp": 6000.0, "speed": 50.0, "radius": 38.0, "color": Color(0.3, 0.85, 0.8), "reward": 130, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "undertow"}, {"t": "tide"}, {"t": "follow_light"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "undertow"}, {"t": "drowned_hands"}, {"t": "tide"}, {"t": "whirlpool"}, {"t": "follow_light"}, {"t": "summon", "id": "soul_wraith", "n": 2}]}]},
	"tidebound_hydra": {"name": "The Tidebound Hydra", "hp": 6000.0, "speed": 0.0, "radius": 52.0, "color": Color(0.35, 0.9, 0.65), "reward": 130, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "geysers"}, {"t": "three_breaths"}, {"t": "snapping_necks"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "geysers"}, {"t": "three_tides"}, {"t": "three_breaths"}, {"t": "venom_rain"}, {"t": "snapping_necks"}]}]},
	"casket_saint": {"name": "The Casket Saint", "hp": 6000.0, "speed": 60.0, "radius": 42.0, "color": Color(0.65, 0.95, 0.75), "reward": 130, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "pallbearers"}, {"t": "interment"}, {"t": "procession"}, {"t": "charge", "dmg": 20.0, "label": "THE COFFIN COMES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "pallbearers"}, {"t": "bound_to_your_grave"}, {"t": "interment"}, {"t": "open_graves"}, {"t": "procession"}, {"t": "charge", "dmg": 24.0, "label": "THE COFFIN COMES"}]}]},
	"rime_colossus": {"name": "The Rime Colossus", "hp": 6000.0, "speed": 45.0, "radius": 50.0, "color": Color(0.55, 0.82, 1.0), "reward": 130, "tall": 290.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "ice_breaks"}, {"t": "glacier_spikes"}, {"t": "slam", "dmg": 24.0, "radius": 110.0, "reach": 120.0, "n": 10, "speed": 200.0, "ring_dmg": 11.0, "wind": 0.8, "label": "THE FIST"}, {"t": "avalanche"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "ice_breaks"}, {"t": "hail"}, {"t": "glacier_spikes"}, {"t": "slam", "dmg": 26.0, "radius": 115.0, "reach": 125.0, "n": 14, "speed": 230.0, "ring_dmg": 12.0, "wind": 0.65, "repeat": 2, "label": "THE FISTS"}, {"t": "deep_freeze"}, {"t": "charge", "dmg": 24.0, "label": "IT ROLLS FORWARD"}, {"t": "avalanche"}]}]},
	"pale_huntress": {"name": "The Pale Huntress", "hp": 6000.0, "speed": 85.0, "radius": 34.0, "color": Color(0.7, 0.9, 1.0), "reward": 130, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "snares"}, {"t": "hunters_eye"}, {"t": "ricochet_arrows"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "snares"}, {"t": "split_arrow"}, {"t": "hunters_eye"}, {"t": "wolf_pack"}, {"t": "ricochet_arrows"}]}]},
	"frozen_choir": {"name": "The Frozen Choir", "hp": 6000.0, "speed": 35.0, "radius": 46.0, "color": Color(0.65, 0.85, 1.0), "reward": 130, "tall": 250.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "round_for_three"}, {"t": "hymn"}, {"t": "dissonance"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "round_for_three"}, {"t": "shatter_note"}, {"t": "hymn"}, {"t": "silence"}, {"t": "dissonance"}]}]},
	# --- two for each of the four last places
	"carrion_regent": {"name": "The Carrion Regent", "hp": 6000.0, "speed": 60.0, "radius": 38.0, "color": Color(0.72, 0.95, 0.3), "reward": 140, "tall": 275.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_feast"}, {"t": "censer"}, {"t": "the_flock"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_feast"}, {"t": "wing_shadow"}, {"t": "censer"}, {"t": "quarantine"}, {"t": "the_flock"}, {"t": "summon", "id": "carrion_rat", "n": 3}]}]},
	"bell_tyrant": {"name": "The Bell Tyrant", "hp": 6000.0, "speed": 45.0, "radius": 46.0, "color": Color(0.55, 0.95, 0.65), "reward": 140, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_clapper"}, {"t": "toll"}, {"t": "slam", "dmg": 24.0, "radius": 105.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE FIST TOLLS"}, {"t": "falling_bells"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_clapper"}, {"t": "the_echo"}, {"t": "toll"}, {"t": "slam", "dmg": 26.0, "radius": 105.0, "reach": 115.0, "n": 12, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "repeat": 2, "label": "THE FISTS TOLL"}, {"t": "twelve_strokes"}, {"t": "charge", "dmg": 24.0, "label": "THE BELL COMES DOWN"}, {"t": "falling_bells"}, {"t": "summon", "id": "toll_warden", "n": 1}]}]},
	"thousand_eye": {"name": "The Thousandfold Eye", "hp": 6000.0, "speed": 50.0, "radius": 44.0, "color": Color(0.75, 0.45, 1.0), "reward": 145, "tall": 205.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "iris"}, {"t": "many_gazes"}, {"t": "opening_eyes"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "iris"}, {"t": "tears"}, {"t": "many_gazes"}, {"t": "unblinking"}, {"t": "opening_eyes"}, {"t": "summon", "id": "prism_watcher", "n": 1}]}]},
	"gravewing": {"name": "Gravewing", "hp": 6000.0, "speed": 80.0, "radius": 44.0, "color": Color(0.7, 0.55, 1.0), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "bone_dive"}, {"t": "crystal_strafe"}, {"t": "charge", "dmg": 20.0, "label": "IT SWOOPS"}, {"t": "wing_gale"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "bone_dive"}, {"t": "tail_storm"}, {"t": "crystal_strafe"}, {"t": "charge", "dmg": 24.0, "label": "IT SWOOPS"}, {"t": "shatterfall"}, {"t": "wing_gale"}]}]},
	"hungering_maw": {"name": "The Hungering Maw", "hp": 6000.0, "speed": 38.0, "radius": 52.0, "color": Color(1.0, 0.25, 0.3), "reward": 145, "tall": 232.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "gnashing"}, {"t": "swallow"}, {"t": "rows_of_teeth"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "gnashing"}, {"t": "it_gives_back"}, {"t": "swallow"}, {"t": "digestion"}, {"t": "rows_of_teeth"}, {"t": "summon", "id": "blood_leech", "n": 2}]}]},
	"stitched_king": {"name": "The Flayed King", "hp": 6000.0, "speed": 65.0, "radius": 44.0, "color": Color(0.95, 0.4, 0.35), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "meat_hooks"}, {"t": "four_cleavers"}, {"t": "slam", "dmg": 24.0, "radius": 105.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HE HEAVES"}, {"t": "sutures"}, {"t": "charge", "dmg": 22.0, "label": "THE KING RUNS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "meat_hooks"}, {"t": "the_thread_tightens"}, {"t": "four_cleavers"}, {"t": "slam", "dmg": 26.0, "radius": 105.0, "reach": 115.0, "n": 12, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "repeat": 2, "label": "HE HEAVES"}, {"t": "come_apart"}, {"t": "charge", "dmg": 26.0, "label": "THE KING RUNS"}, {"t": "sutures"}, {"t": "summon", "id": "spine_spitter", "n": 2}]}]},
	"blind_archivist": {"name": "The Blind Archivist", "hp": 6000.0, "speed": 45.0, "radius": 38.0, "color": Color(1.0, 0.72, 0.35), "reward": 150, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "shelves_topple"}, {"t": "loose_pages"}, {"t": "redaction"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "shelves_topple"}, {"t": "spilled_ink"}, {"t": "loose_pages"}, {"t": "the_index"}, {"t": "redaction"}, {"t": "summon", "id": "ink_wraith", "n": 1}]}]},
	"wax_matriarch": {"name": "The Wax Matriarch", "hp": 6000.0, "speed": 50.0, "radius": 38.0, "color": Color(1.0, 0.82, 0.45), "reward": 150, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_fuse"}, {"t": "snuffed_candles"}, {"t": "dripping_wax"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_fuse"}, {"t": "candelabrum"}, {"t": "snuffed_candles"}, {"t": "wax_daughters"}, {"t": "dripping_wax"}, {"t": "summon", "id": "candle_monk", "n": 1}]}]},
	# --- three each for the Bone Dunes, the Crimson Cathedral and the Glimmering Deep
	"sun_king": {"name": "The Buried Sun-King", "hp": 6000.0, "speed": 50.0, "radius": 38.0, "color": Color(1.0, 0.78, 0.3), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "noon"}, {"t": "the_scarabs"}, {"t": "sarcophagi"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "noon"}, {"t": "burial_sand"}, {"t": "the_scarabs"}, {"t": "the_hourglass"}, {"t": "sarcophagi"}, {"t": "summon", "id": "ash_thrall", "n": 2}]}]},
	"ossuary_giant": {"name": "The Ossuary Giant", "hp": 6000.0, "speed": 45.0, "radius": 46.0, "color": Color(0.95, 0.82, 0.55), "reward": 145, "tall": 238.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "bone_hail"}, {"t": "skull_bowling"}, {"t": "slam", "dmg": 24.0, "radius": 105.0, "reach": 115.0, "n": 8, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE SKULLS COME DOWN"}, {"t": "spine_rows"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "bone_hail"}, {"t": "grave_march"}, {"t": "skull_bowling"}, {"t": "slam", "dmg": 26.0, "radius": 105.0, "reach": 115.0, "n": 12, "speed": 220.0, "ring_dmg": 11.0, "wind": 0.7, "repeat": 2, "label": "THE SKULLS COME DOWN"}, {"t": "rib_cage"}, {"t": "charge", "dmg": 24.0, "label": "A LANDSLIDE OF BONES"}, {"t": "spine_rows"}, {"t": "summon", "id": "carrion_rat", "n": 3}]}]},
	"sirocco": {"name": "The Sirocco", "hp": 6000.0, "speed": 80.0, "radius": 40.0, "color": Color(1.0, 0.62, 0.3), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "scimitars"}, {"t": "twisters"}, {"t": "sand_to_glass"}, {"t": "charge", "dmg": 20.0, "label": "THE WIND TURNS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "scimitars"}, {"t": "the_sand_swallows"}, {"t": "twisters"}, {"t": "mirages"}, {"t": "sand_to_glass"}, {"t": "summon", "id": "geode_golem", "n": 1}]}]},
	"red_cardinal": {"name": "The Red Cardinal", "hp": 6000.0, "speed": 55.0, "radius": 38.0, "color": Color(1.0, 0.16, 0.2), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "blood_tithe"}, {"t": "communion"}, {"t": "stained_glass"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "blood_tithe"}, {"t": "confessional"}, {"t": "communion"}, {"t": "hundred_bats"}, {"t": "stained_glass"}, {"t": "summon", "id": "forge_cultist", "n": 2}]}]},
	"thorn_abbess": {"name": "The Abbess of Thorns", "hp": 6000.0, "speed": 60.0, "radius": 38.0, "color": Color(0.9, 0.25, 0.42), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "thorn_maze"}, {"t": "the_lash"}, {"t": "rosary"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "thorn_maze"}, {"t": "scourge"}, {"t": "the_lash"}, {"t": "iron_maiden"}, {"t": "rosary"}, {"t": "summon", "id": "candle_monk", "n": 1}]}]},
	"grand_organist": {"name": "The Grand Organist", "hp": 6000.0, "speed": 48.0, "radius": 40.0, "color": Color(1.0, 0.42, 0.24), "reward": 145, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_pedals"}, {"t": "organ_pipes"}, {"t": "crescendo"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_pedals"}, {"t": "swell"}, {"t": "organ_pipes"}, {"t": "fugue"}, {"t": "crescendo"}, {"t": "summon", "id": "spawnling", "n": 3}]}]},
	"lantern_jaw": {"name": "Old Lanternjaw", "hp": 6000.0, "speed": 65.0, "radius": 50.0, "color": Color(0.35, 0.95, 0.9), "reward": 145, "tall": 240.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "needle_teeth"}, {"t": "snapping_jaws"}, {"t": "the_shoal"}, {"t": "charge", "dmg": 22.0, "label": "IT LUNGES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "needle_teeth"}, {"t": "bile"}, {"t": "snapping_jaws"}, {"t": "the_lure"}, {"t": "charge", "dmg": 26.0, "label": "IT LUNGES"}, {"t": "the_shoal"}, {"t": "summon", "id": "spine_spitter", "n": 2}]}]},
	"geode_queen": {"name": "The Geode Queen", "hp": 6000.0, "speed": 45.0, "radius": 42.0, "color": Color(0.4, 0.85, 1.0), "reward": 145, "tall": 268.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "behind_the_facets"}, {"t": "refraction"}, {"t": "crystal_bloom"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "behind_the_facets"}, {"t": "shard_wheel"}, {"t": "refraction"}, {"t": "resonance"}, {"t": "crystal_bloom"}, {"t": "summon", "id": "geode_golem", "n": 1}]}]},
	"moth_empress": {"name": "The Moth Empress", "hp": 6000.0, "speed": 70.0, "radius": 38.0, "color": Color(0.62, 1.0, 0.9), "reward": 145, "tall": 262.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "silk_rain"}, {"t": "wing_dust"}, {"t": "to_the_flame"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "silk_rain"}, {"t": "moonlit_dance"}, {"t": "wing_dust"}, {"t": "chrysalis"}, {"t": "to_the_flame"}, {"t": "summon", "id": "spore_shaman", "n": 1}]}]},
	# --- the six new places (2027-01-01)
	"wrecker_king": {"name": "The Wrecker King", "hp": 6000.0, "speed": 50.0, "radius": 38.0, "color": Color(0.55, 0.85, 0.95), "reward": 150, "tall": 255.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "false_lights"}, {"t": "the_anchor"}, {"t": "broadside"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HIS HOOK COMES DOWN"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "breakers"}, {"t": "false_lights"}, {"t": "boarding_hooks"}, {"t": "the_anchor"}, {"t": "broadside"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HIS HOOK COMES DOWN"}, {"t": "summon", "id": "drowned_mate", "n": 1}]}]},
	"old_barnacle": {"name": "Old Barnacle", "hp": 6000.0, "speed": 52.0, "radius": 44.0, "color": Color(0.95, 0.6, 0.45), "reward": 150, "tall": 230.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "pincers"}, {"t": "he_shuts_the_door"}, {"t": "barnacle_shot"}, {"t": "charge", "dmg": 18.0, "label": "HE SCUTTLES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "foam"}, {"t": "pincers"}, {"t": "under_the_sand"}, {"t": "he_shuts_the_door"}, {"t": "barnacle_shot"}, {"t": "charge", "dmg": 18.0, "label": "HE SCUTTLES"}]}]},
	"bog_mother": {"name": "The Bog Mother", "hp": 6000.0, "speed": 44.0, "radius": 44.0, "color": Color(0.72, 0.85, 0.35), "reward": 150, "tall": 225.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "her_tongue"}, {"t": "belly_flop"}, {"t": "spawn_clutch"}, {"t": "charge", "dmg": 18.0, "label": "SHE LUNGES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_reeds_close"}, {"t": "her_tongue"}, {"t": "marsh_gas"}, {"t": "belly_flop"}, {"t": "spawn_clutch"}, {"t": "charge", "dmg": 18.0, "label": "SHE LUNGES"}]}]},
	"last_ferryman": {"name": "The Last Ferryman", "hp": 6000.0, "speed": 50.0, "radius": 36.0, "color": Color(0.95, 0.8, 0.5), "reward": 150, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_pole"}, {"t": "pay_the_toll"}, {"t": "the_river_rises"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE POLE STRIKES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "his_lantern"}, {"t": "the_pole"}, {"t": "cast_off"}, {"t": "pay_the_toll"}, {"t": "the_river_rises"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "THE POLE STRIKES"}, {"t": "summon", "id": "reed_wicker", "n": 1}]}]},
	"salamander_queen": {"name": "The Salamander Queen", "hp": 6000.0, "speed": 54.0, "radius": 44.0, "color": Color(1.0, 0.45, 0.15), "reward": 150, "tall": 215.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "breath_of_the_mountain"}, {"t": "coiled_tail"}, {"t": "she_spits"}, {"t": "charge", "dmg": 18.0, "label": "SHE RUNS YOU DOWN"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "she_sheds"}, {"t": "breath_of_the_mountain"}, {"t": "wallow"}, {"t": "coiled_tail"}, {"t": "she_spits"}, {"t": "charge", "dmg": 18.0, "label": "SHE RUNS YOU DOWN"}]}]},
	"mountain_smith": {"name": "The Smith Under the Mountain", "hp": 6000.0, "speed": 44.0, "radius": 42.0, "color": Color(1.0, 0.5, 0.2), "reward": 150, "tall": 275.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "stand_behind_me"}, {"t": "eruption"}, {"t": "fault_lines"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HIS FIST"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_great_hammer"}, {"t": "stand_behind_me"}, {"t": "crust_breaks"}, {"t": "eruption"}, {"t": "fault_lines"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HIS FIST"}, {"t": "summon", "id": "ash_drake", "n": 1}]}]},
	"last_general": {"name": "The Last General", "hp": 6000.0, "speed": 54.0, "radius": 38.0, "color": Color(0.95, 0.5, 0.35), "reward": 150, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "loose"}, {"t": "the_cavalry"}, {"t": "rally_to_the_banner"}, {"t": "charge", "dmg": 18.0, "label": "HE CHARGES"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "earthworks"}, {"t": "loose"}, {"t": "single_combat"}, {"t": "the_cavalry"}, {"t": "rally_to_the_banner"}, {"t": "charge", "dmg": 18.0, "label": "HE CHARGES"}, {"t": "summon", "id": "trench_dead", "n": 1}]}]},
	"gravemaker": {"name": "The Gravemaker", "hp": 6000.0, "speed": 44.0, "radius": 42.0, "color": Color(0.9, 0.65, 0.4), "reward": 150, "tall": 275.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_ram"}, {"t": "lost_wheels"}, {"t": "shield_wall"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "IT COMES DOWN"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "scrap_rain"}, {"t": "the_ram"}, {"t": "it_falls_apart"}, {"t": "lost_wheels"}, {"t": "shield_wall"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "IT COMES DOWN"}]}]},
	"bell_keeper": {"name": "The Bell-Keeper", "hp": 6000.0, "speed": 46.0, "radius": 42.0, "color": Color(1.0, 0.8, 0.45), "reward": 150, "tall": 270.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_great_bell"}, {"t": "he_swings_the_rope"}, {"t": "his_beads"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HE STRIKES THE HOUR"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "down_the_steps"}, {"t": "the_great_bell"}, {"t": "not_a_sound"}, {"t": "he_swings_the_rope"}, {"t": "his_beads"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "HE STRIKES THE HOUR"}, {"t": "summon", "id": "step_pilgrim", "n": 1}]}]},
	"step_colossus": {"name": "What Guards the Steps", "hp": 6000.0, "speed": 42.0, "radius": 42.0, "color": Color(0.95, 0.85, 0.6), "reward": 150, "tall": 285.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "columns_fall"}, {"t": "its_tread"}, {"t": "the_old_face"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "STONE FALLS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "the_temple_falls"}, {"t": "columns_fall"}, {"t": "the_steps_shift"}, {"t": "its_tread"}, {"t": "the_old_face"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "STONE FALLS"}]}]},
	"clockmaker": {"name": "The Clockmaker", "hp": 6000.0, "speed": 52.0, "radius": 36.0, "color": Color(1.0, 0.85, 0.55), "reward": 150, "tall": 265.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "the_hour"}, {"t": "second_hand"}, {"t": "the_pendulum"}, {"t": "charge", "dmg": 18.0, "label": "HE IS SUDDENLY HERE"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "rewind"}, {"t": "the_hour"}, {"t": "escapement"}, {"t": "second_hand"}, {"t": "the_pendulum"}, {"t": "charge", "dmg": 18.0, "label": "HE IS SUDDENLY HERE"}, {"t": "summon", "id": "spring_spider", "n": 1}]}]},
	"iron_regent": {"name": "The Iron Regent", "hp": 6000.0, "speed": 44.0, "radius": 44.0, "color": Color(1.0, 0.65, 0.3), "reward": 150, "tall": 280.0,
		"phases": [
			{"below": 1.0, "cadence": 2.00, "patterns": [{"t": "pistons"}, {"t": "steam_valves"}, {"t": "thrown_gears"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "BOTH FISTS"}]},
			{"below": 0.55, "cadence": 1.50, "patterns": [{"t": "overpressure"}, {"t": "pistons"}, {"t": "the_press"}, {"t": "steam_valves"}, {"t": "thrown_gears"}, {"t": "slam", "dmg": 22.0, "radius": 95.0, "reach": 120.0, "n": 8, "speed": 210.0, "ring_dmg": 11.0, "wind": 0.7, "label": "BOTH FISTS"}, {"t": "summon", "id": "brass_soldier", "n": 1}]}]},
}

## Who may guard each floor theme (FloorsData order). The first ten are the home of three each; the others have two of their own and a guest.
const HOME: Array = [["gate_warden", "cinder_widow", "pyre_saint"], ["forge_titan", "bellows_drake", "brass_magistrate"], ["heart_tree", "antlered_hunger", "rot_matron"],
	["storm_archon", "eclipse_oracle", "comet_serpent"], ["god_king", "mirror_queen", "headsman"], ["abyss_priest", "tidebound_hydra", "casket_saint"], ["rime_colossus", "pale_huntress", "frozen_choir"],
	["sun_king", "ossuary_giant", "sirocco"], ["red_cardinal", "thorn_abbess", "grand_organist"], ["lantern_jaw", "geode_queen", "moth_empress"],
	["carrion_regent", "bell_tyrant", "headsman"], ["thousand_eye", "gravewing", "eclipse_oracle"], ["hungering_maw", "stitched_king", "rot_matron"], ["blind_archivist", "wax_matriarch", "brass_magistrate"],
	["wrecker_king", "old_barnacle", "abyss_priest"], ["bog_mother", "last_ferryman", "rot_matron"], ["salamander_queen", "mountain_smith", "bellows_drake"], ["last_general", "gravemaker", "headsman"],
	["bell_keeper", "step_colossus", "storm_archon"], ["clockmaker", "iron_regent", "brass_magistrate"]]
## Those of the six places that came last: all five of their moves are in BossMovesMore.
const NEW: Array[String] = ["wrecker_king", "old_barnacle", "bog_mother", "last_ferryman", "salamander_queen", "mountain_smith", "last_general", "gravemaker", "bell_keeper", "step_colossus", "clockmaker", "iron_regent"]

## Those whose paintings are in the game (all of them, unless some are still being made).
static var everyone: bool = false   ## the test bot needs no paintings
static func ready_ones(theme: int) -> Array:
	return (HOME[theme] as Array).filter(func(id: String) -> bool: return everyone or FileAccess.file_exists("res://art/bosses_real/%s/frames.json" % id))

static func ready_all() -> Array:
	return BOSSES.keys().filter(func(id: String) -> bool: return everyone or FileAccess.file_exists("res://art/bosses_real/%s/frames.json" % id))

static func get_def(id: String) -> Dictionary:
	return BOSSES.get(id, {}) as Dictionary
