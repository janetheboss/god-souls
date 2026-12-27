class_name ProgressionData
extends RefCounted
## Economy + permanent progression tuning.

const SHARDS_PER_KILL := 2          ## + floor of the run; times the rift level's bonus
const ELITE_SHARDS := 18
const BOSS_SHARDS := 40             ## + 20 per floor
const DEATH_CONVERSION := 0.5       ## fraction of run shards kept on defeat
const VICTORY_CONVERSION := 1.0
const VICTORY_BONUS := 150
const SAVE_VERSION := 8             ## 2: items, keystones and gems (rifts); 3: items roll lines; 4: every item legendary or of a set; 5: the skill trees; 7: a chest of single items, the wardrobe; 8: nothing but legendaries and sets
