(() => {
  const mobile = navigator.maxTouchPoints > 0;
  const overlay = document.getElementById('rotate-device');
  function update() {
    overlay.hidden = !(mobile && window.innerWidth > window.innerHeight);
  }
  function lock() {
    if (mobile && screen.orientation && screen.orientation.lock)
      screen.orientation.lock('portrait').catch(() => {});
  }
  window.addEventListener('resize', update);
  window.addEventListener('orientationchange', update);
  document.addEventListener('fullscreenchange', lock);
  document.addEventListener('pointerdown', lock, {once: true});
  update();
  lock();
})();
