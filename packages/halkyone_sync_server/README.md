# halkyone_sync_server

What Halkyon's servers share of the sync engine (`serverpod_offline_sync`, our fork in
the root's `dependency_overrides`), apart from `halkyone_base_server`, which stays free of
the engine (Halkyon's ADR 0044, D15):

- `SyncSpaceGrants`: the engine's spaces as halkyone_base's shared spaces keep them in
  step, an Owner's and an Editor's grant writing, a Viewer's reading alone. A server
  hands it to the module as `HalkyonBase(spaces: SyncSpaceGrants())`: Halkyon's, and
  Myrmex's for its shared projects (ADR 0052).

It is tested where it runs against a database, in the servers that use it (Halkyon's
`test/integration/shared_space/sync_space_grants_test.dart`, Myrmex's shared projects).

Licence: SSPL-1.0, as the module (`LICENSE`).
