(() => {
  const t = source => window.YiyiLocale?.t(source) ?? source;
  let games = {}, current = '';
  const dialog = document.getElementById('game-share');
  const input = document.getElementById('share-url');
  const status = document.getElementById('share-status');
  const native = document.getElementById('share-native');
  function getGame() {
    const id = new URLSearchParams(location.hash.slice(1)).get('game') || '';
    return Object.hasOwn(games, id) ? id : '';
  }
  function gameURL(id) {
    const url = new URL('./', location.href);
    url.hash = id ? 'game=' + encodeURIComponent(id) : '';
    return url.href;
  }
  function close() { if (dialog.open) dialog.close(); }
  window.addEventListener('yiyi-locale-changed', () => { window.YiyiShare.refreshTitle(); if (current) document.getElementById('share-title').textContent = t('分享 · ') + games[current]; status.textContent = ''; });
  window.YiyiShare = {
    configure(titles) {
      games = titles;
      this.refreshTitle();
      // Normalize unknown or malformed routes without adding a history entry.
      if (location.hash && !getGame()) history.replaceState(null, '', gameURL(''));
    },
    getGame,
    refreshTitle() { document.title = current ? games[current] + ' · ' + t('一一游廊') : t('一一游廊'); },
    setGame(id) {
      current = Object.hasOwn(games, id) ? id : '';
      close();
      if (getGame() !== current || (location.hash && !current))
        history.pushState(null, '', gameURL(current));
      document.title = current ? games[current] + ' · ' + t('一一游廊') : t('一一游廊');
    },
    open() {
      if (!current) return;
      document.getElementById('share-title').textContent = t('分享 · ') + games[current];
      input.value = gameURL(current);
      status.textContent = '';
      native.hidden = typeof navigator.share !== 'function';
      dialog.showModal();
      document.getElementById('share-copy').focus();
    }
  };
  document.getElementById('share-close').addEventListener('click', close);
  dialog.addEventListener('close', () => document.getElementById('canvas').focus());
  // Escape closes only the web sheet, leaving the underlying game menu paused.
  dialog.addEventListener('keydown', event => event.stopPropagation());
  document.getElementById('share-copy').addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(input.value);
      status.textContent = t('链接已复制，发给好友就能玩。');
    } catch (_) {
      input.focus(); input.select();
      status.textContent = t('请长按或手动复制上方链接。');
    }
  });
  native.addEventListener('click', async () => {
    try {
      // Called directly from the HTML click to retain transient user activation.
      await navigator.share({title: games[current] + ' · ' + t('一一游廊'), text: t('来一起玩') + games[current], url: input.value});
      status.textContent = t('分享面板已关闭。');
    } catch (error) {
      status.textContent = error.name === 'AbortError' ? t('已取消分享。') : t('系统分享暂不可用，请复制链接。');
    }
  });
})();
