class_name SpellWords
extends RefCounted
## What every spell and every enhancement says of itself: plainly what happens, to whom, how hard, how far and for how long.
## No number stands here. {mult}, {gift.guard}, {leaves.r}... are read from the spell as he has it with that enhancement (SkillsData, CloseData), {was.mult} from the spell without it; so the
## words cannot promise what the spell does not do. How a number is written follows from its name (_say). {burns}, {stuns}... are whole phrases, the same everywhere (_phrase).
## {ally.hit}: a blow of whoever it calls. 50 px are a metre. tests/test_words.gd holds every text to this.

const METRE := 50.0
const LONG: Array[String] = ["r", "dist", "len", "w", "hit_r", "end_r"]      ## said in metres
const PLAIN: Array[String] = ["n", "times", "charges", "forks", "max", "heads", "pierce", "shards", "cost", "gain", "cd", "dur", "gift_s", "tick", "every", "rest", "rate", "grace", "wait", "hide", "cools", "turns_s", "power_regen", "s"]      ## said as they are; the rest are shares
## What the engine does the same way for all (px, shares, seconds, how many): it reads them here itself, so what is told is what is done.
const SAME: Dictionary = {"smash": 165.0, "thorny": 150.0, "beside": 190.0, "beside_n": 4, "wound": 125.0, "ambush": 1.5, "curse": 0.1, "curse_s": 4.0, "crow_s": 3.0, "mark": 0.4, "burst": 1.8, "burst_r": 150.0, "burst_n": 3, "pass_n": 4,
	"burn_s": 3.0, "poison_s": 4.0, "doom_s": 5.0, "takes": 0.2, "deals": 0.35}

const FEED: Array[float] = [0.005, 2.5]      ## what a blow on a fed mark gives (SkillRunner._on_landed)

const TEXT: Dictionary = {
	# --- demon hunter
	"splinter_volley": ["Shoot {n} arrows at once in a wide fan. Every enemy in the fan takes {mult} damage. Each arrow goes on through the first enemy it hits.",
		"Fire arrows: they deal {mult} damage instead of {was.mult}. Each hit {burns}.",
		"Frost arrows: they deal {mult} damage instead of {was.mult}. Each hit {chills}.",
		"Each arrow deals {mult} damage and explodes where it hits, for another {leaves.mult} damage to everyone within {leaves.r}. The arrows no longer go through enemies.",
		"Each arrow deals {mult} damage. From every enemy hit, lightning jumps to {leaves.n} more within {leaves.r} and deals {leaves.mult} damage to each."],
	"tumble": ["Flip up to {dist} the way you are moving, or backwards if you stand still. Nothing can hit you while you are in the air. It deals no damage.",
		"Costs no Fury, but has a cooldown of {cd} s. After landing you take {gift.guard} less damage for {gift_s} s.",
		"Costs {cost} Fury instead of {was.cost}.",
		"You leave a bomb where you stood. After {leaves.wait} s it explodes, deals {leaves.mult} damage to everyone within {leaves.r} and {stuns}.",
		"In the air you shoot {also.n} arrows. Each one finds an enemy by itself and deals {also.mult} damage."],
	"night_companions": ["Call a fox that fights beside you for {dur} s. It bites every {ally.rate} s for {ally.hit} damage, and whoever it bites takes {same.curse} more damage from everything for {same.curse_s} s.",
		"A crow instead. It shoots feathers every {ally.rate} s for {ally.hit} damage; whoever is hit takes {same.curse} more damage for {same.crow_s} s. While it is with you, you have {mods.crit} more critical chance.",
		"A wolf instead. It leaps at enemies and bites every {ally.rate} s for {ally.hit} damage. While it is with you, you deal {mods.damage} more damage.",
		"A bat instead. It attacks every {ally.rate} s for {ally.hit} damage. While it is with you, {mods.lifesteal} of the damage you deal heals you and you regain {mods.power_regen} more Fury a second.",
		"A cat instead. It scratches every {ally.rate} s for {ally.hit} damage. While it is with you, you dodge {mods.dodge} of all attacks and run {mods.move_speed} faster."],
	"thrown_knife": ["Throw one heavy knife straight ahead. The first enemy it hits takes {mult} damage.",
		"The cooldown is {cd} s instead of {was.cd} s.",
		"After throwing you run {gift.move_speed} faster for {gift_s} s.",
		"The knife deals {mult} damage instead of {was.mult}.",
		"When the knife hits, your Back Flip is ready again at once and the next one costs no Fury."],
	"avatar_of_vengeance": ["For {dur} s you deal {mods.damage} more damage, attack {mods.attack_speed} faster and regain {mods.power_regen} more Fury a second. When you use it, everyone within {r} is stunned for {stun}.",
		"While it lasts, your hits also throw grenades, one every {answer.rest} s at most. Each deals {answer.mult} damage within {answer.r} and {burns}.",
		"While it lasts, {salvo.n} rockets fly from your wings every {salvo.every} s. Each finds an enemy by itself and deals {salvo.mult} damage within {salvo.r}.",
		"While it lasts you also take {mods.guard} less damage and have {mods.max_health} more life. You start with a shield worth {ward} of your life.",
		"You deal {mods.damage} more damage instead of {was.mods.damage}."],
	"laden_arrow": ["Shoot an arrow that explodes at the place you aim at. Everyone within {r} takes {mult} damage.",
		"Deals {mult} damage and {poisons}. A poison cloud stays for {leaves.dur} s and deals {leaves.mult} damage every {leaves.tick} s within {leaves.r}.",
		"Deals {mult} frost damage. It {stuns} and {chills}.",
		"Deals {mult} damage and {burns}. The floor burns for {leaves.dur} s and deals {leaves.mult} damage every {leaves.tick} s within {leaves.r}.",
		"Deals {mult} damage and stuns everyone it hits for {stun}, longer than other stuns do."],
	"shadow_cloak": ["For {dur} s you take {mods.guard} less damage and run {mods.move_speed} faster.",
		"While it lasts you also dodge {mods.dodge} of all attacks.",
		"While it lasts your spells also cost {mods.cost_red} less and you regain {mods.power_regen} more Fury a second.",
		"While it lasts you run {mods.move_speed} faster instead of {was.mods.move_speed}, and {mods.lifesteal} of the damage you deal heals you.",
		"While it lasts you also deal {mods.damage} more damage."],
	"triple_shot": ["Shoot {n} arrows close together for {mult} damage each. They do not fly far, but the spell costs nothing and brings {gain} Fury.",
		"Brings {gain} Fury instead of {was.gain}.",
		"Your next spell that deals damage deals {next} more.",
		"Every use takes {cools} s off the cooldowns of all your other spells.",
		"Each arrow deals {mult} damage instead of {was.mult} and {burns}."],
	"undying_rage": ["Use it once and it stays on you until you would die. Then you survive with {saves.life} of your life, and nothing can hurt you for {saves.grace} s. After that it needs {cd} s; nothing makes that shorter.",
		"You deal {mods.damage} more damage while it is on you. When it saves you, you deal {saves.mods.damage} more damage for {saves.s} s.",
		"You take {mods.guard} less damage while it is on you. When it saves you, you explode: {saves.burst.mult} damage to everyone within {saves.burst.r}, and it {stuns}.",
		"While it is on you, {mods.lifesteal} of the damage you deal heals you. When it saves you, you return with full life, and for {saves.s} s {saves.mods.lifesteal} heals you and you attack {saves.mods.attack_speed} faster.",
		"You regain {mods.power_regen} more Fury a second while it is on you. When it saves you, all spells are ready, your Fury is full, and for {saves.s} s you regain {saves.mods.power_regen} a second, attack {saves.mods.attack_speed} faster and run {saves.mods.move_speed} faster."],
	"cover_of_night": ["Brings {gain} Fury. For {hide} s enemies cannot see you; the attack that ends it deals {same.ambush} more damage. You run {mods.move_speed} faster for {dur} s.",
		"Brings {gain} Fury instead of {was.gain}, enough to fill it. The cooldown is {cd} s instead of {was.cd} s.",
		"Enemies cannot see you for {hide} s instead of {was.hide} s, unless you attack. You run faster for {dur} s.",
		"Heals {heal} of your life at once, and another {mods.regen} a second for {dur} s.",
		"Darkness bursts out of you: {also.mult} damage to everyone within {also.r}. It {chills} and {weakens}."],
	"knife_fan": ["Throw {n} knives in all directions at once. Each deals {mult} damage and goes through up to {pierce} enemies.",
		"The knives turn around at the end and fly back to you. They hit everyone in their way a second time for {mult} damage.",
		"The knives do not fly away. {n} of them circle around you for {dur} s and hit everyone near you for {mult} damage every {tick} s. The cooldown is {cd} s.",
		"Each knife finds an enemy by itself, deals {mult} damage and stops there. Enemies that die within {same.doom_s} s of being hit explode for {doom} damage to everyone within {same.wound}.",
		"For {gift_s} s afterwards you take {gift.guard} less damage. Each time you are hit, everyone within {same.thorny} takes {gift.thorns} damage."],
	"watcher": ["Place a turret for {dur} s. Every {rate} s it shoots the nearest enemy within {r} for {mult} damage.",
		"The turret shoots at {heads} enemies at the same time, for {mult} damage each.",
		"You can have {max} turrets at once, and place {charges} right after each other.",
		"It shoots every {rate} s instead of {was.rate} s, and each hit {chills}.",
		"The turret moves with you, and shoots every {rate} s instead of {was.rate} s."],
	"running_fire": ["Shoot while you run, for as long as you hold the button. Every {rate} s an arrow hits the nearest enemy within {r} for {mult} damage. Costs {cost} Fury every {dur} s.",
		"Shoots at the {n} nearest enemies at once, for {mult} damage each.",
		"Each arrow deals {mult} damage instead of {was.mult} and {burns}.",
		"Each arrow deals {mult} damage instead of {was.mult} and goes through up to {pierce} enemies.",
		"While you shoot, and for {gift_s} s after each start, you dodge {gift.dodge} of all attacks and run {gift.move_speed} faster."],
	# --- druid
	"cutting_gale": ["Send a blade of wind {len} straight ahead. Everyone in its way takes {mult} damage. It costs nothing and brings {gain} Spirit.",
		"Sends {n} blades of wind side by side. Each deals {mult} damage.",
		"A ring of wind bursts out around you instead. Everyone within {r} takes {mult} damage and is pushed away.",
		"The blade is wider, flies {len} instead of {was.len} and {chills}.",
		"Brings {gain} Spirit instead of {was.gain}, and you run {gift.move_speed} faster for {gift_s} s."],
	"rending_claws": ["You turn into the wolf, leap at the enemy and claw {times} times. Each hit deals {mult} damage to everyone in front of you within {r}.",
		"For {gift_s} s afterwards {gift.lifesteal} of the damage you deal heals you and you attack {gift.attack_speed} faster.",
		"Each hit also {poisons}.",
		"From every enemy hit, lightning jumps to {leaves.n} more within {leaves.r} and deals {leaves.mult} damage to each.",
		"You leap up to {dist} instead and strike everyone within {r} of where you land, once, for {mult} damage."],
	"crushing_paws": ["You turn into the bear and swing one huge paw. Everyone in front of you within {r} takes {mult} damage and is pushed back.",
		"The blow runs on through the floor: rock spikes break out over {len} straight ahead, deal {mult} damage and push enemies back.",
		"You strike the floor with both paws. Everyone around you within {r} takes {mult} damage, and it {stuns}.",
		"You pull in everyone within {r}, then crush everyone within {same.smash} of you for {mult} damage. It heals {heal} of your life. The cooldown is {cd} s.",
		"You strike {times} times in a row, for {mult} damage each. For {gift_s} s afterwards {gift.lifesteal} of the damage you deal heals you."],
	"clashing_earth": ["Two walls of rock rise at the place you aim at and slam together. Everyone within {hit_r} takes {mult} damage.",
		"The floor there keeps shaking for {leaves.dur} s: {leaves.mult} damage every {leaves.tick} s within {leaves.r}. It also {chills}.",
		"The walls slam together {n} times, each time on an enemy near the place you aim at, for {mult} damage.",
		"It also {stuns}.",
		"The floor tears open over {len} straight ahead instead. Everyone in the way takes {mult} damage."],
	"whirlwind_child": ["Send out a small tornado for {dur} s. It pulls enemies along and deals {mult} damage every {tick} s to everyone within {r} of it.",
		"Sends out {n} tornadoes. Each deals {mult} damage every {tick} s.",
		"The tornado reaches {r} instead of {was.r} and pulls harder. It costs {cost} Spirit.",
		"The tornado chases the nearest enemy by itself. It deals {mult} damage every {tick} s.",
		"The tornado stays around you for {dur} s and moves with you. Everyone within {r} takes {mult} damage every {tick} s. The cooldown is {cd} s."],
	"storm_call": ["For {dur} s, {n} lightning bolts strike around the place you aim at. Each deals {mult} damage to everyone within {hit_r}.",
		"The storm stays around you and moves with you: {n} bolts over {dur} s, within {r} of you.",
		"Every bolt strikes an enemy near the place you aim at. Each deals {mult} damage.",
		"One single huge bolt instead: {mult} damage to everyone within {hit_r}, and it {stuns}.",
		"Each bolt deals {mult} damage and {stuns}."],
	"rolling_stone": ["Roll a boulder straight ahead for {dur} s. It deals {mult} damage every {tick} s to everyone it touches, pushes them along and {stuns}.",
		"The boulder is much bigger: it reaches {r} instead of {was.r} and deals {mult} damage every {tick} s.",
		"Rolls {n} smaller boulders side by side. Each deals {mult} damage every {tick} s.",
		"The boulder deals {mult} damage every {tick} s and {burns}. At the end it explodes for {end} damage to everyone within {end_r}.",
		"You can roll {charges} boulders right after each other before you have to wait. Each deals {mult} damage every {tick} s."],
	"rabid_bite": ["You turn into the wolf and bite everyone in front of you within {r} for {mult} damage. It {poisons}. When a poisoned enemy dies, the poison passes to those near it.",
		"The poison is much stronger: it {poisons}.",
		"You bite everyone around you within {r} instead of only those in front, for {mult} damage.",
		"It also {weakens} and {chills}.",
		"For {gift_s} s afterwards you attack {gift.attack_speed} faster and deal {gift.damage} more damage."],
	"trample": ["You turn into the bear and charge up to {dist} straight ahead. Everyone in your way takes {mult} damage, and it {stuns}. If you are a beast already, you stay the one you are.",
		"{also.n} boulders roll on ahead of you for {also.dur} s. Each deals {also.mult} damage every {also.tick} s to everyone it touches and pushes them along.",
		"You carry everyone you hit to the end of your charge and smash them into the floor: {leaves.mult} damage to everyone within {leaves.r}.",
		"The floor behind you keeps breaking for {trail.dur} s and deals {trail.mult} damage every {trail.tick} s to everyone on it.",
		"You can charge {charges} times right after each other. For {gift_s} s after each you take {gift.guard} less damage and cannot be slowed or stunned."],
	"stone_bulwark": ["Rocks circle around you. You get a shield worth {ward} of your life, and for {dur} s you take {mods.guard} less damage.",
		"When it ends, the rocks fly out: {leaves.mult} damage to everyone within {leaves.r}, and it {stuns}.",
		"You turn into the wolf and howl instead. It heals {heal} of your life. For {dur} s you attack {mods.attack_speed} faster and have {mods.crit} more critical chance. The shield is worth {ward}.",
		"You roar as the bear instead: {also.mult} damage within {also.r}; it {chills} and {weakens}. You take {mods.guard} less damage for {dur} s.",
		"Winds circle you instead. For {dur} s you take {mods.guard} less damage and dodge {mods.dodge} of all attacks. Everyone within {also.r} is pushed away and takes {also.mult} damage every {also.tick} s."],
	"great_hunt": ["Call {n} spirit wolves for {dur} s. Each bites every {ally.rate} s for {ally.hit} damage. While they are with you, you attack {mods.attack_speed} faster.",
		"Calls {n} wolves instead of {was.n}.",
		"Calls {n} much stronger wolves instead. Each bites every {ally.rate} s for {ally.hit} damage.",
		"Calls {n} ravens instead. Each attacks every {ally.rate} s for {ally.hit} damage; whoever is hit takes {same.curse} more damage for {same.crow_s} s. You have {mods.crit} more critical chance instead of attacking faster.",
		"Vines break out of the floor under enemies within {r} instead, {n} times. Each deals {mult} damage, {stuns} and {poisons}. The cooldown is {cd} s."],
	"great_bear": ["For {dur} s you are a giant bear: you deal {mods.damage} more damage, take {mods.guard} less and attack {mods.attack_speed} faster. Your hits break the floor, every {answer.rest} s at most: {answer.mult} damage within {answer.r}. At the start everyone within {r} is stunned for {stun}.",
		"With every second you grow and deal another {grows.damage} more damage.",
		"You take {mods.guard} less damage and deal {mods.damage} more. If you would die in that time, you survive once with {saves.life} of your life, and nothing can hurt you for {saves.grace} s.",
		"While it lasts, a boulder falls on an enemy near you every {salvo.every} s. It deals {salvo.mult} damage within {salvo.hit_r} and {stuns}.",
		"You turn into the wolf for {turns_s} s instead and vanish. You strike {n} times out of nowhere, for {mult} damage within {hit_r} each. Nothing can hurt you meanwhile. The cooldown is {cd} s."],
	"the_uprooting": ["For {dur} s, {n} strikes of storm and earth come down within {r} of you and move with you. Each deals {mult} damage within {hit_r} and {stuns}.",
		"Lasts {dur} s instead of {was.dur} s, with {n} strikes instead of {was.n}.",
		"You also turn into the stag for {turns_s} s: you shoot lightning, and your spells deal {gift.skill_dmg} more damage.",
		"Every strike hits an enemy near you. Each deals {mult} damage.",
		"One single wave instead: everyone within {r} turns to stone for {stun} and takes {mult} damage. For {gift_s} s your critical hits deal {gift.crit_dmg} more damage."],
	# --- monk
	"open_palm": ["Push the air: a giant hand flies {len} straight ahead. Everyone it hits takes {mult} damage and is pushed far back.",
		"Pulls in everyone within {r} instead, then strikes everyone within {same.smash} of you for {mult} damage. The cooldown is {cd} s.",
		"{n} hands fly out in all directions at once. Each enemy takes {mult} damage and is pushed away.",
		"{times} hands fly out one after another. Each deals {mult} damage.",
		"Deals {mult} damage and {stuns}."],
	"hundred_fists": ["Punch {times} times in a flash. Each punch deals {mult} damage to everyone in front of you within {r}. For {gift_s} s afterwards your plain attacks are {gift.attack_speed} faster.",
		"Your plain attacks are {gift.attack_speed} faster afterwards instead of {was.gift.attack_speed}.",
		"Each punch deals {mult} damage instead of {was.mult} and {burns}.",
		"{n} fists of light fly out in a fan instead. Each deals {mult} damage and goes through up to {pierce} enemies.",
		"For {gift_s} s afterwards {gift.lifesteal} of the damage you deal also heals you, and you gain {gift.power_gain} more Power."],
	"flying_kick": ["Kick your way up to {dist} straight ahead. Everyone in your way takes {mult} damage.",
		"You can kick {charges} times right after each other before you have to wait.",
		"The floor behind you burns for {trail.dur} s and deals {trail.mult} damage every {trail.tick} s to everyone on it. The kick {burns}.",
		"For {gift_s} s afterwards you dodge {gift.dodge} of all attacks and run {gift.move_speed} faster.",
		"Where you land the floor breaks: {leaves.mult} damage to everyone within {leaves.r}. The kick and the landing {stun_}."],
	"temple_aura": ["Always, while it is on your bar: you deal {aura.damage} more damage. When you use it: {mods.damage} more on top for {dur} s.",
		"Instead, always: {aura.guard} less damage taken, {aura.dodge} of attacks dodged. Used, for {dur} s: {mods.guard} less and {mods.dodge} dodged on top, and a shield worth {ward} of your life.",
		"Always: {aura.damage} more damage, {aura.dmg_burning} more against burning enemies. Used, for {dur} s: {mods.damage} more on top and a ring of fire: {also.mult} damage every {also.tick} s within {also.r}; it {burns}.",
		"Instead of more damage, always: you regain {aura.regen} of your life a second and gain {aura.power_gain} more Power. Used, for {dur} s: another {mods.regen} of your life a second and {mods.power_gain} more Power.",
		"Instead of more damage, always: you attack {aura.attack_speed} faster and have {aura.crit} more critical chance. Used, for {dur} s: another {mods.attack_speed} faster and {mods.crit} more critical chance."],
	"bursting_palm": ["Strike everyone in front of you within {r} for {mult} damage and mark them for {brand}. Marked enemies take {same.mark} more damage from everything.",
		"After {same.burst_n} more hits, or when the enemy dies, the mark explodes: {same.burst} damage to everyone within {same.burst_r}, and it sets them on fire.",
		"When a marked enemy dies, its mark passes to the {same.pass_n} nearest enemies.",
		"Marked enemies also deal {same.deals} less damage.",
		"Every hit on a marked enemy {feeds}."],
	"seven_gates": ["You fly in and strike from seven sides, right through your enemies within {r}: {n} strikes, each {mult} damage within {hit_r}. Nothing can hurt you until the last one.",
		"You strike {n} times instead of {was.n}, within the same seven flights.",
		"The last strike also deals {leaves.mult} damage to everyone within {leaves.r}.",
		"Each strike deals {mult} damage and {stuns}.",
		"The cooldown is {cd} s instead of {was.cd} s."],
	"spirit_host": ["Call the spirit of an old master for {dur} s. It strikes every {ally.rate} s for {ally.hit} damage. While it is with you, you deal {mods.damage} more damage.",
		"Calls the first master instead. He strikes every {ally.rate} s for {ally.hit} damage, hits everyone around his target as well and {stuns}.",
		"While the master is with you, you also take {mods.guard} less damage.",
		"While the master is with you, you also regain {mods.regen} of your life a second and gain {mods.power_gain} more Power.",
		"While the master is with you, you deal {mods.damage} more damage instead of {was.mods.damage}."],
	"crane_kick": ["Spin and kick everyone in front of you within {r} for {mult} damage. They are thrown back.",
		"You keep spinning for as long as you hold the button and can walk meanwhile. Everyone within {r} takes {mult} damage every {tick} s.",
		"The wind of the kick flies {len} straight ahead. Everyone in its way takes {mult} damage.",
		"The kick {stuns}, and lightning jumps on to {leaves.n} more enemies for {leaves.mult} damage each.",
		"You kick all the way round: everyone around you within {r} takes {mult} damage."],
	"great_bell": ["A temple bell falls at the place you aim at and rings every {tick} s for {dur} s. Each ring deals {mult} damage to everyone within {r} and {stuns}.",
		"A dragon pillar instead. For {dur} s it breathes fire: {mult} damage every {tick} s to everyone within {r}, and it {burns}.",
		"A tiger pillar instead. For {dur} s its lightning strikes the {n} nearest enemies within {r} every {tick} s for {mult} damage and {stuns}.",
		"A turtle pillar for {dur} s: {mult} damage every {tick} s within {r}; it {chills} and {weakens}. Near it you take {shelter.guard} less and heal {mend} every {tick} s.",
		"A wind pillar instead. For {dur} s it pulls everyone within {r} to itself and holds them there: {mult} damage every {tick} s."],
	"ground_strike": ["Punch the floor. Everyone around you within {r} takes {mult} damage and is pushed back.",
		"The floor tears open over {len} straight ahead instead. Everyone in the way takes {mult} damage, and it {stuns}.",
		"{n} rock spikes break out of the floor around you instead. Each deals {mult} damage within {hit_r}.",
		"The floor shakes {times} times. Each time deals {mult} damage.",
		"You leap up to {dist} and strike where you land: {mult} damage to everyone within {r}."],
	"waking_hour": ["For {dur} s you deal {mods.damage} more damage, attack {mods.attack_speed} faster, run {mods.move_speed} faster and gain {mods.power_gain} more Power. It heals {heal} of your life at once and stuns everyone within {r} for {stun}.",
		"Instead, for {dur} s: {mods.damage} more damage, {mods.guard} less damage taken and {mods.max_health} more life. You start with a shield worth {ward} of your life.",
		"Instead, for {dur} s: {mods.damage} more damage, {mods.power_gain} more Power gained, spells cost {mods.cost_red} less, and you regain {mods.regen} of your life a second.",
		"For {dur} s: {mods.damage} more damage instead of {was.mods.damage}, and you attack {mods.attack_speed} faster. You no longer run faster or gain extra Power.",
		"Instead, for {dur} s: {mods.damage} more damage, {mods.attack_speed} faster attacks, you run {mods.move_speed} faster, dodge {mods.dodge} of all attacks, and cooldowns are {mods.special_cd} shorter."],
	"five_beasts": ["The Monkey: {times} quick blows. Each deals {mult} damage to everyone in front of you within {r}. Each enhancement is another beast.",
		"{times} wide blows for {mult} damage each, all around you within {r}. Enemies that die within {same.doom_s} s of being hit explode for {doom} damage within {same.wound}.",
		"{times} thrusts that reach {len} straight ahead. Each deals {mult} damage and {poisons}.",
		"A huge fist of fire flies through everyone straight ahead, deals {mult} damage and {burns}.",
		"One heavy blow: {mult} damage to everyone in front of you within {r}. It throws them back and {stuns}."],
	# --- mage
	"fireball": ["Throw a ball of fire. Where it hits it explodes: {mult} damage to everyone within {r}. It {burns}.",
		"A huge, slow fireball: {mult} damage to everyone within {r}. It costs {cost} Power.",
		"The explosion is much bigger: {mult} damage to everyone within {r} instead of {was.r}.",
		"Throws {n} smaller fireballs side by side. Each deals {mult} damage within {r}.",
		"A ring of fire runs out from you instead of a ball. Everyone within {r} takes {mult} damage."],
	"elemental": ["Call an elemental that floats at your side for {dur} s. It attacks whoever comes near you with {ally.blows} blows for {ally.hit} damage each, every {ally.rate} s. Nothing can hurt it. You deal {mods.damage} more damage.",
		"A fire elemental: {ally.blows} blows for {ally.hit} damage each, every {ally.rate} s. Its blows set enemies on fire.",
		"An ice elemental: one crushing blow for {ally.hit} damage every {ally.rate} s. It hits everyone around, slows and stuns them. You take {mods.guard} less damage.",
		"An arcane elemental: every {ally.rate} s it throws a bolt that finds an enemy by itself, for {ally.hit} damage. You gain {mods.power_gain} more Power.",
		"A thunder elemental: {ally.blows} very fast blows for {ally.hit} damage each, every {ally.rate} s. From each, lightning jumps to {ally.leaps} more enemies."],
	"magic_circle": ["Draws a circle under you that moves with you for {dur} s. In it you deal {shelter.might} more damage. Enemies within {r} take {mult} damage every {tick} s.",
		"Your ice spells deal {shelter.el_frost} more damage and all spells {shelter.skill_dmg} more. The circle hurts enemies in it and {chills}.",
		"Your fire spells deal {shelter.el_fire} more damage and all spells {shelter.skill_dmg} more. The circle hurts enemies in it and {burns}.",
		"Your thunder spells deal {shelter.el_storm} more damage and all spells {shelter.skill_dmg} more. Enemies in it take {mult} damage every {tick} s.",
		"Your arcane spells deal {shelter.el_arcane} more damage and all spells {shelter.skill_dmg} more. Enemies in it take {mult} damage every {tick} s."],
	"ice_teeth": ["Throw a lance of ice straight ahead. The first enemy it hits takes {mult} damage. It {chills}.",
		"The lance deals {mult} damage instead of {was.mult}.",
		"The lance is much bigger and goes through up to {pierce} enemies. Each takes {mult} damage.",
		"The lance deals {mult} damage and breaks into {shards} pieces that fly on through those behind, for {shard} damage each.",
		"Costs {cost} Power instead of {was.cost}."],
	"ring_of_frost": ["Ice breaks out all around you. Everyone within {r} takes {mult} damage. It {chills}.",
		"Reaches {r} instead of {was.r}.",
		"The cooldown is {cd} s instead of {was.cd} s.",
		"Freezes enemies solid: it {stuns} instead of slowing them, and deals {mult} damage.",
		"It also {weakens}."],
	"thunderstep": ["You vanish and appear up to {dist} away, where you aim. Everyone within {r} of where you appear takes {mult} damage.",
		"You dash instead, and everyone in your way takes {mult} damage. Where you stop, a burst of frost deals {leaves.mult} damage within {leaves.r} and {chills}.",
		"You dash instead, and everyone in your way takes {mult} damage. Where you stop, lightning deals {leaves.mult} damage within {leaves.r} and {stuns}.",
		"You can teleport {charges} times right after each other before you have to wait.",
		"Where you appear it {burns}. Where you left from, a ring of fire deals {leaves.mult} damage every {leaves.tick} s within {leaves.r}, for {leaves.dur} s."],
	"spell_boost": ["For {dur} s your spells deal {mods.skill_dmg} more damage.",
		"For {dur} s your spells deal {mods.skill_dmg} more damage, cost {mods.cost_red} less, and their cooldowns are {mods.special_cd} shorter. At the start it reaches every enemy within {r} and {burns}.",
		"For {dur} s your spells deal {mods.skill_dmg} more damage, you take {mods.guard} less and have {mods.max_health} more life. Shield: {ward} of your life. At the start it reaches every enemy within {r} and {chills}.",
		"For {dur} s your spells deal {mods.skill_dmg} more damage instead of {was.mods.skill_dmg}.",
		"For {dur} s your spells deal {mods.skill_dmg} more damage, and {mods.splash} of each hit also strikes up to {same.beside_n} enemies within {same.beside} of the target. At the start it reaches every enemy within {r} and {stuns}."],
	"mail_of_frost": ["Ice covers you. You get a shield worth {ward} of your life, and for {dur} s you take {mods.guard} less damage. When you use it, it reaches every enemy within {r} and {chills}.",
		"Each time you are hit, everyone within {same.thorny} takes {mods.thorns} damage and is slowed.",
		"Lasts {dur} s, then the ice bursts: {leaves.mult} damage to everyone within {leaves.r}, and it {stuns}. The cooldown is {cd} s instead of {was.cd} s.",
		"For {grace} s nothing at all can hurt you, and you heal {heal} of your life. The cooldown is {cd} s.",
		"{also.n} blades of ice also circle you for {also.dur} s. They hit everyone near you for {also.mult} damage every {also.tick} s."],
	"thunder_strike": ["Lightning strikes the place you aim at. Everyone within {hit_r} takes {mult} damage, and it {stuns}.",
		"{n} smaller bolts strike over {dur} s, each on an enemy near the place you aim at. Each deals {mult} damage within {hit_r}.",
		"From where it strikes, lightning jumps on to up to {leaves.n} more enemies for {leaves.mult} damage each.",
		"After {dur} s one giant bolt strikes: {mult} damage to everyone within {hit_r}. The cooldown is {cd} s.",
		"A storm cloud follows you for {dur} s. {n} bolts strike enemies within {r} of you, for {mult} damage each. The cooldown is {cd} s."],
	"falling_sun": ["A burning meteor falls at the place you aim at. Everyone within {hit_r} takes {mult} damage. It {burns}.",
		"{n} smaller meteors fall over {dur} s around the place you aim at. Each deals {mult} damage within {hit_r}.",
		"The floor burns for {leaves.dur} s where it lands: {leaves.mult} damage every {leaves.tick} s within {leaves.r}.",
		"The meteor rolls straight ahead for {dur} s and deals {mult} damage every {tick} s to everyone it touches. At the end it explodes for {end} damage within {end_r}.",
		"You can call {charges} meteors right after each other before you have to wait. Each deals {mult} damage."],
	"leaping_light": ["Lightning strikes an enemy where you aim and jumps on to others within {r}, up to {n} enemies in all. Each takes {mult} damage.",
		"The lightning strikes up to {n} enemies instead of {was.n}.",
		"A slow ball of lightning flies ahead for {dur} s. It strikes everyone within {r} for {mult} damage every {tick} s. It costs {cost} Power.",
		"Throws {forks} bolts at once. Each strikes up to {n} enemies for {mult} damage.",
		"Lightning pours from your hand for as long as you hold the button: {mult} damage every {tick} s to everyone in a line of {len}. It {stuns}."],
	"unmaking_ray": ["A ray shoots from your hand for as long as you hold the button and turns with you. Everyone in a line of {len} takes {mult} damage every {tick} s. Costs {cost} Power every {dur} s.",
		"{n} rays at once, side by side. Each deals {mult} damage every {tick} s.",
		"{n} bolts fly out instead. Each finds an enemy by itself and deals {mult} damage.",
		"A small star flies ahead for {dur} s. It pulls in everyone within {r} and deals {mult} damage every {tick} s, then explodes for {end} damage within {end_r}. It costs {cost} Power, the cooldown is {cd} s.",
		"The ray is much wider and deals {mult} damage every {tick} s. It costs {cost} Power."],
	# --- knight
	"righteous_blow": ["A hammer of light strikes everyone in front of you within {r} for {mult} damage. It costs nothing and brings {gain} Wrath. For {gift_s} s you take {gift.guard} less damage.",
		"A wide arc of fire instead: {mult} damage to everyone in front of you and beside you within {r}. It {burns}.",
		"From every enemy hit, light jumps to up to {leaves.n} more within {leaves.r} and deals {leaves.mult} damage to each.",
		"You throw the hammer instead. The first enemy it hits takes {mult} damage, and it explodes for {leaves.mult} damage to everyone within {leaves.r}.",
		"Brings {gain} Wrath instead of {was.gain}. For {gift_s} s, each time you are hit, everyone within {same.thorny} takes {gift.thorns} damage."],
	"reaping_circle": ["Swing a flail of light in a wide arc. Everyone in front of you and beside you within {r} takes {mult} damage.",
		"Deals {mult} damage instead of {was.mult} and {burns}.",
		"Deals {mult} damage and pulls everyone it hits to you.",
		"For {gift_s} s after each swing {gift.lifesteal} of the damage you deal heals you.",
		"You keep spinning for as long as you hold the button. Everyone within {r} takes {mult} damage every {tick} s and is pulled to you. Costs {cost} Wrath every {dur} s."],
	"shield_bash": ["Charge a few steps forward behind a shield of light. Everyone in front of you within {r} takes {mult} damage and is pushed back.",
		"The shield breaks into {leaves.n} splinters that fly on. Each deals {leaves.mult} damage and goes through up to {leaves.pierce} enemies.",
		"It also {stuns} and {weakens}.",
		"A wall of shields runs {len} straight ahead instead. Everyone in its way takes {mult} damage and is pushed along.",
		"It {burns}, and the floor burns for {leaves.dur} s: {leaves.mult} damage every {leaves.tick} s within {leaves.r}."],
	"shield_throw": ["Throw your shield at an enemy. It jumps on to others within {r}, up to {n} enemies in all, and comes back. Each takes {mult} damage.",
		"Each hit deals {mult} damage and {stuns}.",
		"Each hit deals {mult} damage and bursts: another {leaves.mult} damage to everyone within {leaves.r}.",
		"You throw {forks} shields at once. Each hits up to {n} enemies for {mult} damage.",
		"The shield flies straight ahead through everyone and back again. It deals {mult} damage on the way out and again on the way back."],
	"circling_bells": ["Every cast adds a hammer that circles around you for {dur} s, wherever you go. Each enemy it touches takes {mult} damage, again and again. {most} can circle at once; after that a cast renews the oldest and makes it a quarter stronger, up to double.",
		"Every cast adds {n} hammers. Each deals {mult} damage, and {most} can circle at once.",
		"The hammers are much bigger, hit far more enemies and count as heavy attacks. Each deals {mult} damage, and {most} can circle at once.",
		"Deals {mult} damage and {burns}. The ring is wider: {r} instead of {was.r}.",
		"The hammers stay close to you, for {dur} s instead of {was.dur}. Each one that circles you lowers the damage you take by {wall}."],
	"heaven_fist": ["Lightning strikes the place you aim at: {mult} damage to everyone within {hit_r}. From there {leaves.n} smaller bolts fly out in all directions for {leaves.mult} damage each.",
		"Instead of the smaller bolts, light jumps from enemy to enemy, up to {leaves.n} times, for {leaves.mult} damage each.",
		"Instead of the smaller bolts, a storm of light stays there for {leaves.dur} s: {leaves.mult} damage every {leaves.tick} s within {leaves.r}.",
		"The floor splits over {len} straight ahead instead. Everyone in the way takes {mult} damage, and it {stuns}.",
		"Lightning strikes {n} times around the place you aim at. Each deals {mult} damage within {hit_r} and sends out {leaves.n} smaller bolts for {leaves.mult} damage each."],
	"heaven_ray": ["A pillar of light comes down and moves from enemy to enemy for {dur} s. Everyone within {r} of it takes {mult} damage every {tick} s.",
		"{n} smaller pillars, each going its own way. Each deals {mult} damage every {tick} s within {r}.",
		"Stays for {dur} s and deals {mult} damage every {tick} s. Then it explodes for {end} damage to everyone within {end_r}.",
		"The pillar deals {mult} damage every {tick} s, {stuns} and pushes them along.",
		"The pillar stays around you and moves with you. Everyone within {r} takes {mult} damage every {tick} s."],
	"deep_pull": ["After {wait} s light bursts out of the floor around you. Everyone within {r} takes {mult} damage. For {gift_s} s your basic attacks deal {gift.plain_dmg} more damage.",
		"Pulls in everyone within {r} at once, then strikes everyone within {same.smash} of you for {mult} damage and {stuns}.",
		"Strikes at once, without waiting, for {mult} damage.",
		"It also heals {heal} of your life, and for {gift_s} s everything else you do deals {gift.damage} more damage too.",
		"Reaches {r} instead of {was.r} and throws enemies back. It {stuns} and {weakens}."],
	"hallowed_ground": ["Holy fire covers the floor under you for {dur} s. Enemies within {r} take {mult} damage every {tick} s, and it {burns}. While you stand on it you deal {shelter.might} more damage and take {shelter.guard} less.",
		"While you stand on it you take {shelter.guard} less damage instead of {was.shelter.guard}.",
		"While you stand on it you also heal {mend} of your life every {tick} s.",
		"Deals {mult} damage every {tick} s instead of {was.mult}, and it {weakens}.",
		"The holy ground stays around you and moves with you. It deals {mult} damage every {tick} s within {r}. The cooldown is {cd} s."],
	"iron_vow": ["Always, while it is on your bar: you take {aura.guard} less damage. When you use it: a shield worth {ward} of your life, another {mods.guard} less damage for {dur} s, and basic attacks deal {mods.plain_dmg} more in that time.",
		"Always: you regain {aura.regen} of your life a second instead of taking less damage. Used: it also heals {heal} of your life at once.",
		"Instead of taking less damage, always: you attack {aura.attack_speed} faster and have {aura.crit} more critical chance. Used, for {dur} s: {mods.attack_speed} faster, {mods.crit} more critical chance, {mods.damage} more damage and {mods.guard} less damage taken.",
		"Instead of taking less damage, always: each time you are hit, everyone within {same.thorny} takes {aura.thorns} damage. Used: another {mods.thorns} damage on top, for {dur} s.",
		"Always: you take {aura.guard} less damage. Used, for {dur} s: {mods.guard} less damage and {mods.max_health} more life, and the shield is worth {ward} of your life."],
	"iron_skin": ["Your skin turns to steel: for {dur} s you take {mods.guard} less damage, and your basic attacks deal {mods.plain_dmg} more.",
		"While it lasts, each time you are hit, everyone within {same.thorny} takes {mods.thorns} damage.",
		"Lasts {dur} s instead of {was.dur} s.",
		"When it ends, the steel flies apart: {leaves.mult} damage to everyone within {leaves.r}, and it {stuns}.",
		"While it lasts you also run {mods.move_speed} faster and cannot be slowed or stunned."],
	"blinding_shield": ["Light flashes from your shield. Everyone in front of you within {r} takes {mult} damage. It {stuns} and {weakens}.",
		"Hits everyone around you within {r} for {mult} damage; it {weakens} but does not stun. Costs nothing, brings {gain} Wrath. You take {gift.guard} less damage for {gift_s} s.",
		"For {gift_s} s afterwards you deal {gift.damage} more damage.",
		"Deals {mult} damage instead of {was.mult} and also {burns}.",
		"Reaches far to both sides, and stuns enemies for {stun} instead of {was.stun}."],
	"iron_charge": ["Ride a horse of light for {dur} s, more than twice as fast as you run. Everyone within {r} of you takes {mult} damage every {tick} s.",
		"You ride for {dur} s instead of {was.dur} s, and it costs no Wrath.",
		"The floor burns behind you for {trail.dur} s: {trail.mult} damage every {trail.tick} s to everyone on it. The horse {burns}.",
		"Chains drag everyone you ride past along with you. Deals {mult} damage every {tick} s.",
		"Deals {mult} damage every {tick} s instead of {was.mult}, {stuns} and throws them aside."],
	"falling_star": ["Jump up to {dist} to the place you aim at and come down with a giant sword. Everyone within {r} takes {mult} damage.",
		"It {burns}, and the floor burns for {leaves.dur} s where you land: {leaves.mult} damage every {leaves.tick} s within {leaves.r}.",
		"It {stuns}, and a shock wave runs on from there: {leaves.mult} damage to everyone within {leaves.r}.",
		"You can jump {charges} times right after each other before you have to wait.",
		"Landing heals {heal} of your life, and another {gift.regen} a second for {gift_s} s."],
	"old_guard": ["Call {n} knights of light for {dur} s. First their shields charge ahead for {also.mult} damage, then each strikes every {ally.rate} s for {ally.hit} damage. While they are with you, you take {mods.guard} less damage.",
		"Calls {n} knights instead of {was.n}. Each strikes for {ally.hit} damage.",
		"Calls only their captain. He strikes every {ally.rate} s for {ally.hit} damage.",
		"While they are with you, you take {mods.guard} less damage instead of {was.mods.guard}.",
		"While they are with you, you also deal {mods.damage} more damage."],
	"day_of_stones": ["For {dur} s, {n} huge burning rocks fall around the place you aim at. Each deals {mult} damage to everyone within {hit_r}. It {burns}.",
		"{n} giant rocks fall instead of {was.n}. Each deals {mult} damage within {hit_r}.",
		"{n} smaller rocks fall over a wider area. Each deals {mult} damage within {hit_r}.",
		"Rocks of ice instead. Each deals {mult} damage and {stuns}.",
		"For {dur} s, {n} rocks fall around you and move with you, each on an enemy. Each deals {mult} damage within {hit_r}."],
	"oath_kept": ["For {dur} s you deal {mods.damage} more damage, basic attacks another {mods.plain_dmg}, attack {mods.attack_speed} faster, take {mods.guard} less damage and regain {mods.power_regen} more Wrath a second. Your hits send light to {answer.n} enemies for {answer.mult} damage each, every {answer.rest} s at most. At the start everyone within {r} is stunned for {stun}.",
		"{mods.damage} more damage, and {mods.splash} of each spell hit also strikes up to {same.beside_n} enemies within {same.beside} of the target.",
		"{mods.guard} less damage taken and a shield worth {ward} of your life. If you would die in that time, you survive once with {saves.life} of your life. You deal {mods.damage} more damage and attack {mods.attack_speed} faster.",
		"You attack {mods.attack_speed} faster, run {mods.move_speed} faster, and cooldowns are {mods.special_cd} shorter. You deal {mods.damage} more damage and take {mods.guard} less.",
		"You deal {mods.damage} more damage instead of {was.mods.damage}, and {mods.lifesteal} of it heals you. You no longer take less damage."],
}

## The same for the mage's spells as the Phoenix Ledger makes them (CloseData).
const CLOSE: Dictionary = {
	"fireball": ["No ball: a burning chain sweeps in front of you. Everyone within {r} takes {mult} damage. It {burns}.",
		"The chain reaches {r} instead of {was.r} and deals {mult} damage. It costs {cost} Power.",
		"The chain deals {mult} damage and explodes at its end: another {leaves.mult} damage to everyone within {leaves.r}.",
		"The chain strikes {times} times in a row, for {mult} damage each.",
		"Both chains go all the way round you: everyone within {r} takes {mult} damage."],
	"ice_teeth": ["The lance stays in your hand. You step forward and stab everyone straight in front of you within {r} for {mult} damage. It {chills}.",
		"The stab deals {mult} damage instead of {was.mult}.",
		"The lance is longer and wider: it reaches {r} instead of {was.r} and deals {mult} damage.",
		"The lance deals {mult} damage and breaks: its splinters deal another {leaves.mult} damage to everyone within {leaves.r}.",
		"Costs {cost} Power instead of {was.cost}."],
	"leaping_light": ["Both chains whirl once around you, full of lightning: {mult} damage to everyone within {r}. Then lightning jumps on to {leaves.n} more enemies for {leaves.mult} damage each.",
		"The lightning jumps on to up to {leaves.n} enemies instead of {was.leaves.n}, for {leaves.mult} damage each.",
		"{n} balls of lightning on your chains circle you for {dur} s and hit everyone near you for {mult} damage every {tick} s. It costs {cost} Power, the cooldown is {cd} s.",
		"The chains whirl {times} times in a row, for {mult} damage each. Each time lightning jumps on for {leaves.mult} damage.",
		"The chains keep whirling for as long as you hold the button: {mult} damage every {tick} s to everyone within {r}. It {stuns}."],
	"unmaking_ray": ["The ray becomes a blade of light in your hand. Hold the button and turn: everyone in front of you within {len} takes {mult} damage every {tick} s.",
		"{n} blades at once. Each deals {mult} damage every {tick} s.",
		"{n} blows of light strike enemies within {r} of you by themselves, for {mult} damage each.",
		"A small star in your fist pulls in everyone within {r} and explodes for {mult} damage. It costs {cost} Power, the cooldown is {cd} s.",
		"The blade is much wider and deals {mult} damage every {tick} s. It costs {cost} Power."],
	"ring_of_frost": ["Chains of ice catch everyone within {r} and pull them to you. Then the cold bursts out: {mult} damage to everyone within {same.smash}. It {chills}.",
		"The chains reach {r} instead of {was.r}.",
		"The cooldown is {cd} s instead of {was.cd} s.",
		"Freezes enemies solid: it {stuns} instead of slowing them, and deals {mult} damage.",
		"It also {weakens}."],
	"thunderstep": ["Throw a chain at the first enemy ahead, up to {dist} away. It pulls you there, and everyone in your way takes {mult} damage.",
		"Where you land, a burst of frost deals {leaves.mult} damage within {leaves.r} and {chills}.",
		"Where you land, lightning deals {leaves.mult} damage within {leaves.r} and {stuns}.",
		"You can do it {charges} times right after each other before you have to wait.",
		"It {burns}, and your way burns behind you for {trail.dur} s: {trail.mult} damage every {trail.tick} s to everyone on it."],
	"thunder_strike": ["Your fist comes down with lightning. Everyone in front of you within {r} takes {mult} damage, and it {stuns}.",
		"You strike {times} times in a row, for {mult} damage each.",
		"From there lightning jumps on to up to {leaves.n} more enemies for {leaves.mult} damage each.",
		"After {wait} s both fists strike the floor: everyone around you within {r} takes {mult} damage. The cooldown is {cd} s.",
		"A storm cloud follows you for {dur} s. {n} bolts strike enemies within {r} of you, for {mult} damage each. The cooldown is {cd} s."],
	"falling_sun": ["You are the meteor: leap up to {dist}, burning. Everyone within {r} of where you land takes {mult} damage. It {burns}.",
		"You land for {mult} damage, and then {leaves.n} smaller meteors fall around you for {leaves.mult} damage each.",
		"The floor burns for {leaves.dur} s where you land: {leaves.mult} damage every {leaves.tick} s within {leaves.r}.",
		"You do not leap. For {dur} s you spin like a burning wheel: everyone within {r} takes {mult} damage every {tick} s and is pulled to you.",
		"You can leap {charges} times right after each other before you have to wait. Each deals {mult} damage."],
	"magic_circle": ["The circle moves with you for {dur} s. You deal {shelter.might} more damage, and enemies within {r} take {mult} damage every {tick} s.",
		"Your ice spells deal {shelter.el_frost} more damage and all spells {shelter.skill_dmg} more. The circle hurts enemies in it and {chills}.",
		"Your fire spells deal {shelter.el_fire} more damage and all spells {shelter.skill_dmg} more. The circle hurts enemies in it and {burns}.",
		"Your thunder spells deal {shelter.el_storm} more damage and all spells {shelter.skill_dmg} more. Enemies in the circle take {mult} damage every {tick} s.",
		"Your arcane spells deal {shelter.el_arcane} more damage and all spells {shelter.skill_dmg} more. Enemies in the circle take {mult} damage every {tick} s."],
}

## What a spell does. s: as SkillsData.find gives it, or CloseData.of.
static func text(s: Dictionary) -> String: return _told(s, -1)
## What its k-th enhancement makes of it.
static func says(s: Dictionary, k: int) -> String: return _told(s, k)

static var _done: Dictionary = {}      ## once made they stay
static func _told(s: Dictionary, k: int) -> String:
	var close: bool = s.get("close", false)
	var key := "%s%s%d" % [s.id, "+" if close else "", k]
	if not _done.has(key):
		var raw: Dictionary = CloseData.SPELLS[s.id] if close else SkillsData.find(s.id as String)
		_done[key] = fill((CLOSE if close else TEXT)[s.id][k + 1] as String, SkillsData.with_rune(raw, k), raw)
	return _done[key]

static var _holes: RegEx
## Every {hole} filled from the spell (now), or from what it was.
static func fill(t: String, now: Dictionary, was: Dictionary) -> String:
	if _holes == null: _holes = RegEx.create_from_string("\\{([a-z0-9_.]+)\\}")
	var out := ""
	var at := 0
	for m in _holes.search_all(t):
		out += t.substr(at, m.get_start() - at) + _hole(m.get_string(1), now, was)
		at = m.get_end()
	return out + t.substr(at)

static func pc(v: float) -> String: return GemData.num(roundf(absf(v) * 100.0) if absf(v) >= 0.1 else absf(v) * 100.0) + "%"

static func _hole(what: String, now: Dictionary, was: Dictionary) -> String:
	if what == "most": return str(SkillRunner.belt_most(now))
	if what.begins_with("was."): return _hole(what.substr(4), was, was)
	if what.begins_with("same."):
		var v: float = SAME[what.substr(5)]
		return GemData.num(v / METRE) + " m" if v > 20.0 else GemData.num(v) if what.ends_with("_s") or what.ends_with("_n") else pc(v)
	if what.begins_with("ally."): return _ally(what.substr(5), now)
	if not what.contains(".") and not now.has(what): return _phrase(what, now)
	var v: Variant = now
	for step in what.split("."): v = (v as Dictionary)[step]
	return _say(what.get_slice(".", what.get_slice_count(".") - 1), v as float)

static func _say(key: String, v: float) -> String:
	if key in LONG: return GemData.num(v / METRE) + " m"
	if key in PLAIN: return GemData.num(v) if v >= 0.1 and is_equal_approx(v * 10.0, roundf(v * 10.0)) else String.num(v, 2)
	return pc(v)

## What happens to them, always in the same words, with the spell's own strength of it.
static func _phrase(what: String, now: Dictionary) -> String:
	var sway := SkillRunner.SWAY
	var hold: float = now.get("hold", 1.0)
	match what:
		"burns": return "sets them on fire (%s damage a second for %s s)" % [pc(sway.burn), GemData.num(SAME.burn_s)]
		"poisons": return "poisons them (%s damage a second for %s s)" % [pc((sway.poison as float) * (now.get("venom", 1.0) as float)), GemData.num(SAME.poison_s)]
		"stuns": return "stuns them for %s" % _phrase("stun", now)
		"stun_": return "stun them for %s" % _phrase("stun", now)
		"stun": return GemData.num((sway.stun as float) * hold) + " s"
		"chills": return "slows them by half for %s s" % GemData.num((sway.chill as float) * hold)
		"weakens": return "weakens them for %s s (they deal %s less, take %s more)" % [GemData.num(sway.weak), pc(SAME.deals), pc(SAME.takes)]
		"brand": return GemData.num(sway.brand) + " s"
		"feeds": return "heals you for up to %s of your life and brings up to %s Power" % [pc(FEED[0]), GemData.num(FEED[1])]
		"doom": return pc(sway.doom)
		"shard": return pc((now.mult as float) * 0.45)      # SkillRunner._shatter
	push_error("SpellWords: nothing is called %s (%s)" % [what, now.get("id", "")])
	return "?"

## Whoever it calls: how hard one blow of theirs is, beside a second of his own (Ally.power), how often, how many at once.
static func _ally(what: String, now: Dictionary) -> String:
	var who: Dictionary = HelpersData.ALLIES[now.kind]
	match what:
		"hit": return pc((who.dmg as float) / 14.0 * (1.0 + ((now.get("mods", {}) as Dictionary).get("minion_dmg", 0.0) as float)))
		"rate": return GemData.num(who.rate) if (who.rate as float) >= 1.0 or is_equal_approx((who.rate as float) * 10.0, roundf((who.rate as float) * 10.0)) else String.num(who.rate, 2)
	return str(who[what])
