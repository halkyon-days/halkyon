import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/file_size.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/bloc/device_dictionary_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/device_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Provides a [DeviceDictionaryCubit] on the device's dictionaries to
/// [child].
class const _WithCubit({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        DeviceDictionaryCubit(Dependencies.of(context).deviceDictionaries),
    child: child,
  );
}

/// The Watch screen's offer to download Japanese's dictionaries onto the
/// device (ADR 0012), made once per device: for a [dictionary] the download
/// would serve, until the person answered, then how far the download has
/// come once they agreed. [onReady] runs once the dictionaries are in, so
/// the lines are cut anew.
class const DeviceDictionaryOffer({
  super.key,
  required final Dictionary dictionary,
  required final VoidCallback onReady,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _WithCubit(
    child: _Offer(dictionary: dictionary, onReady: onReady),
  );
}

class const _Offer({
  required final Dictionary dictionary,
  required final VoidCallback onReady,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<DeviceDictionaryCubit, DeviceDictionaryState>(
      listenWhen: (before, now) =>
          before.dictionaries.installed == null &&
              now.dictionaries.installed != null ||
          !before.dictionaries.failed && now.dictionaries.failed,
      listener: (context, view) {
        final ready = view.dictionaries.installed != null;
        if (ready) {
          onReady();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ready ? l10n.deviceDictionaryReady : l10n.deviceDictionaryFailed,
            ),
          ),
        );
      },
      builder: (context, view) {
        final dictionaries = view.dictionaries;
        final size = view.offeredSize;
        if (dictionaries.installed != null || !view.offersFor(dictionary)) {
          return const SizedBox.shrink();
        }
        if (dictionaries.progress case final progress?) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DeviceDictionaryProgressView(progress: progress),
          );
        }
        if (dictionaries.asked || size == null) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Card.outlined(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.deviceDictionaryOfferTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.deviceDictionaryOfferBody(
                      formatFileSize(l10n, size),
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => context
                            .read<DeviceDictionaryCubit>()
                            .answer(agreed: false),
                        child: Text(l10n.deviceDictionaryOfferLater),
                      ),
                      FilledButton.tonal(
                        onPressed: () => context
                            .read<DeviceDictionaryCubit>()
                            .answer(agreed: true),
                        child: Text(l10n.deviceDictionaryOfferDownload),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// How far a download of the dictionaries has come: a bar, and how many
/// bytes of how many, or that they are being set up.
class const DeviceDictionaryProgressView({
  super.key,
  required final DeviceDictionaryProgress progress,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(
          value: progress.preparing || progress.total == 0
              ? null
              : progress.received / progress.total,
        ),
        const SizedBox(height: 4),
        Text(
          progress.preparing
              ? l10n.deviceDictionaryPreparing
              : l10n.deviceDictionaryDownloading(
                  formatFileSize(l10n, progress.received),
                  formatFileSize(l10n, progress.total),
                ),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Settings' card for the dictionaries on this device: what they are for,
/// and one row a language, its name at the start and downloading, the
/// download's progress or removing at the end, so the languages to come
/// line up beneath (the developer's review of 4 Nov 2026). Japanese's alone
/// for now. Shown where the instance offers them or the device holds them.
class const DeviceDictionarySettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const _WithCubit(child: _SettingsCard());
}

class const _SettingsCard() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final view = context.watch<DeviceDictionaryCubit>().state;
    final dictionaries = view.dictionaries;
    if (dictionaries.installed == null &&
        view.offeredSize == null &&
        dictionaries.progress == null) {
      return const SizedBox.shrink();
    }
    final rows = [_LanguageRow(language: l10n.languageJapanese, view: view)];
    return Padding(
      // As Settings spaces its cards; none while it is hidden.
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              l10n.settingsDeviceDictionaryTitle,
              help: [(name: null, text: l10n.settingsDeviceDictionaryAbout)],
            ),
            for (final row in rows) ...[const SizedBox(height: 8), row],
          ],
        ),
      ),
    );
  }
}

/// A language's dictionaries on Settings' card: its name, with what the
/// device holds or that the download failed beneath, and at the end its
/// action: Download with its size, the download's progress, or Remove.
class const _LanguageRow({
  required final String language,
  required final DeviceDictionaryState view,
}) extends StatelessWidget {
  /// How wide the download's progress is at the row's end.
  static const _progressWidth = 180.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dictionaries = view.dictionaries;
    final installed = dictionaries.installed;
    final progress = dictionaries.progress;
    final note = switch ((progress, installed)) {
      (null, final installed?) => (
        l10n.settingsDeviceDictionaryHeld(
          formatFileSize(l10n, installed.bytes),
        ),
        theme.colorScheme.onSurfaceVariant,
      ),
      (null, null) when dictionaries.failed => (
        l10n.settingsDeviceDictionaryFailed,
        theme.colorScheme.error,
      ),
      _ => null,
    };
    final Widget action = switch ((progress, installed, view.offeredSize)) {
      (final progress?, _, _) => SizedBox(
        width: _progressWidth,
        child: DeviceDictionaryProgressView(progress: progress),
      ),
      (null, final installed?, _) => OutlinedButton(
        // Asked first: downloading them again takes a while (the
        // developer's, 27 Nov 2026).
        onPressed: () async {
          final cubit = context.read<DeviceDictionaryCubit>();
          if (await confirmDestructiveAction(
            context,
            title: l10n.settingsDeviceDictionaryRemoveTitle(language),
            message: l10n.settingsDeviceDictionaryRemoveMessage(
              formatFileSize(l10n, installed.bytes),
            ),
            confirmLabel: l10n.settingsDeviceDictionaryRemove,
          )) {
            await cubit.remove();
          }
        },
        child: Text(l10n.settingsDeviceDictionaryRemove),
      ),
      (null, null, _?) => FilledButton.tonal(
        onPressed: () =>
            unawaited(context.read<DeviceDictionaryCubit>().download()),
        // without its size, shown beneath the language (the developer's
        // list of 17 Dec 2026)
        child: Text(l10n.settingsDeviceDictionaryGet),
      ),
      (null, null, null) => const SizedBox.shrink(),
    };
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(language, style: theme.textTheme.bodyLarge),
              if (note case (final text, final color))
                Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(color: color),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        action,
      ],
    );
  }
}
