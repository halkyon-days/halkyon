import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/search_engine.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Settings' Web search card: whether this device searches the web from
/// the app, off unless the person turns it on (decided 2026-10-10); once
/// on, which search engine a search uses. No AI assistant since ADR 0022.
class const AssistantSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.watch<DeviceSettingsBloc>().state;
    final on = settings.assistant;
    final engine = SearchEngine.byName(settings.searchEngine);
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            l10n.settingsAssistant,
            help: [
              (
                name: l10n.settingsAskAssistant,
                text: l10n.settingsAskAssistantSubtitle,
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsAskAssistant),
            value: on,
            onChanged: (on) => context.read<DeviceSettingsBloc>().add(
              DeviceSettingsEventAssistantChosen(on),
            ),
          ),
          if (on) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.globe),
              title: Text(l10n.settingsSearchEngine),
              subtitle: Text(
                engine == SearchEngine.custom
                    ? settings.customSearchUrl ?? l10n.searchEngineCustom
                    : searchEngineName(l10n, engine),
              ),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () => unawaited(_chooseEngine(context, settings)),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _chooseEngine(
    BuildContext context,
    DeviceSettings settings,
  ) async {
    final bloc = context.read<DeviceSettingsBloc>();
    final chosen = await showAdaptiveSheet<(SearchEngine, String?)>(
      context,
      builder: (context) => _EngineSheet(
        engine: SearchEngine.byName(settings.searchEngine),
        customUrl: settings.customSearchUrl,
      ),
    );
    if (chosen case (final engine, final customUrl)) {
      bloc.add(
        DeviceSettingsEventSearchEngineChosen(
          engine == SearchEngine.platformDefault ? null : engine.name,
          customUrl: customUrl,
        ),
      );
    }
  }
}

/// What [engine] is called in the list.
String searchEngineName(AppLocalizations l10n, SearchEngine engine) =>
    switch (engine) {
      SearchEngine.device => l10n.searchEngineDevice,
      SearchEngine.brave => 'Brave Search',
      SearchEngine.ecosia => 'Ecosia',
      SearchEngine.duckDuckGo => 'DuckDuckGo',
      SearchEngine.startpage => 'Startpage',
      SearchEngine.qwant => 'Qwant',
      SearchEngine.google => 'Google',
      SearchEngine.bing => 'Bing',
      SearchEngine.custom => l10n.searchEngineCustom,
    };

/// The engines this platform offers, the chosen one marked; your own
/// address takes one with `%s` where the question goes. Closes with the
/// choice.
class const _EngineSheet({
  required final SearchEngine engine,
  required final String? customUrl,
}) extends StatefulWidget {
  @override
  State<_EngineSheet> createState() => _EngineSheetState();
}

class _EngineSheetState() extends State<_EngineSheet> {
  late var _engine = widget.engine;
  late final _url = TextEditingController(text: widget.customUrl ?? '');

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _choose(SearchEngine engine) {
    if (engine == SearchEngine.custom) {
      setState(() => _engine = engine);
    } else {
      Navigator.of(context).pop((engine, null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final valid = SearchEngine.validTemplate(_url.text.trim());
    return SheetScaffold(
      title: l10n.settingsSearchEngine,
      body: RadioGroup<SearchEngine>(
        groupValue: _engine,
        onChanged: (engine) => _choose(engine!),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final engine in SearchEngine.values)
              if (engine.availableHere)
                RadioListTile<SearchEngine>(
                  value: engine,
                  title: Text(searchEngineName(l10n, engine)),
                ),
            if (_engine == SearchEngine.custom)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  maxLength: TextLimits.address,
                  buildCounter: nearLimitCounter,
                  controller: _url,
                  autofocus: true,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setState(() {}),
                  decoration: requiredDecoration(
                    context,
                    InputDecoration(
                      hintText: l10n.searchEngineCustomHint,
                      errorText: _url.text.trim().isEmpty || valid
                          ? null
                          : l10n.searchEngineCustomInvalid,
                    ),
                    missing: _url.text.trim().isEmpty,
                  ),
                ),
              ),
          ],
        ),
      ),
      footer: _engine == SearchEngine.custom
          ? Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: valid
                    ? () => Navigator.of(
                        context,
                      ).pop((SearchEngine.custom, _url.text.trim()))
                    : null,
                child: Text(l10n.searchEngineCustomSave),
              ),
            )
          : null,
    );
  }
}
