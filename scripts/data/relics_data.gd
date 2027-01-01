class_name RelicsData
extends RefCounted
## Relics from myth, found in the rifts. Eleven slots; a slot holds one relic, so a new one replaces the old. Rings and arms each have two
## slots sharing one pool. In LIST "weapon" is the arm a weapon is (sword, staff...); whose an item is, class_of says: its set's class, else
## MADE_FOR's, else its arm's, else everyone's. Only what one's class can wear falls. What an item does to spells: LegendData.
## Everything there is has a name in myth: legendaries and pieces of sets, nothing less.
## Stats are additive fractions; the effect stats (thunder, echo, nova, ghost) are read by RelicEffects. Icons: tools/comfy/gen_icons.py, tools/icons_from_paint.py -> art/icons/relics/<id>.png.

const SLOTS: Array[String] = ["head", "amulet", "shoulders", "torso", "arm_l", "arm_r", "ring_1", "ring_2", "pants", "legs", "weapon", "weapon_2"]
const SLOT_KIND: Dictionary = {"head": "head", "shoulders": "shoulders", "amulet": "amulet", "torso": "torso", "arm_l": "arm", "arm_r": "arm",
	"ring_1": "ring", "ring_2": "ring", "pants": "pants", "legs": "legs", "weapon": "weapon", "weapon_2": "weapon"}      ## "weapon": his left hand. That one he is seen with and strikes with; the other lends its stats and its power
const SLOT_NAME: Dictionary = {"head": "Helm", "shoulders": "Pauldrons", "amulet": "Amulet", "torso": "Armor", "arm_l": "Left Arm", "arm_r": "Right Arm",
	"ring_1": "Ring", "ring_2": "Ring", "pants": "Girdle", "legs": "Boots", "weapon": "Left Hand", "weapon_2": "Right Hand"}
const KIND_NAME: Dictionary = {"head": "Helm", "shoulders": "Pauldrons", "amulet": "Amulet", "torso": "Armor", "arm": "Bracers", "arm_l": "Left Arm", "arm_r": "Right Arm", "ring": "Ring", "pants": "Girdle", "legs": "Boots", "weapon": "Weapon"}
const RARITY_COLOR: Dictionary = {"legendary": Color(1.0, 0.55, 0.12), "set": Color(0.25, 0.95, 0.35)}
const RARITY_NAME: Dictionary = {"legendary": "Legendary", "set": "Set"}

## The weapon relic's rarity sets the weapon's form (its art, name and aura).
## Effect stats every weapon honours (RelicEffects reacts to any landed hit).
const EFFECT_STATS: Array[String] = ["thunder", "echo", "nova", "ghost", "burn", "lifesteal", "crit", "damage", "max_health",
	"armor", "move_speed", "dash_cd", "attack_speed", "special_cd",
	# set-equipment stats (SetEffects, Player, WeaponController and Ally read them)
	"dmg_full", "dmg_marked", "dash_dist", "heal_recv", "dmg_burning", "dmg_poisoned", "status_dmg", "status_dur", "minion_dmg",
	"summon_dur", "minion_hp", "minion_as", "minion_ms", "dash_charges",
	"special_dmg", "proj_speed", "range", "skill_dmg", "power_gain", "potion_cd", "potion_heal", "crit_dmg", "cost_red", "free"]
## Each weapon's own three powers (its two epics and one legendary), set and pair powers; read by RelicEffects.
const SPECIAL_TEXT: Dictionary = {
	"sp_windcut": "combo finishers loose a wind blade that cuts through foes for %d%% damage",
	"sp_riposte": "after you are hit, your next hit within 3 s deals +%d%% damage",
	"sp_radiance": "crits fire a ray of light through every foe ahead for %d%% damage",
	"sp_barbs": "hits barb the foe: it bleeds %d a second for 3 s, stacking 3 times",
	"sp_reach": "hits with the tip (the far end of your reach) deal +%d%% damage",
	"sp_gungnir": "every 4th hit hurls a spectral spear through the foes in its path for %d%% damage",
	"sp_quake": "combo finishers crack the ground: foes within 150 take %d%% damage and are thrown back",
	"sp_sunder": "hits sunder: the foe takes +%d%% damage from you for 4 s, stacking 5 times",
	"sp_storm": "every spell but a strike calls down %d lightning bolts on the nearest foes",
	"sp_split": "arrows that hit split into 2 shards that fly on for %d%% damage",
	"sp_mark": "crits mark the foe: it takes +%d%% damage from you for 4 s",
	"sp_plague": "hits infect: %d damage a second for 4 s; a foe that dies infected passes it on",
	"sp_bolt": "every 6th hit detonates a thunderbolt: %d%% damage to all foes within 90",
	"sp_static": "hits charge the foe with static; the 5th charge discharges for %d%% damage",
	"sp_chakra": "a spinning disc circles you, cutting foes it touches for %d damage",
	"sp_execute": "hits on foes below 25%% health deal +%d%% damage",
	"sp_mistletoe": "the first hit on an unhurt foe deals +%d%% damage",
	"sp_answer": "the first hit after a dash deals +%d%% damage and strikes all foes within 90",
	"sp_frenzy": "hits whip you into a frenzy: +%d%% attack speed a stack, up to 5, fading after 2 s",
	"sp_maul": "every 3rd hit in a row on the same foe rends it for +%d%% damage",
	"sp_chimera": "slain foes breathe fire: foes within 110 burn for %d a second",
	"pair_thought": "for 3 s after any spell but a strike, hits deal +%d%% damage; every hit takes a little off all cooldowns",
	"pair_sunmoon": "standing still, your hits deal +%d%% damage; moving, you heal 1%% of your health a second",
	"pair_twins": "%d%% chance a hit strikes twice",
}
## Card text of the set-equipment stats (whole percents, but dash_charges and katana_slash are counts).
const SET_STAT_TEXT: Dictionary = {"dmg_full": "+%d%% damage to unhurt foes", "dmg_marked": "+%d%% damage to marked or wounded foes",
	"dash_dist": "+%d%% dash distance", "heal_recv": "+%d%% healing received", "dmg_burning": "+%d%% damage to burning foes",
	"dmg_poisoned": "+%d%% damage to poisoned foes", "status_dmg": "+%d%% burn and poison damage", "status_dur": "+%d%% burn and poison duration",
	"minion_dmg": "+%d%% minion damage", "summon_dur": "+%d%% summon duration", "minion_hp": "+%d%% minion health",
	"minion_as": "+%d%% minion attack speed", "minion_ms": "+%d%% minion speed",
	"dash_charges": "+%d dash charge",
	
	"special_dmg": "+%d%% damage of power and great spells", "proj_speed": "+%d%% projectile speed", "free": "nothing chills you or holds you",
	"stand": "its great power comes %d%% more often", "might": "deal %d%% more damage", "plain_dmg": "+%d%% basic attack damage", "guard": "take %d%% less damage", "past_crit": "past their usual limits"}
const EFFECT_TEXT: Dictionary = {"thunder": "%d%% chance on hit: lightning leaps to another foe", "echo": "%d%% chance on hit to strike again",
	"nova": "slain foes burst for %d damage", "ghost": "summons %d spirit to fight beside you"}

# [id, name, rarity, kind, weapon, set, mods, myth]
const LIST: Array = [
	# --- rings
	["r_tyr", "Band of Tyr", "legendary", "ring", "", "", {"damage": 0.088}, "Norse: sworn on the god who gave his hand"],
	["r_olifant", "Ring of the Olifant", "legendary", "ring", "", "", {"damage": 0.07, "crit": 0.04}, "French: cut from the horn Roland blew too late"],
	["r_freyja", "Ring of Freyja", "legendary", "ring", "", "", {"max_health": 0.11}, "Norse: the lady of the Vanir"],
	["r_lycaon", "Ring of Lycaon", "legendary", "ring", "", "", {"crit": 0.06, "attack_speed": 0.06}, "Greek: he served a god the wrong meat, and howled ever after"],
	["r_gyges", "Ring of Gyges", "legendary", "ring", "", "", {"dash_cd": 0.128}, "Greek: it hid its bearer from every eye"],
	["r_fillet", "The Tightening Fillet", "legendary", "ring", "", "", {"crit": 0.08, "attack_speed": 0.05}, "Chinese: it closed on the Monkey King's brow whenever he disobeyed"],
	["r_solomon", "Seal of Solomon", "legendary", "ring", "", "", {"crit": 0.08}, "Legend: the ring that bound demons"],
	["r_apollonius", "Seventh Ring of Apollonius", "legendary", "ring", "", "", {"skill_dmg": 0.1, "special_cd": 0.04}, "Greek: he wore one for each planet, a day at a time"],
	["r_andvari", "Andvaranaut", "legendary", "ring", "", "", {"lifesteal": 0.025}, "Norse: the dwarf's cursed gold ring"],
	["r_polycrates", "Ring of Polycrates", "legendary", "ring", "", "", {"echo": 0.1}, "Greek: thrown to the sea, it came back"],
	["r_atalanta", "Ring of Atalanta", "legendary", "ring", "", "", {"attack_speed": 0.08, "power_gain": 0.1}, "Greek: a bear raised her, and nobody outran her"],
	["r_draupnir", "Draupnir", "legendary", "ring", "", "", {"damage": 0.1, "echo": 0.06}, "Norse: Odin's ring, dripping eight more each ninth night"],
	["r_nibelung", "Ring of the Nibelung", "legendary", "ring", "", "", {"crit": 0.08, "damage": 0.05}, "Germanic: forged from the Rhine gold"],
	["r_proteus", "Ring of Proteus", "legendary", "ring", "", "", {"damage": 0.06, "max_health": 0.06}, "Greek: the old man of the sea, who could be anything"],
	# --- amulets
	["a_khepri", "Scarab of Khepri", "legendary", "amulet", "", "", {"max_health": 0.132}, "Egyptian: the beetle that rolls the sun"],
	["a_morpheus", "The Dream of Morpheus", "legendary", "amulet", "", "", {"damage": 0.15, "skill_dmg": 0.15, "crit": 0.08, "attack_speed": 0.08, "max_health": 0.15, "armor": 0.05}, "Greek: he can be anyone, to anyone, until morning"],
	["a_wadjet", "Wadjet Charm", "legendary", "amulet", "", "", {"armor": 0.04}, "Egyptian: the cobra that guards the crown"],
	["a_horus", "Eye of Horus", "legendary", "amulet", "", "", {"crit": 0.096}, "Egyptian: the eye torn out and made whole"],
	["a_isis", "Ankh of Isis", "legendary", "amulet", "", "", {"lifesteal": 0.024}, "Egyptian: the key of life"],
	["a_harmonia", "Necklace of Harmonia", "legendary", "amulet", "", "", {"damage": 0.075, "thunder": 0.1}, "Greek: Hephaestus' cursed wedding gift"],
	["a_lugh", "Torc of Lugh", "legendary", "amulet", "", "", {"attack_speed": 0.1}, "Irish: worn by the many-skilled god"],
	["a_brisingamen", "Brisingamen", "legendary", "amulet", "", "", {"max_health": 0.14, "lifesteal": 0.015}, "Norse: Freyja's necklace of fire"],
	["a_gorgon", "Gorgoneion", "legendary", "amulet", "", "", {"damage": 0.07, "nova": 18}, "Greek: the Gorgon's head on Athena's breast"],
	# --- helms
	["h_ajax", "Helm of Ajax", "legendary", "head", "", "", {"max_health": 0.11}, "Greek: the bulwark of the Achaeans"],
	["h_laurel", "Laurel of Apollo", "legendary", "head", "", "", {"special_cd": 0.11}, "Greek: the crown of the god of light"],
	["h_tarnhelm", "Tarnhelm", "legendary", "head", "", "", {"dash_cd": 0.128}, "Germanic: a helm that changes its wearer's shape"],
	["h_ariadne", "Crown of Ariadne", "legendary", "head", "", "", {"crit": 0.08}, "Greek: set among the stars by Dionysus"],
	["h_awe", "Helm of Awe", "legendary", "head", "", "", {"armor": 0.045}, "Norse: Aegishjalmur, the sign that terrifies"],
	["h_tezca", "Mirror-Mask of Tezcatlipoca", "legendary", "head", "", "", {"thunder": 0.125}, "Aztec: the smoking mirror"],
	["h_hades", "Helm of Hades", "legendary", "head", "", "", {"dash_cd": 0.1, "armor": 0.03}, "Greek: the cap of the unseen"],
	["h_minos", "Crown of Minos", "legendary", "head", "", "", {"damage": 0.08, "crit": 0.06}, "Greek: the judge of the dead"],
	# --- shoulders
	["s_atlas", "Yoke of Atlas", "legendary", "shoulders", "", "", {"max_health": 0.14}, "Greek: he held the sky, and did not fall"],
	["s_garuda", "Mantle of Garuda", "legendary", "shoulders", "", "", {"damage": 0.08, "special_cd": 0.05}, "Hindu: the wings that darken the sun"],
	["s_medusa", "Pauldrons of Medusa", "legendary", "shoulders", "", "", {"armor": 0.036, "crit": 0.05}, "Greek: snakes for hair, and worse for shoulders"],
	["s_surt", "Pauldrons of Surt", "legendary", "shoulders", "", "", {"skill_dmg": 0.18}, "Norse: the giant whose sword burns the world"],
	["s_valkyrie", "Wingplates of the Valkyrie", "legendary", "shoulders", "", "", {"move_speed": 0.08, "max_health": 0.08}, "Norse: chooser of the slain"],
	["s_hanuman", "Shoulders of Hanuman", "legendary", "shoulders", "", "", {"special_cd": 0.08, "damage": 0.05}, "Indian: he leapt an ocean in one bound"],
	["s_talos", "Shoulders of Talos", "legendary", "shoulders", "", "", {"armor": 0.048}, "Greek: the bronze giant who walked round Crete"],
	["s_veles", "Mantle of Veles", "legendary", "shoulders", "", "", {"power_gain": 0.2}, "Slavic: lord of beasts and of the dead"],
	["s_tlaloc", "Mantle of Tlaloc", "legendary", "shoulders", "", "", {"skill_dmg": 0.14, "max_health": 0.06}, "Aztec: he pours the rain out of clay jars, and sometimes the jar"],
	["s_empedocles", "Mantle of Empedocles", "legendary", "shoulders", "", "", {"skill_dmg": 0.12, "crit": 0.05}, "Greek: he named the four elements, then stepped into the fire"],
	# --- torso
	["t_boar", "Hide of the Erymanthian Boar", "legendary", "torso", "", "", {"armor": 0.04}, "Greek: Heracles' fourth labour"],
	["t_osiris", "Linen of Osiris", "legendary", "torso", "", "", {"max_health": 0.11}, "Egyptian: the wrappings of the risen king"],
	["t_achilles", "Breastplate of Achilles", "legendary", "torso", "", "", {"armor": 0.048}, "Greek: hammered by Hephaestus"],
	["t_beowulf", "Mail of Beowulf", "legendary", "torso", "", "", {"max_health": 0.128}, "Old English: Weland's work"],
	["t_fleece", "Golden Fleece", "legendary", "torso", "", "", {"lifesteal": 0.019, "max_health": 0.062}, "Greek: sought by Jason and the Argonauts"],
	["t_nessus", "Shirt of Nessus", "legendary", "torso", "", "", {"burn": 3.75}, "Greek: the centaur's poisoned gift"],
	["t_nemean", "Nemean Lion's Hide", "legendary", "torso", "", "", {"armor": 0.06}, "Greek: no blade could cut it"],
	["t_karna", "Kavacha of Karna", "legendary", "torso", "", "", {"armor": 0.036, "max_health": 0.1}, "Indian: the armour he was born in"],
	# --- arms
	["m_heracles", "Bracers of Heracles", "legendary", "arm", "", "", {"damage": 0.088}, "Greek: the strongest of heroes"],
	["m_hector", "Vambrace of Hector", "legendary", "arm", "", "", {"attack_speed": 0.088}, "Greek: Troy's defender"],
	["m_hermes", "Gloves of Hermes", "legendary", "arm", "", "", {"attack_speed": 0.112}, "Greek: the quickest hands on Olympus"],
	["m_pollux", "Cestus of Pollux", "legendary", "arm", "", "", {"damage": 0.112}, "Greek: the boxer twin"],
	["m_jarn", "Jarngreipr", "legendary", "arm", "", "", {"thunder": 0.15}, "Norse: Thor's iron gloves"],
	["m_arachne", "Sleeves of Arachne", "legendary", "arm", "", "", {"echo": 0.125}, "Greek: the weaver who beat a goddess"],
	["m_hephaestus", "Gauntlets of Hephaestus", "legendary", "arm", "", "", {"damage": 0.1, "burn": 3}, "Greek: the smith-god's own"],
	["m_nuada", "Silver Hand of Nuada", "legendary", "arm", "", "", {"attack_speed": 0.08, "echo": 0.06}, "Irish: the king's hand of silver"],
	["m_witching", "Witching Hour", "legendary", "arm_l", "", "", {"attack_speed": 0.08, "crit": 0.05}, "Folklore: when the clock strikes, nothing is only itself"],
	# --- pants
	["p_orion", "Belt of Orion", "legendary", "pants", "", "", {"move_speed": 0.088}, "Greek: the hunter in the stars"],
	["p_gilgamesh", "Kilt of Gilgamesh", "legendary", "pants", "", "", {"max_health": 0.11}, "Mesopotamian: two parts god"],
	["p_hippolyta", "Girdle of Hippolyta", "legendary", "pants", "", "", {"damage": 0.096}, "Greek: the Amazon queen's war-belt"],
	["p_enkidu", "Loincloth of Enkidu", "legendary", "pants", "", "", {"lifesteal": 0.024}, "Mesopotamian: the wild man"],
	["p_aphrodite", "Cestus of Aphrodite", "legendary", "pants", "", "", {"crit": 0.088}, "Greek: the embroidered girdle"],
	["p_oya", "Sash of Oya", "legendary", "pants", "", "", {"move_speed": 0.062, "dash_cd": 0.075}, "Yoruba: the storm wind"],
	["p_megin", "Megingjord", "legendary", "pants", "", "", {"damage": 0.12}, "Norse: the belt that doubles Thor's strength"],
	["p_morrigan", "Sash of the Morrigan", "legendary", "pants", "", "", {"crit": 0.07, "lifesteal": 0.015}, "Irish: the crow over the battlefield"],
	# --- legs
	["l_theseus", "Sandals of Theseus", "legendary", "legs", "", "", {"move_speed": 0.088}, "Greek: found beneath a stone"],
	["l_ajax", "Greaves of Telamon", "legendary", "legs", "", "", {"armor": 0.04}, "Greek: the Argonaut's greaves"],
	["l_league", "Seven-League Boots", "legendary", "legs", "", "", {"move_speed": 0.112}, "Folk tale: seven leagues a step"],
	["l_bodhidharma", "Shoes of Bodhidharma", "legendary", "legs", "", "", {"move_speed": 0.08, "damage": 0.06}, "Chinese: three years dead, he was seen walking home with one of them in his hand"],
	["l_perseus", "Boots of Perseus", "legendary", "legs", "", "", {"dash_cd": 0.128}, "Greek: lent by the nymphs"],
	["l_vidar", "Shoe of Vidar", "legendary", "legs", "", "", {"damage": 0.062, "dash_cd": 0.075}, "Norse: the shoe that tears the wolf's jaw"],
	["l_hermod", "Spurs of Hermod", "legendary", "legs", "", "", {"move_speed": 0.062, "armor": 0.022}, "Norse: rode to Hel and back"],
	["l_talaria", "Talaria", "legendary", "legs", "", "", {"move_speed": 0.09, "dash_cd": 0.1}, "Greek: the winged sandals of Hermes"],
	["l_achilles", "Greaves of Achilles", "legendary", "legs", "", "", {"armor": 0.036, "move_speed": 0.05}, "Greek: they guarded all but his heel"],

	# --- made for one spell each: with the Dream of Morpheus, whole outfits without a set
	["a_wujing", "Skull Beads of Sha Wujing", "legendary", "amulet", "", "", {"damage": 0.08, "max_health": 0.06}, "Chinese: nine pilgrims went into the river before the tenth came along"],
	["r_erlang", "Thumb Ring of Erlang", "legendary", "ring", "", "", {"crit": 0.08}, "Chinese: his third eye does the aiming"],
	["t_wutugu", "Rattan Mail of Wutugu", "legendary", "torso", "", "", {"armor": 0.045, "max_health": 0.06}, "Chinese: soaked in oil for a year; no sword could cut it"],
	["m_jingwei", "Bracers of Jingwei", "legendary", "arm", "", "", {"attack_speed": 0.1}, "Chinese: the drowned girl who is filling up the sea, a pebble at a time"],
	["p_zhongkui", "Girdle of Zhong Kui", "legendary", "pants", "", "", {"max_health": 0.08, "damage": 0.05}, "Chinese: he eats demons, and keeps the belt for afterwards"],
	["l_fengbo", "Wind Boots of Feng Bo", "legendary", "legs", "", "", {"move_speed": 0.09, "damage": 0.04}, "Chinese: the count of the wind keeps it in a goatskin"],
	["a_snowqueen", "Splinter of the Snow Queen", "legendary", "amulet", "", "", {"skill_dmg": 0.12}, "Danish: a piece of the mirror; it goes in at the eye and stops at the heart"],
	["r_boreas", "Ring of Boreas", "legendary", "ring", "", "", {"skill_dmg": 0.1, "crit": 0.04}, "Greek: the north wind, who takes what he wants"],
	["m_yuki", "Gloves of Yuki-onna", "legendary", "arm", "", "", {"skill_dmg": 0.12}, "Japanese: she breathes on the sleeping, and they do not wake"],
	["t_morozko", "Coat of Morozko", "legendary", "torso", "", "", {"max_health": 0.1, "armor": 0.02}, "Slavic: he asks whether you are warm. Say yes"],
	["p_raijin", "Drum Belt of Raijin", "legendary", "pants", "", "", {"skill_dmg": 0.12}, "Japanese: children hide their navels when he plays"],
	["l_raiju", "Paws of Raiju", "legendary", "legs", "", "", {"move_speed": 0.08, "crit": 0.04}, "Japanese: the beast that comes down with the lightning"],
	["a_stymphalian", "Quill of the Stymphalian Birds", "legendary", "amulet", "", "", {"damage": 0.09}, "Greek: they threw their feathers, and the feathers were bronze"],
	["r_houyi", "Thumb Ring of Hou Yi", "legendary", "ring", "", "", {"damage": 0.09}, "Chinese: there were ten suns once. He had ten arrows, and used nine"],
	["t_actaeon", "Hide of Actaeon", "legendary", "torso", "", "", {"max_health": 0.08, "armor": 0.03}, "Greek: his own hounds did not know him"],
	["m_philoctetes", "Bracer of Philoctetes", "legendary", "arm", "", "", {"attack_speed": 0.1}, "Greek: left on an island with a wound and the one bow they needed"],
	["p_chiron", "Quiver Belt of Chiron", "legendary", "pants", "", "", {"damage": 0.09}, "Greek: he taught every hero to shoot, and one of them shot him"],
	["l_ceryneian", "Hooves of the Ceryneian Hind", "legendary", "legs", "", "", {"move_speed": 0.112}, "Greek: a year's hunt, and she was never out of breath"],
	["a_jormungandr", "Venom of Jormungandr", "legendary", "amulet", "", "", {"damage": 0.09}, "Norse: Thor killed it, and walked nine steps"],
	["m_grendel", "Grip of Grendel", "legendary", "arm", "", "", {"damage": 0.1}, "Old English: the arm hung over the door of the hall"],
	["p_yaga", "Girdle of Baba Yaga", "legendary", "pants", "", "", {"skill_dmg": 0.12}, "Slavic: her house walks. She does not have to"],
	["t_cernunnos", "Hide of Cernunnos", "legendary", "torso", "", "", {"max_health": 0.1}, "Gaulish: the horned one, among the beasts, with his legs crossed"],

	# --- weapon relics: commons and rares sharpen the weapon; the epics and legendaries change how it fights
	["w_sword_hrunting", "Hrunting", "legendary", "weapon", "sword", "", {"damage": 0.132}, "Old English: lent to Beowulf"],
	["w_sword_joyeuse", "Joyeuse", "legendary", "weapon", "sword", "", {"crit": 0.088}, "French: Charlemagne's sword"],
	["w_sword_gram", "Gram, Reforged", "legendary", "weapon", "sword", "", {"damage": 0.144}, "Norse: Sigurd's sword, reforged"],
	["w_sword_caladbolg", "Caladbolg", "legendary", "weapon", "sword", "", {"range": 0.16}, "Irish: the hard-cleaver"],
	["w_sword_kusanagi", "Kusanagi", "legendary", "weapon", "sword", "", {"sp_windcut": 0.7}, "Japanese: the grass-cutter from the serpent's tail"],
	["w_sword_durendal", "Durendal", "legendary", "weapon", "sword", "", {"sp_riposte": 1.0}, "French: Roland's unbreakable blade"],
	["w_sword_excalibur", "Excalibur", "legendary", "weapon", "sword", "", {"damage": 0.12, "lifesteal": 0.02}, "Arthurian: from the Lady of the Lake"],
	["w_sword_ascalon", "Ascalon", "legendary", "weapon", "sword", "", {"damage": 0.15}, "English: it was made for a dragon. Nobody asked how a man was to lift it"],
	["w_sword_hrotti", "Hrotti", "legendary", "weapon", "sword", "", {"damage": 0.12, "crit_dmg": 0.12}, "Norse: out of the dragon's hoard, where it had lain as long as the dragon"],
	["w_sword_solais", "Claiomh Solais", "legendary", "weapon", "sword", "", {"crit": 0.08, "sp_radiance": 0.6}, "Irish: the sword of light"],

	# --- axes (druid)
	["w_axe_parashu", "Claws of the Nahual", "legendary", "weapon", "claws", "", {"damage": 0.13}, "Aztec: at noon a man. Do not ask him about the evening"],
	["w_axe_labrys", "Fangs of Skoll", "legendary", "weapon", "claws", "", {"attack_speed": 0.1, "crit": 0.04}, "Norse: the wolf that runs after the sun, and one day will have it"],
	["w_axe_oshe", "Oshe of Shango", "legendary", "weapon", "staff", "", {"damage": 0.1, "thunder": 0.08}, "Yoruba: the thunder king's staff, danced with, seldom put down"],
	["w_axe_xingtian", "Staff of Kuafu", "legendary", "weapon", "staff", "", {"damage": 0.144}, "Chinese: he ran after the sun until he died of thirst. The staff became a forest"],
	["w_axe_pangu", "Claws of Artio", "legendary", "weapon", "claws", "", {"damage": 0.12, "max_health": 0.06}, "Gaulish: the bear who sits before the fruit, and shares it"],
	["w_axe_ukko", "Rowan of Ukko", "legendary", "weapon", "staff", "", {"damage": 0.11, "thunder": 0.06}, "Finnish: the old man of the sky, and the only tree he spares"],
	["w_axe_sagaris", "Crook of Pan", "legendary", "weapon", "staff", "", {"attack_speed": 0.09, "damage": 0.06}, "Greek: he calls, and the whole herd goes mad"],
	["w_axe_hel", "Staff of Stribog", "legendary", "weapon", "staff", "", {"damage": 0.132}, "Slavic: every wind is his grandchild"],
	# --- staves (mage)
	["w_staff_merlin", "Staff of Merlin", "legendary", "weapon", "staff", "", {"skill_dmg": 0.16}, "Arthurian: he saw his own end and went to it"],
	["w_staff_caduceus", "The Caduceus", "legendary", "weapon", "staff", "", {"skill_dmg": 0.12, "power_gain": 0.1}, "Greek: two snakes that stopped fighting"],
	["w_staff_thyrsus", "Thyrsus of Dionysus", "legendary", "weapon", "staff", "", {"skill_dmg": 0.13, "heal_recv": 0.1}, "Greek: fennel, ivy and madness"],
	["w_staff_ruyi", "The As-You-Will Staff", "legendary", "weapon", "staff", "", {"damage": 0.12, "range": 0.08}, "Chinese: it once measured the depth of the sea"],
	["w_staff_was", "Was-Sceptre of Set", "legendary", "weapon", "staff", "", {"skill_dmg": 0.144}, "Egyptian: power, with an animal's head"],
	["w_staff_vainamoinen", "Staff of Vainamoinen", "legendary", "weapon", "staff", "", {"skill_dmg": 0.12, "max_health": 0.06}, "Finnish: the eternal singer's"],
	["w_staff_gambanteinn", "Gambanteinn", "legendary", "weapon", "staff", "", {"crit": 0.08, "skill_dmg": 0.06}, "Norse: a wand cut from a living tree, for curses"],
	["w_staff_circe", "Rod of Circe", "legendary", "weapon", "staff", "", {"skill_dmg": 0.1, "minion_dmg": 0.1}, "Greek: one touch, and they were swine"],
	# --- orbs (mage)
	["w_orb_cintamani", "The Cintamani", "legendary", "weapon", "orb", "", {"power_gain": 0.2}, "Buddhist: the jewel that grants what is wished"],
	["w_orb_kanju", "Jewel of the Ebb", "legendary", "weapon", "orb", "", {"skill_dmg": 0.13}, "Japanese: the sea draws back before it"],
	["w_orb_phanes", "Egg of Phanes", "legendary", "weapon", "orb", "", {"skill_dmg": 0.144}, "Orphic: light hatched out of it"],
	["w_orb_mictlan", "Skull of Mictlan", "legendary", "weapon", "orb", "", {"max_health": 0.1, "skill_dmg": 0.08}, "Aztec: obsidian, from the lowest of nine hells"],
	["w_orb_urania", "Globe of Urania", "legendary", "weapon", "orb", "", {"skill_dmg": 0.12, "special_cd": 0.05}, "Greek: the muse who counted the stars"],
	["w_orb_eris", "Apple of Eris", "legendary", "weapon", "orb", "", {"crit": 0.1}, "Greek: for the fairest"],
	["w_orb_lapis", "The Philosopher's Stone", "legendary", "weapon", "orb", "", {"skill_dmg": 0.12, "cost_red": 0.05}, "Alchemical: it turns one thing into another"],
	["w_orb_ryujin", "Pearl of Ryujin", "legendary", "weapon", "orb", "", {"skill_dmg": 0.13, "max_health": 0.04}, "Japanese: the dragon under the sea sleeps on it"],
	["w_spear_achilles", "Trident of Triton", "legendary", "weapon", "trident", "", {"range": 0.176}, "Greek: one note from his shell, and the sea lies down"],
	["w_spear_ares", "Fork of Susanoo", "legendary", "weapon", "trident", "", {"damage": 0.132}, "Japanese: he wept until the mountains withered"],
	["w_spear_areadbhar", "Prong of Namazu", "legendary", "weapon", "trident", "", {"damage": 0.144}, "Japanese: a catfish lies under the islands, and this holds him down"],
	["w_spear_trident", "Trident of Poseidon", "legendary", "weapon", "trident", "", {"special_cd": 0.16}, "Greek: the earth-shaker's trident"],
	["w_spear_gaebolg", "Teeth of Scylla", "legendary", "weapon", "trident", "", {"sp_barbs": 4.0}, "Greek: six heads, and three rows of these in each"],
	["w_spear_lugh", "Trident of Nodens", "legendary", "weapon", "trident", "", {"sp_reach": 0.35}, "British: he hunts and he heals, and the dog beside him does both"],
	["w_spear_gungnir", "Trident of Njord", "legendary", "weapon", "trident", "", {"damage": 0.12, "sp_gungnir": 0.8}, "Norse: he could not bear the wolves, and she could not bear the gulls"],
	["w_spear_trishula", "Trishula", "legendary", "weapon", "trident", "", {"range": 0.1, "damage": 0.08}, "Hindu: Shiva's trident"],

	["w_hammer_sucellus", "Mallet of Sucellus", "legendary", "weapon", "hammer", "", {"damage": 0.132}, "Gaulish: the good striker"],
	["w_hammer_dagda", "Club of the Dagda", "legendary", "weapon", "hammer", "", {"range": 0.176}, "Irish: one end kills, the other revives"],
	["w_hammer_sharur", "Sharur", "legendary", "weapon", "hammer", "", {"damage": 0.144}, "Sumerian: Ninurta's talking mace"],
	["w_hammer_vajra", "Vajra Hammer", "legendary", "weapon", "hammer", "", {"special_cd": 0.16}, "Vedic: Indra's diamond club"],
	["w_hammer_bhima", "Mace of Bhima", "legendary", "weapon", "hammer", "", {"sp_quake": 0.5}, "Indian: the strongest Pandava"],
	["w_hammer_kanabo", "Oni Kanabo", "legendary", "weapon", "hammer", "", {"sp_sunder": 0.08}, "Japanese: the demon's iron club"],
	["w_hammer_mjolnir", "Mjolnir", "legendary", "weapon", "hammer", "", {"damage": 0.12, "sp_storm": 3.0}, "Norse: Thor's hammer"],
	["w_hammer_perun", "Hammer of Perun", "legendary", "weapon", "hammer", "", {"special_cd": 0.12, "damage": 0.08}, "Slavic: the thunderer's weapon"],

	["w_bow_odysseus", "Bow of Odysseus", "legendary", "weapon", "bow", "", {"damage": 0.132}, "Greek: none other could string it"],
	["w_bow_artemis", "Bow of Artemis", "legendary", "weapon", "bow", "", {"pierce": 1.0}, "Greek: the huntress"],
	["w_bow_heracles", "Bow of Heracles", "legendary", "weapon", "bow", "", {"damage": 0.144}, "Greek: it decided the Trojan war"],
	["w_bow_failnot", "Fail-not", "legendary", "weapon", "bow", "", {"pierce": 1.0, "damage": 0.064}, "Arthurian: Tristan's bow"],
	["w_bow_pinaka", "Pinaka", "legendary", "weapon", "bow", "", {"sp_split": 0.4}, "Hindu: Shiva's bow"],
	["w_bow_sharanga", "Sharanga", "legendary", "weapon", "bow", "", {"sp_mark": 0.4}, "Hindu: Vishnu's bow"],
	["w_bow_gandiva", "Gandiva", "legendary", "weapon", "bow", "", {"proj_count": 1.0, "damage": 0.08}, "Indian: Arjuna's bow"],
	["w_bow_apollo", "Silver Bow of Apollo", "legendary", "weapon", "bow", "", {"damage": 0.1, "sp_plague": 5.0}, "Greek: its arrows brought plague"],

	["w_gun_prometheus", "Spark of Prometheus", "legendary", "weapon", "crossbow", "", {"damage": 0.132}, "Greek: the stolen fire"],
	["w_gun_perun", "Bolt of Perun", "legendary", "weapon", "crossbow", "", {"attack_speed": 0.11}, "Slavic: the thunderer's stone"],
	["w_gun_agni", "Fire of Agni", "legendary", "weapon", "crossbow", "", {"damage": 0.144}, "Vedic: the fire that carries offerings"],
	["w_gun_thunderbird", "Thunderbird", "legendary", "weapon", "crossbow", "", {"attack_speed": 0.128}, "North American: wings of thunder"],
	["w_gun_vajra", "Vajra", "legendary", "weapon", "crossbow", "", {"sp_bolt": 1.2}, "Vedic: the thunderbolt"],
	["w_gun_keraunos", "Keraunos", "legendary", "weapon", "crossbow", "", {"sp_static": 1.5}, "Greek: Zeus' thunderbolt"],
	["w_gun_brahmastra", "Brahmastra", "legendary", "weapon", "crossbow", "", {"damage": 0.12, "proj_count": 1.0}, "Hindu: the creator's weapon"],
	["w_gun_sudarshana", "Sudarshana Chakra", "legendary", "weapon", "crossbow", "", {"attack_speed": 0.06, "sp_chakra": 14.0}, "Hindu: Vishnu's spinning disc"],

	["w_daggers_medea", "Knife of Medea", "legendary", "weapon", "daggers", "", {"damage": 0.132}, "Greek: the sorceress of Colchis"],
	["w_daggers_loki", "Fang of Loki", "legendary", "weapon", "daggers", "", {"attack_speed": 0.11}, "Norse: the trickster's"],
	["w_daggers_carnwennan", "Carnwennan", "legendary", "weapon", "daggers", "", {"crit": 0.096}, "Arthurian: the little white-hilt"],
	["w_daggers_hecate", "Athame of Hecate", "legendary", "weapon", "daggers", "", {"lifesteal": 0.024}, "Greek: the goddess of crossroads"],
	["w_daggers_harpe", "Harpe", "legendary", "weapon", "daggers", "", {"sp_execute": 1.5}, "Greek: the sickle that took Medusa's head"],
	["w_daggers_baldr", "Mistletoe of Baldr", "legendary", "weapon", "daggers", "", {"sp_mistletoe": 2.0}, "Norse: the only thing that could kill him"],
	["w_daggers_fragarach", "Fragarach", "legendary", "weapon", "daggers", "", {"damage": 0.12, "sp_answer": 1.5}, "Irish: the answerer"],
	["w_daggers_kris", "Kris of Mpu Gandring", "legendary", "weapon", "daggers", "", {"lifesteal": 0.02, "attack_speed": 0.08}, "Javanese: the cursed kris"],
	["w_daggers_meleager", "Tusk of the Calydonian Boar", "legendary", "weapon", "knife", "", {"damage": 0.14}, "Greek: every hero in Greece came to hunt it"],
	["w_daggers_skadi", "Ice Knife of Skadi", "legendary", "weapon", "knife", "", {"damage": 0.1, "crit": 0.06}, "Norse: she left her husband for the mountains"],
	["w_daggers_mixcoatl", "Obsidian Tooth of Mixcoatl", "legendary", "weapon", "knife", "", {"attack_speed": 0.12, "damage": 0.05}, "Aztec: the Cloud Serpent, who taught men to hunt"],
	["w_daggers_cailleach", "Sgian of the Cailleach", "legendary", "weapon", "knife", "", {"special_cd": 0.12, "crit": 0.05}, "Scottish: winter's old woman, who milks the deer"],

	["w_claws_roc", "Talons of the Roc", "legendary", "weapon", "claws", "", {"damage": 0.132}, "Arabian: the bird that carries elephants"],
	["w_claws_sphinx", "Claws of the Sphinx", "legendary", "weapon", "claws", "", {"attack_speed": 0.11}, "Egyptian and Greek: the riddler"],
	["w_claws_cerberus", "Fangs of Cerberus", "legendary", "weapon", "claws", "", {"burn": 4.8}, "Greek: the hound of the underworld"],
	["w_claws_garmr", "Claws of Garmr", "legendary", "weapon", "claws", "", {"lifesteal": 0.024}, "Norse: the hound before Hel's gate"],
	["w_claws_garuda", "Talons of Garuda", "legendary", "weapon", "claws", "", {"sp_frenzy": 0.06}, "Hindu: king of birds"],
	["w_claws_nemean", "Claws of the Nemean Lion", "legendary", "weapon", "claws", "", {"sp_maul": 0.6}, "Greek: the lion's own claws cut its hide"],
	["w_claws_fenrir", "Fangs of Fenrir", "legendary", "weapon", "claws", "", {"damage": 0.12, "lifesteal": 0.015}, "Norse: the wolf that swallows Odin"],
	["w_claws_chimera", "Claws of the Chimera", "legendary", "weapon", "claws", "", {"burn": 5, "sp_chimera": 8.0}, "Greek: lion, goat and serpent"],
	# --- the knight's, one or two spells each
	["w_shield_aegis", "The Aegis", "legendary", "weapon", "shield", "", {"armor": 0.04, "crit": 0.04}, "Greek: Athena wore a Gorgon on it, and nobody looked twice"],
	["w_shield_perseus", "Mirror of Perseus", "legendary", "weapon", "shield", "", {"crit": 0.08}, "Greek: he looked at her only in this"],
	["w_shield_ajax", "Shield of Seven Hides", "legendary", "weapon", "shield", "", {"max_health": 0.08, "damage": 0.06}, "Greek: tall as a tower, and Hector's spear stopped at the sixth"],
	["w_shield_ancile", "The Ancile", "legendary", "weapon", "shield", "", {"damage": 0.12}, "Roman: it fell from the sky, so they made eleven more to hide it among"],
	["w_shield_pridwen", "Pridwen", "legendary", "weapon", "shield", "", {"move_speed": 0.05, "damage": 0.08}, "Arthurian: Arthur's shield, and on some days his ship"],
	["w_shield_abas", "Shield of Abas", "legendary", "weapon", "shield", "", {"damage": 0.1, "armor": 0.02}, "Greek: its bearer was long dead, and they ran from it all the same"],
	["w_shield_evalach", "Shield of Evalach", "legendary", "weapon", "shield", "", {"lifesteal": 0.015, "damage": 0.08}, "Arthurian: white, with a cross drawn on it in blood. It waited for Galahad"],
	["w_shield_svalinn", "Svalinn", "legendary", "weapon", "shield", "", {"armor": 0.05}, "Norse: it stands before the sun, or the mountains would burn"],
	["w_shield_evening", "The Face of Evening", "legendary", "weapon", "shield", "", {"max_health": 0.1}, "Welsh: Arthur's own. Nobody agrees on what was painted on it"],
	["w_shield_ochain", "Ochain", "legendary", "weapon", "shield", "", {"max_health": 0.07, "armor": 0.02}, "Irish: it moaned when its king was in danger, and every shield in Ulster answered"],
	["w_shield_teueuelli", "Teueuelli", "legendary", "weapon", "shield", "", {"damage": 0.11}, "Aztec: eagle down in five tufts. A god was born holding it"],
	["w_sword_tizona", "Tizona", "legendary", "weapon", "sword", "", {"attack_speed": 0.08, "power_gain": 0.1}, "Spanish: it frightened whoever was not worthy of it"],
	["w_sword_dyrnwyn", "Dyrnwyn", "legendary", "weapon", "sword", "", {"burn": 5}, "Welsh: it blazed in the hand of a worthy man, and most gave it back"],
	["w_sword_curtana", "Curtana", "legendary", "weapon", "sword", "", {"max_health": 0.06, "damage": 0.08}, "English: the sword of mercy. Its point is broken off"],
	["w_hammer_yagrush", "Yagrush", "legendary", "weapon", "hammer", "", {"attack_speed": 0.1}, "Canaanite: its name is Chaser, and it does"],
	["w_hammer_aymur", "Aymur", "legendary", "weapon", "hammer", "", {"damage": 0.1, "max_health": 0.04}, "Canaanite: its name is Driver. It drove the sea from a throne"],
	# --- the hunter's, one or two spells each
	["w_bow_ullr", "Bow of Ullr", "legendary", "weapon", "bow", "", {"damage": 0.11}, "Norse: he crosses the sea on a bone, and has never been seen to miss"],
	["w_bow_arash", "Bow of Arash", "legendary", "weapon", "bow", "", {"damage": 0.12}, "Persian: one arrow, and where it fell was the border. He had put his life into it"],
	["w_bow_mergen", "Bow of Mergen", "legendary", "weapon", "bow", "", {"crit": 0.06, "power_gain": 0.1}, "Turkic: he knows everything, and so he knows where to aim"],
	["w_bow_arawn", "Bow of Arawn", "legendary", "weapon", "bow", "", {"minion_dmg": 0.12, "damage": 0.06}, "Welsh: his hounds are white, and their ears are red"],
	["w_crossbow_zhuge", "Zhuge's Repeater", "legendary", "weapon", "crossbow", "", {"attack_speed": 0.12}, "Chinese: ten bolts, and then he plays the lute at the open gate"],
	["w_crossbow_tell", "The Second Bolt", "legendary", "weapon", "crossbow", "", {"crit": 0.09}, "Swiss: the first was for the apple. He was asked about the other one"],
	["w_crossbow_turtle", "Claw of the Golden Turtle", "legendary", "weapon", "crossbow", "", {"damage": 0.1, "proj_speed": 0.1}, "Vietnamese: with this for a trigger, one shot felled an army. His daughter gave it away"],
	["w_knife_kila", "The Three-Edged Peg", "legendary", "weapon", "knife", "", {"damage": 0.12}, "Tibetan: a demon is not killed with it. It is nailed down"],
	["w_knife_seax", "Beowulf's Seax", "legendary", "weapon", "knife", "", {"damage": 0.09, "crit": 0.04}, "Old English: when the sword broke, this opened the dragon"],
	["w_knife_itztli", "Tooth of Itztli", "legendary", "weapon", "knife", "", {"attack_speed": 0.08, "power_gain": 0.08}, "Aztec: a knife that is also a god. It would rather be asked"],
	["w_knife_herne", "Herne's Skinner", "legendary", "weapon", "knife", "", {"minion_dmg": 0.12, "crit": 0.04}, "English: he walks round an oak in Windsor, with horns, when it is cold"],
	["w_knife_perchta", "Perchta's Little Knife", "legendary", "weapon", "knife", "", {"damage": 0.08, "special_dmg": 0.08}, "Alpine: she opens the lazy, and fills them up with straw"],
	# --- the monk's, one or two spells each
	["w_blade_ganjiang", "Gan Jiang", "legendary", "weapon", "sword", "", {"damage": 0.12}, "Chinese: the furnace stayed cold until the smith's wife stepped into it"],
	["w_blade_moye", "Mo Ye", "legendary", "weapon", "sword", "", {"skill_dmg": 0.12}, "Chinese: the other one of the two. They look for each other"],
	["w_blade_muramasa", "Muramasa", "legendary", "weapon", "sword", "", {"lifesteal": 0.02, "damage": 0.06}, "Japanese: it does not go back into its sheath without blood"],
	["w_blade_qinggang", "Qing Gang", "legendary", "weapon", "sword", "", {"attack_speed": 0.1}, "Chinese: he took it through a whole army, with a child tied to his chest"],
	["w_blade_asi", "Asi, the First Sword", "legendary", "weapon", "sword", "", {"max_health": 0.06, "skill_dmg": 0.07}, "Indian: it was made before there was anybody to be afraid of"],
	["w_blade_taia", "Tai'e", "legendary", "weapon", "sword", "", {"damage": 0.12}, "Chinese: it was drawn once on a city wall, and three armies went home"],
	["w_blade_totsuka", "The Ten-Hand Sword", "legendary", "weapon", "sword", "", {"damage": 0.1, "dash_cd": 0.06}, "Japanese: the serpent had eight heads, so they set out eight bowls of rice wine"],
	["w_blade_heaven", "Heaven's Will", "legendary", "weapon", "sword", "", {"power_gain": 0.12, "crit": 0.04}, "Vietnamese: a turtle lent it to a king, and came back for it"],
	["w_blade_crow", "Little Crow", "legendary", "weapon", "sword", "", {"crit": 0.09}, "Japanese: a crow with three legs dropped it before the emperor"],
	["w_daggers_ngmui", "Butterfly Knives of Ng Mui", "legendary", "weapon", "daggers", "", {"attack_speed": 0.1, "crit": 0.03}, "Chinese: an abbess who once watched a crane fight a snake, and took notes"],
	["w_claws_narasimha", "Claws of Narasimha", "legendary", "weapon", "claws", "", {"damage": 0.09, "lifesteal": 0.012}, "Hindu: neither man nor beast, at neither day nor night, upon the doorstep"],
	["w_claws_bast", "Claws of Bast", "legendary", "weapon", "claws", "", {"attack_speed": 0.08, "minion_dmg": 0.1}, "Egyptian: a cat. Every night she kills the serpent, and nobody thanks her"],
	# --- the mage's, one or two spells each
	["w_book_thoth", "The Book of Thoth", "legendary", "weapon", "book", "", {"skill_dmg": 0.12, "power_gain": 0.08}, "Egyptian: whoever read it understood the birds, and lost his children"],
	["w_book_fulgurales", "Libri Fulgurales", "legendary", "weapon", "book", "", {"thunder": 0.1, "skill_dmg": 0.08}, "Etruscan: how to read lightning, and when it is wiser to answer"],
	["w_book_galdrabok", "The Galdrabok", "legendary", "weapon", "book", "", {"skill_dmg": 0.12, "max_health": 0.04}, "Icelandic: forty-seven spells. One of them is for the neighbour's stomach"],
	["w_book_sibyl", "The Sibylline Books", "legendary", "weapon", "book", "", {"skill_dmg": 0.13}, "Roman: nine were offered, six were burned, and three cost as much as nine"],
	["w_book_picatrix", "The Picatrix", "legendary", "weapon", "book", "", {"skill_dmg": 0.11, "special_cd": 0.04}, "Arabic: how to pull a star down into a ring. The rest of it is recipes"],
	["w_book_raudskinna", "Red Skin", "legendary", "weapon", "book", "", {"max_health": 0.08, "skill_dmg": 0.08}, "Icelandic: a bishop took it into his grave, and somebody went to ask for it"],
	["w_book_wordless", "The Book Without Words", "legendary", "weapon", "book", "", {"skill_dmg": 0.12}, "Chinese: they climbed a mountain for it, and complained. It was the good one"],
	["w_book_raziel", "The Book of Raziel", "legendary", "weapon", "book", "", {"skill_dmg": 0.1, "dash_cd": 0.06}, "Hebrew: an angel handed it over, the others threw it into the sea"],
	["w_book_ogma", "Ogma's Primer", "legendary", "weapon", "book", "", {"skill_dmg": 0.12}, "Irish: he cut the first letters into a birch, as a warning"],
	["w_book_lemegeton", "The Lemegeton", "legendary", "weapon", "book", "", {"minion_dmg": 0.12, "skill_dmg": 0.06}, "Legend: seventy-two names, and not one of them wants to be read aloud"],
	["w_book_monas", "The Monas of Doctor Dee", "legendary", "weapon", "book", "", {"skill_dmg": 0.09, "crit": 0.05}, "English: one sign that means everything. He explained it badly"],
	# --- the druid's, one or two spells each
	["w_talon_tefnut", "Claws of Tefnut", "legendary", "weapon", "claws", "", {"lifesteal": 0.02, "damage": 0.06}, "Egyptian: she went away as a lioness, and the land dried up behind her"],
	["w_talon_loviatar", "Nails of Loviatar", "legendary", "weapon", "claws", "", {"damage": 0.11}, "Finnish: blind, and the mother of nine sicknesses. She named eight"],
	["w_talon_amarok", "Fangs of Amarok", "legendary", "weapon", "claws", "", {"crit": 0.06, "attack_speed": 0.06}, "Inuit: it comes for whoever hunts alone at night"],
	["w_talon_onikuma", "Paws of Onikuma", "legendary", "weapon", "claws", "", {"max_health": 0.04, "damage": 0.06}, "Japanese: a bear grown so old that he walks upright, and carries off the horses"],
	["w_talon_callisto", "Claws of Callisto", "legendary", "weapon", "claws", "", {"damage": 0.1, "max_health": 0.04}, "Greek: a girl, a bear, and then seven stars"],
	["w_branch_yggdrasil", "Branch of Yggdrasil", "legendary", "weapon", "staff", "", {"skill_dmg": 0.1, "max_health": 0.06}, "Norse: an eagle at the top, a dragon at the root, and a squirrel who carries the insults"],
	["w_branch_dodona", "Oak of Dodona", "legendary", "weapon", "staff", "", {"skill_dmg": 0.1, "power_gain": 0.1}, "Greek: its leaves spoke, and Zeus usually meant it"],
	["w_branch_leshy", "Staff of the Leshy", "legendary", "weapon", "staff", "", {"skill_dmg": 0.13}, "Slavic: as tall as the trees, or as the grass. It depends who is asking"],
	["w_branch_sisyphus", "Staff of Sisyphus", "legendary", "weapon", "staff", "", {"damage": 0.08, "skill_dmg": 0.06}, "Greek: he leans on it while the stone rolls down"],
	["w_trident_amphitrite", "Trident of Amphitrite", "legendary", "weapon", "trident", "", {"damage": 0.1, "special_cd": 0.05}, "Greek: the sea answers to her first"],
	["w_trident_varuna", "Fork of Varuna", "legendary", "weapon", "trident", "", {"damage": 0.09, "thunder": 0.08}, "Vedic: he has counted how often you blink"],

	# --- sets: four pieces each, dropping only while their weapon is carried
	# --- the nine set-equipment sets (docs: GAME_DESIGN.md "Equipment sets"). kind "arm_l"/"arm_r" pins a piece to that arm.
	["g_holy_head", "Crown of the Hollow Saint", "set", "head", "", "holy", {"crit": 0.1, "dmg_full": 0.15}, "Holy Corpse: a broken halo of aged gold"],
	["g_holy_arml", "Hand of the Martyr", "set", "arm_l", "", "holy", {"armor": 0.12, "dmg_marked": 0.15}, "Holy Corpse: ivory bone and sacred cloth"],
	["g_holy_armr", "Fist of the Undying", "set", "arm_r", "", "holy", {"attack_speed": 0.15, "damage": 0.1}, "Holy Corpse: the hand that would not stay buried"],
	["g_holy_pants", "Shroud of the Forgotten Saint", "set", "pants", "", "holy", {"move_speed": 0.1, "dash_dist": 0.15}, "Holy Corpse: grave linen stitched with prayers"],
	["g_holy_weapon", "Sword of the Hollow Saint", "set", "weapon", "sword", "holy", {"damage": 0.2, "range": 0.15}, "Holy Corpse: an ivory sword glowing gold"],
	["g_holy_amulet", "Heart of the Buried God", "set", "amulet", "", "holy", {"max_health": 0.15, "heal_recv": 0.1}, "Holy Corpse: it still beats"],
	["g_holy_torso", "Ribs of the Unrotting Saint", "set", "torso", "", "holy", {"armor": 0.05, "max_health": 0.12}, "Holy Corpse: they still rise and fall"],
	["g_holy_legs", "Steps of the Risen Martyr", "set", "legs", "", "holy", {"move_speed": 0.1, "dash_dist": 0.1}, "Holy Corpse: the dust on them is three graves old"],
	["g_dragon_head", "Crown of the Verdant Dragon", "set", "head", "", "dragon", {"crit": 0.12, "dmg_burning": 0.15}, "Dragon Sovereign: emerald horns"],
	["g_dragon_torso", "Heart of the Ancient Wyrm", "set", "torso", "", "dragon", {"max_health": 0.15, "armor": 0.12}, "Dragon Sovereign: scales over volcanic stone"],
	["g_dragon_arml", "Claw of the Jungle Tyrant", "set", "arm_l", "", "dragon", {"armor": 0.12, "dmg_poisoned": 0.15}, "Dragon Sovereign: claws of dark bronze"],
	["g_dragon_ring", "Eye of the World Serpent", "set", "ring", "", "dragon", {"status_dmg": 0.1, "status_dur": 0.15}, "Dragon Sovereign: an enchanted emerald eye"],
	["g_dragon_legs", "Greaves of the Dragon's Talon", "set", "legs", "", "dragon", {"move_speed": 0.12, "dash_dist": 0.1}, "Dragon Sovereign: taloned greaves"],
	["g_dragon_pants", "Scales of the Primordial Hunt", "set", "pants", "", "dragon", {"move_speed": 0.12, "dash_dist": 0.15}, "Dragon Sovereign: a scaled hunting kilt bound in vines"],
	["g_dragon_armr", "Grip of the Jungle King", "set", "arm_r", "", "dragon", {"attack_speed": 0.12, "crit": 0.06}, "Dragon Sovereign: the other hand is for mercy, and empty"],
	["g_dragon_amulet", "Throat Scale of the Old Wyrm", "set", "amulet", "", "dragon", {"damage": 0.1, "crit": 0.06}, "Dragon Sovereign: the one scale that grows the wrong way"],
	["g_demon_head", "Crown of the Demon Caller", "set", "head", "", "demon", {"minion_dmg": 0.15, "summon_dur": 0.1}, "Demon Sovereign: obsidian horns"],
	["g_demon_amulet", "Soul of the Bound", "set", "amulet", "", "demon", {"minion_hp": 0.15, "special_cd": 0.1}, "Demon Sovereign: a chained violet soul"],
	["g_demon_arml", "Hand of the Pact", "set", "arm_l", "", "demon", {"damage": 0.1, "minion_as": 0.15}, "Demon Sovereign: cursed leather and runes"],
	["g_demon_armr", "Void Conduit", "set", "arm_r", "", "demon", {"minion_dmg": 0.15, "crit": 0.1}, "Demon Sovereign: void magic in chains"],
	["g_demon_weapon", "Staff of the Forsaken Pact", "set", "weapon", "staff", "demon", {"damage": 0.2, "skill_dmg": 0.1}, "Demon Sovereign: a crimson-runed black staff"],
	["g_demon_pants", "Robes of the Unholy Legion", "set", "pants", "", "demon", {"move_speed": 0.15, "minion_ms": 0.1}, "Demon Sovereign: light robes of the legion"],
	["g_demon_torso", "Cuirass of the Open Contract", "set", "torso", "", "demon", {"armor": 0.05, "max_health": 0.12}, "Demon Sovereign: signed on the inside"],
	["g_demon_legs", "Hooves of the Seventh Circle", "set", "legs", "", "demon", {"move_speed": 0.1, "dash_dist": 0.1}, "Demon Sovereign: they know the way down"],
	["g_berserk_head", "Helm of the Dread Beast", "legendary", "head", "", "", {"max_health": 0.1, "crit": 0.08}, "An enclosed horned helm with red eyes"],
	["g_berserk_torso", "Living Armour of Ruin", "legendary", "torso", "", "", {"armor": 0.12, "max_health": 0.1}, "Black iron with crimson cracks"],
	["g_berserk_arml", "Gauntlet of the Unbroken", "legendary", "arm_l", "", "", {"armor": 0.08, "damage": 0.1}, "Charcoal steel"],
	["g_berserk_armr", "Fist of the Blood Beast", "legendary", "arm_r", "", "", {"power_gain": 0.1, "attack_speed": 0.12}, "Spiked and living"],
	["g_berserk_pants", "Legguards of Endless Suffering", "legendary", "pants", "", "", {"max_health": 0.1, "damage": 0.1}, "Cursed iron plates"],
	["g_berserk_legs", "Greaves of the Last Stand", "legendary", "legs", "", "", {"heal_recv": 0.08, "move_speed": 0.1}, "They never kneel"],
	["g_berserk_amulet", "Brand of the Dread Beast", "legendary", "amulet", "", "", {"damage": 0.1, "crit": 0.06}, "It bleeds when they are near"],
	["g_berserk_ring", "Nail of the Endless Fight", "legendary", "ring", "", "", {"damage": 0.08, "crit_dmg": 0.25}, "Bent round the finger, never off again"],
	["g_cyber_head", "Visor of the Storm", "legendary", "head", "", "", {"crit": 0.12, "attack_speed": 0.1}, "A red optical visor"],
	["g_cyber_torso", "Exoskeleton of the Ronin", "legendary", "torso", "", "", {"armor": 0.12, "move_speed": 0.1}, "A mechanical spine"],
	["g_cyber_arml", "Cybernetic Blade Arm", "set", "arm_l", "", "cyber", {"damage": 0.15, "dash_cd": 0.1}, "Blue circuits and cables"],
	["g_cyber_legs", "Servo Greaves", "legendary", "legs", "", "", {"dash_dist": 0.15, "dash_charges": 1.0}, "Silver segmented servos"],
	["g_cyber_ring", "Circuit of the Fallen", "set", "ring", "", "cyber", {"skill_dmg": 0.15, "power_gain": 0.1}, "A humming circuit band"],
	["g_cyber_weapon", "Katana of the Last Protocol", "legendary", "weapon", "sword", "", {"damage": 0.2, "crit": 0.06}, "A plasma katana"],
	["g_cyber_armr", "Coolant Fist of the Ronin", "legendary", "arm_r", "", "", {"attack_speed": 0.12, "crit": 0.06}, "It vents before it strikes"],
	["g_cyber_pants", "Hakama of the Ninth Reboot", "legendary", "pants", "", "", {"max_health": 0.1, "power_gain": 0.12}, "Eight of him did not need it"],
	["g_metal_head", "Crown of the Headbanger", "set", "head", "", "metal", {"damage": 0.12, "crit": 0.08}, "Metalhead: spikes and skulls"],
	["g_metal_amulet", "Amplifier of Ruin", "set", "amulet", "", "metal", {"skill_dmg": 0.15, "crit": 0.06}, "Metalhead: a skull that hums"],
	["g_metal_torso", "Jacket of the Last Encore", "set", "torso", "", "metal", {"armor": 0.12, "max_health": 0.1}, "Metalhead: studded black leather"],
	["g_metal_arml", "Chains of the Pit", "set", "arm_l", "", "metal", {"attack_speed": 0.1, "damage": 0.08}, "Metalhead: chains wound to the elbow"],
	["g_metal_ring", "Ring of Endless Noise", "set", "ring", "", "metal", {"skill_dmg": 0.15, "damage": 0.08}, "Metalhead: a silver skull ring"],
	["g_metal_weapon", "Hammer of the Final Riff", "set", "weapon", "hammer", "metal", {"damage": 0.2, "skill_dmg": 0.1}, "Metalhead: a brutal spiked warhammer"],
	["g_metal_pants", "Belt of the Front Row", "set", "pants", "", "metal", {"max_health": 0.1, "power_gain": 0.12}, "Metalhead: three rows of studs, one for every tour he survived"],
	["g_metal_legs", "Boots of the Stage Dive", "set", "legs", "", "metal", {"move_speed": 0.1, "dash_dist": 0.1}, "Metalhead: somebody always catches him"],
	["g_rev_head", "Crown of the Iron Emperor", "legendary", "head", "", "", {"max_health": 0.12, "crit": 0.08}, "A crown of black iron"],
	["g_rev_amulet", "Soul Chain of the Fallen", "legendary", "amulet", "", "", {"summon_dur": 0.15, "minion_dmg": 0.15}, "Green soul-fire in a chain"],
	["g_rev_torso", "Armour of the Eternal Prison", "legendary", "torso", "", "", {"armor": 0.15, "max_health": 0.08}, "Massive shoulders, crimson runes"],
	["g_rev_arml", "Gauntlet of the Soul King", "legendary", "arm_l", "", "", {"damage": 0.15, "minion_as": 0.1}, "Dark steel and violet fire"],
	["g_rev_pants", "Shackles of the Damned", "legendary", "pants", "", "", {"move_speed": 0.1, "max_health": 0.08}, "Heavy chains"],
	["g_rev_weapon", "Worldbreaker of the Dead", "legendary", "weapon", "hammer", "", {"damage": 0.2, "minion_dmg": 0.15}, "An underworld warhammer"],
	["g_rev_armr", "Right Hand of the Dead Empire", "legendary", "arm_r", "", "", {"attack_speed": 0.12, "crit": 0.06}, "It still signs the orders"],
	["g_rev_legs", "March of the Buried Legion", "legendary", "legs", "", "", {"move_speed": 0.1, "dash_dist": 0.1}, "Ten thousand left with him, and he hears them all"],
	["g_hunt_head", "Crown of the Wild Hunt", "set", "head", "", "wildhunt", {"minion_dmg": 0.12, "crit": 0.08}, "Wild Hunt: antlers, feathers and bone"],
	["g_hunt_amulet", "Heart of the Beast Pact", "set", "amulet", "", "wildhunt", {"minion_hp": 0.15, "damage": 0.08}, "Wild Hunt: an emerald rune on a claw"],
	["g_hunt_arml", "Claw of the Forest Guardian", "set", "arm_l", "", "wildhunt", {"damage": 0.1, "minion_as": 0.1}, "Wild Hunt: bronze animal fittings"],
	["g_hunt_torso", "Hide of the Ancient Hunter", "set", "torso", "", "wildhunt", {"armor": 0.12, "minion_hp": 0.1}, "Wild Hunt: layered dark leather"],
	["g_hunt_pants", "Trousers of the Untamed", "set", "pants", "", "wildhunt", {"move_speed": 0.1, "minion_ms": 0.1}, "Wild Hunt: brown and black leather"],
	["g_hunt_legs", "Greaves of the Wild Stalker", "set", "legs", "", "wildhunt", {"dash_dist": 0.1, "minion_ms": 0.1}, "Wild Hunt: clawed greaves"],
	["g_hunt_armr", "Falconer of the Wild Hunt", "set", "arm_r", "", "wildhunt", {"attack_speed": 0.12, "crit": 0.06}, "Wild Hunt: something large has sat on it"],
	["g_hunt_ring", "Whistle Ring of the Pack", "set", "ring", "", "wildhunt", {"damage": 0.08, "crit_dmg": 0.25}, "Wild Hunt: only four of them can hear it"],
	["g_storm_head", "Crown of the Endless Storm", "legendary", "head", "", "", {"crit": 0.12, "special_dmg": 0.1}, "Silver with blue runes"],
	["g_storm_armr", "Quiver of Infinite Arrows", "set", "arm_r", "", "tempest", {"attack_speed": 0.15, "proj_speed": 0.1}, "A quiver that never empties"],
	["g_storm_ring", "Ring of a Thousand Winds", "set", "ring", "", "tempest", {"special_dmg": 0.15}, "Violet wind in a band"],
	["g_storm_torso", "Cloak of the Tempest", "legendary", "torso", "", "", {"armor": 0.12, "move_speed": 0.1}, "Dark metal and lightning"],
	["g_storm_legs", "Boots of the Wind Reaper", "legendary", "legs", "", "", {"move_speed": 0.15, "dash_dist": 0.1}, "Winged boots"],
	["g_storm_weapon", "Bow of Absolute Chaos", "legendary", "weapon", "bow", "", {"damage": 0.2, "special_dmg": 0.1}, "A mechanical enchanted bow"],
	["g_storm_arml", "Bracer of the Drawn Breath", "legendary", "arm_l", "", "", {"attack_speed": 0.12, "damage": 0.08}, "The wind waits until he lets go"],
	["g_storm_pants", "Sash of the Falling Barometer", "legendary", "pants", "", "", {"max_health": 0.1, "power_gain": 0.12}, "It tightens before the storm"],
	# --- twelve more, after the class sets of the great action RPGs (GAME_DESIGN.md "Fast hands"); LegendData.SETS says what they do
	["g_waste_head", "Skull of the Red Waste", "legendary", "head", "", "", {"crit": 0.08, "skill_dmg": 0.12}, "A helm that was someone's head"],
	["g_waste_shoulders", "Spines of the Red Waste", "legendary", "shoulders", "", "", {"skill_dmg": 0.15, "special_cd": 0.06}, "The wind there takes the skin first"],
	["g_waste_torso", "Hide of the Red Waste", "legendary", "torso", "", "", {"armor": 0.05, "max_health": 0.12}, "Sewn from what the storms left"],
	["g_waste_arml", "Grip of the Red Waste", "legendary", "arm_l", "", "", {"attack_speed": 0.12, "damage": 0.08}, "It does not open again"],
	["g_waste_legs", "Tread of the Red Waste", "legendary", "legs", "", "", {"move_speed": 0.1, "dash_dist": 0.1}, "Always turning, never arriving"],
	["g_waste_weapon", "The Endless Harvest", "legendary", "weapon", "sword", "", {"damage": 0.2, "skill_dmg": 0.1}, "It has forgotten how to stop"],
	["g_waste_pants", "Wrappings of the Red Waste", "legendary", "pants", "", "", {"max_health": 0.1, "power_gain": 0.12}, "A strip for every well that was dry"],
	["g_waste_ring", "The Last Grain", "legendary", "ring", "", "", {"damage": 0.08, "crit_dmg": 0.25}, "All that was left of a city"],
	["g_bell_head", "Mitre of the Falling Bell", "set", "head", "", "bell", {"crit": 0.08, "skill_dmg": 0.12}, "Falling Bell: the bell-ringers were deaf, and glad of it"],
	["g_bell_shoulders", "Yoke of the Falling Bell", "set", "shoulders", "", "bell", {"skill_dmg": 0.15, "special_cd": 0.06}, "Falling Bell: they carried it down the mountain"],
	["g_bell_torso", "Vestment of the Falling Bell", "set", "torso", "", "bell", {"armor": 0.05, "max_health": 0.12}, "Falling Bell: bronze poured over prayer"],
	["g_bell_armr", "Hand of the Ringer", "set", "arm_r", "", "bell", {"attack_speed": 0.12, "crit": 0.06}, "Falling Bell: the rope burned to the bone"],
	["g_bell_pants", "Cord of the Falling Bell", "set", "pants", "", "bell", {"max_health": 0.1, "power_gain": 0.12}, "Falling Bell: pull, and the sky answers"],
	["g_bell_weapon", "Clapper of the Last Hour", "set", "weapon", "hammer", "bell", {"damage": 0.2, "skill_dmg": 0.1}, "Falling Bell: it struck once, and a city knelt"],
	["g_bell_legs", "Tread of the Falling Bell", "set", "legs", "", "bell", {"move_speed": 0.1, "dash_dist": 0.1}, "Falling Bell: every step is a note too low to hear"],
	["g_bell_amulet", "Tongue of the Small Bell", "set", "amulet", "", "bell", {"damage": 0.1, "crit": 0.06}, "Falling Bell: it rings a moment before the great one"],
	["g_eye_head", "Lens of the Iron Eye", "set", "head", "", "eye", {"crit": 0.08, "skill_dmg": 0.12}, "Iron Eye: it sees you turn the page"],
	["g_eye_shoulders", "Turrets of the Iron Eye", "set", "shoulders", "", "eye", {"skill_dmg": 0.15, "special_cd": 0.06}, "Iron Eye: they swivel while he sleeps"],
	["g_eye_arml", "Winch of the Iron Eye", "set", "arm_l", "", "eye", {"attack_speed": 0.12, "damage": 0.08}, "Iron Eye: seven turns to wake it"],
	["g_eye_torso", "Harness of the Iron Eye", "set", "torso", "", "eye", {"armor": 0.05, "max_health": 0.12}, "Iron Eye: springs, oil and patience"],
	["g_eye_legs", "Stilts of the Iron Eye", "set", "legs", "", "eye", {"move_speed": 0.1, "dash_dist": 0.1}, "Iron Eye: a warden never sits"],
	["g_eye_weapon", "The Sleepless String", "set", "weapon", "bow", "eye", {"damage": 0.2, "skill_dmg": 0.1}, "Iron Eye: strung with a watchman's nerve"],
	["g_eye_pants", "Toolbelt of the Iron Eye", "set", "pants", "", "eye", {"max_health": 0.1, "power_gain": 0.12}, "Iron Eye: eleven tools and one he will not name"],
	["g_eye_ring", "Iris of the Iron Eye", "set", "ring", "", "eye", {"damage": 0.08, "crit_dmg": 0.25}, "Iron Eye: it narrows when you lie"],
	["g_knives_head", "Hood of the Knife in the Dark", "set", "head", "", "knives", {"crit": 0.08, "skill_dmg": 0.12}, "Knife in the Dark: nobody has described the face"],
	["g_knives_shoulders", "Sheaths of the Knife in the Dark", "set", "shoulders", "", "knives", {"skill_dmg": 0.15, "special_cd": 0.06}, "Knife in the Dark: eleven to a side"],
	["g_knives_torso", "Coat of a Hundred Knives", "set", "torso", "", "knives", {"armor": 0.05, "max_health": 0.12}, "Knife in the Dark: it does not rattle"],
	["g_knives_armr", "The Throwing Hand", "set", "arm_r", "", "knives", {"attack_speed": 0.12, "crit": 0.06}, "Knife in the Dark: the left one only waves"],
	["g_knives_legs", "Soles Without a Sound", "set", "legs", "", "knives", {"move_speed": 0.1, "dash_dist": 0.1}, "Knife in the Dark: cut from a cat that agreed"],
	["g_knives_weapon", "First Word and Last Word", "set", "weapon", "knife", "knives", {"damage": 0.2, "skill_dmg": 0.1}, "Knife in the Dark: there is seldom anything between"],
	["g_knives_pants", "Thigh Belts of the Knife in the Dark", "set", "pants", "", "knives", {"max_health": 0.1, "power_gain": 0.12}, "Knife in the Dark: count them; now there is one less"],
	["g_knives_arml", "The Waving Hand", "set", "arm_l", "", "knives", {"attack_speed": 0.12, "damage": 0.08}, "Knife in the Dark: you looked at it, and that was the plan"],
	["g_phoenix_head", "Crest of the Phoenix Ledger", "set", "head", "", "phoenix", {"crit": 0.08, "skill_dmg": 0.12}, "Phoenix Ledger: every death is written down"],
	["g_phoenix_shoulders", "Pinions of the Phoenix Ledger", "set", "shoulders", "", "phoenix", {"skill_dmg": 0.15, "special_cd": 0.06}, "Phoenix Ledger: still warm"],
	["g_phoenix_torso", "Breastplate of the Phoenix Ledger", "set", "torso", "", "phoenix", {"armor": 0.05, "max_health": 0.12}, "Phoenix Ledger: it beats once more than it should"],
	["g_phoenix_amulet", "The Ember Clause", "set", "amulet", "", "phoenix", {"damage": 0.1, "crit": 0.06}, "Phoenix Ledger: in the event of death, see below"],
	["g_phoenix_arml", "Quill of the Phoenix Ledger", "set", "arm_l", "", "phoenix", {"attack_speed": 0.12, "damage": 0.08}, "Phoenix Ledger: it signs in cinders"],
	["g_phoenix_legs", "Talons of the Phoenix Ledger", "set", "legs", "", "phoenix", {"move_speed": 0.1, "dash_dist": 0.1}, "Phoenix Ledger: they leave no prints, only scorch"],
	["g_phoenix_pants", "Tailfeathers of the Phoenix Ledger", "set", "pants", "", "phoenix", {"max_health": 0.1, "power_gain": 0.12}, "Phoenix Ledger: margin notes, in flame"],
	["g_phoenix_ring", "The Second Signature", "set", "ring", "", "phoenix", {"damage": 0.08, "crit_dmg": 0.25}, "Phoenix Ledger: the first one burned"],
	["g_verdict_head", "Hood of the Threefold Verdict", "set", "head", "", "verdict", {"crit": 0.08, "skill_dmg": 0.12}, "Threefold Verdict: three judges, one skull"],
	["g_verdict_shoulders", "Scales of the Threefold Verdict", "set", "shoulders", "", "verdict", {"skill_dmg": 0.15, "special_cd": 0.06}, "Threefold Verdict: they never balance"],
	["g_verdict_amulet", "Seal of the Threefold Verdict", "set", "amulet", "", "verdict", {"damage": 0.1, "crit": 0.06}, "Threefold Verdict: broken three ways"],
	["g_verdict_ring", "Ring of the Threefold Verdict", "set", "ring", "", "verdict", {"damage": 0.08, "crit_dmg": 0.25}, "Threefold Verdict: turn it, and the sentence changes"],
	["g_verdict_torso", "Robe of the Threefold Verdict", "set", "torso", "", "verdict", {"armor": 0.05, "max_health": 0.12}, "Threefold Verdict: each fold another law"],
	["g_verdict_weapon", "The Third Witness", "set", "weapon", "staff", "verdict", {"damage": 0.2, "skill_dmg": 0.1}, "Threefold Verdict: two spoke; this one shot"],
	["g_verdict_pants", "Girdle of the Threefold Verdict", "set", "pants", "", "verdict", {"max_health": 0.1, "power_gain": 0.12}, "Threefold Verdict: it tightens with every lie"],
	["g_verdict_legs", "Paces of the Threefold Verdict", "set", "legs", "", "verdict", {"move_speed": 0.1, "dash_dist": 0.1}, "Threefold Verdict: from the bench to the block"],
	["g_star_head", "Halo of the Unshackled Star", "legendary", "head", "", "", {"crit": 0.08, "skill_dmg": 0.12}, "Do not look at it for long"],
	["g_star_shoulders", "Broken Links of the Star", "set", "shoulders", "", "star", {"skill_dmg": 0.15, "special_cd": 0.06}, "What held it is ornament now"],
	["g_star_torso", "Heart of the Unshackled Star", "legendary", "torso", "", "", {"armor": 0.05, "max_health": 0.12}, "It burned through three owners"],
	["g_star_pants", "Belt of the Unshackled Star", "legendary", "pants", "", "", {"max_health": 0.1, "power_gain": 0.12}, "Seven small suns on a string"],
	["g_star_legs", "Steps of the Unshackled Star", "legendary", "legs", "", "", {"move_speed": 0.1, "dash_dist": 0.1}, "The floor remembers each one"],
	["g_star_weapon", "Dawn, in One Stone", "legendary", "weapon", "orb", "", {"damage": 0.2, "skill_dmg": 0.1}, "The night is a target"],
	["g_star_amulet", "The Seventh Shackle", "set", "amulet", "", "star", {"damage": 0.1, "crit": 0.06}, "The one that held longest"],
	["g_star_ring", "Orbit of the Unshackled Star", "legendary", "ring", "", "", {"damage": 0.08, "crit_dmg": 0.25}, "Something very small still circles it"],
	["g_storms_head", "Circlet of the Monkey King", "set", "head", "", "storms", {"crit": 0.08, "skill_dmg": 0.12}, "Monkey King: two pheasant feathers and no respect"],
	["g_storms_shoulders", "Cloud Collar of the Monkey King", "set", "shoulders", "", "storms", {"skill_dmg": 0.15, "special_cd": 0.06}, "Monkey King: a somersault is a hundred thousand miles"],
	["g_storms_torso", "Golden Mail of the Monkey King", "set", "torso", "", "storms", {"armor": 0.05, "max_health": 0.12}, "Monkey King: borrowed from a dragon, never returned"],
	["g_storms_legs", "Cloud-Walking Boots of the Monkey King", "set", "legs", "", "storms", {"move_speed": 0.1, "dash_dist": 0.1}, "Monkey King: lotus root and silk"],
	["g_storms_arml", "Gauntlet of the Seventy-Two Changes", "set", "arm_l", "", "storms", {"attack_speed": 0.12, "damage": 0.08}, "Monkey King: every hair of it is somebody"],
	["g_storms_weapon", "The Thief and the Peach", "set", "weapon", "daggers", "storms", {"damage": 0.2, "skill_dmg": 0.1}, "Monkey King: one steals, one eats"],
	["g_storms_pants", "Tiger Skirt of the Monkey King", "set", "pants", "", "storms", {"max_health": 0.1, "power_gain": 0.12}, "Monkey King: the tiger started it"],
	["g_storms_amulet", "Peach Stone of the Monkey King", "set", "amulet", "", "storms", {"damage": 0.1, "crit": 0.06}, "Monkey King: he ate nine thousand years and kept the stone"],
	["g_faces_head", "Cowl of the First Master", "set", "head", "", "faces", {"crit": 0.08, "skill_dmg": 0.12}, "Old Masters: he spoke once, and it was enough"],
	["g_faces_shoulders", "Beads of the Second Master", "set", "shoulders", "", "faces", {"skill_dmg": 0.15, "special_cd": 0.06}, "Old Masters: a hundred and eight, each a mistake"],
	["g_faces_torso", "Robe of the Third Master", "set", "torso", "", "faces", {"armor": 0.05, "max_health": 0.12}, "Old Masters: patched until nothing of the first cloth was left"],
	["g_faces_pants", "Sash of the Fourth Master", "set", "pants", "", "faces", {"max_health": 0.1, "power_gain": 0.12}, "Old Masters: untied only once"],
	["g_faces_ring", "Ring of the Fifth Master", "set", "ring", "", "faces", {"damage": 0.08, "crit_dmg": 0.25}, "Old Masters: he is still looking for it"],
	["g_faces_weapon", "The Question and the Answer", "set", "weapon", "daggers", "faces", {"damage": 0.2, "skill_dmg": 0.1}, "Old Masters: they were never asked in that order"],
	["g_faces_arml", "Open Hand of the Sixth Master", "set", "arm_l", "", "faces", {"attack_speed": 0.12, "damage": 0.08}, "Old Masters: it has never been a fist"],
	["g_faces_amulet", "Breath of the Seventh Master", "set", "amulet", "", "faces", {"damage": 0.1, "crit": 0.06}, "Old Masters: he left it here when he went"],
	["g_names_head", "Blindfold of the Explosive Strike", "set", "head", "", "names", {"crit": 0.08, "skill_dmg": 0.12}, "Explosive Strike: he counts them by their breath"],
	["g_names_shoulders", "Fuses of the Explosive Strike", "set", "shoulders", "", "names", {"skill_dmg": 0.15, "special_cd": 0.06}, "Explosive Strike: do not stand behind him either"],
	["g_names_arml", "Left Hand, the Spark", "set", "arm_l", "", "names", {"attack_speed": 0.12, "damage": 0.08}, "Explosive Strike: it only touches you"],
	["g_names_armr", "Right Hand, the Flame", "set", "arm_r", "", "names", {"attack_speed": 0.12, "crit": 0.06}, "Explosive Strike: it lets go"],
	["g_names_pants", "Powder Belt of the Explosive Strike", "set", "pants", "", "names", {"max_health": 0.1, "power_gain": 0.12}, "Explosive Strike: seven pouches, seven sides"],
	["g_names_weapon", "Now and Then", "set", "weapon", "daggers", "names", {"damage": 0.2, "skill_dmg": 0.1}, "Explosive Strike: now the touch, then the thunder"],
	["g_names_torso", "Keg of the Explosive Strike", "set", "torso", "", "names", {"armor": 0.05, "max_health": 0.12}, "Explosive Strike: do not knock"],
	["g_names_legs", "Embers of the Explosive Strike", "set", "legs", "", "names", {"move_speed": 0.1, "dash_dist": 0.1}, "Explosive Strike: he runs because of what is behind him"],
	["g_jade_head", "Skull of the Mountain Bear", "set", "head", "", "jade", {"crit": 0.08, "skill_dmg": 0.12}, "Mountain Bear: the jaws still close by themselves"],
	["g_jade_shoulders", "Shoulders of the Mountain Bear", "set", "shoulders", "", "jade", {"skill_dmg": 0.15, "special_cd": 0.06}, "Mountain Bear: he carried a valley on them"],
	["g_jade_torso", "Hide of the Mountain Bear", "set", "torso", "", "jade", {"armor": 0.05, "max_health": 0.12}, "Mountain Bear: old arrows are still in it"],
	["g_jade_amulet", "Heart of the Mountain Bear", "set", "amulet", "", "jade", {"damage": 0.1, "crit": 0.06}, "Mountain Bear: it beats once every winter"],
	["g_jade_legs", "Treads of the Mountain Bear", "set", "legs", "", "jade", {"move_speed": 0.1, "dash_dist": 0.1}, "Mountain Bear: the ground remembers each step"],
	["g_jade_weapon", "Claws of the Mountain Bear", "set", "weapon", "claws", "jade", {"damage": 0.2, "skill_dmg": 0.1}, "Mountain Bear: he sharpened them on cliffs"],
	["g_jade_arml", "Paw of the Mountain Bear", "set", "arm_l", "", "jade", {"attack_speed": 0.12, "damage": 0.08}, "Mountain Bear: this was the gentle one"],
	["g_jade_pants", "Girdle of the Mountain Bear", "set", "pants", "", "jade", {"max_health": 0.1, "power_gain": 0.12}, "Mountain Bear: three men cannot lift it"],
	["g_brood_head", "Eyes of the Loom Mother", "legendary", "head", "", "", {"crit": 0.08, "skill_dmg": 0.12}, "Eight, and none blink"],
	["g_brood_shoulders", "Mantle of the Loom Mother", "legendary", "shoulders", "", "", {"skill_dmg": 0.15, "special_cd": 0.06}, "They fold when he sleeps"],
	["g_brood_torso", "Cocoon of the Loom Mother", "legendary", "torso", "", "", {"armor": 0.05, "max_health": 0.12}, "Something still moves in it"],
	["g_brood_arml", "Spinneret of the Loom Mother", "legendary", "arm_l", "", "", {"attack_speed": 0.12, "damage": 0.08}, "Thread finer than guilt"],
	["g_brood_pants", "Egg Sac of the Loom Mother", "legendary", "pants", "", "", {"max_health": 0.1, "power_gain": 0.12}, "Do not shake it"],
	["g_brood_weapon", "Fangs of the Loom Mother", "legendary", "weapon", "claws", "", {"damage": 0.2, "skill_dmg": 0.1}, "She is only sleeping"],
	["g_brood_legs", "Threadwalkers of the Loom Mother", "legendary", "legs", "", "", {"move_speed": 0.1, "dash_dist": 0.1}, "They stick only when she wants"],
	["g_brood_ring", "Wedding Band of the Loom Mother", "legendary", "ring", "", "", {"damage": 0.08, "crit_dmg": 0.25}, "She has been widowed nine times"],
	["g_moon_head", "Jaws of the Howling Moon", "set", "head", "", "moon", {"crit": 0.08, "skill_dmg": 0.12}, "Howling Moon: worn over the face, then under it"],
	["g_moon_shoulders", "Pelt of the Howling Moon", "set", "shoulders", "", "moon", {"skill_dmg": 0.15, "special_cd": 0.06}, "Howling Moon: it bristles before he does"],
	["g_moon_torso", "Ribs of the Howling Moon", "set", "torso", "", "moon", {"armor": 0.05, "max_health": 0.12}, "Howling Moon: there is more in here than a man"],
	["g_moon_arml", "Paw of the Howling Moon", "set", "arm_l", "", "moon", {"attack_speed": 0.12, "damage": 0.08}, "Howling Moon: the nails grow back"],
	["g_moon_legs", "Hocks of the Howling Moon", "set", "legs", "", "moon", {"move_speed": 0.1, "dash_dist": 0.1}, "Howling Moon: bent the wrong way, and faster"],
	["g_moon_weapon", "Claws of the Howling Moon", "set", "weapon", "claws", "moon", {"damage": 0.2, "skill_dmg": 0.1}, "Howling Moon: silver would be a kindness"],
	["g_moon_pants", "Tail of the Howling Moon", "set", "pants", "", "moon", {"max_health": 0.1, "power_gain": 0.12}, "Howling Moon: it was not there this morning"],
	["g_moon_amulet", "The Thirteenth Moon", "set", "amulet", "", "moon", {"damage": 0.1, "crit": 0.06}, "Howling Moon: the year has twelve; he has this"],
	# --- pairs: two pieces any hero can find, worth wearing together
	["c_huginn", "Band of Huginn", "set", "ring", "", "thought", {"crit": 0.03}, "Norse: Thought, the raven who flies out each dawn"],
	["c_muninn", "Band of Muninn", "set", "ring", "", "thought", {"special_cd": 0.05}, "Norse: Memory, the raven Odin fears for most"],
	["c_sol", "Amulet of Sol", "set", "amulet", "", "sunmoon", {"max_health": 0.04}, "Norse: the sun, driving her chariot ahead of the wolf"],
	["c_mani", "Ring of Mani", "set", "ring", "", "sunmoon", {"armor": 0.03}, "Norse: the moon, her brother, chased by the other wolf"],
	["c_castor", "Bracer of Castor", "set", "arm", "", "twins", {"damage": 0.04}, "Greek: the mortal twin, tamer of horses"],
	["c_pollux", "Bracer of Pollux", "set", "arm", "", "twins", {"attack_speed": 0.04}, "Greek: the immortal twin, who shared his godhood"],
	# --- pairs: two pieces that are only strong together (LegendData.PAIRS says what they do)
	["c_pilgrim", "Knot of the Last Pilgrim", "set", "amulet", "", "road", {"damage": 0.05}, "Tied by one who has not yet arrived"],
	["c_needle", "The Needle That Points Home", "set", "ring", "", "road", {"crit": 0.05}, "It has never once pointed north"],
	["c_feast", "Feast", "set", "ring", "", "feast", {"damage": 0.06}, "Greek: Erysichthon ate until only he was left"],
	["c_famine", "Famine", "set", "ring", "", "feast", {"skill_dmg": 0.08}, "Greek: the guest he let in"],
	["c_briareus", "Grip of Briareus", "set", "arm_l", "", "hands", {"crit": 0.04}, "Greek: fifty of the hundred hands"],
	["c_kottos", "Fist of Kottos", "set", "arm_r", "", "hands", {"damage": 0.08}, "Greek: the other fifty"],
	["c_drowned_mail", "Mail of the Drowned King", "set", "torso", "", "drowned", {"armor": 0.08}, "Breton: the sea took Ys, and he wore it"],
	["c_drowned_belt", "Belt of the Sunken Gate", "set", "pants", "", "drowned", {"max_health": 0.08}, "Breton: his daughter stole the key from it"],
	["c_courser_shoes", "Shoes of the Eight-Legged Horse", "set", "legs", "", "courser", {"dash_dist": 0.1}, "Norse: shod for the road to Hel"],
	["c_courser_ring", "Bridle Ring of Sleipnir", "set", "ring", "", "courser", {"crit": 0.05}, "Norse: nobody else ever held it"],
	["c_koschei_ribs", "Ribs of Koschei", "set", "torso", "", "koschei", {"armor": 0.06}, "Slavic: his death is not in here"],
	["c_koschei_egg", "The Needle in the Egg", "set", "amulet", "", "koschei", {"max_health": 0.08}, "Slavic: his death is in here"],
	["c_graeae_eye", "Eye of the Grey Sisters", "set", "amulet", "", "graeae", {"crit": 0.06}, "Greek: one eye between three"],
	["c_graeae_hand", "Hand That Passes the Eye", "set", "arm", "", "graeae", {"damage": 0.06}, "Greek: whoever holds it sees"],
	["c_sword_tyrfing", "Tyrfing", "set", "weapon", "sword", "bargain", {"damage": 0.12}, "Norse: it must kill whenever it is drawn"],
	["c_sword_hervor", "Ring of Hervor", "set", "ring", "", "bargain", {"crit": 0.05}, "Norse: she asked the dead for the sword"],
	["c_spear_nuhoko", "Ame-no-Nuhoko", "set", "weapon", "trident", "bridge", {"damage": 0.12}, "Shinto: its dripping brine became the first island"],
	["c_spear_izanami", "Ring of Izanami", "set", "ring", "", "bridge", {"crit": 0.05}, "Shinto: she who invites, and does not let go"],
	["c_hammer_kozuchi", "Uchide no Kozuchi", "set", "weapon", "hammer", "mallet", {"damage": 0.12}, "Japanese: strike once for each wish"],
	["c_hammer_issun", "Issun's Needle Ring", "set", "ring", "", "mallet", {"crit": 0.05}, "Japanese: the sword of a boy one inch tall"],
	["c_bow_kodanda", "Kodanda", "set", "weapon", "bow", "exile", {"damage": 0.12}, "Hindu: the bow Rama carried into the forest"],
	["c_bow_sita", "Rama's Token", "set", "ring", "", "exile", {"crit": 0.05}, "Hindu: the ring that told Sita he was coming"],
	["c_gun_nezha", "Fire Lance of Nezha", "set", "weapon", "staff", "lotus", {"damage": 0.12}, "Chinese: carried by a prince reborn from a lotus"],
	["c_gun_universe", "The Universe Ring", "set", "ring", "", "lotus", {"skill_dmg": 0.08}, "Chinese: it struck down a dragon's son"],
	["c_daggers_apep", "Fangs of Apep", "set", "weapon", "daggers", "serpent", {"damage": 0.12}, "Egyptian: every night it tries to eat the sun"],
	["c_daggers_mehen", "Coil of Mehen", "set", "ring", "", "serpent", {"crit": 0.05}, "Egyptian: the snake that guards it instead"],
	["c_claws_sekhmet", "Claws of Sekhmet", "set", "weapon", "claws", "lioness", {"damage": 0.12}, "Egyptian: the eye of Ra, sent to punish"],
	["c_claws_beer", "Ring of Red Beer", "set", "ring", "", "lioness", {"max_health": 0.08}, "Egyptian: the only thing that ever stopped her"],
]

## set id -> name, 2-piece and 4-piece bonuses, the spirit the full set summons and its colour.
## Sets: (2) a stat, (4) a power of their own, (6) a huge one. Pairs have only a (2). spirit: named on the card when a tier summons one.
const SETS: Dictionary = {
	# pairs: one bonus, at two. cls: whose it is ("" everyone's)
	"thought": {"name": "Thought and Memory", "cls": "", "two": {"pair_thought": 0.9, "cost_red": 0.2}, "four": {}, "six": {}, "color": Color(0.6, 0.7, 1.0)},
	"sunmoon": {"name": "Sun and Moon", "cls": "", "two": {"pair_sunmoon": 1.0, "cost_red": 0.2}, "four": {}, "six": {}, "color": Color(1.0, 0.9, 0.55)},
	"twins": {"name": "The Dioscuri", "cls": "", "two": {"pair_twins": 0.4, "cost_red": 0.2}, "four": {}, "six": {}, "color": Color(0.85, 0.85, 1.0)},
	"road": {"name": "The Long Road", "cls": "", "two": {}, "four": {}, "six": {}, "color": Color(0.9, 0.75, 0.45)},
	"feast": {"name": "Feast and Famine", "cls": "", "two": {}, "four": {}, "six": {}, "color": Color(0.95, 0.4, 0.25)},
	"hands": {"name": "The Hundred Hands", "cls": "", "two": {}, "four": {}, "six": {}, "color": Color(0.85, 0.7, 0.5)},
	"drowned": {"name": "The Drowned King", "cls": "", "two": {}, "four": {}, "six": {}, "color": Color(0.3, 0.75, 0.8)},
	"courser": {"name": "The Wild Courser", "cls": "", "two": {}, "four": {}, "six": {}, "color": Color(0.7, 0.8, 1.0)},
	"koschei": {"name": "Koschei's Bargain", "cls": "", "two": {}, "four": {}, "six": {}, "color": Color(0.6, 0.95, 0.6)},
	"graeae": {"name": "The Grey Sisters", "cls": "", "two": {}, "four": {}, "six": {}, "color": Color(0.75, 0.75, 0.8)},
	"bargain": {"name": "The Cursed Bargain", "cls": "knight", "two": {}, "four": {}, "six": {}, "color": Color(1.0, 0.25, 0.2)},
	"bridge": {"name": "The Floating Bridge", "cls": "druid", "two": {}, "four": {}, "six": {}, "color": Color(0.55, 0.85, 1.0)},
	"mallet": {"name": "The Wishing Mallet", "cls": "knight", "two": {}, "four": {}, "six": {}, "color": Color(1.0, 0.85, 0.4)},
	"exile": {"name": "Fourteen Years of Exile", "cls": "hunter", "two": {}, "four": {}, "six": {}, "color": Color(0.45, 0.8, 0.45)},
	"lotus": {"name": "The Lotus Prince", "cls": "mage", "two": {}, "four": {}, "six": {}, "color": Color(1.0, 0.5, 0.35)},
	"serpent": {"name": "The Serpent and the Sun", "cls": "monk", "two": {}, "four": {}, "six": {}, "color": Color(0.6, 0.9, 0.3)},
	"tempest": {"name": "Tempest of a Thousand Arrows", "cls": "hunter", "two": {}, "four": {}, "six": {}, "color": Color(0.5, 0.6, 1.0)},
	"star": {"name": "The Unshackled Star", "cls": "mage", "two": {}, "four": {}, "six": {}, "color": Color(0.95, 0.85, 1.0)},
	"cyber": {"name": "Cyber Samurai: Storm of the Shattered Blade", "cls": "monk", "two": {}, "four": {}, "six": {}, "color": Color(0.3, 0.75, 1.0)},
	"lioness": {"name": "The Lioness", "cls": "druid", "two": {}, "four": {}, "six": {}, "color": Color(1.0, 0.6, 0.25)},
	# the great sets: a little of everything, and what LegendData.SETS says
	"holy": {"name": "Holy Corpse: Saint of the Dead", "cls": "knight", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Consecrated", "The Ground Remembers", "Holy Corpse Reborn"], "color": Color(1.0, 0.82, 0.35)},
	"dragon": {"name": "Dragon Sovereign: King of the Jungle", "cls": "druid", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Storm and Stone", "Scales", "Primal Dragon Ascension"], "color": Color(1.0, 0.45, 0.12)},
	"demon": {"name": "Demon Sovereign: Master of the Forsaken", "cls": "mage", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Its True Name", "Its Great Power", "Two Bodies, One Will"], "color": Color(0.7, 0.3, 1.0)},
	"metal": {"name": "Symphony of Destruction: The Metalhead", "cls": "knight", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Opening Act", "Wall of Sound", "Symphony of Destruction"], "color": Color(0.85, 0.3, 0.9)},
	"wildhunt": {"name": "Pact of the Wild Hunt", "cls": "hunter", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["First Bond", "Unbreakable Pack", "Alpha of the Wild Hunt"], "color": Color(0.35, 0.9, 0.45)},
	"bell": {"name": "Choir of the Falling Bell", "cls": "knight", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["First Toll", "Under the Bell", "The Last Hour"], "color": Color(1.0, 0.85, 0.45)},
	"eye": {"name": "Wardens of the Iron Eye", "cls": "hunter", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["One Eye Open", "Those Who Watch", "Nothing Goes Unseen"], "color": Color(0.55, 0.75, 0.9)},
	"knives": {"name": "The Knife in the Dark", "cls": "hunter", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Lights Out", "Up Close", "A Thousand Cuts"], "color": Color(0.62, 0.45, 0.85)},
	"phoenix": {"name": "The Phoenix Ledger", "cls": "mage", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The Burning Blade", "Interest", "Paid in Fire"], "color": Color(1.0, 0.5, 0.1)},
	"verdict": {"name": "The Threefold Verdict", "cls": "mage", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Fire, Ice, Thunder", "The Fourth Voice", "All of Them Agree"], "color": Color(0.8, 0.6, 1.0)},
	"storms": {"name": "Monkey King's Grace", "cls": "monk", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Mischief", "Havoc in Heaven", "Equal of the Sky"], "color": Color(1.0, 0.78, 0.25)},
	"faces": {"name": "Circle of the Old Masters", "cls": "monk", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The Second Comes", "The Third Sits Down", "All Five"], "color": Color(0.9, 0.75, 0.3)},
	"names": {"name": "Explosive Strike", "cls": "monk", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The Spark", "The Fuse", "The Powder"], "color": Color(1.0, 0.42, 0.15)},
	"jade": {"name": "Weight of the Mountain Bear", "cls": "druid", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Heavy Paws", "Hide Like Rock", "The Mountain Falls"], "color": Color(0.95, 0.65, 0.3)},
	"moon": {"name": "Skin of the Howling Moon", "cls": "druid", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The Scent of Blood", "Quicker Than Harm", "The Moon Is Up"], "color": Color(0.7, 0.8, 1.0)},
}

## Shards for an item broken down (ItemData.shards: more for its level, far more for an ancient or a primal one).
const SALVAGE := 20

## How many pieces make a set whole: 6, or 2 for a small one.
static func set_size(set_id: String) -> int:
	return 6 if not (SETS[set_id].six as Dictionary).is_empty() else 2

## All pieces of it. A great set has eight, each for another place, and any six make it whole: whichever two places a small set needs, they can be spared.
static func pieces(set_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in all(): if all()[id].set == set_id: out.append(id as String)
	return out


static var _cache: Dictionary = {}

static func all() -> Dictionary:
	if _cache.is_empty():
		for row in LIST:
			var r: Array = row
			_cache[r[0]] = {"id": r[0], "name": r[1], "rarity": r[2], "kind": r[3], "weapon": r[4], "set": r[5], "mods": r[6], "myth": r[7]}
	return _cache

static func get_def(id: String) -> Dictionary:
	return all().get(id, {}) as Dictionary

## Whose it is: a class, or "" for everyone's.
static func class_of(id: String) -> String:
	var d := get_def(id)
	if d.is_empty(): return ""
	if d.set != "": return SETS[d.set].cls
	return LegendData.MADE_FOR.get(id, ClassData.ARMS.get(d.weapon, ""))

## What can fall for a class of what has a name: what is everyone's, and its own.
static var _pools: Dictionary = {}
static func pool(cls: String) -> Array[String]:
	if not _pools.has(cls):
		var out: Array[String] = []
		for id in all():
			if class_of(id as String) in ["", cls]: out.append(id as String)
		_pools[cls] = out
	return _pools[cls]

static func slots_for(kind: String) -> Array[String]:
	var out: Array[String] = []
	for s in SLOTS:
		if SLOT_KIND[s] == kind or s == kind:   # "arm_l" pins a piece to the left arm
			out.append(s)
	return out

## A stat's name alone, without a number.
const SHORT: Dictionary = {"lifesteal": "life from damage dealt", "burn": "burn damage", "armor": "less damage taken", "cost_red": "cheaper spells", "thunder": "lightning on hit", "echo": "a second strike",
	"nova": "foes that burst", "special_cd": "spell cooldowns", "dash_cd": "dash cooldown", "potion_cd": "potion cooldown"}
static func stat_name(st: String) -> String:
	return SHORT[st] if SHORT.has(st) else (GemData.STAT_TEXT[st] as String).replace("%s%% ", "").replace("Power", ClassData.fuel.name as String)

static func describe(mods: Dictionary) -> String:
	var parts: Array[String] = []
	for k in mods:
		if EFFECT_TEXT.has(k):
			var v: float = mods[k]
			parts.append((EFFECT_TEXT[k] as String) % (int(round(v * 100.0)) if k in ["thunder", "echo"] else int(v)))
		elif SPECIAL_TEXT.has(k):
			var sv: float = mods[k]
			var txt: String = SPECIAL_TEXT[k]
			parts.append(txt % (int(round(sv * 100.0)) if txt.contains("%d%%") else int(sv)))   # "%d%%" texts are percents, the rest counts
		elif k == "past_crit_dmg":
			continue
		elif SET_STAT_TEXT.has(k):
			var st: String = SET_STAT_TEXT[k]
			parts.append(st % int(mods[k]) if k == "dash_charges" else (st if not st.contains("%") else st % int(round(float(mods[k]) * 100.0))))
		else:
			parts.append(GemData.describe({k: mods[k]}))
	return ", ".join(parts)

## Stats of the set bonuses earned by these equipped relics ({slot: id}).
static func set_mods(equipped: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for sid in SETS:
		var n := set_count(equipped, sid)
		for tier in [["two", 2], ["four", 4], ["six", 6]]:
			if n >= (tier[1] as int):
				var m: Dictionary = SETS[sid][tier[0]]
				for k in m:
					out[k] = (out.get(k, 0.0) as float) + (m[k] as float)
	return out

## While a great set is whole, he deals so much more for each thing he wears, by its rank: with ancient and primal ones a set grows as the Dream of Morpheus does.
const RISE: Array[float] = [0.0, 0.09, 0.325]

## What that is worth with these things on ({slot: id}; of: the copies; altar: the powers with him).
static func rise(on: Dictionary, of: Dictionary, altar: Array) -> float:
	var all := with_joker(on, altar)
	if not SETS.keys().any(func(sid: String) -> bool: return set_size(sid) > 2 and set_count(all, sid) >= set_size(sid)): return 0.0
	return on.keys().reduce(func(a: float, sl: String) -> float: return a + RISE[ItemData.rank_of(of.get(sl, 0))], 0.0)

## What he wears, and with it the Ring of Proteus if its power comes from the altar: it is counted among the pieces of a set.
static func with_joker(on: Dictionary, altar: Array) -> Dictionary:
	return on.merged({"cube": JOKER}) if altar.has(JOKER) and not on.values().has(JOKER) else on

## Worn, it is one more piece of every great set of which he wears at least one, but makes only one of them whole. Not of a pair: one half would be the whole.
const JOKER := "r_proteus"

## How many pieces of each set are worn: {set: pieces}. Who wants to know it of every set asks this once: the hero's looks do so with every picture.
static func counts(equipped: Dictionary) -> Dictionary:
	var k := equipped.hash()
	if not _counted.has(k):
		if _counted.size() > 200: _counted.clear()
		_counted[k] = _count(equipped)
		(_counted[k] as Dictionary).make_read_only()
	return _counted[k]
static var _counted: Dictionary = {}

static func _count(equipped: Dictionary) -> Dictionary:
	var by: Dictionary = {}
	for id in equipped.values():
		var sid: String = get_def(id as String).get("set", "")
		if sid != "": by[sid] = (by.get(sid, 0) as int) + 1
	var more := equipped.values().has(JOKER)
	var most := ""      # of two great sets that would both be whole with it, only the one he wears most of is
	if more: for sid in SETS: if by.has(sid) and set_size(sid) > 2 and (most == "" or by[sid] > by[most]): most = sid
	for sid in by:
		var great := set_size(sid) > 2
		by[sid] = mini((by[sid] as int) + int(more and great), set_size(sid) - int(more and great and sid != most))      # a seventh piece adds nothing but itself
	return by

static func set_count(equipped: Dictionary, set_id: String) -> int:
	return counts(equipped).get(set_id, 0) as int

## The form (0-7: art, name, aura) a weapon takes from the relic in its slot.
static func form_of(id: String) -> int:
	var d := get_def(id)
	if d.is_empty():
		return 0
	if d.set != "":
		return 6
	var mine := all().keys().filter(func(o: String) -> bool: return all()[o].kind == "weapon" and all()[o].weapon == d.weapon and all()[o].set == "" and class_of(o) == class_of(id))
	return clampi(mine.find(id), 0, 7)
