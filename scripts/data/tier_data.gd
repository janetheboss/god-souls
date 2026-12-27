class_name TierData
extends RefCounted
## How hard the dungeon burns: ten tiers, chosen at the Rift Gate. Each is made for one who deals 2.4 times what the one before asks for, and stays as it is: who grows
## stronger is through it faster, until he goes a tier higher, where more falls. (Until December 2026 it measured whoever came, and nobody ever felt his strength.)

const NAMES: Array[String] = ["Candle", "Ember", "Torch", "Pyre", "Blaze", "Inferno", "Hellfire", "Damnation", "Perdition", "The Demon's Own"]
const FIRST := 1200.0          ## what Candle's elites and bosses are made for: damage a second to one foe
const STEP := 2.4
const HORDE := 0.7             ## the common foes' life grows less steeply: they are there to be mown down
const HARDEST := 3.0           ## how much harder than in the first everything hurts in the last: a whole ancient set withstands two to five times what a bare hero does
const RISES := 3               ## how often he rises again in one dungeon
const KEY_FLOORS: Array[int] = [2, 4]      ## the bosses of these floors (from 0) leave a keystone, so that who leaves early has something of it

static func clean(t: Variant) -> int: return clampi(int(t), -1, NAMES.size() - 1) if t is int or t is float and is_finite(t) else -1

static func asks(t: int) -> float: return FIRST * pow(STEP, t)
static func deals(t: int) -> Dictionary: return {"elite": asks(t), "boss": asks(t)}
static func horde(t: int) -> float: return pow(asks(t) / FIRST, HORDE)
static func threat(t: int) -> float: return pow(HARDEST, t / (NAMES.size() - 1.0))

## What it gives beside: more things on a floor, better odds of an ancient one (as so many of the demon's terms), keystones for closing it.
static func more(t: int) -> int: return t / 3
static func luck(t: int) -> int: return t / 4      # (ancient ones shall stay rare: about one in a dungeon that burns high)
static func keys(t: int) -> int: return 2 if t >= 5 else 1

## Where somebody belongs who deals so much (RunState.deals) and can take so much (RunState.numbers, his toughness).
static func fits(what: Dictionary, toughness: float) -> int:
	var by := log(maxf(minf(what.elite as float, (what.boss as float) * 1.6), 1.0) / FIRST) / log(STEP)
	var t := clampi(floori(by + 0.6), 0, NAMES.size() - 1)
	while t > 0 and threat(t) > RiftData.answers(toughness) * 1.45: t -= 1
	return t
