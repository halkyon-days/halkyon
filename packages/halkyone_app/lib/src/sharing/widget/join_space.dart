import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/sharing/bloc/join_space_cubit.dart';
import 'package:halkyone_app/src/sharing/sharing.dart';
import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens Join with a link (Halkyon's ADR 0044, D39), the
/// link of [token] looked up already where given (a link the app opened).
Future<void> showJoinSpace(BuildContext context, {String? token}) =>
    showAdaptiveSheet<void>(
      context,
      builder: (sheet) => SheetScaffold(
        title: HalkyonAppLocalizations.of(sheet).joinWithLink,
        body: JoinSpace(token: token),
      ),
    );

/// A link to join, opened in the app (D39): Join with a link on a screen
/// of its own, the link looked up.
class const JoinScreen({required final String token, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(HalkyonAppLocalizations.of(context).joinWithLink),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: JoinSpace(token: token),
        ),
      ),
    ),
  );
}

/// Joining a shared item by a link, as the [JoinSpaceCubit] it makes
/// goes: the link pasted (or [token], looked up at once), who invites and
/// as whom, for a mailed invitation the address and the code mailed there
/// (D37), then that it is joined.
class const JoinSpace({final String? token, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final sharing = Sharing.of(context);
      final cubit = JoinSpaceCubit(sharing.spaces, sharing.sync.syncNow);
      if (token case final token?) {
        cubit.look(token);
      }
      return cubit;
    },
    child: const _JoinSpaceBody(),
  );
}

class const _JoinSpaceBody() extends StatefulWidget {
  @override
  State<_JoinSpaceBody> createState() => _JoinSpaceBodyState();
}

class _JoinSpaceBodyState() extends State<_JoinSpaceBody> {
  final _link = TextEditingController();
  final _address = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _link.dispose();
    _address.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return BlocBuilder<JoinSpaceCubit, JoinSpaceState>(
      builder: (context, state) {
        final problem = _problemText(
          l10n,
          Sharing.of(context).texts(context),
          state,
        );
        final preview = state.preview;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (preview == null) ...[
              TextField(
                controller: _link,
                autofocus: true,
                autocorrect: false,
                maxLength: TextLimits.address,
                buildCounter: nearLimitCounter,
                decoration: InputDecoration(labelText: l10n.joinLinkLabel),
                onSubmitted: (text) =>
                    context.read<JoinSpaceCubit>().look(text),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: ListenableBuilder(
                  listenable: _link,
                  builder: (context, _) => FilledButton(
                    onPressed: state.busy || joinTokenOf(_link.text) == null
                        ? null
                        : () => context.read<JoinSpaceCubit>().look(_link.text),
                    child: state.busy
                        ? const ButtonLoadingIndicator()
                        : Text(l10n.joinContinue),
                  ),
                ),
              ),
            ] else ...[
              Text(
                Sharing.of(context)
                    .textsFor(context, preview.kind)
                    .invites(_inviterOf(l10n, preview)),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                preview.role == SpaceRole.editor
                    ? Sharing.of(context)
                          .textsFor(context, preview.kind)
                          .asEditor
                    : Sharing.of(context)
                          .textsFor(context, preview.kind)
                          .asViewer,
              ),
              const SizedBox(height: 16),
              if (state.joined)
                Text(Sharing.of(context).textsFor(context, preview.kind).joined)
              else if (preview.member)
                Text(l10n.joinAlreadyMember)
              else if (!preview.byEmail)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton(
                    onPressed: state.busy
                        ? null
                        : () => context.read<JoinSpaceCubit>().join(),
                    child: state.busy
                        ? const ButtonLoadingIndicator()
                        : Text(l10n.joinAction),
                  ),
                )
              else if (state.request == null) ...[
                Text(l10n.joinEmailHint),
                const SizedBox(height: 8),
                TextField(
                  controller: _address,
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  maxLength: TextLimits.emailAddress,
                  buildCounter: nearLimitCounter,
                  decoration: InputDecoration(
                    labelText: l10n.shareInviteAddress,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: ListenableBuilder(
                    listenable: _address,
                    builder: (context, _) => FilledButton(
                      onPressed: state.busy || _address.text.trim().isEmpty
                          ? null
                          : () => context.read<JoinSpaceCubit>().sendCode(
                              _address.text,
                              language: language,
                            ),
                      child: state.busy
                          ? const ButtonLoadingIndicator()
                          : Text(l10n.joinSendCode),
                    ),
                  ),
                ),
              ] else ...[
                Text(l10n.joinCodeSent(state.address ?? '')),
                const SizedBox(height: 8),
                TextField(
                  controller: _code,
                  autofocus: true,
                  autocorrect: false,
                  maxLength: TextLimits.name,
                  buildCounter: nearLimitCounter,
                  decoration: InputDecoration(labelText: l10n.joinCodeLabel),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () => context.read<JoinSpaceCubit>().sendCode(
                              state.address ?? '',
                              language: language,
                            ),
                      child: Text(l10n.joinSendCode),
                    ),
                    const SizedBox(width: 8),
                    ListenableBuilder(
                      listenable: _code,
                      builder: (context, _) => FilledButton(
                        onPressed: state.busy || _code.text.trim().isEmpty
                            ? null
                            : () => context.read<JoinSpaceCubit>().join(
                                code: _code.text,
                              ),
                        child: state.busy
                            ? const ButtonLoadingIndicator()
                            : Text(l10n.joinAction),
                      ),
                    ),
                  ],
                ),
              ],
            ],
            if (problem != null) ...[
              const SizedBox(height: 8),
              Text(
                problem,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Who invites, as the preview names them.
String _inviterOf(HalkyonAppLocalizations l10n, SpaceJoinPreview preview) =>
    switch ((preview.inviterName, preview.inviterHandle)) {
      ('', final handle?) => '@$handle',
      (final name, final handle?) => '$name (@$handle)',
      (final name, null) when name.isNotEmpty => name,
      _ => l10n.joinSomeone,
    };

/// What went wrong last, in words; null for nothing.
String? _problemText(
  HalkyonAppLocalizations l10n,
  SharingTexts texts,
  JoinSpaceState state,
) {
  if (state.unreachable) {
    return l10n.shareMembersUnreachable;
  }
  return switch (state.problem) {
    null => null,
    SpaceRefusal.notFound => l10n.joinNotFound,
    SpaceRefusal.wrongCode => l10n.joinWrongCode,
    SpaceRefusal.codeExpired => l10n.joinCodeExpired,
    SpaceRefusal.otherAddress => l10n.joinOtherAddress,
    SpaceRefusal.notAnAddress => l10n.shareRefusedNotAnAddress,
    SpaceRefusal.tooManyMails => l10n.shareRefusedTooManyMails,
    SpaceRefusal.mailFailed => l10n.shareRefusedMailFailed,
    SpaceRefusal.unavailable => texts.refusedUnavailable,
    SpaceRefusal.notAllowed ||
    SpaceRefusal.noSuchHandle ||
    SpaceRefusal.alreadyMember ||
    SpaceRefusal.ownerRole ||
    SpaceRefusal.self ||
    SpaceRefusal.nextOwnerNeeded ||
    SpaceRefusal.lastMember ||
    SpaceRefusal.agentOwner ||
    SpaceRefusal.handleNeeded => l10n.shareRefusedNotAllowed,
  };
}
