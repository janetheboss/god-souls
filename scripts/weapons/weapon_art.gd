class_name WeaponArt
extends RefCounted
## Sprite lookup. Weapon sheets are 5 columns (attack frames) x 8 rows (weapon forms) cut from the supplied boards by
## tools/extract_art.py. Hero frames come from the supplied character gif. Textures are loaded straight from the
## project folder (no editor import needed). Missing art => null => procedural fallback in Player.

const CELL: Dictionary = {"claws": Vector2(246, 95), "spear": Vector2(264, 116), "hammer": Vector2(254, 116), "gun": Vector2(251, 116),
	"sword": Vector2(188, 88), "bow": Vector2(254, 114), "daggers": Vector2(253, 116), "whip": Vector2(253, 90)}  # must match tools/extract_art.py

## Frame indexes (columns 0-4) used per action. basic has 2 alternating chains (combo sides).
const ICON_W: Dictionary = {"claws": 128, "spear": 74, "hammer": 108, "gun": 136, "sword": 48, "bow": 106, "daggers": 114, "whip": 128}  # base-design icon width per sheet

const SEQ: Dictionary = {
	"sword": {"basic": [[1, 2, 4], [1, 3, 4]], "special": [1, 2, 3, 4], "dash": [3], "hold": 0},
	"spear": {"basic": [[0, 1, 4], [3, 1, 4]], "special": [1, 3, 4], "dash": [3], "hold": 0},
	"hammer": {"basic": [[1, 2, 3, 4]], "special": [1, 3, 3, 4], "dash": [2], "hold": 1},
	"bow": {"basic": [[2, 3, 4]], "special": [3, 4], "dash": [3], "hold": 1},
	"gun": {"basic": [[1, 2]], "special": [3, 4], "dash": [1], "hold": 0},
	"daggers": {"basic": [[1, 2, 4], [1, 3, 4]], "special": [1, 2, 3, 4, 2], "dash": [3], "hold": 0},
	"claws": {"basic": [[0, 1], [1, 2]], "special": [3, 4], "dash": [3], "hold": 0},
	"whip": {"basic": [[0, 1], [1, 2]], "special": [1, 2, 3], "dash": [3], "hold": 0},
}

static var _cache: Dictionary = {}

static func _load(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path] as Texture2D
	var tex: Texture2D = null
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			img.generate_mipmaps()   # clean minification when a sprite is drawn smaller than its source
			tex = ImageTexture.create_from_image(img)
	_cache[path] = tex
	return tex

static func sheet(weapon_id: String) -> Texture2D:
	return _load("res://art/weapons/%s.png" % weapon_id)

static func hero(i: int) -> Texture2D:
	return _load("res://art/hero/f%02d.png" % i)

## Puppet-rigged hero frames (tools/rig_hero.py): set is "walk", "run" (8 frames) or "dash" (4).
static func rig(set_name: String, i: int) -> Texture2D:
	return _load("res://art/hero/rig/%s_%02d.png" % [set_name, i])

static var _hands: Dictionary = {}

## Weapon-hand position (canvas px) of a rig frame, e.g. hand("atk_01"); ZERO if unknown.
static func hand(key: String) -> Vector2:
	if _hands.is_empty():
		var f := FileAccess.open("res://art/hero/rig/hands.json", FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_hands = d
	var a: Variant = _hands.get(key)
	return Vector2(a[0], a[1]) if a is Array else Vector2.ZERO

static func prop(name: String) -> Texture2D:
	return _load("res://art/props/%s.png" % name)

static func frame_rect(weapon_id: String, form: int, col: int) -> Rect2:
	var c: Vector2 = CELL[weapon_id]
	return Rect2(col * c.x, form * c.y, c.x, c.y)

static func icon_sheet(weapon_id: String) -> Texture2D:
	return _load("res://art/icons/%s.png" % weapon_id)

## Base-design icon of weapon form `form` (0-7).
static func icon(weapon_id: String, form: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = icon_sheet(weapon_id)
	var c: Vector2 = CELL[weapon_id]
	a.region = Rect2(0, form * c.y, ICON_W[weapon_id] as int, c.y - 14.0)   # trim row-bleed at the bottom
	return a

static func floor_tex(kind: String, i: int) -> Texture2D:
	return _load("res://art/floors/%s_%d.png" % [kind, i])

static func vignette() -> Texture2D:
	return _load("res://art/floors/vignette.png")

static func enemy(id: String, k: int) -> Texture2D:
	return _load("res://art/enemies/%s_%d.png" % [id, k])

static func npc(id: String, k: int) -> Texture2D:
	return _load("res://art/npcs/%s_%d.png" % [id, k])

static func decal(floor_i: int, n: int) -> Texture2D:
	return _load("res://art/decals/f%d_%d.png" % [floor_i, n])

static func fx(name: String) -> Texture2D:
	return _load("res://art/fx/%s.png" % name)
