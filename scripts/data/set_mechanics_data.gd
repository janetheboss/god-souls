class_name SetMechanicsData
extends RefCounted
## Tunable numbers for the nine set-equipment sets (RelicsData.SETS lists the pieces and tier stats; SetEffects runs them).
## One meter per set: gains per event, cap 100, decay outside combat. An ultimate (F) spends it; C summons for the summoner sets.

## set id -> its meter. gain keys: hit, heavy, crit, kill, elite_kill, boss_hit, hurt (per 1% max health lost), parry,
## dash_through, crowd (3+ foes in one hit), poison, burning_hit, burning_kill, minion_kill. decay: per second after `idle` s without combat.
const METERS: Dictionary = {
	"berserker": {"name": "Rage", "color": Color(1.0, 0.15, 0.12), "gain": {"hit": 2.0, "kill": 4.0, "hurt": 1.5}, "decay": 4.0, "idle": 4.0, "hurt_cd": 0.5},
	"cyber": {"name": "Overcharge", "color": Color(0.3, 0.75, 1.0), "gain": {"hit": 3.0, "heavy": 6.0, "crit": 4.0, "parry": 12.0, "dash_through": 5.0}, "decay": 5.0, "idle": 4.0},
	"dragon": {"name": "Dragon's Fury", "color": Color(1.0, 0.45, 0.12), "gain": {"hit": 3.0, "heavy": 6.0, "burning_hit": 2.0, "poison": 5.0, "burning_kill": 5.0, "elite_kill": 10.0, "boss_hit": 4.0}, "decay": 3.0, "idle": 5.0},
	"demon": {"name": "Soul Energy", "color": Color(0.7, 0.3, 1.0), "gain": {"hit": 3.0, "heavy": 6.0, "crit": 5.0, "minion_kill": 5.0, "elite_kill": 10.0, "boss_hit": 4.0}, "decay": 0.0, "idle": 0.0},
	"revenant": {"name": "Soul Dominion", "color": Color(0.45, 1.0, 0.6), "gain": {"hit": 3.0, "heavy": 7.0, "kill": 5.0, "elite_kill": 15.0, "boss_hit": 4.0}, "decay": 0.0, "idle": 0.0},
	"metal": {"name": "Riff Energy", "color": Color(0.85, 0.3, 0.9), "gain": {"hit": 3.0, "heavy": 6.0, "crowd": 5.0, "kill": 5.0}, "decay": 3.0, "idle": 5.0},
}
const METER_CAP := 100.0

## Transformations and ultimates: duration, cooldown, what they cost (0 = only the cooldown) and the stats they add while active.
const ULTS: Dictionary = {
	"holy": {"name": "Saint of the Dead", "dur": 10.0, "cd": 30.0, "offerings": 3, "mods": {"damage": 0.40, "attack_speed": 0.25, "range": 0.30}},
	"dragon": {"name": "Primal Dragon Ascension", "dur": 12.0, "cd": 30.0, "meter": 100.0, "mods": {"damage": 0.40, "attack_speed": 0.25, "move_speed": 0.20}},
	"demon": {"name": "Army of the Damned", "dur": 15.0, "cd": 45.0, "mods": {"minion_dmg": 0.40, "minion_as": 0.30}},
	"berserker": {"name": "Dread Beast Unleashed", "dur": 8.0, "cd": 25.0, "meter": 100.0, "mods": {"armor": 0.30, "damage": 0.25, "attack_speed": 0.20}},
	"cyber": {"name": "Storm of the Shattered Blade", "dur": 10.0, "cd": 25.0, "meter": 100.0, "mods": {"damage": 0.40, "attack_speed": 0.35, "move_speed": 0.25, "range": 0.25}},
	"metal": {"name": "Symphony of Destruction", "dur": 12.0, "cd": 30.0, "meter": 100.0, "mods": {"damage": 0.40, "attack_speed": 0.30, "move_speed": 0.25}, "extend": 0.5, "extend_max": 3.0},
	"revenant": {"name": "Emperor of the Dead", "dur": 12.0, "cd": 45.0, "mods": {"minion_dmg": 0.40}},
	"wildhunt": {"name": "Call of the Wild", "dur": 12.0, "cd": 45.0, "mods": {"damage": 0.20, "minion_dmg": 0.30}},
}
## Dragon Breath (Fury at 100 with 2-5 pieces): spends the meter.
const BREATH := {"mult": 3.0, "mult4": 4.0, "range": 260.0, "arc": 70.0, "burn_s": 5.0}
## Burn and poison: fractions of the weapon's damage per second (configurable status damage).
## The spec proposed 3% a second; at the spear's 23 damage that is 0.7/s against 80-380 health foes, so it starts at 30%.
const BURN_FRAC := 0.30
const POISON_FRAC := 0.25
const STATUS_S := 5.0

## Holy Corpse
const HOLY := {"stacks": 5, "mult": 2.5, "mult4": 3.5, "stack_dmg4": 0.04, "wound": 0.15, "wound4": 0.25, "wound_s": 5.0, "wound_s4": 7.0,
	"heal4": 0.03, "pierce_heal": 0.02, "pierce_heal_cap": 0.08, "range": 300.0, "width": 40.0}
## Berserker
const RAGE := {"regen_at": 50.0, "regen": 0.01, "regen_every": 2.0, "dr_at": 75.0, "dr": 0.10, "ult_heal": 0.03}
## Cyber Samurai: a dash that meets an enemy blow within this many seconds of starting is a perfect parry.
const PARRY_WINDOW := 0.12
const CYBER := {"every": 5, "slash": 0.6, "counter": 2.0, "storm_every": 3, "storm_mult": 2.5}
## Metalhead
const RIFF := {"every": 3, "wave": 0.6, "wave_r": 150.0, "chain_step": 0.02, "chain_max": 0.20, "bolt_every": 5, "bolt": 1.2}
## Tempest Barrage (in place of the bow's Arrow Storm while the set is worn)
const TEMPEST := {"dur": 2.6, "rate": 0.07, "mult": 0.45, "pierce_chance": 0.3, "slow": 0.5, "storm_hits": 5, "boss_hit_cap": 8,
	"grenade_every": 2.5, "grenade": 1.4, "grenade_r": 90.0}

## Allies: every summon and pet is a row here, run by one Ally class. ai: melee, ranged, charger, support.
const ALLIES: Dictionary = {
	"imp": {"name": "Imp", "ai": "melee", "hp": 30.0, "dmg": 5.0, "rate": 0.45, "speed": 260.0, "range": 34.0, "cost": 20.0, "dur": 15.0, "color": Color(1.0, 0.35, 0.2), "size": 11.0, "tier": 1},
	"void_lord": {"name": "Void Lord", "ai": "ranged", "hp": 70.0, "dmg": 12.0, "rate": 1.4, "speed": 120.0, "range": 320.0, "cost": 50.0, "dur": 20.0, "color": Color(0.55, 0.2, 0.95), "size": 18.0, "tier": 2, "hole": true},
	"succubus": {"name": "Succubus", "ai": "support", "hp": 55.0, "dmg": 6.0, "rate": 1.0, "speed": 180.0, "range": 260.0, "cost": 40.0, "dur": 20.0, "color": Color(0.95, 0.3, 0.6), "size": 14.0, "tier": 2},
	"dread_knight": {"name": "Dread Knight", "ai": "charger", "hp": 140.0, "dmg": 22.0, "rate": 1.6, "speed": 170.0, "range": 40.0, "cost": 60.0, "dur": 20.0, "color": Color(0.35, 0.1, 0.15), "size": 20.0, "tier": 3},
	"soldier": {"name": "Soulbound Soldier", "ai": "melee", "hp": 45.0, "dmg": 7.0, "rate": 0.6, "speed": 230.0, "range": 36.0, "cost": 20.0, "dur": 18.0, "color": Color(0.45, 1.0, 0.6), "size": 13.0, "tier": 1},
	"executioner": {"name": "Iron Executioner", "ai": "melee", "hp": 110.0, "dmg": 20.0, "rate": 1.5, "speed": 140.0, "range": 48.0, "cost": 50.0, "dur": 18.0, "color": Color(0.3, 0.3, 0.35), "size": 19.0, "tier": 2},
	"wraith": {"name": "Soul Wraith", "ai": "ranged", "hp": 40.0, "dmg": 8.0, "rate": 0.9, "speed": 200.0, "range": 300.0, "cost": 35.0, "dur": 18.0, "color": Color(0.6, 0.4, 1.0), "size": 12.0, "tier": 2},
	"guardian": {"name": "Abyssal Guardian", "ai": "charger", "hp": 200.0, "dmg": 26.0, "rate": 1.4, "speed": 160.0, "range": 50.0, "cost": 0.0, "dur": 12.0, "color": Color(0.2, 0.9, 0.5), "size": 24.0, "tier": 3},
	"bat": {"name": "Shadow Bat", "ai": "ranged", "hp": 35.0, "dmg": 5.0, "rate": 0.8, "speed": 300.0, "range": 280.0, "color": Color(0.4, 0.3, 0.6), "size": 10.0, "pet": true, "respawn": 12.0, "fly": true},
	"hound": {"name": "Guardian Hound", "ai": "charger", "hp": 90.0, "dmg": 10.0, "rate": 1.2, "speed": 280.0, "range": 38.0, "color": Color(0.55, 0.4, 0.25), "size": 15.0, "pet": true, "respawn": 15.0, "knock": 260.0},
	"double": {"name": "a second you", "ai": "melee", "hp": 80.0, "dmg": 9.0, "rate": 0.5, "speed": 340.0, "range": 40.0, "color": Color(0.9, 0.75, 0.3), "size": 21.0},
	"spider": {"name": "a child of the Loom Mother", "ai": "melee", "hp": 45.0, "dmg": 7.0, "rate": 0.6, "speed": 300.0, "range": 34.0, "color": Color(0.7, 0.5, 0.85), "size": 12.0, "curse": true},
	"loom_mother": {"name": "The Loom Mother", "ai": "charger", "hp": 420.0, "dmg": 110.0, "rate": 0.9, "speed": 270.0, "range": 70.0, "color": Color(0.75, 0.45, 0.95), "size": 38.0, "curse": true, "knock": 120.0},
	"crow": {"name": "Spirit Crow", "ai": "ranged", "hp": 30.0, "dmg": 7.0, "rate": 1.0, "speed": 320.0, "range": 320.0, "color": Color(0.5, 0.8, 1.0), "size": 10.0, "pet": true, "respawn": 15.0, "fly": true, "pierce": 2, "mark": true},
	"fox": {"name": "Emerald Fox", "ai": "melee", "hp": 60.0, "dmg": 8.0, "rate": 0.6, "speed": 300.0, "range": 34.0, "color": Color(0.3, 1.0, 0.55), "size": 12.0, "pet": true, "respawn": 15.0, "curse": true},
}
## Summoner sets: what C can raise at each tier, the active-summon cap per tier, and what the ultimate calls in (it ignores the cap).
const SUMMONER: Dictionary = {
	"demon": {"order": ["dread_knight", "void_lord", "succubus", "imp"], "unlock": {"imp": 1, "void_lord": 2, "succubus": 2, "dread_knight": 4},
		"cap": [0, 2, 4, 4], "army": ["imp", "imp", "imp", "void_lord", "succubus", "dread_knight"], "boss_bonus4": 0.15, "kill_refund4": 3.0, "kill_heal6": 0.02},
	"revenant": {"order": ["executioner", "wraith", "soldier"], "unlock": {"soldier": 1, "executioner": 2, "wraith": 2},
		"cap": [0, 2, 4, 4], "army": ["soldier", "soldier", "soldier", "executioner", "wraith", "guardian"]},
}
## Wild Hunt: pets per tier and the Pack Bond tiers (final values, not stacked).
const PACK: Dictionary = {"pets": [[], ["bat"], ["bat", "hound"], ["bat", "hound", "crow", "fox"]],
	"bond": [{}, {"damage": 0.05, "pet_dmg": 0.10}, {"damage": 0.10, "pet_dmg": 0.20, "attack_speed": 0.10}, {"damage": 0.20, "pet_dmg": 0.40, "attack_speed": 0.20}]}
## Minions only distract ordinary foes, and only for a while: bosses always chase the hero.
const AGGRO := {"range": 220.0, "max_s": 3.0, "rest_s": 2.0}
## Hard limits across every set.
const MAX_ALLIES := 8      # summons and pets outside an ultimate
const MAX_ALL := 12        # with an ultimate's army on top
const HEAL_PER_S_CAP := 0.08   # set healing (not lifesteal) may restore at most 8% of max health a second
