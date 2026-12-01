// Keep the visible arcade awake; browsers retain control over power-saving policy.
(() => {
  if (!navigator.wakeLock) return;
  let lock = null;
  let pending = false;
  let active = true;
  async function acquire() {
    if (!active || document.visibilityState !== 'visible' || lock || pending) return;
    pending = true;
    try {
      const acquired = await navigator.wakeLock.request('screen');
      if (!active || document.visibilityState !== 'visible') {
        await acquired.release();
        return;
      }
      lock = acquired;
      acquired.addEventListener('release', () => {
        if (lock === acquired) lock = null;
      });
      if (acquired.released) lock = null;
    } catch (_) {
      // Unsupported policies and low battery must never interrupt the game.
    } finally {
      pending = false;
    }
  }
  function release() {
    const previous = lock;
    lock = null;
    if (previous) previous.release().catch(() => {});
  }
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') acquire();
    else release();
  });
  window.addEventListener('pagehide', () => { active = false; release(); });
  window.addEventListener('pageshow', () => { active = true; acquire(); });
  // Retry on interaction if the browser denied the initial automatic request.
  document.addEventListener('pointerdown', acquire, {passive: true});
  document.addEventListener('keydown', acquire);
  acquire();
})();
