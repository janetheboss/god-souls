extends SceneTree
func _init() -> void:
	SaveService.path = "user://shot_save.json"; SaveService.reset()
	var g := Game.new(); root.add_child(g)
	await create_timer(0.5).timeout
	g.go_hub(); await create_timer(0.6).timeout
	g.hub.player.set_gear({"helm": "helm_3", "chest": "chest_2", "boots": "boots_1"})
	g.hub.player.global_position = Vector2(640, 440)
	await create_timer(0.4).timeout
	var img := get_root().get_viewport().get_texture().get_image()
	img.get_region(Rect2i(560, 360, 160, 130)).save_png("D:/Demon's Wager/art/_g.png")
	quit()
