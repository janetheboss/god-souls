class_name HelpersData
extends RefCounted
## Everyone who may fight at his side, each a row run by one Ally class. ai: melee, ranged, charger, support, stand (behind his shoulder, untouchable; it
## is upon whoever comes within range of him with so many blows, one every beat, and rests rate s; wide: strikes all around; throws: from where it stands).
const ALLIES: Dictionary = {
	"imp": {"name": "Imp", "ai": "melee", "hp": 30.0, "dmg": 5.0, "rate": 0.45, "speed": 260.0, "range": 34.0, "dur": 15.0, "color": Color(1.0, 0.35, 0.2), "size": 11.0},
	"void_lord": {"name": "Void Lord", "ai": "ranged", "hp": 70.0, "dmg": 12.0, "rate": 1.4, "speed": 120.0, "range": 320.0, "dur": 20.0, "color": Color(0.55, 0.2, 0.95), "size": 18.0, "hole": true},
	"succubus": {"name": "Succubus", "ai": "support", "hp": 55.0, "dmg": 6.0, "rate": 1.0, "speed": 180.0, "range": 260.0, "dur": 20.0, "color": Color(0.95, 0.3, 0.6), "size": 14.0},
	"dread_knight": {"name": "Dread Knight", "ai": "charger", "hp": 140.0, "dmg": 22.0, "rate": 1.6, "speed": 170.0, "range": 40.0, "dur": 20.0, "color": Color(0.35, 0.1, 0.15), "size": 20.0},
	"soldier": {"name": "a soulbound soldier", "ai": "melee", "hp": 45.0, "dmg": 7.0, "rate": 0.6, "speed": 230.0, "range": 36.0, "dur": 18.0, "color": Color(0.45, 1.0, 0.6), "size": 13.0},
	"templar": {"name": "a knight of light", "ai": "melee", "hp": 80.0, "dmg": 8.0, "rate": 0.6, "speed": 280.0, "range": 46.0, "dur": 16.0, "color": Color(1.0, 0.84, 0.42), "size": 23.0, "model": "soldier", "tint": Color(1.75, 1.45, 0.9, 0.92), "knock": 90.0},
	"captain": {"name": "the captain of the order", "ai": "charger", "hp": 240.0, "dmg": 38.0, "rate": 1.3, "speed": 230.0, "range": 62.0, "dur": 16.0, "color": Color(1.0, 0.78, 0.35), "size": 30.0, "model": "guardian", "tint": Color(1.8, 1.45, 0.85, 0.94), "knock": 200.0},
	"executioner": {"name": "Iron Executioner", "ai": "melee", "hp": 110.0, "dmg": 20.0, "rate": 1.5, "speed": 140.0, "range": 48.0, "dur": 18.0, "color": Color(0.3, 0.3, 0.35), "size": 19.0},
	"wraith": {"name": "Soul Wraith", "ai": "ranged", "hp": 40.0, "dmg": 8.0, "rate": 0.9, "speed": 200.0, "range": 300.0, "dur": 18.0, "color": Color(0.6, 0.4, 1.0), "size": 12.0},
	"guardian": {"name": "Abyssal Guardian", "ai": "charger", "hp": 200.0, "dmg": 38.0, "rate": 1.4, "speed": 160.0, "range": 50.0, "dur": 12.0, "color": Color(0.2, 0.9, 0.5), "size": 24.0},
	"bat": {"name": "Shadow Bat", "ai": "ranged", "hp": 35.0, "dmg": 5.0, "rate": 0.8, "speed": 300.0, "range": 280.0, "color": Color(0.4, 0.3, 0.6), "size": 10.0, "fly": true},
	"hound": {"name": "Guardian Hound", "ai": "charger", "hp": 90.0, "dmg": 10.0, "rate": 1.2, "speed": 280.0, "range": 38.0, "color": Color(0.55, 0.4, 0.25), "size": 15.0, "knock": 260.0},
	"spirit": {"name": "a spirit of an old master", "ai": "melee", "hp": 90.0, "dmg": 9.0, "rate": 0.5, "speed": 340.0, "range": 42.0, "color": Color(1.0, 0.86, 0.45), "size": 21.0, "tall": 0.86},
	"abbot": {"name": "the spirit of the first master", "ai": "melee", "hp": 200.0, "dmg": 20.0, "rate": 0.75, "speed": 320.0, "range": 50.0, "color": Color(1.0, 0.78, 0.35), "size": 25.0, "wide": 105.0, "sway": "stun", "tall": 1.28},
	"elemental": {"name": "an elemental", "ai": "stand", "hp": 90.0, "dmg": 6.5, "blows": 6, "beat": 0.055, "rate": 0.75, "speed": 1100.0, "range": 280.0, "dur": 20.0, "color": Color(0.85, 0.88, 1.0), "size": 24.0, "el": "arcane"},
	"elemental_fire": {"name": "a fire elemental", "ai": "stand", "hp": 90.0, "dmg": 8.0, "blows": 8, "beat": 0.05, "rate": 0.8, "speed": 1100.0, "range": 280.0, "dur": 20.0, "color": Color(1.0, 0.45, 0.12), "size": 24.0, "el": "fire", "sway": "burn"},
	"elemental_frost": {"name": "an ice elemental", "ai": "stand", "hp": 90.0, "dmg": 34.0, "blows": 1, "beat": 0.2, "rate": 0.95, "speed": 900.0, "range": 280.0, "dur": 20.0, "color": Color(0.55, 0.85, 1.0), "size": 26.0, "el": "frost", "sway": "chill stun", "wide": 105.0, "knock": 160.0},
	"elemental_arcane": {"name": "an arcane elemental", "ai": "stand", "hp": 90.0, "dmg": 12.0, "rate": 0.3, "speed": 900.0, "range": 480.0, "dur": 20.0, "color": Color(0.56, 0.36, 1.0), "size": 23.0, "el": "arcane", "throws": true},
	"elemental_storm": {"name": "a thunder elemental", "ai": "stand", "hp": 90.0, "dmg": 4.0, "blows": 12, "beat": 0.035, "rate": 0.55, "speed": 1500.0, "range": 320.0, "dur": 20.0, "color": Color(1.0, 0.9, 0.35), "size": 24.0, "el": "storm", "leaps": 2},
	# what the elemental truly is, once a set calls it by its name. gift: its great power, every gift_s seconds (Ally._give)
	"stand_star": {"name": "Morning Star", "ai": "stand", "hp": 90.0, "dmg": 6.2, "blows": 22, "beat": 0.03, "rate": 0.5, "speed": 1700.0, "range": 340.0, "dur": 20.0, "color": Color(0.62, 0.5, 1.0), "size": 24.0, "el": "storm", "gift": "stop", "gift_s": 14.0, "gift_name": "TIME STOP"},
	"stand_dawn": {"name": "the Undoing Dawn", "ai": "stand", "hp": 90.0, "dmg": 4.0, "blows": 12, "beat": 0.045, "rate": 0.6, "speed": 1300.0, "range": 320.0, "dur": 20.0, "color": Color(1.0, 0.84, 0.35), "size": 24.0, "el": "arcane", "mend": 0.0025, "gift": "undo", "gift_s": 3.0, "gift_name": "UNDO"},
	"stand_fuse": {"name": "the Quiet Fuse", "ai": "stand", "hp": 90.0, "dmg": 6.0, "blows": 8, "beat": 0.05, "rate": 0.7, "speed": 1200.0, "range": 320.0, "dur": 20.0, "color": Color(1.0, 0.5, 0.2), "size": 24.0, "el": "fire", "bombs": true, "gift": "click", "gift_s": 6.0, "gift_name": "ALL BOMBS"},
	"stand_king": {"name": "the King Who Turns the Page", "ai": "stand", "hp": 90.0, "dmg": 42.0, "blows": 1, "beat": 0.2, "rate": 0.85, "speed": 1100.0, "range": 320.0, "dur": 20.0, "color": Color(0.55, 0.85, 1.0), "size": 26.0, "el": "frost", "sway": "chill stun", "wide": 120.0, "knock": 160.0, "gift": "skip", "gift_s": 12.0, "gift_name": "SKIP TIME"},
	"double": {"name": "a second you", "ai": "melee", "hp": 80.0, "dmg": 9.0, "rate": 0.5, "speed": 340.0, "range": 40.0, "color": Color(0.9, 0.75, 0.3), "size": 21.0},
	"spider": {"name": "a child of the Loom Mother", "ai": "melee", "hp": 45.0, "dmg": 7.0, "rate": 0.6, "speed": 300.0, "range": 34.0, "color": Color(0.7, 0.5, 0.85), "size": 12.0, "curse": true},
	"loom_mother": {"name": "The Loom Mother", "ai": "charger", "hp": 420.0, "dmg": 80.0, "rate": 0.9, "speed": 270.0, "range": 70.0, "color": Color(0.75, 0.45, 0.95), "size": 38.0, "curse": true, "knock": 120.0},
	"crow": {"name": "Spirit Crow", "ai": "ranged", "hp": 30.0, "dmg": 7.0, "rate": 1.0, "speed": 320.0, "range": 320.0, "color": Color(0.5, 0.8, 1.0), "size": 10.0, "fly": true, "pierce": 2, "mark": true},
	"pet_crow": {"name": "a crow", "model": "crow", "ai": "ranged", "hp": 110.0, "dmg": 9.0, "rate": 0.75, "speed": 360.0, "range": 340.0, "dur": 60.0, "color": Color(0.65, 0.5, 1.0), "size": 14.0, "fly": true, "pierce": 2, "mark": true},
	"pet_wolf": {"name": "a wolf", "model": "pet_wolf", "ai": "charger", "hp": 220.0, "dmg": 19.0, "rate": 0.95, "speed": 330.0, "range": 42.0, "dur": 60.0, "color": Color(0.62, 0.66, 0.75), "size": 20.0, "tint": Color(0.42, 0.44, 0.5), "knock": 200.0},
	"pet_bat": {"name": "a bat", "model": "bat", "ai": "ranged", "hp": 110.0, "dmg": 7.0, "rate": 0.55, "speed": 380.0, "range": 260.0, "dur": 60.0, "color": Color(0.95, 0.25, 0.3), "size": 14.0, "fly": true},
	"pet_cat": {"name": "a black cat", "model": "pet_cat", "ai": "melee", "hp": 150.0, "dmg": 6.0, "rate": 0.28, "speed": 440.0, "range": 38.0, "dur": 60.0, "color": Color(1.0, 0.8, 0.35), "size": 16.0, "tint": Color(0.6, 0.62, 0.8)},
	"fox": {"name": "a fox", "ai": "melee", "hp": 60.0, "dmg": 8.0, "rate": 0.6, "speed": 300.0, "range": 34.0, "color": Color(0.3, 1.0, 0.55), "size": 12.0, "curse": true},
}
## How each body moves (Ally._act), by its kind or its model. blows: [clip, from, the moment it lands, until], one after another; idle; leap: how it
## throws itself at them; come and leave: how it appears and takes its leave (Ally._arrive, Fallen.part); sits: so it waits when nobody is about;
## gait: walk, trot, run: how fast the floor passes under it, in its own heights a second, so that no foot slides (tools/beast_moves.py prints them).
const MAN: Array = [["Walk", 0.95], ["Jog_Fwd", 2.9], ["Sprint", 5.0]]
const MOVES: Dictionary = {
	"fox": {"gait": [["Walk", 0.51], ["Trot", 1.81], ["Run", 4.55]], "blows": [["Blow", 0.12, 0.55, 0.95], ["Rake", 0.15, 0.55, 0.92], ["Blow", 0.12, 0.55, 0.95], ["RakeL", 0.15, 0.55, 0.92]], "come": "bound", "leave": "run", "sits": true},
	"pet_wolf": {"gait": [["Walk", 0.49], ["Trot", 1.76], ["Run", 4.43]], "blows": [["Blow", 0.12, 0.55, 0.95], ["Blow", 0.12, 0.55, 0.95], ["Rake", 0.15, 0.55, 0.92]], "leap": "Leap", "come": "bound", "leave": "run", "sits": true},
	"hound": {"gait": [["Walk", 0.45], ["Trot", 1.59], ["Run", 4.0]], "blows": [["Blow", 0.12, 0.55, 0.95], ["RakeL", 0.15, 0.55, 0.92]], "leap": "Leap", "come": "bound", "leave": "run", "sits": true},
	"pet_cat": {"gait": [["Walk", 0.55], ["Trot", 1.95], ["Run", 4.9]], "blows": [["Rake", 0.2, 0.55, 0.85], ["RakeL", 0.2, 0.55, 0.85], ["Rake", 0.2, 0.55, 0.85], ["Blow", 0.2, 0.55, 0.9]], "come": "bound", "leave": "run", "sits": true},
	"imp": {"gait": [["Walk", 0.4], ["Trot", 1.42], ["Run", 3.58]], "blows": [["Rake", 0.2, 0.55, 0.85], ["RakeL", 0.2, 0.55, 0.85], ["Blow", 0.2, 0.55, 0.9]], "come": "bound", "leave": "run", "sits": true},
	"spider": {"gait": [["Walk", 0.6], ["Trot", 1.29], ["Run", 2.58]], "blows": [["Rake", 0.15, 0.55, 0.92], ["RakeL", 0.15, 0.55, 0.92], ["Blow", 0.12, 0.55, 0.95]], "leap": "Run", "come": "drop", "leave": "climb"},
	"crow": {"blows": [["Call", 0.2, 0.66, 1.1]], "come": "swoop", "leave": "fly"},
	"bat": {"blows": [["Call", 0.2, 0.66, 1.1]], "come": "swoop", "leave": "fly"},
	"soldier": {"idle": "SwordGuard", "gait": MAN, "blows": [["SwordR", 0.0, 0.1, 0.42], ["SwordL", 0.0, 0.1, 0.42], ["Shield_OneShot", 0.0, 0.34, 0.8], ["SwordOver", 0.0, 0.1, 0.5]], "come": "rise", "leave": "lie"},
	"guardian": {"idle": "HammerIdle", "gait": MAN, "blows": [["HammerOver", 0.0, 0.42, 0.9], ["HammerSide", 0.0, 0.42, 0.9], ["Slam", 0.1, 0.6, 1.1]], "leap": "Sprint", "come": "rise", "leave": "lie"},
	"spirit": {"idle": "Idle_FoldArms", "gait": MAN, "blows": [["Palm", 0.0, 0.1, 0.5], ["KickTurn", 0.0, 0.11, 0.44], ["Flurry", 0.0, 0.2, 0.44], ["ClawBoth", 0.0, 0.04, 0.3]], "bare": true, "come": "descend", "leave": "bow"},
	"abbot": {"idle": "Idle_FoldArms", "gait": MAN, "blows": [["Slam", 0.1, 0.6, 1.1], ["KickTurn", 0.0, 0.11, 0.44], ["Palm", 0.0, 0.1, 0.5]], "bare": true, "come": "descend", "leave": "bow"},
	"stand": {"idle": "Idle_FoldArms", "blows": [["Punch_Cross", 0.1, 0.4, 0.9]], "crush": ["SwordOver", 0.0, 0.1, 0.5], "throw": [["KnifeThrow", 0.0, 0.08, 0.42], ["Palm", 0.0, 0.1, 0.5]], "come": "step", "leave": "back"},
	"man": {"idle": "Idle", "gait": MAN, "blows": [["Sword_Attack", 0.0, 0.42, 1.0]], "cast": [["Spell_Simple_Shoot", 0.0, 0.1, 0.5]], "come": "descend", "leave": "bow"},
}
static func moves(kind: String) -> Dictionary:
	var d: Dictionary = ALLIES[kind]
	return MOVES.get(kind, MOVES.get(d.get("model", "spider" if kind == "loom_mother" else kind), MOVES.stand if d.ai == "stand" else MOVES.man))
## the elemental as an enhancement makes it -> what it truly is
const STANDS: Dictionary = {"elemental": "stand_star", "elemental_storm": "stand_star", "elemental_arcane": "stand_dawn", "elemental_fire": "stand_fuse", "elemental_frost": "stand_king"}
## Minions only distract ordinary foes, and only for a while: bosses always chase the hero.
const AGGRO := {"range": 220.0, "max_s": 3.0, "rest_s": 2.0}
const MOST := 14      ## at once: what the most a spell, its enhancement, a set and an item can call comes to
