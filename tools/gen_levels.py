"""Generate all campaign flights and daily boards for The Bell Tower.

Every board is an n x n Latin square of tower heights 1..n with visibility
clues on all four sides and a few pre-lit windows. A board is accepted only
when an exhaustive backtracking solver finds exactly one completion.
"""
import datetime
import json
import random
import time
from pathlib import Path

SEED = 20261230
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "levels.json"

CHAPTER_DEFS = [
    (0, "THE LOWER BELFRY", "A short row. A clear sight line.", "first", 15, 4, 4),
    (1, "THE CLOCK STAIR", "Four lines. A pair of lit panes.", "sight", 15, 4, 2),
    (2, "THE ROPE ROOM", "Five lines. Read from both sides.", "high", 15, 5, 4),
    (3, "THE BELL LOFT", "Five and six. A longer climb.", "low", 15, 5, 2),
    (4, "THE HIGH GALLERY", "Six lines. Every sight counts.", "bell", 15, 6, 6),
    (5, "THE CROWN SPIRE", "The last stair before the peal.", "crown", 15, 6, 3),
]

NOTES = [
    {
        "id": "first", "name": "THE FIRST WINDOW", "tag": "FIRST",
        "lab": "BELFRY NOTE 01",
        "note": "Read each row from its lowest window outward.",
        "body": "A tower line always holds the heights 1 to N once each. Start with the first window you can see from the edge. If the clue says one, that edge window must be the tallest tower on the line.",
    },
    {
        "id": "sight", "name": "THE SIGHT LINE", "tag": "SIGHT",
        "lab": "BELFRY NOTE 02",
        "note": "A clue counts towers taller than every tower before them.",
        "body": "Sight is not a sum. A tower is visible only when it rises above every tower already passed from that side. The tallest tower of a line always blocks every window behind it from that direction.",
    },
    {
        "id": "high", "name": "THE HIGH WINDOW", "tag": "HIGH",
        "lab": "BELFRY NOTE 03",
        "note": "Tall towers are seen from many sides; low windows hide.",
        "body": "If a clue is one, the edge window is the tallest tower of that line. If a clue equals the board size, the line climbs one step at a time. Most rooms are read by fixing the highest window first.",
    },
    {
        "id": "low", "name": "THE LOW DOOR", "tag": "LOW",
        "lab": "BELFRY NOTE 04",
        "note": "Every row and every column keeps each height once.",
        "body": "When a height already appears in a row, remove it from every other window in that row. The same holds for columns. Pre-lit panes are fixed and never turn.",
    },
    {
        "id": "turn", "name": "THE TURN OF ROPE", "tag": "TURN",
        "lab": "BELFRY NOTE 05",
        "note": "Tap a window to raise its height one step; after the top it clears.",
        "body": "Each tap climbs one number. A window reads empty, then 1, 2, and so on up to the board size, then returns to empty. A complete tower line agrees with all four edges at once.",
    },
    {
        "id": "bell", "name": "THE QUIET BELFRY", "tag": "BELL",
        "lab": "BELFRY NOTE 06",
        "note": "Two lines may share a clue and still differ inside.",
        "body": "A clue is evidence, not a shape. Do not copy a line only because its clue matches another. Check which heights are still unused in its column before placing a window.",
    },
    {
        "id": "evening", "name": "THE EVENING RING", "tag": "EVENING",
        "lab": "BELFRY NOTE 07",
        "note": "A clean peal uses only the taps that set the answer.",
        "body": "Every empty window costs its final height in taps if no mistake is made. Extra spins cost turns. Clear a flight at par for a CLEAR PEAL, or within four extra taps for a STEADY PEAL.",
    },
    {
        "id": "crown", "name": "THE CROWN PEAL", "tag": "CROWN",
        "lab": "BELFRY NOTE 08",
        "note": "The last rooms close every sight line at once.",
        "body": "Six by six windows leave little room for guessing. Fix the tallest towers from the edges, check the row clues, then let the remaining heights fall into the columns. The crown closes the peal.",
    },
]


def visibility(arr):
    high = 0
    seen = 0
    for v in arr:
        if v > high:
            high = v
            seen += 1
    return seen


def clues_for(grid):
    n = len(grid)
    top = [visibility([grid[r][c] for r in range(n)]) for c in range(n)]
    bottom = [visibility([grid[r][c] for r in range(n - 1, -1, -1)]) for c in range(n)]
    left = [visibility(grid[r]) for r in range(n)]
    right = [visibility(grid[r][::-1]) for r in range(n)]
    return {"top": top, "right": right, "bottom": bottom, "left": left}


def random_latin(n, rng):
    rows = list(range(n))
    rng.shuffle(rows)
    cols = list(range(n))
    rng.shuffle(cols)
    syms = list(range(1, n + 1))
    rng.shuffle(syms)
    grid = [[syms[(rows[r] + cols[c]) % n] for c in range(n)] for r in range(n)]
    if rng.random() < 0.5:
        grid = [list(row) for row in zip(*grid)]
    return grid


def count_solutions(n, clues, givens, cap=2):
    top, right, bottom, left = clues["top"], clues["right"], clues["bottom"], clues["left"]
    fixed = {r * n + c: v for r, c, v in givens}
    grid = [0] * (n * n)
    row_mask = [0] * n
    col_mask = [0] * n

    def dfs(pos):
        if pos == n * n:
            rows_ok = all(
                visibility(grid[r * n:(r + 1) * n]) == left[r]
                and visibility(grid[r * n:(r + 1) * n][::-1]) == right[r]
                for r in range(n)
            )
            if not rows_ok:
                return 0
            cols_ok = all(
                visibility([grid[r * n + c] for r in range(n)]) == top[c]
                and visibility([grid[r * n + c] for r in range(n - 1, -1, -1)]) == bottom[c]
                for c in range(n)
            )
            return 1 if cols_ok else 0
        r, c = divmod(pos, n)
        values = [fixed[pos]] if pos in fixed else range(1, n + 1)
        found = 0
        for v in values:
            bit = 1 << (v - 1)
            if row_mask[r] & bit or col_mask[c] & bit:
                continue
            grid[pos] = v
            row_mask[r] |= bit
            col_mask[c] |= bit
            ok = True
            if c == n - 1:
                row = grid[r * n:(r + 1) * n]
                if visibility(row) != left[r] or visibility(row[::-1]) != right[r]:
                    ok = False
            else:
                if visibility(grid[r * n:pos + 1]) > left[r]:
                    ok = False
            if ok:
                if r == n - 1:
                    col = [grid[rr * n + c] for rr in range(n)]
                    if visibility(col) != top[c] or visibility(col[::-1]) != bottom[c]:
                        ok = False
                else:
                    if visibility([grid[rr * n + c] for rr in range(r + 1)]) > top[c]:
                        ok = False
            if ok:
                found += dfs(pos + 1)
                if found >= cap:
                    grid[pos] = 0
                    row_mask[r] &= ~bit
                    col_mask[c] &= ~bit
                    return found
            grid[pos] = 0
            row_mask[r] &= ~bit
            col_mask[c] &= ~bit
        return found

    return dfs(0)


def make_board(rng, n, given_count, seen):
    while True:
        grid = random_latin(n, rng)
        clues = clues_for(grid)
        cells = [(r, c) for r in range(n) for c in range(n)]
        rng.shuffle(cells)
        givens = sorted([[r, c, grid[r][c]] for r, c in cells[:given_count]])
        signature = (
            n,
            tuple(clues["top"]), tuple(clues["right"]), tuple(clues["bottom"]), tuple(clues["left"]),
            tuple(tuple(g) for g in givens),
        )
        if signature in seen:
            continue
        if count_solutions(n, clues, givens, 2) == 1:
            seen.add(signature)
            fixed = {(r, c) for r, c, _ in givens}
            par = sum(grid[r][c] for r in range(n) for c in range(n) if (r, c) not in fixed)
            return {
                "size": n,
                "clues": clues,
                "givens": givens,
                "solution": grid,
                "par": par,
                "budget": par + 2 * n,
            }


def build():
    rng = random.Random(SEED)
    seen = set()
    levels = []
    for ch, name, subtitle, lens_id, count, n, given_count in CHAPTER_DEFS:
        for slot in range(1, count + 1):
            b = make_board(rng, n, given_count, seen)
            lid = ch * 15 + slot - 1
            lens = lens_id
            if ch == 0 and slot == 7:
                lens = "turn"
            elif ch == 0 and slot == 14:
                lens = "evening"
            b.update({"id": lid, "chapter": ch, "slot": slot, "lens": lens})
            levels.append(b)
        print("chapter", ch + 1, "done", flush=True)

    daily = []
    d = datetime.date(2026, 1, 1)
    while d.year == 2026:
        idx = (d.timetuple().tm_yday - 1) % 3
        n, given_count = [(4, 3), (5, 4), (6, 5)][idx]
        b = make_board(rng, n, given_count, seen)
        b["key"] = d.strftime("%m-%d")
        b["date"] = d.strftime("%Y-%m-%d")
        daily.append(b)
        d += datetime.timedelta(days=1)
    print("daily done", len(daily), flush=True)

    chapters = []
    for ch, name, subtitle, lens_id, count, n, given_count in CHAPTER_DEFS:
        chapters.append({"id": ch, "name": name, "subtitle": subtitle, "lens": lens_id, "count": count})

    data = {
        "meta": {
            "seed": SEED,
            "campaign": len(levels),
            "daily": len(daily),
            "uniqueness": "exhaustive backtracking count == 1",
            "title": "Compile Errors: The Bell Tower",
        },
        "lenses": NOTES,
        "chapters": chapters,
        "levels": levels,
        "daily": daily,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8", newline="\n")
    print("WROTE", OUT, OUT.stat().st_size)
    dist = {}
    for lv in levels:
        dist[lv["size"]] = dist.get(lv["size"], 0) + 1
    print("sizes", dist)
    print("par range", min(l["par"] for l in levels), max(l["par"] for l in levels))


if __name__ == "__main__":
    t = time.time()
    build()
    print("seconds", round(time.time() - t, 2))