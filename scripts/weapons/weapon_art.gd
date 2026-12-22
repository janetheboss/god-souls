class_name WeaponArt
extends RefCounted
## Sprite lookup. Weapon sheets are 5 columns (attack frames) x 8 rows (weapon forms) cut from the supplied boards by
## tools/extract_art.py. Hero frames come from the supplied character gif. Textures are loaded straight from the
## project folder (no editor import needed). Missing art => null => procedural fallback in Player.

const CELL: Dictionary = {"claws": Vector2(246, 95), "spear": Vector2(264, 116), "hammer": Vector2(254, 116), "gun": Vector2(251, 116),
	"sword": Vector2(188, 88), "bow": Vector2(254, 114), "daggers": Vector2(253, 116), "whip": Vector2(253, 90)}  # must match tools/extract_art.py

## Frame indexes (columns 0-4) used per action. basic has 2 alternating chains (combo sides).
const ICON_TOP: Dictionary = {"daggers": 10.0, "whip": 10.0}   # sheets whose cells carry bleed from the row above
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

## Idle (0-7) / walk (0-11) frames of the supplied hero sheet (art/hero/sheet), all facing right; the player mirrors them.
## The realistic hero (tools/install_hero_moves.py -> art/hero/sheet_real/) replaces the supplied sheet only once all of
## him is ready (movement, stances and attacks), so he never switches between pixel art and painted frames mid-fight.
const REAL_HERO := false

static func hero_sheet(set_name: String, i: int) -> Texture2D:
	return _load("res://art/hero/%s/%s_%02d.png" % ["sheet_real" if REAL_HERO else "sheet", set_name, i])

## Large cleaned weapon image for the picker (tools/bake_icons.py).
static func pick(weapon_id: String) -> Texture2D:
	return _load("res://art/ui/pick_%s.png" % weapon_id)

## Attack frames cut from the supplied sheets (tools/extract_sword_attacks.py, extract_spear_attacks.py), e.g. attack_frame("sword", "light", 3).
static func attack_frame(weapon_id: String, attack: String, i: int) -> Texture2D:
	return _load("res://art/hero/%s/%s_%02d.png" % [weapon_id, attack, i])

static func prop(name: String) -> Texture2D:
	return _load("res://art/props/%s.png" % name)

static func frame_rect(weapon_id: String, form: int, col: int) -> Rect2:
	var c: Vector2 = CELL[weapon_id]
	return Rect2(col * c.x, form * c.y, c.x, c.y)

static func icon_sheet(weapon_id: String) -> Texture2D:
	return _load("res://art/icons/%s.png" % weapon_id)

## HUD icon: the revamped weapon art (tools/paint_weapons.py, same for every form, like the weapon in his hands);
## the whip has no new art yet, so it keeps its base-design icon of form `form` (0-7).
static func icon(weapon_id: String, form: int) -> Texture2D:
	if weapon_id != "whip" and pick(weapon_id) != null:
		return pick(weapon_id)
	var a := AtlasTexture.new()
	a.atlas = icon_sheet(weapon_id)
	var c: Vector2 = CELL[weapon_id]
	var top: float = ICON_TOP.get(weapon_id, 0.0)
	a.region = Rect2(0, form * c.y + top, ICON_W[weapon_id] as int, c.y - 14.0 - top)   # trim row-bleed at the bottom (and the top where a sheet has it)
	return a

static func floor_tex(kind: String, i: int) -> Texture2D:
	return _load("res://art/floors/%s_%d.png" % [kind, i])

static func vignette() -> Texture2D:
	return _load("res://art/floors/vignette.png")

## The realistic repaint (tools/comfy/gen_enemies_real.py), else the detailed version (tools/detail_enemies.py), else the
## original cut from the enemy sheets.
static func enemy(id: String, k: int) -> Texture2D:
	var r := _load("res://art/enemies/real/%s_%d.png" % [id, k])
	if r != null:
		return r
	var d := _load("res://art/enemies/detail/%s_%d.png" % [id, k])
	return d if d != null else _load("res://art/enemies/%s_%d.png" % [id, k])

static func npc(id: String, k: int) -> Texture2D:
	return _load("res://art/npcs/%s_%d.png" % [id, k])

static func decal(floor_i: int, n: int) -> Texture2D:
	return _load("res://art/decals/f%d_%d.png" % [floor_i, n])

## Relic icon (tools/paint_relics.py).
static func relic_icon(id: String) -> Texture2D:
	return _load("res://art/icons/relics/%s.png" % id)

static func fx(name: String) -> Texture2D:
	return _load("res://art/fx/%s.png" % name)
