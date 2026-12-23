# halkyone_halkyon_companion

Halkyon's reading companion, a browser extension for Chromium and Firefox (Halkyon's
ADR 0047): Halkyon in the browser's sidebar, beside what the person reads.

- `lib/companion_manifest.dart`: the two manifests, written from one source for each build
  (D1): Manifest V3, the sidebar the bundled page alone under a CSP allowing nothing from
  elsewhere, no page read and no file exposed to pages (D4), the build's instance reached as
  installed and any other asked for as it is chosen (D12), fixed IDs (D11: Firefox's
  `companion@halkyon.li`, Chromium's from a public key whose private half is kept in Proton
  Pass, vault *Infra · Signing*).
- `web/background.dart`: the background script, compiled by dart2js into `background.js`:
  the toolbar button opens the side panel in Chromium and toggles the sidebar in Firefox.

The sidebar itself is Halkyon's web app started from its own entry point,
`lib/main_companion.dart` in `halkyone_halkyon_flutter` (D13), keeping any instance the person
chooses in the browser's storage (halkyone_app's `BrowserAppHome(otherInstances: true)`).

Licensed under the GNU Affero General Public License v3.0 (`LICENSE`), as Halkyon.
