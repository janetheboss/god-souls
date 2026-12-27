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

func _ready() -> void:
	InputSetup.ensure()
	if DisplayServer.get_name() != "headless":      # what moves is drawn between the steps of the game (Stage.actor)
		get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		get_tree().physics_interpolation = true
		Engine.physics_jitter_fix = 0.0
		Stage.smooth = true
	save = SaveService.load_data()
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
var _veil: CanvasLayer = null
func behind(work: Callable, say: String = "") -> void:
	if DisplayServer.get_name() == "headless":
		work.call()
		return
	if _veil != null: return      # a second press while it grows dark: once is enough
	var over := Veil.new(say)
	_veil = over
	add_child(over)
	get_tree().paused = true
	await over.to(1.0, DARK)
	get_tree().paused = false
	work.call()
	var calm := 0
	for i in 40:      # the first pictures of a place take the longest: until three in a row come as they should
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		calm = calm + 1 if Time.get_ticks_msec() - t < 34 else 0
		if calm == 3: break
	_veil = null
	await over.to(0.0, LIGHT)
	over.queue_free()

func show_menu() -> void:
	hub = null
	run = null
	_swap(null)
	hud.visible = false
	Hub.ahead()      # he will be there in a moment
	screens.main_menu(SaveService.exists(), behind.bind(go_hub, "Loading"), behind.bind(_new_game, "Loading"), _settings_from_menu, func() -> void: get_tree().quit())

func _exit_tree() -> void: Hub.joined()

func _new_game() -> void:
	save = SaveService.reset()
	SaveService.save_data(save)
	go_hub()

func _settings_from_menu() -> void:
	screens.settings(save, func() -> void:
		SaveService.save_data(save)
		show_menu())

func go_hub() -> void:
	screens.close()
	run = null
	audio.set_mood(0)
	Auras.fetch()
	WeaponArt.fetch(RelicsData.pool(save["class"] as String).map(func(id: String) -> Array: return ["res://art/icons/relics/%s.png" % id, 0.0]), false)      # what he may find
	hub = Hub.new()
	hub.save = save
	_swap(hub)
	hub.refresh_hero()
	hub.interacted.connect(_on_interact)
	hud.bind(hub.player, save)
	hub.player.health.died.connect(func() -> void: hub.player.health.reset())
	var told := []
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

func _on_interact(id: String) -> void:
	match id:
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
		"ferryman", "keeper":
			var news := StoryData.has_new(save, id)
			var lines := StoryData.talk(save, id)   # next story beat (and its gift) or an idle line
			SaveService.save_data(save)
			if news: screens.dialogue(GuideUi.NAME[id] as String, lines, func() -> void: screens.guide(save, id, "", screens.close), 0, screens.close)
			else: screens.guide(save, id, lines[0] as String, screens.close)

## The deepest enhanced rift that stands open to him: one beyond the last he closed, or where what he deals belongs.
static func opened(from: Dictionary) -> int:
	return clampi(maxi((from.rift_best as int) + 1, RiftData.fits(RiftData.known((from.get("deals", {}) as Dictionary).get(from["class"], {}) as Dictionary, RiftData.guess(Chest.state(from, from["class"] as String).seen())))), 1, RiftData.MAX_LEVEL)

## level 0: the dungeon, at a tier (-1: as it fits him). 1 and up: an enhanced rift, which takes a keystone. on: the dungeon he has left goes on.
func start_run(level: int = 0, terms: Array = [], tier: int = -1, on: bool = false) -> void:
	level = clampi(level, 0, opened(save))
	var from: Dictionary = save.get("down", {}) if on and level == 0 else {}
	if not from.is_empty(): save["class"] = from.cls
	if level > 0:
		if (save.keystones as int) < 1:
			return
		save.keystones = (save.keystones as int) - 1
		SaveService.save_data(save)
	screens.close()
	hub = null
	run = RunController.new()
	run.screens = screens
	run.veil = behind
	_swap(run)
	run.finished.connect(_on_run_finished)
	run.room_loaded.connect(func(r: Room) -> void:
		audio.set_mood(r.def.theme as int)
		r.seal_broken.connect(func() -> void: audio.set_mood(r.def.theme as int, true)))
	run.start(save, save["class"] as String, -1, level, terms, tier, from)
	if level == 0: save.tier[save["class"]] = run.rs.tier
	hud.bind(run.player, save, run.rs, run)
	(save.stats as Dictionary).runs += 1
	SaveService.save_data(save)

func _on_run_finished(victory: bool, summary: Dictionary) -> void:
	var conv := ProgressionData.VICTORY_CONVERSION if victory else ProgressionData.DEATH_CONVERSION
	var level: int = summary.level
	var late: bool = summary.get("late", false)
	var gained := int((summary.shards as int) * conv) + (roundi(ProgressionData.VICTORY_BONUS * RiftData.shard_mult(level) * WagerData.pays(summary.get("terms", []) as Array)) if victory and level > 0 and not late else 0)
	if victory and level == 0:
		save.keystones = (save.keystones as int) + TierData.keys(summary.get("tier", 0) as int)
	elif victory and not late:   # an enhanced rift closed in time gives its keystone back: the climb goes on, the faster the farther
		save.keystones = (save.keystones as int) + 1
		save.rift_best = mini(maxi(save.rift_best as int, level + RiftData.opens(summary.get("time", 0.0) as float) - 1), RiftData.MAX_LEVEL)
	save.shards = (save.shards as int) + gained
	var st: Dictionary = save.stats
	st.kills += summary.kills as int
	st.best_floor = maxi(st.best_floor as int, (summary.floor as int) + (1 if victory else 0))
	if victory: st.wins += 1      # (how often he fell, RunController has counted)
	SaveService.save_data(save)
	screens.end_screen(victory, summary, gained, behind.bind(go_hub), save, func(l: int, terms: Array, tier: int, on: bool) -> void: behind(start_run.bind(l, terms, tier, on)))

## Back to the town. A dungeon waits for him at the start of this floor; an enhanced rift does not: he gets of its shards what falling out of it would leave him.
func leave_run() -> void:
	if run.rs.level > 0: run.finish(false)
	else: behind(go_hub)

func _open_sheet(at: String = "") -> void:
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
	if e.is_action_pressed("pause") and not screens.open and (hub != null or run != null):
		screens.pause(screens.close, func() -> void:
			screens.settings(save, func() -> void:
				SaveService.save_data(save)
				screens.close()), leave_run if run != null else show_menu, run, save)
