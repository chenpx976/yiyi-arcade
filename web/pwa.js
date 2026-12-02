(() => {
  const t = source => window.YiyiLocale?.t(source) ?? source;
  let noticeSource = '';
  window.addEventListener('yiyi-locale-changed', () => { notice.textContent = t(noticeSource); });
  const notice = document.getElementById('pwa-notice');
  let timer, registration, observedWorker, applying = false;
  const state = {status: 'idle', message: '联网后可检查新版本。', currentVersion: '__RELEASE_TIME__', availableVersion: '', bytesLoaded: 0, totalBytes: 0, progress: 0, totalPackages: 0, remainingPackages: 0, bytesPerSecond: 0, phase: 'preparing'};
  let speedSamples = [], lastByteAt = 0;
  function trackTransfer(data) {
    const now = Date.now();
    if (data.phase === 'preparing' || data.bytesLoaded < state.bytesLoaded) speedSamples = [];
    if (data.bytesLoaded > state.bytesLoaded) lastByteAt = now;
    speedSamples.push({time: now, bytes: data.bytesLoaded});
    while (speedSamples.length > 1 && speedSamples[1].time <= now - 2000) speedSamples.shift();
    const first = speedSamples[0];
    state.bytesPerSecond = data.phase === 'downloading' && now > first.time
      ? Math.max(0, (data.bytesLoaded - first.bytes) * 1000 / (now - first.time)) : 0;
    state.phase = data.phase;
    if (Number.isInteger(data.totalPackages) && Number.isInteger(data.remainingPackages)
        && data.totalPackages >= 0 && data.remainingPackages >= 0 && data.remainingPackages <= data.totalPackages) {
      state.totalPackages = data.totalPackages; state.remainingPackages = data.remainingPackages;
    }
  }
  function set(status, message) { Object.assign(state, {status, message}); }
  function inform(text) {
    noticeSource = text; notice.textContent = t(text); notice.hidden = false;
    clearTimeout(timer); timer = setTimeout(() => { notice.hidden = true; }, 9000);
  }
  function ready() {
    registration?.waiting?.postMessage({type: 'YIYI_RELEASE_INFO'});
    state.bytesPerSecond = 0; state.remainingPackages = 0;
    state.progress = 100;
    state.bytesLoaded = state.totalBytes;
    set('ready', '新版已下载完成，点击“更新并重启”即可使用。');
    inform('新版已准备好，可在首页右上角设置中更新。');
  }
  window.YiyiUpdate = {
    state: () => JSON.stringify({...state, message: t(state.message), bytesPerSecond: state.status === 'downloading' && Date.now() - lastByteAt <= 2000 ? state.bytesPerSecond : 0}),
    async check() {
      if (['checking', 'downloading', 'applying'].includes(state.status)) return;
      set('checking', '正在检查更新…');
      try {
        registration = registration || await navigator.serviceWorker.getRegistration();
        if (!registration) throw new Error('unavailable');
        await registration.update();
        if (registration.installing) set('downloading', '正在下载新版，请保持联网…');
        else if (registration.waiting) ready();
        else set('current', '当前已是最新版本。');
      } catch (_) { set('error', '暂时无法检查更新，请确认网络后重试。'); }
    },
    apply() {
      if (!registration?.waiting || applying) return;
      applying = true; set('applying', '正在更新，即将重新打开…');
      registration.waiting.postMessage({type: 'YIYI_APPLY_UPDATE'});
    }
  };
  if (!('serviceWorker' in navigator)) {
    set('unsupported', '此浏览器不支持离线更新，请重新打开网页获取新版。'); return;
  }
  navigator.serviceWorker.addEventListener('controllerchange', () => {
    if (applying) window.location.reload();
  });
  navigator.serviceWorker.addEventListener('message', event => {
    if (event.data?.type === 'YIYI_UPDATE_PROGRESS' && event.source &&
        event.source === registration?.installing && !['ready', 'applying'].includes(state.status)) {
      const {bytesLoaded, totalBytes, phase} = event.data;
      if (!Number.isFinite(bytesLoaded) || !Number.isFinite(totalBytes) || totalBytes < 0) return;
      trackTransfer(event.data);
      Object.assign(state, {bytesLoaded, totalBytes, progress: totalBytes > 0 ? Math.min(99, Math.floor(bytesLoaded / totalBytes * 100)) : 0});
      set(phase === 'error' ? 'error' : 'downloading', phase === 'error'
        ? '下载未完成，当前版本仍可使用，请重试。'
        : phase === 'preparing' ? '正在校验本地资源，只下载有改动的文件…'
        : phase === 'verifying' || phase === 'complete' ? '正在校验并保存资源…' : '正在下载更新，可以继续游玩。');
    }
    if (event.data?.type === 'YIYI_RELEASE_INFO' && event.source === registration?.waiting) {
      state.availableVersion = event.data.releasedAt;
      if (Number.isInteger(event.data.totalPackages) && event.data.totalPackages >= 0) state.totalPackages = event.data.totalPackages;
      state.remainingPackages = 0; state.bytesPerSecond = 0;
      if (Number.isFinite(event.data.totalBytes) && event.data.totalBytes >= 0) {
        state.totalBytes = event.data.totalBytes; state.bytesLoaded = event.data.totalBytes;
      }
    }
    if (event.data?.type === 'YIYI_UPDATE_BLOCKED') {
      applying = false;
      set('ready', '请先关闭其他游廊标签页或主屏幕窗口，再点“更新并重启”。');
    }
  });
  async function startRegistration() {
    const existing = await navigator.serviceWorker.getRegistration();
    if (!existing?.active && window.YiyiPacks && !window.YiyiPacks.complete()) {
      await new Promise(resolve => window.addEventListener('yiyi-packs-complete', resolve, {once: true}));
    }
    return navigator.serviceWorker.register('index.service.worker.js', {updateViaCache: 'none'});
  }
  startRegistration().then(reg => {
    registration = reg;
    if (reg.waiting) ready();
    else if (reg.active) inform('已可离线游玩');
    function observe(worker) {
      if (!worker) return;
      observedWorker = worker;
      speedSamples = []; lastByteAt = 0;
      Object.assign(state, {bytesLoaded: 0, totalBytes: 0, progress: 0, totalPackages: 0, remainingPackages: 0, bytesPerSecond: 0, phase: 'preparing'});
      worker.postMessage({type: 'YIYI_UPDATE_PROGRESS'});
      function changed() {
        if (worker !== observedWorker) return;
        if (worker.state === 'installing') set('downloading', '正在下载离线资源，请保持联网…');
        if (worker.state === 'installed' && navigator.serviceWorker.controller) ready();
        if (worker.state === 'activated') { state.progress = 100; state.bytesLoaded = state.totalBytes; set('current', '当前已是最新版本。'); inform('已可离线游玩 · 可以添加到主屏幕'); }
        if (worker.state === 'redundant') set('error', '下载未完成，当前版本仍可使用，请重试。');
      }
      worker.addEventListener('statechange', changed); changed();
    }
    observe(reg.installing);
    reg.addEventListener('updatefound', () => observe(reg.installing));
  }).catch(async () => {
    set('error', '暂时无法检查更新，请联网后重试。');
    try {
      registration = await navigator.serviceWorker.getRegistration();
      if (registration?.active) { inform('正在使用已保存的离线版本'); return; }
    } catch (_) { /* Keep the saved installation untouched. */ }
    inform('暂时无法保存离线资源，请联网后重试。');
  });
})();
