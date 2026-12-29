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
		tex = _take(path)
		var img := _open(path) if tex == null else null
		if img != null:
			tex = ImageTexture.create_from_image(img)
			if path.begins_with("res://art/hero/"):   # its name in anchors.json
				tex.set_meta("frame", path.trim_prefix("res://art/hero/").trim_suffix(".png").replace("sheet_real", "sheet").replace("_paint_real", ""))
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
const REAL_HERO := true

static func hero_sheet(set_name: String, i: int) -> Texture2D:
	return _load("res://art/hero/%s/%s_%02d.png" % ["sheet_real" if REAL_HERO else "sheet", set_name, i])

## The weapon altar's painting of it (tools/comfy/gen_altar_scenes.py).
static func scene(weapon_id: String) -> Texture2D:
	return _load("res://art/ui/altar_%s.jpg" % weapon_id)

## Large cleaned weapon image for the picker (tools/bake_icons.py).
static func pick(weapon_id: String) -> Texture2D:
	return _load("res://art/ui/pick_%s.png" % weapon_id)

## Attack frames cut from the supplied sheets (tools/extract_sword_attacks.py, extract_spear_attacks.py), e.g. attack_frame("sword", "light", 3).
static func attack_frame(weapon_id: String, attack: String, i: int) -> Texture2D:
	return _load("res://art/hero/%s/%s_%02d.png" % [weapon_id, attack, i])

## The painted world (tools/comfy/gen_world.py, tools/install_world_real.py): ground plates, walls, abyss, hazards, scenes.
static func has_world(name: String) -> bool:
	return FileAccess.file_exists("res://art/world/%s.png" % name) or FileAccess.file_exists("res://art/world/%s.jpg" % name)

static func world(name: String) -> Texture2D:
	var t := _load("res://art/world/%s.png" % name)
	return t if t != null else _load("res://art/world/%s.jpg" % name)

## The relief of a world picture as a normal map: its own (<name>_n.jpg, the scans have one), else read from its light and dark. Nobody sees it without a screen.
static func bump(name: String, deep: float) -> Texture2D:
	var key := "%s~%.1f" % [name, deep]
	if not _cache.has(key):
		_cache[key] = _take(key)
		if _cache[key] == null and DisplayServer.get_name() != "headless":
			var im := _own_relief(name)
			var t := world(name) if im == null else null
			if t != null: im = _relief(t.get_image(), deep)
			if im != null: _cache[key] = ImageTexture.create_from_image(im)
	return _cache[key] as Texture2D

## The same for any painting; one that was made ready brings its own.
static func bump_of(tex: Texture2D, deep: float) -> Texture2D:
	if tex.has_meta("relief"): return tex.get_meta("relief") as Texture2D
	var key := "%d~%.1f" % [tex.get_instance_id(), deep]
	if not _cache.has(key): _cache[key] = ImageTexture.create_from_image(_relief(tex.get_image(), deep))
	return _cache[key] as Texture2D

static func _own_relief(name: String) -> Image:
	var path := "res://art/world/%s_n.jpg" % name
	return _open(path) if FileAccess.file_exists(path) else null

static func _relief(from: Image, deep: float) -> Image:
	var im := from.duplicate() as Image
	im.clear_mipmaps()
	im.convert(Image.FORMAT_L8)
	im.convert(Image.FORMAT_RGBA8)
	im.bump_map_to_normal_map(deep)
	im.generate_mipmaps(true)
	return im

static func _open(path: String) -> Image:
	var img := Image.load_from_file(path if OS.has_feature("template") else ProjectSettings.globalize_path(path))      # (played from a download they lie in the game's pack)
	if img != null: img.generate_mipmaps()   # clean minification when a sprite is drawn smaller than its source
	return img

# Pictures made ready on the other cores: a whole floor's at once, and the next floor's while this one is fought on. They are laid on the graphics card from
# there too: done here it held the game up for 5 to 15 ms each.
static var _made: Dictionary = {}      ## path or relief's key -> the picture, waiting to be asked for
static var _lock := Mutex.new()
static var _tasks: Array[int] = []

static func _take(key: String) -> Texture2D:
	_lock.lock()
	var t: Texture2D = _made.get(key)
	_made.erase(key)
	_lock.unlock()
	return t

## jobs: [a world painting's name or any picture's path, how deep its relief is cut (0: none)] each. now: wait for them.
static func fetch(jobs: Array, now: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	for id in _tasks: WorkerThreadPool.wait_for_group_task_completion(id)     # what was begun before is done first, nothing twice
	_tasks.clear()
	var todo: Array = []
	for j: Array in jobs:
		var path := j[0] as String
		if not path.begins_with("res://"):
			path = "res://art/world/%s.png" % j[0]
			if not FileAccess.file_exists(path): path = "res://art/world/%s.jpg" % j[0]
		if FileAccess.file_exists(path) and not _cache.has(path) and not _made.has(path) and not todo.any(func(t: Array) -> bool: return t[0] == path): todo.append([path, j[0], j[1]])
	if todo.is_empty(): return
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var im := _open(todo[i][0])
		if im == null: return
		var tex := ImageTexture.create_from_image(im)
		var cut: ImageTexture = null
		if todo[i][2] > 0.0:
			var own := _own_relief(todo[i][1])
			cut = ImageTexture.create_from_image(own if own != null else _relief(im, todo[i][2]))
		var by_path: bool = todo[i][0] == todo[i][1]
		if cut != null and by_path: tex.set_meta("relief", cut)
		_lock.lock()
		_made[todo[i][0]] = tex
		if cut != null and not by_path: _made["%s~%.1f" % [todo[i][1], todo[i][2]]] = cut
		_lock.unlock(), todo.size(), -1, true, "a floor's pictures")
	if now: WorkerThreadPool.wait_for_group_task_completion(id)
	else: _tasks.append(id)

## The stone of every place but these is let go (its pictures are large, and a long evening sees all of them). The lobby's stays.
static func forget_places(keep: Array) -> void:
	var names := keep.map(func(j: Array) -> String: return j[0] as String)
	for key: String in _cache.keys():
		var n := key.get_file().get_basename() if key.begins_with("res://art/world/") else key.get_slice("~", 0)
		if n.get_slice("_", 0) in ["ground", "face", "roof"] and n.get_slice("_", 1) != "hub" and not names.has(n): _cache.erase(key)

## A prop: the floor's own painted one, else the shared painted one, else the original sheet's.
static func prop(name: String, floor_i: int = -1) -> Texture2D:
	var t: Texture2D = null
	if floor_i >= 0:
		t = _load("res://art/props/real/f%d_%s.png" % [floor_i, name])
	if t == null:
		t = _load("res://art/props/real/%s.png" % name)
	return t if t != null else _load("res://art/props/%s.png" % name)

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
	if r == null: r = _load("res://art/enemies/real/%s_0.png" % id)      # one painting: the body in 3D has the poses
	if r != null:
		return r
	var d := _load("res://art/enemies/detail/%s_%d.png" % [id, k])
	return d if d != null else _load("res://art/enemies/%s_%d.png" % [id, k])

static func npc(id: String, k: int) -> Texture2D:
	var r := _load("res://art/npcs/real/%s.png" % id)
	return r if r != null else _load("res://art/npcs/%s_%d.png" % [id, k])

static func decal(floor_i: int, n: int) -> Texture2D:
	var r := _load("res://art/decals/real/f%d_%d.png" % [floor_i, n])
	return r if r != null else _load("res://art/decals/f%d_%d.png" % [floor_i, n])

## Soft round light, drawn additively (fire pools, open gates).
static func glow() -> Texture2D:
	if not _cache.has("glow"):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.38), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_cache["glow"] = t
	return _cache["glow"] as Texture2D

## Relic icon.
static func relic_icon(id: String) -> Texture2D:
	return _load("res://art/icons/relics/%s.png" % id)

## Skill icon (tools/icons_from_paint.py, as all the icons).
static func skill_icon(id: String) -> Texture2D:
	return _load("res://art/icons/skills/%s.png" % id)

## A class's portrait.
static func face(cls: String) -> Texture2D:
	return _load("res://art/ui/class_%s.jpg" % cls)

## A plain blow with that arm.
static func blow_icon(weapon_id: String) -> Texture2D:
	var t := skill_icon("blow_" + weapon_id)
	return t if t != null or not CELL.has(weapon_id) else icon(weapon_id, 0)

## A passive, a great power, the potion, the dash or a rune.
static func tree_icon(name: String) -> Texture2D:
	return _load("res://art/icons/tree/%s.png" % name)

## A helm or pauldron as he wears it (tools/install_worn.py).
static func worn(id: String) -> Texture2D:
	return _load("res://art/hero/worn/%s.png" % id) if id != "" else null

## Combat effects: tools/paint_fx_real.py, else the older shapes.
static func fx(name: String) -> Texture2D:
	var r := _load("res://art/fx/real/%s.png" % name)
	return r if r != null else _load("res://art/fx/%s.png" % name)
