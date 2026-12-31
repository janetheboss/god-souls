class_name Game
extends Node
## Top-level flow: menu -> hub -> run -> end screen -> hub. Owns save data, HUD, screens, debug menu.

var save: Dictionary = {}
var hud: Hud
var audio: Audio
var screens: Screens
var debug: DebugMenu
var hub: Hub
var run: RunController
var scene: Node
var party: Party           ## who plays with him
var shared: OpenRift       ## the rift that is open
var trade: Trade           ## the table between him and another

func _ready() -> void:
	get_tree().process_frame.connect(Cores.tick)
	InputSetup.ensure()
	if DisplayServer.get_name() != "headless":      # what moves is drawn between the steps of the game (Stage.actor)
		get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		get_tree().physics_interpolation = true
		Engine.physics_jitter_fix = 0.0
		Stage.smooth = true
	save = SaveService.load_data()
	SaveService.keep_day()
	Books.watch(save)
	InputSetup.apply(save.settings as Dictionary)
	Looks.window(save.settings as Dictionary)
	Looks.apply(save.settings as Dictionary, get_tree())
	var fx := PixelFx.new()
	fx.add_to_group("pixel_fx")
	add_child(fx)
	fx.set_size_level(int((save.settings as Dictionary).get("pixel", 1)))
	get_viewport().size_changed.connect(func() -> void: fx.set_size_level(int((save.settings as Dictionary).get("pixel", 1))))
	audio = Audio.new()
	add_child(audio)
	audio.apply_settings(save.settings as Dictionary)
	hud = Hud.new()
	add_child(hud)
	screens = Screens.new()
	add_child(screens)
	party = Party.new()
	party.game = self
	party.told.connect(tell)
	add_child(party)
	shared = OpenRift.new(self, party)
	add_child(shared)
	trade = Trade.new(self)
	screens.party_ui = PartyUi.new(self)
	if SaveService.workshop():      # nobody who is given the game has it
		debug = DebugMenu.new()
		debug.game = self
		add_child(debug)
	if DisplayServer.get_name() != "headless":
		add_child(Pointer.new())
		add_child(Pace.new())
		pace(save.settings as Dictionary)
	show_menu()

## How many pictures a second: the screen's own rate, divided until it is 100 or below, so that each is shown equally long and the graphics card stays cool.
## One that has to draw 144 of them runs hot, slows itself down, and the game stutters.
static func calm(rate: float) -> int:
	return roundi(rate / ceilf(rate / 100.0)) if rate > 0.0 else 60

## Pace holds it there, or at less where the computer cannot keep up.
static func pace(settings: Dictionary) -> void:
	var screen := DisplayServer.screen_get_refresh_rate()
	Engine.max_fps = 0 if settings.fps == 1 else calm(screen)
	if is_instance_valid(Pace.one): Pace.one.want(screen, settings.fps == 1)

func _swap(n: Node) -> void:
	if scene != null and is_instance_valid(scene):
		scene.queue_free()
	scene = n
	if n != null:
		add_child(n)
		move_child(n, 0)

## It grows dark, then what takes a moment is done where nobody sees the picture stand still, then it grows light again. Without a screen: at once.
const DARK := 0.14
const LIGHT := 0.3
static var veiled: bool = DisplayServer.get_name() != "headless"      ## (tests/test_gate.gd wants it there too)
var _veil: CanvasLayer = null
var _dark: bool = false      ## it is dark right now, and the work is being done
func behind(work: Callable, say: String = "") -> void:
	if not veiled or _dark:      # (_dark: the work of one asks for another. A gate opens a rift, and the rift lets him in)
		work.call()
		return
	if _veil != null: return      # a second press while it grows dark: once is enough
	var over := Veil.new(say)
	_veil = over
	add_child(over)
	get_tree().paused = not Screens.live
	await over.to(1.0, DARK)
	get_tree().paused = false
	Cores.hold = true
	var until := Time.get_ticks_msec() + 15000      # what is still being read first comes to its end: a place is built best with nobody else at work
	while not Cores.idle() and Time.get_ticks_msec() < until: await get_tree().process_frame
	_dark = true
	work.call()
	_dark = false
	Cores.hold = false
	var calm := 0
	for i in 40:      # the first pictures of a place take the longest: until three in a row come as they should
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		calm = calm + 1 if Time.get_ticks_msec() - t < 34 and Puppets.ready() else 0
		if calm == 3: break
	_veil = null
	await over.to(0.0, LIGHT)
	over.queue_free()

func _process(delta: float) -> void:
	var what := Books.look(delta)
	if what.is_empty(): return
	tell("%s changed from outside the game, and %s as before again." % [", ".join(what.map(func(k: String) -> String: return {"rift_best": "Your levels", "ladder": "The scoreboard"}.get(k, "Your " + k))) + (" were" if what != ["ladder"] and what != ["paragon"] else " was"), "are" if what != ["ladder"] and what != ["paragon"] else "is"])
	if run != null and is_instance_valid(run) and run.referee != null: run.referee.call_out("your things were changed from outside")

## News he should read, wherever he is.
func tell(words: String) -> void: hud.say(words)

func show_menu() -> void:
	party.leave()
	shared.done()
	hub = null
	run = null
	_swap(null)
	hud.visible = false
	var title := screens.main_menu(save, SaveService.exists(), behind.bind(go_hub, "Loading"), func(cls: String) -> void: behind(_new_game.bind(cls), "Loading"), _settings_from_menu, func() -> void: get_tree().quit())
	title.built.connect(Hub.ahead)      # he will be there in a moment. (Not before the title has read its pictures: with the other cores at it from the first moment one start in six fell over in the engine's picture reader)

## Whatever other cores still read is taken in before the game closes: they wait for this one to pass it on, and it would wait for them, for ever.
func _exit_tree() -> void:
	SaveService.joined()      # what was just won is on the disk before the game closes
	Hub.joined()
	WeaponArt.fetch([], true)
	Cores.land()

func _new_game(cls: String = "knight") -> void:
	SaveService.keep_aside()
	var his: Dictionary = save.settings      # his keys, his sound, his picture: they are not part of the game he throws away
	save = SaveService.reset()
	save["settings"] = his
	Books.watch(save)
	save["class"] = cls
	SaveService.save_data(save)
	go_hub()

func _settings_from_menu() -> void:
	screens.settings(save, func() -> void:
		SaveService.save_data(save)
		show_menu())

func go_hub() -> void:
	if shared.open() and run != null and shared._spot.is_empty(): shared.done()      # not left, only dropped
	screens.close()
	run = null
	audio.set_mood(0)
	Auras.fetch()
	WeaponArt.fetch(RelicsData.pool(save["class"] as String).map(func(id: String) -> Array: return ["res://art/icons/relics/%s.png" % id, 0.0]), false)      # what he may find
	hub = Hub.new()
	hub.save = save
	_swap(hub)
	hub.refresh_hero()
	hub.sealed = shared.sealed
	hub.others = TownNet.new(party, hub)
	hub.others.at_page = func() -> String: return screens._title if screens.open else ""
	hub.add_child(hub.others)
	if party.together():      # side by side, each in a place of his own
		var all := party.ids() + [party.me()]
		all.sort()
		Room._put(hub.player, Room.next_to(Hub.START, all.find(party.me()), hub.map))
	hub.dressed.connect(party.dress_anew)
	party.dress_anew()
	if shared.open(): hub.portal("Back into the rift")
	hub.interacted.connect(_on_interact)
	hud.bind(hub.player, save)
	hub.player.health.died.connect(func() -> void: hub.player.health.reset())
	var told := []
	if save.has("harmed"):
		told.append("Your save was damaged, or changed from outside the game, and cannot be used. %s The damaged one lies beside it, with .broken at its end." % ("The last good one has been taken." if save.harmed else "There was no good one left."))
		save.erase("harmed")
	if save.has("news"):      # what became of his common, rare and epic things
		var n: Array = save.news
		save.erase("news")
		told.append_array((["What was common, rare or epic is no more. Only what has a name stays: legendaries, and the pieces of sets."]
			+ (["%d such thing%s you wore. In %s place lies a legendary of the same kind and level." % [n[0], "" if n[0] == 1 else "s", "its" if n[0] == 1 else "their"]] if n[0] > 0 else [])
			+ (["The other %d became %d shards. They lie with yours." % [n[1], n[2]]] if n[1] > 0 else [])))
	if save.has("paid_back"):
		told.append("The armourer has packed up. What you bought from him is gone, and the strength it gave with it. All %d shards you paid lie with yours again." % save.paid_back)
		told.append("Take them to the Paragon Stone, right of the Altar of Paths. What you put in there, nobody packs up.")
		save.erase("paid_back")
	if not told.is_empty():
		SaveService.save_data(save)
		screens.dialogue("Keeper of Wagers", told, screens.close)

const SEALED := "While your keystone rift is open, nothing about you can be changed. Close it, or abandon it (Esc)."
func _on_interact(id: String) -> void:
	if id in ["altar", "paragon", "table", "cube", "chest"] and shared.sealed(): return tell(SEALED)
	match id:
		"back": shared.back()
		"gate":
			screens.rift_gate(save, func(level: int = 0, terms: Array = [], tier: int = -1, on: bool = false) -> void: behind(start_run.bind(level, terms, tier, on)), screens.close)
		"altar":
			screens.altar(save, func() -> void:
				screens.close()
				hub.refresh_hero())
		"paragon":
			screens.altar(save, func() -> void:
				screens.close()
				hub.refresh_hero(), "", "paragon")
		"table":
			screens.wager_table(save, func() -> void:
				screens.close()
				hub.refresh_hero())
		"cube":
			screens.cube(save, func() -> void:
				screens.close()
				hub.refresh_hero())
		"chest":
			_open_sheet()
		"ferryman", "keeper", "veteran":
			var news := StoryData.has_new(save, id)
			var lines := StoryData.talk(save, id)   # next story beat (and its gift) or an idle line
			SaveService.save_data(save)
			if news: screens.dialogue(GuideUi.NAME[id] as String, lines, func() -> void: screens.guide(save, id, "", screens.close), 0, screens.close)
			else: screens.guide(save, id, lines[0] as String, screens.close)

## The deepest keystone rift that stands open to him: the one behind the last he has beaten in time.
static func opened(from: Dictionary) -> int: return clampi((from.rift_best as int) + 1, 1, RiftData.MAX_LEVEL)

## Opens one, for himself or for the party (OpenRift.begin). level 0: a normal rift, at a tier (-1: as it fits him). 1 and up: a keystone rift, which takes a keystone.
## on: the rift he has left goes on.
func start_run(level: int = 0, terms: Array = [], tier: int = -1, on: bool = false) -> void:
	level = clampi(level, 0, opened(save))
	if on and level == 0 and shared.open(): return shared.back()
	var from: Dictionary = save.get("down", {}) if on and level == 0 else {}
	if level == 0 and tier < 0:
		var cls: String = from.get("cls", save["class"])
		var worn := Chest.state(save, cls)
		tier = TierData.fits(RiftData.known((save.get("deals", {}) as Dictionary).get(cls, {}) as Dictionary, RiftData.guess(worn.seen(), worn.dream())), RunState.numbers(screens._as_worn(save, cls))[1])
	shared.begin(level, terms, tier, from)

## He is in it from now on (OpenRift). here: the rift as it is; spot: what was his in it when he left it.
func enter_rift(r: RunController, here: Dictionary, spot: Dictionary) -> void:
	var from: Dictionary = here.get("from", {})
	if not from.is_empty(): save["class"] = from.cls
	screens.close()
	hub = null
	run = r
	run.screens = screens
	run.veil = behind
	run.sealed = here.level > 0
	_swap(run)
	run.won.connect(_credit)
	run.finished.connect(_on_run_finished)
	run.room_loaded.connect(func(rm: Room) -> void:
		audio.set_mood(rm.def.theme as int)
		rm.seal_broken.connect(func() -> void: audio.set_mood(rm.def.theme as int, true)))
	run.start(save, save["class"] as String, -1, here.level, here.terms, here.tier, from, [], here)
	if not spot.is_empty():
		run.rs.kills = spot.kills
		run.floors = spot.floors
		run.rs.used = spot.used
		for u in run.rs.used.get(run.rs.floor_i, []): run.room.surprises.spend(u)
		run.bet_back(spot.bet)
		run.found.assign((spot.found as Array).filter(func(it: Dictionary) -> bool: return (save.items as Dictionary).has(it.get("uid", ""))))
		for it in run.found: if not run.bag.any(func(o: Dictionary) -> bool: return is_same(o, it)): run.bag.append(it)
		run.player.boons.blessed = (spot.blessed as Dictionary).duplicate()
		run.player.apply_mods()
		run.player.health.reset()
	if here.level == 0: save.tier[save["class"]] = run.rs.tier
	else: run.rs.goal = Ladder.best(save, save["class"], here.level, party.ids().map(func(id: int) -> String: return party.them[id].card["class"]))
	_rank = {}
	hud.bind(run.player, save, run.rs, run)
	if spot.is_empty(): (save.stats as Dictionary).runs += 1
	SaveService.save_data(save)

## What the pause menu has beside the usual.
func _ways() -> Array:
	var out: Array = [["Party", screens.party_ui.party]]
	if shared.open(): out.append(["Abandon the rift" if not shared.votes.has(party.me()) else "Do not abandon it", func() -> void:
		if not party.together() and screens._sure_of != "abandon":      # alone nobody else has to agree: he is asked twice
			screens._sure_of = "abandon"
			return tell("Abandon the rift? Its progress is lost. Press it once more.")
		screens._sure_of = ""
		screens.close()
		shared.vote()])
	return out

var _rank: Dictionary = {}      ## where the rift just closed stands on the scoreboard (Ladder.enter)
## The guardian is dead: his shards, and for a keystone rift closed in time the keystone comes back and the next level opens. (The keystones of a normal rift he has already.)
func _credit(summary: Dictionary) -> void:
	save.shards = (save.shards as int) + (summary.shards as int)
	if summary.level > 0 and not summary.late:
		save.keystones = (save.keystones as int) + 1
		if summary.unfair == "" and (summary.level as int) <= opened(save): save.rift_best = maxi(save.rift_best as int, summary.level as int)      # (a friend's deeper rift opens no level he has not come to)
		_rank = Ladder.enter(save, summary) if summary.unfair == "" else {}
	save.stats.wins += 1
	SaveService.save_data(save)

func _on_run_finished(victory: bool, summary: Dictionary) -> void:
	var st: Dictionary = save.stats      # (how often he fell, RunController has counted)
	st.kills += summary.kills as int
	st.best_floor = maxi(st.best_floor as int, (summary.floor as int) + 1)
	SaveService.save_data(save)
	if victory: party.say_all({"t": "won", "id": shared.rift.get("id")})
	party.say_all({"t": "out", "id": shared.rift.get("id")})
	shared.done()
	summary["rank"] = _rank
	screens.end_screen(victory, summary, summary.shards as int, behind.bind(go_hub), save, func(l: int, terms: Array, tier: int, on: bool) -> void: behind(start_run.bind(l, terms, tier, on)))

## Back to the town. The rift stays open: a portal there leads back to where he stood. (One whose guardian is dead is closed.)
func leave_run() -> void:
	shared.leave()

func _open_sheet(at: String = "") -> void:
	if hub != null and shared.sealed(): return tell(SEALED)
	if run != null:
		screens.sheet(save, run.player, screens.close, run, [], at)
	elif hub != null:
		screens.sheet(save, hub.player, func() -> void:
			screens.close()
			hub.refresh_hero())

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("inventory") and (hub != null or (run != null and not run.over)):
		if not screens.open:
			_open_sheet()   # Screens closes it again: this node stands still while a screen is open
		return
	if e.is_action_pressed("spells") and not screens.open and (hub != null or (run != null and not run.over)):      # wherever he stands
		if run != null: _open_sheet("spells")
		else: _on_interact("altar")
		return
	if e.is_action_pressed("map") and not screens.open and run != null:      # the floor so far, laid over the screen; once more and it is gone
		hud.map.large = not hud.map.large
		return
	if e.is_action_pressed("pause") and not screens.open and (hub != null or run != null):
		screens.pause(screens.close, func() -> void:
			screens.settings(save, func() -> void:
				SaveService.save_data(save)
				screens.close()), leave_run if run != null else show_menu, run, save, _ways())
