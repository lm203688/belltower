extends SceneTree
## Rules, content and invariant tests for Compile Errors: The Bell Tower.
## Run: godot --headless --path . --script tests/test_rules.gd

const E = preload("res://scripts/engine.gd")
const DATA_PATH := "res://data/levels.json"

var checks := 0
var fails := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 50:
			printerr("FAIL ", label)


func _finish() -> void:
	if fails == 0:
		print("RULES PASS %d checks, 0 fails" % checks)
		quit(0)
	else:
		printerr("RULES FAIL %d checks, %d fails" % [checks, fails])
		quit(1)


func _check_level(lv: Dictionary, label: String) -> void:
	var n: int = int(lv.get("size", 0))
	var par: int = int(lv.get("par", -1))
	var budget: int = int(lv.get("budget", -1))
	var sol: Array = E.solution_grid(lv)
	check(n >= 4 and n <= 6, label + " size 4..6")
	check(par >= 1, label + " par positive")
	check(budget == par + 2 * n, label + " budget par + 2n")
	var init: Array = E.initial_grid(lv)
	check(init.size() == n * n and sol.size() == n * n, label + " grid size")
	check(E.is_latin(sol, n), label + " solution is latin")
	check(E.matches_clues(lv, sol), label + " solution matches clues")
	check(E.is_solved(lv, sol), label + " solution solved")
	check(not E.is_solved(lv, init), label + " opening grid unsolved")
	check(E.filled_count(init) == (lv.get("givens", []) as Array).size(), label + " initial filled equals givens")
	var demand := 0
	for i in range(n * n):
		if E.is_given(lv, i):
			check(int(init[i]) == E.given_value(lv, i), label + " given value at %d" % i)
		else:
			check(int(init[i]) == 0, label + " empty at %d" % i)
			demand += int(sol[i])
	check(demand == par, label + " par equals sum of empty heights")
	var clues: Dictionary = lv.get("clues", {})
	for side in ["top", "right", "bottom", "left"]:
		check((clues.get(side, []) as Array).size() == n, label + " clues " + side)
	# Rating thresholds.
	check(E.rating_for(par, par) == E.RATING_CLEAN, label + " rating clean")
	check(E.rating_for(par + 4, par) == E.RATING_STEADY, label + " rating steady +4")
	check(E.rating_for(par + 5, par) == E.RATING_LATE, label + " rating late +5")


func _initialize() -> void:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		check(false, "levels.json exists")
		_finish()
		return
	var data = JSON.parse_string(f.get_as_text())
	check(typeof(data) == TYPE_DICTIONARY, "data is dictionary")
	if typeof(data) != TYPE_DICTIONARY:
		_finish()
		return
	# Visibility and Latin helpers.
	check(E.visibility([2, 1, 4, 3]) == 2, "visibility four")
	check(E.visibility([4, 1, 2, 3]) == 1, "visibility tallest first")
	check(E.visibility([1, 2, 3, 4]) == 4, "visibility climbing")
	check(E.visibility([]) == 0, "visibility empty")
	check(E.is_latin([1, 2, 1, 2], 2) == false, "is_latin rejects duplicate columns")
	check(E.is_latin([1, 2, 2, 1, 1], 2) == false, "is_latin rejects wrong length")
	var toy := {"size": 2, "clues": {"top": [2, 1], "right": [1, 2], "bottom": [1, 2], "left": [2, 1]}, "givens": [[0, 0, 1]], "solution": [[1, 2], [2, 1]]}
	var toy_sol: Array = E.solution_grid(toy)
	check(toy_sol == [1, 2, 2, 1], "solution_grid flattens rows")
	check(E.is_solved(toy, toy_sol), "toy solved")
	check(E.is_given(toy, 0) and not E.is_given(toy, 1), "toy given lookup")
	var bad := toy_sol.duplicate()
	bad[1] = 1
	var conf: Dictionary = E.conflicts(toy, bad)
	check(conf.has(0) and conf.has(1), "conflicts report row duplicate")
	check(not E.is_solved(toy, bad), "duplicate row rejected")
	check(E.matches_clues(toy, [2, 1, 1, 2]) == false, "wrong clues rejected")
	# Data shape.
	var levels: Array = data.get("levels", [])
	var daily: Array = data.get("daily", [])
	var lenses: Array = data.get("lenses", [])
	var chapters: Array = data.get("chapters", [])
	check(levels.size() == 90, "90 campaign flights")
	check(daily.size() == 365, "365 daily flights")
	check(lenses.size() == 8, "8 belfry notes")
	check(chapters.size() == 6, "6 chapters")
	var lens_ids := {}
	for l in lenses:
		lens_ids[str((l as Dictionary).get("id", ""))] = true
	for ch in range(6):
		var cnt := 0
		for lv in levels:
			if int((lv as Dictionary).get("chapter", -1)) == ch:
				cnt += 1
		check(cnt == 15, "chapter %d has 15 flights" % ch)
	var keys := {}
	for i in range(levels.size()):
		_check_level(levels[i], "L%d" % i)
		check(int((levels[i] as Dictionary).get("id", -1)) == i, "L%d id sequential" % i)
		check(lens_ids.has(str((levels[i] as Dictionary).get("lens", ""))), "L%d note exists" % i)
	for lv in daily:
		var key := str((lv as Dictionary).get("key", ""))
		check(not keys.has(key), "daily key unique " + key)
		keys[key] = true
		_check_level(lv, "D" + key)
		check(lens_ids.has(str((lv as Dictionary).get("lens", "first"))), "D" + key + " note exists")
	check(keys.size() == 365 and keys.has("01-01") and keys.has("12-31"), "daily keys cover leap-free year")
	# Helpers.
	var solved_map := {"0": true, "1": true, "15": true}
	check(E.count_solved(levels, solved_map) == 3, "count solved")
	check(E.first_unsolved(levels, solved_map) == 2, "first unsolved")
	check(E.first_unsolved_in_chapter(levels, solved_map, 1) == 16, "first unsolved in chapter II")
	check(E.level_by_id(levels, 44) == 44 and E.level_by_id(levels, 999) == -1, "level_by_id")
	check(E.rating_rank(E.RATING_CLEAN) > E.rating_rank(E.RATING_STEADY), "rank clean > steady")
	check(E.rating_rank(E.RATING_STEADY) > E.rating_rank(E.RATING_LATE), "rank steady > late")
	check(E.rating_rank("") == 0, "rank empty")
	_finish()