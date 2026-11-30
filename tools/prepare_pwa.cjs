// Finalize the exported PWA without depending on a root-domain deployment.
const fs = require('node:fs');
const crypto = require('node:crypto');
const dir = 'builds/web';
const manifestPath = `${dir}/index.manifest.json`;
const manifest = JSON.parse(fs.readFileSync(manifestPath));
Object.assign(manifest, {
  id: './', name: '一一游廊', short_name: '一一游廊', lang: 'zh-CN',
  description: '把日常放一放，轻轻松松玩一局。',
  start_url: './', scope: './', display: 'standalone', orientation: 'portrait',
  background_color: '#f7f7f1', theme_color: '#f7f7f1'
});
manifest.icons.forEach(icon => { icon.purpose = 'any'; });
manifest.icons = manifest.icons.filter(icon => icon.src !== 'icon-192.png');
manifest.icons.push({src: 'icon-192.png', sizes: '192x192', type: 'image/png', purpose: 'any'});
fs.copyFileSync('assets/pwa/icon-192.png', `${dir}/icon-192.png`);
fs.writeFileSync(manifestPath, JSON.stringify(manifest, null, 2) + '\n');
fs.copyFileSync('web/pwa.js', `${dir}/pwa.js`);
fs.copyFileSync('web/portrait.js', `${dir}/portrait.js`);
fs.copyFileSync('web/share.js', `${dir}/share.js`);
const assets = fs.readdirSync(dir).filter(name =>
  !name.startsWith('.') && name !== 'index.service.worker.js' && fs.statSync(`${dir}/${name}`).isFile()
).sort().map(path => ({path, integrity: 'sha256-' + crypto.createHash('sha256').update(fs.readFileSync(`${dir}/${path}`)).digest('base64')}));
const version = crypto.createHash('sha256').update(JSON.stringify(assets)).digest('hex').slice(0, 20);
const worker = fs.readFileSync('web/service-worker.js', 'utf8').replace('__VERSION__', version).replace('__ASSETS__', JSON.stringify(assets));
fs.writeFileSync(`${dir}/index.service.worker.js`, worker);
console.log(`PWA ready: ${assets.length} files, version ${version}`);
