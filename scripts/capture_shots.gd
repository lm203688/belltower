extends SceneTree
## Deterministic screenshot and pointer-hit driver for Compile Errors: The Bell Tower.
## Run: BT_SHOT_DIR=shots godot --path . --resolution 360x640 --script scripts/capture_shots.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""
var pointer_ok := false


func _initialize() -> void:
	out_dir = OS.get_environment("BT_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("BT_SHOT_TAG")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(file_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", file_name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _reset_progress(sound_on: bool = false) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound_on}, "current": 0}
	main._normalize_progress()


func _hit_idx(idx: int) -> void:
	for h in main.cell_hits:
		if int(h["idx"]) == idx:
			main._pointer_down((h["rect"] as Rect2).get_center())
			return


func _apply_partial_cells(limit: int) -> void:
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	var sol: Array = E.solution_grid(lv)
	var done := 0
	for i in range(n * n):
		if main.solved or done >= limit:
			break
		if E.is_given(lv, i):
			continue
		var target: int = int(sol[i])
		var cur: int = int(main.board_values[i])
		var taps: int = (target - cur + n + 1) % (n + 1)
		for k in range(taps):
			if main.solved:
				break
			_hit_idx(i)
		done += 1


func _solve_pointer() -> void:
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	var sol: Array = E.solution_grid(lv)
	for i in range(n * n):
		if main.solved:
			break
		if E.is_given(lv, i):
			continue
		var cur: int = int(main.board_values[i])
		var target: int = int(sol[i])
		var taps: int = (target - cur + n + 1) % (n + 1)
		for k in range(taps):
			if main.solved:
				break
			_hit_idx(i)
			await _frames(1)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2026-12-30"
	_reset_progress(false)
	main._go_title()
	main.clock_t = 0.85
	await _frames(2)
	await _shot("01_title.png")

	# Flight 1 fresh (4x4 with four givens).
	main._start_level(0, true)
	await _frames(3)
	await _shot("02_flight_01_fresh.png")

	# Flight 5 midway: some windows set, others open.
	main._start_level(4, true)
	await _frames(3)
	_apply_partial_cells(5)
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("03_flight_05_mid.png")

	# Finish flight 5 through pointer taps.
	await _solve_pointer()
	var solved_ptr: bool = bool(main.solved) and str(main.stored_rating) == E.RATING_CLEAN
	main.tap_pulse_t = 0.0
	await _shot("04_flight_05_solved.png")

	# Pointer sanity on flight 2: raise one window, then UNDO restores opening board.
	main._start_level(1, true)
	await _frames(3)
	var lv1: Dictionary = main.level
	var open_sig := str(E.initial_grid(lv1))
	var edit_idx := -1
	for i in range(int(lv1.get("size", 4)) * int(lv1.get("size", 4))):
		if not E.is_given(lv1, i):
			edit_idx = i
			break
	_hit_idx(edit_idx)
	var turn_ok: bool = main.turns_used == 1
	main._pointer_down((main.buttons["undo"] as Rect2).get_center())
	var undo_ok: bool = main.turns_used == 0 and str(main.board_values) == open_sig
	print("POINTER ", tag, " solve=", solved_ptr, " turn=", turn_ok, " undo=", undo_ok)
	pointer_ok = solved_ptr and turn_ok and undo_ok

	# Chapter II opener, flight 17 (4x4 with two givens), partially set.
	main._start_level(16, true)
	await _frames(3)
	_apply_partial_cells(4)
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("05_flight_17_chapter2.png")

	# Chapter III opener, flight 32 (5x5 with four givens), partially set.
	main._start_level(31, true)
	await _frames(3)
	_apply_partial_cells(5)
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("06_flight_32_chapter3.png")

	# Final flight 90 fresh (6x6 with three givens).
	main._start_level(89, true)
	await _frames(3)
	await _shot("07_flight_90_final.png")

	# Ledger with believable progress in chapter III.
	_reset_progress(false)
	for i in [0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11]:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = E.RATING_CLEAN if i % 3 != 1 else E.RATING_STEADY
	for i in [15, 16, 18, 19, 20, 22, 24, 25, 27, 28]:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = E.RATING_CLEAN if i % 4 != 2 else E.RATING_STEADY
	for i in [30, 31, 32, 34, 35, 37]:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = E.RATING_CLEAN if i != 32 else E.RATING_LATE
	main._go_ledger(2)
	await _frames(3)
	await _shot("08_ledger_chapter3.png")

	# Notes page 1: first six note fields, turn unlocked, evening not yet.
	_reset_progress(false)
	for lid in ["first", "sight", "high", "low", "turn", "bell", "crown"]:
		main.progress["seen"][lid] = true
	main._go_codex(0)
	await _frames(3)
	await _shot("09_notes_p1.png")

	# Notes page 2: evening ring still locked.
	main._go_codex(1)
	await _frames(3)
	await _shot("10_notes_p2.png")

	# Note file: THE QUIET BELFRY.
	main._go_detail(5)
	await _frames(3)
	await _shot("11_note_bell.png")

	# Manual.
	main._go_manual("title")
	await _frames(3)
	await _shot("12_manual.png")

	# Daily peal for 30 Dec 2026, partially set.
	main._go_title()
	main._start_daily()
	await _frames(2)
	_apply_partial_cells(4)
	main.tap_pulse_t = 0.0
	await _frames(3)
	await _shot("13_daily.png")

	# Settings.
	main.progress["settings"]["sound"] = true
	main._go_settings()
	await _frames(3)
	await _shot("14_settings.png")

	# Clean demo save.
	_reset_progress(true)
	main._write_save()
	await _frames(1)
	print("CAPTURE DONE ", tag, " pointer_ok=", pointer_ok)
	quit(0 if pointer_ok else 2)