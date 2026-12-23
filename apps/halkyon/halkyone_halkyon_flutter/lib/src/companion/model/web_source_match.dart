import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';

/// The web source among [sources] a page at [address] belongs to (Halkyon's
/// ADR 0047, D3, as the developer chose on 23 Nov 2026): the one whose
/// address the page's starts with, on the same site (its host whatever its
/// case, with or without `www.`) and in the same folder or one below, the
/// longest; null while none does. The sidebar suggests it, the person
/// confirms or picks another.
PdfSource? suggestedSource(List<PdfSource> sources, String address) {
  final page = Uri.tryParse(address);
  if (page == null) {
    return null;
  }
  PdfSource? best;
  var bestLength = -1;
  for (final source in sources) {
    final at = switch (source.content) {
      PdfSourceContent(kind: FileKind.web, :final address?) => Uri.tryParse(
        address,
      ),
      _ => null,
    };
    if (at == null || _host(at) != _host(page)) {
      continue;
    }
    final folder = _folderPath(at.path);
    if ('${page.path}/'.startsWith(folder) && folder.length > bestLength) {
      best = source;
      bestLength = folder.length;
    }
  }
  return best;
}

/// Where a new web source made from the page at [address] starts: the
/// page's folder, without its query or fragment.
String sourceAddressOf(String address) {
  final page = Uri.parse(address);
  final path = page.path.isEmpty
      ? '/'
      : page.path.substring(0, page.path.lastIndexOf('/') + 1);
  return page
      .replace(path: path, query: '', fragment: '')
      .toString()
      .replaceAll(
        RegExp(r'[?#]+$'),
        '',
      );
}

String _host(Uri uri) {
  final host = uri.host.toLowerCase();
  return host.startsWith('www.') ? host.substring(4) : host;
}

/// [path] as a folder: ending in `/`, so that `/books/go` holds
/// `/books/go/1` but not `/books/gopher`.
String _folderPath(String path) => path.endsWith('/') ? path : '$path/';
