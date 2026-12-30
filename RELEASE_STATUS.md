# Release Status - Compile Errors: The Bell Tower

## Current state

- Version: 1.0 (build not yet uploaded)
- Bundle: com.lixing.compileerrorsthebelltower
- App Apple ID: not yet created
- App Store Connect status: not submitted
- GitHub repo: planned lm203688/belltower (Pages branch/main root)
- Pages: planned https://lm203688.github.io/belltower/

## Completed locally

- Rules engine rewritten for tower visibility, Latin rows/columns, givens, conflicts and peal ratings.
- Deterministic 90-flight campaign and 365-date daily generator.
- Independent exhaustive unique-solution verifier passes all 455 boards.
- Custom Godot UI, title, manual, ledger, game, notes, note detail, settings and daily screens.
- Rules test: 20,344 checks, 0 fails.
- UI smoke test: 6,838 checks, 0 fails, including all 90 flights solved by pointer taps.
- 14 captures at 360x640, 360x780 and 480x640 with pointer sanity pass.
- 8 iPhone (1320x2868) and 6 iPad (2064x2752) App Store frames.
- 1024x1024 opaque icon and 12 web gallery images.
- index.html, privacy.html, support.html, contact sheet and metadata draft.

## Next gates

1. Validate pages, ASCII guard, store frames and export preset with tools/check_pages.py.
2. Create GitHub repo lm203688/belltower, push main, enable GitHub Pages and verify all three URLs return 200.
3. Register bundle ID com.lixing.compileerrorsthebelltower and create the App Store Connect app record.
4. Fill metadata, $3.99 price, 175-territory availability excluding China mainland, privacy label and screenshots.
5. Dispatch the Xcode 27 / iOS 27 archive workflow, wait for build processing, attach it to version 1.0.
6. Record and attach the Guideline 2.1 review demo video and hardened review notes.
7. Submit for review; monitor ASC status read-only.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- ASC write actions only after re-reading the release skill references.
- After READY_FOR_SALE, create the Windows local backup and calibrate the postmortem with real ASC data.