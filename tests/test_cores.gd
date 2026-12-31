extends SceneTree
## Models are read one or two at a time, those nobody waits for last, and none is lost: the game once froze when all were asked for at once.
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var all := ["w_sword", "w_bow", "w_staff", "w_book", "w_dagger", "w_hammer"].map(func(n): return "res://art/models/%s.glb" % n)
	Cores.want(all[0], true)
	for p in all.slice(1): Cores.want(p)
	Cores.want(all[1])
	check(Cores._queue.size() == 5 and Cores._spare == [all[0]] and all.all(func(p): return Cores.busy(p)) and not Cores.idle(), "each waits once")
	Cores.tick()
	check(Cores._flying.size() == Cores.at_once() and not all[0] in Cores._flying, "%d at a time, what nobody waits for last" % Cores.at_once())
	check(Cores.take(all[5]) is PackedScene and not Cores.busy(all[5]), "what is needed at once is there at once")
	check(Cores.drop(all[4]) and not Cores.drop(all[4]) and not Cores.busy(all[4]), "what is no longer needed is not read")
	Cores.hold = true
	var most := 0
	for i in 3000:
		OS.delay_msec(3)
		await process_frame
		Cores.tick()
		most = maxi(most, Cores._flying.size())
		if Cores.idle(): break
	check(Cores.idle() and most <= Cores.at_once() and Cores.busy(all[0]), "while a place is built the rest comes to its end, and nothing spare is begun")
	Cores.hold = false
	for i in 3000:
		OS.delay_msec(3)
		await process_frame
		Cores.tick()
		if not Cores.busy(all[0]): break
	check(all.slice(0, 4).all(func(p): return Cores.take(p) is PackedScene), "and all of them are there")
	var n := [0]
	Cores.join_group(WorkerThreadPool.add_group_task(func(_i: int) -> void: OS.delay_msec(2), 40))
	Cores.join(WorkerThreadPool.add_task(func() -> void: n[0] = 1))
	check(n[0] == 1, "who waits gets what he waited for")
	Cores.want(all[4])
	Cores.land()
	check(Cores.idle() and not Cores.busy(all[4]), "the game closes: nothing is left on its way")
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
