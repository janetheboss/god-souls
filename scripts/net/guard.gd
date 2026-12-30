class_name Guard
extends RefCounted
## What comes from another computer is looked at before anybody acts on it: is it small enough, are all its numbers numbers, and has it the parts its kind must have, each of the
## right sort? What does not fit is thrown away. (What a card or a trade may hold, SaveService.validate and ItemData.clean say.)

const BYTES := 512 << 10        ## one message at most
const A_SECOND := 900           ## messages one may send in a second
const DEEP := 16
const N := 100                  ## a number, whole or not

const PARTS: Dictionary = {
	"hello": {"v": TYPE_STRING}, "card": {"card": TYPE_DICTIONARY},
	"h": {"n": N, "p": TYPE_VECTOR2, "v": TYPE_VECTOR2, "f": TYPE_VECTOR2, "l": N, "m": N, "w": N, "s": N, "b": TYPE_STRING}, "th": {"p": TYPE_VECTOR2, "v": TYPE_VECTOR2, "f": TYPE_VECTOR2, "l": N, "m": N, "w": N, "s": N, "b": TYPE_STRING},
	"a": {"k": TYPE_STRING, "i": N, "d": TYPE_VECTOR2}, "ta": {"k": TYPE_STRING, "i": N, "d": TYPE_VECTOR2}, "b": {"q": TYPE_ARRAY, "w": TYPE_ARRAY}, "?": {"n": N}, "!": {"n": N, "s": TYPE_DICTIONARY}, "s": {"n": N, "e": TYPE_DICTIONARY}, "f": {"n": N, "q": TYPE_ARRAY},
	"x": {"n": N, "e": N, "b": TYPE_BOOL, "u": TYPE_BOOL}, "z": {"n": N, "k": TYPE_STRING, "p": TYPE_VECTOR2}, "r": {"n": N, "p": N, "c": N, "f": N}, "w": {"n": N, "k": TYPE_STRING, "a": TYPE_ARRAY}, "d": {"n": N}, "o": {"m": TYPE_STRING, "a": TYPE_ARRAY}, "u": {"n": N, "k": TYPE_STRING},
	"rift": {"r": TYPE_DICTIONARY}, "in": {"id": N}, "here": {"id": N, "head": N}, "out": {"id": N}, "floor": {"id": N, "n": N}, "vote": {"id": N, "y": TYPE_BOOL}, "trade": {"k": TYPE_STRING},
}
## What the head says of the rift, and what befalls a hero: each with these.
const WORDS: Dictionary = {"full": [TYPE_RECT2I, TYPE_VECTOR2], "drop": [TYPE_VECTOR2, TYPE_BOOL], "orb": [TYPE_VECTOR2], "key": [TYPE_VECTOR2], "shards": [N, TYPE_VECTOR2], "curse": [N, N, N], "curse_on": [], "curse_over": [TYPE_BOOL, TYPE_VECTOR2]}
const BEFALL: Dictionary = {"hurt": [N, TYPE_VECTOR2], "hinder": [TYPE_STRING], "drag": [TYPE_VECTOR2], "thrown": [TYPE_VECTOR2, N], "frighten": [TYPE_VECTOR2, N], "sent": [TYPE_VECTOR2, TYPE_COLOR]}

static func _is(v: Variant, what: int) -> bool: return v is int or v is float and is_finite(v) if what == N else typeof(v) == what

static func fits(m: Dictionary) -> bool:
	if not sound(m): return false
	var parts: Dictionary = PARTS.get(m.get("t"), {})
	for k in parts: if not m.has(k) or not _is(m[k], parts[k]): return false
	match m.t:
		"w": return WORDS.has(m.k) and _row(m.a, WORDS[m.k])
		"o": return BEFALL.has(m.m) and _row(m.a, BEFALL[m.m])
		"b": return (m.q as Array).all(func(q: Variant) -> bool: return q is Array and _row(q, [N, N, TYPE_VECTOR2]) and q.size() == 3) and (m.w as Array).all(func(q: Variant) -> bool: return q is Array and q.size() == 3 and _row(q, [N, TYPE_STRING, TYPE_ARRAY]))
		"f": return (m.q as Array).all(func(q: Variant) -> bool: return q is Array and q.size() >= 13 and _row(q, [N, TYPE_VECTOR2, TYPE_STRING, N, TYPE_VECTOR2]))
	return true

## Its first parts are of these sorts. (A last one that may be left out is no fault: frighten.)
static func _row(a: Array, sorts: Array) -> bool:
	if a.size() < sorts.size() - int(sorts.size() == 2 and sorts[0] == TYPE_VECTOR2 and a.size() == 1): return false
	for i in mini(a.size(), sorts.size()): if not _is(a[i], sorts[i]): return false
	return true

## Nothing that is no number, no place without end, nothing too deep.
static func sound(v: Variant, deep: int = 0) -> bool:
	if deep > DEEP: return false
	match typeof(v):
		TYPE_FLOAT: return not is_nan(v)      # (what lies there for ever has an endless time)
		TYPE_VECTOR2, TYPE_VECTOR3: return v.is_finite()
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID: return false
		TYPE_ARRAY:
			for q in v: if not sound(q, deep + 1): return false
		TYPE_DICTIONARY:
			for k in v: if not sound(k, deep + 1) or not sound(v[k], deep + 1): return false
	return true
