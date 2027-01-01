class_name Audio
extends Node
## Procedural audio (no asset files): every Sfx.play(key) is synthesized once at startup into a 16-bit WAV, then played through a
## small player pool with slight pitch variation. Also loops a drone "music" bed whose pitch follows the floor.

const RATE := 22050
var streams: Dictionary = {}        ## key -> AudioStreamWAV
var _pool: Array[AudioStreamPlayer] = []
var _last: Dictionary = {}
var _music: AudioStreamPlayer
var music_vol: float = 1.0   ## linear 0..1, from Settings
var sfx_vol: float = 1.0
var _music_base_db: float = -17.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.stream = _drone()
	add_child(_music)
	add_to_group("audio")
	_refresh_music()
	_music.play()
	Sfx.listeners.append(_on_sfx)

func _exit_tree() -> void:
	Sfx.listeners.erase(_on_sfx)

## floor_i: the theme; boss fights drop the pitch and lift the volume for weight.
func set_mood(floor_i: int, boss: bool = false) -> void:
	_music.pitch_scale = ([1.0, 0.94, 1.06, 1.12, 0.88, 0.84, 1.18, 1.03, 0.9, 0.97, 0.86, 1.15, 0.82, 0.93, 1.02, 0.85, 0.89, 0.95, 1.1, 1.05][clampi(floor_i, 0, 19)] as float) * (0.9 if boss else 1.0)
	_music_base_db = -14.0 if boss else -17.0
	_refresh_music()

func _refresh_music() -> void:
	_music.volume_db = _music_base_db + linear_to_db(maxf(music_vol, 0.0001))

## Apply the saved Settings dictionary (master, music, sfx) - also called live by the Settings sliders.
func apply_settings(st: Dictionary) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(st.get("volume", 0.8) as float, 0.001)))
	music_vol = st.get("music", 1.0) as float
	sfx_vol = st.get("sfx", 1.0) as float
	_refresh_music()

func _on_sfx(key: String) -> void:
	var k := key
	if not streams.has(k):
		for pre in ["attack_", "special_"]:
			if key.begins_with(pre):
				k = pre + (_family(key.trim_prefix(pre)))
	if not streams.has(k):
		return
	var now := Time.get_ticks_msec()
	if now - (_last.get(k, -1000) as int) < 45:
		return
	_last[k] = now
	for p in _pool:
		if not p.playing:
			p.stream = streams[k] as AudioStreamWAV
			p.pitch_scale = randf_range(0.93, 1.07)
			p.volume_db = -6.0 + linear_to_db(maxf(sfx_vol, 0.0001))
			p.play()
			return

static func _family(w: String) -> String:
	match w:
		"hammer", "shield": return "heavy"
		"bow", "crossbow": return "bow"
		"staff", "orb", "book": return "bow"
		_: return "blade"

func _build() -> void:
	#           dur   f0     f1    wave noise lowpass vol  curve
	streams["attack_blade"] = _synth(0.16, 700.0, 260.0, 0, 0.8, 0.35, 0.55, 2.2)
	streams["attack_heavy"] = _synth(0.30, 110.0, 45.0, 0, 0.45, 0.12, 0.9, 2.5)
	streams["attack_bow"] = _synth(0.20, 620.0, 190.0, 0, 0.12, 0.5, 0.6, 3.5)
	streams["attack_gun"] = _synth(0.09, 160.0, 60.0, 1, 0.9, 0.6, 0.7, 3.0)
	streams["special_blade"] = _synth(0.34, 300.0, 1100.0, 2, 0.5, 0.3, 0.6, 1.6)
	streams["special_heavy"] = _synth(0.55, 90.0, 35.0, 0, 0.6, 0.1, 1.0, 2.0)
	streams["special_bow"] = _synth(0.3, 900.0, 300.0, 0, 0.2, 0.5, 0.6, 2.5)
	streams["special_gun"] = _synth(0.22, 200.0, 80.0, 1, 0.85, 0.5, 0.75, 2.4)
	streams["hit"] = _synth(0.08, 260.0, 90.0, 1, 0.6, 0.5, 0.7, 3.0)
	streams["dash"] = _synth(0.2, 250.0, 900.0, 0, 0.9, 0.25, 0.45, 1.8)
	streams["enemy_die"] = _synth(0.32, 320.0, 50.0, 2, 0.5, 0.25, 0.7, 2.0)
	streams["enemy_shoot"] = _synth(0.13, 760.0, 320.0, 1, 0.2, 0.5, 0.5, 2.5)
	streams["enemy_telegraph"] = _synth(0.11, 560.0, 560.0, 0, 0.0, 0.5, 0.42, 1.2)
	streams["boss_attack"] = _synth(0.42, 130.0, 50.0, 2, 0.5, 0.2, 0.9, 1.8)
	streams["boss_phase"] = _synth(0.9, 60.0, 220.0, 2, 0.4, 0.15, 0.95, 1.0)
	streams["aoe_blast"] = _synth(0.38, 140.0, 40.0, 0, 0.8, 0.15, 1.0, 2.2)
	streams["hazard"] = _synth(0.12, 400.0, 400.0, 0, 1.0, 0.2, 0.25, 1.5)
	streams["player_hurt"] = _synth(0.24, 300.0, 90.0, 1, 0.35, 0.4, 0.9, 2.0)
	streams["potion"] = _synth(0.35, 330.0, 660.0, 0, 0.35, 0.3, 0.6, 1.6)
	streams["crit"] = _synth(0.13, 1400.0, 180.0, 2, 0.45, 0.6, 0.75, 2.6)
	streams["elite_die"] = _synth(0.75, 190.0, 28.0, 2, 0.6, 0.18, 1.0, 1.5)
	streams["drop"] = _synth(0.22, 880.0, 1175.0, 0, 0.05, 0.6, 0.45, 2.2)
	streams["loot"] = _synth(0.18, 740.0, 1480.0, 0, 0.05, 0.5, 0.55, 2.0)
	streams["drop_epic"] = _synth(0.5, 587.0, 1175.0, 0, 0.08, 0.6, 0.6, 1.8)
	streams["drop_great"] = _synth(1.5, 294.0, 1175.0, 0, 0.05, 0.6, 0.85, 1.3)
	streams["boon"] = _synth(1.1, 220.0, 880.0, 0, 0.12, 0.6, 0.85, 1.2)
	streams["slaughter"] = _synth(0.4, 98.0, 196.0, 2, 0.35, 0.25, 0.8, 1.6)
	streams["hoof"] = _synth(0.075, 175.0, 62.0, 0, 0.5, 0.2, 0.42, 3.0)
	streams["reload"] = _synth(0.07, 900.0, 500.0, 1, 0.5, 0.6, 0.45, 3.0)

	for i in 4: streams["riff_%d" % i] = _guitar([82.41, 98.0, 110.0, 73.42][i], 0.2, 0.34)      # E, G, A, D: a blow each
	streams["chord"] = _guitar(82.41, 0.95, 0.5)

## A guitar through an amplifier that is far too loud: root, fifth and octave, driven until they clip. Short, it is a muted string; long, it rings.
static func _guitar(f: float, dur: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var y := 0.0
	var y2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var o := 0.0
		for q in [[1.0, 1.0], [1.498, 0.8], [2.003, 0.6], [1.004, 0.7]]: o += (fmod(f * (q[0] as float) * t, 1.0) * 2.0 - 1.0) * (q[1] as float)
		o = tanh(o * 3.2)
		y += (o - y) * 0.34      # the box it comes out of: nothing shrill
		y2 += (y - y2) * 0.02
		var env := minf(t / 0.004, 1.0) * (pow(1.0 - float(i) / n, 1.6) if dur < 0.4 else minf((1.0 - float(i) / n) * 1.6, 1.0) * exp(-t * 1.5))
		data.encode_s16(i * 2, int(clampf((y - y2) * env * vol, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

## wave: 0 sine, 1 square, 2 saw. noise: 0..1 mix of lowpassed noise. lp: lowpass coefficient (higher = brighter).
static func _synth(dur: float, f0: float, f1: float, wave: int, noise: float, lp: float, vol: float, curve: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var y := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 31.0 + dur * 1000.0)
	for i in n:
		var t := float(i) / n
		var env := minf(float(i) / (RATE * 0.004), 1.0) * pow(1.0 - t, curve)
		ph += lerpf(f0, f1, t) / RATE
		var o := sin(ph * TAU)
		if wave == 1:
			o = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
		elif wave == 2:
			o = fmod(ph, 1.0) * 2.0 - 1.0
		y += (rng.randf_range(-1.0, 1.0) - y) * lp
		var s := clampf((o * (1.0 - noise) + y * noise * 2.2) * env * vol, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

## 12 s seamless drone: detuned A-minor pad (A1/E2/A2/C3) with slow swells and a soft low heartbeat every 1.5 s.
static func _drone() -> AudioStreamWAV:
	var secs := 12
	var n := RATE * secs
	var data := PackedByteArray()
	data.resize(n * 2)
	var notes := [55.0, 82.41, 110.0, 130.81, 164.81]
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		for j in notes.size():
			var f: float = notes[j]
			# every frequency completes a whole number of cycles in 12 s so the loop point is clean
			var fr := roundf(f * secs) / secs
			var swell := 0.55 + 0.45 * sin(TAU * (t / secs) * (j + 1) + j)
			s += (sin(TAU * fr * t) + 0.35 * sin(TAU * fr * 2.0 * t + 0.4)) * swell * (0.30 / (1.0 + j * 0.45))
		var beat := fmod(t, 1.5)
		s += sin(TAU * 48.0 * beat) * exp(-beat * 9.0) * 0.5
		data.encode_s16(i * 2, int(clampf(s * 0.5, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
