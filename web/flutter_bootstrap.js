{{flutter_js}}
{{flutter_build_config}}

async function startBalnadu() {
  // Flutter no longer supplies an offline worker. Skip registration for the
  // tooling's debug loader so hot reload always uses local sources.
  const hasReleaseBuild = _flutter.buildConfig.builds.some(
    build => build.mainJsPath === 'main.dart.js' || build.mainWasmPath,
  );
  if (hasReleaseBuild && 'serviceWorker' in navigator) {
    try {
      const worker = navigator.serviceWorker;
      const controlled = worker.controller
        ? Promise.resolve()
        : new Promise(resolve => {
          worker.addEventListener('controllerchange', resolve, { once: true });
        });
      await Promise.race([
        worker.register(new URL('balnadu-offline.js', document.baseURI))
          .then(() => controlled),
        new Promise(resolve => setTimeout(resolve, 1500)),
      ]);
    } catch (_) {
      // The reader can still run when browser storage is disabled.
    }
  }
  _flutter.loader.load();
}

startBalnadu();
