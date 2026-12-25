class_name RelicsData
extends RefCounted
## Relics from myth, found in the rifts. Eleven slots; a slot holds one relic, so a new one
## replaces the old. Rings and arms each have two slots sharing one pool. Every pool has 8 relics (2 per rarity); each
## weapon has its own pool of 8 (its epics and legendaries change how it fights) and one 4-piece set, whose pieces
## only drop while that weapon is carried. Stats are additive fractions like the Wager Tree's; the effect stats
## (thunder, echo, nova, ghost) are read by RelicEffects. Icons: tools/comfy/gen_icons.py, tools/icons_from_paint.py -> art/icons/relics/<id>.png.

const SLOTS: Array[String] = ["head", "amulet", "shoulders", "torso", "arm_l", "arm_r", "ring_1", "ring_2", "pants", "legs", "weapon"]
const SLOT_KIND: Dictionary = {"head": "head", "shoulders": "shoulders", "amulet": "amulet", "torso": "torso", "arm_l": "arm", "arm_r": "arm",
	"ring_1": "ring", "ring_2": "ring", "pants": "pants", "legs": "legs", "weapon": "weapon"}
const SLOT_NAME: Dictionary = {"head": "Head", "shoulders": "Shoulders", "amulet": "Amulet", "torso": "Torso", "arm_l": "Left Arm", "arm_r": "Right Arm",
	"ring_1": "Ring", "ring_2": "Ring", "pants": "Pants", "legs": "Legs", "weapon": "Weapon"}
const KIND_NAME: Dictionary = {"head": "Helm", "shoulders": "Pauldrons", "amulet": "Amulet", "torso": "Armor", "arm": "Bracers", "arm_l": "Left Arm", "arm_r": "Right Arm", "ring": "Ring", "pants": "Girdle", "legs": "Boots", "weapon": "Weapon"}
const RARITY_RANK: Dictionary = {"legendary": 0, "set": 1}   ## the only two there are
const RARITY_COLOR: Dictionary = {"legendary": Color(1.0, 0.55, 0.12), "set": Color(0.25, 0.95, 0.35)}
## The weapon relic's rarity sets the weapon's form (its art, name and aura).
## Effect stats every weapon honours (RelicEffects reacts to any landed hit).
const EFFECT_STATS: Array[String] = ["thunder", "echo", "nova", "ghost", "burn", "lifesteal", "crit", "damage", "max_health",
	"armor", "move_speed", "dash_cd", "attack_speed", "special_cd",
	# set-equipment stats (SetEffects, Player, WeaponController and Ally read them)
	"dmg_full", "dmg_marked", "dash_dist", "heal_recv", "dmg_burning", "dmg_poisoned", "status_dmg", "status_dur", "minion_dmg",
	"summon_dur", "minion_hp", "summon_cdr", "minion_as", "minion_ms", "rage_gain", "parry_win", "dash_charges", "shock_dmg",
	"meter_gain", "katana_slash", "wave_dmg", "area_dmg", "special_dmg", "proj_speed", "range", "skill_dmg", "power_gain", "potion_cd", "potion_heal", "crit_dmg", "cost_red", "free"]
## Each weapon's own three powers (its two epics and one legendary), set and pair powers; read by RelicEffects.
const SPECIAL_TEXT: Dictionary = {
	"sp_windcut": "combo finishers loose a wind blade that cuts through foes for %d%% damage",
	"sp_riposte": "after you are hit, your next hit within 3 s deals +%d%% damage",
	"sp_radiance": "crits fire a ray of light through every foe ahead for %d%% damage",
	"sp_barbs": "hits barb the foe: it bleeds %d a second for 3 s, stacking 3 times",
	"sp_reach": "hits with the spear's tip (the far end of your reach) deal +%d%% damage",
	"sp_gungnir": "every 4th hit hurls a spectral spear through the foes in its path for %d%% damage",
	"sp_quake": "combo finishers crack the ground: foes within 150 take %d%% damage and are thrown back",
	"sp_sunder": "hits sunder: the foe takes +%d%% damage from you for 4 s, stacking 5 times",
	"sp_storm": "W, E and R call down %d lightning bolts on the nearest foes",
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
	"pair_thought": "for 3 s after W, E or R, hits deal +%d%% damage; every hit takes a little off all cooldowns",
	"pair_sunmoon": "standing still, your hits deal +%d%% damage; moving, you heal 1%% of your health a second",
	"pair_twins": "%d%% chance a hit strikes twice",
}
## Card text of the set-equipment stats (whole percents, but dash_charges and katana_slash are counts).
const SET_STAT_TEXT: Dictionary = {"dmg_full": "+%d%% damage to unhurt foes", "dmg_marked": "+%d%% damage to marked or wounded foes",
	"dash_dist": "+%d%% dash distance", "heal_recv": "+%d%% healing received", "dmg_burning": "+%d%% damage to burning foes",
	"dmg_poisoned": "+%d%% damage to poisoned foes", "status_dmg": "+%d%% burn and poison damage", "status_dur": "+%d%% burn and poison duration",
	"minion_dmg": "+%d%% minion damage", "summon_dur": "+%d%% summon duration", "minion_hp": "+%d%% minion health",
	"summon_cdr": "-%d%% summon cooldown", "minion_as": "+%d%% minion attack speed", "minion_ms": "+%d%% minion speed",
	"rage_gain": "+%d%% Rage generation", "parry_win": "+%d%% parry window", "dash_charges": "+%d dash charge",
	"shock_dmg": "+%d%% electric damage", "meter_gain": "+%d%% energy generation", "katana_slash": "every 5th hit releases an electric slash",
	"wave_dmg": "+%d%% soundwave damage", "area_dmg": "+%d%% area damage", "special_dmg": "+%d%% damage of E and R", "proj_speed": "+%d%% projectile speed", "free": "nothing chills you or holds you",
	"might": "deal %d%% more damage", "guard": "take %d%% less damage", "past_crit": "past their usual limits"}
const EFFECT_TEXT: Dictionary = {"thunder": "%d%% chance on hit: lightning leaps to another foe", "echo": "%d%% chance on hit to strike again",
	"nova": "slain foes burst for %d damage", "ghost": "summons %d spirit to fight beside you"}

# [id, name, rarity, kind, weapon, set, mods, myth]
const LIST: Array = [
	# --- rings
	["r_tyr", "Band of Tyr", "legendary", "ring", "", "", {"damage": 0.088}, "Norse: sworn on the god who gave his hand"],
	["r_freyja", "Ring of Freyja", "legendary", "ring", "", "", {"max_health": 0.11}, "Norse: the lady of the Vanir"],
	["r_gyges", "Ring of Gyges", "legendary", "ring", "", "", {"dash_cd": 0.128}, "Greek: it hid its bearer from every eye"],
	["r_solomon", "Seal of Solomon", "legendary", "ring", "", "", {"crit": 0.08}, "Legend: the ring that bound demons"],
	["r_andvari", "Andvaranaut", "legendary", "ring", "", "", {"lifesteal": 0.025}, "Norse: the dwarf's cursed gold ring"],
	["r_polycrates", "Ring of Polycrates", "legendary", "ring", "", "", {"echo": 0.1}, "Greek: thrown to the sea, it came back"],
	["r_draupnir", "Draupnir", "legendary", "ring", "", "", {"damage": 0.1, "echo": 0.06}, "Norse: Odin's ring, dripping eight more each ninth night"],
	["r_nibelung", "Ring of the Nibelung", "legendary", "ring", "", "", {"crit": 0.08, "damage": 0.05}, "Germanic: forged from the Rhine gold"],
	["r_proteus", "Ring of Proteus", "legendary", "ring", "", "", {"damage": 0.06, "max_health": 0.06}, "Greek: the old man of the sea, who could be anything"],
	# --- amulets
	["a_khepri", "Scarab of Khepri", "legendary", "amulet", "", "", {"max_health": 0.132}, "Egyptian: the beetle that rolls the sun"],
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
	["l_perseus", "Boots of Perseus", "legendary", "legs", "", "", {"dash_cd": 0.128}, "Greek: lent by the nymphs"],
	["l_vidar", "Shoe of Vidar", "legendary", "legs", "", "", {"damage": 0.062, "dash_cd": 0.075}, "Norse: the shoe that tears the wolf's jaw"],
	["l_hermod", "Spurs of Hermod", "legendary", "legs", "", "", {"move_speed": 0.062, "armor": 0.022}, "Norse: rode to Hel and back"],
	["l_talaria", "Talaria", "legendary", "legs", "", "", {"move_speed": 0.09, "dash_cd": 0.1}, "Greek: the winged sandals of Hermes"],
	["l_achilles", "Greaves of Achilles", "legendary", "legs", "", "", {"armor": 0.036, "move_speed": 0.05}, "Greek: they guarded all but his heel"],

	# --- weapon relics: commons and rares sharpen the weapon; the epics and legendaries change how it fights
	["w_sword_hrunting", "Hrunting's Edge", "legendary", "weapon", "sword", "", {"damage": 0.132}, "Old English: lent to Beowulf"],
	["w_sword_joyeuse", "Joyeuse Hilt", "legendary", "weapon", "sword", "", {"crit": 0.088}, "French: Charlemagne's sword"],
	["w_sword_gram", "Shard of Gram", "legendary", "weapon", "sword", "", {"damage": 0.144}, "Norse: Sigurd's sword, reforged"],
	["w_sword_caladbolg", "Caladbolg", "legendary", "weapon", "sword", "", {"range": 0.16}, "Irish: the hard-cleaver"],
	["w_sword_kusanagi", "Kusanagi", "legendary", "weapon", "sword", "", {"sp_windcut": 0.7}, "Japanese: the grass-cutter from the serpent's tail"],
	["w_sword_durendal", "Durendal", "legendary", "weapon", "sword", "", {"sp_riposte": 1.0}, "French: Roland's unbreakable blade"],
	["w_sword_excalibur", "Excalibur", "legendary", "weapon", "sword", "", {"damage": 0.12, "lifesteal": 0.02}, "Arthurian: from the Lady of the Lake"],
	["w_sword_solais", "Claiomh Solais", "legendary", "weapon", "sword", "", {"crit": 0.08, "sp_radiance": 0.6}, "Irish: the sword of light"],

	["w_spear_achilles", "Ash of Pelion", "legendary", "weapon", "spear", "", {"range": 0.176}, "Greek: Achilles' spear-shaft"],
	["w_spear_ares", "Pike of Ares", "legendary", "weapon", "spear", "", {"damage": 0.132}, "Greek: the war god's"],
	["w_spear_areadbhar", "Areadbhar", "legendary", "weapon", "spear", "", {"damage": 0.144}, "Irish: the slaughterer, kept in a cauldron"],
	["w_spear_trident", "Prong of Poseidon", "legendary", "weapon", "spear", "", {"special_cd": 0.16}, "Greek: the earth-shaker's trident"],
	["w_spear_gaebolg", "Gae Bolg", "legendary", "weapon", "spear", "", {"sp_barbs": 4.0}, "Irish: Cu Chulainn's barbed spear"],
	["w_spear_lugh", "Spear of Lugh", "legendary", "weapon", "spear", "", {"sp_reach": 0.35}, "Irish: it hungered for battle"],
	["w_spear_gungnir", "Gungnir", "legendary", "weapon", "spear", "", {"damage": 0.12, "sp_gungnir": 0.8}, "Norse: Odin's spear never misses"],
	["w_spear_trishula", "Trishula", "legendary", "weapon", "spear", "", {"range": 0.1, "damage": 0.08}, "Hindu: Shiva's trident"],

	["w_hammer_sucellus", "Mallet of Sucellus", "legendary", "weapon", "hammer", "", {"damage": 0.132}, "Gaulish: the good striker"],
	["w_hammer_dagda", "Club of the Dagda", "legendary", "weapon", "hammer", "", {"range": 0.176}, "Irish: one end kills, the other revives"],
	["w_hammer_sharur", "Sharur", "legendary", "weapon", "hammer", "", {"damage": 0.144}, "Sumerian: Ninurta's talking mace"],
	["w_hammer_vajra", "Head of the Vajra", "legendary", "weapon", "hammer", "", {"special_cd": 0.16}, "Vedic: Indra's diamond club"],
	["w_hammer_bhima", "Mace of Bhima", "legendary", "weapon", "hammer", "", {"sp_quake": 0.5}, "Indian: the strongest Pandava"],
	["w_hammer_kanabo", "Oni Kanabo", "legendary", "weapon", "hammer", "", {"sp_sunder": 0.08}, "Japanese: the demon's iron club"],
	["w_hammer_mjolnir", "Mjolnir", "legendary", "weapon", "hammer", "", {"damage": 0.12, "sp_storm": 3.0}, "Norse: Thor's hammer"],
	["w_hammer_perun", "Axe of Perun", "legendary", "weapon", "hammer", "", {"special_cd": 0.12, "damage": 0.08}, "Slavic: the thunderer's weapon"],

	["w_bow_odysseus", "Bow of Odysseus", "legendary", "weapon", "bow", "", {"damage": 0.132}, "Greek: none other could string it"],
	["w_bow_artemis", "Bow of Artemis", "legendary", "weapon", "bow", "", {"pierce": 1.0}, "Greek: the huntress"],
	["w_bow_heracles", "Bow of Heracles", "legendary", "weapon", "bow", "", {"damage": 0.144}, "Greek: it decided the Trojan war"],
	["w_bow_failnot", "Fail-not", "legendary", "weapon", "bow", "", {"pierce": 1.0, "damage": 0.064}, "Arthurian: Tristan's bow"],
	["w_bow_pinaka", "Pinaka", "legendary", "weapon", "bow", "", {"sp_split": 0.4}, "Hindu: Shiva's bow"],
	["w_bow_sharanga", "Sharanga", "legendary", "weapon", "bow", "", {"sp_mark": 0.4}, "Hindu: Vishnu's bow"],
	["w_bow_gandiva", "Gandiva", "legendary", "weapon", "bow", "", {"proj_count": 1.0, "damage": 0.08}, "Indian: Arjuna's bow"],
	["w_bow_apollo", "Silver Bow of Apollo", "legendary", "weapon", "bow", "", {"damage": 0.1, "sp_plague": 5.0}, "Greek: its arrows brought plague"],

	["w_gun_prometheus", "Spark of Prometheus", "legendary", "weapon", "gun", "", {"damage": 0.132}, "Greek: the stolen fire"],
	["w_gun_perun", "Bolt of Perun", "legendary", "weapon", "gun", "", {"attack_speed": 0.11}, "Slavic: the thunderer's stone"],
	["w_gun_agni", "Fire of Agni", "legendary", "weapon", "gun", "", {"damage": 0.144}, "Vedic: the fire that carries offerings"],
	["w_gun_thunderbird", "Thunderbird Feather", "legendary", "weapon", "gun", "", {"attack_speed": 0.128}, "North American: wings of thunder"],
	["w_gun_vajra", "Vajra", "legendary", "weapon", "gun", "", {"sp_bolt": 1.2}, "Vedic: the thunderbolt"],
	["w_gun_keraunos", "Keraunos", "legendary", "weapon", "gun", "", {"sp_static": 1.5}, "Greek: Zeus' thunderbolt"],
	["w_gun_brahmastra", "Brahmastra", "legendary", "weapon", "gun", "", {"damage": 0.12, "proj_count": 1.0}, "Hindu: the creator's weapon"],
	["w_gun_sudarshana", "Sudarshana Chakra", "legendary", "weapon", "gun", "", {"attack_speed": 0.06, "sp_chakra": 14.0}, "Hindu: Vishnu's spinning disc"],

	["w_daggers_medea", "Knife of Medea", "legendary", "weapon", "daggers", "", {"damage": 0.132}, "Greek: the sorceress of Colchis"],
	["w_daggers_loki", "Fang of Loki", "legendary", "weapon", "daggers", "", {"attack_speed": 0.11}, "Norse: the trickster's"],
	["w_daggers_carnwennan", "Carnwennan", "legendary", "weapon", "daggers", "", {"crit": 0.096}, "Arthurian: the little white-hilt"],
	["w_daggers_hecate", "Athame of Hecate", "legendary", "weapon", "daggers", "", {"lifesteal": 0.024}, "Greek: the goddess of crossroads"],
	["w_daggers_harpe", "Harpe", "legendary", "weapon", "daggers", "", {"sp_execute": 1.5}, "Greek: the sickle that took Medusa's head"],
	["w_daggers_baldr", "Mistletoe of Baldr", "legendary", "weapon", "daggers", "", {"sp_mistletoe": 2.0}, "Norse: the only thing that could kill him"],
	["w_daggers_fragarach", "Fragarach", "legendary", "weapon", "daggers", "", {"damage": 0.12, "sp_answer": 1.5}, "Irish: the answerer"],
	["w_daggers_kris", "Kris of Mpu Gandring", "legendary", "weapon", "daggers", "", {"lifesteal": 0.02, "attack_speed": 0.08}, "Javanese: the cursed kris"],

	["w_claws_roc", "Talons of the Roc", "legendary", "weapon", "claws", "", {"damage": 0.132}, "Arabian: the bird that carries elephants"],
	["w_claws_sphinx", "Claws of the Sphinx", "legendary", "weapon", "claws", "", {"attack_speed": 0.11}, "Egyptian and Greek: the riddler"],
	["w_claws_cerberus", "Fangs of Cerberus", "legendary", "weapon", "claws", "", {"burn": 4.8}, "Greek: the hound of the underworld"],
	["w_claws_garmr", "Claws of Garmr", "legendary", "weapon", "claws", "", {"lifesteal": 0.024}, "Norse: the hound before Hel's gate"],
	["w_claws_garuda", "Talons of Garuda", "legendary", "weapon", "claws", "", {"sp_frenzy": 0.06}, "Hindu: king of birds"],
	["w_claws_nemean", "Claws of the Nemean Lion", "legendary", "weapon", "claws", "", {"sp_maul": 0.6}, "Greek: the lion's own claws cut its hide"],
	["w_claws_fenrir", "Fangs of Fenrir", "legendary", "weapon", "claws", "", {"damage": 0.12, "lifesteal": 0.015}, "Norse: the wolf that swallows Odin"],
	["w_claws_chimera", "Claws of the Chimera", "legendary", "weapon", "claws", "", {"burn": 5, "sp_chimera": 8.0}, "Greek: lion, goat and serpent"],

	# --- sets: four pieces each, dropping only while their weapon is carried
	# --- the nine set-equipment sets (docs: GAME_DESIGN.md "Equipment sets"). kind "arm_l"/"arm_r" pins a piece to that arm.
	["g_holy_head", "Crown of the Hollow Saint", "set", "head", "spear", "holy", {"crit": 0.10, "dmg_full": 0.15}, "Holy Corpse: a broken halo of aged gold"],
	["g_holy_arml", "Hand of the Martyr", "set", "arm_l", "spear", "holy", {"armor": 0.12, "dmg_marked": 0.15}, "Holy Corpse: ivory bone and sacred cloth"],
	["g_holy_armr", "Fist of the Undying", "set", "arm_r", "spear", "holy", {"attack_speed": 0.15, "damage": 0.10}, "Holy Corpse: the hand that would not stay buried"],
	["g_holy_pants", "Shroud of the Forgotten Saint", "set", "pants", "spear", "holy", {"move_speed": 0.10, "dash_dist": 0.15}, "Holy Corpse: grave linen stitched with prayers"],
	["g_holy_weapon", "Spear of the Hollow Saint", "set", "weapon", "spear", "holy", {"damage": 0.20, "range": 0.15}, "Holy Corpse: an ivory spear glowing gold"],
	["g_holy_amulet", "Heart of the Buried God", "set", "amulet", "spear", "holy", {"max_health": 0.15, "heal_recv": 0.10}, "Holy Corpse: it still beats"],
	["g_dragon_head", "Crown of the Verdant Dragon", "set", "head", "spear", "dragon", {"crit": 0.12, "dmg_burning": 0.15}, "Dragon Sovereign: emerald horns"],
	["g_dragon_torso", "Heart of the Ancient Wyrm", "set", "torso", "spear", "dragon", {"max_health": 0.15, "armor": 0.12}, "Dragon Sovereign: scales over volcanic stone"],
	["g_dragon_arml", "Claw of the Jungle Tyrant", "set", "arm_l", "spear", "dragon", {"armor": 0.12, "dmg_poisoned": 0.15}, "Dragon Sovereign: claws of dark bronze"],
	["g_dragon_ring", "Eye of the World Serpent", "set", "ring", "spear", "dragon", {"status_dmg": 0.10, "status_dur": 0.15}, "Dragon Sovereign: an enchanted emerald eye"],
	["g_dragon_legs", "Greaves of the Dragon's Talon", "set", "legs", "spear", "dragon", {"move_speed": 0.12, "dash_dist": 0.10}, "Dragon Sovereign: taloned greaves"],
	["g_dragon_pants", "Scales of the Primordial Hunt", "set", "pants", "spear", "dragon", {"move_speed": 0.12, "dash_dist": 0.15}, "Dragon Sovereign: a scaled hunting kilt bound in vines"],
	["g_demon_head", "Crown of the Demon Caller", "set", "head", "spear", "demon", {"minion_dmg": 0.15, "summon_dur": 0.10}, "Demon Sovereign: obsidian horns"],
	["g_demon_amulet", "Soul of the Bound", "set", "amulet", "spear", "demon", {"minion_hp": 0.15, "summon_cdr": 0.10}, "Demon Sovereign: a chained violet soul"],
	["g_demon_arml", "Hand of the Pact", "set", "arm_l", "spear", "demon", {"damage": 0.10, "minion_as": 0.15}, "Demon Sovereign: cursed leather and runes"],
	["g_demon_armr", "Void Conduit", "set", "arm_r", "spear", "demon", {"minion_dmg": 0.15, "crit": 0.10}, "Demon Sovereign: void magic in chains"],
	["g_demon_weapon", "Spear of the Forsaken Pact", "set", "weapon", "spear", "demon", {"damage": 0.15, "minion_dmg": 0.20}, "Demon Sovereign: a crimson-runed black spear"],
	["g_demon_pants", "Robes of the Unholy Legion", "set", "pants", "spear", "demon", {"move_speed": 0.15, "minion_ms": 0.10}, "Demon Sovereign: light robes of the legion"],
	["g_berserk_head", "Helm of the Dread Beast", "set", "head", "sword", "berserker", {"max_health": 0.10, "crit": 0.08}, "Berserker: an enclosed horned helm with red eyes"],
	["g_berserk_torso", "Living Armour of Ruin", "set", "torso", "sword", "berserker", {"armor": 0.12, "max_health": 0.10}, "Berserker: black iron with crimson cracks"],
	["g_berserk_arml", "Gauntlet of the Unbroken", "set", "arm_l", "sword", "berserker", {"armor": 0.08, "damage": 0.10}, "Berserker: charcoal steel"],
	["g_berserk_armr", "Fist of the Blood Beast", "set", "arm_r", "sword", "berserker", {"rage_gain": 0.10, "attack_speed": 0.12}, "Berserker: spiked and living"],
	["g_berserk_pants", "Legguards of Endless Suffering", "set", "pants", "sword", "berserker", {"max_health": 0.10, "damage": 0.10}, "Berserker: cursed iron plates"],
	["g_berserk_legs", "Greaves of the Last Stand", "set", "legs", "sword", "berserker", {"heal_recv": 0.08, "move_speed": 0.10}, "Berserker: they never kneel"],
	["g_cyber_head", "Visor of the Storm", "set", "head", "sword", "cyber", {"crit": 0.12, "attack_speed": 0.10}, "Cyber Samurai: a red optical visor"],
	["g_cyber_torso", "Exoskeleton of the Ronin", "set", "torso", "sword", "cyber", {"armor": 0.12, "move_speed": 0.10}, "Cyber Samurai: a mechanical spine"],
	["g_cyber_arml", "Cybernetic Blade Arm", "set", "arm_l", "sword", "cyber", {"damage": 0.15, "parry_win": 0.10}, "Cyber Samurai: blue circuits and cables"],
	["g_cyber_legs", "Servo Greaves", "set", "legs", "sword", "cyber", {"dash_dist": 0.15, "dash_charges": 1.0}, "Cyber Samurai: silver segmented servos"],
	["g_cyber_ring", "Circuit of the Fallen", "set", "ring", "sword", "cyber", {"shock_dmg": 0.15, "meter_gain": 0.10}, "Cyber Samurai: a humming circuit band"],
	["g_cyber_weapon", "Katana of the Last Protocol", "set", "weapon", "sword", "cyber", {"damage": 0.20, "katana_slash": 1.0}, "Cyber Samurai: a plasma katana"],
	["g_metal_head", "Crown of the Headbanger", "set", "head", "hammer", "metal", {"damage": 0.12, "crit": 0.08}, "Metalhead: spikes and skulls"],
	["g_metal_amulet", "Amplifier of Ruin", "set", "amulet", "hammer", "metal", {"wave_dmg": 0.15, "crit": 0.06}, "Metalhead: a skull that hums"],
	["g_metal_torso", "Jacket of the Last Encore", "set", "torso", "hammer", "metal", {"armor": 0.12, "max_health": 0.10}, "Metalhead: studded black leather"],
	["g_metal_arml", "Chains of the Pit", "set", "arm_l", "hammer", "metal", {"attack_speed": 0.10, "damage": 0.08}, "Metalhead: chains wound to the elbow"],
	["g_metal_ring", "Ring of Endless Noise", "set", "ring", "hammer", "metal", {"area_dmg": 0.15, "damage": 0.08}, "Metalhead: a silver skull ring"],
	["g_metal_weapon", "Hammer of the Final Riff", "set", "weapon", "hammer", "metal", {"damage": 0.20, "skill_dmg": 0.10}, "Metalhead: a brutal spiked warhammer"],
	["g_rev_head", "Crown of the Iron Emperor", "set", "head", "hammer", "revenant", {"max_health": 0.12, "crit": 0.08}, "Iron Revenant: a crown of black iron"],
	["g_rev_amulet", "Soul Chain of the Fallen", "set", "amulet", "hammer", "revenant", {"summon_dur": 0.15, "minion_dmg": 0.15}, "Iron Revenant: green soul-fire in a chain"],
	["g_rev_torso", "Armour of the Eternal Prison", "set", "torso", "hammer", "revenant", {"armor": 0.15, "max_health": 0.08}, "Iron Revenant: massive shoulders, crimson runes"],
	["g_rev_arml", "Gauntlet of the Soul King", "set", "arm_l", "hammer", "revenant", {"damage": 0.15, "minion_as": 0.10}, "Iron Revenant: dark steel and violet fire"],
	["g_rev_pants", "Shackles of the Damned", "set", "pants", "hammer", "revenant", {"move_speed": 0.10, "max_health": 0.08}, "Iron Revenant: heavy chains"],
	["g_rev_weapon", "Worldbreaker of the Dead", "set", "weapon", "hammer", "revenant", {"damage": 0.20, "minion_dmg": 0.15}, "Iron Revenant: an underworld warhammer"],
	["g_hunt_head", "Crown of the Wild Hunt", "set", "head", "bow", "wildhunt", {"minion_dmg": 0.12, "crit": 0.08}, "Wild Hunt: antlers, feathers and bone"],
	["g_hunt_amulet", "Heart of the Beast Pact", "set", "amulet", "bow", "wildhunt", {"minion_hp": 0.15, "damage": 0.08}, "Wild Hunt: an emerald rune on a claw"],
	["g_hunt_arml", "Claw of the Forest Guardian", "set", "arm_l", "bow", "wildhunt", {"damage": 0.10, "minion_as": 0.10}, "Wild Hunt: bronze animal fittings"],
	["g_hunt_torso", "Hide of the Ancient Hunter", "set", "torso", "bow", "wildhunt", {"armor": 0.12, "minion_hp": 0.10}, "Wild Hunt: layered dark leather"],
	["g_hunt_pants", "Trousers of the Untamed", "set", "pants", "bow", "wildhunt", {"move_speed": 0.10, "minion_ms": 0.10}, "Wild Hunt: brown and black leather"],
	["g_hunt_legs", "Greaves of the Wild Stalker", "set", "legs", "bow", "wildhunt", {"dash_dist": 0.10, "minion_ms": 0.10}, "Wild Hunt: clawed greaves"],
	["g_storm_head", "Crown of the Endless Storm", "set", "head", "bow", "tempest", {"crit": 0.12, "special_dmg": 0.10}, "Tempest: silver with blue runes"],
	["g_storm_armr", "Quiver of Infinite Arrows", "set", "arm_r", "bow", "tempest", {"attack_speed": 0.15, "proj_speed": 0.10}, "Tempest: a quiver that never empties"],
	["g_storm_ring", "Ring of a Thousand Winds", "set", "ring", "bow", "tempest", {"special_dmg": 0.15}, "Tempest: violet wind in a band"],
	["g_storm_torso", "Cloak of the Tempest", "set", "torso", "bow", "tempest", {"armor": 0.12, "move_speed": 0.10}, "Tempest: dark metal and lightning"],
	["g_storm_legs", "Boots of the Wind Reaper", "set", "legs", "bow", "tempest", {"move_speed": 0.15, "dash_dist": 0.10}, "Tempest: winged boots"],
	["g_storm_weapon", "Bow of Absolute Chaos", "set", "weapon", "bow", "tempest", {"damage": 0.20, "special_dmg": 0.10}, "Tempest: a mechanical enchanted bow"],
	# --- twelve more, after the class sets of the great action RPGs (GAME_DESIGN.md "Fast hands"); LegendData.SETS says what they do
	["g_waste_head", "Skull of the Red Waste", "set", "head", "sword", "waste", {"crit": 0.08, "skill_dmg": 0.12}, "Red Waste: a helm that was someone's head"],
	["g_waste_shoulders", "Spines of the Red Waste", "set", "shoulders", "sword", "waste", {"skill_dmg": 0.15, "special_cd": 0.06}, "Red Waste: the wind there takes the skin first"],
	["g_waste_torso", "Hide of the Red Waste", "set", "torso", "sword", "waste", {"armor": 0.05, "max_health": 0.12}, "Red Waste: sewn from what the storms left"],
	["g_waste_arml", "Grip of the Red Waste", "set", "arm_l", "sword", "waste", {"attack_speed": 0.12, "damage": 0.08}, "Red Waste: it does not open again"],
	["g_waste_legs", "Tread of the Red Waste", "set", "legs", "sword", "waste", {"move_speed": 0.1, "dash_dist": 0.1}, "Red Waste: always turning, never arriving"],
	["g_waste_weapon", "The Endless Harvest", "set", "weapon", "sword", "waste", {"damage": 0.2, "skill_dmg": 0.1}, "Red Waste: it has forgotten how to stop"],
	["g_bell_head", "Mitre of the Falling Bell", "set", "head", "hammer", "bell", {"crit": 0.08, "skill_dmg": 0.12}, "Falling Bell: the bell-ringers were deaf, and glad of it"],
	["g_bell_shoulders", "Yoke of the Falling Bell", "set", "shoulders", "hammer", "bell", {"skill_dmg": 0.15, "special_cd": 0.06}, "Falling Bell: they carried it down the mountain"],
	["g_bell_torso", "Vestment of the Falling Bell", "set", "torso", "hammer", "bell", {"armor": 0.05, "max_health": 0.12}, "Falling Bell: bronze poured over prayer"],
	["g_bell_armr", "Hand of the Ringer", "set", "arm_r", "hammer", "bell", {"attack_speed": 0.12, "crit": 0.06}, "Falling Bell: the rope burned to the bone"],
	["g_bell_pants", "Cord of the Falling Bell", "set", "pants", "hammer", "bell", {"max_health": 0.1, "power_gain": 0.12}, "Falling Bell: pull, and the sky answers"],
	["g_bell_weapon", "Clapper of the Last Hour", "set", "weapon", "hammer", "bell", {"damage": 0.2, "skill_dmg": 0.1}, "Falling Bell: it struck once, and a city knelt"],
	["g_eye_head", "Lens of the Iron Eye", "set", "head", "bow", "eye", {"crit": 0.08, "skill_dmg": 0.12}, "Iron Eye: it sees you turn the page"],
	["g_eye_shoulders", "Turrets of the Iron Eye", "set", "shoulders", "bow", "eye", {"skill_dmg": 0.15, "special_cd": 0.06}, "Iron Eye: they swivel while he sleeps"],
	["g_eye_arml", "Winch of the Iron Eye", "set", "arm_l", "bow", "eye", {"attack_speed": 0.12, "damage": 0.08}, "Iron Eye: seven turns to wake it"],
	["g_eye_torso", "Harness of the Iron Eye", "set", "torso", "bow", "eye", {"armor": 0.05, "max_health": 0.12}, "Iron Eye: springs, oil and patience"],
	["g_eye_legs", "Stilts of the Iron Eye", "set", "legs", "bow", "eye", {"move_speed": 0.1, "dash_dist": 0.1}, "Iron Eye: a warden never sits"],
	["g_eye_weapon", "The Sleepless String", "set", "weapon", "bow", "eye", {"damage": 0.2, "skill_dmg": 0.1}, "Iron Eye: strung with a watchman's nerve"],
	["g_phoenix_head", "Crest of the Phoenix Ledger", "set", "head", "gun", "phoenix", {"crit": 0.08, "skill_dmg": 0.12}, "Phoenix Ledger: every death is written down"],
	["g_phoenix_shoulders", "Pinions of the Phoenix Ledger", "set", "shoulders", "gun", "phoenix", {"skill_dmg": 0.15, "special_cd": 0.06}, "Phoenix Ledger: still warm"],
	["g_phoenix_torso", "Breast of the Phoenix Ledger", "set", "torso", "gun", "phoenix", {"armor": 0.05, "max_health": 0.12}, "Phoenix Ledger: it beats once more than it should"],
	["g_phoenix_amulet", "The Ember Clause", "set", "amulet", "gun", "phoenix", {"damage": 0.1, "crit": 0.06}, "Phoenix Ledger: in the event of death, see below"],
	["g_phoenix_arml", "Quill of the Phoenix Ledger", "set", "arm_l", "gun", "phoenix", {"attack_speed": 0.12, "damage": 0.08}, "Phoenix Ledger: it signs in cinders"],
	["g_phoenix_legs", "Talons of the Phoenix Ledger", "set", "legs", "gun", "phoenix", {"move_speed": 0.1, "dash_dist": 0.1}, "Phoenix Ledger: they leave no prints, only scorch"],
	["g_verdict_head", "Hood of the Fourfold Verdict", "set", "head", "gun", "verdict", {"crit": 0.08, "skill_dmg": 0.12}, "Fourfold Verdict: four judges, one skull"],
	["g_verdict_shoulders", "Scales of the Fourfold Verdict", "set", "shoulders", "gun", "verdict", {"skill_dmg": 0.15, "special_cd": 0.06}, "Fourfold Verdict: they never balance"],
	["g_verdict_amulet", "Seal of the Fourfold Verdict", "set", "amulet", "gun", "verdict", {"damage": 0.1, "crit": 0.06}, "Fourfold Verdict: broken four ways"],
	["g_verdict_ring", "Ring of the Fourfold Verdict", "set", "ring", "gun", "verdict", {"damage": 0.08, "crit_dmg": 0.25}, "Fourfold Verdict: turn it, and the sentence changes"],
	["g_verdict_torso", "Robe of the Fourfold Verdict", "set", "torso", "gun", "verdict", {"armor": 0.05, "max_health": 0.12}, "Fourfold Verdict: each fold another law"],
	["g_verdict_weapon", "The Fourth Witness", "set", "weapon", "gun", "verdict", {"damage": 0.2, "skill_dmg": 0.1}, "Fourfold Verdict: three spoke; this one shot"],
	["g_star_head", "Halo of the Unshackled Star", "set", "head", "gun", "star", {"crit": 0.08, "skill_dmg": 0.12}, "Unshackled Star: do not look at it for long"],
	["g_star_shoulders", "Broken Links of the Star", "set", "shoulders", "gun", "star", {"skill_dmg": 0.15, "special_cd": 0.06}, "Unshackled Star: what held it is ornament now"],
	["g_star_torso", "Heart of the Unshackled Star", "set", "torso", "gun", "star", {"armor": 0.05, "max_health": 0.12}, "Unshackled Star: it burned through three owners"],
	["g_star_pants", "Belt of the Unshackled Star", "set", "pants", "gun", "star", {"max_health": 0.1, "power_gain": 0.12}, "Unshackled Star: seven small suns on a string"],
	["g_star_legs", "Steps of the Unshackled Star", "set", "legs", "gun", "star", {"move_speed": 0.1, "dash_dist": 0.1}, "Unshackled Star: the floor remembers each one"],
	["g_star_weapon", "Dawn, in Six Chambers", "set", "weapon", "gun", "star", {"damage": 0.2, "skill_dmg": 0.1}, "Unshackled Star: the night is a target"],
	["g_storms_head", "Mask of a Thousand Storms", "set", "head", "daggers", "storms", {"crit": 0.08, "skill_dmg": 0.12}, "Thousand Storms: calm on the outside"],
	["g_storms_shoulders", "Mantle of a Thousand Storms", "set", "shoulders", "daggers", "storms", {"skill_dmg": 0.15, "special_cd": 0.06}, "Thousand Storms: it is always about to rain"],
	["g_storms_torso", "Sash of a Thousand Storms", "set", "torso", "daggers", "storms", {"armor": 0.05, "max_health": 0.12}, "Thousand Storms: tied with one knot of lightning"],
	["g_storms_legs", "Steps of a Thousand Storms", "set", "legs", "daggers", "storms", {"move_speed": 0.1, "dash_dist": 0.1}, "Thousand Storms: they land before the thunder"],
	["g_storms_arml", "Palm of a Thousand Storms", "set", "arm_l", "daggers", "storms", {"attack_speed": 0.12, "damage": 0.08}, "Thousand Storms: open, and the sky falls out"],
	["g_storms_weapon", "Rain and Thunder", "set", "weapon", "daggers", "storms", {"damage": 0.2, "skill_dmg": 0.1}, "Thousand Storms: one is heard, one is felt"],
	["g_faces_head", "The Hundredth Face", "set", "head", "daggers", "faces", {"crit": 0.08, "skill_dmg": 0.12}, "Hundred Faces: the other ninety-nine are smiling"],
	["g_faces_shoulders", "Bells of the Hundred Faces", "set", "shoulders", "daggers", "faces", {"skill_dmg": 0.15, "special_cd": 0.06}, "Hundred Faces: a fool's warning"],
	["g_faces_torso", "Motley of the Hundred Faces", "set", "torso", "daggers", "faces", {"armor": 0.05, "max_health": 0.12}, "Hundred Faces: a patch from every victim"],
	["g_faces_pants", "Sash of the Hundred Faces", "set", "pants", "daggers", "faces", {"max_health": 0.1, "power_gain": 0.12}, "Hundred Faces: it pulls out for ever"],
	["g_faces_ring", "Ring of the Hundred Faces", "set", "ring", "daggers", "faces", {"damage": 0.08, "crit_dmg": 0.25}, "Hundred Faces: in it, someone else looks back"],
	["g_faces_weapon", "The Trick and the Truth", "set", "weapon", "daggers", "faces", {"damage": 0.2, "skill_dmg": 0.1}, "Hundred Faces: guess"],
	["g_names_head", "Veil of the Unspoken Names", "set", "head", "daggers", "names", {"crit": 0.08, "skill_dmg": 0.12}, "Unspoken Names: it muffles the counting"],
	["g_names_shoulders", "Shroud of the Unspoken Names", "set", "shoulders", "daggers", "names", {"skill_dmg": 0.15, "special_cd": 0.06}, "Unspoken Names: seven stitches, seven dead"],
	["g_names_arml", "Left Hand of Silence", "set", "arm_l", "daggers", "names", {"attack_speed": 0.12, "damage": 0.08}, "Unspoken Names: it holds the breath"],
	["g_names_armr", "Right Hand of Silence", "set", "arm_r", "daggers", "names", {"attack_speed": 0.12, "crit": 0.06}, "Unspoken Names: it ends it"],
	["g_names_pants", "Knots of the Unspoken Names", "set", "pants", "daggers", "names", {"max_health": 0.1, "power_gain": 0.12}, "Unspoken Names: one untied for each"],
	["g_names_weapon", "Whisper and Hush", "set", "weapon", "daggers", "names", {"damage": 0.2, "skill_dmg": 0.1}, "Unspoken Names: they never needed a third"],
	["g_jade_head", "Mask of the Jade Teeth", "set", "head", "claws", "jade", {"crit": 0.08, "skill_dmg": 0.12}, "Jade Teeth: it grins wider at harvest"],
	["g_jade_shoulders", "Idols of the Jade Teeth", "set", "shoulders", "claws", "jade", {"skill_dmg": 0.15, "special_cd": 0.06}, "Jade Teeth: each was a rival"],
	["g_jade_torso", "Bones of the Jade Teeth", "set", "torso", "claws", "jade", {"armor": 0.05, "max_health": 0.12}, "Jade Teeth: polished by the sick"],
	["g_jade_amulet", "The Jade Molar", "set", "amulet", "claws", "jade", {"damage": 0.1, "crit": 0.06}, "Jade Teeth: it aches when someone is dying"],
	["g_jade_legs", "Anklets of the Jade Teeth", "set", "legs", "claws", "jade", {"move_speed": 0.1, "dash_dist": 0.1}, "Jade Teeth: they rattle ahead of the plague"],
	["g_jade_weapon", "Sickles of the Jade Teeth", "set", "weapon", "claws", "jade", {"damage": 0.2, "skill_dmg": 0.1}, "Jade Teeth: the crop screams"],
	["g_brood_head", "Eyes of the Loom Mother", "set", "head", "claws", "brood", {"crit": 0.08, "skill_dmg": 0.12}, "Loom Mother: eight, and none blink"],
	["g_brood_shoulders", "Legs of the Loom Mother", "set", "shoulders", "claws", "brood", {"skill_dmg": 0.15, "special_cd": 0.06}, "Loom Mother: they fold when he sleeps"],
	["g_brood_torso", "Cocoon of the Loom Mother", "set", "torso", "claws", "brood", {"armor": 0.05, "max_health": 0.12}, "Loom Mother: something still moves in it"],
	["g_brood_arml", "Spinneret of the Loom Mother", "set", "arm_l", "claws", "brood", {"attack_speed": 0.12, "damage": 0.08}, "Loom Mother: thread finer than guilt"],
	["g_brood_pants", "Egg Sac of the Loom Mother", "set", "pants", "claws", "brood", {"max_health": 0.1, "power_gain": 0.12}, "Loom Mother: do not shake it"],
	["g_brood_weapon", "Fangs of the Loom Mother", "set", "weapon", "claws", "brood", {"damage": 0.2, "skill_dmg": 0.1}, "Loom Mother: she is only sleeping"],
	["g_moon_head", "Jaws of the Howling Moon", "set", "head", "claws", "moon", {"crit": 0.08, "skill_dmg": 0.12}, "Howling Moon: worn over the face, then under it"],
	["g_moon_shoulders", "Pelt of the Howling Moon", "set", "shoulders", "claws", "moon", {"skill_dmg": 0.15, "special_cd": 0.06}, "Howling Moon: it bristles before he does"],
	["g_moon_torso", "Ribs of the Howling Moon", "set", "torso", "claws", "moon", {"armor": 0.05, "max_health": 0.12}, "Howling Moon: there is more in here than a man"],
	["g_moon_arml", "Paw of the Howling Moon", "set", "arm_l", "claws", "moon", {"attack_speed": 0.12, "damage": 0.08}, "Howling Moon: the nails grow back"],
	["g_moon_legs", "Hocks of the Howling Moon", "set", "legs", "claws", "moon", {"move_speed": 0.1, "dash_dist": 0.1}, "Howling Moon: bent the wrong way, and faster"],
	["g_moon_weapon", "Claws of the Howling Moon", "set", "weapon", "claws", "moon", {"damage": 0.2, "skill_dmg": 0.1}, "Howling Moon: silver would be a kindness"],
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
	["c_courser_shoes", "Shoes of the Eight-Legged Horse", "set", "legs", "", "courser", {"dash_dist": 0.10}, "Norse: shod for the road to Hel"],
	["c_courser_ring", "Bridle Ring of Sleipnir", "set", "ring", "", "courser", {"crit": 0.05}, "Norse: nobody else ever held it"],
	["c_koschei_ribs", "Ribs of Koschei", "set", "torso", "", "koschei", {"armor": 0.06}, "Slavic: his death is not in here"],
	["c_koschei_egg", "The Needle in the Egg", "set", "amulet", "", "koschei", {"max_health": 0.08}, "Slavic: his death is in here"],
	["c_graeae_eye", "Eye of the Grey Sisters", "set", "amulet", "", "graeae", {"crit": 0.06}, "Greek: one eye between three"],
	["c_graeae_hand", "Hand That Passes the Eye", "set", "arm", "", "graeae", {"damage": 0.06}, "Greek: whoever holds it sees"],
	["c_sword_tyrfing", "Tyrfing", "set", "weapon", "sword", "bargain", {"damage": 0.12}, "Norse: it must kill whenever it is drawn"],
	["c_sword_hervor", "Ring of Hervor", "set", "ring", "sword", "bargain", {"crit": 0.05}, "Norse: she asked the dead for the sword"],
	["c_spear_nuhoko", "Ame-no-Nuhoko", "set", "weapon", "spear", "bridge", {"damage": 0.12}, "Shinto: its dripping brine became the first island"],
	["c_spear_izanami", "Ring of Izanami", "set", "ring", "spear", "bridge", {"crit": 0.05}, "Shinto: she who invites, and does not let go"],
	["c_hammer_kozuchi", "Uchide no Kozuchi", "set", "weapon", "hammer", "mallet", {"damage": 0.12}, "Japanese: strike once for each wish"],
	["c_hammer_issun", "Issun's Needle Ring", "set", "ring", "hammer", "mallet", {"crit": 0.05}, "Japanese: the sword of a boy one inch tall"],
	["c_bow_kodanda", "Kodanda", "set", "weapon", "bow", "exile", {"damage": 0.12}, "Hindu: the bow Rama carried into the forest"],
	["c_bow_sita", "Rama's Token", "set", "ring", "bow", "exile", {"crit": 0.05}, "Hindu: the ring that told Sita he was coming"],
	["c_gun_nezha", "Fire Lance of Nezha", "set", "weapon", "gun", "lotus", {"damage": 0.12}, "Chinese: carried by a prince reborn from a lotus"],
	["c_gun_universe", "The Universe Ring", "set", "ring", "gun", "lotus", {"skill_dmg": 0.08}, "Chinese: it struck down a dragon's son"],
	["c_daggers_apep", "Fangs of Apep", "set", "weapon", "daggers", "serpent", {"damage": 0.12}, "Egyptian: every night it tries to eat the sun"],
	["c_daggers_mehen", "Coil of Mehen", "set", "ring", "daggers", "serpent", {"crit": 0.05}, "Egyptian: the snake that guards it instead"],
	["c_claws_sekhmet", "Claws of Sekhmet", "set", "weapon", "claws", "lioness", {"damage": 0.12}, "Egyptian: the eye of Ra, sent to punish"],
	["c_claws_beer", "Ring of Red Beer", "set", "ring", "claws", "lioness", {"max_health": 0.08}, "Egyptian: the only thing that ever stopped her"],
]

## set id -> name, 2-piece and 4-piece bonuses, the spirit the full set summons and its colour.
## Sets: (2) a stat, (4) a power of their own, (6) a huge one. Pairs have only a (2). spirit: named on the card when a tier summons one.
const SETS: Dictionary = {
	"thought": {"name": "Thought and Memory", "two": {"pair_thought": 0.6}, "four": {}, "six": {}, "spirit": "", "color": Color(0.6, 0.7, 1.0)},
	"sunmoon": {"name": "Sun and Moon", "two": {"pair_sunmoon": 0.5}, "four": {}, "six": {}, "spirit": "", "color": Color(1.0, 0.9, 0.55)},
	"twins": {"name": "The Dioscuri", "two": {"pair_twins": 0.25}, "four": {}, "six": {}, "spirit": "", "color": Color(0.85, 0.85, 1.0)},
	"road": {"name": "The Long Road", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.9, 0.75, 0.45)},
	"feast": {"name": "Feast and Famine", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.95, 0.4, 0.25)},
	"hands": {"name": "The Hundred Hands", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.85, 0.7, 0.5)},
	"drowned": {"name": "The Drowned King", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.3, 0.75, 0.8)},
	"courser": {"name": "The Wild Courser", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.7, 0.8, 1.0)},
	"koschei": {"name": "Koschei's Bargain", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.6, 0.95, 0.6)},
	"graeae": {"name": "The Grey Sisters", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.75, 0.75, 0.8)},
	"bargain": {"name": "The Cursed Bargain", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(1.0, 0.25, 0.2)},
	"bridge": {"name": "The Floating Bridge", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.55, 0.85, 1.0)},
	"mallet": {"name": "The Wishing Mallet", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(1.0, 0.85, 0.4)},
	"exile": {"name": "Fourteen Years of Exile", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.45, 0.8, 0.45)},
	"lotus": {"name": "The Lotus Prince", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(1.0, 0.5, 0.35)},
	"serpent": {"name": "The Serpent and the Sun", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(0.6, 0.9, 0.3)},
	"lioness": {"name": "The Lioness", "two": {}, "four": {}, "six": {}, "spirit": "", "color": Color(1.0, 0.6, 0.25)},
	# the nine set-equipment sets: "mech_<set>" counts the tiers worn (1, 2, 3) and SetEffects runs that set's mechanic from it
	"holy": {"name": "Holy Corpse: Saint of the Dead", "two": {"damage": 0.10, "mech_holy": 1.0}, "four": {"mech_holy": 1.0}, "six": {"mech_holy": 1.0},
		"names": ["The Unburied", "Saint of the Spear", "Holy Corpse Reborn"], "spirit": "", "color": Color(1.0, 0.82, 0.35)},
	"dragon": {"name": "Dragon Sovereign: King of the Jungle", "two": {"damage": 0.10, "dmg_burning": 0.10, "mech_dragon": 1.0}, "four": {"mech_dragon": 1.0}, "six": {"mech_dragon": 1.0},
		"names": ["Blood of the Dragon", "King of the Jungle", "Primal Dragon Ascension"], "spirit": "", "color": Color(1.0, 0.45, 0.12)},
	"demon": {"name": "Demon Sovereign: Master of the Forsaken", "two": {"minion_dmg": 0.15, "mech_demon": 1.0}, "four": {"minion_as": 0.20, "mech_demon": 1.0}, "six": {"mech_demon": 1.0},
		"names": ["Pact of the Damned", "Legion of the Abyss", "Master of the Forsaken"], "spirit": "", "color": Color(0.7, 0.3, 1.0)},
	"berserker": {"name": "Berserker Armour", "two": {"max_health": 0.15, "armor": 0.10, "mech_berserker": 1.0}, "four": {"mech_berserker": 1.0}, "six": {"mech_berserker": 1.0},
		"names": ["Living Armour", "Blood-Fed Regeneration", "Dread Beast Unleashed"], "spirit": "", "color": Color(1.0, 0.15, 0.12)},
	"cyber": {"name": "Cyber Samurai: Storm of the Shattered Blade", "two": {"mech_cyber": 1.0}, "four": {"attack_speed": 0.20, "mech_cyber": 1.0}, "six": {"mech_cyber": 1.0},
		"names": ["Cybernetic Awakening", "Perfect Execution", "Storm of the Shattered Blade"], "spirit": "", "color": Color(0.3, 0.75, 1.0)},
	"metal": {"name": "Symphony of Destruction: The Metalhead", "two": {"mech_metal": 1.0}, "four": {"wave_dmg": 0.40, "mech_metal": 1.0}, "six": {"mech_metal": 1.0},
		"names": ["Opening Act", "Wall of Sound", "Symphony of Destruction"], "spirit": "", "color": Color(0.85, 0.3, 0.9)},
	"revenant": {"name": "Emperor of the Forsaken: Iron Revenant", "two": {"mech_revenant": 1.0}, "four": {"minion_dmg": 0.25, "mech_revenant": 1.0}, "six": {"mech_revenant": 1.0},
		"names": ["Lord of the Fallen", "Army of the Forsaken", "Emperor of the Dead"], "spirit": "", "color": Color(0.45, 1.0, 0.6)},
	"wildhunt": {"name": "Pact of the Wild Hunt", "two": {"mech_wildhunt": 1.0}, "four": {"mech_wildhunt": 1.0}, "six": {"mech_wildhunt": 1.0},
		"names": ["First Bond", "Unbreakable Pack", "Alpha of the Wild Hunt"], "spirit": "", "color": Color(0.35, 0.9, 0.45)},
	"tempest": {"name": "Tempest of a Thousand Arrows", "two": {"mech_tempest": 1.0}, "four": {"special_cd": 0.40, "mech_tempest": 1.0}, "six": {"mech_tempest": 1.0},
		"names": ["Whirlwind Archer", "Explosive Rain", "Avatar of a Thousand Arrows"], "spirit": "", "color": Color(0.5, 0.6, 1.0)},
	"waste": {"name": "Reapers of the Red Waste", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The Turning Begins", "Dust in the Teeth", "Nothing Left Standing"], "spirit": "", "color": Color(0.9, 0.35, 0.15)},
	"bell": {"name": "Choir of the Falling Bell", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["First Toll", "Under the Bell", "The Last Hour"], "spirit": "", "color": Color(1.0, 0.85, 0.45)},
	"eye": {"name": "Wardens of the Iron Eye", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["One Eye Open", "Those Who Watch", "Nothing Goes Unseen"], "spirit": "", "color": Color(0.55, 0.75, 0.9)},
	"phoenix": {"name": "The Phoenix Ledger", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Debt of Ash", "Interest", "Paid in Fire"], "spirit": "", "color": Color(1.0, 0.5, 0.1)},
	"verdict": {"name": "The Fourfold Verdict", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Fire and Frost", "Thunder and Dark", "All Four Agree"], "spirit": "", "color": Color(0.8, 0.6, 1.0)},
	"star": {"name": "The Unshackled Star", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The First Link", "The Last Link", "Let There Be"], "spirit": "", "color": Color(0.95, 0.85, 1.0)},
	"storms": {"name": "Dance of a Thousand Storms", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The First Step", "Eye of the Dance", "A Thousand Storms"], "spirit": "", "color": Color(0.5, 0.85, 1.0)},
	"faces": {"name": "The Hundred Faces", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Another You", "A Crowd of One", "Which Was Real"], "spirit": "", "color": Color(0.9, 0.75, 0.3)},
	"names": {"name": "Seven Unspoken Names", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["The First Name", "The Fourth Name", "The Seventh Name"], "spirit": "", "color": Color(0.75, 0.2, 0.45)},
	"jade": {"name": "Harvest of Jade Teeth", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Sown", "Ripe", "Reaped"], "spirit": "", "color": Color(0.35, 0.9, 0.55)},
	"brood": {"name": "Brood of the Loom Mother", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Eggs", "Thread", "The Loom Mother"], "spirit": "", "color": Color(0.7, 0.5, 0.85)},
	"moon": {"name": "Skin of the Howling Moon", "two": {"damage": 0.10}, "four": {"max_health": 0.15}, "six": {"crit": 0.10},
		"names": ["Waxing", "Full", "It Does Not Wane"], "spirit": "", "color": Color(0.7, 0.8, 1.0)},
}
## What each tier of the nine sets does, for the equipment screen (the numbers live in SetMechanicsData).
const TIER_TEXT: Dictionary = {
	"holy": ["+10% damage; consecutive hits on one foe build Sacred Impalement (5 max); a heavy attack at 5 stacks is a Holy Execution: 250% damage that pierces and leaves a Sacred Wound (+15% damage taken, 5 s)",
		"+4% damage per stack; Holy Execution deals 350%, pierces every foe in its path, heals 3% health; Sacred Wound +25%, 7 s",
		"executions give Soul Offerings; with 3, press F: Saint of the Dead for 10 s (+40% damage, +25% attack speed, +30% reach, spectral spears, golden spear on heavies, piercing heals capped at 8%); 30 s cooldown"],
	"dragon": ["+10% damage, +10% vs burning; hits build Dragon's Fury (0-100); 15% chance to burn; at 100 press F: Dragon Breath, 300% fire cone that burns 5 s",
		"burning spreads to nearby foes; burn and poison stack on one foe; Dragon Breath 400%; slaying a burning and poisoned foe heals 3%",
		"press F at full Fury: Primal Dragon Ascension for 12 s (+40% damage, +25% attack speed, +20% speed, dragon waves, claws from the ground on heavies, burning foes explode, every 5th attack a spectral dragon); 30 s cooldown"],
	"demon": ["+15% minion damage; hits build Soul Energy; press C to summon an Imp (20 Soul, 15 s, up to 2)",
		"+20% minion attack speed; C also summons a Void Lord (50) or Succubus (40); up to 4 minions; minion kills restore 3 Soul; minions +15% vs bosses",
		"press F: Army of the Damned for 15 s: 3 Imps, a Void Lord, a Succubus and a Dread Knight (+40% damage, +30% attack speed), your spear hits loose void bolts, minion kills heal 2%; 45 s cooldown"],
	"berserker": ["+15% health, +10% damage reduction; Rage (0-100) builds from damage you take and from sword hits and kills",
		"at 50 Rage regenerate 1% health every 2 s; at 75 Rage +10% damage reduction",
		"at 100 Rage press F: Dread Beast for 8 s (+30% damage reduction, +25% damage, +20% attack speed, heal 3% a second, heavy impacts); Rage resets; 25 s cooldown"],
	"cyber": ["Overcharge (0-100) from hits, crits, dashing through foes and perfect parries (a dash timed into an enemy blow); every 5th hit a small electric slash",
		"+20% attack speed; a perfect parry counters for 200% damage; at full Overcharge your attacks pierce",
		"at 100 Overcharge press F: Storm of the Shattered Blade for 10 s (+40% damage, +35% attack speed, +25% speed, longer blade, electric afterimages, every 3rd heavy a massive lightning slash, parries counter three times)"],
	"metal": ["Riff Energy from hits, kills and crowds of 3+; every 3rd hit releases a soundwave",
		"soundwaves +40%; heavy attacks loose two soundwaves; hits in a row add 2% damage each (up to 20%; a hit on you breaks the chain)",
		"at 100 Riff press F: Symphony of Destruction for 12 s (+40% damage, +30% attack speed, +25% speed, every attack a soundwave, giant shockwaves on heavies, every 5th hit lightning; kills add 0.5 s, 3 s at most)"],
	"revenant": ["hits build Soul Energy; press C to raise a Soulbound Soldier (20 Soul)",
		"C also raises an Iron Executioner (50) or a Soul Wraith (35); up to 4 summons; +25% summon damage",
		"press F: Emperor of the Dead for 12 s: 3 Soldiers, an Executioner, a Wraith and an Abyssal Guardian (+40% damage), hits throw spectral chains, heavies raise giant hands; 45 s cooldown"],
	"wildhunt": ["a Shadow Bat flies with you and shoots; +5% damage, bat +10% damage",
		"a Guardian Hound joins: it charges, bites and knocks foes back; +10% damage in all, pets +20% damage, +10% attack speed",
		"a Spirit Crow (piercing feathers, marks) and an Emerald Fox (claws, curse) join; with all four alive +20% damage, pets +40%, +20% attack speed; press F: Call of the Wild for 12 s; 45 s cooldown"],
	"tempest": ["Arrow Storm becomes Tempest Barrage: you spin and loose arrows all around at nearby foes, moving slowly; arrows may pierce",
		"ability cooldowns -40%; grenades (fire, lightning, void) fall around you and blow up",
		"the barrage is a continuous storm: seeking arrows, every 5th explodes, every 10th is lightning, ready 12 s sooner; +30% attack speed and +20% speed while it runs; hitting 5+ foes calls one arrow storm"],
}

## Shards for an item left on the ground or found again without being better.
const SALVAGE: Dictionary = {"legendary": 16, "set": 16}

## How many pieces a set has (6, or 2 for a pair).
static func set_size(set_id: String) -> int:
	return 6 if not (SETS[set_id].six as Dictionary).is_empty() else 2


## Weapon-only stats each weapon actually honours (tests catch dead relics; EFFECT_STATS work with every weapon).
const WEAPON_STATS: Dictionary = {
	"sword": ["damage", "range", "crit", "lifesteal", "sp_windcut", "sp_riposte", "sp_radiance"],
	"spear": ["range", "damage", "special_cd", "sp_barbs", "sp_reach", "sp_gungnir"],
	"hammer": ["damage", "special_cd", "range", "sp_quake", "sp_sunder", "sp_storm"],
	"bow": ["damage", "pierce", "proj_count", "sp_split", "sp_mark", "sp_plague"],
	"gun": ["damage", "attack_speed", "proj_count", "pierce", "sp_bolt", "sp_static", "sp_chakra"],
	"daggers": ["damage", "attack_speed", "lifesteal", "crit", "sp_execute", "sp_mistletoe", "sp_answer"],
	"claws": ["damage", "burn", "lifesteal", "attack_speed", "sp_frenzy", "sp_maul", "sp_chimera"],
}

static var _cache: Dictionary = {}

static func all() -> Dictionary:
	if _cache.is_empty():
		for row in LIST:
			var r: Array = row
			_cache[r[0]] = {"id": r[0], "name": r[1], "rarity": r[2], "kind": r[3], "weapon": r[4], "set": r[5], "mods": r[6], "myth": r[7]}
	return _cache

static func get_def(id: String) -> Dictionary:
	return all().get(id, {}) as Dictionary

## Relics that can drop while carrying this weapon: every armour piece, this weapon's relics and this weapon's set.
static func pool(weapon_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in all():
		var w: String = all()[id].weapon
		if w == "" or w == weapon_id:
			out.append(id as String)
	return out

static func slots_for(kind: String) -> Array[String]:
	var out: Array[String] = []
	for s in SLOTS:
		if SLOT_KIND[s] == kind or s == kind:   # "arm_l" pins a piece to the left arm
			out.append(s)
	return out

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
		elif (k as String).begins_with("mech_") or k == "past_crit_dmg":
			continue   # a set's tier marker: TIER_TEXT tells what it does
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

## Worn, it is one more piece of every great set of which he wears at least one. Not of a pair: one half would be the whole.
const JOKER := "r_proteus"

static func set_count(equipped: Dictionary, set_id: String) -> int:
	var n := 0
	for s in equipped:
		if get_def(equipped[s] as String).get("set", "") == set_id:
			n += 1
	if n > 0 and set_size(set_id) > 2 and n < set_size(set_id) and equipped.values().has(JOKER):
		n += 1
	return n

## The form (0-7: art, name, aura) a weapon takes from the relic in its slot.
static func form_of(id: String) -> int:
	var d := get_def(id)
	if d.is_empty():
		return 0
	if d.set != "":
		return 6
	var mine := all().keys().filter(func(o: String) -> bool: return all()[o].kind == "weapon" and all()[o].weapon == d.weapon and all()[o].set == "")
	return clampi(mine.find(id), 0, 7)
