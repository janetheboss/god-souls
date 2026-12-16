class_name Sfx
extends RefCounted
## Audio hook: gameplay calls Sfx.play("key"); an audio backend can register a listener later.

static var listeners: Array[Callable] = []
static var played: Array[String] = []

static func play(key: String) -> void:
	played.append(key)
	if played.size() > 64:
		played.pop_front()
	for c in listeners:
		c.call(key)
