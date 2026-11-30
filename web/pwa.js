(() => {
  if (!('serviceWorker' in navigator)) return;
  const notice = document.getElementById('pwa-notice');
  let timer;
  function inform(text) {
    notice.textContent = text;
    notice.hidden = false;
    clearTimeout(timer);
    timer = setTimeout(() => { notice.hidden = true; }, 9000);
  }
  navigator.serviceWorker.register('index.service.worker.js', {updateViaCache: 'none'}).then(registration => {
    if (registration.waiting) inform('新版已准备好，关闭所有游廊窗口后重新打开即可更新。');
    else if (registration.active) inform('已可离线游玩');
    function observe(worker) {
      if (!worker) return;
      function changed() {
        if (worker.state === 'installed' && navigator.serviceWorker.controller)
          inform('新版已准备好，关闭所有游廊窗口后重新打开即可更新。');
        if (worker.state === 'activated') inform('已可离线游玩 · 可以添加到主屏幕');
        if (worker.state === 'redundant') inform('离线资源暂未保存成功，联网游玩不受影响，请稍后重试。');
      }
      worker.addEventListener('statechange', changed);
      changed();
    }
    observe(registration.installing);
    registration.addEventListener('updatefound', () => observe(registration.installing));
  }).catch(async () => {
    // Offline registration/update checks may reject even with a usable installation.
    try {
      const existing = await navigator.serviceWorker.getRegistration();
      if (existing && existing.active) { inform('正在使用已保存的离线版本'); return; }
    } catch (_) { /* Storage access may be restricted. */ }
    inform('暂时无法保存离线资源，请联网后重试。');
  });
})();
