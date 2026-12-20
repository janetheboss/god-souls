class_name RelicsData
extends RefCounted
## Relics from myth, earned after each room (3 offered, take one). Ten slots; a slot holds one relic, so a new one
## replaces the old. Rings and arms each have two slots sharing one pool. Every pool has 8 relics (2 per rarity); each
## weapon has its own pool of 8 (its epics and legendaries change how it fights) and one 4-piece set, whose pieces
## only drop while that weapon is carried. Stats are additive fractions like the Wager Tree's; the effect stats
## (thunder, echo, nova, ghost) are read by RelicEffects. Icons: tools/paint_relics.py -> art/icons/relics/<id>.png.

const SLOTS: Array[String] = ["head", "amulet", "torso", "arm_l", "arm_r", "ring_1", "ring_2", "pants", "legs", "weapon"]
const SLOT_KIND: Dictionary = {"head": "head", "amulet": "amulet", "torso": "torso", "arm_l": "arm", "arm_r": "arm",
	"ring_1": "ring", "ring_2": "ring", "pants": "pants", "legs": "legs", "weapon": "weapon"}
const SLOT_NAME: Dictionary = {"head": "Head", "amulet": "Amulet", "torso": "Torso", "arm_l": "Left Arm", "arm_r": "Right Arm",
	"ring_1": "Ring", "ring_2": "Ring", "pants": "Pants", "legs": "Legs", "weapon": "Weapon"}
const KIND_NAME: Dictionary = {"head": "Helm", "amulet": "Amulet", "torso": "Armor", "arm": "Bracers", "ring": "Ring", "pants": "Girdle", "legs": "Boots", "weapon": "Weapon"}
const RARITY_RANK: Dictionary = {"common": 0, "rare": 1, "epic": 2, "set": 3, "legendary": 4}
const RARITY_COLOR: Dictionary = {"common": Color(0.85, 0.85, 0.9), "rare": Color(0.35, 0.62, 1.0), "epic": Color(0.72, 0.38, 1.0),
	"set": Color(0.25, 0.95, 0.35), "legendary": Color(1.0, 0.55, 0.12)}
## The weapon relic's rarity sets the weapon's form (its art, name and aura).
const FORM_OF: Dictionary = {"common": 1, "rare": 3, "epic": 5, "legendary": 7}
## Effect stats every weapon honours (RelicEffects reacts to any landed hit).
const EFFECT_STATS: Array[String] = ["thunder", "echo", "nova", "ghost", "burn", "lifesteal", "crit", "damage", "max_health",
	"armor", "move_speed", "dash_cd", "attack_speed", "special_cd"]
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
	"sp_storm": "your special calls down %d lightning bolts on the nearest foes",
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
	"set_pendragon": "combo finishers deal +%d%% damage",
	"set_ravens": "Odin's ravens mark every foe you hit: it takes +%d%% damage from you for 3 s",
	"set_allfather": "hits with the spear's tip deal +%d%% damage",
	"set_thunderer": "for 5 s after your special, every hit calls lightning down for +%d%% damage",
	"set_volley": "every 3rd hit looses %d spirit arrows at nearby foes",
	"set_huntress": "hits on foes more than 300 away deal +%d%% damage",
	"set_firethief": "burning foes take +%d%% damage from your hits",
	"set_veil": "backstabs heal %d%% of your health",
	"set_nyx": "backstabs deal +%d%% damage",
	"set_berserk": "below half health your hits deal +%d%% damage",
	"set_ulfhednar": "each hit adds fury (up to 10, fading after 3 s): +%d%% damage a stack",
	"pair_thought": "for 3 s after your special, hits deal +%d%% damage; every hit shortens the special's cooldown by 0.2 s",
	"pair_sunmoon": "standing still, your hits deal +%d%% damage; moving, you heal 1%% of your health a second",
	"pair_twins": "%d%% chance a hit strikes twice",
}
const EFFECT_TEXT: Dictionary = {"thunder": "%d%% chance on hit: lightning leaps to another foe", "echo": "%d%% chance on hit to strike again",
	"nova": "slain foes burst for %d damage", "ghost": "summons %d spirit to fight beside you"}

# [id, name, rarity, kind, weapon, set, mods, myth]
const LIST: Array = [
	# --- rings
	["r_tyr", "Band of Tyr", "common", "ring", "", "", {"damage": 0.04}, "Norse: sworn on the god who gave his hand"],
	["r_freyja", "Ring of Freyja", "common", "ring", "", "", {"max_health": 0.05}, "Norse: the lady of the Vanir"],
	["r_gyges", "Ring of Gyges", "rare", "ring", "", "", {"dash_cd": 0.08}, "Greek: it hid its bearer from every eye"],
	["r_solomon", "Seal of Solomon", "rare", "ring", "", "", {"crit": 0.05}, "Legend: the ring that bound demons"],
	["r_andvari", "Andvaranaut", "epic", "ring", "", "", {"lifesteal": 0.02}, "Norse: the dwarf's cursed gold ring"],
	["r_polycrates", "Ring of Polycrates", "epic", "ring", "", "", {"echo": 0.08}, "Greek: thrown to the sea, it came back"],
	["r_draupnir", "Draupnir", "legendary", "ring", "", "", {"damage": 0.10, "echo": 0.06}, "Norse: Odin's ring, dripping eight more each ninth night"],
	["r_nibelung", "Ring of the Nibelung", "legendary", "ring", "", "", {"crit": 0.08, "damage": 0.05}, "Germanic: forged from the Rhine gold"],
	# --- amulets
	["a_khepri", "Scarab of Khepri", "common", "amulet", "", "", {"max_health": 0.06}, "Egyptian: the beetle that rolls the sun"],
	["a_wadjet", "Wadjet Charm", "common", "amulet", "", "", {"armor": 0.03}, "Egyptian: the cobra that guards the crown"],
	["a_horus", "Eye of Horus", "rare", "amulet", "", "", {"crit": 0.06}, "Egyptian: the eye torn out and made whole"],
	["a_isis", "Ankh of Isis", "rare", "amulet", "", "", {"lifesteal": 0.015}, "Egyptian: the key of life"],
	["a_harmonia", "Necklace of Harmonia", "epic", "amulet", "", "", {"damage": 0.06, "thunder": 0.08}, "Greek: Hephaestus' cursed wedding gift"],
	["a_lugh", "Torc of Lugh", "epic", "amulet", "", "", {"attack_speed": 0.08}, "Irish: worn by the many-skilled god"],
	["a_brisingamen", "Brisingamen", "legendary", "amulet", "", "", {"max_health": 0.14, "lifesteal": 0.015}, "Norse: Freyja's necklace of fire"],
	["a_gorgon", "Gorgoneion", "legendary", "amulet", "", "", {"damage": 0.07, "nova": 18.0}, "Greek: the Gorgon's head on Athena's breast"],
	# --- helms
	["h_ajax", "Helm of Ajax", "common", "head", "", "", {"max_health": 0.05}, "Greek: the bulwark of the Achaeans"],
	["h_laurel", "Laurel of Apollo", "common", "head", "", "", {"special_cd": 0.05}, "Greek: the crown of the god of light"],
	["h_tarnhelm", "Tarnhelm", "rare", "head", "", "", {"dash_cd": 0.08}, "Germanic: a helm that changes its wearer's shape"],
	["h_ariadne", "Crown of Ariadne", "rare", "head", "", "", {"crit": 0.05}, "Greek: set among the stars by Dionysus"],
	["h_awe", "Helm of Awe", "epic", "head", "", "", {"armor": 0.06}, "Norse: Aegishjalmur, the sign that terrifies"],
	["h_tezca", "Mirror-Mask of Tezcatlipoca", "epic", "head", "", "", {"thunder": 0.10}, "Aztec: the smoking mirror"],
	["h_hades", "Helm of Hades", "legendary", "head", "", "", {"dash_cd": 0.10, "armor": 0.05}, "Greek: the cap of the unseen"],
	["h_minos", "Crown of Minos", "legendary", "head", "", "", {"damage": 0.08, "crit": 0.06}, "Greek: the judge of the dead"],
	# --- torso
	["t_boar", "Hide of the Erymanthian Boar", "common", "torso", "", "", {"armor": 0.03}, "Greek: Heracles' fourth labour"],
	["t_osiris", "Linen of Osiris", "common", "torso", "", "", {"max_health": 0.05}, "Egyptian: the wrappings of the risen king"],
	["t_achilles", "Breastplate of Achilles", "rare", "torso", "", "", {"armor": 0.05}, "Greek: hammered by Hephaestus"],
	["t_beowulf", "Mail of Beowulf", "rare", "torso", "", "", {"max_health": 0.08}, "Old English: Weland's work"],
	["t_fleece", "Golden Fleece", "epic", "torso", "", "", {"lifesteal": 0.015, "max_health": 0.05}, "Greek: sought by Jason and the Argonauts"],
	["t_nessus", "Shirt of Nessus", "epic", "torso", "", "", {"burn": 3.0}, "Greek: the centaur's poisoned gift"],
	["t_nemean", "Nemean Lion's Hide", "legendary", "torso", "", "", {"armor": 0.10}, "Greek: no blade could cut it"],
	["t_karna", "Kavacha of Karna", "legendary", "torso", "", "", {"armor": 0.06, "max_health": 0.10}, "Indian: the armour he was born in"],
	# --- arms
	["m_heracles", "Bracers of Heracles", "common", "arm", "", "", {"damage": 0.04}, "Greek: the strongest of heroes"],
	["m_hector", "Vambrace of Hector", "common", "arm", "", "", {"attack_speed": 0.04}, "Greek: Troy's defender"],
	["m_hermes", "Gloves of Hermes", "rare", "arm", "", "", {"attack_speed": 0.07}, "Greek: the quickest hands on Olympus"],
	["m_pollux", "Cestus of Pollux", "rare", "arm", "", "", {"damage": 0.07}, "Greek: the boxer twin"],
	["m_jarn", "Jarngreipr", "epic", "arm", "", "", {"thunder": 0.12}, "Norse: Thor's iron gloves"],
	["m_arachne", "Sleeves of Arachne", "epic", "arm", "", "", {"echo": 0.10}, "Greek: the weaver who beat a goddess"],
	["m_hephaestus", "Gauntlets of Hephaestus", "legendary", "arm", "", "", {"damage": 0.10, "burn": 3.0}, "Greek: the smith-god's own"],
	["m_nuada", "Silver Hand of Nuada", "legendary", "arm", "", "", {"attack_speed": 0.08, "echo": 0.06}, "Irish: the king's hand of silver"],
	# --- pants
	["p_orion", "Belt of Orion", "common", "pants", "", "", {"move_speed": 0.04}, "Greek: the hunter in the stars"],
	["p_gilgamesh", "Kilt of Gilgamesh", "common", "pants", "", "", {"max_health": 0.05}, "Mesopotamian: two parts god"],
	["p_hippolyta", "Girdle of Hippolyta", "rare", "pants", "", "", {"damage": 0.06}, "Greek: the Amazon queen's war-belt"],
	["p_enkidu", "Loincloth of Enkidu", "rare", "pants", "", "", {"lifesteal": 0.015}, "Mesopotamian: the wild man"],
	["p_aphrodite", "Cestus of Aphrodite", "epic", "pants", "", "", {"crit": 0.07}, "Greek: the embroidered girdle"],
	["p_oya", "Sash of Oya", "epic", "pants", "", "", {"move_speed": 0.05, "dash_cd": 0.06}, "Yoruba: the storm wind"],
	["p_megin", "Megingjord", "legendary", "pants", "", "", {"damage": 0.12}, "Norse: the belt that doubles Thor's strength"],
	["p_morrigan", "Sash of the Morrigan", "legendary", "pants", "", "", {"crit": 0.07, "lifesteal": 0.015}, "Irish: the crow over the battlefield"],
	# --- legs
	["l_theseus", "Sandals of Theseus", "common", "legs", "", "", {"move_speed": 0.04}, "Greek: found beneath a stone"],
	["l_ajax", "Greaves of Telamon", "common", "legs", "", "", {"armor": 0.03}, "Greek: the Argonaut's greaves"],
	["l_league", "Seven-League Boots", "rare", "legs", "", "", {"move_speed": 0.07}, "Folk tale: seven leagues a step"],
	["l_perseus", "Boots of Perseus", "rare", "legs", "", "", {"dash_cd": 0.08}, "Greek: lent by the nymphs"],
	["l_vidar", "Shoe of Vidar", "epic", "legs", "", "", {"damage": 0.05, "dash_cd": 0.06}, "Norse: the shoe that tears the wolf's jaw"],
	["l_hermod", "Spurs of Hermod", "epic", "legs", "", "", {"move_speed": 0.05, "armor": 0.03}, "Norse: rode to Hel and back"],
	["l_talaria", "Talaria", "legendary", "legs", "", "", {"move_speed": 0.09, "dash_cd": 0.10}, "Greek: the winged sandals of Hermes"],
	["l_achilles", "Greaves of Achilles", "legendary", "legs", "", "", {"armor": 0.06, "move_speed": 0.05}, "Greek: they guarded all but his heel"],

	# --- weapon relics: commons and rares sharpen the weapon; the epics and legendaries change how it fights
	["w_sword_hrunting", "Hrunting's Edge", "common", "weapon", "sword", "", {"damage": 0.06}, "Old English: lent to Beowulf"],
	["w_sword_joyeuse", "Joyeuse Hilt", "common", "weapon", "sword", "", {"crit": 0.04}, "French: Charlemagne's sword"],
	["w_sword_gram", "Shard of Gram", "rare", "weapon", "sword", "", {"damage": 0.09}, "Norse: Sigurd's sword, reforged"],
	["w_sword_caladbolg", "Caladbolg", "rare", "weapon", "sword", "", {"range": 0.10}, "Irish: the hard-cleaver"],
	["w_sword_kusanagi", "Kusanagi", "epic", "weapon", "sword", "", {"sp_windcut": 0.7}, "Japanese: the grass-cutter from the serpent's tail"],
	["w_sword_durendal", "Durendal", "epic", "weapon", "sword", "", {"sp_riposte": 1.0}, "French: Roland's unbreakable blade"],
	["w_sword_excalibur", "Excalibur", "legendary", "weapon", "sword", "", {"damage": 0.12, "lifesteal": 0.02}, "Arthurian: from the Lady of the Lake"],
	["w_sword_solais", "Claiomh Solais", "legendary", "weapon", "sword", "", {"crit": 0.08, "sp_radiance": 0.6}, "Irish: the sword of light"],

	["w_spear_achilles", "Ash of Pelion", "common", "weapon", "spear", "", {"range": 0.08}, "Greek: Achilles' spear-shaft"],
	["w_spear_ares", "Pike of Ares", "common", "weapon", "spear", "", {"damage": 0.06}, "Greek: the war god's"],
	["w_spear_areadbhar", "Areadbhar", "rare", "weapon", "spear", "", {"damage": 0.09}, "Irish: the slaughterer, kept in a cauldron"],
	["w_spear_trident", "Prong of Poseidon", "rare", "weapon", "spear", "", {"special_cd": 0.10}, "Greek: the earth-shaker's trident"],
	["w_spear_gaebolg", "Gae Bolg", "epic", "weapon", "spear", "", {"sp_barbs": 4.0}, "Irish: Cu Chulainn's barbed spear"],
	["w_spear_lugh", "Spear of Lugh", "epic", "weapon", "spear", "", {"sp_reach": 0.35}, "Irish: it hungered for battle"],
	["w_spear_gungnir", "Gungnir", "legendary", "weapon", "spear", "", {"damage": 0.12, "sp_gungnir": 0.8}, "Norse: Odin's spear never misses"],
	["w_spear_trishula", "Trishula", "legendary", "weapon", "spear", "", {"range": 0.10, "damage": 0.08}, "Hindu: Shiva's trident"],

	["w_hammer_sucellus", "Mallet of Sucellus", "common", "weapon", "hammer", "", {"damage": 0.06}, "Gaulish: the good striker"],
	["w_hammer_dagda", "Club of the Dagda", "common", "weapon", "hammer", "", {"range": 0.08}, "Irish: one end kills, the other revives"],
	["w_hammer_sharur", "Sharur", "rare", "weapon", "hammer", "", {"damage": 0.09}, "Sumerian: Ninurta's talking mace"],
	["w_hammer_vajra", "Head of the Vajra", "rare", "weapon", "hammer", "", {"special_cd": 0.10}, "Vedic: Indra's diamond club"],
	["w_hammer_bhima", "Mace of Bhima", "epic", "weapon", "hammer", "", {"sp_quake": 0.5}, "Indian: the strongest Pandava"],
	["w_hammer_kanabo", "Oni Kanabo", "epic", "weapon", "hammer", "", {"sp_sunder": 0.08}, "Japanese: the demon's iron club"],
	["w_hammer_mjolnir", "Mjolnir", "legendary", "weapon", "hammer", "", {"damage": 0.12, "sp_storm": 3.0}, "Norse: Thor's hammer"],
	["w_hammer_perun", "Axe of Perun", "legendary", "weapon", "hammer", "", {"special_cd": 0.12, "damage": 0.08}, "Slavic: the thunderer's weapon"],

	["w_bow_odysseus", "Bow of Odysseus", "common", "weapon", "bow", "", {"damage": 0.06}, "Greek: none other could string it"],
	["w_bow_artemis", "Bow of Artemis", "common", "weapon", "bow", "", {"pierce": 1.0}, "Greek: the huntress"],
	["w_bow_heracles", "Bow of Heracles", "rare", "weapon", "bow", "", {"damage": 0.09}, "Greek: it decided the Trojan war"],
	["w_bow_failnot", "Fail-not", "rare", "weapon", "bow", "", {"pierce": 1.0, "damage": 0.04}, "Arthurian: Tristan's bow"],
	["w_bow_pinaka", "Pinaka", "epic", "weapon", "bow", "", {"sp_split": 0.4}, "Hindu: Shiva's bow"],
	["w_bow_sharanga", "Sharanga", "epic", "weapon", "bow", "", {"sp_mark": 0.4}, "Hindu: Vishnu's bow"],
	["w_bow_gandiva", "Gandiva", "legendary", "weapon", "bow", "", {"proj_count": 1.0, "damage": 0.08}, "Indian: Arjuna's bow"],
	["w_bow_apollo", "Silver Bow of Apollo", "legendary", "weapon", "bow", "", {"damage": 0.10, "sp_plague": 5.0}, "Greek: its arrows brought plague"],

	["w_gun_prometheus", "Spark of Prometheus", "common", "weapon", "gun", "", {"damage": 0.06}, "Greek: the stolen fire"],
	["w_gun_perun", "Bolt of Perun", "common", "weapon", "gun", "", {"attack_speed": 0.05}, "Slavic: the thunderer's stone"],
	["w_gun_agni", "Fire of Agni", "rare", "weapon", "gun", "", {"damage": 0.09}, "Vedic: the fire that carries offerings"],
	["w_gun_thunderbird", "Thunderbird Feather", "rare", "weapon", "gun", "", {"attack_speed": 0.08}, "North American: wings of thunder"],
	["w_gun_vajra", "Vajra", "epic", "weapon", "gun", "", {"sp_bolt": 1.2}, "Vedic: the thunderbolt"],
	["w_gun_keraunos", "Keraunos", "epic", "weapon", "gun", "", {"sp_static": 1.5}, "Greek: Zeus' thunderbolt"],
	["w_gun_brahmastra", "Brahmastra", "legendary", "weapon", "gun", "", {"damage": 0.12, "proj_count": 1.0}, "Hindu: the creator's weapon"],
	["w_gun_sudarshana", "Sudarshana Chakra", "legendary", "weapon", "gun", "", {"attack_speed": 0.06, "sp_chakra": 14.0}, "Hindu: Vishnu's spinning disc"],

	["w_daggers_medea", "Knife of Medea", "common", "weapon", "daggers", "", {"damage": 0.06}, "Greek: the sorceress of Colchis"],
	["w_daggers_loki", "Fang of Loki", "common", "weapon", "daggers", "", {"attack_speed": 0.05}, "Norse: the trickster's"],
	["w_daggers_carnwennan", "Carnwennan", "rare", "weapon", "daggers", "", {"crit": 0.06}, "Arthurian: the little white-hilt"],
	["w_daggers_hecate", "Athame of Hecate", "rare", "weapon", "daggers", "", {"lifesteal": 0.015}, "Greek: the goddess of crossroads"],
	["w_daggers_harpe", "Harpe", "epic", "weapon", "daggers", "", {"sp_execute": 1.5}, "Greek: the sickle that took Medusa's head"],
	["w_daggers_baldr", "Mistletoe of Baldr", "epic", "weapon", "daggers", "", {"sp_mistletoe": 2.0}, "Norse: the only thing that could kill him"],
	["w_daggers_fragarach", "Fragarach", "legendary", "weapon", "daggers", "", {"damage": 0.12, "sp_answer": 1.5}, "Irish: the answerer"],
	["w_daggers_kris", "Kris of Mpu Gandring", "legendary", "weapon", "daggers", "", {"lifesteal": 0.02, "attack_speed": 0.08}, "Javanese: the cursed kris"],

	["w_claws_roc", "Talons of the Roc", "common", "weapon", "claws", "", {"damage": 0.06}, "Arabian: the bird that carries elephants"],
	["w_claws_sphinx", "Claws of the Sphinx", "common", "weapon", "claws", "", {"attack_speed": 0.05}, "Egyptian and Greek: the riddler"],
	["w_claws_cerberus", "Fangs of Cerberus", "rare", "weapon", "claws", "", {"burn": 3.0}, "Greek: the hound of the underworld"],
	["w_claws_garmr", "Claws of Garmr", "rare", "weapon", "claws", "", {"lifesteal": 0.015}, "Norse: the hound before Hel's gate"],
	["w_claws_garuda", "Talons of Garuda", "epic", "weapon", "claws", "", {"sp_frenzy": 0.06}, "Hindu: king of birds"],
	["w_claws_nemean", "Claws of the Nemean Lion", "epic", "weapon", "claws", "", {"sp_maul": 0.6}, "Greek: the lion's own claws cut its hide"],
	["w_claws_fenrir", "Fangs of Fenrir", "legendary", "weapon", "claws", "", {"damage": 0.12, "lifesteal": 0.015}, "Norse: the wolf that swallows Odin"],
	["w_claws_chimera", "Claws of the Chimera", "legendary", "weapon", "claws", "", {"burn": 5.0, "sp_chimera": 8.0}, "Greek: lion, goat and serpent"],

	# --- sets: four pieces each, dropping only while their weapon is carried
	["s_pen_head", "Crown of Pendragon", "set", "head", "sword", "pendragon", {"max_health": 0.04}, "Arthurian"],
	["s_pen_torso", "Mail of Pendragon", "set", "torso", "sword", "pendragon", {"armor": 0.04}, "Arthurian"],
	["s_pen_arm", "Gauntlet of Pendragon", "set", "arm", "sword", "pendragon", {"damage": 0.04}, "Arthurian"],
	["s_pen_legs", "Greaves of Pendragon", "set", "legs", "sword", "pendragon", {"move_speed": 0.03}, "Arthurian"],
	["s_odin_head", "Hood of the Wanderer", "set", "head", "spear", "allfather", {"crit": 0.03}, "Norse"],
	["s_odin_amulet", "Valknut of the Allfather", "set", "amulet", "spear", "allfather", {"max_health": 0.04}, "Norse"],
	["s_odin_torso", "Cloak of the Allfather", "set", "torso", "spear", "allfather", {"armor": 0.04}, "Norse"],
	["s_odin_pants", "Girdle of the Allfather", "set", "pants", "spear", "allfather", {"damage": 0.04}, "Norse"],
	["s_thor_head", "Helm of the Thunderer", "set", "head", "hammer", "thunderer", {"max_health": 0.04}, "Norse"],
	["s_thor_arm", "Grip of the Thunderer", "set", "arm", "hammer", "thunderer", {"damage": 0.04}, "Norse"],
	["s_thor_torso", "Mail of the Thunderer", "set", "torso", "hammer", "thunderer", {"armor": 0.04}, "Norse"],
	["s_thor_ring", "Ring of the Thunderer", "set", "ring", "hammer", "thunderer", {"crit": 0.03}, "Norse"],
	["s_art_head", "Circlet of the Huntress", "set", "head", "bow", "huntress", {"crit": 0.03}, "Greek"],
	["s_art_torso", "Tunic of the Huntress", "set", "torso", "bow", "huntress", {"max_health": 0.04}, "Greek"],
	["s_art_pants", "Girdle of the Huntress", "set", "pants", "bow", "huntress", {"damage": 0.04}, "Greek"],
	["s_art_legs", "Buskins of the Huntress", "set", "legs", "bow", "huntress", {"move_speed": 0.03}, "Greek"],
	["s_pro_amulet", "Chain of Prometheus", "set", "amulet", "gun", "firethief", {"max_health": 0.04}, "Greek"],
	["s_pro_arm", "Fennel Stalk of Prometheus", "set", "arm", "gun", "firethief", {"damage": 0.04}, "Greek"],
	["s_pro_ring", "Rock-Ring of Prometheus", "set", "ring", "gun", "firethief", {"attack_speed": 0.03}, "Greek"],
	["s_pro_legs", "Sandals of Prometheus", "set", "legs", "gun", "firethief", {"move_speed": 0.03}, "Greek"],
	["s_nyx_head", "Veil of Nyx", "set", "head", "daggers", "nyx", {"crit": 0.03}, "Greek"],
	["s_nyx_amulet", "Star of Nyx", "set", "amulet", "daggers", "nyx", {"damage": 0.04}, "Greek"],
	["s_nyx_ring", "Moon-Ring of Nyx", "set", "ring", "daggers", "nyx", {"attack_speed": 0.03}, "Greek"],
	["s_nyx_pants", "Shroud of Nyx", "set", "pants", "daggers", "nyx", {"dash_cd": 0.04}, "Greek"],
	["s_wolf_head", "Wolf-Head of the Ulfhednar", "set", "head", "claws", "ulfhednar", {"max_health": 0.04}, "Norse"],
	["s_wolf_torso", "Wolf-Pelt of the Ulfhednar", "set", "torso", "claws", "ulfhednar", {"armor": 0.04}, "Norse"],
	["s_wolf_arm", "Wolf-Paws of the Ulfhednar", "set", "arm", "claws", "ulfhednar", {"damage": 0.04}, "Norse"],
	["s_wolf_legs", "Wolf-Legs of the Ulfhednar", "set", "legs", "claws", "ulfhednar", {"move_speed": 0.03}, "Norse"],
	["s_pen_amulet", "Torc of Pendragon", "set", "amulet", "sword", "pendragon", {"max_health": 0.04}, "Arthurian"],
	["s_pen_pants", "Sword-Belt of Pendragon", "set", "pants", "sword", "pendragon", {"damage": 0.04}, "Arthurian"],
	["s_odin_arm", "Arm-Ring of the Allfather", "set", "arm", "spear", "allfather", {"damage": 0.04}, "Norse"],
	["s_odin_legs", "Boots of the Wanderer", "set", "legs", "spear", "allfather", {"move_speed": 0.03}, "Norse"],
	["s_thor_pants", "Belt of the Thunderer", "set", "pants", "hammer", "thunderer", {"damage": 0.04}, "Norse"],
	["s_thor_legs", "Boots of the Thunderer", "set", "legs", "hammer", "thunderer", {"move_speed": 0.03}, "Norse"],
	["s_art_arm", "Bracer of the Huntress", "set", "arm", "bow", "huntress", {"attack_speed": 0.03}, "Greek"],
	["s_art_ring", "Silver Ring of the Huntress", "set", "ring", "bow", "huntress", {"crit": 0.03}, "Greek"],
	["s_pro_head", "Brow of Prometheus", "set", "head", "gun", "firethief", {"crit": 0.03}, "Greek"],
	["s_pro_torso", "Mail of Prometheus", "set", "torso", "gun", "firethief", {"armor": 0.04}, "Greek"],
	["s_nyx_torso", "Robe of Nyx", "set", "torso", "daggers", "nyx", {"armor": 0.04}, "Greek"],
	["s_nyx_legs", "Silent Steps of Nyx", "set", "legs", "daggers", "nyx", {"move_speed": 0.03}, "Greek"],
	["s_wolf_amulet", "Fang-Torc of the Ulfhednar", "set", "amulet", "claws", "ulfhednar", {"max_health": 0.04}, "Norse"],
	["s_wolf_ring", "Bone-Ring of the Ulfhednar", "set", "ring", "claws", "ulfhednar", {"lifesteal": 0.01}, "Norse"],
	# --- pairs: two pieces any hero can find, worth wearing together
	["c_huginn", "Band of Huginn", "set", "ring", "", "thought", {"crit": 0.03}, "Norse: Thought, the raven who flies out each dawn"],
	["c_muninn", "Band of Muninn", "set", "ring", "", "thought", {"special_cd": 0.05}, "Norse: Memory, the raven Odin fears for most"],
	["c_sol", "Amulet of Sol", "set", "amulet", "", "sunmoon", {"max_health": 0.04}, "Norse: the sun, driving her chariot ahead of the wolf"],
	["c_mani", "Ring of Mani", "set", "ring", "", "sunmoon", {"armor": 0.03}, "Norse: the moon, her brother, chased by the other wolf"],
	["c_castor", "Bracer of Castor", "set", "arm", "", "twins", {"damage": 0.04}, "Greek: the mortal twin, tamer of horses"],
	["c_pollux", "Bracer of Pollux", "set", "arm", "", "twins", {"attack_speed": 0.04}, "Greek: the immortal twin, who shared his godhood"],
]

## set id -> name, 2-piece and 4-piece bonuses, the spirit the full set summons and its colour.
## Sets: (2) a stat, (4) a power of their own, (6) a huge one. Pairs have only a (2). spirit: named on the card when a tier summons one.
const SETS: Dictionary = {
	"pendragon": {"name": "Regalia of Pendragon", "two": {"damage": 0.06}, "four": {"ghost": 1.0, "lifesteal": 0.01}, "six": {"set_pendragon": 4.0}, "spirit": "a spectral knight of the Round Table", "color": Color(0.6, 0.85, 1.0)},
	"allfather": {"name": "Raiment of the Allfather", "two": {"range": 0.06}, "four": {"set_ravens": 0.25}, "six": {"set_allfather": 3.5}, "spirit": "", "color": Color(0.55, 0.6, 1.0)},
	"thunderer": {"name": "Regalia of the Thunderer", "two": {"special_cd": 0.08}, "four": {"thunder": 0.20}, "six": {"set_thunderer": 3.0}, "spirit": "", "color": Color(0.5, 0.8, 1.0)},
	"huntress": {"name": "Garb of the Huntress", "two": {"pierce": 1.0}, "four": {"set_volley": 3.0}, "six": {"set_huntress": 3.5}, "spirit": "", "color": Color(0.85, 0.95, 1.0)},
	"firethief": {"name": "Bonds of the Fire-Thief", "two": {"attack_speed": 0.05}, "four": {"burn": 6.0}, "six": {"set_firethief": 3.0}, "spirit": "", "color": Color(1.0, 0.6, 0.25)},
	"nyx": {"name": "Mantle of Nyx", "two": {"crit": 0.04}, "four": {"set_veil": 0.03}, "six": {"set_nyx": 4.0}, "spirit": "", "color": Color(0.7, 0.45, 1.0)},
	"ulfhednar": {"name": "Pelts of the Ulfhednar", "two": {"attack_speed": 0.05}, "four": {"set_berserk": 0.4}, "six": {"set_ulfhednar": 0.4}, "spirit": "", "color": Color(0.75, 1.0, 0.85)},
	"thought": {"name": "Thought and Memory", "two": {"pair_thought": 0.6}, "four": {}, "six": {}, "spirit": "", "color": Color(0.6, 0.7, 1.0)},
	"sunmoon": {"name": "Sun and Moon", "two": {"pair_sunmoon": 0.5}, "four": {}, "six": {}, "spirit": "", "color": Color(1.0, 0.9, 0.55)},
	"twins": {"name": "The Dioscuri", "two": {"pair_twins": 0.25}, "four": {}, "six": {}, "spirit": "", "color": Color(0.85, 0.85, 1.0)},
}

## Shards to enshrine a relic at the hub's Reliquary (paid once; after that it can be worn into any run for free).
const ENSHRINE_COST: Dictionary = {"common": 60, "rare": 120, "epic": 220, "set": 220, "legendary": 400}

## How many pieces a set has (6, or 2 for a pair).
static func set_size(set_id: String) -> int:
	return 6 if not (SETS[set_id].six as Dictionary).is_empty() else 2


## Weapon-only stats each weapon actually honours (tests catch dead relics; EFFECT_STATS work with every weapon).
const WEAPON_STATS: Dictionary = {
	"sword": ["damage", "range", "crit", "lifesteal", "sp_windcut", "sp_riposte", "sp_radiance"],
	"spear": ["range", "damage", "special_cd", "sp_barbs", "sp_reach", "sp_gungnir"],
	"hammer": ["damage", "special_cd", "range", "sp_quake", "sp_sunder", "sp_storm"],
	"bow": ["damage", "pierce", "proj_count", "sp_split", "sp_mark", "sp_plague"],
	"gun": ["damage", "attack_speed", "proj_count", "sp_bolt", "sp_static", "sp_chakra"],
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
		if SLOT_KIND[s] == kind:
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
		elif k == "lifesteal":   # whole percents would show 1.5% as 2%
			parts.append("heal %s%% of damage dealt" % String.num(float(mods[k]) * 100.0, 1))
		else:
			parts.append(TreeData.describe({k: mods[k]}))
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

static func set_count(equipped: Dictionary, set_id: String) -> int:
	var n := 0
	for s in equipped:
		if get_def(equipped[s] as String).get("set", "") == set_id:
			n += 1
	return n
