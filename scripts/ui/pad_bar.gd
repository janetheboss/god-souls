class_name PadBar
extends Control
## What a gamepad needs to see on every screen (Screens makes one with each): a bright frame that glides to whatever is chosen, and along the foot of the
## screen what its buttons do for just that. A mouse sees none of it.

const HIGH := 25.0
var on: Screens
var says: Array = []          ## [action, words] each
var _at := Rect2()            ## where the frame is now
var _t := 0.0

func _init(screens: Screens) -> void:
	on = screens
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 60              # over the page, under the cards (100)

func _process(delta: float) -> void:
	visible = InputSetup.pad and on.open
	if not visible: return
	_t += delta
	var c := get_viewport().gui_get_focus_owner()
	if c == null or not on.is_ancestor_of(c):
		_at = Rect2()
		says = on.told(null)
		return queue_redraw()
	var to := c.get_global_rect().grow(4.0)
	_at = to if _at.size == Vector2.ZERO else Rect2(_at.position.lerp(to.position, minf(delta * 26.0, 1.0)), _at.size.lerp(to.size, minf(delta * 26.0, 1.0)))
	says = on.told(c)
	queue_redraw()

func _draw() -> void:
	if _at.size != Vector2.ZERO:
		var beat := 0.75 + 0.25 * sin(_t * 5.0)
		for i in 4: draw_rect(_at.grow(1.0 + 2.0 * i), Color(1.0, 0.72, 0.25, (0.34 - 0.08 * i) * beat), false, 2.0)
		draw_rect(_at, Color(1.0, 0.9, 0.6, 0.75 + 0.25 * beat), false, 2.5)
		var arm := minf(minf(_at.size.x, _at.size.y) * 0.3, 16.0)
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var p := _at.position + _at.size * q
			for way: Vector2 in [Vector2(1.0 - 2.0 * q.x, 0), Vector2(0, 1.0 - 2.0 * q.y)]: draw_line(p, p + way * arm, Color(1.0, 0.98, 0.88), 4.0)
	var f := UiTheme.get_theme().default_font
	var wide := 0.0
	for q in says: wide += PadSign.wide(q[0], 10.0) + 7.0 + f.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
	if wide == 0.0: return
	var r := Rect2(size.x * 0.5 - wide * 0.5 - 6.0, size.y - HIGH - 3.0, wide - 12.0 + 24.0, HIGH)
	draw_style_box(UiTheme.box(Color(0.05, 0.036, 0.034, 0.97), Color(0.62, 0.47, 0.24), 1, 3, 0), r)
	var x := r.position.x + 12.0
	for q in says:
		var w := PadSign.wide(q[0], 10.0)
		PadSign.draw(self, q[0], Vector2(x + w * 0.5, r.get_center().y), 10.0)
		x += w + 7.0
		draw_string(f, Vector2(x, r.get_center().y + 5.0), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.9, 0.8))
		x += f.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
