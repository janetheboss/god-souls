class_name RewardRoller
extends RefCounted
## Rarity weights + relic selection (RelicsData). Weights are normalized in exactly one place (normalized_weights).

const RARITIES: Array[String] = ["common", "rare", "epic", "set", "legendary"]
const DEFAULT_WEIGHTS: Dictionary = {"common": 46.0, "rare": 26.0, "epic": 14.0, "set": 8.0, "legendary": 6.0}

static func normalized_weights(w: Dictionary = DEFAULT_WEIGHTS) -> Dictionary:
	var sum := 0.0
	for r in RARITIES:
		sum += maxf(w.get(r, 0.0) as float, 0.0)
	var out: Dictionary = {}
	for r in RARITIES:
		out[r] = maxf(w.get(r, 0.0) as float, 0.0) / sum if sum > 0.0 else 1.0 / RARITIES.size()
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

## Relics that can drop for this weapon and are not already worn (equipped: {slot: id}).
static func eligible(weapon_id: String, equipped: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id in RelicsData.pool(weapon_id):
		if not equipped.values().has(id):
			out.append(id)
	return out

## Returns up to n distinct relic ids. Falls back to whatever is left if a rarity's pool is empty.
static func roll(weapon_id: String, equipped: Dictionary, rng: RandomNumberGenerator, n: int = 3, min_rarity: String = "common") -> Array[String]:
	var pool := eligible(weapon_id, equipped)
	var picks: Array[String] = []
	var tries := 0
	while picks.size() < n and not pool.is_empty() and tries < 100:
		tries += 1
		var r := roll_rarity(rng, min_rarity)
		var cands: Array[String] = []
		for id in pool:
			if RelicsData.get_def(id).rarity == r and not picks.has(id):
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
