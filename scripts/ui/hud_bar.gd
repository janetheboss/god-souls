class_name HudBar
extends Control
## Self-drawn HUD bar: dark well, coloured fill with highlight strip, tick marks, optional "cur/max" text and a lagging damage trail.

var value: float = 1.0
var max_value: float = 1.0
var fill: Color = Color(0.8, 0.1, 0.1)
var tick: float = 0.0          ## value units per tick mark (0 = none)
var show_text: bool = false
var _trail: float = 1.0

func set_values(v: float, m: float) -> void:
	m = maxf(m, 0.001)
	if v != value or m != max_value:
		value = v
		max_value = m
		queue_redraw()

func _process(delta: float) -> void:
	var r := clampf(value / max_value, 0.0, 1.0)
	if _trail > r:
		_trail = maxf(r, _trail - delta * 0.5)
		queue_redraw()
	elif _trail < r:
		_trail = r

func _draw() -> void:
	var w := size.x
	var h := size.y
	var r := clampf(value / max_value, 0.0, 1.0)
	draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.02, 0.03, 0.92))
	draw_rect(Rect2(1, 1, (w - 2) * _trail, h - 2), Color(0.95, 0.85, 0.7, 0.55))      # damage trail
	draw_rect(Rect2(1, 1, (w - 2) * r, h - 2), fill)
	draw_rect(Rect2(1, 1, (w - 2) * r, maxf((h - 2) * 0.35, 1.0)), Color(1, 1, 1, 0.22))  # highlight strip
	draw_rect(Rect2(1, h - 1 - maxf((h - 2) * 0.25, 1.0), (w - 2) * r, maxf((h - 2) * 0.25, 1.0)), Color(0, 0, 0, 0.25))
	if tick > 0.0 and max_value / tick <= 60.0:
		var x := tick
		while x < max_value:
			draw_line(Vector2((w - 2) * x / max_value + 1, 1), Vector2((w - 2) * x / max_value + 1, h - 1), Color(0, 0, 0, 0.35), 1.0)
			x += tick
	draw_rect(Rect2(0, 0, w, h), Color(0.72, 0.52, 0.22), false, 1.0)
	draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0, 0, 0, 0.6), false, 1.0)
	if show_text:
		var t := "%d / %d" % [ceili(value), ceili(max_value)]   # same rounding both sides: never 110 / 109
		var f := ThemeDB.fallback_font
		var fs := int(minf(h - 4.0, 14.0))
		var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string_outline(f, Vector2((w - sz.x) * 0.5, (h + fs) * 0.5 - 2.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
		draw_string(f, Vector2((w - sz.x) * 0.5, (h + fs) * 0.5 - 2.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.85))
