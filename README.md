# Compile Errors: The Bell Tower

Book 08 of Compile Errors: Volume II. A calm tower-visibility grid puzzle for iPhone and iPad, built with Godot 4.8.

## What it is

Each flight is an N x N grid of tower windows. Every row and column must hold each height 1..N exactly once. Numbers around all four edges say how many towers you can see from that side; a taller tower hides every shorter tower behind it. Tap an open window to cycle its height (1, 2, ..., N, blank). Pre-lit windows are fixed. Close the flight when every row, column and edge clue agrees.

- 90 campaign flights across six chapters of 15, on 4x4, 5x5 and 6x6 boards.
- 365 seeded daily peals, one per calendar date.
- 8 belfry notes, all reachable through campaign progress.
- Par is the sum of empty windows' final heights; budget is par plus twice the board size.
- Clear at par for CLEAR PEAL, within four extra taps for STEADY PEAL, otherwise LATE PEAL.
- Offline, English only, no ads, no accounts, no in-app purchases.

## Project layout

- `scripts/engine.gd` - pure rules and rating helpers.
- `scripts/main.gd` - custom-drawn Godot UI, save file, audio synthesis and navigation.
- `scripts/capture_shots.gd` - deterministic pointer-driven screenshot capture.
- `data/levels.json` - 90 campaign flights, 365 daily peals, 8 notes, 6 chapters.
- `tools/gen_levels.py` - deterministic generator using Latin-square construction and unique-solution backtracking.
- `tools/verify_levels.py` - independent exhaustive checker that does not import the generator.
- `tools/make_icon.py` - 1024x1024 opaque icon renderer.
- `tools/make_store_shots.py` - 8 iPhone and 6 iPad App Store frames.
- `tools/make_web_shots.py` - 12 JPEG gallery images for GitHub Pages.
- `tools/check_pages.py` - pages, assets, ASCII guard and export-preset validation.

## Reproduce

```powershell
$env:PYTHONPATH='C:\Users\xing\ho-review\thedish\pydeps'
python tools/gen_levels.py
python tools/verify_levels.py
python tools/make_icon.py
python tools/make_store_shots.py
python tools/make_web_shots.py
python tools/make_contact_sheet.py
python tools/check_pages.py
```

Godot checks:

```powershell
godot --headless --path . --script tests/test_rules.gd
godot --headless --path . --script tests/smoke_ui.gd
```

Screenshot capture uses `BT_SHOT_DIR` and `BT_SHOT_TAG`, at 360x640, 360x780 and 480x640.

## Shipping identity

- App Store name: Compile Errors: The Bell Tower
- App Apple ID: 6853932701 (version 1.0 submitted for review on 2026-12-30)
- Bundle ID: com.lixing.compileerrorsthebelltower
- SKU: belltower-ios-001
- Price: USD 3.99
- Pages: https://lm203688.github.io/belltower/
- Privacy: https://lm203688.github.io/belltower/privacy.html
- Support: https://lm203688.github.io/belltower/support.html
- Save file: user://the_bell_tower_save.json
- Supply: all territories except China mainland