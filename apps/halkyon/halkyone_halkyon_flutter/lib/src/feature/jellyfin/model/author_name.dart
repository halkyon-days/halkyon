/// What [name] is listed by: the last name first, as a catalogue has it
/// ("Knuth, Donald E."), with the particles that belong to it ("van Rossum,
/// Guido") and what follows it ("King, Martin Luther, Jr."). A name of one
/// part, one written last name first already, and one in a script that
/// writes it so (村上 春樹) stay as they are.
String authorByLastName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length < 2 || name.contains(',') || _lastFirst.hasMatch(name)) {
    return parts.join(' ');
  }
  var end = parts.length;
  while (end > 2 && _suffixes.contains(_plain(parts[end - 1]))) {
    end--;
  }
  var last = end - 1;
  while (last > 1 && _particles.contains(parts[last - 1])) {
    last--;
  }
  return [
    '${parts.sublist(last, end).join(' ')}, ${parts.sublist(0, last).join(' ')}',
    if (end < parts.length) parts.sublist(end).join(' '),
  ].join(', ');
}

String _plain(String part) => part.toLowerCase().replaceAll('.', '');

/// Chinese, Japanese and Korean.
final _lastFirst = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}]',
  unicode: true,
);

const _suffixes = {'jr', 'sr', 'ii', 'iii', 'iv', 'phd', 'md'};

/// Written small, as these are where they belong to the last name.
const _particles = {
  'da', 'de', 'del', 'della', 'den', 'der', 'di', 'do', 'dos', 'du', 'la', //
  'le', 'ten', 'ter', 'van', 'vom', 'von', 'zu', 'zum', 'zur',
};
