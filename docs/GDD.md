# Compile Errors: The Bell Tower - Game Design Document

## 1. Position

Book 08 of Compile Errors: Volume II. A calm, deterministic tower-visibility logic puzzle (Skyscraper family) for iPhone and iPad. Premium at USD 3.99, English only, fully offline, no ads, no in-app purchases, no accounts. Supply excludes China mainland.

## 2. Core rules

- Board: N x N tower windows, N in {4, 5, 6}.
- Each window holds a height in 0..N; 0 is blank.
- Every completed row and column is a permutation of 1..N.
- Four edge clue arrays (top, right, bottom, left) give the number of visible towers looking inward from that side. A tower hides every shorter tower behind it.
- Some cells are pre-lit givens and cannot be changed.
- Tap an open window to cycle (value + 1) mod (N + 1): 1, 2, ..., N, blank.
- Each tap costs one turn.
- Solved when no blanks remain, every row and column is a valid permutation, and all four edge clue arrays match.

## 3. Par, budget and ratings

- Par is the sum of the final heights of all empty cells: the exact tap count needed when no window is overshot.
- Budget is par + 2N.
- CLEAR PEAL: turns <= par.
- STEADY PEAL: turns <= par + 4.
- LATE PEAL: turns <= budget.
- Budget exhaustion before solving sets a PEAL SPENT overlay. UNDO restores the previous board and turn count; RESTART resets every open window to blank and turns to zero.

## 4. Content structure

Six chapters, 15 flights each, 90 total:

| Chapter | Name | Size | Givens | Note filed at opener |
| --- | --- | --- | --- | --- |
| I | The Lower Belfry | 4x4 | 4 | The First Window |
| II | The Clock Stair | 4x4 | 2 | The Sight Line |
| III | The Rope Room | 5x5 | 4 | The High Window |
| IV | The Bell Loft | 5x5 | 2 | The Low Door |
| V | The High Gallery | 6x6 | 6 | The Quiet Belfry |
| VI | The Crown Spire | 6x6 | 3 | The Crown Peal |

Flights 7 and 14 in Chapter I additionally file The Turn of Rope and The Evening Ring. All eight belfry notes are reachable inside the campaign.

## 5. Daily peal

- 365 keys MM-DD covering the full non-leap calendar year.
- Sizes and givens rotate deterministically: (4x4, 3 givens), (5x5, 4 givens), (6x6, 5 givens).
- Generated from seed 20261230 and de-duplicated against all campaign boards.
- Stored result keyed by full local date YYYY-MM-DD. No streak and no timer.

## 6. Generation and verification

- Generator constructs a random Latin square by row/column/symbol permutations with optional transpose, derives edge clues, picks givens from the solution, and accepts only boards with exactly one solution under backtracking capped at two solutions.
- Independent verifier re-checks Latin validity, clues, givens, par/budget, date coverage, note reachability and unique solution using an independent MRV exhaustive search.
- Verified result: 90 campaign + 365 daily unique, par range 27..121.

## 7. Interface and visual language

- Midnight plum background, ivory open windows, bronze pre-lit windows with gold rivet, brass frame and edge clue housings.
- Window height is shown as a large numeral plus a small segmented height meter, so state is never carried by colour alone.
- Duplicate heights in a row or column outline in red.
- Screens: title, how to play, ledger, game, belfry notes, note detail, settings.
- All drawing is custom Godot 2D canvas code. Tones are synthesized at runtime.
- Layout reflows across 360x640, 360x780 and 480x640 capture sizes; portrait orientation.

## 8. Save data

Single local JSON at user://the_bell_tower_save.json with solved, ratings, daily, seen, settings.sound and current. Settings erase requires a second confirming tap within three seconds. No network, analytics or third-party SDK.

## 9. Fictional framing

All flights, windows, notes and rules are original puzzle fiction. Nothing is advice about bell ringing, architecture, structural engineering or safety.