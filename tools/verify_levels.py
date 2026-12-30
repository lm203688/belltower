"""Independent verifier for The Bell Tower data.

Reads data/levels.json without importing the generator and re-checks:
- 90 campaign flights, 365 daily boards, full 2026 date keys
- every board solution is a Latin square and matches all four clue sides
- givens are respected, par and budget agree with the stored solution
- exhaustive search counts exactly one solution for every board
- all eight notes and six chapters are structurally reachable
"""
import datetime
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data" / "levels.json"


def seen_from_side(values):
    best = 0
    total = 0
    for value in values:
        if value > best:
            best = value
            total += 1
    return total


def is_permutation(values, n):
    return sorted(values) == list(range(1, n + 1))


def clues_match(board):
    n = board["size"]
    g = board["solution"]
    clues = board["clues"]
    tops = [seen_from_side([g[r][c] for r in range(n)]) for c in range(n)]
    bottoms = [seen_from_side([g[r][c] for r in range(n - 1, -1, -1)]) for c in range(n)]
    lefts = [seen_from_side(g[r]) for r in range(n)]
    rights = [seen_from_side(list(reversed(g[r]))) for r in range(n)]
    return clues["top"] == tops and clues["bottom"] == bottoms and clues["left"] == lefts and clues["right"] == rights


def exact_solution_count(board):
    n = board["size"]
    clues = board["clues"]
    fixed = {(r, c): v for r, c, v in board["givens"]}
    cells = [(r, c) for r in range(n) for c in range(n)]

    def candidates(r, c, rows, cols):
        vals = []
        for v in range(1, n + 1):
            if v in rows[r] or v in cols[c]:
                continue
            if (r, c) in fixed and fixed[(r, c)] != v:
                continue
            vals.append(v)
        return vals

    def feasible(rows, cols, filled):
        # Any completed row or column must match both edge clues.
        for r in range(n):
            if all((r, c) in filled for c in range(n)):
                line = [filled[(r, c)] for c in range(n)]
                if seen_from_side(line) != clues["left"][r] or seen_from_side(list(reversed(line))) != clues["right"][r]:
                    return False
        for c in range(n):
            if all((r, c) in filled for r in range(n)):
                line = [filled[(r, c)] for r in range(n)]
                if seen_from_side(line) != clues["top"][c] or seen_from_side(list(reversed(line))) != clues["bottom"][c]:
                    return False
        return True

    rows = [set() for _ in range(n)]
    cols = [set() for _ in range(n)]
    filled = {}
    count = 0

    def place(r, c):
        for v in range(1, n + 1):
            if v in rows[r] or v in cols[c]:
                continue
            if (r, c) in fixed and fixed[(r, c)] != v:
                continue
            # A completed prefix on a line can prune a clue that is already exceeded.
            if c < n - 1 and all((r, cc) in filled for cc in range(c)):
                prefix = [filled[(r, cc)] for cc in range(c)] + [v]
                if seen_from_side(prefix) > clues["left"][r]:
                    continue
            if r < n - 1 and all((rr, c) in filled for rr in range(r)):
                prefix = [filled[(rr, c)] for rr in range(r)] + [v]
                if seen_from_side(prefix) > clues["top"][c]:
                    continue
            rows[r].add(v)
            cols[c].add(v)
            filled[(r, c)] = v
            if not feasible(rows, cols, filled):
                pass
            elif len(filled) == n * n:
                yield True
            else:
                # Most constrained unfilled cell.
                best = None
                best_opts = None
                for rr in range(n):
                    for cc in range(n):
                        if (rr, cc) in filled:
                            continue
                        opts = candidates(rr, cc, rows, cols)
                        if not opts:
                            best_opts = []
                            best = (rr, cc)
                            break
                        if best_opts is None or len(opts) < len(best_opts):
                            best = (rr, cc)
                            best_opts = opts
                    if best_opts == []:
                        break
                if best_opts:
                    yield from place(best[0], best[1])
            del filled[(r, c)]
            rows[r].remove(v)
            cols[c].remove(v)

    return sum(1 for _ in place(0, 0))


def check_board(board, label, is_daily=False):
    n = board["size"]
    assert n in (4, 5, 6), f"{label}: bad size"
    sol = board["solution"]
    assert len(sol) == n and all(len(row) == n for row in sol), f"{label}: shape"
    for row in sol:
        assert is_permutation(row, n), f"{label}: row not Latin"
    for c in range(n):
        assert is_permutation([sol[r][c] for r in range(n)], n), f"{label}: column not Latin"
    assert clues_match(board), f"{label}: clues do not match solution"
    for side in ("top", "right", "bottom", "left"):
        assert len(board["clues"][side]) == n, f"{label}: clue side length"
        assert all(1 <= x <= n for x in board["clues"][side]), f"{label}: clue range"
    fixed = {}
    for r, c, v in board["givens"]:
        assert 0 <= r < n and 0 <= c < n, f"{label}: given coordinate"
        assert sol[r][c] == v, f"{label}: given disagrees with solution"
        assert (r, c) not in fixed, f"{label}: duplicate given"
        fixed[(r, c)] = v
    assert board["par"] == sum(sol[r][c] for r in range(n) for c in range(n) if (r, c) not in fixed), f"{label}: par"
    assert board["budget"] == board["par"] + 2 * n, f"{label}: budget"
    count = exact_solution_count(board)
    assert count == 1, f"{label}: solution count {count}"


def main():
    data = json.loads(DATA.read_text(encoding="utf-8"))
    levels = data["levels"]
    daily = data["daily"]
    notes = data["lenses"]
    chapters = data["chapters"]
    assert len(levels) == 90, "campaign count"
    assert len(chapters) == 6, "chapter count"
    assert len(notes) == 8, "note count"
    assert len(daily) == 365, "daily count"
    for lv in levels:
        check_board(lv, f"level {lv.get('id')}")
    dates = []
    for d in daily:
        check_board(d, f"daily {d.get('key')}", True)
        dates.append(d["key"])
    expected = []
    day = datetime.date(2026, 1, 1)
    while day.year == 2026:
        expected.append(day.strftime("%m-%d"))
        day += datetime.timedelta(days=1)
    assert dates == expected, "daily date keys mismatch"
    seen_notes = set(lv["lens"] for lv in levels)
    all_notes = set(n["id"] for n in notes)
    assert seen_notes == all_notes, f"note reachability: {all_notes - seen_notes}"
    for ch in chapters:
        assert sum(1 for lv in levels if lv["chapter"] == ch["id"]) == ch["count"] == 15, "chapter count"
    print(f"VERIFY PASS: 90 levels + 365 daily, unique by independent exhaustive search; {len(notes)} notes, {len(chapters)} chapters")


if __name__ == "__main__":
    main()