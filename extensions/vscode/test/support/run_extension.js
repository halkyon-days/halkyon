// Runs the compiled extension (<folder>/extension.js) with a stand-in for the
// editor's API, for test/vscode_extension_test.dart at the root.
'use strict';
const assert = require('assert');
const fs = require('fs');
const Module = require('module');
const path = require('path');

const folder = process.argv[2];
const uri = (text) => {
  const at = new URL(text);
  return { scheme: at.protocol.slice(0, -1), authority: at.host,
    fsPath: at.pathname, toString: () => text };
};
const said = [];
const commands = {};
const secrets = {};
let provider;
let typed;
const vscode = {
  env: { language: 'de', appName: 'VSCodium', openExternal: async () => true },
  commands: {
    registerCommand: (id, run) => ((commands[id] = run), {}),
    executeCommand: async () => undefined,
  },
  window: {
    registerWebviewViewProvider: (id, made) => {
      assert.equal(id, 'halkyon.practice');
      provider = made;
      return {};
    },
    showInputBox: async () => typed,
    showQuickPick: async () => undefined,
    showInformationMessage: async (text) => void said.push(text),
    showWarningMessage: async () => undefined,
  },
  workspace: {
    workspaceFolders: undefined,
    getConfiguration: () => ({ get: () => undefined }),
  },
  extensions: { getExtension: () => undefined },
  Uri: {
    parse: uri,
    joinPath: (base, ...parts) => uri([base.toString(), ...parts].join('/')),
  },
};
const load = Module._load;
Module._load = (name, ...rest) =>
  name === 'vscode' ? vscode : load(name, ...rest);

const until = async (what, done) => {
  for (let i = 0; i < 200; i++) {
    if (done()) return;
    await new Promise((next) => setTimeout(next, 25));
  }
  assert.fail(`never: ${what}`);
};

(async () => {
  // no Halkyon answers on the ports, whatever runs on this machine
  const http = require('http');
  const { EventEmitter } = require('events');
  const asked = [];
  http.request = (options) => {
    const request = new EventEmitter();
    request.end = (body) => {
      asked.push({ port: options.port, host: options.host, body });
      setImmediate(() => request.emit('error', new Error('refused')));
    };
    return request;
  };

  const before = new Set(Object.getOwnPropertyNames(globalThis));
  const extension = require(path.join(folder, 'extension.js'));
  extension.activate({
    subscriptions: [],
    secrets: {
      get: async (key) => secrets[key],
      store: async (key, value) => void (secrets[key] = value),
      delete: async (key) => void delete secrets[key],
    },
    globalStorageUri: uri(`file://${folder}/storage`),
    extensionUri: uri(`file://${folder}`),
  });
  assert.deepEqual(
    Object.getOwnPropertyNames(globalThis).filter((name) => !before.has(name)),
    [],
  );
  assert.deepEqual(Object.keys(commands).sort(), [
    'halkyon.pair',
    'halkyon.virtualMachines',
  ]);

  const shown = [];
  let press;
  const webview = {
    cspSource: 'vscode-resource:',
    asWebviewUri: (at) => at,
    postMessage: async (message) => (shown.push(message.html), true),
    onDidReceiveMessage: (listener) => ((press = listener), {}),
  };
  provider.resolveWebviewView({
    webview,
    visible: true,
    onDidChangeVisibility: () => ({}),
  });
  assert.match(webview.html, /default-src 'none'/);
  assert.match(webview.html, /media\/panel\.js/);
  press({ do: 'ready' });
  await until('the pairing', () => shown.at(-1)?.includes('data-do="pair"'));
  assert.match(shown.at(-1), /Mit Halkyon verbinden/);

  typed = 'kein Code';
  press({ do: 'pair' });
  await until('a wrong code', () => said.length === 1);
  typed = '00000-00000-00000-00000-00000-0';
  commands['halkyon.pair']();
  await until('Halkyon away', () => said.length === 2);
  assert.match(said[1], /Halkyon antwortet nicht/);
  assert.equal(asked.length, 5);
  assert(asked.every(({ host, body }) =>
    host === '127.0.0.1' && body instanceof Uint8Array && body.length > 48));
  assert.deepEqual(secrets, {});

  await extension.deactivate();
  assert(!fs.existsSync(path.join(folder, '.ssh')));
  console.log('all well');
  process.exit(0);
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
