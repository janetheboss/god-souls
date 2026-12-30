class_name Twin
extends RefCounted
## The second copy of a number that matters, so disguised that nobody finds it by looking for the number (Referee, Books). Another disguise each time the game starts.

static var _k: float = randf_range(1.7, 9.3)
static var _c: float = randf_range(-5000.0, 5000.0)

static func of(v: float) -> float: return v * _k + _c
static func fits(v: float, twin: float) -> bool: return absf(of(v) - twin) <= maxf(absf(twin) * 1e-6, 0.01)
static func back(twin: float) -> float: return (twin - _c) / _k
