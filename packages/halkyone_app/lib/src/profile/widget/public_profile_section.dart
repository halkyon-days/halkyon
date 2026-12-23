import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/profile/bloc/profile_handle_cubit.dart';
import 'package:halkyone_app/src/profile/bloc/public_profile_bloc.dart';
import 'package:halkyone_app/src/profile/model/public_profile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's public profile (ADR 0005, rule 2), in the Profile tab: what
/// it is for, and a form of its handle, display name, bio and links that
/// saves as it is written; a way to remove what it shows, making it private
/// with its handle (ADR 0020, D27), until the person publishes. Its
/// heading left out where its screen's title names it ([titled]).
class const PublicProfileSection({final bool titled = true, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        PublicProfileBloc(AppScope.of(context).profiles)
          ..add(const PublicProfileEventStarted()),
    child: _Section(titled: titled),
  );
}

class const _Section({required final bool titled}) extends StatefulWidget {
  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState() extends State<_Section> {
  /// How often the profile was removed here: the form starts afresh each
  /// time, from what is left.
  var _removals = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<PublicProfileBloc, PublicProfileState>(
      // Saving as one writes says so beside the title, not in a message.
      listenWhen: (before, now) =>
          now is PublicProfileStateReady &&
          now.outcome != null &&
          now.outcome != PublicProfileOutcome.saved,
      listener: (context, state) {
        if (state case PublicProfileStateReady(
          outcome: PublicProfileOutcome.removed,
        )) {
          setState(() => _removals++);
        }
        final message = switch (state) {
          PublicProfileStateReady(outcome: PublicProfileOutcome.removed) =>
            l10n.publicProfileRemoved,
          PublicProfileStateReady(
            outcome: PublicProfileOutcome.linksChecked,
            :final profile?,
          ) =>
            l10n.publicProfileLinksChecked(
              profile.links.length,
              profile.verifiedLinks.length,
            ),
          _ => l10n.publicProfileFailed,
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: widget.titled
                    ? Text(
                        l10n.publicProfileTitle,
                        style: theme.textTheme.titleMedium,
                      )
                    : const SizedBox.shrink(),
              ),
              if (state case PublicProfileStateReady(
                :final saving,
                :final outcome,
              ))
                _SaveStatus(
                  saving: saving,
                  saved: outcome == PublicProfileOutcome.saved,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.publicProfileIntro,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          switch (state) {
            PublicProfileStateLoading() => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: AppLoadingIndicator()),
            ),
            PublicProfileStateUnreachable() => Column(
              children: [
                Text(l10n.publicProfileUnreachable),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () => context.read<PublicProfileBloc>().add(
                    const PublicProfileEventStarted(),
                  ),
                  child: Text(l10n.publicProfileRetry),
                ),
              ],
            ),
            PublicProfileStateReady(
              :final profile,
              :final saving,
              :final checkingLinks,
              :final problem,
            ) =>
              _ProfileForm(
                // Kept while the person writes, as saves come back; afresh
                // once a profile is made or removed.
                key: ValueKey((profile != null, _removals)),
                profile: profile,
                saving: saving,
                checkingLinks: checkingLinks,
                problem: problem,
              ),
          },
        ],
      ),
    );
  }
}

/// Whether what was written is being saved, or was.
class const _SaveStatus({required final bool saving, required final bool saved})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = saving
        ? l10n.publicProfileSaving
        : saved
        ? l10n.publicProfileSavedNow
        : null;
    return AnimatedOpacity(
      opacity: text == null ? 0 : 1,
      duration: const Duration(milliseconds: 200),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!saving && saved) ...[
            Icon(LucideIcons.check, size: 16, color: theme.extras.success),
            const SizedBox(width: 4),
          ],
          Text(
            text ?? '',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The profile as a form that saves as it is written (decided 2026-10-12):
/// a field when it is left or Enter is pressed in it (the bio, of several
/// lines, when it is left), a link when removed. The handle is chosen in a
/// dialog that says while typing whether it is free; without a profile,
/// choosing it makes the profile with what is written. Once the person has
/// published, the handle stays.
class const _ProfileForm({
  required final PublicProfile? profile,
  required final bool saving,
  required final bool checkingLinks,
  required final ProfileProblem? problem,
  super.key,
}) extends StatefulWidget {
  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState() extends State<_ProfileForm> {
  late final _displayName = TextEditingController(
    text: widget.profile?.displayName,
  );
  late final _bio = TextEditingController(text: widget.profile?.bio);
  late final _links = [
    for (final link in widget.profile?.links ?? const <String>[])
      TextEditingController(text: link),
  ];

  /// The fields that save when left.
  late final _displayNameFocus = _savingWhenLeft();
  late final _bioFocus = _savingWhenLeft();
  final _linkFocus = <FocusNode>[];

  @override
  void initState() {
    super.initState();
    _linkFocus.addAll([for (final _ in _links) _savingWhenLeft()]);
  }

  FocusNode _savingWhenLeft() {
    final node = FocusNode();
    node.addListener(() {
      if (!node.hasFocus) {
        _saveIfChanged();
      }
    });
    return node;
  }

  @override
  void dispose() {
    for (final controller in [_displayName, _bio, ..._links]) {
      controller.dispose();
    }
    for (final node in [_displayNameFocus, _bioFocus, ..._linkFocus]) {
      node.dispose();
    }
    super.dispose();
  }

  /// What was last sent to be saved, as [_written] puts it; null before.
  String? _sent;

  /// The name, bio and links written, as one string to compare.
  String get _written => [
    _displayName.text.trim(),
    _bio.text.trim(),
    for (final link in _links)
      if (link.text.trim().isNotEmpty) link.text.trim(),
  ].join('\u0000');

  /// Saves what is written, if a profile is there and it differs from what
  /// was last saved or sent to be: Enter in a field also leaves it.
  void _saveIfChanged() {
    final profile = widget.profile;
    if (profile == null || !mounted) {
      return;
    }
    final saved =
        _sent ??
        [
          profile.displayName,
          profile.bio,
          ...profile.links,
        ].join('\u0000');
    if (_written != saved) {
      _save();
    }
  }

  /// Saves what is written, with [handle] if one was chosen.
  void _save({String? handle}) {
    _sent = _written;
    context.read<PublicProfileBloc>().add(
      PublicProfileEventSaved(
        handle: handle,
        displayName: _displayName.text,
        bio: _bio.text,
        links: [for (final link in _links) link.text],
      ),
    );
  }

  Future<void> _chooseHandle() async {
    final current = widget.profile?.handle;
    if (await chooseHandle(context, current: current) case final handle?
        when handle != current && mounted) {
      _save(handle: handle);
    }
  }

  void _removeLink(int index) {
    setState(() {
      _links.removeAt(index).dispose();
      _linkFocus.removeAt(index).dispose();
    });
    _saveIfChanged();
  }

  /// Whether [profile] shows anything removing would take away: with the
  /// handle alone it is private already (ADR 0020, D5).
  static bool _showsSomething(PublicProfile profile) =>
      profile.displayName.isNotEmpty ||
      profile.bio.isNotEmpty ||
      profile.links.isNotEmpty ||
      profile.avatarUrl != null;

  Future<void> _remove() async {
    final l10n = HalkyonAppLocalizations.of(context);
    final bloc = context.read<PublicProfileBloc>();
    if (await confirmDestructiveAction(
      context,
      title: l10n.publicProfileRemoveTitle,
      message: l10n.publicProfileRemoveMessage,
      confirmLabel: l10n.publicProfileRemove,
    )) {
      bloc.add(const PublicProfileEventRemoved());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final profile = widget.profile;
    final fixed = profile?.handleFixed ?? false;
    String? said(Set<ProfileProblem> about) => switch (widget.problem) {
      final problem? when about.contains(problem) => _problemText(
        l10n,
        problem,
      ),
      _ => null,
    };
    final handleProblem = said(ProfileProblem.handleProblems);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Picture(
          profile: profile,
          saving: widget.saving,
          problem: said({ProfileProblem.avatarInvalid}),
        ),
        const SizedBox(height: 16),
        ChevronField(
          label: l10n.publicProfileHandle,
          value: switch (profile) {
            final profile? => '@${profile.handle}',
            null => null,
          },
          placeholder: l10n.publicProfileHandleChoose,
          maxLines: 1,
          onTap: fixed ? null : _chooseHandle,
          helperText: switch (profile) {
            PublicProfile(handleFixed: true) => l10n.publicProfileHandleFixed,
            // Its handle alone is private (ADR 0020, D5), as the instance's
            // `isPublic` has it: nothing published, nothing filled in.
            final profile? when !_showsSomething(profile) =>
              l10n.publicProfileAddressPrivate(profile.address),
            final profile? => l10n.publicProfileAddress(profile.address),
            null => l10n.publicProfileHandleFirst,
          },
          errorText: handleProblem,
        ),
        const SizedBox(height: 16),
        TextField(
          maxLength: PublicProfile.maxDisplayNameLength,
          buildCounter: nearLimitCounter,
          controller: _displayName,
          focusNode: _displayNameFocus,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _saveIfChanged(),
          decoration: InputDecoration(
            labelText: l10n.publicProfileDisplayName,
            hintText: l10n.publicProfileDisplayNameHint,
            errorText: said({ProfileProblem.displayNameTooLong}),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          maxLength: PublicProfile.maxBioLength,
          buildCounter: nearLimitCounter,
          controller: _bio,
          focusNode: _bioFocus,
          minLines: 3,
          maxLines: null,
          decoration: InputDecoration(
            labelText: l10n.publicProfileBio,
            errorText: said({ProfileProblem.bioTooLong}),
          ),
        ),
        const SizedBox(height: 24),
        Text(l10n.publicProfileLinks, style: theme.textTheme.titleMedium),
        Text(
          said({ProfileProblem.tooManyLinks, ProfileProblem.linkInvalid}) ??
              l10n.publicProfileLinksHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color:
                widget.problem == ProfileProblem.tooManyLinks ||
                    widget.problem == ProfileProblem.linkInvalid
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (profile?.pageUrl case final page?) _ProfilePage(url: page),
        const SizedBox(height: 8),
        for (final (i, link) in _links.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    maxLength: PublicProfile.maxLinkLength,
                    buildCounter: nearLimitCounter,
                    controller: link,
                    focusNode: _linkFocus[i],
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    onSubmitted: (_) => _saveIfChanged(),
                    decoration: InputDecoration(
                      hintText: l10n.publicProfileLinkHint,
                      isDense: true,
                    ),
                  ),
                ),
                if (profile?.verifiedLinks.contains(link.text.trim()) ?? false)
                  Tooltip(
                    message: l10n.publicProfileLinkVerified,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Icon(
                        LucideIcons.badgeCheck,
                        size: 20,
                        color: theme.colorScheme.primary,
                        semanticLabel: l10n.publicProfileLinkVerified,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: l10n.publicProfileRemoveLink,
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => _removeLink(i),
                ),
              ],
            ),
          ),
        if (_links.length < PublicProfile.maxLinks)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () {
                final focus = _savingWhenLeft();
                setState(() {
                  _links.add(TextEditingController());
                  _linkFocus.add(focus);
                });
                // Into the new field, once it is there.
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => focus.requestFocus(),
                );
              },
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.publicProfileAddLink),
            ),
          ),
        if (profile != null && profile.links.isNotEmpty) ...[
          if (said({ProfileProblem.tooManyLinkChecks}) case final problem?)
            Text(
              problem,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: widget.saving || widget.checkingLinks
                  ? null
                  : () => context.read<PublicProfileBloc>().add(
                      const PublicProfileEventLinksChecked(),
                    ),
              icon: widget.checkingLinks
                  ? const ButtonLoadingIndicator()
                  : const Icon(LucideIcons.badgeCheck, size: 18),
              label: Text(l10n.publicProfileCheckLinks),
            ),
          ),
        ],
        if (profile != null && !fixed && _showsSomething(profile)) ...[
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: widget.saving ? null : _remove,
              child: Text(l10n.publicProfileRemove),
            ),
          ),
        ],
      ],
    );
  }
}

/// Asks for a handle in a dialog, saying while it is typed whether it
/// could be the person's ([ProfileHandleCubit]); completes with the one
/// chosen, or null when the person cancels. [current] is the person's own
/// handle, if they have one.
Future<String?> chooseHandle(BuildContext context, {required String? current}) {
  final profiles = AppScope.of(context).profiles;
  return showDialog<String>(
    context: context,
    builder: (context) => BlocProvider(
      create: (context) => ProfileHandleCubit(profiles, current: current),
      child: _HandleDialog(current: current),
    ),
  );
}

class const _HandleDialog({required final String? current})
    extends StatefulWidget {
  @override
  State<_HandleDialog> createState() => _HandleDialogState();
}

class _HandleDialogState() extends State<_HandleDialog> {
  late final _handle = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<ProfileHandleCubit>().state;
    // The instance decides when it couldn't be asked.
    final choosable =
        state.handle.isNotEmpty &&
        state.handle != widget.current &&
        (state.check == ProfileHandleCheck.free ||
            state.check == ProfileHandleCheck.unknown);
    void choose() => Navigator.of(context).pop(state.handle);
    return AlertDialog(
      title: Text(
        widget.current == null
            ? l10n.publicProfileHandleChooseTitle
            : l10n.publicProfileHandleChangeTitle,
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.publicProfileHandleDialogText),
            const SizedBox(height: 16),
            TextField(
              controller: _handle,
              autofocus: true,
              maxLength: PublicProfile.maxHandleLength,
              buildCounter: nearLimitCounter,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onChanged: (handle) =>
                  context.read<ProfileHandleCubit>().typed(handle),
              onSubmitted: (_) => choosable ? choose() : null,
              decoration: requiredDecoration(
                context,
                InputDecoration(
                  labelText: l10n.publicProfileHandle,
                  hintText: l10n.publicProfileHandleHint,
                  prefixText: '@',
                  errorText: switch (state) {
                    ProfileHandleState(
                      check: ProfileHandleCheck.refused,
                      :final problem?,
                    ) =>
                      _problemText(l10n, problem),
                    _ => null,
                  },
                  helperText: switch (state.check) {
                    ProfileHandleCheck.checking =>
                      l10n.publicProfileHandleChecking,
                    ProfileHandleCheck.free => l10n.publicProfileHandleFree(
                      state.handle,
                    ),
                    ProfileHandleCheck.none when state.handle.isNotEmpty =>
                      l10n.publicProfileHandleYours,
                    _ => null,
                  },
                  helperStyle: state.check == ProfileHandleCheck.free
                      ? theme.textTheme.bodySmall?.copyWith(
                          color: theme.extras.success,
                        )
                      : null,
                ),
                missing: state.handle.trim().isEmpty,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: choosable ? choose : null,
          child: Text(
            widget.current == null
                ? l10n.publicProfileHandleConfirmChoose
                : l10n.publicProfileHandleConfirmChange,
          ),
        ),
      ],
    );
  }
}

/// The avatar, round, with ways to choose another or remove it; once the
/// profile is saved, as an avatar needs a profile to show on.
class const _Picture({
  required final PublicProfile? profile,
  required final bool saving,
  required final String? problem,
}) extends StatelessWidget {
  Future<void> _choose(BuildContext context) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final bloc = context.read<PublicProfileBloc>();
    final picked = await AppScope.of(context).files.pick(
      label: l10n.publicProfilePictureType,
      extensions: const ['png', 'jpg', 'jpeg', 'webp', 'gif'],
    );
    if (picked != null) {
      bloc.add(PublicProfileEventAvatarChosen(picked.bytes));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final profile = this.profile;
    final url = profile?.avatarUrl;
    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          child: ClipOval(
            child: url == null
                ? Icon(
                    LucideIcons.user,
                    color: theme.colorScheme.onSurfaceVariant,
                  )
                : Image.network(
                    url,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    semanticLabel: l10n.publicProfilePicture,
                    errorBuilder: (context, _, _) => Icon(
                      LucideIcons.user,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: profile == null
              ? Text(
                  l10n.publicProfilePictureLater,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: saving ? null : () => _choose(context),
                          icon: const Icon(LucideIcons.image, size: 18),
                          label: Text(l10n.publicProfileChoosePicture),
                        ),
                        if (url != null)
                          TextButton(
                            onPressed: saving
                                ? null
                                : () => context.read<PublicProfileBloc>().add(
                                    const PublicProfileEventAvatarRemoved(),
                                  ),
                            child: Text(l10n.publicProfileRemovePicture),
                          ),
                      ],
                    ),
                    if (problem case final problem?)
                      Text(
                        problem,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

String _problemText(
  HalkyonAppLocalizations l10n,
  ProfileProblem problem,
) => switch (problem) {
  ProfileProblem.handleInvalid => l10n.profileProblemHandleInvalid,
  ProfileProblem.handleReserved => l10n.profileProblemHandleReserved,
  ProfileProblem.handleTaken => l10n.profileProblemHandleTaken,
  ProfileProblem.published => l10n.profileProblemPublished,
  ProfileProblem.displayNameTooLong => l10n.profileProblemDisplayNameTooLong,
  ProfileProblem.bioTooLong => l10n.profileProblemBioTooLong,
  ProfileProblem.tooManyLinks => l10n.profileProblemTooManyLinks,
  ProfileProblem.linkInvalid => l10n.profileProblemLinkInvalid,
  ProfileProblem.avatarInvalid => l10n.profileProblemAvatarInvalid,
  ProfileProblem.tooManyLinkChecks => l10n.profileProblemTooManyLinkChecks,
  ProfileProblem.tooManyHandleChecks => l10n.profileProblemTooManyHandleChecks,
};

/// The profile's page on the web, to link back to, with a way to copy its
/// address, and what linking back to it does (ADR 0011).
class const _ProfilePage({required final String url}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: CutText(
              l10n.publicProfilePage(
                url.replaceFirst(RegExp('^https?://'), ''),
              ),
              style: theme.textTheme.bodyMedium,
              maxLines: 2,
            ),
          ),
          // What linking back does, behind its question mark (decided
          // 3 Nov 2026).
          HelpButton(l10n.publicProfileVerifyHint),
          IconButton(
            tooltip: l10n.publicProfilePageCopy,
            icon: const Icon(LucideIcons.copy, size: 18),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: url));
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text(l10n.publicProfilePageCopied)),
                );
            },
          ),
        ],
      ),
    );
  }
}
