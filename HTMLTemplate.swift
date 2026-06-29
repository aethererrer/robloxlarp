import Foundation

enum HTMLTemplate {
    static let page = """
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
<title>Roblox IPA Tool</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif;
    background: #0f0f0f;
    color: #e0e0e0;
    padding: 16px;
  }
  h2 { color: #ff6b35; font-size: 13px; text-transform: uppercase;
       letter-spacing: 1px; margin: 20px 0 8px; }
  .card {
    background: #1c1c1e;
    border-radius: 12px;
    padding: 14px 16px;
    margin-bottom: 10px;
    border: 1px solid #2c2c2e;
  }
  .row { display: flex; justify-content: space-between;
         align-items: flex-start; padding: 6px 0;
         border-bottom: 1px solid #2c2c2e; }
  .row:last-child { border-bottom: none; }
  .label { color: #8e8e93; font-size: 13px; flex-shrink: 0; margin-right: 12px; }
  .value { color: #e0e0e0; font-size: 13px; text-align: right;
           word-break: break-all; }
  .value a { color: #0a84ff; text-decoration: none; }
  .link-card {
    background: #1c1c1e;
    border-radius: 12px;
    padding: 14px 16px;
    margin-bottom: 8px;
    border: 1px solid #2c2c2e;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .link-label { color: #e0e0e0; font-size: 14px; }
  .copy-btn {
    background: #0a84ff;
    color: #fff;
    border: none;
    border-radius: 8px;
    padding: 6px 14px;
    font-size: 13px;
    cursor: pointer;
    flex-shrink: 0;
    margin-left: 12px;
  }
  .copy-btn:active { background: #0060df; }
  .status-badge {
    display: inline-block;
    padding: 4px 10px;
    border-radius: 20px;
    font-size: 12px;
    font-weight: 600;
  }
  .match    { background: #1a3a1a; color: #30d158; }
  .mismatch { background: #3a1a1a; color: #ff453a; }
  .loading  { color: #8e8e93; font-size: 14px; text-align: center;
              padding: 40px 0; }
  .spinner  { display: inline-block; width: 20px; height: 20px;
              border: 2px solid #333; border-top-color: #ff6b35;
              border-radius: 50%; animation: spin .8s linear infinite;
              margin-right: 8px; vertical-align: middle; }
  @keyframes spin { to { transform: rotate(360deg); } }
  #error-msg { color: #ff453a; font-size: 13px; padding: 12px 0; display: none; }
</style>
</head>
<body>

<div id="loading" class="loading">
  <span class="spinner"></span> Fetching Roblox iOS data...
</div>
<div id="error-msg">Could not fetch data. Check your connection and try again.</div>
<div id="content" style="display:none">

  <h2>Version Status</h2>
  <div class="card">
    <div class="row">
      <span class="label">CDN Hash</span>
      <span class="value" id="cdn-ver">—</span>
    </div>
    <div class="row">
      <span class="label">App Store</span>
      <span class="value" id="store-ver">—</span>
    </div>
    <div class="row">
      <span class="label">Status</span>
      <span class="value" id="status-badge">—</span>
    </div>
  </div>

  <h2>App Store Info</h2>
  <div class="card">
    <div class="row">
      <span class="label">App Name</span>
      <span class="value" id="app-name">—</span>
    </div>
    <div class="row">
      <span class="label">Bundle ID</span>
      <span class="value" id="bundle-id">—</span>
    </div>
    <div class="row">
      <span class="label">File Size</span>
      <span class="value" id="file-size">—</span>
    </div>
    <div class="row">
      <span class="label">Min iOS</span>
      <span class="value" id="min-ios">—</span>
    </div>
    <div class="row">
      <span class="label">Released</span>
      <span class="value" id="released">—</span>
    </div>
  </div>

  <h2>CDN Download Links</h2>
  <div id="cdn-links"></div>

</div>

<script>
// ── Pending callbacks from native fetch ──────────────────────
const pending = {};
let cbCounter = 0;

function nativeFetch(url) {
  return new Promise((resolve, reject) => {
    const id = 'cb_' + (++cbCounter);
    pending[id] = { resolve, reject };
    window.webkit.messageHandlers.fetchRoblox.postMessage({ url, id });
  });
}

function nativeCallback(id, text) {
  if (!pending[id]) return;
  if (text === null) {
    pending[id].reject(new Error('fetch failed'));
  } else {
    pending[id].resolve(text);
  }
  delete pending[id];
}

// ── Copy to clipboard ────────────────────────────────────────
function copyText(text, btn) {
  const el = document.createElement('textarea');
  el.value = text;
  document.body.appendChild(el);
  el.select();
  document.execCommand('copy');
  document.body.removeChild(el);
  const orig = btn.textContent;
  btn.textContent = 'Copied!';
  setTimeout(() => btn.textContent = orig, 1500);
}

// ── CDN file types ───────────────────────────────────────────
const CDN_FILES = [
  { label: 'IPA (Player)',      suffix: '-RobloxPlayer.ipa'    },
  { label: 'IPA (App)',         suffix: '-Roblox.ipa'          },
  { label: 'Package Manifest',  suffix: '-rbxPkgManifest.txt'  },
  { label: 'App Settings',      suffix: '-RobloxApp.zip'       },
];
const CDN_BASE = 'https://setup.rbxcdn.com/';

// ── Main fetch ───────────────────────────────────────────────
async function fetchAll() {
  document.getElementById('loading').style.display  = 'block';
  document.getElementById('content').style.display  = 'none';
  document.getElementById('error-msg').style.display = 'none';

  try {
    const [cdnRaw, storeRaw] = await Promise.all([
      nativeFetch('https://clientsettings.roblox.com/v2/client-version/MacIOS'),
      nativeFetch('https://itunes.apple.com/lookup?id=431946152&country=us')
    ]);

    const cdnData   = JSON.parse(cdnRaw);
    const storeData = JSON.parse(storeRaw);
    const app       = storeData.results && storeData.results[0];

    const cdnHash   = cdnData.clientVersionUpload || cdnData.version || '—';
    const storeVer  = app ? app.version : '—';

    // Version status
    document.getElementById('cdn-ver').textContent   = cdnHash;
    document.getElementById('store-ver').textContent = storeVer;

    const badge = document.getElementById('status-badge');
    if (cdnHash !== '—' && storeVer !== '—') {
      if (cdnHash.includes(storeVer) || cdnHash === storeVer) {
        badge.innerHTML = '<span class="status-badge match">Up to date</span>';
      } else {
        badge.innerHTML = '<span class="status-badge mismatch">CDN ahead of App Store</span>';
      }
    }

    // App Store info
    if (app) {
      document.getElementById('app-name').textContent  = app.trackName || '—';
      document.getElementById('bundle-id').textContent = app.bundleId  || '—';
      document.getElementById('min-ios').textContent   = app.minimumOsVersion || '—';
      const mb = app.fileSizeBytes
        ? (parseInt(app.fileSizeBytes) / 1048576).toFixed(1) + ' MB'
        : '—';
      document.getElementById('file-size').textContent = mb;
      const rel = app.currentVersionReleaseDate
        ? new Date(app.currentVersionReleaseDate).toLocaleDateString()
        : '—';
      document.getElementById('released').textContent = rel;
    }

    // CDN links
    const linksDiv = document.getElementById('cdn-links');
    linksDiv.innerHTML = '';
    CDN_FILES.forEach(f => {
      const url  = CDN_BASE + cdnHash + f.suffix;
      const card = document.createElement('div');
      card.className = 'link-card';
      card.innerHTML = `
        <span class="link-label">${f.label}</span>
        <button class="copy-btn" onclick="copyText('${url}', this)">Copy</button>
      `;
      linksDiv.appendChild(card);
    });

    document.getElementById('loading').style.display = 'none';
    document.getElementById('content').style.display = 'block';

  } catch (e) {
    document.getElementById('loading').style.display  = 'none';
    document.getElementById('error-msg').style.display = 'block';
  }
}

fetchAll();
</script>
</body>
</html>
"""
}
