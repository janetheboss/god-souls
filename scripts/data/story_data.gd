class_name StoryData
extends RefCounted
## Hades-style hub story. Each NPC has ordered conversations, each unlocked by the run history in save.stats ("need": stat -> minimum).
## Talking plays the next unlocked one once (save.story[npc] counts how many were heard); some end with a gift, a lasting bonus
## applied at the start of every run (save.gifts). With nothing new to say, an NPC answers with a short idle line.

const GIFTS: Dictionary = {
	"obol": {"name": "Ferryman's Obol", "desc": "+10% max health", "stat": "max_health", "amount": 0.10},
	"lantern": {"name": "Soul Lantern", "desc": "Dash cooldown -10%", "stat": "dash_cd", "amount": 0.10},
	"oar_splinter": {"name": "Splinter of the Oar", "desc": "+6% move speed", "stat": "move_speed", "amount": 0.06},
	"loaded_die": {"name": "Loaded Die", "desc": "+8% damage", "stat": "damage", "amount": 0.08},
	"marked_card": {"name": "Marked Card", "desc": "+6% damage", "stat": "damage", "amount": 0.06},
	"iou": {"name": "The Keeper's I.O.U.", "desc": "+10% max health", "stat": "max_health", "amount": 0.10},
}

const CONVOS: Dictionary = {
	"ferryman": [
		{"need": {}, "lines": [
			"Another soul at the river's edge. You walk like someone who still thinks they can win.",
			"Four spells you took from the Altar of Paths, the dead tree in the other quarter. Dash, and for an instant nothing can touch you. Drink, and you live a little longer; once in a while. More your hands know better than I.",
			"What falls in there is worth having, all of it. Wear two pieces of one set and you will not know yourself in the water.",
			"The rifts never open on the same place twice. Slay until the ground breaks open, end what climbs out of it, step through the light. Go on."]},
		{"need": {"runs": 1}, "lines": [
			"Back already. The river remembers every soul it carries. Yours it carries often.",
			"Dash, then strike at once: the blow lands harder. The dead learn that slowly. Learn it quickly."]},
		{"need": {"deaths": 2}, "gift": "obol", "lines": [
			"Twice now I have rowed you home in pieces. It is tiresome work, and the boat complains.",
			"Here. An obol from the bottom of the river. Keep it on you; it remembers being alive, and it will lend you some of that."]},
		{"need": {"best_floor": 2}, "lines": [
			"You passed a guardian. They have stood there since before the gods fell. They were not built to lose.",
			"The rift behind him opened on somewhere else, did it not? It always does. Even I cannot say where it leads."]},
		{"need": {"runs": 5}, "gift": "lantern", "lines": [
			"Five crossings. Most souls stop asking where the river goes by now. You never started.",
			"Take this lantern. It burns with a soul that refused to go out. Your feet will be lighter for the light."]},
		{"need": {"wins": 1}, "gift": "oar_splinter", "lines": [
			"A rift, closed. I rowed the gods themselves to one, once, when they still paid their fare.",
			"A splinter of my old oar. It has crossed more water than any blade has crossed flesh. Carry it, and keep moving."]},
		{"need": {"wins": 1}, "lines": [
			"You came back from the bottom of a rift. Upright. I did not think I would row anyone that way again.",
			"Do not thank me. Just keep losing your wagers more slowly than the house expects."]},
	],
	"keeper": [
		{"need": {}, "lines": [
			"A new face at my table. Everyone down here has already lost; the only question is how much.",
			"A rift is up to five floors and one guardian. Slay until the bar is full, and he comes. A normal rift gives you things on the way, and he leaves a keystone. With that you open a keystone rift, against the clock: nothing falls there until its guardian does, but he has the shards. Beat one level, and the next one opens. Spend them on your spells, your things, the powers of the altar. And if you want to know what any of it does: ask me."]},
		{"need": {"runs": 2}, "gift": "loaded_die", "lines": [
			"You keep coming back to the table. I respect that in a gambler, and pity it in everyone else.",
			"A loaded die. Do not ask what it is loaded with. Roll it in your pocket before every swing."]},
		{"need": {"kills": 60}, "lines": [
			"Sixty of the damned sent back to the dark. The house is keeping count, you know. The house always keeps count.",
			"Every relic you take below is a wager too. The gods who gave them expect to collect."]},
		{"need": {"best_floor": 3}, "gift": "marked_card", "lines": [
			"Three floors down in one breath. The odds against you just got longer, which means the payout did too.",
			"A marked card. It always turns up when you need it. Mostly. Strike true and it will not let you down."]},
		{"need": {"deaths": 5}, "gift": "iou", "lines": [
			"Five deaths. On any other table you would have been thrown out by now.",
			"Take this. My personal I.O.U. Should you die owing me, it says your body will not be allowed to stay down."]},
		{"need": {"wins": 1}, "lines": [
			"You beat the house. Do you know how long it has been since anyone beat the house?",
			"...Neither do I. Sit. One more hand. Just to see if it was luck."]},
	],
}

const IDLE: Dictionary = {
	"ferryman": ["The river is quiet today. That is never a good sign.", "Mind the current.", "Fare is paid. Go."],
	"keeper": ["The table is always open.", "Odds are odds. Lose slower.", "Spend your shards. They are no good to the dead."],
	"veteran": ["I wore every one of these. I died in fewer of them than you would think.", "Luck finds you the thing. Knowing what goes with it, that is the trade.", "Look as long as you like. Then go and take it from them."],
}


static func _heard(save: Dictionary, npc: String) -> int:
	return int((save.get("story", {}) as Dictionary).get(npc, 0))


## The next conversation this NPC has for you, or {} if none is unlocked yet.
static func next_convo(save: Dictionary, npc: String) -> Dictionary:
	var list: Array = CONVOS.get(npc, [])
	var i := _heard(save, npc)
	if i >= list.size():
		return {}
	var c: Dictionary = list[i]
	var st: Dictionary = save.get("stats", {})
	for k in (c.need as Dictionary):
		if int(st.get(k, 0)) < int((c.need as Dictionary)[k]):
			return {}
	return c


static func has_new(save: Dictionary, npc: String) -> bool:
	return not next_convo(save, npc).is_empty()


## Plays the next conversation (marking it heard and granting its gift) or an idle line. Returns the lines to show.
static func talk(save: Dictionary, npc: String) -> Array:
	var c := next_convo(save, npc)
	if c.is_empty():
		var idle: Array = IDLE.get(npc, ["..."])
		return [idle[int(save.get("stats", {}).get("runs", 0)) % idle.size()]]
	if not save.has("story"):
		save["story"] = {}
	(save.story as Dictionary)[npc] = _heard(save, npc) + 1
	var lines: Array = (c.lines as Array).duplicate()
	var gift: String = c.get("gift", "")
	if gift != "" and not (save.get("gifts", []) as Array).has(gift):
		if not save.has("gifts"):
			save["gifts"] = []
		(save.gifts as Array).append(gift)
		var g: Dictionary = GIFTS[gift]
		lines.append("Received: %s  (%s, every run)" % [g.name, g.desc])
	return lines


## stat -> total bonus from every gift received, applied at run start like the permanent upgrades.
static func gift_mods(save: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id in (save.get("gifts", []) as Array):
		if GIFTS.has(id):
			var g: Dictionary = GIFTS[id]
			out[g.stat] = float(out.get(g.stat, 0.0)) + float(g.amount)
	return out
