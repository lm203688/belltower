extends Control
## Compile Errors: The Bell Tower - a calm tower-visibility grid puzzle.
## Screens: title, manual, ledger, game (campaign or daily), codex, detail, settings.
## All artwork is drawn in code; all audio is synthesized at runtime.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://the_bell_tower_save.json"

const BG := Color("141019")
const BG2 := Color("1b1624")
const PANEL := Color("221b2e")
const PANEL_HI := Color("2d243c")
const LINE := Color("4b3a5c")
const CREAM := Color("f6ead6")
const IVORY := Color("eadcc3")
const IVORY_EDGE := Color("b29b7a")
const GOLD := Color("f1c26a")
const GOLD_HI := Color("ffe2a6")
const BRASS := Color("c78a45")
const BRASS_DK := Color("7a512b")
const BEAM := Color("ffd37a")
const TEAL := Color("5b9aa8")
const TEAL_DK := Color("2a5764")
const MINT := Color("9bd0cf")
const WALL := Color("3a2e44")
const WALL_HI := Color("5a4868")
const LAMP_OFF := Color("5e536b")
const LAMP_LIT := Color("ffd96b")
const TEXT := Color("f6ead6")
const MUTED := Color("aaa1ba")
const DIM := Color("766d88")
const RED := Color("b54a3f")
const RED_HI := Color("e07a6c")

var data: Dictionary = {}
var lenses: Array = []
var lens_by_id: Dictionary = {}
var chapters: Array = []
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var chapter_view := 0
var is_daily := false
var daily_date := ""
var board_values: Array = []
var turns_used := 0
var history: Array = []
var solved := false
var failed := false
var run_rating := ""
var stored_rating := ""
var message := ""
var message_kind := "hint"
var codex_page := 0
var codex_detail := -1
var manual_from := "title"

var progress: Dictionary = {}
var today_override := ""
var buttons: Dictionary = {}
var cell_hits: Array = []
var tap_pulse_t := 0.0
var tap_pulse_idx := -1
var solved_pulse_t := 0.0
var reset_armed_t := 0.0
var clock_t := 0.0

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		lenses = data.get("lenses", [])
		chapters = data.get("chapters", [])
		levels = data.get("levels", [])
		daily = data.get("daily", [])
		for l in lenses:
			lens_by_id[str((l as Dictionary).get("id", ""))] = l
		for d in daily:
			daily_by_key[str((d as Dictionary).get("key", ""))] = d


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	if typeof(st.get("sound")) != TYPE_BOOL:
		st["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "Tones"
	add_child(audio_player)
	streams["click"] = _make_wav([420.0, 520.0], 0.03, 0.20, "soft")
	streams["turn"] = _make_wav([660.0, 880.0], 0.045, 0.24, "glass")
	streams["success"] = _make_wav([392.0, 523.25, 659.25, 783.99, 1046.5], 0.085, 0.25, "glass")
	streams["alarm"] = _make_wav([180.0, 130.0], 0.12, 0.26, "soft")


func _make_wav(freqs: Array, step: float, vol: float, timbre: String = "soft") -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t := float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f := float(freqs[idx])
		var local := fmod(t, step) / step
		var env := (1.0 - local) * 0.8 + 0.06
		var s := sin(TAU * f * t)
		if timbre == "glass":
			s = s * 0.72 + sin(TAU * f * 2.0 * t) * 0.18 + sin(TAU * f * 3.0 * t) * 0.08
		else:
			s = s * 0.85 + sin(TAU * f * 2.0 * t) * 0.1
		var v := int(clamp(s * vol * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _today_md() -> String:
	var t := _today()
	if t.length() >= 5:
		return t.substr(t.length() - 5)
	return "12-30"


func _today_pretty() -> String:
	var t := _today()
	if t.length() < 10:
		return t
	var months := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi: int = int(t.substr(5, 2)) - 1
	if mi < 0 or mi > 11:
		mi = 0
	return "%s %s" % [t.substr(8, 2), months[mi]]


func _process(delta: float) -> void:
	clock_t += delta
	tap_pulse_t = maxf(0.0, tap_pulse_t - delta)
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


# ------------------------------------------------------------------ navigation
func _go_title() -> void:
	screen = "title"
	level = {}
	is_daily = false
	reset_armed_t = 0.0
	message = ""
	queue_redraw()


func _go_manual(from_screen: String = "title") -> void:
	manual_from = from_screen
	screen = "manual"
	queue_redraw()


func _go_ledger(chapter: int = -1) -> void:
	screen = "ledger"
	is_daily = false
	if chapter >= 0:
		chapter_view = clampi(chapter, 0, chapters.size() - 1)
	elif not level.is_empty() and level.has("chapter"):
		chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	else:
		var first_i: int = E.first_unsolved(levels, progress["solved"])
		if first_i >= 0 and first_i < levels.size():
			chapter_view = clampi(int((levels[first_i] as Dictionary).get("chapter", 0)), 0, chapters.size() - 1)
		chapter_view = clampi(chapter_view, 0, chapters.size() - 1)
	queue_redraw()


func _go_codex(page: int = 0) -> void:
	screen = "codex"
	codex_detail = -1
	codex_page = clampi(page, 0, 1)
	queue_redraw()


func _go_detail(idx: int) -> void:
	if idx < 0 or idx >= lenses.size():
		return
	codex_detail = idx
	screen = "detail"
	_play("click")
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	reset_armed_t = 0.0
	queue_redraw()


func _lens_for(lv: Dictionary) -> Dictionary:
	var lid := str(lv.get("lens", "first"))
	var l = lens_by_id.get(lid)
	if l is Dictionary:
		return l
	return lenses[0]


func _set_fresh() -> void:
	board_values = E.initial_grid(level)
	turns_used = 0
	history = []
	solved = false
	failed = false
	run_rating = ""
	message = ""
	message_kind = "hint"
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	solved_pulse_t = 0.0


func _load_solved_view() -> void:
	board_values = E.solution_grid(level)
	history = []
	var par: int = int(level.get("par", 1))
	if stored_rating == E.RATING_CLEAN:
		turns_used = par
	elif stored_rating == E.RATING_STEADY:
		turns_used = par + 2
	elif stored_rating == E.RATING_LATE:
		turns_used = par + 5
	else:
		turns_used = par
	solved = true
	failed = false
	run_rating = stored_rating
	message = ""
	message_kind = "hint"
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	solved_pulse_t = 0.8


func _start_level(idx: int, fresh: bool = false) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	is_daily = false
	stored_rating = str(progress["ratings"].get(str(int(level.get("id", idx))), ""))
	var already: bool = bool(progress["solved"].get(str(int(level.get("id", idx))), false))
	if already and not fresh:
		_load_solved_view()
	else:
		_set_fresh()
	screen = "game"
	chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	progress["current"] = idx
	_write_save()
	_play("click")
	queue_redraw()


func _start_daily() -> void:
	daily_date = _today()
	var key := _today_md()
	var lv = daily_by_key.get(key)
	if lv == null and daily.size() > 0:
		lv = daily[0]
	if lv == null:
		return
	level = lv
	is_daily = true
	var done := str(progress["daily"].get(daily_date, ""))
	stored_rating = done
	if done == E.RATING_CLEAN or done == E.RATING_STEADY or done == E.RATING_LATE:
		_load_solved_view()
	else:
		_set_fresh()
	run_rating = stored_rating
	screen = "game"
	_play("click")
	queue_redraw()


# ------------------------------------------------------------------ gameplay
func _lens() -> Dictionary:
	return _lens_for(level)


func _tap_at(idx: int) -> void:
	if level.is_empty() or solved or failed:
		return
	if E.is_given(level, idx):
		message = "A PRE-LIT WINDOW IS FIXED."
		message_kind = "hint"
		_play("alarm")
		queue_redraw()
		return
	history.append({"grid": board_values.duplicate(), "turns": turns_used})
	var n: int = int(level.get("size", 4))
	var old: int = int(board_values[idx])
	board_values[idx] = (old + 1) % (n + 1)
	turns_used += 1
	tap_pulse_t = 0.36
	tap_pulse_idx = idx
	if E.is_solved(level, board_values):
		_on_solved()
		return
	var par: int = int(level.get("par", 1))
	var budget: int = int(level.get("budget", par + 2 * n))
	if turns_used >= budget:
		failed = true
		message = "PEAL SPENT. NO TURNS LEFT."
		message_kind = "warn"
		_play("alarm")
	else:
		message = "WINDOW %d: %d OF %d SET." % [turns_used, E.filled_count(board_values), n * n]
		message_kind = "info"
		_play("turn")
	queue_redraw()


func _on_solved() -> void:
	solved = true
	failed = false
	var par: int = int(level.get("par", 1))
	var r: String = E.rating_for(turns_used, par)
	run_rating = r
	var lid := str(level.get("lens", "first"))
	progress["seen"][lid] = true
	if is_daily:
		var old_d := str(progress["daily"].get(daily_date, ""))
		if E.rating_rank(r) >= E.rating_rank(old_d):
			progress["daily"][daily_date] = r
			stored_rating = r
		else:
			stored_rating = old_d
	else:
		var key := str(level_index)
		progress["solved"][key] = true
		var old := str(progress["ratings"].get(key, ""))
		if E.rating_rank(r) >= E.rating_rank(old):
			progress["ratings"][key] = r
			stored_rating = r
		else:
			stored_rating = old
	_write_save()
	solved_pulse_t = 0.9
	_play("success")


func _undo() -> void:
	if level.is_empty() or solved:
		return
	if history.is_empty():
		message = "NOTHING TO UNDO."
		message_kind = "hint"
		_play("alarm")
		queue_redraw()
		return
	var snap: Dictionary = history.pop_back()
	board_values = snap["grid"]
	turns_used = int(snap["turns"])
	failed = false
	run_rating = ""
	message = "LAST TAP LIFTED."
	message_kind = "hint"
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	_play("click")
	queue_redraw()


func _restart() -> void:
	if level.is_empty():
		return
	_set_fresh()
	message = "FRESH FLIGHT."
	message_kind = "hint"
	_play("click")
	queue_redraw()


func _on_button(id: String) -> void:
	if id == "begin":
		_start_level(E.first_unsolved(levels, progress["solved"]))
	elif id == "continue":
		_start_level(E.first_unsolved_in_chapter(levels, progress["solved"], chapter_view))
	elif id == "manual":
		_go_manual("title")
	elif id == "manual_ledger":
		_go_manual("ledger")
	elif id == "manual_game":
		_go_manual("game")
	elif id == "manual_back":
		if manual_from == "ledger":
			_go_ledger()
		elif manual_from == "game":
			screen = "game"
			queue_redraw()
		else:
			_go_title()
	elif id == "manual_start":
		_start_level(E.first_unsolved(levels, progress["solved"]))
	elif id == "title" or id == "to_title":
		_go_title()
	elif id == "ledger" or id == "to_ledger":
		_go_ledger()
	elif id == "daily":
		_start_daily()
	elif id == "codex":
		_go_codex(0)
	elif id == "settings":
		_go_settings()
	elif id == "ch_prev":
		chapter_view = clampi(chapter_view - 1, 0, chapters.size() - 1)
		_play("click")
	elif id == "ch_next":
		chapter_view = clampi(chapter_view + 1, 0, chapters.size() - 1)
		_play("click")
	elif id.begins_with("lvl:"):
		_start_level(int(id.substr(4)))
	elif id == "undo":
		_undo()
	elif id == "restart":
		_restart()
	elif id == "replay":
		_restart()
	elif id == "next":
		if is_daily:
			_go_title()
		elif level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_ledger()
	elif id == "codex_prev":
		codex_page = clampi(codex_page - 1, 0, 1)
		_play("click")
	elif id == "codex_next":
		codex_page = clampi(codex_page + 1, 0, 1)
		_play("click")
	elif id.begins_with("lens:"):
		var si := int(id.substr(5))
		if si >= 0 and si < lenses.size():
			var lid := str((lenses[si] as Dictionary).get("id", ""))
			if bool(progress["seen"].get(lid, false)):
				_go_detail(si)
	elif id == "detail_back" or id == "detail_back2":
		_go_codex(codex_page)
	elif id == "back_settings":
		_go_title()
	elif id == "pass_done":
		if is_daily:
			_go_title()
		else:
			_go_ledger()
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		if _sound_on():
			_play("click")
	elif id == "erase":
		if reset_armed_t > 0.0:
			progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
				"settings": {"sound": true}, "current": 0}
			_write_save()
			reset_armed_t = 0.0
			_go_title()
		else:
			reset_armed_t = 3.0
			_play("alarm")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	if screen == "game" and not level.is_empty() and not solved and not failed:
		for hit in cell_hits:
			var cr: Rect2 = hit["rect"]
			if cr.has_point(pos):
				_tap_at(int(hit["idx"]))
				return


# ------------------------------------------------------------------ drawing helpers
func _panel(rect: Rect2, fill: Color = PANEL, border: Color = LINE, border_w: float = 1.0) -> void:
	draw_rect(rect, fill, true)
	if border_w > 0.0:
		draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 11, mono: bool = true) -> void:
	buttons[id] = rect
	var f: Font = font_mono if mono else font_bold
	var fill := PANEL_HI
	var border := LINE
	var fg := CREAM
	if style == "primary":
		fill = GOLD
		border = GOLD_HI
		fg = Color("1a1408")
	elif style == "copper":
		fill = Color("8a5a33")
		border = BRASS
		fg = CREAM
	elif style == "ghost":
		fill = Color(PANEL, 0.55)
		border = Color(LINE, 0.7)
		fg = MUTED
	elif style == "danger":
		fill = RED
		border = RED_HI
		fg = CREAM
	elif style == "small":
		fill = PANEL_HI
		border = LINE
		fg = MINT
	draw_rect(Rect2(rect.position.x + 1.5, rect.position.y + 2.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.30), true)
	draw_rect(rect, fill, true)
	if style != "primary" and style != "danger":
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 1.0), Color(border, 0.9), true)
		draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y - 1.0, rect.size.x, 1.0), Color(border, 0.55), true)
	draw_rect(rect, border, false, 1.0)
	if rect.size.x >= 120.0 and style != "ghost":
		draw_circle(Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
		draw_circle(Vector2(rect.position.x + rect.size.x - 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
	var baseline := rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34
	draw_string(f, Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	draw_circle(Vector2(w * 0.86, h * 0.08), minf(w, h) * 0.62, Color(TEAL, 0.055))
	draw_circle(Vector2(w * 0.10, h * 0.90), minf(w, h) * 0.55, Color(BRASS, 0.050))
	# Blueprint grid lines.
	var cols := 12
	for i in range(cols + 1):
		var xx := w * float(i) / float(cols)
		draw_line(Vector2(xx, 0), Vector2(xx, h), Color(TEAL, 0.028 if i % 2 == 0 else 0.016), 1.0)
	var rows := 20
	for i in range(rows + 1):
		var yy := h * float(i) / float(rows)
		draw_line(Vector2(0, yy), Vector2(w, yy), Color(TEAL, 0.026 if i % 2 == 0 else 0.014), 1.0)
	# A faint diagonal shaft of warm light from the upper right.
	draw_line(Vector2(w * 0.78, 0), Vector2(w * 0.30, h * 0.62), Color(BEAM, 0.022), 34.0, true)
	draw_line(Vector2(w * 0.92, 0), Vector2(w * 0.46, h * 0.58), Color(BEAM, 0.018), 18.0, true)
	draw_rect(Rect2(0, 0, w, 8), Color(0, 0, 0, 0.28), true)
	draw_rect(Rect2(0, h - 10, w, 10), Color(0, 0, 0, 0.32), true)


func _wrap_lines(text: String, font: Font, fsize: int, max_w: float) -> Array:
	var words := text.split(" ", false)
	var lines: Array = []
	var cur := ""
	for wd in words:
		var word := str(wd)
		var trial := word if cur == "" else cur + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	if lines.is_empty():
		lines.append("")
	return lines


func _draw_wrapped(text: String, pos: Vector2, font: Font, fsize: int, color: Color, max_w: float, line_h: float) -> float:
	var lines: Array = _wrap_lines(text, font, fsize, max_w)
	for i in range(lines.size()):
		draw_string(font, Vector2(pos.x, pos.y + float(i) * line_h), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, color)
	return float(lines.size()) * line_h


func _draw_header(w: float, title: String, sub: String = "", size: int = 22) -> void:
	draw_string(font_display, Vector2(0, 44.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, size, GOLD)
	if sub != "":
		draw_string(font_mono, Vector2(0, 61.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)


func _draw_small_back(id: String, label: String, x: float, y: float) -> void:
	_button(id, Rect2(x, y, 78.0, 28.0), label, "small", 9, true)


func _draw_mirror_at(cx: float, cy: float, span: float, ch: String, hot: bool = false) -> void:
	var s := span * 0.5
	var p1 := Vector2(cx - s, cy + s)
	var p2 := Vector2(cx + s, cy - s)
	if ch != "/":
		p1 = Vector2(cx - s, cy - s)
		p2 = Vector2(cx + s, cy + s)
	if hot:
		draw_line(p1, p2, Color(BEAM, 0.30), span * 0.42, true)
		draw_circle(Vector2(cx, cy), span * 0.32, Color(BEAM, 0.28))
	draw_line(p1 + Vector2(1.5, 2.0), p2 + Vector2(1.5, 2.0), Color(0, 0, 0, 0.45), span * 0.20, true)
	draw_line(p1, p2, BRASS_DK, span * 0.22, true)
	draw_line(p1, p2, BRASS, span * 0.15, true)
	draw_line(p1 + Vector2(-0.5, -0.5), p2 + Vector2(-0.5, -0.5), GOLD_HI, span * 0.045, true)
	# Pivot rivet at the centre.
	draw_circle(Vector2(cx, cy), span * 0.12, Color("2b1a0b"))
	draw_circle(Vector2(cx, cy), span * 0.075, GOLD_HI)


func _draw_lamp_at(cx: float, cy: float, radius: float, lit: bool) -> void:
	if lit:
		draw_circle(Vector2(cx, cy), radius * 1.55, Color(LAMP_LIT, 0.10))
		draw_circle(Vector2(cx, cy), radius * 1.28, Color(LAMP_LIT, 0.16))
	draw_circle(Vector2(cx + 1.0, cy + 2.0), radius * 1.05, Color(0, 0, 0, 0.30))
	draw_circle(Vector2(cx, cy), radius, BRASS_DK)
	draw_circle(Vector2(cx, cy), radius * 0.88, BRASS)
	draw_circle(Vector2(cx, cy), radius * 0.68, LAMP_LIT if lit else LAMP_OFF)
	if lit:
		draw_circle(Vector2(cx, cy), radius * 0.46, Color("fff1bd"))
		draw_circle(Vector2(cx - radius * 0.18, cy - radius * 0.18), radius * 0.16, Color(1, 1, 1, 0.85))
		for k in range(4):
			var ang := float(k) * PI * 0.5 + PI * 0.25
			var d := Vector2(cos(ang), sin(ang))
			draw_line(Vector2(cx, cy) + d * radius * 1.15, Vector2(cx, cy) + d * radius * 1.48, Color(LAMP_LIT, 0.75), 1.4, true)
	else:
		draw_circle(Vector2(cx, cy), radius * 0.68, LAMP_OFF)
		draw_arc(Vector2(cx, cy), radius * 0.44, PI * 1.05, PI * 1.65, 12, Color(TEXT, 0.24), 1.4, true)
	draw_arc(Vector2(cx, cy), radius, 0.0, TAU, 28, BRASS_DK, 1.6, true)


func _draw_emitter_at(cx: float, cy: float, radius: float, dir: int) -> void:
	draw_circle(Vector2(cx + 1.5, cy + 2.0), radius * 1.04, Color(0, 0, 0, 0.34))
	draw_circle(Vector2(cx, cy), radius, BRASS_DK)
	draw_circle(Vector2(cx, cy), radius * 0.88, Color("3a2a16"))
	draw_arc(Vector2(cx, cy), radius * 0.88, 0.0, TAU, 24, BRASS, 2.0, true)
	# Nozzle pointing in the emission direction.
	var dv := Vector2([0.0, 1.0, 0.0, -1.0][dir], [-1.0, 0.0, 1.0, 0.0][dir])
	var side := Vector2(-dv.y, dv.x)
	var tip := Vector2(cx, cy) + dv * radius * 0.95
	var base := Vector2(cx, cy) + dv * radius * 0.28
	draw_line(base, tip, BRASS, radius * 0.28, true)
	draw_circle(tip, radius * 0.16, GOLD_HI)
	var a := Vector2(cx, cy) + dv * radius * 0.16
	draw_colored_polygon(PackedVector2Array([a + dv * radius * 0.42, a - side * radius * 0.28, a + side * radius * 0.28]), GOLD_HI)


func _draw_beam_cells(cells: Array, end_dir: int, bx: float, by: float, cell: float) -> void:
	if cells.is_empty():
		return
	var pts := PackedVector2Array()
	for p in cells:
		pts.append(Vector2(bx + (float(int(p[1])) + 0.5) * cell, by + (float(int(p[0])) + 0.5) * cell))
	var dv := Vector2([0.0, 1.0, 0.0, -1.0][end_dir], [-1.0, 0.0, 1.0, 0.0][end_dir])
	pts.append(pts[pts.size() - 1] + dv * cell * 0.5)
	var pulse := 0.88 + 0.12 * sin(clock_t * 4.2)
	# Layered glow: wide soft halo, medium amber body, bright narrow core.
	var layers := [
		[cell * 0.42, Color(BEAM, 0.08 * pulse)],
		[cell * 0.24, Color(BEAM, 0.18 * pulse)],
		[cell * 0.11, Color(BEAM, 0.82 * pulse)],
		[cell * 0.040, Color("fff3cc", 0.95)],
	]
	for layer in layers:
		var width := float(layer[0])
		var col: Color = layer[1]
		draw_polyline(pts, col, width, true)
		for i in range(pts.size()):
			draw_circle(pts[i], width * 0.5, col)


# ------------------------------------------------------------------ main draw
func _draw() -> void:
	buttons.clear()
	cell_hits.clear()
	var w := size.x
	var h := size.y
	if screen == "title":
		_draw_title(w, h)
	elif screen == "manual":
		_draw_manual(w, h)
	elif screen == "ledger":
		_draw_ledger(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "codex":
		_draw_codex(w, h)
	elif screen == "detail":
		_draw_detail(w, h)
	elif screen == "settings":
		_draw_settings(w, h)


# ------------------------------------------------------------------ title
func _draw_tower_illustration(cx: float, cy: float, radius: float) -> void:
	draw_circle(Vector2(cx + 3.0, cy + 5.0), radius + 7.0, Color(0, 0, 0, 0.36))
	draw_circle(Vector2(cx, cy), radius + 6.0, BRASS_DK)
	draw_circle(Vector2(cx, cy), radius + 2.0, BRASS)
	draw_arc(Vector2(cx, cy), radius + 4.5, 0.0, TAU, 48, GOLD_HI, 1.2, true)
	draw_circle(Vector2(cx, cy), radius - 3.0, Color("17111f"))
	draw_arc(Vector2(cx, cy), radius - 5.0, 0.0, TAU, 48, Color(TEAL, 0.55), 1.2, true)
	for k in range(24):
		var ang := float(k) * TAU / 24.0
		var a := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * (radius + 1.0)
		var b := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * (radius + 5.0)
		draw_line(a, b, Color(GOLD_HI, 0.55 if k % 3 == 0 else 0.22), 1.2, true)
	# A miniature 4x4 flight inside the medallion.
	var n := 4
	var demo := [[4, 1, 3, 2], [1, 3, 2, 4], [2, 4, 1, 3], [3, 2, 4, 1]]
	var cell: float = (radius * 1.34) / float(n)
	var ox: float = cx - cell * float(n) * 0.5
	var oy: float = cy - cell * float(n) * 0.5 + 2.0
	for r in range(n):
		for c in range(n):
			var cr := Rect2(ox + float(c) * cell + 1.0, oy + float(r) * cell + 1.0, cell - 2.0, cell - 2.0)
			draw_rect(cr, Color(IVORY, 0.96), true)
			draw_rect(cr, Color(IVORY_EDGE, 0.82), false, 0.8)
			draw_string(font_display, Vector2(cr.position.x, cr.position.y + cell * 0.72), str(int(demo[r][c])), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, int(cell * 0.56), Color("382534"))
	# Edge clues.
	var tc := [1, 2, 2, 1]
	var bc := [1, 2, 2, 2]
	var lc := [1, 3, 2, 2]
	var rc := [2, 1, 2, 3]
	for c in range(n):
		draw_string(font_mono, Vector2(ox + float(c) * cell, oy - 3.0), str(tc[c]), HORIZONTAL_ALIGNMENT_CENTER, cell, 8, GOLD_HI)
		draw_string(font_mono, Vector2(ox + float(c) * cell, oy + cell * float(n) + 9.0), str(bc[c]), HORIZONTAL_ALIGNMENT_CENTER, cell, 8, GOLD_HI)
	for r in range(n):
		draw_string(font_mono, Vector2(ox - 13.0, oy + float(r) * cell + cell * 0.68), str(lc[r]), HORIZONTAL_ALIGNMENT_CENTER, 12.0, 8, GOLD_HI)
		draw_string(font_mono, Vector2(ox + cell * float(n) + 1.0, oy + float(r) * cell + cell * 0.68), str(rc[r]), HORIZONTAL_ALIGNMENT_CENTER, 12.0, 8, GOLD_HI)
	# Small bell above the board.
	var bx0 := cx
	var by0 := cy - radius * 0.72
	draw_colored_polygon(PackedVector2Array([Vector2(bx0 - 7.0, by0 + 8.0), Vector2(bx0 - 5.0, by0 - 3.0), Vector2(bx0, by0 - 8.0), Vector2(bx0 + 5.0, by0 - 3.0), Vector2(bx0 + 7.0, by0 + 8.0)]), GOLD)
	draw_circle(Vector2(bx0, by0 + 10.0), 2.2, GOLD_HI)
	for k in range(4):
		var ang2 := float(k) * PI * 0.5 + PI * 0.25
		draw_circle(Vector2(cx, cy) + Vector2(cos(ang2), sin(ang2)) * (radius + 3.0), 2.2, GOLD_HI)


func _draw_title(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy := maxf(0.0, (h - 640.0) * 0.22)
	draw_string(font_mono, Vector2(0, 30.0 + oy), "COMPILE ERRORS  /  VOLUME II", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MINT)
	draw_string(font_display, Vector2(0, 80.0 + oy), "THE BELL TOWER", HORIZONTAL_ALIGNMENT_CENTER, w, 32, GOLD)
	draw_string(font_mono, Vector2(0, 102.0 + oy), "NINETY FLIGHTS. ONE CLEAR PEAL.", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MUTED)
	draw_string(font_body, Vector2(24.0, 120.0 + oy), "Set each window to its tower height.", HORIZONTAL_ALIGNMENT_CENTER, w - 48.0, 10, Color(CREAM, 0.84))
	draw_string(font_body, Vector2(24.0, 134.0 + oy), "Read every sight line from the edges inward.", HORIZONTAL_ALIGNMENT_CENTER, w - 48.0, 10, Color(CREAM, 0.84))
	_draw_tower_illustration(w * 0.5, 224.0 + oy, minf(82.0, w * 0.235))
	var solved_n: int = E.count_solved(levels, progress["solved"])
	var seen_n := 0
	for l in lenses:
		if bool(progress["seen"].get(str((l as Dictionary).get("id", "")), false)):
			seen_n += 1
	draw_string(font_mono, Vector2(0, 336.0 + oy), "FLIGHTS %d / 90    NOTES %d / 8" % [solved_n, seen_n], HORIZONTAL_ALIGNMENT_CENTER, w, 10, GOLD_HI)
	var bw := minf(w - 72.0, 280.0)
	var bx := (w - bw) * 0.5
	var begin_label := "BEGIN" if solved_n == 0 else "CONTINUE"
	_button("begin", Rect2(bx, 352.0 + oy, bw, 42.0), begin_label, "primary", 14, true)
	_button("daily", Rect2(bx, 402.0 + oy, bw, 34.0), "DAILY PEAL  /  " + _today_pretty(), "copper", 10, true)
	_button("codex", Rect2(bx, 442.0 + oy, bw, 32.0), "BELFRY NOTES", "secondary", 10, true)
	_button("manual", Rect2(bx, 480.0 + oy, bw, 32.0), "HOW TO PLAY", "secondary", 10, true)
	_button("settings", Rect2(bx, 518.0 + oy, bw, 32.0), "SETTINGS", "secondary", 10, true)
	draw_string(font_mono, Vector2(0, h - 22.0), "OFFLINE  /  NO ADS  /  NO ACCOUNTS  /  NO IAP", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)


# ------------------------------------------------------------------ manual
func _draw_legend_chip(pos: Vector2, kind: String, label: String, fsize: int = 8) -> void:
	var sz := 16.0
	var r := Rect2(pos.x, pos.y - 13.0, sz, sz)
	if kind == "given":
		draw_rect(r, Color("8a6638"), true)
		draw_rect(r, GOLD, false, 1.0)
		draw_string(font_display, Vector2(r.position.x, r.position.y + 13.0), "3", HORIZONTAL_ALIGNMENT_CENTER, sz, 11, Color("24170c"))
	elif kind == "conflict":
		draw_rect(r, IVORY, true)
		draw_rect(r, RED_HI, false, 1.6)
		draw_string(font_display, Vector2(r.position.x, r.position.y + 13.0), "2", HORIZONTAL_ALIGNMENT_CENTER, sz, 11, RED_HI)
	elif kind == "clue":
		draw_circle(r.get_center(), sz * 0.48, Color("2a1f38"))
		draw_arc(r.get_center(), sz * 0.48, 0.0, TAU, 20, GOLD, 1.4, true)
		draw_string(font_mono, Vector2(r.position.x, r.position.y + 12.0), "3", HORIZONTAL_ALIGNMENT_CENTER, sz, 9, GOLD_HI)
	else:
		draw_rect(r, IVORY, true)
		draw_rect(r, IVORY_EDGE, false, 1.0)
	draw_string(font_mono, Vector2(pos.x + sz + 5.0, pos.y), label, HORIZONTAL_ALIGNMENT_LEFT, 120.0, fsize, MUTED)


func _draw_manual(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_small_back("manual_back", "< BACK", 10.0, 12.0)
	draw_string(font_display, Vector2(88.0, 34.0), "HOW TO PLAY", HORIZONTAL_ALIGNMENT_LEFT, w - 98.0, 20, GOLD)
	draw_string(font_mono, Vector2(88.0, 50.0), "FIVE RULES IN ONE TOWER GRID", HORIZONTAL_ALIGNMENT_LEFT, w - 98.0, 8, MUTED)
	var card := Rect2(12.0, 66.0, w - 24.0, h - 146.0)
	_panel(card, Color(PANEL, 0.92), LINE, 1.0)
	draw_rect(Rect2(card.position.x + 1, card.position.y + 1, card.size.x - 2, 3), Color(TEAL, 0.42), true)
	var x0 := card.position.x + 14.0
	var y := card.position.y + 26.0
	var tw := card.size.x - 28.0
	draw_string(font_mono, Vector2(x0, y), "01", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("A BOARD IS A GRID OF TOWER WINDOWS. EVERY ROW AND EVERY COLUMN CONTAINS EACH HEIGHT FROM 1 TO N EXACTLY ONCE.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 6.0
	_draw_legend_chip(Vector2(x0, y), "given", "PRE-LIT", 8)
	_draw_legend_chip(Vector2(x0 + tw * 0.25, y), "empty", "OPEN", 8)
	_draw_legend_chip(Vector2(x0 + tw * 0.49, y), "clue", "CLUE", 8)
	_draw_legend_chip(Vector2(x0 + tw * 0.74, y), "conflict", "CONFLICT", 8)
	y += 22.0
	draw_string(font_mono, Vector2(x0, y), "02", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("A NUMBER ON THE EDGE SAYS HOW MANY TOWERS ARE VISIBLE FROM THAT SIDE. A TOWER HIDES EVERY SHORTER TOWER BEHIND IT.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 8.0
	draw_string(font_mono, Vector2(x0, y), "03", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("TAP AN EMPTY WINDOW TO CYCLE ITS HEIGHT: 1, 2, 3, THEN BLANK. PRE-LIT WINDOWS ARE FIXED AND NEVER TURN.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 8.0
	draw_string(font_mono, Vector2(x0, y), "04", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("THE FLIGHT CLOSES WHEN EVERY ROW, EVERY COLUMN AND ALL FOUR EDGE CLUES AGREE. EVERY BOARD HAS EXACTLY ONE ANSWER.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	y += 8.0
	draw_string(font_mono, Vector2(x0, y), "05", HORIZONTAL_ALIGNMENT_LEFT, 24, 10, BRASS)
	y = _draw_wrapped("EACH TAP COSTS ONE TURN. CLEAR AT PAR FOR A CLEAR PEAL; UP TO FOUR EXTRA TURNS STILL EARN A STEADY PEAL. THE BUDGET IS PAR PLUS TWO BOARD SIZES.", Vector2(x0 + 26.0, y), font_bold, 9, TEXT, tw - 26.0, 13.0) + y + 2.0
	draw_string(font_mono, Vector2(x0, card.position.y + card.size.y - 32.0), "UNDO LIFTS THE LAST TAP. RESTART RESETS EVERY OPEN WINDOW.", HORIZONTAL_ALIGNMENT_LEFT, tw, 8, MINT)
	var bw := minf(w - 72.0, 260.0)
	var bx := (w - bw) * 0.5
	_button("manual_start", Rect2(bx, h - 68.0, bw, 38.0), "ENTER THE BELFRY", "primary", 12, true)


# ------------------------------------------------------------------ ledger
func _draw_ledger(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_header(w, "THE TOWER LEDGER", "SIX FLIGHTS  /  NINETY BOARDS", 22)
	var ch: Dictionary = chapters[chapter_view]
	var top := 78.0
	var panel_rect := Rect2(12.0, top, w - 24.0, 86.0)
	_panel(panel_rect, PANEL, LINE, 1.0)
	_button("ch_prev", Rect2(18.0, top + 29.0, 34.0, 28.0), "<", "small", 13, true)
	_button("ch_next", Rect2(w - 52.0, top + 29.0, 34.0, 28.0), ">", "small", 13, true)
	var ch_title := str(ch.get("name", ""))
	draw_string(font_bold, Vector2(56.0, top + 28.0), ch_title, HORIZONTAL_ALIGNMENT_CENTER, w - 112.0, 13, GOLD)
	draw_string(font_mono, Vector2(56.0, top + 44.0), "FLIGHT %s  /  %d OF 15" % [_roman(chapter_view + 1), _chapter_solved(chapter_view)], HORIZONTAL_ALIGNMENT_CENTER, w - 112.0, 8, MUTED)
	var ln: Dictionary = lens_by_id.get(str(ch.get("lens", "first")), lenses[0])
	draw_string(font_body, Vector2(20.0, top + 66.0), str(ch.get("subtitle", "")), HORIZONTAL_ALIGNMENT_CENTER, w - 40.0, 9, TEXT)
	draw_string(font_mono, Vector2(20.0, top + 80.0), "NOTE: " + str(ln.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, w - 40.0, 8, MINT)
	var gx := 16.0
	var gy := top + 100.0
	var cols := 5
	var gap := 8.0
	var tw := (w - gx * 2.0 - gap * float(cols - 1)) / float(cols)
	var th := minf(64.0, (h - gy - 130.0) / 3.0 - 8.0)
	for k in range(15):
		var lid := chapter_view * 15 + k
		var rr := k / 5
		var cc := k % 5
		var r := Rect2(gx + float(cc) * (tw + gap), gy + float(rr) * (th + gap), tw, th)
		var is_s: bool = bool(progress["solved"].get(str(lid), false))
		var rating := str(progress["ratings"].get(str(lid), ""))
		var fill := Color(PANEL_HI)
		var border := LINE
		if is_s:
			if rating == E.RATING_CLEAN:
				fill = Color("4a3a18")
				border = GOLD
			elif rating == E.RATING_STEADY:
				fill = Color("4a3323")
				border = BRASS
			else:
				fill = Color("1d3a4a")
				border = MINT
		_button("lvl:%d" % lid, r, "", "small", 8, true)
		draw_rect(r, fill, true)
		draw_rect(r, border, false, 1.5 if is_s else 1.0)
		draw_string(font_mono, Vector2(r.position.x, r.position.y + 22.0), "%02d" % (lid + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, GOLD if is_s else TEXT)
		var tag := "OPEN"
		if is_s:
			if rating == E.RATING_CLEAN:
				tag = "CLEAR"
			elif rating == E.RATING_STEADY:
				tag = "STEADY"
			else:
				tag = "LATE"
		draw_string(font_mono, Vector2(r.position.x, r.position.y + r.size.y - 11.0), tag, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 7, border if is_s else DIM)
		if is_s:
			draw_circle(Vector2(r.position.x + r.size.x - 9.0, r.position.y + 9.0), 2.2, border)
	var bw := minf(w - 60.0, 280.0)
	var bx := (w - bw) * 0.5
	var by := h - 118.0
	_button("continue", Rect2(bx, by, bw, 34.0), "CONTINUE FLIGHT", "primary", 11, true)
	_button("manual_ledger", Rect2(bx, by + 40.0, bw, 28.0), "HOW TO PLAY", "secondary", 9, true)
	_button("to_title", Rect2(bx, by + 72.0, bw, 28.0), "TITLE", "secondary", 9, true)


func _chapter_solved(chapter: int) -> int:
	var n := 0
	for k in range(15):
		if bool(progress["solved"].get(str(chapter * 15 + k), false)):
			n += 1
	return n


func _roman(n: int) -> String:
	var rom := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
	if n >= 0 and n < rom.size():
		return rom[n]
	return str(n)


# ------------------------------------------------------------------ game
func _draw_room_cell(cr: Rect2, idx: int, conflict: bool, n: int, lv: Dictionary) -> void:
	var val: int = int(board_values[idx])
	var given: bool = E.is_given(lv, idx)
	if given:
		draw_rect(cr, Color("86643a"), true)
		draw_rect(Rect2(cr.position.x, cr.position.y, cr.size.x, 1.4), Color("c69c60"), true)
		draw_rect(cr, GOLD if not conflict else RED_HI, false, 1.5 if not conflict else 2.2)
		draw_circle(Vector2(cr.position.x + cr.size.x - 5.0, cr.position.y + 5.0), 1.7, GOLD_HI)
	else:
		draw_rect(cr, IVORY, true)
		draw_rect(Rect2(cr.position.x, cr.position.y, cr.size.x, 1.5), Color("fff8ea"), true)
		draw_rect(cr, RED_HI if conflict else Color(IVORY_EDGE, 0.88), false, 2.2 if conflict else 1.0)
	# A tiny vertical height meter along the lower edge.
	if val > 0:
		var meter_w: float = cr.size.x * 0.62
		var mx: float = cr.position.x + (cr.size.x - meter_w) * 0.5
		var my: float = cr.position.y + cr.size.y - 6.0
		var seg: float = meter_w / float(n)
		for k in range(n):
			var on: bool = k < val
			var scol := GOLD if given else BRASS
			if conflict:
				scol = RED_HI
			draw_rect(Rect2(mx + float(k) * seg + 0.5, my, maxf(1.2, seg - 1.0), 3.0), Color(scol, 0.95 if on else 0.18), true)
	var fsize: int = int(clampf(cr.size.x * 0.46, 14.0, 28.0))
	var baseline: float = cr.position.y + cr.size.y * 0.62
	if val > 0:
		var ink := Color("2a1a10") if given else Color("342239")
		if conflict and not given:
			ink = RED
		draw_string(font_display, Vector2(cr.position.x, baseline), str(val), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, fsize, ink)
	else:
		draw_circle(cr.get_center() + Vector2(0, -2.0), 1.6, Color(IVORY_EDGE, 0.75))
	if tap_pulse_t > 0.0 and idx == tap_pulse_idx:
		draw_rect(cr, Color(GOLD_HI, 0.78 * clampf(tap_pulse_t / 0.36, 0.0, 1.0)), false, 2.4)


func _draw_game(w: float, h: float) -> void:
	_draw_bg(w, h)
	var lv: Dictionary = level
	if lv.is_empty():
		return
	var n: int = int(lv.get("size", 4))
	var lens: Dictionary = _lens()
	var back_id := "to_title" if is_daily else "to_ledger"
	var back_label := "TITLE" if is_daily else "< LEDGER"
	_draw_small_back(back_id, back_label, 10.0, 12.0)
	var title := "DAILY PEAL  /  " + _today_pretty() if is_daily else "FLIGHT %02d / 90" % (level_index + 1)
	draw_string(font_bold, Vector2(92.0, 30.0), title, HORIZONTAL_ALIGNMENT_CENTER, w - 102.0, 16, GOLD)
	var sub := ""
	if is_daily:
		sub = "ONE FRESH BOARD  /  " + str(lens.get("tag", ""))
	else:
		var ch: Dictionary = chapters[clampi(int(lv.get("chapter", 0)), 0, chapters.size() - 1)]
		sub = "FLIGHT %s  /  %s" % [_roman(int(lv.get("chapter", 0)) + 1), str(ch.get("name", ""))]
	draw_string(font_mono, Vector2(92.0, 46.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w - 102.0, 8, MUTED)
	var par: int = int(lv.get("par", 1))
	var budget: int = int(lv.get("budget", par + 2 * n))
	var badge_y := 58.0
	draw_string(font_mono, Vector2(12.0, badge_y + 13.0), "TURNS %d / %d" % [turns_used, budget], HORIZONTAL_ALIGNMENT_LEFT, 120.0, 9, CREAM if not failed else RED_HI)
	draw_string(font_mono, Vector2(w * 0.5 - 40.0, badge_y + 13.0), "PAR %d" % par, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 9, GOLD_HI)
	draw_string(font_mono, Vector2(w - 118.0, badge_y + 13.0), str(lens.get("tag", "TOWER")), HORIZONTAL_ALIGNMENT_RIGHT, 106.0, 9, MINT)
	var extra := maxf(0.0, (h - 640.0) * 0.16)
	var board_px := minf(w - 78.0, maxf(210.0, h - 82.0 - 220.0))
	var bx := (w - board_px) * 0.5
	var by := 104.0 + extra
	# Stone frame with room for clues on all four sides.
	draw_rect(Rect2(bx - 26.0, by - 26.0, board_px + 52.0, board_px + 52.0), Color(PANEL, 0.95), true)
	draw_rect(Rect2(bx - 26.0, by - 26.0, board_px + 52.0, board_px + 52.0), Color(LINE, 0.95), false, 1.2)
	for bpx in [Vector2(bx - 22.0, by - 22.0), Vector2(bx + board_px + 22.0, by - 22.0), Vector2(bx - 22.0, by + board_px + 22.0), Vector2(bx + board_px + 22.0, by + board_px + 22.0)]:
		draw_circle(bpx, 1.8, BRASS)
	var cell: float = board_px / float(n)
	var clues: Dictionary = lv.get("clues", {})
	var ct: Array = clues.get("top", [])
	var cr_: Array = clues.get("right", [])
	var cb: Array = clues.get("bottom", [])
	var cl: Array = clues.get("left", [])
	for c in range(n):
		var cx := bx + (float(c) + 0.5) * cell
		draw_string(font_mono, Vector2(cx - 10.0, by - 11.0), str(int(ct[c])), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, GOLD_HI)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 3.0, by - 7.0), Vector2(cx + 3.0, by - 7.0), Vector2(cx, by - 3.0)]), Color(GOLD, 0.8))
		draw_string(font_mono, Vector2(cx - 10.0, by + board_px + 20.0), str(int(cb[c])), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, GOLD_HI)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 3.0, by + board_px + 7.0), Vector2(cx + 3.0, by + board_px + 7.0), Vector2(cx, by + board_px + 3.0)]), Color(GOLD, 0.8))
	for r in range(n):
		var cy := by + (float(r) + 0.5) * cell
		draw_string(font_mono, Vector2(bx - 23.0, cy + 4.0), str(int(cl[r])), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, GOLD_HI)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 7.0, cy - 3.0), Vector2(bx - 7.0, cy + 3.0), Vector2(bx - 3.0, cy)]), Color(GOLD, 0.8))
		draw_string(font_mono, Vector2(bx + board_px + 3.0, cy + 4.0), str(int(cr_[r])), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, GOLD_HI)
		draw_colored_polygon(PackedVector2Array([Vector2(bx + board_px + 7.0, cy - 3.0), Vector2(bx + board_px + 7.0, cy + 3.0), Vector2(bx + board_px + 3.0, cy)]), Color(GOLD, 0.8))
	var bad: Dictionary = E.conflicts(lv, board_values)
	var gap: float = maxf(1.2, cell * 0.045)
	for r in range(n):
		for c in range(n):
			var idx := r * n + c
			var crect := Rect2(bx + float(c) * cell + gap, by + float(r) * cell + gap, cell - gap * 2.0, cell - gap * 2.0)
			_draw_room_cell(crect, idx, bad.has(idx), n, lv)
			cell_hits.append({"rect": crect, "idx": idx})
	# Status line under the board.
	var sy := by + board_px + 40.0
	var mcolor := MUTED
	if message_kind == "warn":
		mcolor = RED_HI
	elif message_kind == "info":
		mcolor = MINT
	var shown := message
	if shown == "":
		shown = "TAP A WINDOW TO RAISE ITS HEIGHT."
	draw_string(font_mono, Vector2(12.0, sy), shown, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, 8, mcolor)
	if solved:
		var ov := Rect2(bx - 4.0, by + board_px * 0.24, board_px + 8.0, board_px * 0.52)
		draw_rect(ov, Color(20.0 / 255.0, 16.0 / 255.0, 25.0 / 255.0, 0.93), true)
		draw_rect(ov, GOLD_HI if run_rating == E.RATING_CLEAN else LINE, false, 2.0)
		var rcolor := GOLD if run_rating == E.RATING_CLEAN else (GOLD_HI if run_rating == E.RATING_STEADY else MINT)
		draw_string(font_display, Vector2(ov.position.x, ov.position.y + 30.0), run_rating, HORIZONTAL_ALIGNMENT_CENTER, ov.size.x, 20, rcolor)
		draw_string(font_mono, Vector2(ov.position.x, ov.position.y + 48.0), "%d TAPS  /  PAR %d" % [turns_used, par], HORIZONTAL_ALIGNMENT_CENTER, ov.size.x, 9, CREAM)
		var sub2 := "EVERY SIGHT LINE CLOSES AT PAR." if run_rating == E.RATING_CLEAN else "EVERY LINE CLOSES. TRY FOR PAR NEXT TIME."
		draw_string(font_body, Vector2(ov.position.x + 8.0, ov.position.y + 66.0), sub2, HORIZONTAL_ALIGNMENT_CENTER, ov.size.x - 16.0, 8, MUTED)
		if stored_rating != "" and stored_rating != run_rating:
			draw_string(font_mono, Vector2(ov.position.x, ov.position.y + 82.0), "BEST: " + stored_rating, HORIZONTAL_ALIGNMENT_CENTER, ov.size.x, 8, DIM)
	elif failed:
		var fov := Rect2(bx - 4.0, by + board_px * 0.29, board_px + 8.0, board_px * 0.42)
		draw_rect(fov, Color(28.0 / 255.0, 13.0 / 255.0, 18.0 / 255.0, 0.94), true)
		draw_rect(fov, RED_HI, false, 2.0)
		draw_string(font_display, Vector2(fov.position.x, fov.position.y + 30.0), "PEAL SPENT", HORIZONTAL_ALIGNMENT_CENTER, fov.size.x, 20, RED_HI)
		draw_string(font_mono, Vector2(fov.position.x, fov.position.y + 50.0), "NO TURNS LEFT BEFORE THE TOWER CLOSED.", HORIZONTAL_ALIGNMENT_CENTER, fov.size.x, 8, CREAM)
		draw_string(font_body, Vector2(fov.position.x + 8.0, fov.position.y + 68.0), "Lift the last tap or open a fresh flight.", HORIZONTAL_ALIGNMENT_CENTER, fov.size.x - 16.0, 8, MUTED)
	var card_y := by + board_px + 48.0
	var card_h := maxf(72.0, h - card_y - 54.0)
	var card := Rect2(12.0, card_y, w - 24.0, card_h)
	_panel(card, Color(PANEL, 0.94), LINE, 1.0)
	draw_string(font_mono, Vector2(card.position.x + 12.0, card.position.y + 16.0), "FLIGHT NOTE", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 8, MUTED)
	draw_string(font_bold, Vector2(card.position.x + 12.0, card.position.y + 32.0), str(lens.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 86.0, 12, MINT)
	var note_w := card.size.x - 84.0
	_draw_wrapped(str(lens.get("note", "")), Vector2(card.position.x + 12.0, card.position.y + 47.0), font_body, 8, Color(TEXT, 0.84), note_w, 11.0)
	var eside := minf(56.0, card_h - 14.0)
	var er := Rect2(card.position.x + card.size.x - eside - 10.0, card.position.y + 8.0, eside, eside)
	_draw_optic_emblem(lens, er, true)
	if card_h >= 172.0:
		var ly := card.position.y + card_h * 0.5 + 8.0
		draw_string(font_mono, Vector2(card.position.x + 12.0, ly), "HOW A FLIGHT WORKS", HORIZONTAL_ALIGNMENT_LEFT, 180.0, 8, MUTED)
		_draw_legend_chip(Vector2(card.position.x + 12.0, ly + 22.0), "empty", "OPEN WINDOW", 8)
		_draw_legend_chip(Vector2(card.position.x + 126.0, ly + 22.0), "given", "PRE-LIT", 8)
		_draw_legend_chip(Vector2(card.position.x + 216.0, ly + 22.0), "clue", "EDGE CLUE", 8)
		_draw_wrapped("Tap a window to cycle its height. Every row, column and edge clue must agree at once.", Vector2(card.position.x + 12.0, ly + 44.0), font_body, 8, Color(TEXT, 0.72), card.size.x - 24.0, 11.0)
	if card_h >= 112.0:
		draw_string(font_mono, Vector2(card.position.x + 12.0, card.position.y + card_h - 26.0), str(lens.get("lab", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 24.0, 7, DIM)
		draw_string(font_mono, Vector2(card.position.x + 12.0, card.position.y + card_h - 12.0), "EVERY ROW  /  EVERY COLUMN  /  EVERY SIGHT LINE", HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 24.0, 7, GOLD_HI)
	var bw := (w - 36.0) / 3.0
	var by2 := h - 42.0
	if solved:
		_button("next", Rect2(12.0, by2, bw, 32.0), "NEXT FLIGHT" if not is_daily else "TITLE", "primary", 9, true)
		_button("replay", Rect2(18.0 + bw, by2, bw, 32.0), "REPLAY", "secondary", 9, true)
		_button("pass_done", Rect2(24.0 + bw * 2.0, by2, bw, 32.0), "LEDGER" if not is_daily else "TITLE", "secondary", 9, true)
	else:
		_button("undo", Rect2(12.0, by2, bw, 32.0), "UNDO", "secondary", 9, true)
		_button("restart", Rect2(18.0 + bw, by2, bw, 32.0), "RESTART", "copper", 9, true)
		_button("manual_game" if not is_daily else "manual", Rect2(24.0 + bw * 2.0, by2, bw, 32.0), "HOW TO PLAY", "secondary", 8, true)


# ------------------------------------------------------------------ codex
func _draw_optic_emblem(l: Dictionary, r: Rect2, seen: bool) -> void:
	draw_rect(r, Color("1a1425") if seen else Color("17111f"), true)
	draw_rect(r, LINE if seen else Color(LINE, 0.45), false, 1.0)
	var cx := r.position.x + r.size.x * 0.5
	var cy := r.position.y + r.size.y * 0.5
	var rad := minf(r.size.x, r.size.y) * 0.34
	if not seen:
		draw_arc(Vector2(cx, cy), rad, 0.0, TAU, 28, Color(DIM, 0.5), 1.4, true)
		draw_line(Vector2(cx - rad * 0.5, cy + rad * 0.5), Vector2(cx + rad * 0.5, cy - rad * 0.5), Color(DIM, 0.45), 2.0, true)
		return
	var tag := str(l.get("tag", ""))
	# A small bell-tower motif shared by every note.
	var bw := rad * 0.78
	var bh := rad * 1.25
	draw_rect(Rect2(cx - bw * 0.5, cy - bh * 0.35, bw, bh), BRASS_DK, true)
	draw_rect(Rect2(cx - bw * 0.5, cy - bh * 0.35, bw, bh), GOLD, false, 1.2)
	for k in range(3):
		draw_rect(Rect2(cx - bw * 0.5 + float(k) * bw * 0.36, cy - bh * 0.52, bw * 0.28, bh * 0.18), BRASS, true)
	draw_circle(Vector2(cx, cy - bh * 0.05), bw * 0.18, Color("1a1425"))
	draw_circle(Vector2(cx, cy - bh * 0.05), bw * 0.10, GOLD_HI)
	if tag == "SIGHT" or tag == "FIRST":
		for k in range(4):
			var ang := float(k) * PI * 0.5
			var dv := Vector2(cos(ang), sin(ang))
			draw_line(Vector2(cx, cy) + dv * rad * 1.15, Vector2(cx, cy) + dv * rad * 1.55, Color(GOLD_HI, 0.85), 1.6, true)
	elif tag == "TURN":
		draw_arc(Vector2(cx, cy), rad * 1.28, -PI * 0.75, PI * 0.75, 22, Color(GOLD_HI, 0.9), 2.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(cx + rad * 1.15, cy - rad * 0.82), Vector2(cx + rad * 1.52, cy - rad * 0.62), Vector2(cx + rad * 1.10, cy - rad * 0.45)]), GOLD_HI)
	elif tag == "CROWN":
		draw_colored_polygon(PackedVector2Array([Vector2(cx - rad * 0.95, cy - rad * 1.0), Vector2(cx - rad * 0.55, cy - rad * 1.45), Vector2(cx, cy - rad * 1.12), Vector2(cx + rad * 0.55, cy - rad * 1.45), Vector2(cx + rad * 0.95, cy - rad * 1.0)]), GOLD_HI)
	elif tag == "EVENING":
		draw_circle(Vector2(cx + rad * 0.95, cy - rad * 0.95), rad * 0.42, Color("1a1425"))
		draw_circle(Vector2(cx + rad * 1.10, cy - rad * 1.05), rad * 0.40, GOLD_HI)
	elif tag == "BELL":
		draw_arc(Vector2(cx, cy), rad * 1.35, PI * 0.1, PI * 0.9, 20, Color(GOLD_HI, 0.75), 1.6, true)


func _draw_mini_card(l: Dictionary, r: Rect2, seen: bool) -> void:
	var fill := PANEL if seen else Color(PANEL, 0.55)
	var border := LINE if seen else Color(LINE, 0.5)
	draw_rect(r, fill, true)
	draw_rect(r, border, false, 1.0)
	var eside := minf(r.size.x - 18.0, r.size.y - 58.0)
	var er := Rect2(r.position.x + (r.size.x - eside) * 0.5, r.position.y + 7.0, eside, eside)
	_draw_optic_emblem(l, er, seen)
	var name_txt := str(l.get("name", ""))
	draw_string(font_bold, Vector2(r.position.x + 4.0, r.position.y + r.size.y - 27.0), name_txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8.0, 9, MINT if seen else DIM)
	draw_string(font_mono, Vector2(r.position.x + 4.0, r.position.y + r.size.y - 12.0), "IN THE NOTES" if seen else "NOT YET FILED", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8.0, 7, GOLD_HI if seen else DIM)


func _draw_codex(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_header(w, "BELFRY NOTES", "EIGHT TOWER NOTES  /  PAGE %d OF 2" % (codex_page + 1), 22)
	var gx := 14.0
	var gy := 78.0
	var gap := 10.0
	var cw := (w - gx * 2.0 - gap) * 0.5
	var chh := minf(170.0, (h - gy - 130.0) * 0.5 - gap * 0.5)
	for k in range(4):
		var si := codex_page * 4 + k
		if si >= lenses.size():
			continue
		var l: Dictionary = lenses[si]
		var lid := str(l.get("id", ""))
		var seen := bool(progress["seen"].get(lid, false))
		var rr := k / 2
		var cc := k % 2
		var r := Rect2(gx + float(cc) * (cw + gap), gy + float(rr) * (chh + gap), cw, chh)
		_draw_mini_card(l, r, seen)
		if seen:
			buttons["lens:%d" % si] = r
	var by := h - 104.0
	_button("codex_prev", Rect2(w * 0.5 - 110.0, by, 70.0, 30.0), "< PREV", "secondary", 9, true)
	_button("codex_next", Rect2(w * 0.5 + 40.0, by, 70.0, 30.0), "NEXT >", "secondary", 9, true)
	_button("to_title", Rect2(w * 0.5 - 80.0, by + 38.0, 160.0, 30.0), "TITLE", "secondary", 9, true)
	draw_string(font_mono, Vector2(0, by - 12.0), "CLOSE A FLIGHT TO FILE ITS NOTE IN THE BELFRY.", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)


func _draw_detail(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_small_back("detail_back", "< NOTES", 10.0, 12.0)
	draw_string(font_display, Vector2(102.0, 34.0), "BELFRY NOTE", HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 20, GOLD)
	draw_string(font_mono, Vector2(102.0, 50.0), "TOWER NOTE  /  %d OF 8" % (codex_detail + 1), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 8, MUTED)
	if codex_detail < 0 or codex_detail >= lenses.size():
		return
	var l: Dictionary = lenses[codex_detail]
	var seen := bool(progress["seen"].get(str(l.get("id", "")), false))
	var top := 72.0
	_panel(Rect2(12.0, top, w - 24.0, h - 160.0), Color(PANEL, 0.94), LINE, 1.0)
	var dside := minf(170.0, w - 110.0)
	var dr := Rect2((w - dside) * 0.5, top + 14.0, dside, dside)
	_draw_optic_emblem(l, dr, seen)
	var name_txt := str(l.get("name", ""))
	var name_size := 20 if name_txt.length() <= 18 else 17
	draw_string(font_display, Vector2(16.0, dr.position.y + dside + 28.0), name_txt, HORIZONTAL_ALIGNMENT_CENTER, w - 32.0, name_size, GOLD)
	draw_string(font_mono, Vector2(16.0, dr.position.y + dside + 45.0), str(l.get("lab", "")).to_upper() + "  /  " + ("IN THE NOTES" if seen else "NOT YET FILED"), HORIZONTAL_ALIGNMENT_CENTER, w - 32.0, 8, MINT if seen else DIM)
	var note := str(l.get("note", ""))
	var body := str(l.get("body", ""))
	var ny := dr.position.y + dside + 66.0
	var used := _draw_wrapped(note, Vector2(26.0, ny), font_body, 10, TEXT, w - 52.0, 14.0)
	_draw_wrapped(body, Vector2(26.0, ny + used + 10.0), font_body, 9, Color(TEXT, 0.82), w - 52.0, 13.0)
	draw_string(font_mono, Vector2(26.0, h - 108.0), "EVERY ROW. EVERY COLUMN. EVERY SIGHT LINE.", HORIZONTAL_ALIGNMENT_LEFT, w - 52.0, 8, GOLD_HI)
	draw_string(font_mono, Vector2(26.0, h - 92.0), "CLOSE A FLIGHT TO FILE A BELFRY NOTE.", HORIZONTAL_ALIGNMENT_LEFT, w - 52.0, 8, MUTED)
	var bw := minf(w - 72.0, 260.0)
	var bx := (w - bw) * 0.5
	_button("detail_back2", Rect2(bx, h - 68.0, bw, 36.0), "BACK TO NOTES", "primary", 11, true)


# ------------------------------------------------------------------ settings
func _draw_settings(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_header(w, "SETTINGS", "QUIET BY DESIGN", 22)
	var top := 84.0
	var pw := w - 32.0
	var x := 16.0
	_panel(Rect2(x, top, pw, 62.0), PANEL, LINE, 1.0)
	draw_string(font_bold, Vector2(x + 14.0, top + 26.0), "SOUND", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 12, TEXT)
	draw_string(font_body, Vector2(x + 14.0, top + 44.0), "Runtime tones for windows, bells and clean peals.", HORIZONTAL_ALIGNMENT_LEFT, pw - 110.0, 8, MUTED)
	_button("sound", Rect2(x + pw - 86.0, top + 16.0, 72.0, 28.0), "ON" if _sound_on() else "OFF", "primary" if _sound_on() else "secondary", 10, true)
	var top2 := top + 74.0
	_panel(Rect2(x, top2, pw, 62.0), PANEL, LINE, 1.0)
	draw_string(font_bold, Vector2(x + 14.0, top2 + 26.0), "ERASE PROGRESS", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 12, TEXT)
	draw_string(font_body, Vector2(x + 14.0, top2 + 44.0), "Two taps within three seconds. Gone for good.", HORIZONTAL_ALIGNMENT_LEFT, pw - 110.0, 8, MUTED)
	_button("erase", Rect2(x + pw - 86.0, top2 + 16.0, 72.0, 28.0), "CONFIRM" if reset_armed_t > 0.0 else "ERASE", "danger" if reset_armed_t > 0.0 else "secondary", 9, true)
	var top3 := top2 + 82.0
	_panel(Rect2(x, top3, pw, minf(170.0, h - top3 - 92.0)), PANEL, LINE, 1.0)
	var tx := x + 14.0
	var ty := top3 + 22.0
	draw_string(font_mono, Vector2(tx, ty), "LOCAL SAVE", HORIZONTAL_ALIGNMENT_LEFT, pw - 28.0, 9, MINT)
	ty += 15.0
	ty = ty + _draw_wrapped("Progress lives in one local file on this device. No account, no network, no analytics, no ads and no in-app purchases.", Vector2(tx, ty), font_body, 9, Color(TEXT, 0.85), pw - 28.0, 13.0) + 12.0
	draw_string(font_mono, Vector2(tx, ty), "FICTION", HORIZONTAL_ALIGNMENT_LEFT, pw - 28.0, 9, MINT)
	ty += 15.0
	_draw_wrapped("Every tower flight, window, note and rule here is original fiction. The Bell Tower is a puzzle, not advice about bell ringing, architecture or safety.", Vector2(tx, ty), font_body, 9, Color(TEXT, 0.85), pw - 28.0, 13.0)
	draw_string(font_mono, Vector2(0, h - 96.0), "COMPILE ERRORS: THE BELL TOWER  /  VERSION 1.0", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)
	var bw := minf(w - 80.0, 240.0)
	_button("back_settings", Rect2((w - bw) * 0.5, h - 68.0, bw, 38.0), "TITLE", "primary", 13, true)

