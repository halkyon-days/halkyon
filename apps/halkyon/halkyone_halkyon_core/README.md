# halkyone_halkyon_core

Halkyon's content in pure Dart (Halkyon's ADR 0044, D49): what the app and Halkyon's agent
both read and write, so the privacy rules and the payloads live in one place.

- `core/`: the payloads' envelope and codecs (`content/`), privacy (`privacy/`: `Privacy`,
  `ContentKeys`, the ledger, shared spaces' keys), the sync's spaces (`sync/`: `SpaceRouter`,
  `SyncSpaceLookup`, positions), people's files (`asset/`), `LatestValue` and `watchReads`
  (`async/`), citations and public people.
- `feature/`: the models, payload codecs, gateways (the synced ones included) and repositories
  of studysets, cards, notes, tags, feedback, learning paths, courses, PDFs, practice, settings
  and the assistant's conversations, and what they take of study options; and the pure parts
  of drafts and Explore (`DraftReview`, `ReleaseCopier`).
- `testing.dart`: the fakes of its gateways, for the app's tests and the agent's.

The synced gateways take halkyone_core's `SyncRequests`, which halkyone_app's `SyncService` and
the agent's own sync implement. What only the app shows (progress, exam coverage, deletions'
waits, the card browser, a subject's icon and name) stays in the app, `halkyone_halkyon_flutter`.

Its tests are here and, for most of it, the app's (`halkyone_halkyon_flutter/test/`), on the fakes of
`testing.dart`. Licensed under
the AGPL-3.0.
