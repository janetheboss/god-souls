class_name LegendData
extends RefCounted
## What every legendary and every set tier does, as data. LegendFx runs it and describe() writes the card from it, so the text
## cannot promise what the game does not do. A spell is named by its id, by a tag ("tag:strike": see SkillsData) or by its element ("el:storm"), "*" is every spell and
## "plain" a plain blow. One power is a Dictionary:
##   on      what sets it off: swing (a basic attack, whomever it finds), hit, crit, kill, elite, hurt, dash, potion, orb, cast, tick (every `every` s near foes)
##           full (the stack `full` names is whole), change (the druid takes another shape)
##   of      cast: only this spell          by      hit, crit: only hits of this spell          need    only while this is so (see COND)
##   n / chance / icd   every nth time, how likely, seconds between
##   then: cast (a PROC, with mult and at: foe|me), play (another spell of the class, as he has it, with this share of its damage),
##         mimic (every "sentry" or "ally" of his does the same spell, with mult of its damage), sway, buff+dur+max, ward, heal,
##         power, cool [spell, seconds], ally [kind, seconds], recast (the spell goes off again for nothing), next (his next spell that deals
##         damage strikes so much harder), refund (this share of what the cast cost comes back), pop (the mark on this foe, or on a cast every mark, bursts),
##         stack+max+stay (one more of STACKS, gone after so many seconds)      keep+stay   a stack stays so long instead
##   lift+per+each+cap   these spells strike so much harder for each stack ("stack:<id>"), helper, turret, foe near, or point of Fury
##   spend+of+each   that spell uses all stacks up and strikes so much harder for each        swirl+each   a tornado about him while there are stacks: each strikes for so much
##   blast [+r, +pass_on]   his marks burst so much harder, farther, and pass to so many of the nearest
##   blade   plain blows hand to hand (WeaponController)      blows   plain blows strike so many times as hard (voiced: and what he wears for his spells counts for them)      dream   more damage for each thing worn, legendary or of a set, by its rank, while no set bonus is active (RunState)
##   while+mods [+per, cap]   stats lent as long as a condition holds, or per helper / sentry / burning foe ("have": as long as he has `spell` on his bar)
##   vs+more    more damage against foes in a state            tune   what it changes about a spell (SkillRunner.tune)
##   wheel+every   the element of the hour: so much more damage of it   joker   one more piece of every set worn (RelicsData.set_count)
##   Of a set's tiers: (2) opens up the spells it is about, (4) "guard" for playing them, (6) "might" or a tune's mult: terrible. guard and
##   might multiply on their own, outside armour and damage, so they are worth the same at every level (tests/bench_sets.gd). What is summoned
##   never grows stronger by a set: HE does, for each that stands.
##   close   the mage's spells are struck hand to hand (CloseData)      drain+most   this share of all damage he deals heals him, up to so much of his life a second,
##           twice as much of it while he is badly hurt      uses   one of these stacks is spent on it, and without one it does not go off
##   save+cd    death is refused once, with this much life     mods   plain stats
## Damage of a PROC is in seconds of plain blows, like the spells'.

const PROCS: Dictionary = {
	"fire": {"el": "fire", "shape": "nova", "r": 135.0, "sway": "burn", "col": Color(1.0, 0.45, 0.12), "say": "a burst of fire"},
	"glyph": {"el": "arcane", "shape": "nova", "r": 150.0, "col": Color(0.56, 0.36, 1.0), "say": "a burst of arcane light"},
	"frost": {"el": "frost", "shape": "nova", "r": 145.0, "sway": "chill", "col": Color(0.55, 0.85, 1.0), "say": "a burst of frost"},
	"poison": {"el": "shadow", "shape": "nova", "r": 150.0, "sway": "poison", "col": Color(0.5, 0.9, 0.2), "say": "a cloud of venom"},
	"void": {"el": "shadow", "shape": "nova", "r": 150.0, "col": Color(0.65, 0.35, 1.0), "say": "a burst of void"},
	"blood": {"el": "shadow", "shape": "nova", "r": 130.0, "col": Color(0.95, 0.12, 0.16), "say": "a burst of blood"},
	"dread": {"el": "storm", "shape": "nova", "r": 150.0, "sway": "stun", "col": Color(1.0, 0.86, 0.45), "say": "a stunning shock"},
	"quake": {"el": "fire", "shape": "nova", "r": 165.0, "sway": "stun", "kb": 200.0, "col": Color(0.85, 0.66, 0.42), "say": "an earthquake that stuns"},
	"star": {"el": "storm", "shape": "nova", "r": 280.0, "col": Color(0.9, 0.75, 1.0), "say": "a wave of starlight"},
	"stars": {"el": "storm", "shape": "rain", "n": 7, "r": 340.0, "dur": 1.8, "hit_r": 135.0, "hunts": true, "col": Color(0.62, 0.55, 1.0), "say": "all of them fall, each on somebody"},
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
	"chains": {"el": "fire", "shape": "nova", "r": 215.0, "sway": "burn", "look": "chains", "col": Color(1.0, 0.45, 0.12), "say": "both chains whirl about you and strike everyone around"},
	"bells": {"el": "storm", "shape": "spiral", "n": 1, "r": 260.0, "dur": 1.6, "size": 32.0, "col": Color(1.0, 0.86, 0.45), "say": "a ringing hammer that winds outward"},
	"pack": {"el": "shadow", "shape": "rain", "n": 9, "r": 460.0, "dur": 0.9, "hit_r": 80.0, "hunts": true, "look": "claws", "col": Color(0.78, 0.87, 1.0), "say": "the pack comes out of the moonlight and tears at them nine times, each"},
	"mountain": {"el": "frost", "shape": "rain", "n": 5, "r": 380.0, "dur": 0.7, "hit_r": 125.0, "hunts": true, "look": "boulder", "sway": "stun", "heavy": true, "col": Color(0.85, 0.62, 0.36), "say": "five boulders come down, each on somebody, and stun"},
	"hide": {"el": "frost", "shape": "nova", "look": "slam", "r": 175.0, "kb": 60.0, "col": Color(0.85, 0.62, 0.36), "say": "rock breaks out of your hide and strikes everyone near"},
	"chord": {"el": "storm", "shape": "nova", "r": 250.0, "look": "chord", "voiced": true, "col": Color(0.85, 0.35, 0.95), "say": "a power chord that strikes everyone around"},
	"riff": {"el": "storm", "shape": "wave", "w": 190.0, "len": 560.0, "speed": 1150.0, "look": "riff", "voiced": true, "col": Color(0.85, 0.35, 0.95), "say": "a riff that runs through everyone before you"},
	"hole": {"el": "shadow", "shape": "field", "r": 150.0, "dur": 1.6, "tick": 0.3, "pull": 240.0, "col": Color(0.65, 0.35, 1.0), "say": "a hole that drags foes in, every third of a second"},
}

## What a power may count. name: in the HUD, one: on a card, icon: whose picture. fed: it stays as long as he deals damage. of: each element or shape counts once.
const STACKS: Dictionary = {
	"grace": {"name": "GRACE", "one": "stack of Grace", "icon": "g_storms_head", "col": Color(1.0, 0.8, 0.3), "fed": true, "gone": "without dealing damage"},
	"note": {"name": "NOTES", "one": "note", "icon": "g_metal_head", "col": Color(0.85, 0.35, 0.95), "fed": true, "gone": "without dealing damage"},
	"star": {"name": "STARS", "one": "lit star", "icon": "g_star_head", "col": Color(0.9, 0.85, 1.0), "gone": "without a spell", "whole": "When all seven are lit"},
	"element": {"name": "ELEMENTS", "one": "element used in the last 8 s", "icon": "g_verdict_head", "col": Color(0.75, 0.6, 1.0), "of": "element", "counts": "its element counts for %s s"},
	"scent": {"name": "SCENT OF BLOOD", "one": "scent of blood", "icon": "g_moon_head", "col": Color(0.95, 0.35, 0.35), "fed": true, "gone": "without dealing damage"},
	"wrath": {"name": "WEIGHT", "one": "stack of weight", "icon": "g_jade_head", "col": Color(1.0, 0.65, 0.28), "fed": true, "gone": "without dealing damage, and you grow with each"},
	"nature": {"name": "NATURE", "one": "different nature spell you used in the last 8 s", "icon": "g_dragon_head", "col": Color(0.45, 0.95, 0.55), "of": "spell", "counts": "it counts for %s s, each spell once"},
	"toll": {"name": "TOLLS", "one": "toll", "icon": "g_bell_head", "col": Color(1.0, 0.86, 0.45), "gone": "without a hammer that strikes"},
	"reap": {"name": "REAPED", "one": "stack of the harvest", "icon": "g_waste_head", "col": Color(1.0, 0.45, 0.3), "gone": "without a strike"},
	"chain": {"name": "CHAINS", "one": "freed chain", "icon": "g_phoenix_head", "col": Color(1.0, 0.5, 0.15), "gone": "without a spell"},
	"shape": {"name": "SHAPES", "one": "shape you wore in the last 12 s", "icon": "g_moon_head", "col": Color(0.7, 0.82, 1.0), "of": "shape", "counts": "both shapes count for %s s"},
}

## condition -> how a card says it
const COND: Dictionary = {"moving": "while you move", "still": "while you stand still", "hurt": "below 40% life", "whole": "above 85% life", "crowd": "with four foes close by",
	"rich": "with 75 Power or more", "unhurt": "when nothing has hurt you for 4 s", "great": "for 12 s after a great spell", "boss": "in a boss fight", "knife": "with a knife in your hand", "heavy": "at ten stacks of weight", "ground": "while you stand on your Consecration",
	"beast": "in the shape of a beast", "man": "in your own shape", "bear": "in the shape of the bear", "wolf": "in the shape of the wolf", "stag": "in the shape of the stag", "caster": "while you are neither wolf nor bear"}
const VS: Dictionary = {"burning": "burning", "poisoned": "poisoned", "held": "chilled or stunned", "whole": "unhurt", "dying": "nearly dead", "elite": "elite", "doomed": "mortally wounded", "far": "distant", "near": "within arm's reach of you", "marked": "marked"}
const PER: Dictionary = {"ally": "helper at your side", "sentry": "turret standing", "burning": "burning foe nearby", "near": "foe close by", "fuel": "point of Power you have"}
const ON: Dictionary = {"swing": "With every basic attack, whether it hits or not", "hit": "When you hit", "crit": "On a critical hit", "kill": "When a foe dies", "elite": "When an elite dies", "hurt": "When you are struck", "dash": "When you dash", "potion": "When you drink a potion",
	"orb": "When you take a healing orb", "change": "When you change shape"}

## Which class an item without a weapon is made for (the rest serve everyone), and a weapon that is not of its arm's class: the hunter's knives. One for every place on the body, for every class.
const MADE_FOR: Dictionary = {
	"g_storm_head": "hunter", "g_storm_torso": "hunter", "g_storm_legs": "hunter", "g_storm_weapon": "hunter", "g_storm_arml": "hunter", "g_storm_pants": "hunter", "a_stymphalian": "hunter", "r_houyi": "hunter", "t_actaeon": "hunter", "m_philoctetes": "hunter", "p_chiron": "hunter", "l_ceryneian": "hunter",
	"r_polycrates": "hunter", "r_atalanta": "hunter", "w_daggers_meleager": "hunter", "w_daggers_skadi": "hunter", "w_daggers_mixcoatl": "hunter", "w_daggers_cailleach": "hunter", "a_horus": "hunter", "h_hades": "hunter", "s_garuda": "hunter", "t_nessus": "hunter", "m_arachne": "hunter", "p_orion": "hunter", "l_perseus": "hunter",
	"g_brood_head": "druid", "g_brood_shoulders": "druid", "g_brood_torso": "druid", "g_brood_arml": "druid", "g_brood_pants": "druid", "g_brood_weapon": "druid", "g_brood_legs": "druid", "g_brood_ring": "druid", "a_jormungandr": "druid", "m_grendel": "druid", "p_yaga": "druid", "t_cernunnos": "druid",
	"r_freyja": "druid", "r_lycaon": "druid", "s_tlaloc": "druid", "a_wadjet": "druid", "h_awe": "druid", "s_veles": "druid", "t_boar": "druid", "m_jarn": "druid", "p_enkidu": "druid", "l_talaria": "druid",
	"g_cyber_head": "monk", "g_cyber_torso": "monk", "g_cyber_legs": "monk", "g_cyber_weapon": "monk", "g_cyber_armr": "monk", "g_cyber_pants": "monk", "a_wujing": "monk", "r_erlang": "monk", "t_wutugu": "monk", "m_jingwei": "monk", "p_zhongkui": "monk", "l_fengbo": "monk",
	"r_gyges": "monk", "r_fillet": "monk", "l_bodhidharma": "monk", "a_lugh": "monk", "h_laurel": "monk", "s_hanuman": "monk", "t_osiris": "monk", "m_hermes": "monk", "p_oya": "monk", "l_league": "monk",
	"g_star_head": "mage", "g_star_torso": "mage", "g_star_pants": "mage", "g_star_legs": "mage", "g_star_weapon": "mage", "g_star_ring": "mage", "a_snowqueen": "mage", "r_boreas": "mage", "m_yuki": "mage", "t_morozko": "mage", "p_raijin": "mage", "l_raiju": "mage",
	"r_solomon": "mage", "r_apollonius": "mage", "a_harmonia": "mage", "h_tarnhelm": "mage", "s_surt": "mage", "t_karna": "mage", "m_nuada": "mage", "p_megin": "mage", "l_hermod": "mage",
	"g_berserk_head": "knight", "g_berserk_torso": "knight", "g_berserk_arml": "knight", "g_berserk_armr": "knight", "g_berserk_pants": "knight", "g_berserk_legs": "knight", "g_berserk_amulet": "knight", "g_berserk_ring": "knight", "g_rev_head": "knight", "g_rev_amulet": "knight", "g_rev_torso": "knight", "g_rev_arml": "knight", "g_rev_pants": "knight", "g_rev_weapon": "knight", "g_rev_armr": "knight", "g_rev_legs": "knight", "g_waste_head": "knight", "g_waste_shoulders": "knight", "g_waste_torso": "knight", "g_waste_arml": "knight", "g_waste_legs": "knight", "g_waste_weapon": "knight", "g_waste_pants": "knight", "g_waste_ring": "knight",
	"r_tyr": "knight", "r_olifant": "knight", "a_isis": "knight", "h_ajax": "knight", "s_atlas": "knight", "t_achilles": "knight", "m_hector": "knight", "p_gilgamesh": "knight", "l_ajax": "knight",
	"w_blade_ganjiang": "monk", "w_blade_moye": "monk", "w_blade_muramasa": "monk", "w_blade_qinggang": "monk", "w_blade_asi": "monk", "w_blade_taia": "monk", "w_blade_totsuka": "monk", "w_blade_heaven": "monk", "w_blade_crow": "monk", "w_talon_tefnut": "druid", "w_talon_loviatar": "druid", "w_talon_amarok": "druid", "w_talon_onikuma": "druid", "w_talon_callisto": "druid", "w_branch_yggdrasil": "druid", "w_branch_dodona": "druid", "w_branch_leshy": "druid", "w_branch_sisyphus": "druid", "w_axe_parashu": "druid", "w_axe_labrys": "druid", "w_axe_pangu": "druid", "w_axe_oshe": "druid", "w_axe_xingtian": "druid", "w_axe_ukko": "druid", "w_axe_sagaris": "druid", "w_axe_hel": "druid",
}

const ITEMS: Dictionary = {
	# --- for everyone
	"r_andvari": [{"on": "kill", "buff": {"damage": 0.09}, "dur": 9.0, "max": 16}],
	"r_draupnir": [{"on": "tick", "every": 10.0, "buff": {"damage": 1.8}, "dur": 4.0}],
	"r_nibelung": [{"on": "hit", "chance": 0.3, "icd": 0.4, "cool": ["*", 0.8]}],
	"r_proteus": [{"joker": 1}],
	"a_khepri": [{"save": 0.5, "cd": 75.0}, {"while": "hurt", "mods": {"guard": 0.25}}],
	"a_morpheus": [{"dream": [0.3, 0.7, 1.7]}],
	"a_brisingamen": [{"on": "hit", "chance": 0.15, "icd": 1.0, "cast": "lava", "mult": 0.8}],
	"a_gorgon": [{"on": "crit", "chance": 0.25, "icd": 1.2, "cast": "dread", "mult": 6.0}],
	"h_ariadne": [{"vs": "held", "more": 0.8}],
	"h_tezca": [{"on": "hit", "chance": 0.15, "icd": 0.5, "cast": "embers", "mult": 1.2}],
	"h_minos": [{"on": "elite", "buff": {"damage": 1.2}, "dur": 30.0}],
	"s_medusa": [{"on": "hurt", "chance": 0.6, "icd": 1.0, "cast": "knives", "mult": 6.0, "at": "me"}],
	"s_valkyrie": [{"while": "moving", "mods": {"guard": 0.18, "damage": 0.35}}],
	"s_talos": [{"on": "cast", "of": "tag:power", "buff": {"guard": 0.35}, "dur": 5.0}],
	"s_empedocles": [{"wheel": 1.5, "every": 5.0}],
	"t_beowulf": [{"on": "kill", "n": 8, "heal": 0.2}, {"mods": {"max_health": 0.2}}],
	"t_fleece": [{"on": "elite", "heal": 0.4, "power": 60.0}, {"while": "whole", "mods": {"damage": 0.5}}],
	"t_nemean": [{"on": "hurt", "icd": 12.0, "ward": 0.6}],
	"m_heracles": [{"on": "hit", "by": "plain", "n": 6, "icd": 0.5, "cast": "quake", "mult": 8.0}],
	"m_pollux": [{"on": "hit", "by": "plain", "chance": 0.3, "cast": "knife", "mult": 3.0}],
	"m_hephaestus": [{"on": "crit", "sway": "burn"}, {"vs": "burning", "more": 0.7}],
	"m_witching": [{"on": "tick", "every": 10.0, "buff": {"crit": 0.5, "crit_dmg": 0.5, "past_crit": 0.25, "past_crit_dmg": 0.5}, "dur": 5.0, "shout": "WITCHING HOUR"}],
	"p_hippolyta": [{"mods": {"crit_dmg": 1.4}}],
	"p_aphrodite": [{"on": "kill", "heal": 0.03}, {"while": "crowd", "mods": {"damage": 0.7}}],
	"p_morrigan": [{"on": "orb", "cast": "fire", "mult": 12.0, "at": "me"}, {"on": "orb", "buff": {"damage": 0.6}, "dur": 12.0}],
	"l_theseus": [{"on": "dash", "cool": ["*", 1.6]}],
	"l_vidar": [{"on": "tick", "every": 0.45, "need": "moving", "cast": "trail", "mult": 1.5, "at": "me"}],
	"l_achilles": [{"on": "cast", "of": "tag:move", "chance": 0.45, "recast": true}],
	# --- demon hunter
	"r_polycrates": [{"tune": {"spell": "night_companions", "add": {"n": 1}}}, {"while": "per", "per": "ally", "cap": 6, "mods": {"crit": 0.07, "damage": 0.12}}],
	"r_atalanta": [{"while": "rich", "mods": {"damage": 0.6}}, {"on": "hit", "by": "tag:strike", "icd": 0.4, "power": 3.0}],
	"a_horus": [{"tune": {"spell": "thrown_knife", "mult": 2.2}}, {"vs": "whole", "more": 0.8}],
	"h_hades": [{"tune": {"spell": "cover_of_night", "times": {"hide": 1.6, "cd": 0.5}}}, {"on": "cast", "of": "cover_of_night", "buff": {"damage": 0.6}, "dur": 6.0}],
	"s_garuda": [{"tune": {"spell": "splinter_volley", "mult": 2.2}}, {"on": "cast", "of": "tumble", "buff": {"damage": 0.5}, "dur": 5.0}],
	"t_nessus": [{"tune": {"spell": "undying_rage", "times": {"cd": 0.6}}}, {"vs": "burning", "more": 0.6}],
	"m_arachne": [{"tune": {"spell": "knife_fan", "mult": 1.6, "set": {"back": true}, "say": "the knives hang on threads and come back to you"}}, {"tune": {"spell": "shadow_cloak", "times": {"dur": 1.5, "cd": 0.6}}}],
	"p_orion": [{"tune": {"spell": "watcher", "add": {"max": 1}, "times": {"rate": 0.6}}}, {"while": "per", "per": "sentry", "cap": 6, "mods": {"damage": 0.12}}],
	"l_perseus": [{"mods": {"dash_charges": 1.0}}, {"tune": {"spell": "tumble", "times": {"cost": 0.3}}}, {"on": "cast", "of": "tumble", "buff": {"guard": 0.35}, "dur": 3.0}],
	"w_bow_heracles": [{"tune": {"spell": "laden_arrow", "mult": 1.25, "add": {"n": 2}, "set": {"spread": 34.0}}}],
	"w_bow_odysseus": [{"tune": {"spell": "splinter_volley", "mult": 2.6, "add": {"n": 6}, "times": {"spread": 1.3}}}],
	"w_bow_artemis": [{"on": "cast", "of": "tag:move", "buff": {"crit": 0.6}, "dur": 5.0}, {"mods": {"crit_dmg": 1.4}}],
	"w_bow_sharanga": [{"on": "cast", "of": "tumble", "cast": "knives", "mult": 5.0, "at": "me"}],
	"w_bow_failnot": [{"tune": {"spell": "watcher", "mult": 1.5, "add": {"max": 2}, "times": {"cd": 0.6}}}],
	"w_bow_pinaka": [{"tune": {"spell": "watcher", "mult": 1.8, "times": {"rate": 0.5}}}],
	"w_bow_gandiva": [{"tune": {"spell": "avatar_of_vengeance", "times": {"dur": 1.5}}}, {"while": "great", "mods": {"damage": 0.9}}],
	"w_bow_apollo": [{"tune": {"spell": "avatar_of_vengeance", "times": {"cd": 0.5}}}, {"on": "cast", "of": "avatar_of_vengeance", "heal": 0.4}],
	"w_gun_prometheus": [{"tune": {"spell": "laden_arrow", "mult": 4.6}}],
	"w_gun_thunderbird": [{"tune": {"spell": "triple_shot", "mult": 2.2, "add": {"n": 2}, "times": {"spread": 1.8, "gain": 1.5}}}],
	"w_gun_vajra": [{"on": "cast", "of": "tag:move", "cast": "bolt", "mult": 20.0}],
	"w_gun_sudarshana": [{"on": "cast", "of": "tag:guard", "cast": "blades", "mult": 2.2, "at": "me"}],
	"w_gun_keraunos": [{"tune": {"spell": "running_fire", "mult": 2.4}}],
	"w_gun_perun": [{"on": "cast", "of": "tag:power", "cast": "storm", "mult": 1.8}],
	"w_gun_brahmastra": [{"tune": {"spell": "knife_fan", "mult": 2.7}}],
	"w_gun_agni": [{"tune": {"spell": "laden_arrow", "mult": 1.6, "times": {"cd": 0.65}}}, {"on": "hit", "by": "laden_arrow", "sway": "burn"}],
	"w_daggers_meleager": [{"tune": {"spell": "thrown_knife", "mult": 2.1, "times": {"cd": 0.7}}}],
	"w_daggers_skadi": [{"tune": {"spell": "knife_fan", "mult": 2.4, "set": {"sway": "chill"}}}],
	"w_daggers_mixcoatl": [{"on": "hit", "by": "plain", "n": 6, "play": "knife_fan", "mult": 1.0}],
	"w_daggers_cailleach": [{"tune": {"spell": "cover_of_night", "times": {"cd": 0.5}}}, {"on": "cast", "of": "cover_of_night", "buff": {"crit": 0.4, "crit_dmg": 0.8}, "dur": 8.0}],
	# Running Fire and the Avatar of Vengeance
	"g_storm_head": [{"tune": {"spell": "avatar_of_vengeance", "times": {"cd": 0.8}}}, {"on": "hit", "by": "running_fire", "cool": ["avatar_of_vengeance", 0.2]}],
	"g_storm_torso": [{"while": "great", "mods": {"guard": 0.35}}],
	"g_storm_legs": [{"tune": {"spell": "running_fire", "times": {"cost": 0.5}}}, {"while": "moving", "mods": {"damage": 0.6}}],
	"g_storm_weapon": [{"tune": {"spell": "running_fire", "mult": 6.4, "add": {"n": 1}}}],
	"g_storm_arml": [{"tune": {"spell": "running_fire", "mult": 6.6}}],
	"g_storm_pants": [{"on": "hit", "by": "running_fire", "n": 6, "cast": "storm", "mult": 9.0}],
	# the Laden Arrow and the Triple Shot
	"a_stymphalian": [{"on": "hit", "by": "triple_shot", "buff": {"damage": 0.18}, "dur": 6.0, "max": 8}],
	"r_houyi": [{"tune": {"spell": "laden_arrow", "mult": 3.0}}, {"on": "cast", "of": "laden_arrow", "chance": 0.35, "recast": true}],
	"t_actaeon": [{"on": "cast", "of": "tag:power", "buff": {"guard": 0.35}, "dur": 5.0}],
	"m_philoctetes": [{"tune": {"spell": "triple_shot", "mult": 7.0}}, {"on": "hit", "by": "triple_shot", "cool": ["laden_arrow", 0.4]}],
	"p_chiron": [{"tune": {"spell": "laden_arrow", "mult": 5.0, "times": {"cost": 0.4, "cd": 0.6, "r": 1.3}}}],
	"l_ceryneian": [{"on": "cast", "of": "laden_arrow", "play": "triple_shot", "mult": 3.0}, {"mods": {"dash_charges": 1.0}}],
	# --- druid
	"r_freyja": [{"while": "beast", "mods": {"damage": 0.7}}],
	"r_lycaon": [{"on": "change", "buff": {"crit": 0.4, "attack_speed": 0.3}, "dur": 5.0}, {"tune": {"spell": "crushing_paws", "mult": 2.0}}],
	"a_wadjet": [{"tune": {"spell": "great_hunt", "times": {"cd": 0.6}}}, {"while": "per", "per": "ally", "cap": 10, "mods": {"crit": 0.05, "guard": 0.03}}],
	"h_awe": [{"tune": {"spell": "great_bear", "times": {"dur": 1.4, "turns_s": 1.4}}}, {"while": "bear", "mods": {"guard": 0.2, "damage": 0.4}}],
	"s_veles": [{"tune": {"spell": "great_hunt", "add": {"n": 2}}}, {"while": "per", "per": "ally", "cap": 10, "mods": {"damage": 0.1}}],
	"s_tlaloc": [{"tune": {"spell": "clashing_earth", "mult": 2.2}}, {"tune": {"spell": "whirlwind_child", "mult": 1.8, "add": {"n": 1}, "set": {"spread": 50.0}}}],
	"t_boar": [{"tune": {"spell": "stone_bulwark", "times": {"ward": 1.6, "cd": 0.6}}}, {"tune": {"spell": "rolling_stone", "mult": 1.6, "add": {"n": 1}, "set": {"spread": 26.0}}}],
	"m_jarn": [{"tune": {"spell": "storm_call", "mult": 2.0, "add": {"n": 4}}}],
	"p_enkidu": [{"tune": {"spell": "rending_claws", "mult": 2.0}}, {"tune": {"spell": "rabid_bite", "times": {"venom": 2.5, "r": 1.3}}}],
	"l_talaria": [{"tune": {"spell": "trample", "mult": 2.0, "times": {"cd": 0.5}}}, {"on": "cast", "of": "trample", "play": "cutting_gale", "mult": 4.0}],
	"w_spear_achilles": [{"tune": {"spell": "cutting_gale", "mult": 5.0}}],
	"w_spear_trishula": [{"tune": {"spell": "cutting_gale", "mult": 1.3, "add": {"n": 2}, "set": {"spread": 26.0}}}],
	"w_spear_lugh": [{"tune": {"spell": "rending_claws", "mult": 2.6}}, {"on": "kill", "chance": 0.25, "cool": ["trample", 9.0]}],
	"w_spear_trident": [{"on": "cast", "of": "trample", "cast": "storm", "mult": 2.2, "at": "me"}],
	"w_spear_areadbhar": [{"tune": {"spell": "clashing_earth", "mult": 2.6}}],
	"w_spear_gaebolg": [{"tune": {"spell": "clashing_earth", "mult": 1.3, "add": {"n": 2}, "set": {"r": 120.0, "sway": "stun"}}}],
	"w_spear_gungnir": [{"tune": {"spell": "the_uprooting", "mult": 4.0}}],
	"w_spear_ares": [{"tune": {"spell": "the_uprooting", "mult": 1.3, "times": {"cd": 0.5}}}],
	"w_axe_parashu": [{"while": "bear", "mods": {"damage": 0.9}}, {"while": "wolf", "mods": {"attack_speed": 0.3, "damage": 0.5}}, {"while": "man", "mods": {"skill_dmg": 0.6}}],
	"w_axe_labrys": [{"while": "wolf", "mods": {"attack_speed": 0.4, "crit": 0.2, "crit_dmg": 0.5}}],
	"w_axe_oshe": [{"while": "man", "mods": {"skill_dmg": 0.8}}, {"tune": {"spell": "storm_call", "times": {"cd": 0.6}}}],
	"w_axe_xingtian": [{"tune": {"spell": "rolling_stone", "mult": 2.7}}],
	"w_axe_pangu": [{"tune": {"spell": "crushing_paws", "mult": 3.3}}, {"on": "hit", "by": "plain", "need": "bear", "n": 4, "cast": "quake", "mult": 4.0}],
	"w_axe_ukko": [{"tune": {"spell": "storm_call", "mult": 2.6}}],
	"w_axe_sagaris": [{"tune": {"spell": "great_hunt", "add": {"n": 2}, "times": {"cd": 0.6}}}],
	"w_axe_hel": [{"tune": {"spell": "whirlwind_child", "mult": 4.0, "add": {"n": 1}, "set": {"spread": 50.0}}}],
	# the Great Hunt, and what the Loom Mother sends
	"g_brood_head": [{"tune": {"spell": "great_hunt", "all": true}}],
	"g_brood_shoulders": [{"on": "tick", "every": 4.0, "ally": ["spider", 14.0]}],
	"g_brood_torso": [{"while": "per", "per": "ally", "cap": 10, "mods": {"guard": 0.04}}],
	"g_brood_arml": [{"lift": ["rending_claws", "great_hunt"], "per": "ally", "each": 2.4, "cap": 10}],
	"g_brood_pants": [{"on": "kill", "chance": 0.3, "icd": 0.5, "ally": ["spider", 10.0]}],
	"g_brood_weapon": [{"while": "per", "per": "ally", "cap": 10, "mods": {"damage": 1.3}}, {"on": "hit", "by": "plain", "sway": "poison"}],
	"g_brood_legs": [{"on": "dash", "cast": "web", "mult": 2.0, "at": "me"}, {"vs": "held", "more": 0.6}],
	"g_brood_ring": [{"on": "cast", "of": "great_hunt", "ally": ["loom_mother", 16.0]}, {"tune": {"spell": "great_hunt", "times": {"cd": 0.8}}}],
	# one spell or two each
	"a_jormungandr": [{"tune": {"spell": "rabid_bite", "mult": 4.0, "times": {"venom": 2.5, "cd": 0.5}}}, {"vs": "poisoned", "more": 0.7}],
	"m_grendel": [{"tune": {"spell": "rending_claws", "mult": 2.4}}, {"tune": {"spell": "crushing_paws", "mult": 3.0}}],
	"p_yaga": [{"tune": {"spell": "whirlwind_child", "mult": 5.2, "times": {"dur": 1.4}}}, {"tune": {"spell": "clashing_earth", "mult": 2.2, "times": {"cost": 0.5}}}],
	"t_cernunnos": [{"tune": {"spell": "form:wolf", "mult": 6.0}}, {"on": "cast", "of": "tag:great", "buff": {"guard": 0.4}, "dur": 10.0}],
	# --- monk
	"r_gyges": [{"blast": 2.0, "r": 1.3}, {"on": "cast", "of": "flying_kick", "buff": {"crit": 0.4}, "dur": 3.0}],
	"r_fillet": [{"on": "crit", "icd": 0.3, "cool": ["great_bell", 1.0]}, {"mods": {"crit_dmg": 0.8}}],
	"a_lugh": [{"tune": {"spell": "spirit_host", "times": {"cd": 0.6, "dur": 1.5}}}, {"while": "per", "per": "ally", "cap": 10, "mods": {"attack_speed": 0.08, "crit": 0.03}}],
	"h_laurel": [{"tune": {"spell": "temple_aura", "all": true}}, {"on": "cast", "of": "temple_aura", "ward": 0.35}],
	"s_hanuman": [{"tune": {"spell": "crane_kick", "mult": 3.2, "times": {"r": 1.35}}}, {"tune": {"spell": "flying_kick", "mult": 2.5, "times": {"dist": 1.35}}}],
	"t_osiris": [{"tune": {"spell": "waking_hour", "times": {"dur": 1.5, "cd": 0.75}}}, {"on": "cast", "of": "tag:guard", "heal": 0.2}, {"on": "cast", "of": "tag:great", "buff": {"guard": 0.5}, "dur": 8.0}],
	"m_hermes": [{"tune": {"spell": "hundred_fists", "mult": 1.5, "add": {"times": 4}}}, {"tune": {"spell": "five_beasts", "mult": 2.4, "add": {"times": 2}}}],
	"p_oya": [{"tune": {"spell": "great_bell", "mult": 2.2, "times": {"r": 1.3, "cd": 0.6}}}],
	"l_league": [{"tune": {"spell": "spirit_host", "times": {"n": 2.0}}}],
	"l_bodhidharma": [{"blast": 1.6, "pass_on": 2}, {"on": "hit", "by": "hundred_fists", "cool": ["seven_gates", 0.8]}],
	"w_claws_cerberus": [{"tune": {"spell": "open_palm", "mult": 1.5, "add": {"n": 2}, "set": {"spread": 44.0, "sway": "burn"}}}],
	"w_claws_sphinx": [{"tune": {"spell": "hundred_fists", "mult": 1.8, "times": {"cost": 0.5, "r": 1.3}}}, {"on": "hit", "by": "hundred_fists", "cool": ["spirit_host", 0.5]}],
	"w_claws_nemean": [{"tune": {"spell": "ground_strike", "mult": 20.0}}],
	"w_claws_roc": [{"tune": {"spell": "crane_kick", "mult": 3.6, "times": {"cost": 0.5}}}],
	"w_claws_garuda": [{"tune": {"spell": "five_beasts", "mult": 2.8}}],
	"w_claws_garmr": [{"tune": {"spell": "five_beasts", "mult": 2.8, "times": {"r": 1.35}}}, {"on": "hit", "by": "five_beasts", "icd": 0.4, "heal": 0.02}],
	"w_claws_fenrir": [{"tune": {"spell": "spirit_host", "add": {"n": 1}}}, {"while": "per", "per": "ally", "cap": 10, "mods": {"damage": 0.15}}],
	"w_claws_chimera": [{"tune": {"spell": "hundred_fists", "mult": 2.4, "set": {"sway": "burn"}}}],
	"w_daggers_harpe": [{"tune": {"spell": "bursting_palm", "mult": 4.0}}, {"vs": "marked", "more": 0.9}],
	"w_daggers_medea": [{"tune": {"spell": "bursting_palm", "times": {"cd": 0.4, "cost": 0.3}}}, {"blast": 1.8}],
	"w_daggers_carnwennan": [{"tune": {"spell": "flying_kick", "mult": 11.0, "times": {"cd": 0.5, "w": 1.4}}}],
	"w_daggers_loki": [{"on": "cast", "of": "tag:move", "cast": "void", "mult": 5.0, "at": "me"}],
	"w_daggers_hecate": [{"tune": {"spell": "ground_strike", "mult": 2.2, "times": {"cd": 0.5}}}],
	"w_daggers_baldr": [{"tune": {"spell": "great_bell", "mult": 2.0}}],
	"w_daggers_fragarach": [{"tune": {"spell": "seven_gates", "mult": 2.6, "add": {"n": 4}}}],
	"w_daggers_kris": [{"on": "cast", "of": "seven_gates", "heal": 0.4}, {"tune": {"spell": "seven_gates", "mult": 1.4, "times": {"cd": 0.65}}}],
	# the Flying Kick
	"g_cyber_head": [{"on": "cast", "of": "flying_kick", "buff": {"damage": 0.45}, "dur": 5.0, "max": 4}],
	"g_cyber_torso": [{"on": "cast", "of": "tag:move", "buff": {"guard": 0.4}, "dur": 4.0}],
	"g_cyber_legs": [{"tune": {"spell": "flying_kick", "times": {"cd": 0.5, "dist": 1.2}}}],
	"g_cyber_weapon": [{"tune": {"spell": "flying_kick", "mult": 16.0}}, {"on": "hit", "by": "flying_kick", "icd": 0.4, "cast": "chain", "mult": 8.0}],
	"g_cyber_armr": [{"tune": {"spell": "open_palm", "mult": 3.4}}, {"on": "cast", "of": "open_palm", "cool": ["flying_kick", 0.8]}],
	"g_cyber_pants": [{"on": "cast", "of": "flying_kick", "play": "open_palm", "mult": 4.0}],
	# the Pushing Palm and the Ground Strike
	"a_wujing": [{"tune": {"spell": "ground_strike", "mult": 6.0, "times": {"cd": 0.6}}}],
	"r_erlang": [{"tune": {"spell": "open_palm", "mult": 6.5, "times": {"w": 1.3}}}],
	"t_wutugu": [{"on": "cast", "of": "tag:power", "buff": {"guard": 0.6}, "dur": 5.0}, {"tune": {"spell": "bursting_palm", "mult": 2.0}}],
	"m_jingwei": [{"on": "cast", "of": "open_palm", "chance": 0.4, "recast": true}],
	"p_zhongkui": [{"tune": {"spell": "open_palm", "times": {"cost": 0.5}, "set": {"kb": 0.0}, "say": "it no longer throws your foes back: they stay within your reach"}}, {"on": "hit", "by": "open_palm", "cool": ["ground_strike", 0.3]}],
	"l_fengbo": [{"on": "cast", "of": "ground_strike", "play": "open_palm", "mult": 2.5}],
	# --- mage
	"r_solomon": [{"tune": {"spell": "elemental", "add": {"n": 1}}}, {"while": "per", "per": "ally", "cap": 4, "mods": {"skill_dmg": 0.25}}],
	"r_apollonius": [{"tune": {"spell": "spell_boost", "times": {"dur": 1.4, "cd": 0.7}}}, {"on": "cast", "buff": {"skill_dmg": 0.12}, "dur": 7.0, "max": 7}],
	"a_harmonia": [{"tune": {"spell": "unmaking_ray", "mult": 1.8, "times": {"w": 1.6, "cost": 0.5}}}],
	"h_tarnhelm": [{"on": "cast", "chance": 0.4, "recast": true}],
	"s_surt": [{"tune": {"spell": "fireball", "mult": 2.4, "times": {"r": 1.25}}}, {"tune": {"spell": "falling_sun", "mult": 1.8}}],
	"t_karna": [{"tune": {"spell": "mail_of_frost", "times": {"ward": 2.0, "cd": 0.6}}}, {"while": "per", "per": "near", "cap": 5, "mods": {"guard": 0.04}}],
	"m_nuada": [{"tune": {"spell": "leaping_light", "mult": 1.5, "add": {"n": 3}}}, {"on": "hit", "by": "plain", "buff": {"attack_speed": 0.08}, "dur": 5.0, "max": 6}],
	"p_megin": [{"vs": "near", "more": 0.8}, {"tune": {"spell": "falling_sun", "times": {"cd": 0.6}}}],
	"l_hermod": [{"mods": {"move_speed": 0.1}}, {"on": "cast", "of": "thunderstep", "play": "ring_of_frost", "mult": 2.5}],
	"w_staff_merlin": [{"on": "cast", "of": "tag:power", "cast": "star", "mult": 9.0, "at": "me"}],
	"w_staff_caduceus": [{"tune": {"spell": "leaping_light", "mult": 4.6}}],
	"w_staff_thyrsus": [{"tune": {"spell": "magic_circle", "mult": 13.0, "times": {"r": 1.35, "cd": 0.6}}}],
	"w_staff_ruyi": [{"on": "hit", "by": "plain", "n": 3, "cast": "quake", "mult": 2.5}, {"tune": {"spell": "ice_teeth", "mult": 2.2, "times": {"size": 1.5}}}],
	"w_staff_was": [{"tune": {"spell": "unmaking_ray", "mult": 4.2}}],
	"w_staff_vainamoinen": [{"tune": {"spell": "thunder_strike", "mult": 2.7}}],
	"w_staff_gambanteinn": [{"tune": {"spell": "ice_teeth", "mult": 1.55, "add": {"n": 2}, "set": {"spread": 24.0}}}],
	"w_staff_circe": [{"tune": {"spell": "elemental", "times": {"dur": 1.5, "cd": 0.6}}}, {"while": "per", "per": "ally", "cap": 4, "mods": {"skill_dmg": 0.5}}],
	"w_orb_cintamani": [{"on": "cast", "of": "tag:strike", "chance": 0.5, "recast": true}],
	"w_orb_kanju": [{"tune": {"spell": "ring_of_frost", "mult": 3.0, "times": {"cd": 0.5}}}],
	"w_orb_phanes": [{"tune": {"spell": "fireball", "mult": 1.1, "add": {"n": 2}, "set": {"spread": 32.0}}}],
	"w_orb_mictlan": [{"tune": {"spell": "mail_of_frost", "times": {"dur": 1.6}}}, {"on": "hurt", "icd": 1.0, "cast": "frost", "mult": 4.0, "at": "me"}],
	"w_orb_urania": [{"tune": {"spell": "falling_sun", "mult": 2.6}}],
	"w_orb_eris": [{"tune": {"spell": "thunderstep", "mult": 4.5, "times": {"r": 1.3}}}],
	"w_orb_lapis": [{"on": "cast", "cycle": ["fire", "frost", "bolt", "void"], "mult": 2.0}],
	"w_orb_ryujin": [{"tune": {"spell": "thunder_strike", "mult": 1.5, "times": {"hit_r": 1.4, "cd": 0.5}}}],
	# the Arcane Ray
	"g_star_head": [{"tune": {"spell": "unmaking_ray", "mult": 3.8, "times": {"w": 1.3}}}],
	"g_star_torso": [{"on": "cast", "of": "tag:power", "buff": {"guard": 0.35}, "dur": 5.0}],
	"g_star_pants": [{"on": "hit", "by": "unmaking_ray", "n": 8, "cast": "star", "mult": 34.0, "at": "me"}],
	"g_star_legs": [{"on": "cast", "of": "thunderstep", "buff": {"damage": 0.6}, "dur": 5.0}, {"tune": {"spell": "thunderstep", "times": {"cd": 0.7}}}],
	"g_star_weapon": [{"tune": {"spell": "unmaking_ray", "mult": 2.6}}, {"lift": ["unmaking_ray"], "per": "fuel", "each": 0.004, "cap": 100}],
	"g_star_ring": [{"on": "cast", "of": "unmaking_ray", "buff": {"crit_dmg": 0.1}, "dur": 5.0, "max": 5}],
	# the Ice Lance and the Frost Nova
	"a_snowqueen": [{"on": "hit", "by": "ice_teeth", "chance": 0.25, "icd": 0.4, "cast": "frost", "mult": 8.0}],
	"r_boreas": [{"tune": {"spell": "ice_teeth", "mult": 3.8}}, {"vs": "held", "more": 0.15}],
	"m_yuki": [{"tune": {"spell": "ring_of_frost", "times": {"cd": 0.6}}}, {"on": "cast", "of": "ring_of_frost", "buff": {"damage": 0.25}, "dur": 4.0}, {"tune": {"spell": "ice_teeth", "times": {"cost": 0.5}}}],
	"t_morozko": [{"on": "cast", "of": "tag:strike", "buff": {"guard": 0.3}, "dur": 3.0}],
	# Chain Lightning and Thunder Strike
	"p_raijin": [{"tune": {"spell": "leaping_light", "mult": 1.4, "add": {"n": 1}}}, {"tune": {"spell": "thunder_strike", "mult": 1.3}}],
	"l_raiju": [{"tune": {"spell": "leaping_light", "times": {"cost": 0.5}}}, {"on": "hit", "by": "leaping_light", "cool": ["thunder_strike", 0.15]}],
	# --- knight
	"r_tyr": [{"tune": {"spell": "iron_vow", "all": true}}],
	"r_olifant": [{"on": "cast", "buff": {"damage": 0.08}, "dur": 8.0, "max": 10}, {"tune": {"spell": "blinding_shield", "mult": 2.5, "times": {"cd": 0.5, "r": 1.25}}}],
	"a_isis": [{"tune": {"spell": "circling_bells", "mult": 2.2}}, {"on": "hit", "by": "circling_bells", "icd": 0.25, "heal": 0.006}],
	"h_ajax": [{"tune": {"spell": "shield_bash", "mult": 2.6}}, {"on": "cast", "of": "shield_bash", "buff": {"armor": 0.07}, "dur": 5.0, "max": 5}],
	"s_atlas": [{"tune": {"spell": "old_guard", "add": {"n": 2}}}, {"tune": {"spell": "hallowed_ground", "mult": 2.5, "times": {"r": 1.3}}}],
	"t_achilles": [{"tune": {"spell": "iron_skin", "times": {"dur": 1.6, "cd": 0.7}}}, {"on": "hurt", "icd": 0.5, "cast": "blood", "mult": 6.0, "at": "me"}],
	"m_hector": [{"tune": {"spell": "circling_bells", "add": {"n": 2}}}],
	"p_gilgamesh": [{"tune": {"spell": "falling_star", "mult": 2.2, "times": {"cd": 0.5, "r": 1.2}}}],
	"l_ajax": [{"blows": 1.8}, {"tune": {"spell": "deep_pull", "times": {"cd": 0.6}}}],
	"w_sword_hrunting": [{"tune": {"spell": "reaping_circle", "mult": 2.6}}],
	"w_sword_kusanagi": [{"tune": {"spell": "righteous_blow", "mult": 2.2, "times": {"gain": 1.5}}}, {"on": "cast", "of": "tag:strike", "cast": "gale", "mult": 1.3, "at": "me"}],
	"w_sword_gram": [{"tune": {"spell": "iron_charge", "mult": 3.0, "times": {"cd": 0.6, "dur": 1.5}}}],
	"w_sword_durendal": [{"on": "cast", "of": "tag:move", "buff": {"guard": 0.4}, "dur": 5.0}, {"tune": {"spell": "shield_throw", "mult": 3.0, "add": {"n": 3}}}],
	"w_sword_caladbolg": [{"tune": {"spell": "heaven_fist", "mult": 2.3, "times": {"hit_r": 1.4}}}],
	"w_sword_joyeuse": [{"tune": {"spell": "heaven_ray", "mult": 2.2, "times": {"dur": 1.4, "cd": 0.7}}}],
	"w_sword_excalibur": [{"tune": {"spell": "oath_kept", "times": {"dur": 1.5, "cd": 0.65}}}, {"while": "great", "mods": {"damage": 1.8}}],
	"w_sword_solais": [{"on": "hit", "need": "great", "chance": 0.3, "icd": 0.25, "cast": "bolt", "mult": 4.0}],
	"w_sword_ascalon": [{"blows": 2.4}, {"mods": {"range": 0.45}}],
	"w_sword_hrotti": [{"blows": 2.0}, {"on": "hit", "by": "plain", "n": 5, "icd": 1.0, "cast": "quake", "mult": 16.0}],
	"w_hammer_sucellus": [{"tune": {"spell": "circling_bells", "mult": 2.2}}],
	"w_hammer_sharur": [{"tune": {"spell": "circling_bells", "mult": 1.1, "add": {"n": 2}}}],
	"w_hammer_bhima": [{"tune": {"spell": "falling_star", "mult": 3.5}}],
	"w_hammer_dagda": [{"on": "cast", "of": "tag:move", "heal": 0.15}, {"tune": {"spell": "hallowed_ground", "mult": 2.8}}],
	"w_hammer_vajra": [{"on": "cast", "of": "tag:power", "cast": "storm", "mult": 8.0, "at": "me"}],
	"w_hammer_kanabo": [{"blows": 2.1}, {"on": "hit", "by": "plain", "buff": {"crit_dmg": 0.1}, "dur": 5.0, "max": 8}],
	"w_hammer_mjolnir": [{"tune": {"spell": "day_of_stones", "mult": 4.6, "add": {"n": 6}, "times": {"dur": 1.3}}}],
	"w_hammer_perun": [{"tune": {"spell": "day_of_stones", "mult": 2.0, "times": {"cd": 0.5}, "set": {"sway": "stun"}}}],
	# the Champion of Light, Punish and Shield Throw
	"g_berserk_head": [{"tune": {"spell": "oath_kept", "times": {"dur": 1.3}}}, {"on": "hit", "by": "righteous_blow", "cool": ["oath_kept", 0.5]}],
	"g_berserk_torso": [{"while": "great", "mods": {"guard": 0.35}}, {"on": "hurt", "need": "great", "icd": 1.0, "cast": "blood", "mult": 6.0, "at": "me"}],
	"g_berserk_arml": [{"tune": {"spell": "shield_throw", "mult": 6.0, "times": {"cost": 0.5}}}],
	"g_berserk_armr": [{"tune": {"spell": "righteous_blow", "mult": 4.0, "times": {"gain": 1.5}}}],
	"g_berserk_pants": [{"tune": {"spell": "shield_throw", "mult": 2.6}}, {"on": "cast", "of": "shield_throw", "buff": {"guard": 0.3}, "dur": 4.0}],
	"g_berserk_legs": [{"tune": {"spell": "iron_charge", "mult": 2.5}}, {"on": "cast", "of": "iron_charge", "buff": {"damage": 1.2}, "dur": 6.0}],
	"g_berserk_amulet": [{"while": "great", "mods": {"damage": 1.8}}],
	"g_berserk_ring": [{"tune": {"spell": "righteous_blow", "mult": 3.1}}, {"on": "hit", "by": "righteous_blow", "buff": {"attack_speed": 0.05}, "dur": 5.0, "max": 8}],
	# the Phalanx and the Bombardment
	"g_rev_head": [{"tune": {"spell": "old_guard", "add": {"n": 2}}}, {"while": "per", "per": "ally", "cap": 10, "mods": {"damage": 0.2}}],
	"g_rev_amulet": [{"tune": {"spell": "old_guard", "times": {"dur": 1.5, "cd": 0.7}}}, {"on": "cast", "of": "tag:strike", "mimic": "ally", "mult": 0.5}],
	"g_rev_torso": [{"while": "per", "per": "ally", "cap": 8, "mods": {"guard": 0.07}}],
	"g_rev_arml": [{"on": "kill", "chance": 0.25, "icd": 1.0, "ally": ["soldier", 12.0]}],
	"g_rev_pants": [{"tune": {"spell": "day_of_stones", "times": {"cd": 0.6}}}, {"on": "cast", "of": "tag:great", "buff": {"guard": 0.4}, "dur": 8.0}],
	"g_rev_weapon": [{"while": "per", "per": "ally", "cap": 10, "mods": {"damage": 1.4}}],
	"g_rev_armr": [{"tune": {"spell": "day_of_stones", "mult": 4.5, "add": {"n": 3}}}],
	"g_rev_legs": [{"on": "cast", "of": "old_guard", "play": "day_of_stones", "mult": 0.6}],
	# the Sweeping Flail and the Shield Bash
	"g_waste_head": [{"tune": {"spell": "reaping_circle", "mult": 6.4}}],
	"g_waste_shoulders": [{"tune": {"spell": "reaping_circle", "times": {"cost": 0.5, "r": 1.2}}}, {"tune": {"spell": "shield_bash", "times": {"cost": 0.5, "r": 1.2}}}],
	"g_waste_torso": [{"on": "cast", "of": "reaping_circle", "buff": {"guard": 0.35}, "dur": 3.0}, {"on": "cast", "of": "shield_bash", "buff": {"armor": 0.15}, "dur": 3.0}],
	"g_waste_arml": [{"tune": {"spell": "shield_bash", "mult": 5.6}}],
	"g_waste_legs": [{"on": "hit", "by": "reaping_circle", "icd": 0.3, "heal": 0.008}, {"while": "moving", "mods": {"damage": 0.4}}],
	"g_waste_weapon": [{"on": "cast", "of": "tag:strike", "stack": "reap", "max": 8, "stay": 6.0}, {"lift": ["reaping_circle", "shield_bash"], "per": "stack:reap", "each": 0.5, "cap": 8}],
	"g_waste_pants": [{"on": "hit", "by": "reaping_circle", "n": 10, "cast": "dust", "mult": 10.0}],
	"g_waste_ring": [{"tune": {"spell": "shield_bash", "mult": 2.2}}, {"on": "cast", "of": "shield_bash", "buff": {"crit_dmg": 0.25}, "dur": 5.0, "max": 5}],
	# --- knight: weapons for a spell, an element, or a skin that holds
	"w_shield_aegis": [{"tune": {"spell": "blinding_shield", "mult": 3.5, "times": {"cd": 0.5}}}, {"vs": "held", "more": 0.5}],
	"w_shield_perseus": [{"tune": {"spell": "blinding_shield", "mult": 2.2}}, {"on": "cast", "of": "blinding_shield", "buff": {"crit": 0.4, "crit_dmg": 0.4}, "dur": 5.0}],
	"w_shield_ajax": [{"tune": {"spell": "shield_bash", "mult": 3.6}}, {"on": "cast", "of": "shield_bash", "n": 3, "play": "shield_throw", "mult": 2.0}],
	"w_shield_ancile": [{"tune": {"spell": "shield_throw", "mult": 1.6}}, {"on": "cast", "of": "shield_throw", "chance": 0.35, "recast": true}],
	"w_shield_pridwen": [{"tune": {"spell": "iron_charge", "mult": 2.4, "times": {"dur": 1.4}}}, {"on": "cast", "of": "iron_charge", "buff": {"guard": 0.35}, "dur": 6.0}],
	"w_shield_abas": [{"blows": 1.8}, {"on": "hit", "by": "plain", "buff": {"guard": 0.18}, "dur": 4.0}],
	"w_shield_evalach": [{"tune": {"spell": "heaven_fist", "mult": 2.0, "times": {"cost": 0.6}}}, {"on": "hit", "by": "heaven_fist", "icd": 0.3, "heal": 0.012}],
	"w_shield_svalinn": [{"tune": {"spell": "hallowed_ground", "mult": 2.2, "times": {"r": 1.25}}}, {"while": "have", "spell": "hallowed_ground", "mods": {"guard": 0.22}}],
	"w_shield_evening": [{"tune": {"spell": "old_guard", "add": {"n": 1}}}, {"while": "per", "per": "ally", "cap": 8, "mods": {"guard": 0.03, "damage": 0.2}}],
	"w_shield_ochain": [{"tune": {"spell": "righteous_blow", "mult": 2.2}}, {"on": "hurt", "chance": 0.5, "icd": 1.5, "cast": "dread", "mult": 8.0, "at": "me"}],
	"w_shield_teueuelli": [{"tune": {"spell": "falling_star", "mult": 2.0, "times": {"cd": 0.6}}}, {"on": "cast", "of": "falling_star", "buff": {"damage": 0.6}, "dur": 5.0}],
	"w_sword_tizona": [{"tune": {"spell": "el:storm", "times": {"cost": 0.75}}}, {"while": "rich", "mods": {"damage": 0.5}}],
	"w_sword_dyrnwyn": [{"tune": {"spell": "el:fire", "mult": 1.8, "times": {"cost": 0.6}}}],
	"w_sword_curtana": [{"tune": {"spell": "heaven_ray", "mult": 1.9}}, {"while": "have", "spell": "heaven_ray", "mods": {"guard": 0.2}}],
	"w_hammer_yagrush": [{"tune": {"spell": "reaping_circle", "mult": 3.6, "times": {"cost": 0.5}}}],
	"w_hammer_aymur": [{"on": "hit", "by": "circling_bells", "n": 12, "cast": "quake", "mult": 9.0}, {"while": "have", "spell": "circling_bells", "mods": {"guard": 0.18}}],
	# --- hunter: weapons for a spell, an element, or a skin that holds
	"w_bow_ullr": [{"tune": {"spell": "splinter_volley", "mult": 1.7}}, {"on": "cast", "of": "splinter_volley", "n": 5, "play": "triple_shot", "mult": 5.0}],
	"w_bow_arash": [{"tune": {"spell": "triple_shot", "mult": 2.6}}, {"on": "hit", "by": "triple_shot", "icd": 0.4, "buff": {"attack_speed": 0.06}, "dur": 5.0, "max": 6}],
	"w_bow_mergen": [{"tune": {"spell": "el:storm", "times": {"cost": 0.65}}}, {"while": "have", "spell": "splinter_volley", "mods": {"guard": 0.15}}],
	"w_bow_arawn": [{"tune": {"spell": "night_companions", "times": {"cd": 0.6}}}, {"while": "have", "spell": "night_companions", "mods": {"minion_dmg": 0.5}}],
	"w_crossbow_zhuge": [{"tune": {"spell": "running_fire", "mult": 2.7, "times": {"cost": 0.5}}}],
	"w_crossbow_tell": [{"tune": {"spell": "triple_shot", "mult": 1.8}}, {"on": "cast", "of": "triple_shot", "chance": 0.35, "recast": true}],
	"w_crossbow_turtle": [{"tune": {"spell": "splinter_volley", "mult": 1.8, "add": {"n": 8}}}],
	"w_knife_kila": [{"tune": {"spell": "thrown_knife", "mult": 2.0, "set": {"sway": "stun"}}}],
	"w_knife_seax": [{"tune": {"spell": "thrown_knife", "mult": 1.6}}, {"vs": "elite", "more": 0.9}],
	"w_knife_itztli": [{"tune": {"spell": "el:shadow", "times": {"cost": 0.4, "cd": 0.85}}}],
	"w_knife_herne": [{"tune": {"spell": "night_companions", "add": {"n": 1}}}, {"while": "per", "per": "ally", "cap": 6, "mods": {"damage": 0.15}}],
	"w_knife_perchta": [{"tune": {"spell": "knife_fan", "mult": 1.7}}, {"while": "have", "spell": "shadow_cloak", "mods": {"guard": 0.2}}],
	# --- monk: weapons for a spell, an element, or a skin that holds
	"w_blade_ganjiang": [{"tune": {"spell": "crane_kick", "mult": 2.6, "set": {"sway": "burn"}}}, {"on": "cast", "of": "crane_kick", "n": 6, "play": "great_bell", "mult": 1.0}],
	"w_blade_moye": [{"tune": {"spell": "great_bell", "mult": 1.5, "times": {"r": 1.2}}}, {"on": "cast", "of": "great_bell", "buff": {"damage": 0.7}, "dur": 6.0}],
	"w_blade_muramasa": [{"tune": {"spell": "crane_kick", "mult": 2.8}}, {"on": "hit", "by": "crane_kick", "icd": 0.3, "heal": 0.012}],
	"w_blade_qinggang": [{"on": "cast", "of": "crane_kick", "buff": {"attack_speed": 0.08, "damage": 0.12}, "dur": 5.0, "max": 6}, {"while": "have", "spell": "crane_kick", "mods": {"guard": 0.2}}],
	"w_blade_asi": [{"tune": {"spell": "great_bell", "mult": 1.4, "times": {"cd": 0.55, "cost": 0.6}}}, {"while": "have", "spell": "great_bell", "mods": {"guard": 0.22}}],
	"w_blade_taia": [{"tune": {"spell": "open_palm", "mult": 8.0, "times": {"w": 1.3}}}],
	"w_blade_totsuka": [{"tune": {"spell": "flying_kick", "mult": 2.0, "times": {"dist": 1.3}}}, {"on": "hit", "by": "flying_kick", "icd": 0.5, "cast": "storm", "mult": 2.5}],
	"w_blade_heaven": [{"tune": {"spell": "el:storm", "times": {"cost": 0.6}, "mult": 1.6}}],
	"w_blade_crow": [{"tune": {"spell": "bursting_palm", "mult": 5.0}}, {"blast": 2.6}],
	"w_daggers_ngmui": [{"tune": {"spell": "hundred_fists", "mult": 2.6, "add": {"times": 3}}}, {"while": "have", "spell": "hundred_fists", "mods": {"guard": 0.18}}],
	"w_claws_narasimha": [{"on": "cast", "of": "five_beasts", "chance": 0.5, "recast": true}, {"while": "have", "spell": "temple_aura", "mods": {"guard": 0.2}}],
	"w_claws_bast": [{"tune": {"spell": "el:shadow", "times": {"cost": 0.4, "cd": 0.85}}}, {"tune": {"spell": "spirit_host", "times": {"dur": 1.4}}}],
	# --- mage: weapons for a spell, an element, or a skin that holds
	"w_book_thoth": [{"tune": {"spell": "el:arcane", "times": {"cost": 0.6}}}],
	"w_book_fulgurales": [{"tune": {"spell": "el:storm", "times": {"cost": 0.5}}}, {"on": "hit", "by": "el:storm", "n": 14, "cast": "bolt", "mult": 9.0}],
	"w_book_galdrabok": [{"tune": {"spell": "el:frost", "times": {"cost": 0.55}}}, {"tune": {"spell": "ice_teeth", "mult": 4.0}}],
	"w_book_sibyl": [{"tune": {"spell": "fireball", "mult": 1.8}}, {"on": "cast", "of": "fireball", "chance": 0.33, "recast": true}],
	"w_book_picatrix": [{"tune": {"spell": "falling_sun", "mult": 2.0, "times": {"cd": 0.7}}}, {"while": "have", "spell": "falling_sun", "mods": {"guard": 0.18}}],
	"w_book_raudskinna": [{"tune": {"spell": "ring_of_frost", "mult": 2.2}}, {"while": "have", "spell": "mail_of_frost", "mods": {"guard": 0.22}}],
	"w_book_wordless": [{"tune": {"spell": "magic_circle", "mult": 2.6}}, {"while": "have", "spell": "magic_circle", "mods": {"guard": 0.22}}],
	"w_book_raziel": [{"tune": {"spell": "thunderstep", "mult": 3.0}}, {"on": "cast", "of": "thunderstep", "play": "fireball", "mult": 3.0}],
	"w_book_ogma": [{"tune": {"spell": "leaping_light", "mult": 1.8, "add": {"n": 3}}}],
	"w_book_lemegeton": [{"tune": {"spell": "elemental", "add": {"n": 1}}}, {"while": "have", "spell": "elemental", "mods": {"guard": 0.18}}],
	"w_book_monas": [{"on": "cast", "n": 4, "next": 2.0}],
	# --- druid: weapons for a spell, an element, or a skin that holds
	"w_talon_tefnut": [{"tune": {"spell": "rending_claws", "mult": 2.0}}, {"on": "hit", "by": "rending_claws", "icd": 0.4, "heal": 0.008}],
	"w_talon_loviatar": [{"tune": {"spell": "rabid_bite", "mult": 5.0, "times": {"venom": 2.5, "cost": 0.6}}}],
	"w_talon_amarok": [{"tune": {"spell": "rabid_bite", "mult": 5.5, "times": {"cd": 0.5}}}, {"while": "have", "spell": "rabid_bite", "mods": {"guard": 0.18}}],
	"w_talon_onikuma": [{"tune": {"spell": "crushing_paws", "mult": 2.6}}, {"while": "have", "spell": "great_bear", "mods": {"guard": 0.2}}],
	"w_talon_callisto": [{"tune": {"spell": "great_bear", "times": {"cd": 0.6}}}, {"while": "bear", "mods": {"damage": 0.8}}],
	"w_branch_yggdrasil": [{"tune": {"spell": "el:frost", "times": {"cost": 0.65}}}],
	"w_branch_dodona": [{"tune": {"spell": "el:storm", "times": {"cost": 0.55}}}],
	"w_branch_leshy": [{"tune": {"spell": "whirlwind_child", "mult": 11.5, "times": {"cost": 0.6}}}, {"while": "have", "spell": "whirlwind_child", "mods": {"guard": 0.2}}],
	"w_branch_sisyphus": [{"tune": {"spell": "rolling_stone", "mult": 2.0, "times": {"cd": 0.55}}}],
	"w_trident_amphitrite": [{"tune": {"spell": "trample", "mult": 2.6, "times": {"cd": 0.6}}}, {"on": "cast", "of": "trample", "buff": {"damage": 0.5}, "dur": 5.0}],
	"w_trident_varuna": [{"tune": {"spell": "storm_call", "mult": 1.7}}, {"on": "cast", "of": "tag:strike", "n": 6, "play": "storm_call", "mult": 0.7}],
}

## Set id -> what its 2nd, 4th and 6th piece add.
const SETS: Dictionary = {
	# --- demon hunter
	"eye": [[{"tune": {"spell": "watcher", "mult": 1.5, "add": {"max": 2}, "times": {"cd": 0.4, "cost": 0.5}}}, {"on": "cast", "of": "tag:strike", "power": 6.0}],
		[{"tune": {"spell": "watcher", "mult": 2.0, "add": {"max": 1}}}, {"while": "per", "per": "sentry", "cap": 5, "mods": {"guard": 0.13}}],
		[{"tune": {"spell": "watcher", "mult": 1.6, "add": {"max": 1}}}, {"while": "per", "per": "sentry", "cap": 8, "mods": {"might": 7.5}}, {"on": "cast", "of": "tag:strike", "mimic": "sentry", "mult": 1.0}]],
	"wildhunt": [[{"tune": {"spell": "splinter_volley", "mult": 4.4, "times": {"cost": 0.5}}}],
		[{"tune": {"spell": "night_companions", "all": true}}, {"lift": ["splinter_volley"], "per": "ally", "each": 0.95, "cap": 6}, {"while": "per", "per": "ally", "cap": 6, "mods": {"guard": 0.1, "move_speed": 0.04}}],
		[{"lift": ["splinter_volley"], "per": "fuel", "each": 0.33, "cap": 100}, {"tune": {"spell": "splinter_volley", "times": {"cost": 0.5}}}, {"tune": {"spell": "cover_of_night", "times": {"cd": 0.5}}}]],
	# --- druid
	"moon": [[{"tune": {"spell": "form:wolf", "times": {"cost": 0.5, "cd": 0.5}}}, {"on": "hit", "need": "wolf", "stack": "scent", "max": 20, "stay": 6.0}, {"while": "per", "per": "stack:scent", "cap": 20, "mods": {"attack_speed": 0.015}}],
		[{"while": "wolf", "mods": {"guard": 0.5, "move_speed": 0.15}}, {"on": "hit", "need": "wolf", "icd": 0.5, "heal": 0.012}],
		[{"lift": ["form:wolf"], "per": "stack:scent", "each": 1.2, "cap": 20}, {"on": "hit", "need": "wolf", "n": 14, "cast": "pack", "mult": 12.0}]],
	"jade": [[{"tune": {"spell": "form:bear", "times": {"cost": 0.5, "cd": 0.6}}}, {"on": "hit", "by": "form:bear", "icd": 0.12, "stack": "wrath", "max": 10, "stay": 8.0}, {"while": "per", "per": "stack:wrath", "cap": 10, "mods": {"max_health": 0.01}}],
		[{"while": "per", "per": "stack:wrath", "cap": 10, "mods": {"guard": 0.05}}, {"on": "hurt", "need": "bear", "icd": 1.5, "cast": "hide", "mult": 6.0, "at": "me", "ward": 0.05}],
		[{"lift": ["form:bear"], "per": "stack:wrath", "each": 4.0, "cap": 10}, {"on": "cast", "of": "form:bear", "need": "heavy", "icd": 1.2, "cast": "mountain", "mult": 46.0}]],
	"dragon": [[{"on": "cast", "of": "rolling_stone", "play": "storm_call", "mult": 0.5}, {"on": "cast", "of": "storm_call", "play": "rolling_stone", "mult": 1.0}, {"tune": {"spell": "cutting_gale", "times": {"gain": 2.0}}}, {"tune": {"spell": "storm_call", "times": {"cost": 0.5}}}, {"tune": {"spell": "rolling_stone", "times": {"cost": 0.5}}}],
		[{"while": "caster", "mods": {"guard": 0.45}}, {"tune": {"spell": "storm_call", "times": {"cd": 0.6}}}, {"tune": {"spell": "rolling_stone", "times": {"cd": 0.6}}}, {"tune": {"spell": "the_uprooting", "times": {"cd": 0.6}}}],
		[{"tune": {"spell": "form:nature", "mult": 19.0}}, {"on": "cast", "of": "form:nature", "stack": "nature", "max": 5, "stay": 8.0}, {"while": "per", "per": "stack:nature", "cap": 5, "mods": {"might": 0.15}}]],
	"knives": [[{"tune": {"spell": "cover_of_night", "all": true}}, {"on": "cast", "of": "cover_of_night", "buff": {"might": 0.8}, "dur": 12.0}, {"tune": {"spell": "thrown_knife", "times": {"cost": 0.5}}}, {"tune": {"spell": "knife_fan", "times": {"cost": 0.5}}}],
		[{"while": "knife", "mods": {"guard": 0.4, "move_speed": 0.5}}, {"tune": {"spell": "thrown_knife", "times": {"cd": 0.65}}}, {"tune": {"spell": "knife_fan", "times": {"cd": 0.65}}}, {"on": "cast", "of": "thrown_knife", "refund": 1.0}, {"on": "cast", "of": "knife_fan", "refund": 1.0}],
		[{"tune": {"spell": "thrown_knife", "mult": 6.0, "add": {"n": 2}, "set": {"spread": 18.0, "pierce": 99}, "say": "they pass through everyone"}}, {"tune": {"spell": "knife_fan", "mult": 48.0}}]],
	# --- monk
	"storms": [[{"on": "crit", "stack": "grace", "max": 20, "stay": 5.0}, {"lift": ["crane_kick", "great_bell", "five_beasts"], "per": "stack:grace", "each": 0.05, "cap": 20}, {"tune": {"spell": "crane_kick", "times": {"cost": 0.5}}}, {"tune": {"spell": "great_bell", "times": {"cost": 0.5}}}, {"tune": {"spell": "five_beasts", "times": {"cost": 0.5}}}],
		[{"keep": "grace", "stay": 20.0}, {"on": "cast", "stack": "grace", "max": 20, "stay": 20.0}, {"lift": ["crane_kick", "great_bell", "five_beasts"], "per": "stack:grace", "each": 0.1, "cap": 20}, {"swirl": "grace", "each": 0.15}, {"while": "per", "per": "stack:grace", "cap": 20, "mods": {"guard": 0.03}}],
		[{"lift": ["crane_kick", "great_bell", "five_beasts"], "per": "stack:grace", "each": 0.8, "cap": 20}, {"while": "per", "per": "stack:grace", "cap": 20, "mods": {"might": 0.06}}]],
	"faces": [[{"tune": {"spell": "spirit_host", "add": {"n": 1}, "times": {"dur": 1.5}}}, {"mods": {"minion_ms": 0.6, "minion_as": 0.5}}, {"on": "cast", "of": "spirit_host", "power": 60.0}, {"on": "cast", "of": "tag:strike", "power": 6.0}, {"while": "per", "per": "ally", "cap": 10, "mods": {"might": 0.15}}],
		[{"tune": {"spell": "spirit_host", "add": {"n": 1}}}, {"while": "per", "per": "ally", "cap": 10, "mods": {"guard": 0.08, "move_speed": 0.06}}],
		[{"tune": {"spell": "spirit_host", "add": {"n": 2}}}, {"while": "per", "per": "ally", "cap": 10, "mods": {"might": 13.5}}]],
	"names": [[{"on": "cast", "of": "seven_gates", "power": 60.0}, {"tune": {"spell": "hundred_fists", "times": {"cost": 0.5}, "set": {"sway": "brand", "brand": "burst spread"}, "say": "every punch leaves the mark of Marked Strike: it explodes when you strike on, and when a marked foe dies it passes to four others"}}],
		[{"blast": 2.0, "pass_on": 3}, {"on": "cast", "of": "hundred_fists", "buff": {"guard": 0.5, "move_speed": 0.25}, "dur": 4.0}],
		[{"tune": {"spell": "seven_gates", "mult": 26.0, "times": {"cd": 0.5}}}, {"on": "cast", "of": "seven_gates", "pop": true}, {"on": "hit", "by": "seven_gates", "pop": true}, {"blast": 4.0}]],
	# --- mage
	"phoenix": [[{"close": true}, {"blade": true}, {"drain": 0.02, "most": 0.05}, {"on": "cast", "refund": 0.4}],
		[{"on": "cast", "stack": "chain", "max": 3, "stay": 6.0}, {"on": "hit", "by": "plain", "icd": 0.2, "uses": "chain", "cast": "chains", "mult": 4.0}, {"drain": 0.02, "most": 0.03, "again": true},
			{"while": "per", "per": "near", "cap": 5, "mods": {"guard": 0.1}}, {"save": 0.6, "cd": 60.0}],
		[{"vs": "near", "more": 46.0}, {"on": "hit", "by": "plain", "icd": 0.25, "cool": ["*", 0.4]}]],
	"verdict": [[{"on": "cast", "stack": "element", "max": 4, "stay": 8.0}, {"on": "cast", "cycle": ["fire", "frost", "bolt", "glyph"], "mult": 1.0}, {"on": "cast", "refund": 0.4}],
		[{"while": "per", "per": "stack:element", "cap": 4, "mods": {"guard": 0.16}}],
		[{"while": "per", "per": "stack:element", "cap": 4, "mods": {"might": 19.0}}]],
	"demon": [[{"on": "cast", "of": "tag:strike", "power": 6.0}, {"tune": {"spell": "elemental", "times": {"cd": 0.6, "dur": 1.5, "cost": 0.5}, "stand": true, "say": "it comes as what it truly is, by the enhancement in use. Thunder (or none): Morning Star, a storm of fists, who stops time for 3 s. Arcane: the Undoing Dawn: a blow that would hurt you never happened. Fire: the Quiet Fuse, who makes a bomb of whoever it touches. Ice: the King Who Turns the Page, who skips the seconds in which you would be struck"}}],
		[{"while": "per", "per": "ally", "cap": 1, "mods": {"guard": 0.5}}, {"mods": {"stand": 0.5}}],
		[{"while": "per", "per": "ally", "cap": 1, "mods": {"might": 4.2}}, {"on": "cast", "of": "tag:strike", "mimic": "ally", "mult": 0.75}]],
	# --- knight
	"bell": [[{"tune": {"spell": "circling_bells", "add": {"n": 2}, "times": {"cost": 0.5, "dur": 1.5}}}, {"on": "hit", "by": "circling_bells", "cool": ["falling_star", 0.8]}, {"tune": {"spell": "falling_star", "times": {"cost": 0.5}}}],
		[{"tune": {"spell": "circling_bells", "times": {"dur": 1.5}}}, {"on": "cast", "of": "falling_star", "play": "circling_bells", "mult": 2.0}, {"on": "cast", "of": "falling_star", "buff": {"guard": 0.45, "move_speed": 0.2}, "dur": 8.0}],
		[{"tune": {"spell": "circling_bells", "mult": 27.0, "times": {"r": 1.3, "dur": 1.5}}}, {"tune": {"spell": "falling_star", "mult": 30.0}}, {"on": "hit", "by": "circling_bells", "stack": "toll", "max": 20, "stay": 8.0}, {"spend": "toll", "of": "falling_star", "each": 0.2}]],
	"holy": [[{"tune": {"spell": "hallowed_ground", "times": {"cd": 0.4, "cost": 0.5}}}, {"tune": {"spell": "heaven_ray", "times": {"cost": 0.5}}}, {"tune": {"spell": "heaven_fist", "times": {"cost": 0.4}}}, {"on": "hit", "by": "heaven_fist", "icd": 0.2, "cool": ["heaven_ray", 0.5]}],
		[{"while": "ground", "mods": {"guard": 0.45}}, {"on": "hit", "by": "hallowed_ground", "icd": 0.5, "heal": 0.018}],
		[{"tune": {"spell": "heaven_fist", "mult": 13.0, "add": {"n": 2}, "set": {"r": 115.0}}}, {"tune": {"spell": "heaven_ray", "mult": 23.0}}, {"tune": {"spell": "hallowed_ground", "mult": 23.0}}, {"while": "ground", "mods": {"might": 12.0}}]],
	"metal": [[{"on": "hit", "by": "plain", "icd": 0.08, "stack": "note", "max": 10, "stay": 8.0}, {"while": "per", "per": "stack:note", "cap": 10, "mods": {"attack_speed": 0.05}}, {"on": "hit", "by": "plain", "icd": 0.25, "power": 3.0, "heal": 0.01, "cool": ["*", 0.3]}],
		[{"while": "per", "per": "stack:note", "cap": 10, "mods": {"guard": 0.04, "move_speed": 0.05}}, {"on": "hit", "by": "plain", "n": 4, "icd": 0.3, "cast": "chord", "mult": 2.5, "at": "me"}],
		[{"blows": 3.0, "voiced": true}, {"while": "per", "per": "stack:note", "cap": 10, "mods": {"might": 0.6}}, {"on": "swing", "icd": 0.25, "cast": "riff", "mult": 2.0, "at": "me"}]],
}

## Pairs: two pieces, one bonus. Two places taken for one power, so it is worth more than two legendaries' together.
const PAIRS: Dictionary = {
	"road": [{"mods": {"cost_red": 0.2}}, {"while": "moving", "mods": {"might": 1.4}}, {"while": "still", "mods": {"guard": 0.4}}],
	"feast": [{"on": "hit", "by": "plain", "buff": {"might": 0.5}, "dur": 5.0}, {"on": "cast", "buff": {"might": 0.5}, "dur": 5.0, "refund": 0.25}],
	"hands": [{"on": "hit", "by": "plain", "n": 5, "cast": "quake", "mult": 4.0, "power": 10.0}, {"on": "hit", "by": "plain", "buff": {"attack_speed": 0.08}, "dur": 4.0, "max": 6}],
	"drowned": [{"mods": {"cost_red": 0.2}}, {"while": "whole", "mods": {"might": 1.8}}, {"while": "hurt", "mods": {"guard": 0.5}}],
	"courser": [{"on": "dash", "buff": {"might": 1.2}, "dur": 4.0, "power": 20.0}, {"mods": {"dash_charges": 1.0}}],
	"koschei": [{"mods": {"cost_red": 0.2}}, {"save": 0.6, "cd": 40.0}, {"while": "hurt", "mods": {"might": 2.0}}, {"while": "whole", "mods": {"might": 1.8}}],
	"graeae": [{"on": "crit", "icd": 0.4, "cool": ["*", 1.0], "power": 4.0}, {"mods": {"crit_dmg": 1.5}}],
	"bargain": [{"tune": {"spell": "iron_charge", "mult": 4.0}}, {"on": "cast", "of": "iron_charge", "buff": {"might": 1.3}, "dur": 6.0, "power": 40.0}],
	"mallet": [{"tune": {"spell": "circling_bells", "mult": 3.0, "add": {"n": 1}, "times": {"cost": 0.6}}}, {"on": "hit", "by": "circling_bells", "chance": 0.12, "icd": 0.6, "cast": "dread", "mult": 4.0}],
	"exile": [{"tune": {"spell": "tumble", "times": {"cost": 0.5}}}, {"on": "cast", "of": "tumble", "buff": {"might": 4.0}, "dur": 5.0}],
	"lotus": [{"tune": {"spell": "fireball", "mult": 3.6, "times": {"cost": 0.6}}}, {"on": "cast", "of": "tag:power", "play": "fireball", "mult": 1.0}],
	"serpent": [{"on": "hit", "by": "open_palm", "sway": "poison"}, {"vs": "poisoned", "more": 1.2}, {"tune": {"spell": "open_palm", "mult": 2.2, "times": {"cost": 0.6}}}],
	"bridge": [{"on": "cast", "of": "cutting_gale", "buff": {"might": 0.9}, "dur": 6.0}, {"tune": {"spell": "cutting_gale", "mult": 4.0, "times": {"gain": 1.6}, "add": {"n": 2}, "set": {"spread": 26.0}}}, {"on": "kill", "chance": 0.25, "icd": 0.5, "cast": "frost", "mult": 14.0}],
	"tempest": [{"tune": {"spell": "running_fire", "mult": 4.5, "times": {"cost": 0.5}}}, {"on": "hit", "by": "running_fire", "cool": ["avatar_of_vengeance", 0.2], "buff": {"might": 0.5}, "dur": 4.0, "max": 4}],
	"star": [{"on": "cast", "stack": "star", "max": 7, "stay": 10.0, "refund": 0.25}, {"on": "full", "full": "star", "cast": "stars", "mult": 9.0, "buff": {"might": 1.0, "guard": 0.3}, "dur": 6.0}],
	"cyber": [{"tune": {"spell": "flying_kick", "mult": 2.0, "times": {"cd": 0.6}}}, {"on": "cast", "of": "flying_kick", "buff": {"might": 1.2}, "dur": 5.0, "power": 20.0}, {"on": "hit", "by": "flying_kick", "icd": 0.5, "cast": "chain", "mult": 5.0}],
	"lioness": [{"on": "kill", "buff": {"might": 0.18}, "dur": 6.0, "max": 10, "power": 5.0}, {"on": "hit", "by": "plain", "heal": 0.008, "buff": {"might": 0.35}, "dur": 5.0, "max": 5}],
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

## The words name spells, kinds of spells and what is called up as marks: ⟦what it is¦how it is said⟧. A card shows their pictures and says which of his
## spells are meant (stands_for); plain() leaves only the words, without what is said as an aside.
static func _mark(what: String, said: String) -> String:
	return "⟦%s¦%s⟧" % [what, said]

static var _marks: RegEx
static func plain(t: String) -> String:
	if _marks == null: _marks = RegEx.create_from_string("⟦[^¦⟧]*¦([^⟧]*)⟧")
	return _marks.sub(brief(t), "$1", true)

## A marked text without its asides.
static func brief(t: String) -> String:
	return RegEx.create_from_string("⟦aside¦[^⟧]*⟧").sub(t, "", true)

## A marked text in its parts: ["", words] or [what is meant, how it is said].
static func parts(t: String) -> Array:
	var out: Array = []
	for bit in t.split("⟦", false):
		var end := bit.find("⟧")
		if end < 0: out.append(["", bit])
		else:
			out.append([bit.left(end).get_slice("¦", 0), bit.left(end).get_slice("¦", 1)])
			if end < bit.length() - 1: out.append(["", bit.substr(end + 1)])
	return out

## What a card calls the spells that a kind of them stands for. el: whose blows are of that element, of: that count as it when used.
const KINDS_OF: Dictionary = {"tag:strike": "Strikes", "tag:power": "Power spells", "tag:guard": "Guard spells", "tag:move": "Movement spells", "tag:summon": "Summoning spells", "tag:great": "Great spells",
	"ally": "Helpers come from", "sentry": "Turrets come from", "marks": "Marks come from", "poison": "Poison comes from", "burning": "Burning comes from", "held": "Chill and stun come from",
	"form:wolf": "Wolf spells", "form:bear": "Bear spells", "form:nature": "Nature spells", "shape": "Shapes come from", "bear": "The bear comes from", "wolf": "The wolf comes from", "stag": "The stag comes from", "man": "Your own shape comes back with",
	"el:fire": "Fire", "el:frost": "Frost", "el:storm": "Storm", "el:shadow": "Shadow", "el:arcane": "Arcane", "of:fire": "Fire", "of:frost": "Frost", "of:storm": "Storm", "of:shadow": "Shadow", "of:arcane": "Arcane",
	"all:fire": "Fire spells", "all:frost": "Frost spells", "all:storm": "Storm spells", "all:shadow": "Shadow spells", "all:arcane": "Arcane spells",
	"again": "Ready again at once instead", "fixed": "Not for"}
## The spells of a class that such a mark means. One that needs an enhancement for it brings the names of those that will do ("by").
static var _stand: Dictionary = {}      ## once made they stay
static func stands_for(what: String, cls: String) -> Array:
	if not KINDS_OF.has(what): return [SkillsData.find(what)] if not SkillsData.find(what).is_empty() else []
	if _stand.has(what + cls): return _stand[what + cls]
	var out: Array = []
	for s in SkillsData.of(cls):
		var by: Array = [] if means(what, s) else range(SkillsData.RUNES).filter(func(k: int) -> bool: return means(what, SkillsData.with_rune(s, k))).map(func(k: int) -> String: return s.runes[k].name)
		if means(what, s): out.append(s)
		elif not by.is_empty(): out.append((s as Dictionary).merged({"by": by}))
	_stand[what + cls] = out
	return out

## Is this spell, as he has it, one of those? The same as the game goes by: SkillRunner (cast, cool, again), LegendFx (is_so, swell), Ally.
static func means(what: String, s: Dictionary) -> bool:
	match what:
		"ally": return s.has("kind")
		"sentry": return s.shape == "sentry"
		"shape": return s.has("turns")
		"bear", "wolf", "stag": return s.get("turns", "") == what
		"man": return not s.has("turns") and s.tag in ["strike", "power"]
		"marks": return "burst" in lays(s)
		"poison": return "poison" in lays(s) or "plague" in lays(s)
		"burning": return "burn" in lays(s)
		"held": return "chill" in lays(s) or "stun" in lays(s)
		"again": return s.shape in SkillRunner.HIS
		"fixed": return s.get("fixed", false)
	if what.begins_with("of:") or what.begins_with("all:"): return s.el == what.get_slice(":", 1)
	if what.begins_with("el:"): return SkillsData.find(s.id as String).el == what.substr(3) if s.has("kind") else s.el == what.substr(3) and _parts_of(s).any(func(q: Dictionary) -> bool: return (q.get("mult", 0.0) as float) > 0.0)
	return SkillsData.meant(what, s)

## What else but a spell does it, in words ("" for nothing).
static func besides(what: String, cls: String) -> String:
	if what == "burning": return "burn damage on your items"
	if not what.begins_with("el:"): return ""
	var arms := {}
	for d in RelicsData.all().values(): if d.weapon != "" and SkillsData.plain_el(d.weapon as String, cls) == what.substr(3) and RelicsData.class_of(d.id as String) == cls: arms[d.weapon] = true
	return "" if arms.is_empty() else "basic attacks (%s)" % ", ".join(arms.keys())

## A spell, and what it brings along, leaves, answers with.
static func _parts_of(s: Dictionary) -> Array:
	return [s, (s.get("saves", {}) as Dictionary).get("burst", {})] + ["also", "leaves", "trail", "answer", "salvo"].map(func(k: String) -> Dictionary: return s.get(k, {}))

## All it does to whom it strikes, itself or by those it calls up. A mark that can burst sets alight when it does; one that cannot is no mark to an item.
static func lays(s: Dictionary) -> Array:
	var whom: Dictionary = HelpersData.ALLIES.get(s.get("kind", ""), {})
	var out := Array(" ".join((_parts_of(s) + [whom]).map(func(q: Dictionary) -> String: return q.get("sway", ""))).split(" ", false))
	if whom.has("bombs") or "burst" in (s.get("brand", "") as String).split(" "): out.append_array(["burst", "burn"])
	return out

static func _cond(id: String) -> String:
	for q in [["beast", "shape", "in the shape of a beast"], ["bear", "bear", "in the shape of the bear"], ["wolf", "wolf", "in the shape of the wolf"], ["stag", "stag", "in the shape of the stag"], ["caster", "form:nature", "while you are neither wolf nor bear"], ["man", "man", "in your own shape"]]:
		if id == q[0]: return _mark(q[1], q[2])
	return (COND[id] as String).replace("Power", ClassData.fuel.name as String).replace("a great spell", _mark("tag:great", "a great spell")).replace("your Consecration", "your " + _mark("hallowed_ground", "Consecration"))

static func _sec(v: float) -> String:
	return String.num(v, 2).trim_suffix(".0")

static func _stats(m: Dictionary) -> String:
	return RelicsData.describe(m)

## A spell, a tag, "*" or "plain" in words.
static func _spell(id: String) -> String:
	if id == "*": return "every spell"
	if id == "plain": return "a basic attack"
	if id.begins_with("tag:"): return _mark(id, "a " + (SkillsData.TAG_SAY[id.substr(4)] as String))
	if id.begins_with("el:"): return _mark("all:" + id.substr(3), "%s %s spell" % ["an" if id == "el:arcane" else "a", id.substr(3)])
	if id.begins_with("form:"): return _mark(id, "a " + (SkillsData.FORM_SAY[id.substr(5)] as String))
	return _mark(id, SkillsData.find(id).get("name", id) as String)

## All of them, where it is about what they are.
static func _spells(id: String) -> String:
	return _spell(id).replace("¦an ", "¦every ").replace("¦a ", "¦every ") if id.begins_with("form:") or id.begins_with("el:") else _spell(id)

## What one power does, in words.
static func describe(p: Dictionary) -> String:
	return plain(marked(p))

## The same with the spells marked in it.
static func marked(p: Dictionary) -> String:
	var out: Array[String] = []
	if p.has("save"):
		return "Death is refused once every %d s: you rise with %s of your life" % [int(p.cd), _pc(p.save)]
	if p.has("joker"):
		return "Counts as one more piece of every six-piece set you wear a piece of. Only one of them can be whole"
	if p.has("dream"): return "+%s damage for each legendary or set item you wear, +%s if ancient, +%s if primal. Sleeps while a set bonus is active (2 pieces of one set)" % p.dream.map(func(v: float) -> String: return _pc(v))
	if p.has("blows"): return "Your basic attacks strike %s harder%s" % [_pc((p.blows as float) - 1.0), " and throw nobody back, and your spell damage counts for them. What strengthens basic attacks strengthens chord and riff too" if p.get("voiced", false) else ""]
	if p.has("blade"): return "You fight hand to hand: your basic attacks are two burning chains, striking all before you"
	if p.has("close"): return "Your spells are struck at arm's length, with chains, and each enhancement with them: " + _list(CloseData.SPELLS.keys().map(func(id: String) -> String: return _mark("close:" + id, CloseData.SPELLS[id].name as String)))
	if p.has("drain"):
		if p.get("again", false): return "Another %s of your damage heals you, up to %s more a second" % [_pc(p.drain), _pc(p.most)]
		return "%s of all damage you deal heals you, up to %s of your life a second (%s below 40%% life)" % [_pc(p.drain), _pc(p.most), _pc((p.most as float) * 1.5)]
	if p.has("uses"): return "A basic attack that hits uses up one %s: %s (%s damage)" % [STACKS[p.uses].one, PROCS[p.cast].say, _pc(p.mult)]
	if p.has("keep"): return "%s stays for %s s" % [_cap((STACKS[p.keep].name as String).to_lower()), _sec(p.stay)]
	if p.has("lift"): return "%s: +%s damage for each %s%s" % [_cap(_list((p.lift as Array).map(_spells))), _pc(p.each), _per(p.per), "" if p.per == "fuel" else " (%d at most)" % p.cap]
	if p.has("spend"): return "%s uses up all your %ss and strikes %s harder for each" % [_cap(_spell(p.of)), STACKS[p.spend].one, _pc(p.each)]
	if p.has("swirl"): return "A tornado turns about you while you have %s: twice a second each stack deals %s damage to everyone around" % [_cap((STACKS[p.swirl].name as String).to_lower()), _pc(p.each)]
	if p.has("blast"):
		return _mark("marks", "Bursting marks") + ": +%s damage%s%s" % [_pc((p.blast as float) - 1.0), ", +%s area" % _pc((p.r as float) - 1.0) if p.has("r") else "", ", and each passes to the %d nearest foes" % p.pass_on if p.has("pass_on") else ""]
	if p.has("wheel"):
		var them := func(els: Array[String]) -> String: return ", ".join(els.map(func(e: String) -> String: return _mark("el:" + e, e)))
		return "Every %s s another element is with you: %s, in turn (a mage: %s). +%s damage of that element" % [_sec(p.every), them.call(SkillsData.ELEMENTS), them.call(SkillsData.MAGIC), _pc(p.wheel)]
	if p.has("vs"):
		return "+%s damage to foes within arm's reach" % _pc(p.more) if p.vs == "near" else "+%s damage to %s foes" % [_pc(p.more), _mark({"poisoned": "poison", "marked": "marks"}.get(p.vs, p.vs), VS[p.vs]) if p.vs in ["poisoned", "marked", "burning", "held"] else VS[p.vs]]
	if p.has("tune"):
		return _tuned(p.tune as Dictionary)
	if p.has("while"):
		if p.has("per"):
			if int(p.cap) == 1: return "While there is a %s: %s" % [_per(p.per), _stats(p.mods)]
			return "%s for each %s (%d at most)" % [_cap(_stats(p.mods)), _per(p.per), p.cap]
		if p["while"] == "have": return "While you carry %s among your spells: %s" % [_spell(p.spell), _stats(p.mods)]
		return "%s: %s" % [_cap(_cond(p["while"])), _stats(p.mods)]
	if p.has("mods"):
		return _cap(_stats(p.mods))
	var on: String = p.on
	var head: String
	if on == "cast":
		head = "When you use %s" % _spell(p.get("of", "*")).replace("every spell", "a spell")
	elif on == "tick":
		head = "Every %s s near foes" % _sec(p.every)
	elif on == "full": head = STACKS[p.full].whole
	else:
		head = (ON[on] as String).replace("shape", _mark("shape", "shape"))
	if p.has("by"):
		head += " with %s" % _spell(p.by)
	if p.has("need"):
		head += " " + _cond(p.need)
	if p.has("n"):
		var what: String = ("basic attack" if p.get("by", "") == "plain" else "hit" + (" with " + _spell(p.by) if p.has("by") else "")) if on == "hit" else _spell(p.get("of", "*")).replace("¦a ", "¦") if on == "cast" else "kill"
		head = "Every %d%s %s" % [p.n, "rd" if int(p.n) == 3 else "th", what] + (" " + _cond(p.need) if p.has("need") else "")
	if p.has("chance"):
		out.append("%s chance of" % _pc(p.chance))
	var does: Array[String] = []
	if p.has("cast"):
		does.append("%s (%s damage)" % [PROCS[p.cast].say, _pc(p.mult)])
	if p.has("cycle"):
		does.append("%s in turn (%s damage)" % [", ".join((p.cycle as Array).map(func(c: String) -> String: return PROCS[c].say)), _pc(p.mult)])
	if p.has("play"):
		does.append("%s goes off too, for nothing%s" % [_spell(p.play), "" if is_equal_approx(p.mult, 1.0) else " (%s of its damage)" % _pc(p.mult)])
	if p.has("mimic"):
		does.append("every %s does the same%s" % [_mark(p.mimic, {"sentry": "turret", "ally": "helper"}[p.mimic]) + " of yours", "" if is_equal_approx(p.mult, 1.0) else " (%s of its damage)" % _pc(p.mult)])
	if p.has("sway"):
		does.append({"burn": "setting the foe alight", "poison": "poisoning the foe", "plague": "a plague that spreads", "chill": "chilling the foe", "stun": "stunning the foe", "doom": "a Bursting Wound"}[p.sway])
	if p.has("buff"):
		does.append("%s for %s s%s" % [_stats(p.buff), GemData.num(p.dur), ", up to %d times" % p.max if int(p.get("max", 1)) > 1 else ""])
	if p.has("ward"):
		does.append("a ward worth %s of your life" % _pc(p.ward))
	if p.has("heal"):
		does.append("healing %s of your life" % _pc(p.heal))
	if p.has("power"):
		does.append("%d %s" % [int(p.power), ClassData.fuel.name])
	if p.has("cool"):
		does.append("%s s off %s" % [_sec(p.cool[1]), ("all other cooldowns" if p.get("on", "") == "dash" else "all cooldowns") + _mark("fixed", "") if p.cool[0] == "*" else "the cooldown of " + _spell(p.cool[0])])
	if p.has("ally"):
		does.append("%s at your side for %d s" % [HelpersData.ALLIES[p.ally[0]].name, int(p.ally[1])])
	if p.get("recast", false):
		does.append("it being ready again at once" if p.get("of", "") == "tag:move" else "it going off again for nothing" + (_mark("again", "") if p.get("of", "*") == "*" else ""))      # what moves him cannot be done for him (SkillRunner.again)
	if p.has("stack"):
		var st: Dictionary = STACKS[p.stack]
		does.append((st.counts as String).replace("shapes", _mark("shape", "shapes")) % _sec(p.stay) if st.has("of") else "a %s, %d at most, gone after %s s %s" % [st.one, p.max, _sec(p.stay), st.gone])
	if p.has("next"): does.append("your next spell strikes %s harder" % _pc(p.next))
	if p.has("refund"): does.append("you get %s back" % ("its cost" if is_equal_approx(p.refund, 1.0) else _pc(p.refund) + " of its cost"))
	if p.has("pop"): does.append(("every %s bursts at once" if on == "cast" else "the %s on them bursts at once") % _mark("marks", "mark"))
	var txt := head + ": " + (" ".join(out) + " " if not out.is_empty() else "") + " and ".join(does)
	if (p.get("icd", 0.0) as float) >= 0.15:
		txt += " (every %s s at most)" % _sec(p.icd)
	return txt

const KEYS: Dictionary = {"cd": "cooldown", "cost": "cost", "r": "area", "hit_r": "size of each", "dist": "distance", "w": "width", "len": "reach", "dur": "duration", "spread": "spread", "rate": "time between shots", "hide": "time unseen", "heal": "healing", "gain": "Power from it", "venom": "poison",
	"ward": "ward", "end": "damage where it breaks", "n": "", "turns_s": "", "arc": "width", "size": "size"}
## What more of one spell's own count is called, where its shape alone would name it wrongly.
const MORE_OF: Dictionary = {"thrown_knife": ["knife", "knives"], "knife_fan": ["knife", "knives"], "ice_teeth": ["lance", "lances"], "splinter_volley": ["arrow", "arrows"], "triple_shot": ["arrow", "arrows"], "laden_arrow": ["arrow", "arrows"], "running_fire": ["arrow at a time", "arrows at a time"],
	"cutting_gale": ["gale", "gales"], "open_palm": ["hand", "hands"], "fireball": ["fireball", "fireballs"], "whirlwind_child": ["whirlwind", "whirlwinds"], "rolling_stone": ["stone", "stones"], "storm_call": ["bolt", "bolts"], "day_of_stones": ["stone", "stones"], "heaven_fist": ["fist", "fists"]}
## What more of a count is called, for one and for many.
const COUNT_OF: Dictionary = {"wave": ["strike", "strikes"], "spiral": ["hammer", "hammers"], "rain": ["strike", "strikes"], "volley": ["shot", "shots"], "chain": ["leap", "leaps"], "strikes": ["strike", "strikes"], "strafe": ["shot at a time", "shots at a time"],
	"bomb": ["at a time", "at a time"], "orb": ["at a time", "at a time"], "ray": ["ray", "rays"], "max": ["may stand at once", "may stand at once"], "heads": ["head", "heads"], "row": ["length of wall", "lengths of wall"], "times": ["blow", "blows"],
	"fox": ["companion", "companions"], "spirit": ["spirit", "spirits"], "abbot": ["spirit", "spirits"], "hound": ["wolf", "wolves"], "elemental": ["elemental", "elementals"], "stand": ["stand", "stands"], "soldier": ["shield-bearer", "shield-bearers"], "templar": ["knight of light", "knights of light"]}

static func _tuned(t: Dictionary) -> String:
	var parts: Array[String] = []
	var s := SkillsData.find(t.spell)
	if t.get("all", false): parts.append("all four companions at once, with all their blessings" if s.has("kind") and s.kind == "fox" else "wolves and ravens together, with all their blessings" if s.has("kind") else "all four of its enhancements at once" + _mark("aside", " (%s)" % ", ".join((s.runes as Array).map(func(r: Dictionary) -> String: return r.name))))
	var m: float = t.get("mult", 1.0)
	if m != 1.0:
		parts.append("%s%s damage" % ["+" if m > 1.0 else "-", _pc(m - 1.0)])
	for k in t.get("times", {}):
		var v: float = t.times[k]
		if k == "n":
			parts.append("%s as many %s" % ["twice" if is_equal_approx(v, 2.0) else _pc(v), COUNT_OF[s.get("kind", s.shape)][1]])
			continue
		if KEYS[k] != "": parts.append("%s%s %s" % ["+" if v > 1.0 else "-", _pc(v - 1.0), (KEYS[k] as String).replace("Power", ClassData.fuel.name as String)])
	for k in t.get("add", {}):
		var word: Array = COUNT_OF[k if k != "n" else s.get("kind", s.shape)] if k != "n" or not MORE_OF.has(t.spell) else MORE_OF[t.spell]
		parts.append("%d more %s" % [t.add[k], word[1 if int(t.add[k]) > 1 else 0]])
	var sw: Variant = (t.get("set", {}) as Dictionary).get("sway")
	if t.has("say"): parts.append(t.say as String)
	elif sw != null:
		parts.append({"burn": "it burns", "poison": "it poisons", "plague": "it spreads a plague", "chill": "it chills", "stun": "it stuns", "doom": "it leaves Bursting Wounds"}[sw])
	if (t.get("set", {}) as Dictionary).has("turns"): parts.append("you cast it as the %s" % t.set.turns)
	return "%s: %s" % [_cap(_spells(t.spell)), ", ".join(parts)]

## "a, b and c".
static func _list(names: Array) -> String:
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + (names[-1] as String)

static func _per(what: String) -> String:
	if what in ["ally", "sentry"]: return (PER[what] as String).replace("helper", _mark(what, "helper")).replace("turret", _mark(what, "turret"))
	if what == "stack:element": return (STACKS.element.one as String) + "".join(SkillsData.MAGIC.map(func(e: String) -> String: return _mark("of:" + e, "")))
	return (STACKS[what.substr(6)].one as String).replace("shape", _mark("shape", "shape")) if what.begins_with("stack:") else (PER[what] as String).replace("Power", ClassData.fuel.name as String)

static func _cap(s: String) -> String:
	var at := s.find("¦") + 1 if s.begins_with("⟦") else 0
	return s.left(at) + s.substr(at, 1).to_upper() + s.substr(at + 1)

static func item_text(id: String) -> Array:
	return of_item(id).map(func(p: Dictionary) -> String: return describe(p))

static func tier_text(sid: String, tier: int) -> String:
	return ". ".join(tier_marked(sid, tier).map(plain))

## What a set's step does, one thing after the other, with the spells marked.
static func tier_marked(sid: String, tier: int) -> Array:
	var does: Array = PAIRS[sid] if PAIRS.has(sid) else SETS[sid][tier] if SETS.has(sid) else []
	# the same said of several spells one after the other is said once
	var out: Array = []
	for i in does.size():
		var t: Dictionary = does[i].get("tune", {})
		var same := func(q: Dictionary) -> bool: return q.has("tune") and t.has("times") and q.tune.merged({"spell": ""}, true) == t.merged({"spell": ""}, true)
		if i > 0 and same.call(does[i - 1]): continue
		var n := i + 1
		while n < does.size() and same.call(does[n]): n += 1
		var said := marked(does[i])
		if n > i + 1: said = _cap(_list(does.slice(i, n).map(func(q: Dictionary) -> String: return _spells(q.tune.spell)))) + said.substr(said.rfind(": "))
		out.append(said)
	return out.map(func(said: String) -> String:
		return said.replace("Its great power", "The %s's great power" % _mark("elemental", "Elemental"))) + ([] if tier != 2 or not SETS.has(sid) else ["For each ancient item you wear, of any kind, +%s damage, for each primal +%s" % [_pc(RelicsData.RISE[1]), _pc(RelicsData.RISE[2])]])
