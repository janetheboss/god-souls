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

const FERRYMAN: Array = [
	"Move with WASD, aim with the mouse. Left click attacks, right click is your special (hold to charge bows and spears).",
	"Space dashes and makes you untouchable for an instant. Attack right after a dash for a bonus strike. Q reloads a gun.",
	"Five floors, five rooms each. The fifth room is always a guardian. Clear a room, take a boon, step through the glowing door.",
]
const KEEPER: Array = [
	"Boons are lost when you fall, but shards are not. Spend them at the Wager Tree for lasting strength.",
	"Weapons beyond the first three must be bought at the Altar. Die with half your shards; win and keep them all, plus a bounty.",
]

func _ready() -> void:
	InputSetup.ensure()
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
	show_menu()

func _swap(n: Node) -> void:
	if scene != null and is_instance_valid(scene):
		scene.queue_free()
	scene = n
	if n != null:
		add_child(n)
		move_child(n, 0)

func show_menu() -> void:
	_swap(null)
	hud.visible = false
	screens.main_menu(SaveService.exists(), go_hub, _new_game, _settings_from_menu, func() -> void: get_tree().quit())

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
	hub = Hub.new()
	_swap(hub)
	hub.interacted.connect(_on_interact)
	hub.player.equip(save.selected_weapon as String)
	hub.player.set_gear((save.armor as Dictionary).equipped as Dictionary)
	hud.bind(hub.player, save)
	hub.player.health.died.connect(func() -> void: hub.player.health.reset())

func _on_interact(id: String) -> void:
	match id:
		"gate":
			start_run()
		"weapons":
			screens.weapon_select(save, func() -> void:
				screens.close()
				hub.player.equip(save.selected_weapon as String))
		"tree":
			screens.perm_tree(save, screens.close)
		"ferryman":
			screens.dialogue("Ferryman", FERRYMAN, screens.close)
		"keeper":
			screens.dialogue("Keeper of Wagers", KEEPER, screens.close)

func start_run() -> void:
	screens.close()
	hub = null
	run = RunController.new()
	run.screens = screens
	_swap(run)
	run.start(save, save.selected_weapon as String)
	run.finished.connect(_on_run_finished)
	run.room_loaded.connect(func(r: Room) -> void: audio.set_mood(r.def.floor as int, r.type == "boss"))
	hud.bind(run.player, save, run.rs, run)
	(save.stats as Dictionary).runs += 1
	SaveService.save_data(save)

func _on_run_finished(victory: bool, summary: Dictionary) -> void:
	var conv := ProgressionData.VICTORY_CONVERSION if victory else ProgressionData.DEATH_CONVERSION
	var gained := int((summary.shards as int) * conv) + (ProgressionData.VICTORY_BONUS if victory else 0)
	save.shards = (save.shards as int) + gained
	var st: Dictionary = save.stats
	st.kills += summary.kills as int
	st.best_floor = maxi(st.best_floor as int, (summary.floor as int) + (1 if victory else 0))
	if victory:
		st.wins += 1
	else:
		st.deaths += 1
	SaveService.save_data(save)
	screens.end_screen(victory, summary, gained, go_hub)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not screens.open and (hub != null or run != null):
		screens.pause(screens.close, func() -> void:
			screens.settings(save, func() -> void:
				SaveService.save_data(save)
				screens.close()), go_hub)
