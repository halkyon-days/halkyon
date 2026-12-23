# halkyone_halkyon_agent

Halkyon's agent (Halkyon's ADR 0044, D6, D7, D10, D49 to D52): an account of its own on an
instance, made in a person's Profile (Agents) and invited to the studysets they share
with it. As a Viewer it reads them and **suggests**: changes, new cards and notes, reports of what should go,
replies; its Owner and Editors accept or decline in the app (a studyset's Suggestions). Where it is
made an **Editor it writes** into the studyset itself (D10, amended 20 Dec 2026); it never deletes. Claude Code, or another MCP client, reaches it over stdio.

## Using it

On the machine it runs on, as a user of its own (D7; halkyon.li's host at home). It runs on Linux
or macOS: it keeps its token and keys as ssh keeps keys, its user's alone, which Windows' files
can't say, so on Windows it refuses to start; run it in WSL there (the developer's, 30 Nov 2026).

1. Build and copy it there from a laptop with Dart, `tool/install.sh <ssh target>` (D52). It builds
   for the laptop's architecture (`dart build cli`, libsodium and SQLite bundled; the host needs
   no Dart) into `~/.local/lib/halkyon-agent/<commit>`, `~/.local/bin/halkyon-agent` pointing to
   it, the build before kept.
   `tool/install.sh --here` installs it on this machine the same way.
2. Sign in once with the token its owner copied from their Profile, on stdin, never as an
   argument others on the machine could see:

   ```
   $ halkyon-agent --instance https://halkyon.li sign-in < token.txt
   ```

   It keeps the token, makes its key pair and sets the public halves on the register, syncs and
   says how many studysets are shared with it.
3. Its owner invites it to studysets by its handle, as a Viewer or, where it is to write, an
   Editor (the dialog starts on Viewer for its owner's agents).
4. Let Claude Code start it:

   ```
   $ claude mcp add halkyon -- ~/.local/bin/halkyon-agent --instance https://halkyon.li mcp
   ```

For books from Jellyfin (Halkyon's ADR 0048, amended 20 Dec 2026), make the agent a Jellyfin user of
its own: no administrator, the book libraries alone, *Allow media downloads* on. Then, in a
terminal, `halkyon-agent --instance … jellyfin <address>` asks for its name and password and keeps
the token alone (`jellyfin.json`); `jellyfin --sign-out` ends it, as does Jellyfin's own list of
devices. The MCP client starts the agent again to have the tools.

`halkyon-agent --instance … sync` syncs once, e.g. to see that it still can.

A token given in the environment as it starts, `HALKYON_AGENT_TOKEN`, signs it in without
`sign-in` and is kept in place of the one before (ADR 0068, D2): how Claude Desktop hands
over the one pasted into its form. Its home is `~/.config/halkyon-agent` on Linux
(`$XDG_CONFIG_HOME`), `~/Library/Application Support/halkyon-agent` on macOS and
`%APPDATA%\halkyon-agent` on Windows (D3).

## Its tools

`list_studysets`, `read_studyset` (title, tagline, introduction, subject, colour, licence, bibliography, topics,
cards, notes, files (PDFs and web sources), learning paths with their steps, practice environments
and scenarios, and the draft of it that is open; rich text as Markdown, `RichMarkdown`, which suggestions are written in too,
Halkyon's ADR 0065, D10),
`search_cards`, `suggest_card_change`, `suggest_new_card` (front and back, or a vocabulary
card's word, reading and meanings), `suggest_note_change`, `suggest_new_note`, `report`,
`list_suggestions` (with replies and what was decided) and `reply`. Only studysets shared with it
count. Each call syncs first and a suggestion syncs again at once; a sync that fails leaves what
it holds to read, and the result says so. A refusal (a studyset not shared with it, a card it
can't find) is the tool's error, which the model reads.

As an Editor: `write_studyset` (its title, tagline, introduction, subject and colour, a topic's
but for the subject), `write_cards`, `write_notes`, `write_topic`, `write_path`, `write_steps`,
`write_environment` and `write_scenarios` (`AgentWriter`), each taking new items and changes of
those there, named by their id and the version `read_studyset` gave: one changed since is refused,
to be read again. A call with one bad item writes nothing, and so does one whose sync before it
failed, as the agent's role may have changed. No tool deletes.

Signed in to Jellyfin (`AgentBooks`): `search_books`, `save_book` (any format, into `books/`, to be
read there) and `add_book` (a PDF or Markdown, into a studyset it is an Editor of). Books alone,
whatever else its user sees, and nothing on Jellyfin is changed.

For more than a card or two it drafts (Halkyon's ADR 0065, D9): `start_draft`, then
`draft_topic`, `draft_card`, `draft_note`, `draft_path`, `draft_step` and `draft_file` (a PDF as
a source, an image or a sound named in Markdown), each new without an id and a change with one,
`draft_remove`, `draft_move` (of what exists, a topic or a card alone), `show_draft`, and
`submit_draft`, which uploads the files and the pack and sends one suggestion the deciders
review whole, ticking what they take (`list_suggestions` then shows it, `taken`); submitted again, it revises it in the
same thread, as a reply naming the new pack (D8), and frees what the earlier version alone
named. `discard_draft` drops it. Building a draft touches the agent's machine alone and doesn't
sync; `start_draft` and `submit_draft` do.

## What it keeps

`$XDG_CONFIG_HOME/halkyon-agent/<host>[_<port>]/` (else `~/.config/…`), the folder 0700 and its
files 0600, refused when others may read or change them (D50): `token`, `keys.json` (its key
pair, unsealed: its user's boundary protects it), `keys_set`, `sync.sqlite` (the shared
studysets, opened as the app opens them), `key_pins.json` (the members' public keys as first
seen), `privacy.json`, `jellyfin.json` (its
Jellyfin token), `books/` (books saved to be read), `files/` and `drafts/<studyset>/draft.json` (each draft as it is built,
its files named by their paths on the machine until submitted). An instance is reached over HTTPS, or plain HTTP on the same
machine alone. Its session is kept in memory, a sign-in with the token at every start.

## Code

- `lib/src/serverpod_open_agent.dart` signs in and opens its data as the app's `_openPersonData` does, on
  `halkyone_halkyon_core` (its gateways and repositories) and `halkyone_content` (keys, shared
  spaces, files).
- `lib/src/agent_library.dart` reads and suggests, `lib/src/agent_drafts.dart` drafts,
  `lib/src/agent_writer.dart` writes, `lib/src/agent_books.dart` reaches Jellyfin's books,
  `lib/src/agent_server.dart` makes tools of them
  (`dart_mcp`), `lib/src/agent_sync.dart` syncs on demand, `lib/src/agent_home.dart` keeps its
  files; `bin/halkyon_agent.dart` is the CLI. Tests run on the core's fakes, without a server.

Licensed under the AGPL-3.0.
