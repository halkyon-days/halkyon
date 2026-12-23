/// The languages code blocks are offered in (Halkyon's ADR 0062, D1), by the
/// name a Markdown fence usually gives them, as `codeLanguageKey` keeps it:
/// each with its name as shown, in their order there.
const codeLanguages = {
  'bash': 'Bash',
  'c': 'C',
  'csharp': 'C#',
  'cpp': 'C++',
  'css': 'CSS',
  'dart': 'Dart',
  'dockerfile': 'Dockerfile',
  'elixir': 'Elixir',
  'go': 'Go',
  'haskell': 'Haskell',
  'html': 'HTML',
  'java': 'Java',
  'javascript': 'JavaScript',
  'json': 'JSON',
  'julia': 'Julia',
  'kotlin': 'Kotlin',
  'latex': 'LaTeX',
  'lua': 'Lua',
  'markdown': 'Markdown',
  'matlab': 'MATLAB',
  'perl': 'Perl',
  'php': 'PHP',
  'powershell': 'PowerShell',
  'python': 'Python',
  'r': 'R',
  'ruby': 'Ruby',
  'rust': 'Rust',
  'scala': 'Scala',
  'sql': 'SQL',
  'swift': 'Swift',
  'typescript': 'TypeScript',
  'xml': 'XML',
  'yaml': 'YAML',
};

/// Other names fences give them.
const _aliases = {
  'sh': 'bash',
  'shell': 'bash',
  'zsh': 'bash',
  'console': 'bash',
  'c#': 'csharp',
  'cs': 'csharp',
  'c++': 'cpp',
  'cc': 'cpp',
  'h': 'c',
  'docker': 'dockerfile',
  'golang': 'go',
  'hs': 'haskell',
  'htm': 'html',
  'js': 'javascript',
  'node': 'javascript',
  'jl': 'julia',
  'kt': 'kotlin',
  'tex': 'latex',
  'md': 'markdown',
  'pl': 'perl',
  'ps1': 'powershell',
  'py': 'python',
  'python3': 'python',
  'rb': 'ruby',
  'rs': 'rust',
  'ts': 'typescript',
  'yml': 'yaml',
};

/// What fences call text in no language.
const _none = {'text', 'txt', 'plain', 'plaintext', 'none'};

final _language = RegExp(r'^[\w][\w+#.-]{0,39}$');

/// The language a fence's line [info] names, as `codeLanguageKey` keeps it:
/// one of [codeLanguages], or what it calls any other; null for none.
String? codeLanguageOf(String? info) {
  final name = (info ?? '')
      .trim()
      .split(RegExp(r'\s'))
      .first
      .replaceAll(RegExp(r'^\{?\.|^\{|\}$'), '')
      .toLowerCase();
  if (!_language.hasMatch(name) || _none.contains(name)) {
    return null;
  }
  return _aliases[name] ?? name;
}

/// The name [language] is shown by; its own for one not in [codeLanguages].
String codeLanguageName(String language) => codeLanguages[language] ?? language;
