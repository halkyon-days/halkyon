// Halkyon's extension for VS Code (Halkyon's ADR 0082, D10), put together
// from Dart compiled by dart2js and the files beside it, as pure functions
// its tests reach; tool/vscode_extension.dart builds it.
import 'dart:convert';

/// The extension's package.
const extensionFolder = 'extensions/vscode';

/// The files packed as they are, with where each is in the repository.
const extensionFiles = {
  'package.json': '$extensionFolder/package.json',
  'package.nls.json': '$extensionFolder/package.nls.json',
  'package.nls.de.json': '$extensionFolder/package.nls.de.json',
  'readme.md': '$extensionFolder/marketplace.md',
  'LICENSE.txt': '$extensionFolder/LICENSE',
  'media/panel.js': '$extensionFolder/media/panel.js',
  'media/panel.css': '$extensionFolder/media/panel.css',
  'media/halkyon.svg': '$extensionFolder/media/halkyon.svg',
  'media/icon.png': 'apps/halkyon/snap/gui/halkyon.png',
};

/// `dart` arguments compiling the extension to [output].
List<String> extensionCompile(String output) => [
  'compile',
  'js',
  '$extensionFolder/web/extension.dart',
  '-o',
  output,
  '-O2',
  '--no-source-maps',
];

/// `extension.js`, the CommonJS module the editor loads, around [compiled].
/// Every extension of the editor's shares one global object, so what dart2js
/// looks for in `self` is handed to it in one of its own: Node's randomness,
/// and the editor and Node's modules as `halkyon`.
String extensionModule(String compiled) =>
    '''
'use strict';
const halkyon = {
  vscode: require('vscode'),
  node: {
    childProcess: require('child_process'),
    http: require('http'),
    files: require('fs/promises'),
    os: require('os'),
    path: require('path'),
  },
};
(function (self) {
$compiled
})(Object.create(globalThis, {
  crypto: { value: require('crypto').webcrypto },
  halkyon: { value: halkyon },
}));
exports.activate = (context) => halkyon.activate(context);
exports.deactivate = () => halkyon.deactivate();
''';

/// The VSIX's manifest, from [package], the extension's `package.json`, its
/// texts being [texts].
String vsixManifest(Map<String, Object?> package, Map<String, Object?> texts) {
  final escape = const HtmlEscape().convert;
  final description = switch (package['description']) {
    final String key when key.startsWith('%') =>
      '${texts[key.substring(1, key.length - 1)]}',
    final other => '$other',
  };
  final engine = (package['engines']! as Map<String, Object?>)['vscode'];
  final kind = (package['extensionKind']! as List<Object?>).join(',');
  final categories = (package['categories']! as List<Object?>).join(',');
  return '''
<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011">
  <Metadata>
    <Identity Language="en-US" Id="${package['name']}" Version="${package['version']}" Publisher="${package['publisher']}"/>
    <DisplayName>${escape('${package['displayName']}')}</DisplayName>
    <Description xml:space="preserve">${escape(description)}</Description>
    <Categories>$categories</Categories>
    <Properties>
      <Property Id="Microsoft.VisualStudio.Code.Engine" Value="${escape('$engine')}"/>
      <Property Id="Microsoft.VisualStudio.Code.ExtensionKind" Value="$kind"/>
    </Properties>
    <License>extension/LICENSE.txt</License>
    <Icon>extension/media/icon.png</Icon>
  </Metadata>
  <Installation>
    <InstallationTarget Id="Microsoft.VisualStudio.Code"/>
  </Installation>
  <Dependencies/>
  <Assets>
    <Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Content.Details" Path="extension/readme.md" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Content.License" Path="extension/LICENSE.txt" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Icons.Default" Path="extension/media/icon.png" Addressable="true"/>
  </Assets>
</PackageManifest>
''';
}

/// The VSIX's `[Content_Types].xml`, for the kinds of files in it.
const vsixContentTypes = '''
<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension=".json" ContentType="application/json"/>
  <Default Extension=".vsixmanifest" ContentType="text/xml"/>
  <Default Extension=".js" ContentType="application/javascript"/>
  <Default Extension=".css" ContentType="text/css"/>
  <Default Extension=".svg" ContentType="image/svg+xml"/>
  <Default Extension=".png" ContentType="image/png"/>
  <Default Extension=".md" ContentType="text/markdown"/>
  <Default Extension=".txt" ContentType="text/plain"/>
</Types>
''';
