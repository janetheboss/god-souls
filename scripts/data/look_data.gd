class_name LookData
extends RefCounted
## How items change the hero. Any helm or pauldrons he wears are drawn on him (art/hero/worn, pinned by art/hero/anchors.json).
## Two pieces of a set dress him in it: its cloth, its metal, its helm and pauldrons, whichever pieces they are.

const NEED := 2                   ## pieces that dress him
## cloth and metal colours; how much of the metal takes them; glow: a light at his heart
const SETS: Dictionary = {
	"holy": {"cloth": Color(0.92, 0.86, 0.72), "metal": Color(1.15, 0.98, 0.62), "mix": 0.8, "glow": Color(1.0, 0.85, 0.45)},
	"dragon": {"cloth": Color(0.12, 0.42, 0.2), "metal": Color(0.62, 1.1, 0.6), "mix": 0.8, "glow": Color(1.0, 0.45, 0.12)},
	"demon": {"cloth": Color(0.3, 0.08, 0.42), "metal": Color(0.85, 0.5, 1.0), "mix": 0.6, "glow": Color(0.7, 0.3, 1.0)},
	"metal": {"cloth": Color(0.1, 0.08, 0.12), "metal": Color(1.15, 1.1, 1.2), "mix": 0.7, "glow": Color(0.85, 0.3, 0.9)},
	"bell": {"cloth": Color(0.9, 0.8, 0.55), "metal": Color(1.35, 0.98, 0.5), "mix": 0.9, "glow": Color(1.0, 0.85, 0.45)},
	"wildhunt": {"cloth": Color(0.2, 0.34, 0.14), "metal": Color(0.95, 0.76, 0.5), "mix": 0.85, "glow": Color(0.35, 0.9, 0.45)},
	"eye": {"cloth": Color(0.12, 0.3, 0.4), "metal": Color(1.1, 0.9, 0.62), "mix": 0.8, "glow": Color(0.55, 0.75, 0.9)},
	"knives": {"cloth": Color(0.42, 0.03, 0.16), "metal": Color(0.5, 0.42, 0.5), "mix": 0.85, "glow": Color(0.85, 0.15, 0.4)},
	"phoenix": {"cloth": Color(1.0, 0.45, 0.08), "metal": Color(0.8, 0.5, 0.36), "mix": 0.8, "glow": Color(1.0, 0.5, 0.1)},
	"verdict": {"cloth": Color(0.4, 0.2, 0.62), "metal": Color(1.0, 0.95, 1.3), "mix": 0.7, "glow": Color(0.8, 0.6, 1.0)},
	"storms": {"cloth": Color(0.42, 0.06, 0.04), "metal": Color(1.4, 1.02, 0.42), "mix": 0.85, "glow": Color(1.0, 0.8, 0.3)},
	"faces": {"cloth": Color(0.85, 0.55, 0.2), "metal": Color(1.15, 0.95, 0.6), "mix": 0.75, "glow": Color(1.0, 0.86, 0.45)},
	"names": {"cloth": Color(0.72, 0.2, 0.05), "metal": Color(0.62, 0.5, 0.45), "mix": 0.85, "glow": Color(1.0, 0.45, 0.12)},
	"jade": {"cloth": Color(0.34, 0.22, 0.13), "metal": Color(0.95, 0.82, 0.68), "mix": 0.85, "glow": Color(1.0, 0.65, 0.28)},
	"moon": {"cloth": Color(0.45, 0.5, 0.6), "metal": Color(0.8, 0.95, 1.3), "mix": 0.8, "glow": Color(0.7, 0.8, 1.0)},
}
## Open crowns sit on his helm; everything else covers it.
const CROWNS: Array[String] = ["h_laurel", "h_ariadne", "h_minos", "g_holy_head", "g_dragon_head", "g_demon_head", "g_metal_head", "g_rev_head", "g_storm_head"]

## Crowns that belong to no set, and their metal.
const CROWN_METAL: Dictionary = {"g_rev_head": Color(0.55, 0.8, 0.65), "g_storm_head": Color(0.85, 0.95, 1.3)}

static var _anchors: Dictionary = {}

## [head x, head y, how far it leans (degrees)] in a painted frame, or [].
static func anchor(key: String) -> Array:
	if _anchors.is_empty():
		var f := FileAccess.open("res://art/hero/anchors.json", FileAccess.READ)
		_anchors = JSON.parse_string(f.get_as_text()) if f != null else {"none": []}
	return _anchors.get(key, []) as Array

## sets whose pieces hold no pauldrons wear these (tools/install_worn.py)
const PADS: Dictionary = {"holy": "pad_holy", "dragon": "pad_dragon", "demon": "pad_demon", "metal": "pad_metal", "wildhunt": "pad_hunt"}

## The set that dresses him: the one with most pieces on, two at least.
static func dressed(relics: Dictionary) -> String:
	var best := ""
	var most := NEED - 1
	var by := RelicsData.counts(relics)
	for sid in SETS:
		var n: int = by.get(sid, 0)
		if n > most:
			most = n
			best = sid
	return best

## What is drawn on his head and shoulders ("" = his own).
static func worn(relics: Dictionary, slot: String) -> String:
	var sid := dressed(relics)
	if sid != "":
		if not _piece.has(sid + slot):
			_piece[sid + slot] = ""
			for id in RelicsData.pieces(sid): if _piece[sid + slot] == "" and RelicsData.get_def(id).kind == slot: _piece[sid + slot] = id
		if _piece[sid + slot] != "": return _piece[sid + slot]
		if slot == "shoulders":
			return PADS.get(sid, "")
	return relics.get(slot, "") as String

static var _piece: Dictionary = {}      ## set + slot -> its piece for that place, "" if it has none
