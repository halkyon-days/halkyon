# Licences

The repository's packages carry different licences, each package's full text in its
`LICENSE` file:

| Package | Licence | SPDX |
|---|---|---|
| `apps/halkyon/halkyone_halkyon_flutter`, Halkyon's app | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/halkyon/halkyone_halkyon_core`, Halkyon's content in pure Dart, `apps/halkyon/halkyone_halkyon_agent`, Halkyon's agent, and `apps/halkyon/halkyone_halkyon_companion`, its reading companion | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/halkyon/halkyone_halkyon_client`, generated from Halkyon's models | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/halkyon/halkyone_halkyon_server` | Server Side Public License, version 1 | `SSPL-1.0` |
| `apps/halkyon/halkyone_halkyon_curator`, turning dictionary downloads into dictionary files | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `packages/halkyone_base_server`, the Serverpod module every Halkyon server includes | Server Side Public License, version 1 | `SSPL-1.0` |
| `packages/halkyone_sync_server`, what the servers share of the sync engine | Server Side Public License, version 1 | `SSPL-1.0` |
| `packages/halkyone_base_client`, generated from the module's models, with SRP's client half | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `packages/halkyone_app`, `packages/halkyone_browser`, `packages/halkyone_content`, `packages/halkyone_editor`, `packages/halkyone_passkey_page`, `packages/halkyone_practice_link`, `packages/halkyone_ui` | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `extensions/vscode`, Halkyon's extension for VS Code (ADR 0082, D10) | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `packages/halkyone_keys`, an account's keys on the device | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `packages/halkyone_core`, `packages/halkyone_interop`; BIP-39's English word list in halkyone_core under the MIT License (`BIP39-LICENSE`) | GNU Affero General Public License, version 3 or any later version, as halkyon_shared, where they began, licensed them | `AGPL-3.0-or-later` |
| `packages/halkyone_llm`, language models' APIs over plain HTTP (Halkyon's ADR 0021, D15) | BSD 3-Clause License | `BSD-3-Clause` |
| `apps/myrmex/halkyone_myrmex_flutter`, Myrmex's app | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/enhydra/halkyone_enhydra_flutter`, Enhydra's app | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/myrmex/halkyone_myrmex_client`, generated from Myrmex's models | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/myrmex/halkyone_myrmex_server` | Server Side Public License, version 1 (decided 2026-10-19, as Halkyon's) | `SSPL-1.0` |
| `apps/enhydra/halkyone_enhydra_client`, generated from Enhydra's models | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/enhydra/halkyone_enhydra_server` | Server Side Public License, version 1 (as the other apps') | `SSPL-1.0` |
| `apps/taygete/halkyone_taygete_flutter`, Taygete's app, with an added permission for linking Polar's BLE SDK (`LICENSE-polar-exception.md`) | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later WITH LicenseRef-Polar-BLE-SDK-exception` |
| `apps/taygete/halkyone_taygete_client`, generated from Taygete's models | GNU Affero General Public License, version 3 or any later version | `AGPL-3.0-or-later` |
| `apps/taygete/halkyone_taygete_server` | Server Side Public License, version 1 (as Halkyon's and Myrmex's) | `SSPL-1.0` |
| `third_party/`, others' packages and modules patched for us (its README) | each its own, as its folder's licence file says | MIT, BSD-3-Clause, Apache-2.0 |

The servers and the module build on Serverpod's core, which is under the SSPL, and so are
under it too. The apps and the shared Flutter packages link only permissively licensed
packages (the icons inside the apps, and Myrmex's and Taygete's own, are Lucide's, under the ISC licence, whose notice `halkyone_ui` registers in every app), and the client packages are generated from our own model definitions, so all of
them are under the AGPL. One exception: Taygete's Android build links Polar's BLE SDK for
the Polar Loop, under Polar's own, non-free licence (Taygete's ADR 0030, D36), which the
app's added permission allows; its notices are in the app's licence list, and an F-Droid
listing of Taygete is to declare `NonFreeDep`. `halkyone_llm` is under the BSD licence so
that it can go to pub.dev, once that is asked (Halkyon's ADR 0021, D15); the apps
linking it stay under the AGPL, which the BSD licence allows.
The curator depends on neither a server nor Serverpod: Halkyon's
server reads the files it writes, never its code.

Everything else in this repository (tooling, documentation, deployment files) is under
`AGPL-3.0-or-later` unless a file says otherwise.
