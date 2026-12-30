extends RefCounted
## Pure rules for Compile Errors: The Bell Tower.
## A board is an n x n tower of windows. Every row and column must contain
## each height 1..n exactly once. Four edge clues count how many towers are
## visible from that side, and pre-lit givens never turn.

const RATING_CLEAN := "CLEAR PEAL"
const RATING_STEADY := "STEADY PEAL"
const RATING_LATE := "LATE PEAL"


static func initial_grid(level: Dictionary) -> Array:
	var n: int = int(level.get("size", 4))
	var grid: Array = []
	grid.resize(n * n)
	for i in range(grid.size()):
		grid[i] = 0
	for g in level.get("givens", []):
		var p: Array = g
		grid[int(p[0]) * n + int(p[1])] = int(p[2])
	return grid


static func solution_grid(level: Dictionary) -> Array:
	var n: int = int(level.get("size", 4))
	var sol: Array = level.get("solution", [])
	var out: Array = []
	for r in range(n):
		for c in range(n):
			out.append(int(sol[r][c]))
	return out


static func is_given(level: Dictionary, idx: int) -> bool:
	var n: int = int(level.get("size", 4))
	var r: int = idx / n
	var c: int = idx % n
	for g in level.get("givens", []):
		var p: Array = g
		if int(p[0]) == r and int(p[1]) == c:
			return true
	return false


static func given_value(level: Dictionary, idx: int) -> int:
	var n: int = int(level.get("size", 4))
	var r: int = idx / n
	var c: int = idx % n
	for g in level.get("givens", []):
		var p: Array = g
		if int(p[0]) == r and int(p[1]) == c:
			return int(p[2])
	return 0


static func visibility(values: Array) -> int:
	var high := 0
	var seen := 0
	for v in values:
		var x: int = int(v)
		if x > high:
			high = x
			seen += 1
	return seen


static func is_latin(grid: Array, n: int) -> bool:
	if grid.size() != n * n:
		return false
	for r in range(n):
		var row_seen := {}
		for c in range(n):
			var v: int = int(grid[r * n + c])
			if v < 1 or v > n or row_seen.has(v):
				return false
			row_seen[v] = true
	for c in range(n):
		var col_seen := {}
		for r in range(n):
			var v2: int = int(grid[r * n + c])
			if v2 < 1 or v2 > n or col_seen.has(v2):
				return false
			col_seen[v2] = true
	return true


static func matches_clues(level: Dictionary, grid: Array) -> bool:
	var n: int = int(level.get("size", 4))
	var clues: Dictionary = level.get("clues", {})
	var left: Array = clues.get("left", [])
	var right: Array = clues.get("right", [])
	var top: Array = clues.get("top", [])
	var bottom: Array = clues.get("bottom", [])
	for r in range(n):
		var row: Array = []
		for c in range(n):
			row.append(int(grid[r * n + c]))
		if visibility(row) != int(left[r]):
			return false
		var rev := row.duplicate()
		rev.reverse()
		if visibility(rev) != int(right[r]):
			return false
	for c in range(n):
		var col: Array = []
		for r in range(n):
			col.append(int(grid[r * n + c]))
		if visibility(col) != int(top[c]):
			return false
		var rev_col := col.duplicate()
		rev_col.reverse()
		if visibility(rev_col) != int(bottom[c]):
			return false
	return true


static func is_solved(level: Dictionary, grid: Array) -> bool:
	var n: int = int(level.get("size", 4))
	if grid.size() != n * n:
		return false
	for v in grid:
		if int(v) <= 0:
			return false
	if not is_latin(grid, n):
		return false
	return matches_clues(level, grid)


static func conflicts(level: Dictionary, grid: Array) -> Dictionary:
	var n: int = int(level.get("size", 4))
	var bad := {}
	for r in range(n):
		for c1 in range(n):
			var a: int = int(grid[r * n + c1])
			if a <= 0:
				continue
			for c2 in range(c1 + 1, n):
				if int(grid[r * n + c2]) == a:
					bad[r * n + c1] = true
					bad[r * n + c2] = true
	for c in range(n):
		for r1 in range(n):
			var b: int = int(grid[r1 * n + c])
			if b <= 0:
				continue
			for r2 in range(r1 + 1, n):
				if int(grid[r2 * n + c]) == b:
					bad[r1 * n + c] = true
					bad[r2 * n + c] = true
	return bad


static func filled_count(grid: Array) -> int:
	var k := 0
	for v in grid:
		if int(v) > 0:
			k += 1
	return k


static func rating_for(turns: int, par: int) -> String:
	if turns <= par:
		return RATING_CLEAN
	if turns <= par + 4:
		return RATING_STEADY
	return RATING_LATE


static func rating_rank(r: String) -> int:
	if r == RATING_CLEAN:
		return 3
	if r == RATING_STEADY:
		return 2
	if r == RATING_LATE:
		return 1
	return 0


static func first_unsolved(levels: Array, solved: Dictionary) -> int:
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return 0


static func first_unsolved_in_chapter(levels: Array, solved: Dictionary, chapter: int) -> int:
	var first_in_ch := -1
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if int(lv.get("chapter", -1)) != chapter:
			continue
		if first_in_ch < 0:
			first_in_ch = i
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return first_in_ch if first_in_ch >= 0 else 0


static func count_solved(levels: Array, solved: Dictionary) -> int:
	var n := 0
	for lv in levels:
		if bool(solved.get(str(int((lv as Dictionary).get("id", -1))), false)):
			n += 1
	return n


static func level_by_id(levels: Array, id: int) -> int:
	for i in range(levels.size()):
		if int((levels[i] as Dictionary).get("id", -1)) == id:
			return i
	return -1