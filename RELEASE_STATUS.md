# Release Status - Compile Errors: The Bell Tower

## Current state

- Version: 1.0 (build 1)
- Bundle: com.lixing.compileerrorsthebelltower
- App Apple ID: 6853932701
- App Store Connect status: WAITING_FOR_REVIEW since 2026-12-30T02:31:10Z
- Review submission: 8076f312-67d9-40ed-a91b-34c880a51c1c
- App Store link (once approved): https://apps.apple.com/app/id6853932701
- GitHub repo: lm203688/belltower (main, Pages root)
- Pages: https://lm203688.github.io/belltower/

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

## Completed release steps

1. GitHub repo lm203688/belltower created, main pushed, Pages enabled; all three URLs return 200.
2. App Store Connect record 6853932701 created; metadata, $3.99 price, 175-territory availability excluding China mainland, 4+ age rating and Data Not Collected privacy label published.
3. Xcode 27 / iOS 27 archive workflow produced build 1 b5f626b5-202a-484a-b8dc-7695b3409dff (VALID, iOS 16.0 minimum, no non-exempt encryption); attached to version 1.0.
4. Internal TestFlight group created with build 1 attached; account holder invited.
5. 106.75 s Guideline 2.1 review recording attached to review notes; attachment COMPLETE.
6. Version 1.0 submitted for App Review; submission and version both WAITING_FOR_REVIEW.

## Next gates

1. Monitor ASC status read-only until approved or rejected.
2. If rejected, read review detail and message resources, fix, and resubmit.
3. After READY_FOR_SALE, create the Windows local backup (source, three-tier screenshots, store frames, metadata, pages, release artifacts) and calibrate the postmortem with real ASC data.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- ASC write actions only after re-reading the release skill references.
- After READY_FOR_SALE, create the Windows local backup and calibrate the postmortem with real ASC data.