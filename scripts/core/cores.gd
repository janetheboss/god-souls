class_name Cores
extends RefCounted
## What the other cores do beside the game. The engine has one crew for everything: it reads models and pictures, and it makes the shaders ready that this core stands waiting for. Given a hundred
## models at once, all of that crew stood waiting for this core and this core for the crew: the game froze for ever, at the gate of the town or when the chest was opened for the first time, the
## sooner the fewer cores a computer has (31 December 2026). So models are read one or two at a time, half the crew at most reads pictures, and who waits here goes on serving them.

static var _queue: Array[String] = []      ## paths still to be read
static var _spare: Array[String] = []      ## and those nobody waits for: when there is nothing else to do
static var hold: bool = false              ## a place is being built: nothing spare is begun
static var _flying: Array[String] = []     ## and those being read now

static func at_once() -> int: return 1 if OS.get_processor_count() <= 6 else 2
static func readers() -> int: return clampi(OS.get_processor_count() / 2 - 1, 1, 4)      ## of pictures (WeaponArt.fetch)

## This will be needed: it is read when its turn comes (tick).
static func want(path: String, spare: bool = false) -> void:
	if path in _queue or path in _flying: return
	if spare: _spare.append(path)
	else:
		_spare.erase(path)
		_queue.append(path)

## Once with every picture, whether the game stands still or not (Game).
static func tick() -> void:
	_flying = _flying.filter(func(p: String) -> bool: return ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS)
	while _flying.size() < at_once() and not (_queue.is_empty() and (hold or _spare.is_empty())):
		var p: String = _queue.pop_front() if not _queue.is_empty() else _spare.pop_front()
		if ResourceLoader.load_threaded_request(p) == OK: _flying.append(p)

## Here it is, now: from the one who has read it, else read here.
static func take(path: String) -> Resource:
	if drop(path): return load(path)
	return ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(path)

## Still on its way?
static func busy(path: String) -> bool: return path in _queue or path in _spare or path in _flying and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS

## Nobody needs it any more: true if it had not been begun.
static func drop(path: String) -> bool:
	var had := path in _queue or path in _spare
	_queue.erase(path)
	_spare.erase(path)
	return had

static func idle() -> bool: return _queue.is_empty() and _flying.is_empty()

## The game closes: what is being read is taken in, the rest is let go.
static func land() -> void:
	_queue.clear()
	_spare.clear()
	for p in _flying: ResourceLoader.load_threaded_get(p)
	_flying.clear()

static func join(task: int) -> void:
	while not WorkerThreadPool.is_task_completed(task): _serve()
	WorkerThreadPool.wait_for_task_completion(task)

static func join_group(group: int) -> void:
	while not WorkerThreadPool.is_group_task_completed(group): _serve()
	WorkerThreadPool.wait_for_group_task_completion(group)

## They hand to the graphics card what they have made through this core.
static func _serve() -> void:
	RenderingServer.force_sync()
	OS.delay_usec(500)
