# halkyone_halkyon_flutter

Halkyon's app (`one.halky.halkyon`), on `halkyone_app` and `halkyone_ui`. How to set it
up, run and test it: [Halkyon's README](../README.md).

## In a browser's worker

In a browser, Halkyon reads archives and Anki packages and zips exports in
a web worker of its own, a fresh one per call (`web_worker/halkyon_worker.dart`,
Halkyon's ADR 0046, D17). Its tasks' codecs are tested on the VM
(`test/app/worker/`); the worker itself in a real browser
(`test/halkyon_worker_test.dart`, which `flutter test` skips), with its
builds and SQLite's beside it, put there from the repository's root:

```
dart run tool/web_sqlite.dart
dart run tool/web_workers.dart --tests
cp build/web_sqlite/sqlite3.wasm apps/halkyon/halkyone_halkyon_flutter/test/
```

then, in this package, `dart test -p firefox -c dart2wasm
test/halkyon_worker_test.dart` (and `-c dart2js`, where Anki packages are
refused); with Firefox as a snap, `TMPDIR` must lie under
`~/snap/firefox/common/`. Without them it skips.

## Licence

Copyright (C) 2026 The Halkyon contributors

This program is free software: you can redistribute it and/or modify it under the
terms of the GNU Affero General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
PARTICULAR PURPOSE. See the GNU Affero General Public License for more details.

You should have received a copy of the GNU Affero General Public License along with
this program (`LICENSE`). If not, see <https://www.gnu.org/licenses/>.
