class_name LegendData
extends RefCounted
## What every legendary and every set tier does, as data. LegendFx runs it and describe() writes the card from it, so the text
## cannot promise what the game does not do. One power is a Dictionary:
##   on      what sets it off: hit, crit, kill, elite, hurt, dash, potion, orb, cast (any ability), q w e r, tick (every `every` s near foes)
##   by      only hits of this ability (0-3; -1 = plain blows)        need   only while this is so (see COND)
##   n / chance / icd   every nth time, how likely, seconds between
##   then: cast (a PROC, with mult and at: foe|me), chorus (a PROC at every sentry or helper), sway, buff+dur+max, ward, heal,
##         power, cool [slot, seconds], ally [kind, seconds], recast (the ability goes off again for nothing)
##   while+mods [+per, cap]   stats lent as long as a condition holds, or per helper / sentry / burning foe
##   vs+more    more damage against foes in a state            tune   what it changes about an ability (SkillRunner.tune)
##   wheel+every   the element of the hour: so much more damage of it   joker   one more piece of every set worn (RelicsData.set_count)
##   Of a set's tiers: (2) betters what it is about, (4) "guard" while it is played its way, (6) "might" or a tune's mult. guard and
##   might multiply on their own, outside armour and damage, so they are worth the same at every level (tests/bench_sets.gd).
##   save+cd    death is refused once, with this much life     mods   plain stats
## Damage of a PROC is in seconds of plain blows, like the abilities'.

const PROCS: Dictionary = {
	"fire": {"el": "fire", "shape": "nova", "r": 135.0, "sway": "burn", "col": Color(1.0, 0.45, 0.12), "say": "a burst of fire"},
	"frost": {"el": "frost", "shape": "nova", "r": 145.0, "sway": "chill", "col": Color(0.55, 0.85, 1.0), "say": "a burst of frost"},
	"poison": {"el": "shadow", "shape": "nova", "r": 150.0, "sway": "poison", "col": Color(0.5, 0.9, 0.2), "say": "a cloud of venom"},
	"void": {"el": "shadow", "shape": "nova", "r": 150.0, "col": Color(0.65, 0.35, 1.0), "say": "a burst of void"},
	"blood": {"el": "shadow", "shape": "nova", "r": 130.0, "col": Color(0.95, 0.12, 0.16), "say": "a burst of blood"},
	"dread": {"el": "storm", "shape": "nova", "r": 150.0, "sway": "stun", "col": Color(1.0, 0.86, 0.45), "say": "a stunning shock"},
	"quake": {"el": "fire", "shape": "nova", "r": 165.0, "sway": "stun", "kb": 200.0, "col": Color(0.85, 0.66, 0.42), "say": "an earthquake that stuns"},
	"star": {"el": "storm", "shape": "nova", "r": 280.0, "col": Color(0.9, 0.75, 1.0), "say": "a wave of starlight"},
	"bolt": {"el": "storm", "shape": "rain", "n": 1, "r": 0.0, "dur": 0.02, "hit_r": 80.0, "col": Color(0.6, 0.78, 1.0), "say": "a bolt of lightning"},
	"stones": {"el": "fire", "shape": "rain", "n": 3, "r": 130.0, "dur": 0.8, "hit_r": 101.0, "sway": "burn", "col": Color(1.0, 0.45, 0.12), "say": "three burning stones, each"},
	"storm": {"el": "storm", "shape": "rain", "n": 9, "r": 170.0, "dur": 1.0, "hit_r": 60.0, "col": Color(0.6, 0.78, 1.0), "say": "nine bolts of lightning, each"},
	"chain": {"el": "storm", "shape": "chain", "n": 5, "r": 270.0, "col": Color(0.6, 0.78, 1.0), "say": "lightning that leaps between five foes"},
	"knives": {"el": "frost", "shape": "volley", "look": "knife", "n": 12, "spread": 360.0, "speed": 820.0, "pierce": 1, "col": Color(0.9, 0.93, 1.0), "say": "twelve knives in every direction, each"},
	"knife": {"el": "frost", "shape": "volley", "look": "knife", "n": 3, "spread": 20.0, "speed": 900.0, "pierce": 1, "col": Color(0.9, 0.93, 1.0), "say": "three thrown knives, each"},
	"embers": {"el": "fire", "shape": "volley", "n": 5, "spread": 44.0, "speed": 700.0, "pierce": 0, "sway": "burn", "col": Color(1.0, 0.45, 0.12), "say": "five firebolts, each"},
	"gale": {"el": "frost", "shape": "wave", "w": 90.0, "len": 480.0, "speed": 760.0, "col": Color(0.9, 0.93, 1.0), "say": "a cutting gale"},
	"dust": {"el": "fire", "shape": "wave", "n": 3, "spread": 240.0, "w": 80.0, "len": 420.0, "speed": 420.0, "col": Color(0.85, 0.66, 0.42), "say": "three dust devils, each"},
	"lava": {"el": "fire", "shape": "field", "r": 110.0, "dur": 4.0, "tick": 0.5, "sway": "burn", "col": Color(1.0, 0.45, 0.12), "say": "a pool of lava, every half second"},
	"trail": {"el": "fire", "shape": "field", "r": 55.0, "dur": 2.6, "tick": 0.5, "sway": "burn", "col": Color(1.0, 0.45, 0.12), "say": "burning footprints, every half second"},
	"web": {"el": "frost", "shape": "field", "r": 170.0, "dur": 4.0, "tick": 0.5, "sway": "chill", "col": Color(0.85, 0.9, 0.95), "say": "a web that slows, every half second"},
	"blades": {"el": "frost", "shape": "orbit", "n": 4, "r": 100.0, "dur": 6.0, "tick": 0.45, "col": Color(0.9, 0.93, 1.0), "say": "four circling blades for 6 s, every pass"},
	"bells": {"el": "storm", "shape": "spiral", "n": 1, "r": 260.0, "dur": 1.6, "size": 32.0, "col": Color(1.0, 0.86, 0.45), "say": "a ringing hammer that winds outward"},
	"hole": {"el": "shadow", "shape": "field", "r": 150.0, "dur": 1.6, "tick": 0.3, "pull": 240.0, "col": Color(0.65, 0.35, 1.0), "say": "a hole that drags foes in, every third of a second"},
}

## condition -> how a card says it
const COND: Dictionary = {"moving": "while you move", "still": "while you stand still", "hurt": "below 40% life", "whole": "above 85% life", "crowd": "with four foes close by",
	"rich": "with 75 Power or more", "unhurt": "when nothing has hurt you for 4 s", "form": "for 12 s after R", "boss": "in a boss fight"}
const VS: Dictionary = {"burning": "burning", "poisoned": "poisoned", "held": "chilled or stunned", "whole": "unhurt", "dying": "nearly dead", "elite": "elite", "doomed": "mortally wounded", "far": "distant"}
const PER: Dictionary = {"ally": "helper at your side", "sentry": "Watcher standing", "burning": "burning foe nearby"}
const ON: Dictionary = {"hit": "When you hit", "crit": "On a critical hit", "kill": "When a foe dies", "elite": "When an elite dies", "hurt": "When you are struck", "dash": "When you dash", "potion": "When you drink a potion",
	"orb": "When you take a healing orb", "cast": "When you use an ability"}

const ITEMS: Dictionary = {
	# --- rings
	"r_tyr": [{"on": "hurt", "icd": 6.0, "ward": 0.14}],
	"r_freyja": [{"on": "tick", "every": 1.0, "cast": "blood", "mult": 0.15, "at": "me", "heal": 0.008}],
	"r_gyges": [{"on": "w", "buff": {"armor": 0.3}, "dur": 5.0}],
	"r_solomon": [{"on": "kill", "chance": 0.2, "icd": 1.0, "cast": "dread", "mult": 0.5}],
	"r_andvari": [{"on": "kill", "buff": {"damage": 0.025}, "dur": 9.0, "max": 16}],
	"r_polycrates": [{"on": "hit", "n": 12, "icd": 5.0, "buff": {"crit": 0.6}, "dur": 2.0}],
	"r_draupnir": [{"on": "tick", "every": 10.0, "buff": {"damage": 0.9}, "dur": 4.0}],
	"r_nibelung": [{"on": "hit", "chance": 0.3, "icd": 0.4, "cool": [-1, 0.5]}],
	"r_proteus": [{"joker": 1}],
	# --- amulets
	"a_khepri": [{"save": 0.5, "cd": 90.0}],
	"a_wadjet": [{"on": "hurt", "chance": 0.35, "icd": 1.0, "heal": 0.08}],
	"a_horus": [{"while": "whole", "mods": {"damage": 0.45}}],
	"a_isis": [{"on": "potion", "ward": 0.35, "buff": {"damage": 0.4}, "dur": 8.0}],
	"a_harmonia": [{"on": "tick", "every": 3.0, "cast": "void", "mult": 1.2, "at": "me"}],
	"a_lugh": [{"on": "r", "buff": {"attack_speed": 0.45, "power_gain": 0.5}, "dur": 10.0}],
	"a_brisingamen": [{"on": "hit", "chance": 0.12, "icd": 1.2, "cast": "lava", "mult": 0.25}],
	"a_gorgon": [{"on": "crit", "chance": 0.2, "icd": 1.5, "cast": "dread", "mult": 0.8}],
	# --- helms
	"h_ajax": [{"on": "hit", "chance": 0.15, "icd": 0.8, "cast": "poison", "mult": 0.7}],
	"h_laurel": [{"while": "unhurt", "mods": {"cost_red": 0.4}}],
	"h_tarnhelm": [{"on": "cast", "chance": 0.18, "recast": true}],
	"h_ariadne": [{"vs": "held", "more": 0.4}],
	"h_awe": [{"on": "e", "cast": "dread", "mult": 1.0, "at": "me"}],
	"h_tezca": [{"on": "hit", "chance": 0.12, "icd": 0.5, "cast": "embers", "mult": 0.45}],
	"h_hades": [{"on": "dash", "buff": {"crit": 0.35}, "dur": 3.0}],
	"h_minos": [{"on": "elite", "buff": {"damage": 0.6}, "dur": 25.0}],
	# --- shoulders
	"s_atlas": [{"save": 0.3, "cd": 60.0}],
	"s_garuda": [{"on": "w", "buff": {"damage": 0.35}, "dur": 4.0}],
	"s_medusa": [{"on": "hurt", "chance": 0.6, "icd": 1.0, "cast": "knives", "mult": 0.8, "at": "me"}],
	"s_surt": [{"on": "q", "buff": {"damage": 0.05}, "dur": 4.0, "max": 10}],
	"s_valkyrie": [{"while": "moving", "mods": {"armor": 0.14, "damage": 0.15}}],
	"s_hanuman": [{"tune": {"slot": 1, "mult": 1.5, "times": {"cd": 0.65}}}],
	"s_talos": [{"on": "e", "buff": {"armor": 0.3}, "dur": 5.0}],
	"s_veles": [{"on": "kill", "power": 5.0}],
	"s_empedocles": [{"wheel": 1.0, "every": 5.0}],
	# --- torso
	"t_boar": [{"while": "rich", "mods": {"armor": 0.25}}],
	"t_osiris": [{"while": "hurt", "mods": {"crit": 0.5, "lifesteal": 0.03}}],
	"t_achilles": [{"on": "hurt", "icd": 0.5, "cast": "blood", "mult": 2.5, "at": "me"}],
	"t_beowulf": [{"on": "kill", "n": 12, "heal": 0.15}],
	"t_fleece": [{"on": "elite", "heal": 0.3, "power": 50.0}],
	"t_nessus": [{"on": "hit", "by": 0, "sway": "burn"}, {"vs": "burning", "more": 0.3}],
	"t_nemean": [{"on": "hurt", "icd": 18.0, "ward": 0.45}],
	"t_karna": [{"on": "tick", "every": 5.0, "ward": 0.08}],
	# --- arms
	"m_heracles": [{"on": "hit", "by": -1, "n": 8, "cast": "quake", "mult": 1.6}],
	"m_hector": [{"while": "crowd", "mods": {"armor": 0.2, "damage": 0.15}}],
	"m_hermes": [{"on": "kill", "buff": {"move_speed": 0.05, "attack_speed": 0.05}, "dur": 5.0, "max": 8}],
	"m_pollux": [{"on": "hit", "by": -1, "chance": 0.25, "cast": "knife", "mult": 0.4}],
	"m_jarn": [{"on": "hit", "chance": 0.2, "icd": 0.3, "cast": "chain", "mult": 0.5}],
	"m_arachne": [{"on": "hit", "chance": 0.25, "sway": "chill"}, {"vs": "held", "more": 0.25}],
	"m_hephaestus": [{"on": "crit", "sway": "burn"}, {"vs": "burning", "more": 0.35}],
	"m_nuada": [{"on": "cast", "buff": {"attack_speed": 0.09}, "dur": 6.0, "max": 5}],
	"m_witching": [{"on": "tick", "every": 10.0, "buff": {"crit": 0.5, "crit_dmg": 0.5, "past_crit": 0.25, "past_crit_dmg": 0.5}, "dur": 5.0, "shout": "WITCHING HOUR"}],
	# --- belts
	"p_orion": [{"while": "moving", "mods": {"damage": 0.25, "power_gain": 0.3}}],
	"p_gilgamesh": [{"on": "orb", "buff": {"max_health": 0.06}, "dur": 25.0, "max": 6}],
	"p_hippolyta": [{"mods": {"crit_dmg": 0.6}}],
	"p_enkidu": [{"on": "tick", "every": 1.5, "need": "crowd", "cast": "poison", "mult": 0.8, "at": "me"}],
	"p_aphrodite": [{"on": "kill", "heal": 0.02}],
	"p_oya": [{"on": "hit", "n": 4, "cast": "knife", "mult": 0.5}],
	"p_megin": [{"on": "hurt", "icd": 0.6, "cast": "chain", "mult": 1.2}, {"tune": {"slot": 3, "times": {"cd": 0.8}}}],
	"p_morrigan": [{"on": "orb", "cast": "fire", "mult": 4.0, "at": "me"}],
	# --- boots
	"l_theseus": [{"on": "dash", "cool": [1, 1.5]}],
	"l_ajax": [{"while": "still", "mods": {"armor": 0.2, "damage": 0.3}}],
	"l_league": [{"while": "hurt", "mods": {"move_speed": 0.35, "armor": 0.12}}],
	"l_perseus": [{"mods": {"dash_charges": 1.0}}],
	"l_vidar": [{"on": "tick", "every": 0.45, "need": "moving", "cast": "trail", "mult": 0.22, "at": "me"}],
	"l_hermod": [{"mods": {"free": 1.0, "move_speed": 0.08}}],
	"l_talaria": [{"on": "w", "buff": {"move_speed": 0.4}, "dur": 4.0}],
	"l_achilles": [{"on": "w", "chance": 0.35, "cool": [1, 99.0]}],
	# --- sword (barbarian): two for each ability
	"w_sword_hrunting": [{"tune": {"slot": 0, "mult": 1.6}}],
	"w_sword_kusanagi": [{"on": "q", "cast": "gale", "mult": 1.2, "at": "me"}],
	"w_sword_gram": [{"tune": {"slot": 1, "mult": 1.7, "times": {"cd": 0.8}}}],
	"w_sword_durendal": [{"on": "w", "buff": {"armor": 0.35}, "dur": 4.0}, {"tune": {"slot": 1, "times": {"dist": 1.3}}}],
	"w_sword_caladbolg": [{"tune": {"slot": 2, "mult": 1.5, "times": {"w": 1.5, "len": 1.3}}}],
	"w_sword_joyeuse": [{"tune": {"slot": 2, "times": {"cd": 0.5, "cost": 0.5}}}],
	"w_sword_excalibur": [{"tune": {"slot": 3, "times": {"dur": 1.5, "cd": 0.8}}}],
	"w_sword_solais": [{"on": "hit", "need": "form", "chance": 0.3, "icd": 0.25, "cast": "bolt", "mult": 1.0}],
	# --- spear (necromancer)
	"w_spear_achilles": [{"tune": {"slot": 0, "mult": 1.6}}],
	"w_spear_trishula": [{"tune": {"slot": 0, "mult": 0.75, "add": {"n": 2}, "set": {"spread": 24.0}}}],
	"w_spear_lugh": [{"on": "kill", "chance": 0.15, "cool": [1, 9.0]}],
	"w_spear_trident": [{"on": "w", "cast": "storm", "mult": 0.5, "at": "me"}],
	"w_spear_areadbhar": [{"tune": {"slot": 2, "mult": 1.35, "add": {"n": 3}}}],
	"w_spear_gaebolg": [{"tune": {"slot": 2, "times": {"r": 1.3}, "set": {"sway": "stun"}}}],
	"w_spear_gungnir": [{"tune": {"slot": 3, "mult": 1.7}}],
	"w_spear_ares": [{"tune": {"slot": 3, "times": {"cd": 0.7}}}],
	# --- hammer (crusader)
	"w_hammer_sucellus": [{"tune": {"slot": 0, "mult": 1.6}}],
	"w_hammer_sharur": [{"tune": {"slot": 0, "mult": 0.75, "add": {"n": 1}}}],
	"w_hammer_bhima": [{"tune": {"slot": 1, "mult": 1.5, "times": {"r": 1.25}}}],
	"w_hammer_dagda": [{"on": "w", "heal": 0.1}],
	"w_hammer_vajra": [{"on": "e", "cast": "storm", "mult": 0.6, "at": "me"}],
	"w_hammer_kanabo": [{"tune": {"slot": 2, "mult": 1.3, "times": {"cd": 0.65}}}],
	"w_hammer_mjolnir": [{"tune": {"slot": 3, "add": {"n": 4}, "times": {"dur": 1.3}}}],
	"w_hammer_perun": [{"tune": {"slot": 3, "times": {"cd": 0.7}, "set": {"sway": "stun"}}}],
	# --- bow (demon hunter)
	"w_bow_heracles": [{"tune": {"slot": 0, "mult": 1.5}}],
	"w_bow_odysseus": [{"tune": {"slot": 0, "add": {"n": 6}, "times": {"spread": 1.3}}}],
	"w_bow_artemis": [{"on": "w", "buff": {"crit": 0.3}, "dur": 4.0}],
	"w_bow_sharanga": [{"tune": {"slot": 1, "mult": 1.5, "times": {"cd": 0.65}}}],
	"w_bow_failnot": [{"tune": {"slot": 2, "add": {"max": 1}, "times": {"cd": 0.75}}}],
	"w_bow_pinaka": [{"tune": {"slot": 2, "times": {"rate": 0.6}}}],
	"w_bow_gandiva": [{"tune": {"slot": 3, "mult": 1.6}}],
	"w_bow_apollo": [{"tune": {"slot": 3, "times": {"r": 1.3, "cd": 0.8}, "set": {"sway": "plague"}}}],
	# --- gun (wizard)
	"w_gun_prometheus": [{"tune": {"slot": 0, "mult": 1.4, "set": {"sway": "burn"}}}],
	"w_gun_thunderbird": [{"tune": {"slot": 0, "add": {"n": 5}}}],
	"w_gun_vajra": [{"on": "w", "cast": "bolt", "mult": 2.5}],
	"w_gun_sudarshana": [{"on": "w", "cast": "blades", "mult": 0.5, "at": "me"}],
	"w_gun_keraunos": [{"tune": {"slot": 2, "mult": 1.2, "times": {"r": 1.25, "dur": 1.4}}}],
	"w_gun_perun": [{"on": "e", "cast": "storm", "mult": 0.7}],
	"w_gun_brahmastra": [{"tune": {"slot": 3, "mult": 1.7}}],
	"w_gun_agni": [{"tune": {"slot": 3, "times": {"cd": 0.7}}}],
	# --- daggers (monk)
	"w_daggers_harpe": [{"tune": {"slot": 0, "mult": 1.5}}],
	"w_daggers_medea": [{"tune": {"slot": 0, "add": {"n": 4}, "times": {"cost": 0.7}}}],
	"w_daggers_carnwennan": [{"tune": {"slot": 1, "mult": 1.7}}],
	"w_daggers_loki": [{"on": "w", "cast": "void", "mult": 1.4, "at": "me"}],
	"w_daggers_hecate": [{"tune": {"slot": 2, "times": {"r": 1.3, "cd": 0.65}}}],
	"w_daggers_baldr": [{"tune": {"slot": 2, "mult": 1.5, "set": {"sway": "stun"}}}],
	"w_daggers_fragarach": [{"tune": {"slot": 3, "add": {"n": 4}}}],
	"w_daggers_kris": [{"on": "r", "heal": 0.3}, {"tune": {"slot": 3, "times": {"cd": 0.75}}}],
	# --- claws (witch doctor)
	"w_claws_cerberus": [{"tune": {"slot": 0, "mult": 1.4, "set": {"sway": "burn"}}}],
	"w_claws_sphinx": [{"tune": {"slot": 0, "mult": 0.8, "add": {"n": 1}, "set": {"spread": 26.0}}}],
	"w_claws_nemean": [{"tune": {"slot": 1, "mult": 1.7}}],
	"w_claws_roc": [{"tune": {"slot": 1, "times": {"dist": 1.25, "cd": 0.65}}}],
	"w_claws_garuda": [{"tune": {"slot": 2, "mult": 1.3, "times": {"r": 1.3}}}],
	"w_claws_garmr": [{"tune": {"slot": 2, "times": {"dur": 1.6}}}, {"on": "hit", "by": 2, "icd": 0.4, "heal": 0.006}],
	"w_claws_fenrir": [{"tune": {"slot": 3, "add": {"n": 3}}}],
	"w_claws_chimera": [{"on": "r", "cast": "fire", "mult": 5.0, "at": "me"}, {"tune": {"slot": 3, "times": {"cd": 0.75}}}],
}

## Set id -> what its 2nd, 4th and 6th piece add. The owner's nine keep their own mechanics (SetEffects) and gain these.
## The shape is always the same: two pieces change how he fights, four protect him for fighting so, six make it terrible.
## "sign": what the set is about, run and worded by SetSigns.
const SETS: Dictionary = {
	# --- spear
	"holy": [[{"sign": "holy", "tier": 1}, {"on": "hit", "by": 2, "heal": 0.004}, {"tune": {"slot": 2, "times": {"cost": 0.5}}}],
		[{"sign": "holy", "tier": 2}, {"on": "e", "buff": {"guard": 0.45}, "dur": 6.0}],
		[{"sign": "holy", "tier": 3}, {"tune": {"slot": 0, "mult": 3.6}}, {"tune": {"slot": 2, "mult": 3.5}}]],
	"dragon": [[{"sign": "dragon", "tier": 1}, {"tune": {"slot": 1, "times": {"cd": 0.7}, "set": {"sway": "burn"}}}],
		[{"sign": "dragon", "tier": 2}, {"on": "w", "buff": {"guard": 0.3}, "dur": 6.0}],
		[{"sign": "dragon", "tier": 3}, {"tune": {"slot": 1, "mult": 4.8}}, {"vs": "burning", "more": 1.2}]],
	"demon": [[{"sign": "demon", "tier": 1}, {"on": "cast", "chance": 0.3, "ally": ["imp", 15.0]}],
		[{"sign": "demon", "tier": 2}, {"while": "per", "per": "ally", "cap": 5, "mods": {"guard": 0.11}}],
		[{"sign": "demon", "tier": 3}, {"while": "per", "per": "ally", "cap": 6, "mods": {"might": 0.4}}]],
	# --- sword
	"berserker": [[{"sign": "berserker", "tier": 1}, {"on": "r", "buff": {"attack_speed": 0.25}, "dur": 12.0}, {"on": "hit", "by": -1, "cool": [3, 0.25]}],
		[{"sign": "berserker", "tier": 2}, {"while": "form", "mods": {"guard": 0.35}}],
		[{"sign": "berserker", "tier": 3}, {"while": "form", "mods": {"might": 6.5}}, {"tune": {"slot": 3, "times": {"cd": 0.65}}}]],
	"cyber": [[{"sign": "cyber", "tier": 1}, {"tune": {"slot": 1, "times": {"cd": 0.6}}}],
		[{"sign": "cyber", "tier": 2}, {"on": "w", "buff": {"guard": 0.45}, "dur": 4.0}],
		[{"sign": "cyber", "tier": 3}, {"tune": {"slot": 1, "mult": 6.0}}, {"on": "w", "buff": {"might": 1.4}, "dur": 3.0}]],
	"waste": [[{"sign": "waste", "tier": 1}, {"tune": {"slot": 0, "times": {"cost": 0.6}}}],
		[{"sign": "waste", "tier": 2}, {"on": "q", "buff": {"guard": 0.55, "move_speed": 0.15}, "dur": 3.0}],
		[{"sign": "waste", "tier": 3}, {"tune": {"slot": 0, "mult": 12.0}}]],
	# --- hammer
	"metal": [[{"sign": "metal", "tier": 1}, {"on": "e", "ward": 0.2}, {"tune": {"slot": 2, "times": {"cd": 0.6}}}],
		[{"sign": "metal", "tier": 2}, {"on": "e", "buff": {"guard": 0.45}, "dur": 6.0}],
		[{"sign": "metal", "tier": 3}, {"tune": {"slot": 2, "mult": 6.0}}, {"on": "hit", "by": 1, "cool": [2, 0.4]}]],
	"revenant": [[{"sign": "revenant", "tier": 1}, {"on": "hit", "by": 0, "chance": 0.12, "icd": 2.0, "ally": ["soldier", 15.0]}],
		[{"sign": "revenant", "tier": 2}, {"while": "per", "per": "ally", "cap": 5, "mods": {"guard": 0.09}}],
		[{"sign": "revenant", "tier": 3}, {"while": "per", "per": "ally", "cap": 6, "mods": {"might": 0.3}}, {"tune": {"slot": 3, "times": {"cd": 0.6}}}]],
	"bell": [[{"sign": "bell", "tier": 1}, {"on": "hit", "by": 0, "cool": [1, 0.35]}],
		[{"sign": "bell", "tier": 2}, {"on": "w", "buff": {"guard": 0.45}, "dur": 6.0}],
		[{"sign": "bell", "tier": 3}, {"tune": {"slot": 0, "mult": 1.9, "add": {"n": 1}}}, {"tune": {"slot": 1, "mult": 3.0}}]],
	# --- bow
	"wildhunt": [[{"sign": "wildhunt", "tier": 1}, {"on": "q", "chance": 0.3, "recast": true}],
		[{"sign": "wildhunt", "tier": 2}, {"while": "per", "per": "ally", "cap": 4, "mods": {"guard": 0.11}}],
		[{"sign": "wildhunt", "tier": 3}, {"while": "per", "per": "ally", "cap": 6, "mods": {"might": 0.2}}, {"tune": {"slot": 0, "mult": 1.6}}]],
	"tempest": [[{"sign": "tempest", "tier": 1}, {"on": "r", "buff": {"power_gain": 1.0}, "dur": 12.0}],
		[{"sign": "tempest", "tier": 2}, {"while": "form", "mods": {"guard": 0.5}}, {"on": "w", "buff": {"guard": 0.2}, "dur": 4.0}],
		[{"sign": "tempest", "tier": 3}, {"while": "form", "mods": {"might": 0.2}}, {"tune": {"slot": 0, "mult": 1.2}}]],
	"eye": [[{"sign": "eye", "tier": 1}, {"tune": {"slot": 2, "add": {"max": 1}, "times": {"cd": 0.6}}}],
		[{"sign": "eye", "tier": 2}, {"while": "per", "per": "sentry", "cap": 3, "mods": {"guard": 0.15}}],
		[{"sign": "eye", "tier": 3}, {"while": "per", "per": "sentry", "cap": 3, "mods": {"might": 0.34}}, {"tune": {"slot": 2, "mult": 1.4, "add": {"max": 1}}}]],
	# --- gun
	"phoenix": [[{"sign": "phoenix", "tier": 1}, {"save": 0.6, "cd": 60.0}],
		[{"sign": "phoenix", "tier": 2}, {"on": "q", "buff": {"guard": 0.35}, "dur": 4.0}, {"while": "per", "per": "burning", "cap": 5, "mods": {"guard": 0.05}}],
		[{"sign": "phoenix", "tier": 3}, {"vs": "burning", "more": 1.0}, {"tune": {"slot": 1, "times": {"cd": 0.7}}}]],
	"verdict": [[{"sign": "verdict", "tier": 1}, {"on": "cast", "cycle": ["fire", "frost", "bolt", "void"], "mult": 0.5}],
		[{"sign": "verdict", "tier": 2}, {"on": "cast", "buff": {"guard": 0.11}, "dur": 7.0, "max": 4}],
		[{"sign": "verdict", "tier": 3}, {"on": "cast", "buff": {"might": 0.18}, "dur": 7.0, "max": 4}]],
	"star": [[{"sign": "star", "tier": 1}, {"on": "r", "buff": {"attack_speed": 0.4, "move_speed": 0.2, "power_gain": 0.5}, "dur": 12.0}, {"tune": {"slot": 3, "times": {"cd": 0.6}}}],
		[{"sign": "star", "tier": 2}, {"while": "form", "mods": {"guard": 0.55}}],
		[{"sign": "star", "tier": 3}, {"while": "form", "mods": {"might": 0.7}}]],
	# --- daggers
	"storms": [[{"sign": "storms", "tier": 1}, {"mods": {"dash_charges": 1.0}}],
		[{"sign": "storms", "tier": 2}, {"on": "w", "buff": {"guard": 0.45}, "dur": 4.0, "power": 12.0}, {"tune": {"slot": 1, "times": {"cd": 0.6}}}],
		[{"sign": "storms", "tier": 3}, {"tune": {"slot": 1, "mult": 1.2}}]],
	"faces": [[{"sign": "faces", "tier": 1}],
		[{"sign": "faces", "tier": 2}, {"while": "per", "per": "ally", "cap": 4, "mods": {"guard": 0.11}}],
		[{"sign": "faces", "tier": 3}, {"while": "per", "per": "ally", "cap": 4, "mods": {"might": 0.06}}]],
	"names": [[{"sign": "names", "tier": 1}, {"on": "hit", "by": -1, "n": 3, "sway": "doom"}],
		[{"sign": "names", "tier": 2}, {"on": "q", "buff": {"guard": 0.5}, "dur": 4.0}],
		[{"sign": "names", "tier": 3}, {"vs": "doomed", "more": 0.5}, {"tune": {"slot": 3, "mult": 1.5, "times": {"cd": 0.6}}}]],
	# --- claws
	"jade": [[{"sign": "jade", "tier": 1}],
		[{"sign": "jade", "tier": 2}, {"on": "w", "buff": {"guard": 0.55}, "dur": 5.0}],
		[{"sign": "jade", "tier": 3}, {"vs": "poisoned", "more": 1.4}, {"tune": {"slot": 1, "mult": 2.5}}]],
	"brood": [[{"sign": "brood", "tier": 1}, {"on": "tick", "every": 3.5, "ally": ["spider", 12.0]}],
		[{"sign": "brood", "tier": 2}, {"while": "per", "per": "ally", "cap": 4, "mods": {"guard": 0.1}}, {"on": "e", "buff": {"guard": 0.3}, "dur": 7.0}],
		[{"sign": "brood", "tier": 3}, {"while": "per", "per": "ally", "cap": 6, "mods": {"might": 0.38}}]],
	"moon": [[{"sign": "moon", "tier": 1}, {"tune": {"slot": 3, "times": {"dur": 1.4, "cd": 0.8}}}],
		[{"sign": "moon", "tier": 2}, {"while": "form", "mods": {"guard": 0.5, "lifesteal": 0.03}}],
		[{"sign": "moon", "tier": 3}, {"while": "form", "mods": {"might": 0.9}}, {"on": "hit", "by": -1, "cool": [3, 0.2]}]],
}

## Pairs: two pieces, one bonus. Two places taken for one power, so it is worth more than two legendaries' together.
const PAIRS: Dictionary = {
	"road": [{"while": "moving", "mods": {"might": 0.7}}, {"while": "still", "mods": {"guard": 0.4}}],
	"feast": [{"on": "hit", "by": -1, "buff": {"might": 0.4}, "dur": 5.0}, {"on": "cast", "buff": {"might": 0.4}, "dur": 5.0}],
	"hands": [{"on": "hit", "by": -1, "n": 5, "cast": "quake", "mult": 2.2}, {"on": "hit", "by": -1, "buff": {"attack_speed": 0.05}, "dur": 4.0, "max": 6}],
	"drowned": [{"while": "whole", "mods": {"might": 0.55}}, {"while": "hurt", "mods": {"guard": 0.5}}],
	"courser": [{"on": "dash", "buff": {"might": 0.8}, "dur": 4.0}, {"mods": {"dash_charges": 1.0}}],
	"koschei": [{"save": 0.6, "cd": 40.0}, {"while": "hurt", "mods": {"might": 1.0}}],
	"graeae": [{"on": "crit", "icd": 0.4, "cool": [-1, 0.8]}, {"mods": {"crit_dmg": 0.8}}],
	"bargain": [{"tune": {"slot": 1, "mult": 2.2}}, {"on": "w", "buff": {"might": 0.6}, "dur": 5.0}],
	"bridge": [{"tune": {"slot": 0, "mult": 2.0, "add": {"n": 2}, "set": {"spread": 24.0}}}, {"on": "kill", "chance": 0.25, "icd": 0.5, "cast": "frost", "mult": 2.0}],
	"mallet": [{"tune": {"slot": 0, "mult": 1.9, "add": {"n": 1}}}, {"on": "hit", "by": 0, "chance": 0.12, "icd": 0.6, "cast": "dread", "mult": 1.5}],
	"exile": [{"tune": {"slot": 1, "times": {"cd": 0.5}}}, {"on": "w", "buff": {"might": 0.9}, "dur": 5.0}],
	"lotus": [{"tune": {"slot": 0, "mult": 2.0, "set": {"sway": "burn"}}}, {"on": "cast", "cast": "blades", "mult": 0.5, "at": "me"}],
	"serpent": [{"on": "hit", "by": 0, "sway": "poison"}, {"vs": "poisoned", "more": 0.7}, {"tune": {"slot": 0, "mult": 1.5}}],
	"lioness": [{"on": "kill", "buff": {"might": 0.09}, "dur": 6.0, "max": 10}, {"on": "hit", "by": -1, "heal": 0.005}],
}

static func of_item(id: String) -> Array:
	return ITEMS.get(id, []) as Array

## Everything the worn relics ({slot: id}) do: their own powers and those of the set tiers reached. Each with a name of its own.
static func worn(relics: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for sl in relics:
		var id: String = relics[sl]
		for i in of_item(id).size():
			out["%s/%d" % [id, i]] = of_item(id)[i]
	for sid in SETS:
		var n := RelicsData.set_count(relics, sid)
		for tier in 3:
			if n >= (tier + 1) * 2:
				for i in (SETS[sid][tier] as Array).size():
					out["%s:%d/%d" % [sid, tier, i]] = SETS[sid][tier][i]
	for sid in PAIRS:
		if RelicsData.set_count(relics, sid) >= 2:
			for i in (PAIRS[sid] as Array).size():
				out["%s:0/%d" % [sid, i]] = PAIRS[sid][i]
	return out

# --- the words -----------------------------------------------------------------------------------------------------
static func _pc(v: float) -> String:
	return GemData.num(absf(v) * 100.0) + "%"

static func _sec(v: float) -> String:
	return String.num(v, 2).trim_suffix(".0")

static func _stats(m: Dictionary) -> String:
	return RelicsData.describe(m)

static func _ability(i: int, weapon: String) -> String:
	if i < 0:
		return "every ability"
	return SkillsData.of(weapon)[i].name if weapon != "" else "your %s ability" % "QWER"[i]

## What one power does, in words. weapon: "" for items any weapon can wear.
static func describe(p: Dictionary, weapon: String = "") -> String:
	var out: Array[String] = []
	if p.has("sign"):
		return SetSigns.text(p.sign, p.tier)
	if p.has("save"):
		return "Death is refused once every %d s: you rise with %s of your life" % [int(p.cd), _pc(p.save)]
	if p.has("joker"):
		return "Counts as one more piece of every six-piece set you wear a piece of"
	if p.has("wheel"):
		return "Every %s s another element is with you: %s, in turn. +%s damage of that element" % [_sec(p.every), ", ".join(SkillsData.ELEMENTS), _pc(p.wheel)]
	if p.has("vs"):
		return "+%s damage to %s foes" % [_pc(p.more), VS[p.vs]]
	if p.has("tune"):
		return _tuned(p.tune as Dictionary, weapon)
	if p.has("while"):
		if p.has("per"):
			return "%s for each %s (%d at most)" % [_cap(_stats(p.mods)), PER[p.per], p.cap]
		return "%s: %s" % [_cap(COND[p["while"]]), _stats(p.mods)]
	if p.has("mods"):
		return _cap(_stats(p.mods))
	var on: String = p.on
	var head: String
	if on in ["q", "w", "e", "r"]:
		head = "When you use %s" % _ability("qwer".find(on), weapon)
	elif on == "tick":
		head = "Every %s s near foes" % _sec(p.every)
	else:
		head = ON[on]
	if p.has("by"):
		head += " with a plain blow" if int(p.by) < 0 else " with %s" % _ability(int(p.by), weapon)
	if p.has("need"):
		head += " " + COND[p.need]
	if p.has("n"):
		head = "Every %d%s %s" % [p.n, "rd" if int(p.n) == 3 else "th", ("plain blow" if int(p.get("by", 0)) < 0 else "hit") if on == "hit" else "kill"]
	if p.has("chance"):
		out.append("%s chance of" % _pc(p.chance))
	var does: Array[String] = []
	if p.has("cast"):
		does.append("%s (%s damage)" % [PROCS[p.cast].say, _pc(p.mult)])
	if p.has("cycle"):
		does.append("%s in turn (%s damage)" % [", ".join((p.cycle as Array).map(func(c: String) -> String: return PROCS[c].say)), _pc(p.mult)])
	if p.has("chorus"):
		does.append("%s (%s damage) from every Watcher and helper" % [PROCS[p.chorus].say, _pc(p.mult)])
	if p.has("sway"):
		does.append({"burn": "setting the foe alight", "poison": "poisoning the foe", "plague": "a plague that spreads", "chill": "chilling the foe", "stun": "stunning the foe", "doom": "a Bursting Wound"}[p.sway])
	if p.has("buff"):
		does.append("%s for %s s%s" % [_stats(p.buff), GemData.num(p.dur), ", up to %d times" % p.max if int(p.get("max", 1)) > 1 else ""])
	if p.has("ward"):
		does.append("a ward worth %s of your life" % _pc(p.ward))
	if p.has("heal"):
		does.append("healing %s of your life" % _pc(p.heal))
	if p.has("power"):
		does.append("%d Power" % int(p.power))
	if p.has("cool"):
		does.append("%s off %s" % ["everything" if (p.cool[1] as float) >= 90.0 else _sec(p.cool[1]) + " s", "all cooldowns" if int(p.cool[0]) < 0 else "%s's cooldown" % _ability(int(p.cool[0]), weapon)])
	if p.has("ally"):
		does.append("%s at your side for %d s" % [SetMechanicsData.ALLIES[p.ally[0]].name, int(p.ally[1])])
	if p.get("recast", false):
		does.append("it going off again for nothing")
	var txt := head + ": " + (" ".join(out) + " " if not out.is_empty() else "") + " and ".join(does)
	if p.has("icd"):
		txt += " (every %s s at most)" % _sec(p.icd)
	return txt

const KEYS: Dictionary = {"cd": ["cooldown", true], "cost": ["cost", true], "r": ["area", false], "dist": ["distance", false], "w": ["width", false], "len": ["reach", false], "dur": ["duration", false], "spread": ["spread", false], "rate": ["time between shots", true]}
const COUNT_OF: Dictionary = {"wave": "strike", "spiral": "hammer", "rain": "strike", "volley": "arrow", "chain": "leap", "strikes": "strike", "corpse": "body", "hunt": "wolf", "sentry": "Watcher"}

static func _tuned(t: Dictionary, weapon: String) -> String:
	var parts: Array[String] = []
	var m: float = t.get("mult", 1.0)
	if m != 1.0:
		parts.append("%s%s damage" % ["+" if m > 1.0 else "-", _pc(m - 1.0)])
	for k in t.get("times", {}):
		var v: float = t.times[k]
		parts.append("%s%s %s" % ["+" if v > 1.0 else "-", _pc(v - 1.0), KEYS[k][0]])
	for k in t.get("add", {}):
		var shape: String = SkillsData.of(weapon)[int(t.slot)].shape
		var word: String = "knife" if weapon == "daggers" and shape == "volley" else COUNT_OF.get(shape, "strike")
		parts.append("%d more %s" % [t.add[k], word + ("s" if int(t.add[k]) > 1 else "") if not word in ["wolf", "body", "knife"] else {"wolf": "wolves", "body": "bodies", "knife": "knives"}[word]])
	var sw: Variant = (t.get("set", {}) as Dictionary).get("sway")
	if sw != null:
		parts.append({"burn": "it burns", "poison": "it poisons", "plague": "it spreads a plague", "chill": "it chills", "stun": "it stuns", "doom": "it leaves Bursting Wounds"}[sw])
	return "%s: %s" % [_cap(_ability(int(t.slot), weapon)), ", ".join(parts)]

static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)

static func item_text(id: String) -> Array:
	var w: String = RelicsData.get_def(id).weapon
	return of_item(id).map(func(p: Dictionary) -> String: return describe(p, w))

static func tier_text(sid: String, tier: int) -> String:
	var w := ""
	for id in RelicsData.all():
		if RelicsData.get_def(id).set == sid:
			w = RelicsData.get_def(id).weapon
	var does: Array = PAIRS[sid] if PAIRS.has(sid) else (SETS[sid][tier] if SETS.has(sid) else [])
	return ". ".join(does.map(func(p: Dictionary) -> String: return describe(p, w)).filter(func(t: String) -> bool: return t != ""))
