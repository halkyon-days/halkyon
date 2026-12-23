import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/license_link.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// A studyset's licence, as one dim line at the bottom of its screen:
/// "© 2006 Tae Kim · CC-BY-SA-4.0 ↗", the licence linking to its text where
/// that is known. Nothing shows while the studyset has neither a licence nor
/// a holder nor a year.
class const LicenseFooter({
  /// The studyset's content, holding its licence.
  required final StudysetContent content,

  /// Whether it is centred, at the foot of a screen; else it starts at the
  /// edge, as the lines above it in a sheet do.
  final bool centred = true,
  super.key,
}) extends StatelessWidget {
  /// Whether the footer shows for [content]: with a licence, a holder or a
  /// year.
  static bool shows(StudysetContent content) =>
      (content.license?.trim() ?? '').isNotEmpty ||
      (content.licenseHolder?.trim() ?? '').isNotEmpty ||
      content.licenseYear != null;

  @override
  Widget build(BuildContext context) {
    final license = content.license?.trim() ?? '';
    final holder = content.licenseHolder?.trim() ?? '';
    final year = content.licenseYear;
    if (!shows(content)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // The year sits between the symbol and the holder, as copyright notices
    // put it, and either can stand alone. A holder written as a handle
    // (`@ada`) is a person of the instance: named without the
    // `@`, which the © already stands for, and a link to their profile,
    // so they read apart from a name from elsewhere (Tae Kim).
    final handle = _handle.firstMatch(holder)?.group(1);
    final credit = [
      if (year != null) '$year',
      if (holder.isNotEmpty && handle == null) holder,
    ].join(' ');
    final link = muted?.copyWith(color: theme.colorScheme.primary);
    final url = license.isEmpty ? null : licenseUrl(license);
    // Two lines at most.
    return Padding(
      padding: centred
          ? const EdgeInsets.fromLTRB(16, 4, 16, 10)
          : const EdgeInsets.only(top: 4, bottom: 10),
      child: Text.rich(
        TextSpan(
          children: [
            if (credit.isNotEmpty || handle != null)
              TextSpan(text: '© $credit${credit.isEmpty ? '' : ' '}'),
            if (handle != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: InkWell(
                  onTap: () => showProfileOf(context, handle),
                  child: Text(handle, style: link),
                ),
              ),
            if ((credit.isNotEmpty || handle != null) && license.isNotEmpty)
              const TextSpan(text: '  ·  '),
            if (license.isNotEmpty)
              if (url == null)
                TextSpan(text: license)
              else
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: InkWell(
                    onTap: () => launchUrl(url),
                    child: Text('$license ↗', style: link),
                  ),
                ),
          ],
        ),
        style: muted,
        textAlign: centred ? TextAlign.center : TextAlign.start,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// A holder written as a handle of the instance, `@` and Mastodon's
/// letters, digits and underscores; the handle without its `@`.
final _handle = RegExp(r'^@([A-Za-z0-9_]{1,30})$');
