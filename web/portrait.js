(() => {
  const mobile = navigator.maxTouchPoints > 0;
  const overlay = document.getElementById('rotate-device');
  const title = document.getElementById('rotation-title');
  const message = document.getElementById('rotation-message');
  const download = document.getElementById('rotation-download');
  const phase = document.getElementById('rotation-phase');
  const progress = document.getElementById('rotation-progress');
  const amount = document.getElementById('rotation-amount');
  const speed = document.getElementById('rotation-speed');
  const packages = document.getElementById('rotation-packages');
  const retry = document.getElementById('rotation-retry');
  const t = (source, values = {}) => window.YiyiLocale?.t(source, values) ?? source.replace(/\{(\w+)\}/g, (match, key) => Object.hasOwn(values, key) ? String(values[key]) : match);
  function render() {
    const startup = window.YiyiLoading?.state();
    const loading = startup && startup.phase !== 'ready';
    let transfer = loading ? startup : null;
    if (!loading && window.YiyiUpdate) {
      const update = JSON.parse(window.YiyiUpdate.state());
      if (update.status === 'downloading') transfer = update;
    }
    if (!loading && !transfer && window.YiyiPacks) {
      const packs = window.YiyiPacks.state();
      if (packs.phase !== 'ready') transfer = packs;
    }
    const error = loading && startup.phase === 'error';
    title.dataset.i18n = loading ? (error ? '游廊还没能打开' : '资源正在准备') : '竖起来，继续玩';
    title.textContent = t(title.dataset.i18n);
    message.textContent = t(loading ? (error ? '请检查网络后重试。' : '横屏时也会继续下载，转回竖屏后即可开始。') : '游戏已暂停，请将设备转回竖屏。');
    retry.hidden = !loading || startup.phase !== 'error';
    download.hidden = !transfer;
    if (!transfer) return;
    phase.textContent = transfer.message;
    const downloading = transfer.phase === 'downloading';
    progress.hidden = transfer.phase === 'error';
    if (downloading && transfer.totalBytes > 0) {
      progress.max = transfer.totalBytes;
      progress.value = Math.min(transfer.bytesLoaded, transfer.totalBytes);
    } else progress.removeAttribute('value');
    const mb = (transfer.bytesLoaded / 1048576).toFixed(1);
    amount.textContent = t(transfer.totalBytes > 0 ? '已下载 {mb} / {total} MB' : '已下载 {mb} MB', {mb, total: (transfer.totalBytes / 1048576).toFixed(1)});
    const rate = downloading ? transfer.bytesPerSecond : 0;
    speed.textContent = t('下载速度：{speed}', {speed: rate >= 1048576 ? (rate / 1048576).toFixed(1) + ' MB/s' : (rate / 1024).toFixed(0) + ' KB/s'});
    packages.textContent = t('资源包：剩余 {remaining} / 共 {total} 个', {remaining: transfer.remainingPackages, total: transfer.totalPackages});
    if (!loading && transfer.phase !== 'error') message.textContent = t('游戏已暂停，资源仍在下载。请将设备转回竖屏。');
  }
  function update() {
    overlay.hidden = !(mobile && window.innerWidth > window.innerHeight);
    render();
  }
  function lock() {
    if (mobile && screen.orientation && screen.orientation.lock)
      screen.orientation.lock('portrait').catch(() => {});
  }
  retry.addEventListener('click', () => location.reload());
  window.addEventListener('resize', update);
  window.addEventListener('orientationchange', update);
  window.addEventListener('yiyi-packs-progress', render);
  window.addEventListener('yiyi-loading-progress', render);
  window.addEventListener('yiyi-locale-changed', render);
  document.addEventListener('fullscreenchange', lock);
  document.addEventListener('pointerdown', lock, {once: true});
  setInterval(() => { if (!overlay.hidden) render(); }, 500);
  update();
  lock();
})();
