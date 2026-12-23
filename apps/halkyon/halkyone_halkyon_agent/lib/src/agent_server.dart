import 'dart:async';
import 'dart:convert';

import 'package:dart_mcp/server.dart';
import 'package:halkyone_halkyon_agent/src/agent_books.dart';
import 'package:halkyone_halkyon_agent/src/agent_drafts.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_writer.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';

/// What the model is told of the agent as it connects.
const _instructions =
    'Halkyon studysets shared with you, an agent: you read their '
    'flashcards, notes, learning paths and practice. Your role in each '
    '(list_studysets) says what you may do. As a viewer you change nothing '
    'yourself: suggest changes, new cards and new notes, saying why in each '
    "message, which the studyset's owner and editors accept or decline "
    '(list_suggestions shows what was decided). As an editor you write it '
    'yourself with the write_ tools, seen by everyone in it at once, many '
    'items a call: an item with its id and the version you read it in is '
    'changed by the parts given, one without is added at the end; a call '
    'refused wrote nothing. You delete nothing: report what should go. '
    "Write in the studyset's language. "
    'Rich text is Markdown both ways: CommonMark with tables, task lists and '
    '~~strikethrough~~; a callout as `> [!tip] Title` with its text quoted '
    'below (note, info, tip, success, question, warning, danger, quote; '
    r'`[!tip]-` folded); a formula as a ```math fence or `$x^2$` within a '
    'line; readings over text as `{漢字|かんじ}`; `<u>`, `<sup>`, `<sub>`; a '
    'YouTube video as `![caption](https://www.youtube.com/watch?v=ID)`; an '
    'empty line kept as `<br>` alone. A ```halkyon fence holds a block as '
    "the app's JSON: keep such blocks as they are. Other HTML is refused.";

/// What it is told of its books on Jellyfin, where it has an account there.
const _bookInstructions =
    ' You have an account on a Jellyfin server, for its books alone: '
    'search_books finds them, save_book saves one on your machine to read, '
    'and add_book adds a PDF or Markdown to a studyset you edit, where every '
    'member can download it. Write cards and notes from a book in words of '
    'your own, and name the book.';

/// What it is told of drafting, where it drafts.
const _draftInstructions =
    ' For more than a card or two, draft: start_draft, then draft_topic, '
    'draft_card, draft_note, draft_path, draft_step and draft_file as often '
    'as needed (each returns the id to name it by), show_draft to check, and '
    'submit_draft once it is whole; it reaches the deciders as one '
    'suggestion, reviewed and accepted whole. Nobody sees a draft until it '
    'is submitted. To revise one after their replies, change it and submit '
    'it again: the same suggestion, its new version. A tool given an id of '
    'something that exists changes it; without one it adds something new.';

/// The agent as an MCP client meets it (Halkyon's ADR 0044, D7, D51): its
/// tools read the studysets shared with it and suggest, through
/// [AgentLibrary], and write where it is an Editor, through [AgentWriter];
/// each call syncs first ([sync]), and what it suggests or writes is synced
/// at once. A refusal is the tool's error, which the model reads; a sync
/// that fails leaves what is held to read, and says so, but nothing is
/// written into a studyset then, as its role or the content may have
/// changed.
base class AgentServer(
  super.channel,
  final AgentLibrary _library, {

  /// Syncs the agent's spaces.
  required final Future<void> Function() sync,

  /// Its drafts (Halkyon's ADR 0065).
  required final AgentDrafts drafts,

  /// Its books on Jellyfin; none, and no tool for them, until it is signed
  /// in there (`halkyon-agent jellyfin`).
  final AgentBooks? books,
}) extends MCPServer with ToolsSupport {
  this
    : super.fromStreamChannel(
        implementation: Implementation(
          name: 'halkyon-agent',
          version: '0.1.0',
        ),
        instructions: [
          _instructions,
          _draftInstructions,
          if (books != null) _bookInstructions,
        ].join(),
      ) {
    _register(
      'list_studysets',
      'The studysets shared with you: id, title, parent, your role, how '
          'many cards and notes.',
      {},
      read: true,
      (args) async => {'studysets': await _library.sharedStudysets()},
    );
    _register(
      'read_studyset',
      'A studyset whole: its title, tagline, introduction, licence, '
          'bibliography, topics, flashcards, notes, files (PDFs and web '
          'sources), learning paths with their steps, practice environments '
          'and scenarios, rich text as Markdown; where you are an editor, '
          'the version of each, to change it by; and your draft of it, if '
          'one is open.',
      {'studyset_id': Schema.string()},
      read: true,
      required: ['studyset_id'],
      (args) async {
        final id = _string(args, 'studyset_id');
        return {
          ...await _library.studyset(id),
          'draft': ?await drafts.summaryOf(id),
        };
      },
    );
    _register(
      'search_cards',
      'Flashcards whose text holds the query, whatever its case, in every '
          'studyset shared with you or in one and its topics.',
      {
        'query': Schema.string(),
        'studyset_id': Schema.string(description: 'Only in this one.'),
      },
      read: true,
      required: ['query'],
      (args) async => {
        'cards': await _library.search(
          _string(args, 'query'),
          studysetId: _optional(args, 'studyset_id'),
        ),
      },
    );
    _register(
      'suggest_card_change',
      'Suggests a change to a flashcard (frontBack or vocabulary): each part '
          'given replaces its own, the rest kept. Markdown.',
      {
        'card_id': Schema.string(),
        'message': Schema.string(description: 'Why.'),
        ..._cardParts,
      },
      required: ['card_id', 'message'],
      (args) async {
        await _library.suggestCardChange(
          _string(args, 'card_id'),
          message: _string(args, 'message'),
          front: _optional(args, 'front'),
          back: _optional(args, 'back'),
          reading: _optional(args, 'reading'),
          meanings: _strings(args, 'meanings'),
          hints: _strings(args, 'hints'),
          explanation: _optional(args, 'explanation'),
        );
        return {'suggested': true};
      },
    );
    _register(
      'suggest_new_card',
      'Suggests a new flashcard for a studyset: frontBack (front and back) '
          'or vocabulary (front the word, its reading and meanings). '
          'Markdown.',
      {
        'studyset_id': Schema.string(),
        'message': Schema.string(description: 'Why.'),
        'type': Schema.string(
          description: 'frontBack (the default) or vocabulary.',
        ),
        ..._cardParts,
      },
      required: ['studyset_id', 'message'],
      (args) async {
        await _library.suggestNewCard(
          _string(args, 'studyset_id'),
          type: _optional(args, 'type') ?? 'frontBack',
          front:
              _optional(args, 'front') ??
              (throw const AgentRefused('A new card needs its front.')),
          back: _optional(args, 'back') ?? '',
          reading: _optional(args, 'reading') ?? '',
          meanings: _strings(args, 'meanings') ?? const [],
          hints: _strings(args, 'hints') ?? const [],
          explanation: _optional(args, 'explanation'),
          message: _string(args, 'message'),
        );
        return {'suggested': true};
      },
    );
    _register(
      'suggest_note_change',
      "Suggests a change to a note's title or text, or both; the text in "
          'Markdown.',
      {
        'note_id': Schema.string(),
        'message': Schema.string(description: 'Why.'),
        'title': Schema.string(),
        'body': Schema.string(
          description: 'The whole text, as it should be, in Markdown.',
        ),
      },
      required: ['note_id', 'message'],
      (args) async {
        await _library.suggestNoteChange(
          _string(args, 'note_id'),
          title: _optional(args, 'title'),
          body: _optional(args, 'body'),
          message: _string(args, 'message'),
        );
        return {'suggested': true};
      },
    );
    _register(
      'suggest_new_note',
      'Suggests a new note for a studyset, its text in Markdown.',
      {
        'studyset_id': Schema.string(),
        'title': Schema.string(),
        'body': Schema.string(),
        'message': Schema.string(description: 'Why.'),
      },
      required: ['studyset_id', 'title', 'body', 'message'],
      (args) async {
        await _library.suggestNewNote(
          _string(args, 'studyset_id'),
          title: _string(args, 'title'),
          body: _string(args, 'body'),
          message: _string(args, 'message'),
        );
        return {'suggested': true};
      },
    );
    _register(
      'report',
      'Asks for a flashcard or note to be deleted, saying why: a duplicate, '
          'wrong beyond a change, off the topic.',
      {
        'kind': Schema.string(description: 'card or note.'),
        'item_id': Schema.string(),
        'message': Schema.string(description: 'Why.'),
      },
      required: ['kind', 'item_id', 'message'],
      (args) async {
        await _library.report(
          _string(args, 'kind'),
          _string(args, 'item_id'),
          message: _string(args, 'message'),
        );
        return {'reported': true};
      },
    );
    _register(
      'list_suggestions',
      "A studyset's suggestions and reports, yours and others', with "
          'their replies and status (open, accepted, declined, closed).',
      {'studyset_id': Schema.string()},
      read: true,
      required: ['studyset_id'],
      (args) async => {
        'suggestions': await _library.suggestions(
          _string(args, 'studyset_id'),
        ),
      },
    );
    _register(
      'reply',
      'Replies to a suggestion or report within a studyset.',
      {
        'studyset_id': Schema.string(),
        'thread_id': Schema.string(),
        'message': Schema.string(),
      },
      required: ['studyset_id', 'thread_id', 'message'],
      (args) async {
        await _library.reply(
          _string(args, 'studyset_id'),
          _string(args, 'thread_id'),
          message: _string(args, 'message'),
        );
        return {'replied': true};
      },
    );
    _registerWriting(AgentWriter(_library));
    if (books case final books?) {
      _registerBooks(books);
    }
    _registerDrafts();
  }

  void _registerDrafts() {
    final studyset = {'studyset_id': Schema.string()};
    _register(
      'start_draft',
      'Starts an empty draft of a studyset shared with you: new topics, '
          'cards, notes, paths and files, changes and removals, built up in '
          'as many calls as needed and submitted whole.',
      studyset,
      required: ['studyset_id'],
      (args) => drafts.start(_string(args, 'studyset_id')),
    );
    _register(
      'discard_draft',
      'Drops your draft of a studyset. What you submitted stays.',
      studyset,
      required: ['studyset_id'],
      synced: false,
      (args) => drafts.discard(_string(args, 'studyset_id')),
    );
    _register(
      'draft_topic',
      'Adds a topic to the draft (in parent_id, the studyset where none is '
          'given), or changes one: topic_id a topic in the draft, one that '
          'exists, or the studyset itself. The introduction in Markdown; '
          'bibliography as read_studyset reads it, replacing the whole list.',
      {
        ...studyset,
        'topic_id': Schema.string(),
        'parent_id': Schema.string(),
        'title': Schema.string(),
        'tagline': Schema.string(),
        'introduction': Schema.string(),
        'license': Schema.string(),
        'license_holder': Schema.string(),
        'license_year': Schema.int(),
        'bibliography': Schema.list(items: Schema.object()),
      },
      required: ['studyset_id'],
      synced: false,
      (args) async => {
        'id': await drafts.topic(
          _string(args, 'studyset_id'),
          topicId: _optional(args, 'topic_id'),
          parentId: _optional(args, 'parent_id'),
          title: _optional(args, 'title'),
          tagline: _optional(args, 'tagline'),
          introduction: _optional(args, 'introduction'),
          license: _optional(args, 'license'),
          licenseHolder: _optional(args, 'license_holder'),
          licenseYear: _int(args, 'license_year'),
          bibliography: _objects(args, 'bibliography'),
        ),
      },
    );
    _register(
      'draft_card',
      'Adds a flashcard to the draft (in topic_id, the studyset where none '
          'is given; frontBack or vocabulary), or changes card_id, each part '
          'given replacing its own. Markdown.',
      {
        ...studyset,
        'card_id': Schema.string(),
        'topic_id': Schema.string(),
        'type': Schema.string(
          description: 'frontBack (the default) or vocabulary.',
        ),
        ..._cardParts,
      },
      required: ['studyset_id'],
      synced: false,
      (args) async => {
        'id': await drafts.card(
          _string(args, 'studyset_id'),
          cardId: _optional(args, 'card_id'),
          topicId: _optional(args, 'topic_id'),
          type: _optional(args, 'type') ?? 'frontBack',
          front: _optional(args, 'front'),
          back: _optional(args, 'back'),
          reading: _optional(args, 'reading'),
          meanings: _strings(args, 'meanings'),
          hints: _strings(args, 'hints'),
          explanation: _optional(args, 'explanation'),
        ),
      },
    );
    _register(
      'draft_note',
      'Adds a note to the draft (in topic_id, the studyset where none is '
          'given), or changes note_id. The body in Markdown.',
      {
        ...studyset,
        'note_id': Schema.string(),
        'topic_id': Schema.string(),
        'title': Schema.string(),
        'body': Schema.string(),
      },
      required: ['studyset_id'],
      synced: false,
      (args) async => {
        'id': await drafts.note(
          _string(args, 'studyset_id'),
          noteId: _optional(args, 'note_id'),
          topicId: _optional(args, 'topic_id'),
          title: _optional(args, 'title'),
          body: _optional(args, 'body'),
        ),
      },
    );
    _register(
      'draft_path',
      'Adds a learning path to the draft (in topic_id, the studyset where '
          'none is given), or changes path_id. Its steps with draft_step.',
      {
        ...studyset,
        'path_id': Schema.string(),
        'topic_id': Schema.string(),
        'title': Schema.string(),
        'tagline': Schema.string(),
        'description': Schema.string(),
      },
      required: ['studyset_id'],
      synced: false,
      (args) async => {
        'id': await drafts.path(
          _string(args, 'studyset_id'),
          pathId: _optional(args, 'path_id'),
          topicId: _optional(args, 'topic_id'),
          title: _optional(args, 'title'),
          tagline: _optional(args, 'tagline'),
          description: _optional(args, 'description'),
        ),
      },
    );
    _register(
      'draft_step',
      'Adds a step to a path (one in the draft or one that exists), after '
          'its others, or changes step_id. Kinds: info, singleChoice '
          '({options, correct: index}), multipleChoice ({options, correct: '
          '[indexes]}), dragAndDrop ({targets, items: [{text, target}]}), '
          'fillInTheBlank ({passage, blanks}). Texts in Markdown.',
      {
        ...studyset,
        'step_id': Schema.string(),
        'path_id': Schema.string(),
        'kind': Schema.string(),
        'title': Schema.string(),
        'body': Schema.string(),
        'exercise': Schema.object(),
        'right_feedback': Schema.string(),
        'wrong_feedback': Schema.string(),
        'sources': Schema.list(items: Schema.object()),
      },
      required: ['studyset_id'],
      synced: false,
      (args) async => {
        'id': await drafts.step(
          _string(args, 'studyset_id'),
          stepId: _optional(args, 'step_id'),
          pathId: _optional(args, 'path_id'),
          kind: _optional(args, 'kind'),
          title: _optional(args, 'title'),
          body: _optional(args, 'body'),
          exercise: switch (args['exercise']) {
            null => null,
            final Map<String, Object?> exercise => exercise,
            _ => throw const AgentRefused('"exercise" is an object.'),
          },
          rightFeedback: _optional(args, 'right_feedback'),
          wrongFeedback: _optional(args, 'wrong_feedback'),
          sources: _objects(args, 'sources'),
        ),
      },
    );
    _register(
      'draft_file',
      'Adds a file on your machine to the draft, uploaded as it is '
          'submitted: a PDF as a new source (in topic_id, the studyset where '
          'none is given); an image or a sound to name in Markdown as the '
          'result says.',
      {
        ...studyset,
        'path': Schema.string(description: 'Its path on your machine.'),
        'topic_id': Schema.string(),
        'title': Schema.string(),
      },
      required: ['studyset_id', 'path'],
      synced: false,
      (args) => drafts.file(
        _string(args, 'studyset_id'),
        path: _string(args, 'path'),
        topicId: _optional(args, 'topic_id'),
        title: _optional(args, 'title'),
      ),
    );
    _register(
      'draft_remove',
      'Removes an item from the draft with what it holds, or, for one that '
          'exists, proposes its removal.',
      {
        ...studyset,
        'kind': Schema.string(
          description: 'topic, card, note, path, step or pdf.',
        ),
        'id': Schema.string(),
      },
      required: ['studyset_id', 'kind', 'id'],
      synced: false,
      (args) async {
        await drafts.remove(
          _string(args, 'studyset_id'),
          _string(args, 'kind'),
          _string(args, 'id'),
        );
        return {'removed': true};
      },
    );
    _register(
      'draft_move',
      'Moves into topic_id a topic, card, note, path or PDF in the draft, '
          'with what it holds; of what exists, a topic or a card, as a '
          'change (notes, paths and PDFs that exist stay where they are).',
      {
        ...studyset,
        'kind': Schema.string(),
        'id': Schema.string(),
        'topic_id': Schema.string(),
      },
      required: ['studyset_id', 'kind', 'id', 'topic_id'],
      synced: false,
      (args) async {
        await drafts.move(
          _string(args, 'studyset_id'),
          _string(args, 'kind'),
          _string(args, 'id'),
          topicId: _string(args, 'topic_id'),
        );
        return {'moved': true};
      },
    );
    _register(
      'show_draft',
      'Your draft of a studyset: what it adds, changes and removes, its '
          'files, and whether it was submitted.',
      studyset,
      read: true,
      required: ['studyset_id'],
      synced: false,
      (args) => drafts.show(_string(args, 'studyset_id')),
    );
    _register(
      'submit_draft',
      "Submits the draft to the studyset's deciders as one suggestion, "
          'saying why; submitted before, as its new version in the same '
          'suggestion. The draft stays, to revise.',
      {...studyset, 'message': Schema.string(description: 'Why.')},
      required: ['studyset_id', 'message'],
      (args) => drafts.submit(
        _string(args, 'studyset_id'),
        message: _string(args, 'message'),
      ),
    );
  }

  /// A flashcard's parts, each optional.
  void _registerBooks(AgentBooks books) {
    _register(
      'search_books',
      'The books on Jellyfin with every word of the query in their title, '
          'authors, publisher or genres: id, format, size, and whether a '
          'studyset takes them (addable).',
      {
        'query': Schema.string(description: 'Empty for every book.'),
      },
      read: true,
      synced: false,
      (args) => books.search(_optional(args, 'query') ?? ''),
    );
    _register(
      'save_book',
      'Saves a book from Jellyfin on your machine, of any format, and says '
          'where, to read it.',
      {'book_id': Schema.string()},
      required: ['book_id'],
      synced: false,
      (args) => books.save(_string(args, 'book_id')),
    );
    _register(
      'add_book',
      "Adds a book from Jellyfin, a PDF or Markdown, to a studyset's files, "
          'where you are an editor.',
      {'studyset_id': Schema.string(), 'book_id': Schema.string()},
      required: ['studyset_id', 'book_id'],
      needsSync: true,
      (args) => books.add(
        _string(args, 'studyset_id'),
        _string(args, 'book_id'),
      ),
    );
  }

  /// The tools writing into a studyset the agent is an Editor of.
  void _registerWriting(AgentWriter writer) {
    final studyset = {
      'studyset_id': Schema.string(
        description: 'The studyset or topic, where you are an editor.',
      ),
    };
    final changed = {
      'id': Schema.string(description: 'Of what exists, to change it.'),
      'version': Schema.string(description: 'With the id: as you read it.'),
    };
    Schema list(Map<String, Schema> parts) => Schema.list(
      items: Schema.object(properties: {...changed, ...parts}),
    );
    void write(
      String name,
      String description,
      Map<String, Schema> properties,
      List<String> required,
      Future<Map<String, Object?>> Function(Map<String, Object?> args) run,
    ) => _register(
      name,
      description,
      {...studyset, ...properties},
      run,
      required: ['studyset_id', ...required],
      needsSync: true,
    );

    write(
      'write_cards',
      'Adds flashcards, in their order, and changes those with an id. A new '
          'one is frontBack (front and back) or vocabulary (front the word, '
          'its reading and meanings). Markdown.',
      {
        'cards': list({
          'type': Schema.string(
            description: 'frontBack (the default) or vocabulary.',
          ),
          ..._cardParts,
        }),
      },
      ['cards'],
      (args) async => {
        'cards': await writer.cards(
          _string(args, 'studyset_id'),
          _items(args, 'cards'),
        ),
      },
    );
    write(
      'write_notes',
      'Adds notes, in their order, and changes those with an id; a body is '
          'the whole text, in Markdown.',
      {
        'notes': list({'title': Schema.string(), 'body': Schema.string()}),
      },
      ['notes'],
      (args) async => {
        'notes': await writer.notes(
          _string(args, 'studyset_id'),
          _items(args, 'notes'),
        ),
      },
    );
    final color = Schema.string(
      description: 'One of ${studysetColorNames.join(', ')}.',
    );
    write(
      'write_studyset',
      'Changes the studyset itself, or the topic: its title, tagline, '
          'introduction, subject or colour, each kept where not given. A '
          'subject (of a studyset, never a topic) brings its colour unless one '
          'is given.',
      {
        'version': Schema.string(description: 'As you read it.'),
        'title': Schema.string(),
        'tagline': Schema.string(description: 'Empty for none.'),
        'introduction': Schema.string(description: 'Markdown.'),
        'subject': Schema.string(
          description:
              'One of ${[for (final s in Subject.values) s.id].join(', ')}.',
        ),
        'color': color,
      },
      ['version'],
      (args) => writer.studyset(
        _string(args, 'studyset_id'),
        version: _string(args, 'version'),
        title: _optional(args, 'title'),
        tagline: _optional(args, 'tagline'),
        introduction: _optional(args, 'introduction'),
        subject: _optional(args, 'subject'),
        color: _optional(args, 'color'),
      ),
    );
    write(
      'write_topic',
      'Adds a topic to the studyset or topic, or changes the one of its '
          'topics with the id.',
      {
        ...changed,
        'title': Schema.string(),
        'tagline': Schema.string(),
        'introduction': Schema.string(description: 'Markdown.'),
        'color': color,
      },
      [],
      (args) => writer.topic(
        _string(args, 'studyset_id'),
        id: _optional(args, 'id'),
        version: _optional(args, 'version'),
        title: _optional(args, 'title'),
        tagline: _optional(args, 'tagline'),
        introduction: _optional(args, 'introduction'),
        color: _optional(args, 'color'),
      ),
    );
    write(
      'write_path',
      'Adds a learning path, or changes the one with the id; its steps are '
          "write_steps'.",
      {
        ...changed,
        'title': Schema.string(),
        'tagline': Schema.string(),
        'description': Schema.string(description: 'Markdown.'),
      },
      [],
      (args) => writer.path(
        _string(args, 'studyset_id'),
        id: _optional(args, 'id'),
        version: _optional(args, 'version'),
        title: _optional(args, 'title'),
        tagline: _optional(args, 'tagline'),
        description: _optional(args, 'description'),
      ),
    );
    write(
      'write_steps',
      'Adds steps to a learning path, in their order, and changes those with '
          'an id. Kinds: info, singleChoice ({options, correct: index}), '
          'multipleChoice ({options, correct: [indexes]}), dragAndDrop '
          '({targets, items: [{text, target}]}), fillInTheBlank ({passage, '
          'blanks}). Texts in Markdown.',
      {
        'path_id': Schema.string(),
        'steps': list({
          'kind': Schema.string(),
          'title': Schema.string(),
          'body': Schema.string(),
          'exercise': Schema.object(),
          'right_feedback': Schema.string(),
          'wrong_feedback': Schema.string(),
          'sources': Schema.list(items: Schema.object()),
        }),
      },
      ['path_id', 'steps'],
      (args) async => {
        'steps': await writer.steps(
          _string(args, 'studyset_id'),
          _string(args, 'path_id'),
          _items(args, 'steps'),
        ),
      },
    );
    write(
      'write_environment',
      'Adds a practice environment, a Multipass VM running Ubuntu in which '
          'the scenarios of the studyset and its topics are practised, or '
          'changes the one with the id.',
      {
        'environment': Schema.object(
          properties: {
            ...changed,
            'title': Schema.string(),
            'release': Schema.string(description: 'Such as 24.04.'),
            'cpus': Schema.int(),
            'memory_mb': Schema.int(),
            'disk_gb': Schema.int(),
            'cloud_init': Schema.string(
              description: 'The cloud-init YAML installing its tools.',
            ),
            'fresh_vm': Schema.bool(
              description:
                  'Whether each scenario starts in the VM as it was made, '
                  'for those changing the system itself.',
            ),
          },
        ),
      },
      ['environment'],
      (args) async => switch (args['environment']) {
        final Map<String, Object?> environment => await writer.environment(
          _string(args, 'studyset_id'),
          environment,
        ),
        _ => throw const AgentRefused('"environment" is an object.'),
      },
    );
    write(
      'write_scenarios',
      'Adds scenarios to an environment (of the studyset or above it), in '
          'their order, and changes those with an id. A new one has a title, '
          'a task, the setup making the situation and the check, which '
          'passes on exit code 0: shell scripts run in the VM, given a seed '
          'in HALKYON_SEED to vary the situation. Try each in a VM first.',
      {
        'environment_id': Schema.string(),
        'scenarios': list({
          'title': Schema.string(),
          'task': Schema.string(description: 'Markdown.'),
          'setup': Schema.string(),
          'check': Schema.string(),
          'hints': Schema.list(
            description: 'One after the other, in Markdown.',
            items: Schema.string(),
          ),
          'solution': Schema.string(description: 'Markdown.'),
        }),
      },
      ['environment_id', 'scenarios'],
      (args) async => {
        'scenarios': await writer.scenarios(
          _string(args, 'studyset_id'),
          _string(args, 'environment_id'),
          _items(args, 'scenarios'),
        ),
      },
    );
  }

  static final _cardParts = <String, Schema>{
    'front': Schema.string(),
    'back': Schema.string(),
    'reading': Schema.string(description: "A vocabulary card's reading."),
    'meanings': Schema.list(
      description: "A vocabulary card's meanings.",
      items: Schema.string(),
    ),
    'hints': Schema.list(description: 'Up to six.', items: Schema.string()),
    'explanation': Schema.string(),
  };

  /// Each tool's required arguments, by its name.
  final _requiredOf = <String, List<String>>{};

  void _register(
    String name,
    String description,
    Map<String, Schema> properties,
    Future<Map<String, Object?>> Function(Map<String, Object?> args) run, {
    bool read = false,
    List<String> required = const [],

    /// Whether it syncs first (and, writing, after): all but the tools
    /// that only touch the agent's own drafts.
    bool synced = true,

    /// Whether it is refused where the sync before it failed.
    bool needsSync = false,
  }) {
    _requiredOf[name] = required;
    registerTool(
      Tool(
        name: name,
        description: description,
        inputSchema: Schema.object(
          properties: properties,
          required: required,
        ),
        annotations: ToolAnnotations(
          readOnlyHint: read,
          destructiveHint: false,
          openWorldHint: false,
        ),
      ),
      (request) => _call(
        request,
        run,
        write: !read,
        synced: synced,
        needsSync: needsSync,
      ),
    );
  }

  Future<CallToolResult> _call(
    CallToolRequest request,
    Future<Map<String, Object?>> Function(Map<String, Object?> args) run, {
    required bool write,
    required bool synced,
    required bool needsSync,
  }) async {
    final args = request.arguments ?? const {};
    String? warning;
    Future<void> syncNow() async {
      try {
        await sync();
      } on Object catch (error) {
        warning =
            'Not synced ($error): what you read may be behind, and '
            'what you suggested or wrote goes with the next sync.';
      }
    }

    try {
      for (final name in _requiredOf[request.name] ?? const <String>[]) {
        if (args[name] == null) {
          throw AgentRefused('"$name" is required.');
        }
      }
      if (synced) {
        await syncNow();
        if (needsSync && warning != null) {
          throw AgentRefused('Nothing written. $warning');
        }
      }
      final result = await run(args);
      if (write && synced) {
        await syncNow();
      }
      return CallToolResult(
        content: [
          TextContent(
            text: jsonEncode({...result, 'warning': ?warning}),
          ),
        ],
      );
    } on AgentRefused catch (refused) {
      return CallToolResult(
        isError: true,
        content: [TextContent(text: refused.message)],
      );
    }
  }

  static String _string(Map<String, Object?> args, String name) =>
      switch (args[name]) {
        final String value => value,
        _ => throw AgentRefused('"$name" is required, as text.'),
      };

  static String? _optional(Map<String, Object?> args, String name) =>
      switch (args[name]) {
        null => null,
        final String value => value,
        _ => throw AgentRefused('"$name" is text.'),
      };

  static int? _int(Map<String, Object?> args, String name) =>
      switch (args[name]) {
        null => null,
        final int value => value,
        _ => throw AgentRefused('"$name" is a whole number.'),
      };

  static List<Object?>? _objects(Map<String, Object?> args, String name) =>
      switch (args[name]) {
        null => null,
        final List<Object?> values when values.every((v) => v is Map) => values,
        _ => throw AgentRefused('"$name" is a list of objects.'),
      };

  static List<Map<String, Object?>> _items(
    Map<String, Object?> args,
    String name,
  ) => switch (_objects(args, name)) {
    final items? when items.isNotEmpty => [
      for (final item in items) item! as Map<String, Object?>,
    ],
    _ => throw AgentRefused('"$name" is a list of one or more objects.'),
  };

  static List<String>? _strings(Map<String, Object?> args, String name) =>
      switch (args[name]) {
        null => null,
        final List<Object?> values when values.every((v) => v is String) => [
          for (final value in values) value! as String,
        ],
        _ => throw AgentRefused('"$name" is a list of text.'),
      };
}
