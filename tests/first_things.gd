extends RefCounted
## Three things for each class, worn: for tests that need somebody who has something on. (Who begins has nothing.)

const OF: Dictionary = {"knight": ["w_hammer_sucellus", "s_atlas", "r_tyr"], "hunter": ["w_bow_odysseus", "m_arachne", "l_perseus"], "monk": ["w_claws_sphinx", "l_league", "h_laurel"],
	"mage": ["w_staff_circe", "s_surt", "t_karna"], "druid": ["w_axe_parashu", "s_veles", "l_talaria"]}

static func give(save: Dictionary) -> Dictionary:
	for cls in OF:
		for id in OF[cls]:
			var uid := Chest.put(save, ItemData.clean(id, 0, true))
			Chest.wear(save, cls, uid, Chest.free_slot(save, cls, uid))
	return save
