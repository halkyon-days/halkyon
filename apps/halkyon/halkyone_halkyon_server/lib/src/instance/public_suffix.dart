import 'dart:convert';
import 'dart:io';

/// Mozilla's Public Suffix List (publicsuffix.org, MPL 2.0): which ending of
/// a host name is a public suffix, under which anyone may register a name
/// (`eu`, `co.uk`, and private ones such as `duckdns.org` or `github.io`), so
/// the domain registered for a host can be told: `halkyon.eu` of
/// `learn.halkyon.eu`, `example.co.uk` of `learn.example.co.uk`. The list is
/// kept in the server's `data/` folder, the file as published; update it by
/// fetching it anew from https://publicsuffix.org/list/public_suffix_list.dat.
class PublicSuffixList {
  /// The rules of [list], in the list's own format: a rule a line, `*.`
  /// before a wildcard, `!` before an exception, comments after `//`.
  PublicSuffixList.parse(String list) {
    for (final line in const LineSplitter().convert(list)) {
      final rule = line.trim().split(RegExp(r'\s')).first.toLowerCase();
      if (rule.isEmpty || rule.startsWith('//')) {
        continue;
      }
      if (rule.startsWith('!')) {
        _exceptions.add(rule.substring(1));
      } else if (rule.startsWith('*.')) {
        _wildcards.add(rule.substring(2));
      } else {
        _rules.add(rule);
      }
    }
  }

  /// The list in the server's `data/` folder, relative to where it runs
  /// (the server package, or the image's `/app`).
  factory PublicSuffixList.read() => PublicSuffixList.parse(
    File('data/public_suffix_list.dat').readAsStringSync(),
  );

  final _rules = <String>{};
  final _wildcards = <String>{};
  final _exceptions = <String>{};

  /// The domain registered for [host]: its public suffix and one label
  /// before it, as the list's algorithm says (an exception wins, else the
  /// longest rule, else the last label alone); null for a host that is a
  /// public suffix itself, a single name such as `localhost`, or an
  /// address.
  String? registrableDomain(String host) {
    final name = host.toLowerCase();
    if (name.isEmpty ||
        name.contains(':') ||
        RegExp(r'^[0-9.]+$').hasMatch(name)) {
      return null;
    }
    final labels = name.split('.');
    String from(int index) => labels.sublist(index).join('.');
    int? afterException;
    for (var index = 0; index < labels.length; index++) {
      if (_exceptions.contains(from(index))) {
        afterException = index + 1;
        break;
      }
    }
    var suffixStart = afterException ?? labels.length - 1;
    if (afterException == null) {
      for (var index = 0; index < labels.length; index++) {
        if (_rules.contains(from(index)) ||
            (index + 1 < labels.length &&
                _wildcards.contains(from(index + 1)))) {
          suffixStart = index;
          break;
        }
      }
    }
    return suffixStart == 0 ? null : from(suffixStart - 1);
  }
}
