class_name RewardRoller
extends RefCounted
## Rarity weights + upgrade selection. Weights are normalized in exactly one place (normalized_weights).

const RARITIES: Array[String] = ["common", "rare", "epic", "legendary"]
const DEFAULT_WEIGHTS: Dictionary = {"common": 50.0, "rare": 25.0, "epic": 15.0, "legendary": 10.0}

static func normalized_weights(w: Dictionary = DEFAULT_WEIGHTS) -> Dictionary:
	var sum := 0.0
	for r in RARITIES:
		sum += maxf(w.get(r, 0.0) as float, 0.0)
	var out: Dictionary = {}
	for r in RARITIES:
		out[r] = maxf(w.get(r, 0.0) as float, 0.0) / sum if sum > 0.0 else 0.25
	return out

static func roll_rarity(rng: RandomNumberGenerator, min_rarity: String = "common") -> String:
	var w := normalized_weights()
	var floor_i := RARITIES.find(min_rarity)
	var avail := 0.0
	for i in range(floor_i, RARITIES.size()):
		avail += w[RARITIES[i]] as float
	var x := rng.randf() * avail
	for i in range(floor_i, RARITIES.size()):
		x -= w[RARITIES[i]] as float
		if x <= 0.0:
			return RARITIES[i]
	return RARITIES[RARITIES.size() - 1]

## Upgrades legal for this weapon: universal or matching weapon, not at max stacks.
static func eligible(weapon_id: String, owned: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var all := UpgradesData.all()
	for id in all:
		var d: Dictionary = all[id]
		var w: String = d.weapon
		if (w == "" or w == weapon_id) and (owned.get(id, 0) as int) < UpgradesData.max_stacks(id as String):
			out.append(id as String)
	return out

## Returns up to n distinct upgrade ids. Falls back to lower rarities if a pool is empty.
static func roll(weapon_id: String, owned: Dictionary, rng: RandomNumberGenerator, n: int = 3, min_rarity: String = "common") -> Array[String]:
	var pool := eligible(weapon_id, owned)
	var picks: Array[String] = []
	var tries := 0
	while picks.size() < n and not pool.is_empty() and tries < 100:
		tries += 1
		var r := roll_rarity(rng, min_rarity)
		var cands: Array[String] = []
		for id in pool:
			if UpgradesData.get_def(id).rarity == r and not picks.has(id):
				cands.append(id)
		if cands.is_empty():
			continue
		picks.append(cands[rng.randi() % cands.size()])
	for id in pool:  # deterministic fill if rarity rolls kept missing
		if picks.size() >= n:
			break
		if not picks.has(id):
			picks.append(id)
	return picks
