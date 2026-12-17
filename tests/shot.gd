extends SceneTree
func _init() -> void:
	SaveService.path = "user://shot_save.json"; SaveService.reset()
	var g := Game.new(); root.add_child(g)
	await create_timer(0.5).timeout
	g.start_run(); await create_timer(0.5).timeout
	g.run.jump(2, 0); g.run.player.health.god = true
	await create_timer(2.5).timeout
	root.get_viewport().get_texture().get_image().save_png("D:/Demon's Wager/art/_e.png")
	quit()
