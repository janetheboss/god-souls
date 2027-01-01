class_name BossMoves
extends RefCounted
## The signatures: five moves for each of the fifty bosses that nobody else has, made of Hazards (which warn, hurt and clean up
## after themselves) and of what the boss does with its own body (Boss.leap, bounce, vanish). MOVES says whose each is and what the
## warning over its head reads; `amp` is true from its second phase on: more, faster, twice.

## move -> [boss, label, seconds of wind-up]
const MOVES: Dictionary = {
	"cell": ["gate_warden", "THE CELL - FIND THE DOOR", 0.6], "thrown_key": ["gate_warden", "THE THROWN KEY", 0.6], "roll_call": ["gate_warden", "ROLL CALL", 0.7],
	"burning_web": ["cinder_widow", "BURNING WEB", 0.6], "ember_sacs": ["cinder_widow", "EMBER SACS", 0.5], "pounce": ["cinder_widow", "POUNCE", 0.55],
	"wheel_of_stakes": ["pyre_saint", "WHEEL OF STAKES", 0.7], "immolation": ["pyre_saint", "IMMOLATION - INTO THE CIRCLES", 0.6], "penance": ["pyre_saint", "PENANCE - KEEP MOVING", 0.5],
	"anvil": ["forge_titan", "THE ANVIL FALLS", 0.6], "slag_rivers": ["forge_titan", "RIVERS OF SLAG", 0.7], "three_blows": ["forge_titan", "THREE BLOWS", 0.6],
	"inhale": ["bellows_drake", "IT BREATHES IN", 0.4], "magma_balls": ["bellows_drake", "ROLLING MAGMA", 0.6], "vents": ["bellows_drake", "PRESSURE VENTS", 0.6],
	"scales": ["brass_magistrate", "THE SCALES TIP", 0.6], "cogs": ["brass_magistrate", "THE COGS TURN", 0.6], "clock_hands": ["brass_magistrate", "SENTENCE: THE CLOCK", 0.7],
	"root_rows": ["heart_tree", "THE ROOTS MARCH", 0.6], "heartbeat": ["heart_tree", "HEARTBEAT", 0.6], "stranglehold": ["heart_tree", "STRANGLEHOLD", 0.5],
	"ricochet": ["antlered_hunger", "IT WILL NOT STOP", 0.75], "dark_hunt": ["antlered_hunger", "THE LIGHT GOES OUT", 0.6], "bone_bloom": ["antlered_hunger", "BONE BLOOM", 0.55],
	"tongue": ["rot_matron", "THE TONGUE", 0.7], "hop_quake": ["rot_matron", "SHE HOPS", 0.5], "spore_clouds": ["rot_matron", "SPORES", 0.6],
	"pylons": ["storm_archon", "LIGHTNING RODS", 0.6], "thunder_dive": ["storm_archon", "THUNDER DIVE", 0.5], "storm_front": ["storm_archon", "THE STORM FRONT", 0.6],
	"eclipse": ["eclipse_oracle", "ECLIPSE - HIDE UNDER THE MOON", 0.6], "moons": ["eclipse_oracle", "THE MOONS TURN", 0.6], "gravity": ["eclipse_oracle", "GRAVITY WELLS", 0.6],
	"star_trail": ["comet_serpent", "STAR TRAIL", 0.6], "coil": ["comet_serpent", "THE COIL CLOSES", 0.6], "meteor_shower": ["comet_serpent", "METEOR SHOWER", 0.6],
	"decree": ["god_king", "ROYAL DECREE", 0.7], "crown_of_thorns": ["god_king", "CROWN OF THORNS", 0.6], "kneel": ["god_king", "KNEEL - DO NOT MOVE", 0.5],
	"reflections": ["mirror_queen", "REFLECTIONS", 0.6], "shard_beams": ["mirror_queen", "SHARDS OF LIGHT", 0.6], "mirror_mirror": ["mirror_queen", "MIRROR, MIRROR", 0.6],
	"guillotine": ["headsman", "GUILLOTINE", 0.6], "returning_axe": ["headsman", "THE AXE RETURNS", 0.6], "condemned": ["headsman", "CONDEMNED", 0.4],
	"tide": ["abyss_priest", "THE TIDE", 0.7], "whirlpool": ["abyss_priest", "WHIRLPOOL", 0.6], "follow_light": ["abyss_priest", "FOLLOW THE LIGHT", 0.6],
	"three_breaths": ["tidebound_hydra", "THREE BREATHS", 0.7], "venom_rain": ["tidebound_hydra", "VENOM RAIN", 0.6], "snapping_necks": ["tidebound_hydra", "SNAPPING NECKS", 0.5],
	"open_graves": ["casket_saint", "OPEN GRAVES", 0.6], "interment": ["casket_saint", "INTERMENT", 0.6], "procession": ["casket_saint", "THE PROCESSION", 0.6],
	"avalanche": ["rime_colossus", "AVALANCHE", 0.6], "glacier_spikes": ["rime_colossus", "GLACIER SPIKES", 0.6], "deep_freeze": ["rime_colossus", "DEEP FREEZE - COME CLOSE", 0.5],
	"ricochet_arrows": ["pale_huntress", "RICOCHET ARROWS", 0.6], "hunters_eye": ["pale_huntress", "THE HUNTRESS AIMS", 0.4], "wolf_pack": ["pale_huntress", "THE PACK RUNS", 0.6],
	"hymn": ["frozen_choir", "THE HYMN", 0.6], "dissonance": ["frozen_choir", "DISSONANCE", 0.6], "silence": ["frozen_choir", "BETWEEN THE NOTES", 0.6],
	"censer": ["carrion_regent", "THE CENSER SWINGS", 0.6], "the_flock": ["carrion_regent", "THE FLOCK", 0.6], "quarantine": ["carrion_regent", "QUARANTINE - STAY INSIDE", 0.6],
	"toll": ["bell_tyrant", "THE BELL TOLLS", 0.6], "falling_bells": ["bell_tyrant", "FALLING BELLS", 0.6], "twelve_strokes": ["bell_tyrant", "TWELVE STROKES", 0.6],
	"many_gazes": ["thousand_eye", "MANY GAZES", 0.7], "opening_eyes": ["thousand_eye", "EYES OPEN IN THE FLOOR", 0.6], "unblinking": ["thousand_eye", "IT STARES - BREAK ITS GAZE", 0.6],
	"crystal_strafe": ["gravewing", "CRYSTAL STRAFE", 0.6], "wing_gale": ["gravewing", "THE GALE", 0.6], "shatterfall": ["gravewing", "SHATTERFALL", 0.6],
	"swallow": ["hungering_maw", "IT SWALLOWS", 0.5], "rows_of_teeth": ["hungering_maw", "ROWS OF TEETH", 0.6], "digestion": ["hungering_maw", "DIGESTION - FIND DRY GROUND", 0.6],
	"four_cleavers": ["stitched_king", "FOUR CLEAVERS", 0.6], "sutures": ["stitched_king", "SUTURES", 0.6], "come_apart": ["stitched_king", "HE COMES APART", 0.6],
	"loose_pages": ["blind_archivist", "LOOSE PAGES", 0.6], "redaction": ["blind_archivist", "REDACTION", 0.6], "the_index": ["blind_archivist", "THE INDEX", 0.6],
	"snuffed_candles": ["wax_matriarch", "THE CANDLES GO OUT", 0.6], "dripping_wax": ["wax_matriarch", "DRIPPING WAX", 0.6], "wax_daughters": ["wax_matriarch", "WAX DAUGHTERS", 0.6],
	"the_scarabs": ["sun_king", "THE SCARABS WAKE", 0.6], "sarcophagi": ["sun_king", "SARCOPHAGI FALL", 0.6], "the_hourglass": ["sun_king", "THE HOURGLASS TURNS", 0.6],
	"skull_bowling": ["ossuary_giant", "HE BOWLS", 0.6], "spine_rows": ["ossuary_giant", "THE SPINE RISES", 0.6], "rib_cage": ["ossuary_giant", "THE RIBS CLOSE", 0.6],
	"twisters": ["sirocco", "TWISTERS", 0.6], "sand_to_glass": ["sirocco", "SAND TO GLASS", 0.6], "mirages": ["sirocco", "MIRAGES - TWO OF THEM LIE", 0.6],
	"communion": ["red_cardinal", "COMMUNION", 0.6], "stained_glass": ["red_cardinal", "LIGHT THROUGH STAINED GLASS", 0.6], "hundred_bats": ["red_cardinal", "HE IS A HUNDRED BATS", 0.5],
	"the_lash": ["thorn_abbess", "THE LASH", 0.6], "rosary": ["thorn_abbess", "THE ROSARY", 0.6], "iron_maiden": ["thorn_abbess", "THE IRON MAIDEN - FIND THE HINGE", 0.6],
	"organ_pipes": ["grand_organist", "THE PIPES SOUND", 0.6], "crescendo": ["grand_organist", "CRESCENDO", 0.6], "fugue": ["grand_organist", "FUGUE FOR TWO VOICES", 0.6],
	"snapping_jaws": ["lantern_jaw", "SNAP", 0.5], "the_shoal": ["lantern_jaw", "THE SHOAL", 0.6], "the_lure": ["lantern_jaw", "DO NOT FOLLOW THE LIGHT", 0.6],
	"refraction": ["geode_queen", "REFRACTION", 0.7], "crystal_bloom": ["geode_queen", "THE CRYSTALS BLOOM", 0.6], "resonance": ["geode_queen", "RESONANCE", 0.6],
	"wing_dust": ["moth_empress", "DUST FROM HER WINGS", 0.6], "to_the_flame": ["moth_empress", "MOTHS TO A FLAME", 0.6], "chrysalis": ["moth_empress", "CHRYSALIS", 0.6],
	# the rest is in BossMovesMore
	"antler_rake": ["antlered_hunger", "IT RAKES", 0.55], "the_herd": ["antlered_hunger", "THE HERD RUNS", 0.55],
	"she_retches": ["rot_matron", "SHE RETCHES", 0.55], "ring_of_rot": ["rot_matron", "THE ROT CLOSES IN", 0.55],
	"gates_drop": ["gate_warden", "THE GATES DROP", 0.55], "key_ring": ["gate_warden", "HE SHAKES HIS KEYS", 0.55],
	"on_her_thread": ["cinder_widow", "ON HER THREAD - STAY NEAR", 0.55], "brood_rain": ["cinder_widow", "HER BROOD FALLS", 0.55],
	"wings_of_fire": ["pyre_saint", "WINGS OF FIRE", 0.55], "last_sermon": ["pyre_saint", "THE LAST SERMON - GET BEHIND A STONE", 0.55],
	"quench": ["forge_titan", "QUENCHED", 0.55], "hammer_rain": ["forge_titan", "HAMMERS FALL", 0.55],
	"furnace_sweep": ["bellows_drake", "THE FURNACE OPENS", 0.55], "coal_belly": ["bellows_drake", "HOT COALS", 0.55],
	"weights": ["brass_magistrate", "THE WEIGHTS COME DOWN", 0.55], "verdict": ["brass_magistrate", "THE VERDICT - WITHIN OR WITHOUT", 0.55],
	"sap_tide": ["heart_tree", "THE SAP CRAWLS", 0.55], "branches_fall": ["heart_tree", "BOUGHS COME DOWN", 0.55],
	"forked_lightning": ["storm_archon", "FORKED LIGHTNING", 0.55], "eye_of_the_storm": ["storm_archon", "THE EYE OF THE STORM - STAY INSIDE", 0.55],
	"waning_moons": ["eclipse_oracle", "THE MOONS WANE", 0.55], "black_sun": ["eclipse_oracle", "BLACK SUN - GET BEHIND A STONE", 0.55],
	"the_loop": ["comet_serpent", "THE LOOP", 0.55], "tail_lash": ["comet_serpent", "ITS TAIL", 0.55],
	"his_swords_fall": ["god_king", "HIS SWORDS FALL", 0.55], "iron_court": ["god_king", "THE COURT CLOSES", 0.55],
	"broken_glass": ["mirror_queen", "BROKEN GLASS", 0.55], "false_queen": ["mirror_queen", "THE OTHER QUEEN", 0.55],
	"the_block": ["headsman", "ON THE BLOCK", 0.55], "long_swing": ["headsman", "THE LONG SWING", 0.55],
	"undertow": ["abyss_priest", "UNDERTOW", 0.55], "drowned_hands": ["abyss_priest", "DROWNED HANDS", 0.55],
	"geysers": ["tidebound_hydra", "GEYSERS", 0.55], "three_tides": ["tidebound_hydra", "THREE TIDES", 0.55],
	"pallbearers": ["casket_saint", "THE PALLBEARERS", 0.55], "bound_to_your_grave": ["casket_saint", "BOUND TO YOUR GRAVE", 0.55],
	"ice_breaks": ["rime_colossus", "THE ICE BREAKS", 0.55], "hail": ["rime_colossus", "HAIL", 0.55],
	"snares": ["pale_huntress", "SNARES", 0.55], "split_arrow": ["pale_huntress", "THE SPLIT ARROW", 0.55],
	"round_for_three": ["frozen_choir", "A ROUND FOR THREE", 0.55], "shatter_note": ["frozen_choir", "THE HIGH NOTE - GET BEHIND THE ICE", 0.55],
	"the_feast": ["carrion_regent", "THE FEAST", 0.55], "wing_shadow": ["carrion_regent", "SOMETHING PASSES OVER", 0.55],
	"the_clapper": ["bell_tyrant", "THE CLAPPER SWINGS", 0.55], "the_echo": ["bell_tyrant", "THE ECHO RETURNS", 0.55],
	"iris": ["thousand_eye", "THE IRIS", 0.55], "tears": ["thousand_eye", "IT WEEPS", 0.55],
	"bone_dive": ["gravewing", "IT FALLS ON YOU", 0.55], "tail_storm": ["gravewing", "ITS TAIL COMES ROUND", 0.55],
	"gnashing": ["hungering_maw", "IT GNASHES", 0.55], "it_gives_back": ["hungering_maw", "IT GIVES SOMETHING BACK", 0.55],
	"meat_hooks": ["stitched_king", "MEAT HOOKS", 0.55], "the_thread_tightens": ["stitched_king", "THE THREAD TIGHTENS - STAY NEAR", 0.55],
	"shelves_topple": ["blind_archivist", "THE SHELVES TOPPLE", 0.55], "spilled_ink": ["blind_archivist", "SPILLED INK", 0.55],
	"the_fuse": ["wax_matriarch", "THE FUSE", 0.55], "candelabrum": ["wax_matriarch", "THE CANDELABRUM TURNS", 0.55],
	"noon": ["sun_king", "NOON - FIND SHADE", 0.55], "burial_sand": ["sun_king", "THE SAND POURS IN", 0.55],
	"bone_hail": ["ossuary_giant", "IT RAINS BONES", 0.55], "grave_march": ["ossuary_giant", "SOMETHING DIGS", 0.55],
	"scimitars": ["sirocco", "SCIMITARS OF WIND", 0.55], "the_sand_swallows": ["sirocco", "THE SAND SWALLOWS", 0.55],
	"blood_tithe": ["red_cardinal", "THE TITHE", 0.55], "confessional": ["red_cardinal", "THE CONFESSIONAL", 0.55],
	"thorn_maze": ["thorn_abbess", "HEDGES OF THORN", 0.55], "scourge": ["thorn_abbess", "THE SCOURGE", 0.55],
	"the_pedals": ["grand_organist", "THE PEDALS", 0.55], "swell": ["grand_organist", "THE SWELL", 0.55],
	"needle_teeth": ["lantern_jaw", "NEEDLE TEETH", 0.55], "bile": ["lantern_jaw", "BILE", 0.55],
	"behind_the_facets": ["geode_queen", "EVERY FACET SHINES - GET BEHIND ONE", 0.55], "shard_wheel": ["geode_queen", "THE SHARD WHEEL", 0.55],
	"silk_rain": ["moth_empress", "SILK RAIN - STAY NEAR", 0.55], "moonlit_dance": ["moth_empress", "DANCE IN THE MOONLIGHT", 0.55],
	"false_lights": ["wrecker_king", "FALSE LIGHTS - ONE IS A HARBOUR", 0.55], "the_anchor": ["wrecker_king", "THE ANCHOR", 0.55], "broadside": ["wrecker_king", "BROADSIDE", 0.55], "breakers": ["wrecker_king", "BREAKERS", 0.55], "boarding_hooks": ["wrecker_king", "BOARDING HOOKS", 0.55],
	"pincers": ["old_barnacle", "PINCERS", 0.55], "he_shuts_the_door": ["old_barnacle", "HE SHUTS HIS DOOR", 0.55], "barnacle_shot": ["old_barnacle", "BARNACLES", 0.55], "foam": ["old_barnacle", "FOAM", 0.55], "under_the_sand": ["old_barnacle", "UNDER THE SAND", 0.55],
	"her_tongue": ["bog_mother", "HER TONGUE", 0.55], "belly_flop": ["bog_mother", "SHE JUMPS", 0.55], "spawn_clutch": ["bog_mother", "HER SPAWN", 0.55], "the_reeds_close": ["bog_mother", "THE REEDS CLOSE", 0.55], "marsh_gas": ["bog_mother", "MARSH GAS", 0.55],
	"the_pole": ["last_ferryman", "THE POLE", 0.55], "pay_the_toll": ["last_ferryman", "PAY THE TOLL", 0.55], "the_river_rises": ["last_ferryman", "THE RIVER RISES", 0.55], "his_lantern": ["last_ferryman", "STAY IN HIS LIGHT", 0.55], "cast_off": ["last_ferryman", "CAST OFF - STAY NEAR", 0.55],
	"breath_of_the_mountain": ["salamander_queen", "BREATH OF THE MOUNTAIN", 0.55], "coiled_tail": ["salamander_queen", "HER TAIL COILS", 0.55], "she_spits": ["salamander_queen", "SHE SPITS", 0.55], "she_sheds": ["salamander_queen", "SHE SHEDS HER SKIN", 0.55], "wallow": ["salamander_queen", "SHE WALLOWS", 0.55],
	"stand_behind_me": ["mountain_smith", "THE MOUNTAIN OPENS - GET BEHIND A PILLAR", 0.55], "eruption": ["mountain_smith", "ERUPTION", 0.55], "fault_lines": ["mountain_smith", "FAULT LINES", 0.55], "the_great_hammer": ["mountain_smith", "THE GREAT HAMMER", 0.55], "crust_breaks": ["mountain_smith", "THE CRUST BREAKS", 0.55],
	"loose": ["last_general", "LOOSE!", 0.55], "the_cavalry": ["last_general", "THE CAVALRY", 0.55], "rally_to_the_banner": ["last_general", "RALLY TO THE BANNER", 0.55], "earthworks": ["last_general", "EARTHWORKS", 0.55], "single_combat": ["last_general", "SINGLE COMBAT - STAY NEAR", 0.55],
	"the_ram": ["gravemaker", "THE RAM", 0.55], "lost_wheels": ["gravemaker", "LOST WHEELS", 0.55], "shield_wall": ["gravemaker", "SHIELD WALL", 0.55], "scrap_rain": ["gravemaker", "SCRAP RAIN", 0.55], "it_falls_apart": ["gravemaker", "IT FALLS APART", 0.55],
	"the_great_bell": ["bell_keeper", "THE GREAT BELL", 0.55], "he_swings_the_rope": ["bell_keeper", "HE SWINGS THE ROPE", 0.55], "his_beads": ["bell_keeper", "HIS BEADS", 0.55], "down_the_steps": ["bell_keeper", "DOWN THE STEPS", 0.55], "not_a_sound": ["bell_keeper", "NOT A SOUND - STAND STILL", 0.55],
	"columns_fall": ["step_colossus", "COLUMNS FALL", 0.55], "its_tread": ["step_colossus", "ITS TREAD", 0.55], "the_old_face": ["step_colossus", "THE OLD FACE LOOKS", 0.55], "the_temple_falls": ["step_colossus", "THE TEMPLE FALLS - GET BEHIND A STONE", 0.55], "the_steps_shift": ["step_colossus", "THE STEPS SHIFT", 0.55],
	"the_hour": ["clockmaker", "THE HOUR STRIKES", 0.55], "second_hand": ["clockmaker", "THE SECOND HAND", 0.55], "the_pendulum": ["clockmaker", "THE PENDULUM", 0.55], "rewind": ["clockmaker", "REWIND", 0.55], "escapement": ["clockmaker", "TICK, TOCK", 0.55],
	"pistons": ["iron_regent", "PISTONS", 0.55], "steam_valves": ["iron_regent", "STEAM", 0.55], "thrown_gears": ["iron_regent", "THROWN GEARS", 0.55], "overpressure": ["iron_regent", "OVERPRESSURE - COME CLOSE", 0.55], "the_press": ["iron_regent", "THE PRESS", 0.55],
}

## Those written here: three of each old boss.
static var BORN: Dictionary = {}
static func _static_init() -> void:
	var of_him := {}
	for m: String in MOVES:
		var who: String = MOVES[m][0]
		of_him[who] = (of_him.get(who, 0) as int) + 1
		if of_him[who] <= 3 and not BossesData.NEW.has(who): BORN[m] = true

static func of(boss: String) -> Array:
	return MOVES.keys().filter(func(m: String) -> bool: return MOVES[m][0] == boss)

static func cast(b: Boss, p: Node2D, id: String, amp: bool) -> void:
	var rm := b.get_parent()
	var a := b.arena
	var mid := a.get_center()
	var me := b.global_position
	var him := p.global_position
	var to := (him - me).normalized() if him != me else Vector2.RIGHT
	var ang := to.angle()
	var c: Color = b.def.color
	var put := func(at: Vector2, k: String, d: Dictionary) -> Hazard:
		if not d.has("col"): d["col"] = c
		return Hazard.cast(rm, at, k, d, b)
	var spot := func(edge: float = 90.0) -> Vector2: return a.position + Vector2(randf_range(edge, a.size.x - edge), randf_range(edge, a.size.y - edge))
	var rnd := func() -> float: return randf() * TAU
	if not BORN.has(id): return BossMovesMore.cast(b, p, id, amp, put, spot)
	match id:
		# --- the Warden of the Sealed Gate: bars, keys, chains
		"cell":
			put.call(him, "cage", {"skin": "iron", "warn": 0.8, "dur": 4.2, "r0": 210.0, "r1": 74.0, "gap": [rnd.call(), 0.55], "turn": 0.8 if not amp else 1.25, "dmg": 16.0})
			put.call(him, "circle", {"warn": 4.7, "dur": 0.4, "r": 92.0, "dmg": 24.0})   # whoever has not found the door by then
		"thrown_key":
			for i in 3 if amp else 1:
				put.call(me, "fling", {"skin": "key", "warn": 0.35 + 0.2 * i, "dur": 1.5, "d": to.rotated(0.5 * (i - 1) if amp else 0.0), "len": 540.0, "curve": 26.0 if i % 2 == 0 else -26.0, "r": 34.0, "dmg": 18.0})
		"roll_call":
			for set_i in 2:
				for i in 3:
					put.call(Vector2(a.position.x, a.position.y + a.size.y * (i * 2 + set_i + 0.5) / 6.0), "beam", {"warn": 1.0 + set_i * (0.9 if amp else 1.15), "dur": 0.3, "len": a.size.x, "w": a.size.y / 6.0 - 12.0, "dmg": 20.0})
		# --- the Cinder Widow: threads, eggs, a leap
		"burning_web":
			for i in 7 if amp else 5:
				var th: float = rnd.call()
				var o := him + Vector2.from_angle(rnd.call()) * randf_range(0.0, 170.0)
				put.call(o - Vector2.from_angle(th) * 700.0, "beam", {"warn": 1.1, "dur": 2.6, "a0": th, "len": 1400.0, "w": 15.0, "dmg": 13.0, "col": Color(1.0, 0.5, 0.15)})
		"ember_sacs":
			for i in 9 if amp else 6:
				put.call(him + Vector2.from_angle(rnd.call()) * randf_range(90.0, 230.0) if i % 2 == 0 else spot.call(), "mine", {"warn": 0.8 + 0.1 * i, "dur": 3.0, "r": 20.0, "n": 8 if amp else 6, "dmg": 11.0})
		"pounce":
			b.leap(him, 0.75, 190.0, func() -> void:
				put.call(b.global_position, "circle", {"warn": 0.02, "dur": 0.4, "r": 125.0, "dmg": 24.0})
				for i in 8:
					put.call(b.global_position + Vector2.from_angle(TAU * i / 8.0) * 190.0, "circle", {"warn": 0.4, "dur": 3.2, "r": 42.0, "dmg": 7.0, "effect": "chill", "col": Color(0.8, 0.75, 0.7)}))
			put.call(him, "circle", {"warn": 0.75, "dur": 0.05, "r": 125.0, "dmg": 0.0})
			if amp: b.later(1.5, func() -> void: cast(b, p, "pounce", false))
		# --- the Pyre Saint: fire that turns, fire everywhere, fire that follows
		"wheel_of_stakes":
			put.call(me, "beam", {"from": b, "warn": 1.0, "dur": 5.0, "n": 4 if amp else 3, "a0": ang + 0.6, "spin": 0.62 if randf() < 0.5 else -0.62, "len": 760.0, "w": 34.0, "skip": 40.0, "dmg": 16.0})
		"immolation":
			var safe: Array = []
			for i in 2:
				safe.append([spot.call(150.0), 92.0 if not amp else 78.0])
			put.call(mid, "doom", {"warn": 2.1 if not amp else 1.8, "dur": 0.55, "box": a, "safe": safe, "dmg": 34.0})
		"penance":
			for i in 14 if amp else 10:
				b.later(0.3 * i, func() -> void: put.call(p.global_position, "circle", {"warn": 0.65, "dur": 2.4, "r": 48.0, "dmg": 11.0}))
		# --- the Forge Titan: weight
		"anvil":
			put.call(him, "circle", {"skin": "", "mark": true, "warn": 1.2, "lock": 0.5, "dur": 0.4, "r": 120.0, "dmg": 28.0, "effect": "stun"})
			b.later(1.25, func() -> void:
				var g0: float = rnd.call()
				for i in 2 if amp else 1:
					put.call(b.last_mark, "ring", {"warn": 0.05 + 0.6 * i, "dur": 2.4, "v": 230.0, "r0": 60.0, "thick": 28.0, "gaps": [[g0 + i, 0.42], [g0 + 2.1 + i, 0.42], [g0 + 4.2 + i, 0.42]], "dmg": 15.0}))
			b.last_mark = him
		"slag_rivers":
			var free := randi() % 5
			for i in 5:
				if i != free and (amp or i != (free + 2) % 5):
					put.call(Vector2(a.position.x + a.size.x * (i + 0.5) / 5.0, mid.y), "box", {"warn": 1.3, "dur": 3.2, "size": Vector2(a.size.x / 5.0 - 40.0, a.size.y), "dmg": 13.0, "tick": 0.6})
		"three_blows":
			for i in 4 if amp else 3:
				var g: float = rnd.call()
				put.call(me, "ring", {"from": b, "warn": 0.5 + 0.75 * i, "dur": 3.0, "v": 260.0, "r0": 50.0, "thick": 30.0, "gaps": [[g, 0.5], [g + PI, 0.5]], "dmg": 17.0})
		# --- the Bellows Drake: breath
		"inhale":
			put.call(me + to * 60.0, "well", {"warn": 0.2, "dur": 1.5, "pull": 150.0 if not amp else 200.0, "reach": 900.0, "r": 26.0, "dmg": 6.0})
			b.later(1.0, func() -> void:
				var d := (p.global_position - b.global_position).angle()
				put.call(b.global_position, "cone", {"warn": 0.75, "dur": 0.9, "a0": d, "arc": 1.5 if amp else 1.15, "len": 430.0, "dmg": 26.0, "tick": 0.5}))
		"magma_balls":
			for i in 5 if amp else 3:
				put.call(me + to.rotated((i - 1.0) * 0.6) * 50.0, "ball", {"warn": 0.5 + 0.15 * i, "dur": 6.5, "v": to.rotated((i - 1.0) * 0.6) * 300.0, "r": 26.0, "bounce": 4, "box": a, "dmg": 17.0, "skin": "stone"})
		"vents":
			for beat in 3 if amp else 2:
				for y in 4:
					for x in 7:
						if (x + y) % 2 == beat % 2:
							put.call(a.position + Vector2(a.size.x * (x + 0.5) / 7.0, a.size.y * (y + 0.5) / 4.0), "circle", {"warn": 1.0 + beat * 0.85, "dur": 0.42, "r": 70.0, "dmg": 18.0})
		# --- the Brass Magistrate: measure
		"scales":
			var first := 1.0 if randf() < 0.5 else -1.0
			for i in 4 if amp else 2:
				var side := first * (1.0 if i % 2 == 0 else -1.0)
				if i < 2: put.call(mid + Vector2(a.size.x * 0.25 * side, 0), "box", {"warn": 1.2 + 0.95 * i, "dur": 0.3, "size": Vector2(a.size.x * 0.5, a.size.y), "dmg": 26.0})
				else: put.call(mid + Vector2(0, a.size.y * 0.25 * side), "box", {"warn": 1.2 + 0.95 * i, "dur": 0.3, "size": Vector2(a.size.x, a.size.y * 0.5), "dmg": 26.0})
		"cogs":
			put.call(me, "orbit", {"warn": 0.7, "dur": 5.0, "n": 5 if amp else 4, "rr": 24.0, "r0": 60.0, "r1": 620.0, "spin": 1.5, "two": amp, "dmg": 15.0})
		"clock_hands":
			var a0 := (him - mid).angle() + PI
			put.call(mid, "beam", {"warn": 1.1, "dur": 5.2, "a0": a0, "spin": 1.15, "len": 760.0, "w": 34.0, "dmg": 17.0})
			put.call(mid, "beam", {"warn": 1.1, "dur": 5.2, "a0": a0 + 0.9, "spin": -0.6 if not amp else -1.0, "len": 380.0, "w": 46.0, "dmg": 17.0})
		# --- the Heart-Tree: rooted, so the room moves
		"root_rows":
			for i in 3 if amp else 2:
				var g1 := randf_range(-a.size.y * 0.32, a.size.y * 0.32)
				var side2 := 1.0 if (i % 2 == 0) else -1.0
				put.call(Vector2(a.position.x if side2 > 0.0 else a.end.x, mid.y), "wall", {"skin": "thorn", "warn": 0.9 + 1.15 * i, "dur": a.size.x / 250.0, "v": Vector2(250.0 * side2, 0), "len": a.size.y, "thick": 34.0, "gaps": [[g1 * side2, 78.0]], "dmg": 17.0, "col": Color(0.55, 0.95, 0.3)})
		"heartbeat":
			for i in 7 if amp else 5:
				put.call(me, "ring", {"warn": 0.4 + (0.55 if i % 2 == 1 else 0.85) * 0.5 + 0.62 * i, "dur": 3.4, "v": 215.0, "r0": 50.0, "thick": 20.0, "gaps": [[ang + sin(i * 1.7) * 0.9, 0.34]], "dmg": 11.0, "col": Color(1.0, 0.2, 0.25)})
		"stranglehold":
			put.call(him, "circle", {"skin": "thorn", "mark": true, "warn": 1.2, "lock": 0.45, "dur": 0.4, "r": 66.0, "dmg": 8.0, "effect": "root", "col": Color(0.55, 0.95, 0.3)})
			b.last_mark = him
			b.later(1.25, func() -> void:
				for i in 8:
					put.call(b.last_mark + Vector2.from_angle(TAU * i / 8.0) * 120.0, "circle", {"skin": "thorn", "warn": 0.35 + 0.05 * i, "dur": 0.45, "r": 50.0, "dmg": 13.0, "col": Color(0.55, 0.95, 0.3)})
				put.call(b.last_mark, "circle", {"skin": "thorn", "warn": 1.45, "dur": 0.45, "r": 86.0, "dmg": 18.0, "col": Color(0.55, 0.95, 0.3)}))
		# --- the Antlered Hunger: the hunt
		"ricochet":
			b.bounce(to, 760.0 if amp else 660.0, 5 if amp else 3, 22.0)
		"dark_hunt":
			put.call(him, "light", {"warn": 0.4, "dur": 4.4, "r": 250.0, "v": (mid - him).limit_length(70.0), "box": a, "dmg": 0.0, "col": Color(0.9, 0.85, 0.7)})
			for i in 7 if amp else 5:
				b.later(0.7 + 0.62 * i, func() -> void:
					var th: float = rnd.call()
					put.call(p.global_position - Vector2.from_angle(th) * 460.0, "beam", {"warn": 0.62, "dur": 0.22, "a0": th, "len": 920.0, "w": 62.0, "dmg": 19.0, "col": Color(1.0, 0.25, 0.2)}))
		"bone_bloom":
			for k in 5 if amp else 3:
				var dir := to.rotated((k - (2.0 if amp else 1.0)) * 0.5)
				for i in 9:
					put.call(me + dir * (90.0 + 68.0 * i), "circle", {"skin": "bone", "warn": 0.45 + 0.09 * i, "dur": 0.45, "r": 42.0, "dmg": 16.0, "col": Color(0.95, 0.88, 0.7)})
		# --- the Rot Matron: weight and slime
		"tongue":
			put.call(me, "beam", {"warn": 0.55, "dur": 0.25, "a0": ang, "len": 620.0, "w": 44.0, "dmg": 10.0, "col": Color(1.0, 0.45, 0.5), "then": func() -> void:
				var h := p as Player
				if h != null: h.drag(b.global_position + (h.global_position - b.global_position).normalized() * 105.0 - h.global_position)
				put.call(b.global_position, "circle", {"warn": 0.6, "dur": 0.4, "r": 165.0, "dmg": 26.0})})
			if amp: b.later(0.9, func() -> void: put.call(b.global_position, "beam", {"warn": 0.5, "dur": 0.25, "a0": (p.global_position - b.global_position).angle(), "len": 620.0, "w": 44.0, "dmg": 14.0, "col": Color(1.0, 0.45, 0.5)}))
		"hop_quake":
			for i in 4 if amp else 3:
				b.later(1.05 * i, func() -> void:
					var at := p.global_position
					put.call(at, "circle", {"warn": 0.7, "dur": 0.4, "r": 118.0, "dmg": 22.0})
					b.leap(at, 0.7, 230.0, func() -> void: put.call(b.global_position, "ring", {"warn": 0.02, "dur": 1.5, "v": 260.0, "r0": 70.0, "thick": 22.0, "gaps": [[randf() * TAU, 0.6], [randf() * TAU, 0.6]], "dmg": 12.0})))
		"spore_clouds":
			for i in 6 if amp else 4:
				put.call(me + Vector2.from_angle(TAU * i / 5.0) * 70.0, "ball", {"warn": 0.6, "dur": 7.0, "v": Vector2.from_angle(TAU * i / 5.0) * 92.0, "home": 0.9, "r": 40.0, "bounce": 99, "dmg": 11.0, "tick": 0.7, "col": Color(0.6, 0.9, 0.2)})
		# --- the Storm Archon: the sky
		"pylons":
			var ps: Array = []
			var n := 5 if amp else 4
			for i in n:
				ps.append(mid + Vector2.from_angle(TAU * i / n + 0.4) * Vector2(420.0, 230.0))
				put.call(ps[i], "circle", {"skin": "storm", "warn": 0.8, "dur": 0.4, "r": 46.0, "dmg": 14.0})
			for i in n * 2:
				put.call(mid, "line", {"skin": "storm", "warn": 1.2 + 0.42 * i, "dur": 0.75, "a": ps[i % n], "b": ps[(i * 2 + 2) % n] if ps[i % n] != ps[(i * 2 + 2) % n] else ps[(i + 1) % n], "w": 30.0, "dmg": 18.0})
		"thunder_dive":
			b.vanish(2.9 if not amp else 3.5)
			for i in 6 if amp else 5:
				b.later(0.35 + 0.5 * i, func() -> void: put.call(p.global_position, "circle", {"skin": "storm", "warn": 0.62, "dur": 0.35, "r": 72.0, "dmg": 18.0}))
			b.later(2.6 if not amp else 3.2, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"skin": "storm", "warn": 0.7, "dur": 0.4, "r": 150.0, "dmg": 28.0, "effect": "stun"})
				b.later(0.3, func() -> void: 
					b.global_position = at.clamp(a.position + Vector2(60, 90), a.end - Vector2(60, 40))
					Stage.jumped(b)))
		"storm_front":
			var way := randf() < 0.5
			var skip_y := randi() % 5
			for i in 11:
				for j in 5:
					if j != skip_y:
						put.call(a.position + Vector2(a.size.x * ((i if way else 10 - i) + 0.5) / 11.0, a.size.y * (j + 0.5) / 5.0), "circle", {"skin": "storm", "warn": 0.7 + 0.24 * i, "dur": 0.3, "r": 56.0, "dmg": 17.0})
				if i % 4 == 3: skip_y = clampi(skip_y + (1 if randf() < 0.5 else -1), 0, 4)
		# --- the Eclipse Oracle: moons
		"eclipse":
			var o2: Vector2 = spot.call(200.0)
			put.call(mid, "doom", {"warn": 3.0 if not amp else 2.6, "dur": 0.6, "box": a, "safe": [[o2, 86.0, Vector2.from_angle(rnd.call()) * (110.0 if not amp else 160.0)]], "dmg": 36.0, "col": Color(1.0, 0.8, 0.35)})
		"moons":
			put.call(me, "orbit", {"on": b, "warn": 0.7, "dur": 7.0, "n": 4 if not amp else 6, "rr": 21.0, "r0": 150.0, "sway": 55.0, "spin": 1.35, "two": true, "dmg": 14.0, "col": Color(0.85, 0.88, 1.0)})
		"gravity":
			for i in 3 if amp else 2:
				var w0: Vector2 = spot.call(170.0)
				put.call(w0, "well", {"warn": 0.9, "dur": 4.4, "pull": 105.0, "reach": 420.0, "r": 40.0, "dmg": 16.0, "tick": 0.6})
				for j in 10:
					b.later(1.0 + 0.38 * j, func() -> void:
						var d3 := Vector2.from_angle(randf() * TAU)
						Projectile.spawn(rm, w0 + d3 * 330.0, -d3 * 210.0, 10.0, c, true).life = 1.6)
		# --- the Comet Serpent: it never holds still
		"star_trail":
			for i in 4 if amp else 3:
				b.later(0.95 * i, func() -> void:
					var from := b.global_position
					var d4 := (p.global_position - from).normalized()
					var end := (from + d4 * 760.0).clamp(a.position + Vector2(60, 80), a.end - Vector2(60, 50))
					put.call(from, "beam", {"warn": 0.55, "dur": 2.4, "a0": d4.angle(), "len": from.distance_to(end), "w": 40.0, "dmg": 15.0, "col": Color(0.6, 0.75, 1.0)})
					b.later(0.5, func() -> void: b.leap(end, 0.3, 30.0, Callable())))
		"coil":
			put.call(him, "orbit", {"on": null, "warn": 0.9, "dur": 4.6, "n": 15 if not amp else 18, "rr": 17.0, "r0": 270.0, "r1": 66.0, "a0": rnd.call(), "spin": 0.7, "dmg": 13.0, "col": Color(0.6, 0.75, 1.0)})
			b.later(5.6, func() -> void: put.call(him, "circle", {"warn": 0.5, "dur": 0.4, "r": 90.0, "dmg": 18.0}))
		"meteor_shower":
			for i in 26 if amp else 17:
				var at2: Vector2 = spot.call(60.0) if i % 3 != 0 else him + Vector2.from_angle(rnd.call()) * randf_range(0.0, 150.0)
				put.call(at2, "circle", {"warn": 0.8 + 0.16 * i, "dur": 0.42, "r": randf_range(52.0, 88.0), "dmg": 18.0})
		# --- the God-King: commands
		"decree":
			for turn in 2:
				var free2 := randi() % 5
				for i in 5:
					if i == free2: continue
					if turn == 0: put.call(Vector2(a.position.x + a.size.x * (i + 0.5) / 5.0, a.position.y), "beam", {"warn": 1.15, "dur": 0.35, "a0": PI * 0.5, "len": a.size.y, "w": a.size.x / 5.0 - 14.0, "dmg": 18.0})
					else: put.call(Vector2(a.position.x, a.position.y + a.size.y * (i + 0.5) / 5.0), "beam", {"warn": 2.35 if not amp else 1.95, "dur": 0.35, "a0": 0.0, "len": a.size.x, "w": a.size.y / 5.0 - 14.0, "dmg": 18.0})
		"crown_of_thorns":
			var n2 := 12 if amp else 8
			for i in n2:
				b.later(0.14 * i, func() -> void: put.call(b.global_position + Vector2.from_angle(TAU * i / n2) * 95.0, "ball", {"warn": 1.5, "dur": 2.2, "v": (p.global_position - (b.global_position + Vector2.from_angle(TAU * i / n2) * 95.0)).normalized() * 520.0, "r": 15.0, "dmg": 14.0, "col": Color(1.0, 0.75, 0.3)}))
		"kneel":
			put.call(mid, "still", {"warn": 1.0, "dur": 1.3, "dmg": 20.0, "tick": 0.8})
			if amp: put.call(mid, "still", {"warn": 3.0, "dur": 1.0, "dmg": 20.0, "tick": 0.8})
		# --- the Mirror Queen: more of everything
		"reflections":
			for i in 5 if amp else 3:
				var at3: Vector2 = spot.call(110.0)
				b.image(at3, 3.6)
				for s in 2:
					b.later(0.9 + 0.5 * i + 1.4 * s, func() -> void:
						var d5 := (p.global_position - at3).normalized()
						for k in 3: Projectile.spawn(rm, at3, d5.rotated((k - 1) * 0.22) * 330.0, 12.0, c, true))
		"shard_beams":
			for i in 3 if amp else 2:
				var pos := me
				var d6 := to.rotated(0.5 * (i - 0.5) if not amp else 0.5 * (i - 1))
				for k in 4:   # it breaks on the walls
					var end2 := _edge(a, pos, d6)
					put.call(mid, "line", {"warn": 1.05 + 0.12 * k, "dur": 0.55, "a": pos, "b": end2, "w": 26.0, "dmg": 20.0, "col": Color(0.9, 0.8, 1.0)})
					if end2.x <= a.position.x + 1.0 or end2.x >= a.end.x - 1.0: d6.x = -d6.x
					else: d6.y = -d6.y
					pos = end2
		"mirror_mirror":
			for i in 16 if amp else 11:
				b.later(0.32 * i, func() -> void:
					var img := mid * 2.0 - p.global_position
					put.call(img, "circle", {"warn": 0.55, "dur": 0.35, "r": 60.0, "dmg": 16.0, "col": Color(0.9, 0.8, 1.0)})
					if i % 3 == 0:
						put.call(p.global_position, "circle", {"warn": 0.75, "dur": 0.35, "r": 60.0, "dmg": 16.0, "col": Color(0.9, 0.8, 1.0)}))
		# --- the Headsman of Saints: edges
		"guillotine":
			for i in 7 if amp else 4:
				b.later(0.42 * i, func() -> void:
					var th2: float = rnd.call()
					put.call(p.global_position - Vector2.from_angle(th2) * 750.0, "beam", {"warn": 0.75, "dur": 0.22, "a0": th2, "len": 1500.0, "w": 40.0, "dmg": 21.0, "col": Color(0.95, 0.95, 1.0)}))
		"returning_axe":
			for i in 2 if amp else 1:
				put.call(me, "fling", {"warn": 0.45 + 0.35 * i, "dur": 2.3, "d": to.rotated(-0.34 if i == 0 else 0.34), "len": 560.0, "curve": 130.0 if i == 0 else -130.0, "r": 52.0, "dmg": 24.0, "tick": 0.8, "col": Color(0.95, 0.3, 0.3)})
		"condemned":
			for i in 2 if amp else 1:
				put.call(him, "circle", {"mark": true, "chase": 330.0, "warn": 2.6 + 1.1 * i, "lock": 0.55, "dur": 0.45, "r": 135.0, "dmg": 34.0, "col": Color(1.0, 0.2, 0.2)})
		# --- the Abyss Priest: the sea
		"tide":
			for i in 4 if amp else 3:
				var up := i % 2 == 0
				var g3 := randf_range(-a.size.x * 0.36, a.size.x * 0.36)
				put.call(Vector2(mid.x, a.position.y if up else a.end.y), "wall", {"warn": 0.9 + 1.05 * i, "dur": a.size.y / 215.0, "v": Vector2(0, 215.0 if up else -215.0), "len": a.size.x, "thick": 38.0, "gaps": [[g3, 95.0], [g3 + (a.size.x * 0.4 if g3 < 0.0 else -a.size.x * 0.4), 80.0]], "dmg": 18.0, "col": Color(0.25, 0.7, 0.8)})
		"whirlpool":
			put.call(mid, "well", {"warn": 0.8, "dur": 5.0, "pull": 120.0 if not amp else 150.0, "reach": 900.0, "r": 58.0, "dmg": 20.0, "tick": 0.6, "col": Color(0.2, 0.65, 0.75)})
			put.call(mid, "orbit", {"warn": 0.9, "dur": 5.0, "n": 3 if not amp else 4, "rr": 22.0, "r0": 420.0, "r1": 90.0, "spin": 1.5, "dmg": 14.0, "col": Color(0.4, 0.9, 0.9)})
		"follow_light":
			put.call(him, "light", {"warn": 1.3, "dur": 5.0, "r": 150.0 if not amp else 125.0, "v": Vector2.from_angle(rnd.call()) * 120.0, "box": a, "dmg": 7.0, "tick": 0.5, "col": Color(0.5, 1.0, 0.85)})
		# --- the Tidebound Hydra: three heads
		"three_breaths":
			for i in 3:
				var s0 := -1.0 if i % 2 == 0 else 1.0
				put.call(me + Vector2((i - 1) * 46.0, -20.0), "beam", {"warn": 0.8 + 0.75 * i, "dur": 1.7, "a0": ang - s0 * 0.75, "spin": s0 * (0.88 if not amp else 1.15), "len": 820.0, "w": 36.0, "skip": 30.0, "dmg": 17.0, "col": Color(0.3, 0.95, 0.75)})
		"venom_rain":
			for i in 12 if amp else 8:
				put.call(him if i == 0 else spot.call(80.0) if i % 2 == 0 else him + Vector2.from_angle(rnd.call()) * randf_range(20.0, 190.0), "circle", {"warn": 0.9 + 0.1 * i, "dur": 5.0, "r": 58.0, "dmg": 9.0, "tick": 0.6, "col": Color(0.55, 0.95, 0.25)})
		"snapping_necks":
			for i in 5 if amp else 3:
				b.later(0.38 * i, func() -> void:
					var d7 := (p.global_position - b.global_position).angle() + randf_range(-0.12, 0.12)
					put.call(b.global_position, "beam", {"warn": 0.5, "dur": 0.22, "a0": d7, "len": 470.0, "w": 78.0, "dmg": 20.0, "col": Color(0.35, 0.8, 0.6)}))
		# --- the Casket Saint: burial
		"open_graves":
			for i in 5 if amp else 4:
				var at4: Vector2 = him + Vector2.from_angle(rnd.call()) * 80.0 if i == 0 else spot.call(120.0)
				var rises := i < (3 if amp else 2)
				put.call(at4, "mine", {"warn": 1.0, "dur": 2.6 + 0.3 * i, "r": 26.0, "n": 6, "dmg": 11.0, "col": Color(0.6, 0.9, 0.7), "then": func() -> void:
					if rises and b.spawn_cb.is_valid(): b.spawn_cb.call("ash_thrall", at4)})
		"interment":
			var s1 := 150.0
			for i in 4:   # four lids fall around him, then the fifth
				var off := Vector2.from_angle(PI * 0.5 * i) * s1
				put.call(him + off, "box", {"warn": 0.75, "dur": 0.3, "size": Vector2(230, 90) if i % 2 == 1 else Vector2(90, 230), "dmg": 17.0})
			put.call(him, "box", {"warn": 1.75 if not amp else 1.45, "dur": 0.35, "size": Vector2(215, 215), "dmg": 28.0})
			if amp: put.call(him, "ring", {"warn": 1.75, "dur": 2.0, "v": 240.0, "r0": 110.0, "gaps": [[rnd.call(), 0.6]], "dmg": 14.0})
		"procession":
			for row in 2 if amp else 1:
				var y0 := clampf(him.y + (row * 170.0 - 60.0), a.position.y + 80.0, a.end.y - 80.0)
				for i in 13:
					b.later(0.17 * i, func() -> void:
						var side3 := 1.0 if row == 0 else -1.0
						put.call(Vector2(a.position.x + 30.0 if side3 > 0.0 else a.end.x - 30.0, y0 + sin(i * 0.75) * 120.0), "ball", {"warn": 0.7, "dur": 5.5, "v": Vector2(side3 * 250.0, 0), "r": 19.0, "dmg": 14.0, "col": Color(0.7, 1.0, 0.8)}))
		# --- the Rime Colossus: the mountain
		"avalanche":
			for i in 13 if amp else 9:
				b.later(0.3 * i, func() -> void: put.call(Vector2(a.position.x + randf_range(50.0, a.size.x - 50.0), a.position.y + 30.0), "ball", {"skin": "ice", "warn": 0.6, "dur": 3.0, "v": Vector2(randf_range(-50, 50), 290.0), "r": 22.0, "grow": 11.0, "dmg": 18.0, "effect": "chill", "col": Color(0.6, 0.85, 1.0)}))
		"glacier_spikes":
			var n3 := 8 if amp else 6
			for wave_i in 2:
				for k in n3:
					var d8 := Vector2.from_angle(ang + TAU * (k + 0.5 * wave_i) / n3)
					for i in 8:
						put.call(me + d8 * (85.0 + 70.0 * i), "circle", {"skin": "ice", "warn": 0.6 + 0.07 * i + 1.05 * wave_i, "dur": 0.45, "r": 38.0, "dmg": 16.0, "effect": "chill"})
		"deep_freeze":
			put.call(mid, "doom", {"warn": 1.8 if not amp else 1.5, "dur": 0.6, "box": a, "near": 175.0, "dmg": 32.0, "effect": "root", "col": Color(0.65, 0.88, 1.0)})
		# --- the Pale Huntress: aim
		"ricochet_arrows":
			for i in 7 if amp else 5:
				put.call(me, "ball", {"warn": 0.4 + 0.07 * i, "dur": 4.0, "v": to.rotated((i - 2.0) * 0.3) * 460.0, "r": 12.0, "bounce": 3, "box": a, "dmg": 13.0})
		"hunters_eye":
			for i in 5 if amp else 3:
				b.later(0.8 * i, func() -> void:
					var from2 := b.global_position
					put.call(from2, "beam", {"warn": 0.62, "dur": 0.2, "a0": (p.global_position + (p as Player).velocity * 0.3 - from2).angle(), "len": 1300.0, "w": 24.0, "dmg": 25.0, "effect": "chill"}))
		"wolf_pack":
			for i in 7 if amp else 5:
				b.later(0.34 * i, func() -> void:
					var from3: Vector2 = p.global_position + Vector2.from_angle(TAU * i * 0.38 + 0.4) * 460.0
					put.call(from3.clamp(a.position, a.end), "ball", {"warn": 0.55, "dur": 1.9, "v": (p.global_position - from3.clamp(a.position, a.end)).normalized() * 480.0, "r": 24.0, "dmg": 16.0, "col": Color(0.75, 0.92, 1.0)}))
		# --- the Frozen Choir: sound
		"hymn":
			var corners := [a.position, a.end, Vector2(a.end.x, a.position.y), Vector2(a.position.x, a.end.y)]
			for i in 6 if amp else 4:
				var o3: Vector2 = corners[i % 4]
				var g4 := (mid - o3).angle()
				put.call(o3, "ring", {"skin": "ice", "warn": 0.7 + 0.8 * i, "dur": 5.0, "v": 265.0, "r0": 20.0, "thick": 22.0, "gaps": [[g4 + randf_range(-0.42, 0.42), 0.2]], "dmg": 12.0})
		"dissonance":
			for i in 8 if amp else 5:
				put.call(me + Vector2.from_angle(TAU * i / 6.0) * 60.0, "ball", {"warn": 0.5 + 0.25 * i, "dur": 4.6, "v": Vector2.from_angle(TAU * i / 6.0) * 205.0, "home": 1.7, "r": 15.0, "dmg": 13.0})
		"silence":
			for i in 5 if amp else 3:
				put.call(me, "beam", {"from": b, "warn": 0.9 + 0.85 * i, "dur": 0.45, "n": 8, "a0": ang + (0.0 if i % 2 == 0 else TAU / 16.0), "len": 820.0, "w": 52.0, "skip": 40.0, "dmg": 15.0})
		# --- the Carrion Regent: smoke, wings, a circle of plague
		"censer":   # it swings on its chain from his staff, out and back, and drops coals where it turns
			put.call(me, "orbit", {"on": b, "warn": 0.7, "dur": 6.0, "n": 2, "rr": 34.0, "r0": 110.0, "r1": 330.0, "spin": 2.0 if randf() < 0.5 else -2.0, "dmg": 16.0})
			for i in 10 if amp else 7:
				b.later(0.8 + 0.5 * i, func() -> void: put.call(p.global_position if i % 3 == 0 else b.global_position + Vector2.from_angle(i * 2.4) * (120.0 + 30.0 * i), "circle", {"warn": 0.7, "dur": 2.6, "r": 50.0, "dmg": 8.0, "tick": 0.6}))
		"the_flock":   # crows in a slanting line, a gap flown through it
			for turn in 3 if amp else 2:
				var side4 := 1.0 if turn % 2 == 0 else -1.0
				var hole := randi_range(1, 7)
				for i in 10:
					if absi(i - hole) <= 0 or i == hole + 1: continue
					put.call(Vector2(a.position.x + 20.0 if side4 > 0.0 else a.end.x - 20.0, a.position.y + a.size.y * (i + 0.5) / 10.0), "ball", {"warn": 0.7 + 1.25 * turn + 0.05 * i, "dur": 4.2, "v": Vector2(side4 * 330.0, 0), "r": 20.0, "dmg": 13.0, "col": Color(0.45, 0.5, 0.35)})
		"quarantine":   # the ring of plague draws in on him: inside is clean, and then it is not
			put.call(him, "cage", {"warn": 0.9, "dur": 4.4, "r0": 260.0, "r1": 120.0, "gap": [rnd.call(), 0.4], "turn": 0.9, "dmg": 15.0})
			for i in 5 if amp else 4:
				b.later(1.2 + 0.8 * i, func() -> void: put.call(p.global_position, "circle", {"warn": 0.75, "dur": 0.4, "r": 62.0, "dmg": 16.0}))
		# --- the Bell Tyrant: sound that can be counted
		"toll":   # three strokes, each wave with its opening a quarter further round
			var g5: float = rnd.call()
			for i in 5 if amp else 3:
				put.call(me, "ring", {"from": b, "warn": 0.6 + 0.8 * i, "dur": 3.0, "v": 250.0, "r0": 55.0, "thick": 34.0, "gaps": [[g5 + PI * 0.5 * i, 0.55]], "dmg": 16.0})
		"falling_bells":
			for i in 5 if amp else 3:
				b.later(0.95 * i, func() -> void:
					var at5 := p.global_position
					put.call(at5, "circle", {"warn": 0.95, "dur": 0.35, "r": 84.0, "dmg": 22.0, "effect": "stun"})
					b.later(1.0, func() -> void: put.call(at5, "ring", {"warn": 0.03, "dur": 1.5, "v": 220.0, "r0": 84.0, "thick": 20.0, "gaps": [[randf() * TAU, 0.6], [randf() * TAU, 0.6]], "dmg": 11.0})))
		"twelve_strokes":   # round the dial, hour after hour
			for i in 12:
				put.call(mid, "beam", {"warn": 0.9 + (0.34 if amp else 0.42) * i, "dur": 0.3, "a0": TAU * i / 12.0 - PI * 0.5, "len": 760.0, "w": 96.0, "dmg": 19.0})
		# --- the Thousandfold Eye: being looked at
		"many_gazes":   # rays that sweep to and fro out of step
			for i in 5 if amp else 4:
				put.call(me, "beam", {"from": b, "warn": 0.9, "dur": 4.6, "a0": ang + 0.7 + TAU * i / (5 if amp else 4), "spin": 0.5 if i % 2 == 0 else -0.5, "len": 700.0, "w": 24.0, "skip": 46.0, "dmg": 15.0})
		"opening_eyes":
			for i in 7 if amp else 5:
				var at6: Vector2 = spot.call(110.0) if i > 0 else him
				put.call(at6, "circle", {"warn": 0.9 + 0.1 * i, "dur": 0.4, "r": 44.0, "dmg": 14.0})
				b.later(1.2 + 0.45 * i, func() -> void:
					put.call(at6, "beam", {"warn": 0.6, "dur": 0.3, "a0": (p.global_position - at6).angle(), "len": 640.0, "w": 26.0, "dmg": 17.0}))
		"unblinking":   # a slow ray that turns after him; it never stops, so neither may he
			for i in 16 if amp else 12:
				b.later(0.3 * i, func() -> void:
					var d9 := (p.global_position - b.global_position).angle()
					put.call(b.global_position, "beam", {"warn": 0.5, "dur": 0.2, "a0": d9, "len": 900.0, "w": 34.0, "skip": 40.0, "dmg": 15.0}))
		# --- Gravewing: from above
		"crystal_strafe":
			for turn in 3 if amp else 2:
				b.later(1.25 * turn, func() -> void:
					var from4 := b.global_position
					var d10 := (p.global_position - from4).normalized()
					var end3 := (from4 + d10 * 720.0).clamp(a.position + Vector2(60, 80), a.end - Vector2(60, 50))
					var n4 := maxi(int(from4.distance_to(end3) / 74.0), 1)
					for i in n4: put.call(from4.lerp(end3, (i + 0.5) / n4), "circle", {"skin": "ice", "warn": 0.6 + 0.07 * i, "dur": 0.45, "r": 46.0, "dmg": 17.0})
					b.later(0.55, func() -> void: b.leap(end3, 0.55, 120.0, Callable())))
		"wing_gale":   # it beats him back with walls of wind, each open somewhere
			var out := 1.0 if me.x < mid.x else -1.0
			var g6 := randf_range(-a.size.y * 0.3, a.size.y * 0.3)
			for i in 4 if amp else 3:
				g6 = clampf(g6 + (170.0 if randf() < 0.5 else -170.0), -a.size.y * 0.34, a.size.y * 0.34)      # near enough to reach from the last
				put.call(Vector2(a.position.x if out > 0.0 else a.end.x, mid.y), "wall", {"warn": 0.8 + 1.15 * i, "dur": a.size.x / 300.0, "v": Vector2(300.0 * out, 0), "len": a.size.y, "thick": 26.0, "gaps": [[g6 * out, 86.0]], "dmg": 14.0})
		"shatterfall":   # great crystals that fall, stand a while, and burst
			for i in 9 if amp else 6:
				put.call(him + Vector2.from_angle(rnd.call()) * randf_range(60.0, 260.0) if i % 2 == 0 else spot.call(), "mine", {"warn": 0.9 + 0.18 * i, "dur": 2.2, "r": 24.0, "n": 9 if amp else 7, "shot": 240.0, "dmg": 11.0})
		# --- the Hungering Maw: slow, so the floor brings you to it
		"swallow":
			put.call(me + to * 85.0, "well", {"warn": 0.6, "dur": 3.4, "pull": 165.0 if amp else 140.0, "reach": 1000.0, "r": 58.0, "dmg": 22.0, "tick": 0.7})
			for i in 5 if amp else 3:
				put.call(me + Vector2.from_angle(ang + (i - (2 if amp else 1)) * 0.55) * 420.0, "ball", {"warn": 0.9 + 0.35 * i, "dur": 1.9, "v": -Vector2.from_angle(ang + (i - (2 if amp else 1)) * 0.55) * 230.0, "r": 24.0, "dmg": 12.0})
		"rows_of_teeth":   # jaws close from both sides, row by row, and leave one strip beside him
			var meet := clampf(him.x + (200.0 if randf() < 0.5 else -200.0), a.position.x + 90.0, a.end.x - 90.0)
			for i in 5 if amp else 4:
				for s in [-1.0, 1.0]:
					var x2: float = meet + s * (430.0 - (84.0 if amp else 112.0) * i)
					if x2 > a.position.x and x2 < a.end.x:
						put.call(Vector2(x2, mid.y), "box", {"warn": 0.8 + 0.5 * i, "dur": 0.35, "size": Vector2(78.0, a.size.y), "dmg": 18.0})
		"digestion":
			var dry: Array = []
			for i in 3: dry.append([spot.call(140.0), 78.0 if not amp else 66.0])
			put.call(mid, "doom", {"warn": 2.2 if not amp else 1.9, "dur": 0.6, "box": a, "safe": dry, "dmg": 32.0})
			b.later(2.9 if not amp else 2.6, func() -> void:
				for c2 in dry: put.call(c2[0], "circle", {"warn": 0.8, "dur": 0.4, "r": 84.0, "dmg": 16.0}))
		# --- the Flayed King: blades and thread
		"four_cleavers":
			for i in 4:
				put.call(me, "fling", {"warn": 0.45 + (0.0 if amp else 0.22 * i), "dur": 1.9, "d": Vector2.from_angle(ang + PI * 0.5 * i + (0.4 if amp else 0.0)), "len": 430.0, "curve": 100.0 if i % 2 == 0 else -100.0, "r": 40.0, "dmg": 20.0, "tick": 0.8})
		"sutures":   # needles land round him, then thread pulls tight between them
			var pins: Array = []
			for i in 6:
				pins.append((him + Vector2.from_angle(TAU * i / 6.0 + 0.3) * randf_range(150.0, 230.0)).clamp(a.position + Vector2(30, 30), a.end - Vector2(30, 30)))
				put.call(pins[i], "circle", {"warn": 0.7, "dur": 0.3, "r": 30.0, "dmg": 12.0})
			for i in 9 if amp else 6:
				put.call(mid, "line", {"warn": 1.3 + 0.28 * i, "dur": 0.7, "a": pins[i % 6], "b": pins[(i + (3 if i < 3 else 2)) % 6], "w": 24.0, "dmg": 17.0})
		"come_apart":   # his pieces roll about the room, and are drawn back into him
			for i in 7 if amp else 5:
				put.call(me, "ball", {"warn": 0.5, "dur": 3.4, "v": Vector2.from_angle(ang + TAU * (i + 0.5) / (7 if amp else 5)) * 290.0, "r": 25.0, "bounce": 6, "box": a, "dmg": 14.0})
			b.later(3.9, func() -> void:
				for i in 8: put.call(b.global_position + Vector2.from_angle(TAU * i / 8.0) * 430.0, "ball", {"warn": 0.5, "dur": 1.2, "v": -Vector2.from_angle(TAU * i / 8.0) * 350.0, "r": 22.0, "dmg": 14.0}))
		# --- the Blind Archivist: order
		"loose_pages":   # a spiral, two arms of it
			for i in 26 if amp else 18:
				b.later(0.13 * i, func() -> void:
					for s in 2: Projectile.spawn(rm, b.global_position, Vector2.from_angle(ang + 0.42 * i + PI * s) * 230.0, 11.0, c, true).life = 4.0)
		"redaction":   # whole lines of the page are struck out; what is left is safe, then the other way about
			var odd := randi() % 2
			for turn in 3 if amp else 2:
				for i in 6:
					if i % 2 == (odd + turn) % 2:
						put.call(Vector2(mid.x, a.position.y + a.size.y * (i + 0.5) / 6.0), "box", {"warn": 1.1 + 1.0 * turn, "dur": 0.35, "size": Vector2(a.size.x, a.size.y / 6.0 - 8.0), "dmg": 19.0, "col": Color(0.25, 0.3, 0.55)})
		"the_index":   # a grid of rules drawn through where he stands, again and again
			for i in 6 if amp else 4:
				b.later(0.75 * i, func() -> void:
					put.call(Vector2(a.position.x, p.global_position.y), "beam", {"warn": 0.7, "dur": 0.25, "a0": 0.0, "len": a.size.x, "w": 44.0, "dmg": 16.0})
					put.call(Vector2(p.global_position.x, a.position.y), "beam", {"warn": 0.7, "dur": 0.25, "a0": PI * 0.5, "len": a.size.y, "w": 44.0, "dmg": 16.0}))
		# --- the Wax Matriarch: light and what it drips
		"snuffed_candles":   # her candles light one after another; each burns the ground in front of it
			for i in 8 if amp else 6:
				var at7 := mid + Vector2.from_angle(TAU * i / (8 if amp else 6)) * Vector2(460.0, 250.0)
				put.call(at7, "cone", {"warn": 0.9 + 0.45 * i, "dur": 0.5, "a0": (mid - at7).angle(), "arc": 0.75, "len": 430.0, "dmg": 18.0})
		"dripping_wax":   # it falls where he goes and sets: the floor he has walked is closed to him
			for i in 16 if amp else 11:
				b.later(0.24 * i, func() -> void: put.call(p.global_position, "circle", {"warn": 0.8, "dur": 3.6, "r": 40.0, "dmg": 9.0, "tick": 0.6, "effect": "chill"}))
		"wax_daughters":   # likenesses of her, each throwing a ring of drops as it melts
			for i in 4 if amp else 3:
				var at8: Vector2 = spot.call(130.0) if i > 0 else (him + Vector2.from_angle(rnd.call()) * 100.0).clamp(a.position + Vector2(40, 40), a.end - Vector2(40, 40))
				b.image(at8, 3.0)
				put.call(at8, "mine", {"warn": 0.8, "dur": 2.0 + 0.35 * i, "r": 30.0, "n": 12, "shot": 190.0, "dmg": 11.0})
		# --- the Buried Sun-King: what was laid in the sand with him
		"the_scarabs":   # cracks open round him; slow rings of them pour out of each
			for i in 5 if amp else 4:
				put.call(him + Vector2.from_angle(ang + TAU * i / (5 if amp else 4) + 0.5) * randf_range(110.0, 190.0), "mine", {"warn": 0.7, "dur": 0.5 + 0.5 * i, "r": 22.0, "n": 11 if amp else 9, "shot": 150.0, "dmg": 10.0})
		"sarcophagi":   # stone coffins slam down where he stands, this way and that, and burst a moment later
			for i in 6 if amp else 4:
				b.later(0.75 * i, func() -> void:
					var at9 := p.global_position
					put.call(at9, "box", {"warn": 0.8, "dur": 0.35, "size": Vector2(110.0, 270.0) if i % 2 == 0 else Vector2(270.0, 110.0), "dmg": 21.0})
					if amp or i % 2 == 0: b.later(1.0, func() -> void: put.call(at9, "mine", {"warn": 0.3, "dur": 0.5, "r": 16.0, "n": 6, "shot": 220.0, "dmg": 10.0})))
		"the_hourglass":   # sand fills above and below, then it is turned
			for i in 4 if amp else 3:
				for s in 2: put.call(mid, "cone", {"warn": 1.2 + 1.05 * i, "dur": 0.5, "a0": (PI * 0.5 if i % 2 == 0 else 0.0) + PI * s, "arc": 1.5, "len": 760.0, "dmg": 20.0})
		# --- the Ossuary Giant: bones
		"skull_bowling":   # they grow as they roll
			var nb := 5 if amp else 3
			for i in nb:
				var way2 := to.rotated((i - nb / 2) * 0.42)
				put.call(me + way2 * 60.0, "ball", {"skin": "stone", "warn": 0.5 + 0.22 * i, "dur": 4.6, "v": way2 * 310.0, "r": 20.0, "grow": 11.0, "bounce": 2, "box": a, "dmg": 18.0})
		"spine_rows":   # vertebra by vertebra, winding towards him
			var rows := 5 if amp else 3
			for j in rows:
				for i in 10:
					put.call(me + Vector2.from_angle(ang + (j - rows / 2) * 0.62 + sin((i - (me.distance_to(him) - 90.0) / 62.0) * 0.8) * 0.16) * (90.0 + 62.0 * i), "circle", {"skin": "bone", "warn": 0.55 + 0.1 * i, "dur": 0.45, "r": 43.0, "dmg": 18.0})
		"rib_cage":   # two cages, one inside the other, their openings turning against each other
			var g10: float = rnd.call()
			put.call(him, "cage", {"skin": "bone", "warn": 0.9, "dur": 3.9, "r0": 270.0, "r1": 185.0, "gap": [g10, 0.5], "turn": 0.8, "dmg": 14.0})
			put.call(him, "cage", {"skin": "bone", "warn": 0.9, "dur": 3.9, "r0": 165.0, "r1": 84.0, "gap": [g10 + PI, 0.6], "turn": -1.1 if amp else -0.8, "dmg": 14.0})
			put.call(him, "circle", {"skin": "bone", "warn": 4.3, "dur": 0.45, "r": 100.0, "dmg": 24.0})
		# --- the Sirocco: wind
		"twisters":   # they wander after him, slower than he runs
			for i in 4 if amp else 3:
				put.call(me + Vector2.from_angle(ang + (i - 1.0) * 1.1) * 90.0, "ball", {"warn": 0.6 + 0.2 * i, "dur": 5.6, "v": Vector2.from_angle(ang + (i - 1.0) * 1.1) * (170.0 + 22.0 * i), "home": 1.5, "skin": "wind", "r": 38.0, "dmg": 14.0, "tick": 0.7})
		"sand_to_glass":   # lightning in the sand; the glass it leaves goes to pieces
			for i in 9 if amp else 6:
				var at10: Vector2 = him + Vector2.from_angle(rnd.call()) * (randf_range(70.0, 210.0) if i % 3 == 1 else 0.0) if i % 3 != 2 else spot.call()
				put.call(at10, "circle", {"skin": "storm", "warn": 0.75 + 0.22 * i, "dur": 0.35, "r": 58.0, "dmg": 17.0})
				b.later(1.2 + 0.22 * i, func() -> void: put.call(at10, "mine", {"warn": 0.1, "dur": 1.5, "r": 18.0, "n": 7 if amp else 5, "shot": 230.0, "dmg": 10.0}))
		"mirages":   # three places are safe from the storm; from the next one only one of them is
			var w3: Array = []
			var turn3: float = rnd.call()
			for i in 3: w3.append([(him + Vector2.from_angle(turn3 + TAU * i / 3.0) * 190.0).clamp(a.position + Vector2(95, 95), a.end - Vector2(95, 95)), 84.0])
			put.call(mid, "doom", {"warn": 1.9, "dur": 0.5, "box": a, "safe": w3, "dmg": 28.0})
			b.later(2.5, func() -> void:
				put.call(mid, "doom", {"warn": 1.9 if not amp else 1.6, "dur": 0.5, "box": a, "safe": [w3[randi() % 3]], "dmg": 28.0}))
		# --- the Red Cardinal: blood
		"communion":   # it is poured out round him, and drawn back to the chalice
			for i in 7 if amp else 5:
				var at11 := (him + Vector2.from_angle(ang + TAU * i / (7 if amp else 5)) * (150.0 if i > 0 else 40.0)).clamp(a.position + Vector2(40, 40), a.end - Vector2(40, 40))
				put.call(at11, "circle", {"warn": 0.8 + 0.1 * i, "dur": 3.4, "r": 48.0, "dmg": 9.0, "tick": 0.6})
				put.call(mid, "line", {"warn": 1.5 + 0.36 * i, "dur": 0.5, "a": at11, "b": b, "w": 30.0, "dmg": 17.0})
		"stained_glass":   # shafts of light one way, then across
			var tone := [Color(1.0, 0.25, 0.25), Color(0.4, 0.5, 1.0), Color(1.0, 0.8, 0.3)]
			for turn in 3 if amp else 2:
				var th2 := PI * 0.25 if turn % 2 == 0 else PI * 0.75
				var d11 := Vector2.from_angle(th2)
				for i in range(-4, 5):
					put.call(him + d11.orthogonal() * i * 168.0 - d11 * 900.0, "beam", {"warn": 1.1 + 1.05 * turn, "dur": 0.4, "a0": th2, "len": 1800.0, "w": 58.0, "dmg": 18.0, "col": tone[posmod(i, 3)]})
		"hundred_bats":   # he flies apart and is himself again at his back
			b.vanish(2.5)
			for i in 20 if amp else 14:
				put.call(me + Vector2.from_angle(rnd.call()) * 30.0, "ball", {"warn": 0.35 + 0.07 * i, "dur": 2.4, "v": to.rotated(randf_range(-0.55, 0.55)) * randf_range(290.0, 390.0), "r": 12.0, "dmg": 9.0})
			b.later(1.7, func() -> void:
				var back := p.global_position - ((p as Player).facing if p is Player else to) * 80.0
				put.call(back, "circle", {"warn": 0.85, "dur": 0.4, "r": 112.0, "dmg": 22.0})
				b.later(0.7, func() -> void:
					b.global_position = back.clamp(a.position + Vector2(60, 90), a.end - Vector2(60, 40))
					Stage.jumped(b)))
		# --- the Abbess of Thorns: discipline
		"the_lash":   # from one side to the other, and back
			for i in 5 if amp else 3:
				b.later(1.3 * i, func() -> void:
					var s11 := 1.0 if i % 2 == 0 else -1.0
					put.call(b.global_position, "beam", {"from": b, "warn": 0.8, "dur": 0.8, "a0": (p.global_position - b.global_position).angle() - 1.0 * s11, "spin": 2.5 * s11, "len": 360.0, "w": 30.0, "skip": 30.0, "dmg": 18.0, "col": Color(0.6, 0.75, 0.3)}))
		"rosary":   # bead after bead, wider and wider
			for i in 3 if amp else 2:
				put.call(me, "orbit", {"on": b, "warn": 0.6 + 1.5 * i, "dur": 4.4, "n": 11, "rr": 17.0, "r0": 60.0, "r1": 560.0, "a0": rnd.call(), "spin": 0.8 if i % 2 == 0 else -0.8, "dmg": 13.0})
		"iron_maiden":   # its two halves shut on him, then the next pair, from above and below
			for i in 3 if amp else 2:
				b.later(2.0 * i, func() -> void:
					var here := p.global_position
					var off := (115.0 if randf() < 0.5 else -115.0)
					var ax := Vector2.RIGHT if i % 2 == 0 else Vector2.DOWN
					for s in [-1.0, 1.0]:
						put.call(here + ax * 270.0 * s, "wall", {"skin": "thorn", "warn": 0.85, "dur": 1.5, "v": -ax * 190.0 * s, "len": 520.0, "thick": 30.0, "gaps": [[off * -s, 58.0]], "dmg": 17.0}))
		# --- the Grand Organist: keys, volume, voices
		"organ_pipes":   # eleven keys across the hall: a tune played after him, and its fifth
			var key := clampi(int((him.x - a.position.x) / a.size.x * 11.0), 0, 10)
			for i in 13 if amp else 9:
				for q in [key, (key + 5) % 11]:
					put.call(Vector2(a.position.x + a.size.x * (q + 0.5) / 11.0, mid.y), "box", {"warn": 0.85 + (0.36 if amp else 0.44) * i, "dur": 0.3, "size": Vector2(a.size.x / 11.0 - 6.0, a.size.y), "dmg": 14.0})
				key = clampi(key + [-1, 1, 1, -1, 2, -2][randi() % 6], 0, 10)
		"crescendo":   # each louder than the last
			var g11: float = rnd.call()
			for i in 5 if amp else 4:
				put.call(me, "ring", {"from": b, "warn": 0.6 + 0.85 * i, "dur": 3.4 - 0.45 * i, "v": 180.0 + 60.0 * i, "r0": 50.0, "thick": 18.0 + 7.0 * i, "gaps": [[g11 + 0.9 * i, 0.5], [g11 + 0.9 * i + PI, 0.5]], "dmg": 10.0 + 2.0 * i})
		"fugue":   # one voice from the side, the other from above
			for i in 3 if amp else 2:      # each opening is a few steps from him, and he has time for one before the other
				var up3 := 1.0 if randf() < 0.5 else -1.0
				put.call(Vector2(a.position.x, mid.y), "wall", {"warn": 0.8 + 2.5 * i, "dur": a.size.x / 280.0, "v": Vector2(280.0, 0), "len": a.size.y, "thick": 26.0, "gaps": [[clampf(mid.y - him.y + up3 * randf_range(90.0, 150.0), -a.size.y * 0.36, a.size.y * 0.36), 82.0]], "dmg": 14.0})
				put.call(Vector2(mid.x, a.position.y), "wall", {"warn": 2.4 + 2.5 * i, "dur": a.size.y / 220.0, "v": Vector2(0, 220.0), "len": a.size.x, "thick": 26.0, "gaps": [[him.x - mid.x - 150.0, 88.0], [him.x - mid.x + 170.0, 88.0]], "dmg": 14.0})
		# --- Old Lanternjaw: a mouth, and what it hunts with
		"snapping_jaws":
			for i in 4 if amp else 3:
				b.later(1.25 * i, func() -> void:
					var bite := b.global_position.move_toward(p.global_position, 330.0)
					put.call(bite, "circle", {"warn": 0.5, "dur": 0.05, "r": 88.0, "dmg": 0.0})
					b.leap(bite, 0.5, 80.0, func() -> void:
						put.call(b.global_position, "circle", {"warn": 0.02, "dur": 0.3, "r": 88.0, "dmg": 17.0})
						put.call(b.global_position, "cone", {"warn": 0.42, "dur": 0.3, "a0": (p.global_position - b.global_position).angle(), "arc": 1.3, "len": 250.0, "dmg": 15.0})))
		"the_shoal":   # it goes out in two curves and comes home
			for i in 13 if amp else 9:
				put.call(me, "fling", {"warn": 0.5 + 0.05 * i, "dur": 2.6, "d": to.rotated((i - (6 if amp else 4)) * 0.3), "len": 540.0, "curve": 130.0 if i % 2 == 0 else -130.0, "r": 17.0, "dmg": 12.0})
		"the_lure":   # it shines, it pulls, and then something bites
			for i in 2 if amp else 1:
				var at12 := (him + Vector2.from_angle(rnd.call()) * 210.0).clamp(a.position + Vector2(80, 80), a.end - Vector2(80, 80))
				put.call(at12, "well", {"warn": 0.7 + 1.6 * i, "dur": 2.6, "pull": 150.0 if not amp else 165.0, "reach": 900.0, "r": 30.0, "dmg": 10.0, "tick": 0.8, "col": Color(0.7, 1.0, 0.95)})
				put.call(at12, "circle", {"skin": "bone", "warn": 3.1 + 1.6 * i, "dur": 0.45, "r": 150.0, "dmg": 28.0})
		# --- the Geode Queen: light in stone
		"refraction":   # one ray, thrown back by the walls again and again
			for s in ([0.0, 0.5] if amp else [0.0]):
				var from5 := me
				var d12 := to.rotated(s)
				for i in 8 if amp else 7:
					var hit := _edge(a, from5, d12)
					put.call(mid, "line", {"warn": 0.95 + 0.3 * i, "dur": 0.6, "a": from5, "b": hit, "w": 28.0, "dmg": 17.0})
					if hit.x < a.position.x + 1.0 or hit.x > a.end.x - 1.0: d12.x = -d12.x
					else: d12.y = -d12.y
					from5 = hit + d12 * 2.0
		"crystal_bloom":   # it opens like a flower, seed by seed, from her outward
			var his := maxi(roundi(pow(me.distance_to(him) / 62.0, 2.0)), 2)      # this seed is his
			for i in range(2, 58 if amp else 44):
				put.call(me + Vector2.from_angle(ang + (i - his) * 2.39996) * 62.0 * sqrt(i), "circle", {"skin": "ice", "warn": 0.6 + 0.055 * i, "dur": 0.4, "r": 40.0, "dmg": 17.0})
		"resonance":   # the corners of the cave answer one another
			var cs := [a.position, a.end, Vector2(a.end.x, a.position.y), Vector2(a.position.x, a.end.y)]
			for i in 6 if amp else 4:
				var at13: Vector2 = cs[i % 4] + (mid - cs[i % 4]).normalized() * 40.0
				var in_a := (him - at13).angle() + (0.45 if i % 2 == 0 else -0.45)
				put.call(at13, "ring", {"warn": 0.8 + 0.85 * i, "dur": 4.0, "v": 300.0, "r0": 30.0, "thick": 26.0, "gaps": [[in_a, 0.17], [in_a - 0.62, 0.15], [in_a + 0.62, 0.15]], "dmg": 14.0})
		# --- the Moth Empress: soft things
		"wing_dust":   # her wings drawn in the air, slow and spreading
			for s in [-1.0, 1.0]:
				for i in 9 if amp else 7:
					put.call(me, "ball", {"warn": 0.5 + 0.06 * i, "dur": 4.8, "v": to.rotated(s * (0.07 + 0.23 * i)) * (120.0 + 16.0 * i), "r": 25.0 + i, "grow": 3.0, "dmg": 13.0})
		"to_the_flame":   # he is the flame
			for i in 18 if amp else 12:
				var at14 := him + Vector2.from_angle(i * 2.4) * 380.0
				put.call(at14, "ball", {"warn": 0.7 + 0.17 * i, "dur": 2.7, "v": (him - at14).normalized() * 235.0, "home": 0.9, "r": 12.0, "dmg": 11.0})
		"chrysalis":   # silk closes on him; she comes out of it
			put.call(him, "cage", {"warn": 0.8, "dur": 2.4, "r0": 240.0, "r1": 95.0, "gap": [rnd.call(), 0.55], "turn": 0.5 if not amp else 0.9, "dmg": 13.0, "effect": "chill", "col": Color(0.9, 0.95, 0.95)})
			put.call(him, "circle", {"warn": 3.2, "dur": 0.05, "r": 125.0, "dmg": 0.0})
			b.later(2.6, func() -> void: b.leap(him, 0.6, 170.0, func() -> void:
				put.call(b.global_position, "circle", {"warn": 0.02, "dur": 0.4, "r": 125.0, "dmg": 24.0})
				put.call(b.global_position, "ring", {"warn": 0.1, "dur": 2.0, "v": 240.0, "r0": 110.0, "thick": 20.0, "gaps": [[randf() * TAU, 0.6], [randf() * TAU, 0.6]], "dmg": 12.0})))

## Where a ray from p along d leaves the box.
static func _edge(a: Rect2, p: Vector2, d: Vector2) -> Vector2:
	var s := INF
	if d.x > 0.001: s = minf(s, (a.end.x - p.x) / d.x)
	elif d.x < -0.001: s = minf(s, (a.position.x - p.x) / d.x)
	if d.y > 0.001: s = minf(s, (a.end.y - p.y) / d.y)
	elif d.y < -0.001: s = minf(s, (a.position.y - p.y) / d.y)
	return p + d * (s if s < INF else 0.0)
