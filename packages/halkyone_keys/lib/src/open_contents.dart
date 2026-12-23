// Many sealed contents opened at once (the developer's, 18 Nov 2026): a
// library's 16,000 card revisions opened one by one through libsodium's
// API took some 5 s, half of it the guarded memory that API allocates and
// frees for every argument of every call. On the VM, libsodium is called
// directly, each item's bytes in ordinary memory and the keys alone in
// guarded memory (open_contents_ffi.dart); in a browser, through the API
// as before (open_contents_portable.dart). Each opens or refuses exactly
// as openContent and a detached signature's check do.
export 'open_contents_portable.dart'
    if (dart.library.ffi) 'open_contents_ffi.dart';
export 'open_contents_types.dart';
