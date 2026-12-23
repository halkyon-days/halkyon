// Shows what the extension posts and sends back which button was pressed.
// The extension is Dart (web/extension.dart); this runs in the panel's page.
(() => {
  const editor = acquireVsCodeApi();
  const panel = document.getElementById('panel');

  addEventListener('message', ({ data }) => {
    if (typeof data?.html !== 'string') return;
    const focused = document.activeElement?.dataset?.do;
    panel.innerHTML = data.html;
    // the keyboard stays where it was, or goes on with what came instead
    if (focused) {
      (panel.querySelector(`[data-do="${CSS.escape(focused)}"]`) ??
        panel.querySelector('button'))?.focus();
    }
  });

  panel.addEventListener('click', (event) => {
    const button = event.target.closest('[data-do]');
    if (button) {
      editor.postMessage({ do: button.dataset.do, arg: button.dataset.arg });
    }
  });

  editor.postMessage({ do: 'ready' });
})();
