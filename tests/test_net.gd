extends SceneTree
## Two players, two programs, one rift (tests/net_peer.gd plays both parts; -- town: tests/net_town.gd): starts both and reads what they have to say.
func _initialize() -> void:
	var port := 47000 + OS.get_process_id() % 400
	var pids: Array = []
	var logs: Array = []
	for who in ["guest", "host"]:
		logs.append(ProjectSettings.globalize_path("user://test_net_%s_%d.log" % [who, port]))
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--log-file", logs[-1], "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "-s", "tests/net_town.gd" if OS.get_cmdline_user_args().has("town") else "tests/net_peer.gd", "--", who, str(port)]))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 105000 and pids.any(func(p): return OS.is_process_running(p)):
		await process_frame
		OS.delay_msec(100)
	var fails := 0
	for i in 2:
		if OS.is_process_running(pids[i]):
			OS.kill(pids[i])
			fails += 1
			print("FAIL  %s did not come to an end" % ["guest", "host"][i])
		var text := FileAccess.get_file_as_string(logs[i])
		for l in text.split("\n"):
			if l.begins_with("PASS") or l.begins_with("FAIL  "): print(l.strip_edges())
			if l.begins_with("FAIL  ") or l.contains("SCRIPT ERROR"): fails += 1
			if l.contains("SCRIPT ERROR"): print(l)
		if not text.contains("FAILURES: "): fails += 1
		DirAccess.remove_absolute(logs[i])
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
