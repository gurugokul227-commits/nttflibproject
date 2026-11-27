{{flutter_js}}
{{flutter_build_config}}

(function () {
  const statusEl = document.getElementById('booksphere-loader-status');

  function setStatus(msg) {
    if (statusEl) statusEl.textContent = msg;
  }

  function showLoadError(detail) {
    if (typeof window.__booksphereShowLoadError === 'function') {
      window.__booksphereShowLoadError(detail);
    }
  }

  try {
    setStatus('Loading application engine...');
    _flutter.loader.load({
      config: {
        canvasKitBaseUrl: 'canvaskit/',
      },
      onEntrypointLoaded: async function (engineInitializer) {
        try {
          setStatus('Initializing library services...');
          const appRunner = await engineInitializer.initializeEngine();
          setStatus('Launching NTTF BookSphere...');
          await appRunner.runApp();
        } catch (err) {
          console.error('[BookSphere] Engine init failed:', err);
          showLoadError(err && err.message ? err.message : 'Unable to initialize the web engine.');
        }
      },
    });
  } catch (err) {
    console.error('[BookSphere] Bootstrap failed:', err);
    showLoadError(err && err.message ? err.message : 'Unable to start NTTF BookSphere.');
  }
})();

