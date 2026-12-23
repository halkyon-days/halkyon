import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/bloc/music_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/jellyfin_client.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the music screen over [context]'s.
Future<void> openMusicScreen(BuildContext context) {
  final person = PersonScope.of<TaygetePerson>(context);
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) => MusicCubit(person.music!)..open(),
        child: MusicScreen(kept: person.keptMusic),
      ),
    ),
  );
}

/// Music from Jellyfin on this phone (ADR 0030, D47): signing in to the
/// person's server, with Quick Connect where it has it, else a password;
/// then their playlists, marked for running.
class const MusicScreen({
  /// What the phone keeps of the marked playlists.
  final MusicDownloads? kept,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<MusicCubit, MusicState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(l10n.musicTitle)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: switch (state.step) {
                MusicStep.opening ||
                MusicStep.finding ||
                MusicStep.signingIn => const AppLoadingIndicator(),
                MusicStep.address => _Address(failure: state.failure),
                MusicStep.quickConnect => _QuickConnect(state: state),
                MusicStep.password => _Password(state: state),
                MusicStep.signedIn => _Playlists(state: state, kept: kept),
              },
            ),
          ),
        ),
      ),
    );
  }
}

String _failureText(AppLocalizations l10n, MusicFailure failure) =>
    switch (failure) {
      MusicFailure.badAddress => l10n.musicBadAddress,
      MusicFailure.inClear => l10n.musicInClear,
      MusicFailure.unreachable => l10n.musicUnreachable,
      MusicFailure.notJellyfin => l10n.musicNotJellyfin,
      MusicFailure.refused => l10n.musicRefused,
      MusicFailure.expired => l10n.musicCodeExpired,
      MusicFailure.failed => l10n.musicFailed,
    };

class const _Address({final MusicFailure? failure}) extends StatefulWidget {
  @override
  State<_Address> createState() => _AddressState();
}

class _AddressState() extends State<_Address> {
  final _address = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _find() => context.read<MusicCubit>().find(_address.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failure = widget.failure;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l10n.musicIntro),
        const SizedBox(height: 16),
        TextField(
          controller: _address,
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => _find(),
          decoration: InputDecoration(
            labelText: l10n.musicServer,
            hintText: 'jellyfin.example.org',
            errorText: failure == null ? null : _failureText(l10n, failure),
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton(onPressed: _find, child: Text(l10n.musicConnect)),
        ),
      ],
    );
  }
}

class const _QuickConnect({required final MusicState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = state.code;
    final failure = state.failure;
    MusicCubit cubit() => context.read<MusicCubit>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l10n.musicQuickConnect(state.server!.name)),
        const SizedBox(height: 24),
        if (code != null) ...[
          Center(
            child: SelectableText(
              code,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
        ] else if (failure != null) ...[
          Text(_failureText(l10n, failure)),
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: () => cubit().newCode(),
              child: Text(l10n.musicNewCode),
            ),
          ),
        ],
        const SizedBox(height: 24),
        OverflowBar(
          alignment: MainAxisAlignment.end,
          spacing: 8,
          children: [
            TextButton(
              onPressed: () => cubit().back(),
              child: Text(l10n.musicBack),
            ),
            TextButton(
              onPressed: () => cubit().usePassword(),
              child: Text(l10n.musicUsePassword),
            ),
          ],
        ),
      ],
    );
  }
}

class const _Password({required final MusicState state})
    extends StatefulWidget {
  @override
  State<_Password> createState() => _PasswordState();
}

class _PasswordState() extends State<_Password> {
  final _name = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  void _signIn() =>
      context.read<MusicCubit>().signIn(_name.text.trim(), _password.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failure = widget.state.failure;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l10n.musicPasswordIntro(widget.state.server!.name)),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username],
          decoration: InputDecoration(labelText: l10n.musicUserName),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _password,
          obscureText: true,
          textInputAction: TextInputAction.go,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _signIn(),
          decoration: InputDecoration(
            labelText: l10n.musicPassword,
            errorText: failure == null ? null : _failureText(l10n, failure),
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        OverflowBar(
          alignment: MainAxisAlignment.end,
          spacing: 8,
          children: [
            TextButton(
              onPressed: () => context.read<MusicCubit>().back(),
              child: Text(l10n.musicBack),
            ),
            FilledButton(onPressed: _signIn, child: Text(l10n.musicSignIn)),
          ],
        ),
      ],
    );
  }
}

class const _Playlists({
  required final MusicState state,
  final MusicDownloads? kept,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = state.settings;
    final playlists = state.playlists;
    final failure = state.failure;
    MusicCubit cubit() => context.read<MusicCubit>();
    return ListView(
      children: [
        ListTile(
          leading: const Icon(LucideIcons.server),
          title: Text(settings.serverName ?? '${settings.address}'),
          subtitle: Text(l10n.musicSignedInAs(settings.userName ?? '')),
          trailing: TextButton(
            onPressed: () => cubit().signOut(),
            child: Text(l10n.musicSignOut),
          ),
        ),
        const Divider(),
        ListTile(
          title: DefaultTextStyle.merge(
            style: Theme.of(context).textTheme.titleSmall,
            child: ExplainedTitle(
              l10n.musicPlaylists,
              help: l10n.musicPlaylistsHint,
            ),
          ),
        ),
        if (failure != null)
          ListTile(
            title: Text(_failureText(l10n, failure)),
            trailing: TextButton(
              onPressed: () => cubit().loadPlaylists(),
              child: Text(l10n.musicRetry),
            ),
          )
        else if (playlists == null)
          const Padding(
            padding: EdgeInsets.all(16),
            child: AppLoadingIndicator(),
          )
        else if (playlists.isEmpty)
          ListTile(subtitle: Text(l10n.musicNoPlaylists)),
        if (kept case final kept? when settings.playlists.isNotEmpty)
          _Kept(kept: kept),
        SwitchListTile(
          secondary: const Icon(LucideIcons.fileAudio),
          title: ExplainedTitle(l10n.musicSmaller, help: l10n.musicSmallerHint),
          value: settings.smaller,
          onChanged: (on) => cubit().keepSmaller(on: on),
        ),
        for (final playlist in playlists ?? const <JellyfinPlaylist>[])
          CheckboxListTile(
            title: Text(playlist.name),
            subtitle: Text(l10n.musicTracks(playlist.tracks)),
            value: settings.playlists.containsKey(playlist.id),
            onChanged: (on) => cubit().mark(playlist, on: on ?? false),
          ),
      ],
    );
  }
}

/// What the phone keeps of the marked playlists, and deleting it.
class const _Kept({required final MusicDownloads kept})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return ValueListenableBuilder(
      valueListenable: kept.kept,
      builder: (context, music, _) => ListTile(
        leading: const Icon(LucideIcons.hardDriveDownload),
        title: Text(l10n.musicKept),
        subtitle: Text(switch (music) {
          KeptMusic(waiting: true) => l10n.musicKeptWaiting(
            music.downloaded,
            music.tracks.length,
          ),
          KeptMusic(loading: true) => l10n.musicKeptLoading(
            music.downloaded,
            music.tracks.length,
          ),
          _ => l10n.musicKeptDone(
            music.downloaded,
            NumberFormat('0.0', locale).format(music.bytes / 1000000),
            music.withTempo,
          ),
        }),
        trailing: TextButton(
          onPressed: () => _delete(context, l10n),
          child: Text(l10n.musicKeptDelete),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, AppLocalizations l10n) async {
    final cubit = context.read<MusicCubit>();
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.musicKeptDeleteTitle),
        content: Text(l10n.musicKeptDeleteText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.musicKeptDelete),
          ),
        ],
      ),
    );
    if (sure ?? false) {
      cubit.unmarkAll();
    }
  }
}
